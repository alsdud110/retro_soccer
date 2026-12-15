// 선수 유니폼 셰이더. 바인드 포즈 좌표(CUSTOM0.xyz)와 바인드 포즈 법선(CUSTOM1.xyz)을 정점에 구워 두고,
// 픽셀마다 부위(머리카락·피부·상의·소매·하의·양말·축구화·장갑)를 판정해 팀 색을 칠한다.
// 좌표: 모델 정면 +Z, +X = 선수의 왼쪽, 발바닥 y = 0, 키 ≈ 1.82.
// 등번호·앞번호는 블록 세그먼트 SDF로 그려 거리와 무관하게 선명하다(텍스처 없음).
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_back;

uniform vec3 shirt : source_color = vec3(0.1, 0.3, 0.9);
uniform vec3 shirt2 : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 shorts : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 socks : source_color = vec3(0.1, 0.3, 0.9);
uniform vec3 boots : source_color = vec3(0.08, 0.08, 0.08);
uniform vec3 boot_accent : source_color = vec3(0.95, 0.95, 0.95);
uniform vec3 skin : source_color = vec3(0.93, 0.74, 0.58);
uniform vec3 hair : source_color = vec3(0.12, 0.08, 0.05);
uniform vec3 gloves : source_color = vec3(0.93, 0.74, 0.58);
uniform vec3 shorts_trim : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 socks_trim : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 number_color : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 number_edge : source_color = vec3(0.0, 0.0, 0.0);
uniform int number_value = 0;   // 0 = 번호 없음
uniform int pattern = 0;        // 0 단색, 1 세로 줄무늬, 2 가로 줄무늬(후프), 3 사선 띠(새시), 4 가슴 띠, 5 셰브론(ㅅ자)
uniform int collar = 0;         // 0 라운드넥, 1 V넥
uniform int long_sleeves = 0;   // 1 = 긴소매(골키퍼)
uniform float stubble = 0.0;    // 0..1 수염 자국
uniform float flash = 0.0;      // 필살기 발광
uniform vec3 flash_color : source_color = vec3(1.0, 0.8, 0.2);
uniform float ghost = 0.0;

varying vec3 rest;
varying vec3 rest_n;

void vertex() {
	rest = CUSTOM0.xyz;
	rest_n = CUSTOM1.xyz;
}

float sd_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// 한 자리 블록 숫자 SDF. p: 글자 중심 기준, 높이 1.0(±0.5), 너비 0.56(±0.28).
float sd_digit(vec2 p, int d) {
	const float T = 0.11;       // 획 반두께
	const float W = 0.28;       // 반너비
	const float H = 0.5;        // 반높이
	if (d == 1) {
		float s = sd_box(p - vec2(0.04, 0.0), vec2(T, H), 0.02);
		// 윗부분 깃
		s = min(s, sd_box(p - vec2(-0.08, H - T * 0.9), vec2(0.12, T * 0.9), 0.02));
		return s;
	}
	// 세그먼트 비트: a=1 b=2 c=4 d=8 e=16 f=32 g=64
	int m = 0;
	if (d == 0) m = 63;
	else if (d == 2) m = 91;
	else if (d == 3) m = 79;
	else if (d == 4) m = 102;
	else if (d == 5) m = 109;
	else if (d == 6) m = 125;
	else if (d == 7) m = 7;
	else if (d == 8) m = 127;
	else m = 111;
	float s = 1e3;
	vec2 hb = vec2(W, T);
	vec2 vb = vec2(T, H * 0.5);
	if ((m & 1) != 0) s = min(s, sd_box(p - vec2(0.0, H - T), hb, 0.02));
	if ((m & 64) != 0) s = min(s, sd_box(p, hb, 0.02));
	if ((m & 8) != 0) s = min(s, sd_box(p - vec2(0.0, -H + T), hb, 0.02));
	if ((m & 2) != 0) s = min(s, sd_box(p - vec2(W - T, H * 0.5), vb, 0.02));
	if ((m & 4) != 0) s = min(s, sd_box(p - vec2(W - T, -H * 0.5), vb, 0.02));
	if ((m & 32) != 0) s = min(s, sd_box(p - vec2(-W + T, H * 0.5), vb, 0.02));
	if ((m & 16) != 0) s = min(s, sd_box(p - vec2(-W + T, -H * 0.5), vb, 0.02));
	return s;
}

// 번호 SDF(1~2자리). p: 번호 중심 기준, 단위 = 글자 높이.
float sd_number(vec2 p, int n) {
	if (n >= 10) {
		float s1 = sd_digit(p - vec2(-0.33, 0.0), (n / 10) % 10);
		float s2 = sd_digit(p - vec2(0.33, 0.0), n % 10);
		return min(s1, s2);
	}
	return sd_digit(p, n);
}

// 번호 칠하기: c 위에 테두리·글자를 덮는다. dist = 글자 높이 단위 SDF, h = 글자 높이(m)
vec3 paint_number(vec3 c, float dist, float edge_w) {
	float aa = max(fwidth(dist), 1e-4) * 0.75;
	float fill = 1.0 - smoothstep(-aa, aa, dist);
	float edge = 1.0 - smoothstep(edge_w - aa, edge_w + aa, dist);
	c = mix(c, number_edge, edge);
	return mix(c, number_color, fill);
}

void fragment() {
	float x = rest.x;
	float ax = abs(x);
	float y = rest.y;
	float z = rest.z;
	vec3 n = normalize(rest_n + vec3(1e-5));
	vec3 c = skin;
	float rough = 0.85;
	float spec = 0.25;
	float cloth = 0.0;   // 1 = 천(주름 음영)
	bool front = n.z > 0.0;
	const float NECK_R = 0.074;
	float neck_d = length(vec2(x, z + 0.025));   // 목 축에서의 거리
	if (y > 1.745 || (y > 1.58 && z < -0.035 && ax < 0.13)) {
		c = hair;
		rough = 0.7;
	} else if (y > 1.49 && ax < 0.13 && (y > 1.555 || neck_d < NECK_R)) {
		c = skin;
		// 수염 자국: 턱·볼 아래
		if (stubble > 0.0 && z > 0.02 && y < 1.66 && y > 1.575) {
			float jaw = smoothstep(1.655, 1.635, y) * smoothstep(0.02, 0.05, z);
			c = mix(c, c * vec3(0.55, 0.5, 0.48), stubble * jaw * 0.55);
		}
	} else if (ax > 0.215 && y > 1.2) {
		// 팔 (T 포즈)
		float sleeve_end = long_sleeves == 1 ? 0.66 : 0.40;
		if (ax < sleeve_end) {
			c = pattern == 1 ? shirt2 : shirt;
			vec3 cuff = pattern == 1 ? shirt : shirt2;
			if (ax > sleeve_end - 0.028) {
				c = cuff;
			}
			cloth = 1.0;
			// 소매 주름: 팔 둘레 방향 링
			c *= 1.0 - 0.06 * pow(abs(sin(ax * 55.0 + y * 9.0)), 6.0);
		} else if (ax > 0.70) {
			c = gloves;
			rough = 0.6;
		} else {
			c = skin;
		}
	} else if (y > 0.93) {
		c = shirt;
		cloth = 1.0;
		// 무늬
		if (pattern == 1) {
			if (mod(floor(x / 0.075 + 0.5), 2.0) > 0.5) c = shirt2;
		} else if (pattern == 2) {
			if (mod(floor((y - 0.93) / 0.07), 2.0) > 0.5) c = shirt2;
		} else if (pattern == 3) {
			// 사선 띠: 오른어깨 → 왼허리 (앞·뒤 모두)
			vec2 a = vec2(-0.19, 1.47);
			vec2 dvec = normalize(vec2(0.36, -0.50));
			vec2 rel = vec2(x, y) - a;
			float dl = abs(rel.x * dvec.y - rel.y * dvec.x);
			float aa = fwidth(dl);
			float band = 1.0 - smoothstep(0.045 - aa, 0.045 + aa, dl);
			c = mix(c, shirt2, band);
		} else if (pattern == 4) {
			float band = step(1.22, y) * step(y, 1.32);
			c = mix(c, shirt2, band);
		} else if (pattern == 5) {
			// 셰브론: 가슴 가운데가 꼭짓점인 ㅅ자 띠(uniform_patterns/chevron.png 모양, 셔츠에 UV가 없어 절차로)
			float dl = abs(y - 1.36 + ax * 0.34);
			float aa = fwidth(dl);
			c = mix(c, shirt2, 1.0 - smoothstep(0.03 - aa, 0.03 + aa, dl));
		}
		// 칼라(라운드넥 / V넥)
		float vy = 1.40 + ax * 1.6;
		if (front && collar == 1 && z > 0.0 && y > vy && neck_d < NECK_R + 0.05) {
			c = skin;
			cloth = 0.0;
		} else if (front && collar == 1 && z > 0.0 && y > vy - 0.02 && neck_d < NECK_R + 0.065) {
			c = shirt2;
		} else if (y > 1.44 && neck_d < NECK_R + 0.017) {
			c = shirt2;   // 라운드 칼라 고리
		}
		// 밑단 그늘
		c *= 1.0 - 0.12 * smoothstep(0.975, 0.93, y);
		// 등번호
		if (number_value > 0 && n.z < -0.25) {
			const float NH = 0.24;
			vec2 p = vec2(-x, y - 1.225) / NH;
			if (abs(p.x) < 0.8 && abs(p.y) < 0.62) {
				c = paint_number(c, sd_number(p, number_value), 0.06);
				cloth = 0.5;
			}
		}
		// 앞: 작은 번호(오른가슴) + 엠블럼(왼가슴)
		if (n.z > 0.35) {
			const float FH = 0.075;
			vec2 pf = vec2(x + 0.085, y - 1.335) / FH;
			if (number_value > 0 && abs(pf.x) < 0.9 && abs(pf.y) < 0.65) {
				c = paint_number(c, sd_number(pf, number_value), 0.07);
			}
			vec2 pc = vec2(x - 0.085, y - 1.34);
			// 방패: 위는 사각, 아래는 뾰족
			float sh = max(abs(pc.x) - 0.026 + max(-pc.y, 0.0) * 0.55, abs(pc.y) - 0.032);
			float aa2 = fwidth(sh);
			float cm = 1.0 - smoothstep(-aa2, aa2, sh);
			float cin = 1.0 - smoothstep(-aa2, aa2, sh + 0.006);
			c = mix(c, number_edge, cm * 0.85);
			c = mix(c, mix(shirt2, number_color, 0.35), cin);
		}
	} else if (y > 0.69) {
		c = shorts;
		cloth = 1.0;
		// 옆줄: 바깥쪽을 향한 면
		float zs = abs(z + 0.03);
		float aa = fwidth(zs);
		float st = (1.0 - smoothstep(0.02 - aa, 0.02 + aa, zs)) * step(0.4, n.x * sign(x)) * step(0.715, y);
		c = mix(c, shorts_trim, st);
		// 밑단 단
		c = mix(c, c * 0.82, smoothstep(0.715, 0.70, y));
		// 허리 밴드 그늘
		c *= 1.0 - 0.1 * smoothstep(0.91, 0.93, y);
	} else if (y > 0.52) {
		c = skin;
	} else if (y > 0.105) {
		c = socks;
		cloth = 1.0;
		// 위 접힌 단 + 두 줄 띠
		if (y > 0.47) {
			c = socks_trim;
			c *= 1.0 - 0.15 * smoothstep(0.49, 0.47, y);
		} else if ((y > 0.435 && y < 0.448) || (y > 0.41 && y < 0.423)) {
			c = socks_trim;
		}
		// 골지
		float ang = atan(n.z, n.x);
		c *= 0.97 + 0.03 * sin(ang * 22.0);
		// 발목 주름
		c *= 1.0 - 0.08 * smoothstep(0.17, 0.11, y);
	} else {
		c = boots;
		rough = 0.35;
		spec = 0.5;
		float lat = abs(n.x);
		// 측면 사선 줄(액센트)
		float sw = abs(y - 0.05 - 0.22 * (z + 0.02));
		if (lat > 0.45 && y > 0.025 && y < 0.09 && sw < 0.011 && z > -0.1) {
			c = boot_accent;
		}
		// 뒤꿈치 액센트
		if (z < -0.105 && y > 0.02) {
			c = boot_accent;
		}
		// 밑창
		if (y < 0.02) {
			c = mix(boots, boot_accent, 0.35) + vec3(0.06);
			rough = 0.8;
			spec = 0.2;
		}
	}
	// 천 음영: 큰 주름(허리·겨드랑이) + 잔주름
	if (cloth > 0.0) {
		float f1 = sin(y * 70.0 + sin(x * 23.0) * 2.4 + z * 9.0);
		float f2 = sin(x * 31.0 - y * 47.0);
		float fold = 0.045 * f1 * smoothstep(1.25, 0.95, y) + 0.025 * f2;
		c *= 1.0 + fold * cloth;
		rough = 0.9;
		spec = 0.15;
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = flash_color * flash;
	if (ghost > 0.0) {
		float stripe = step(0.5, fract((SCREEN_UV.y + TIME * 0.6) * 60.0));
		ALBEDO = mix(c, vec3(0.6, 0.9, 1.0), ghost * 0.6);
		EMISSION += vec3(0.3, 0.6, 1.0) * ghost * stripe * 0.6;
	}
}
