// 잔디 + 경기장 선 + 바깥 트랙(셰이더로 그려 해상도와 무관하게 선명). 월드 좌표 x=길이, z=폭.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform float pitch_l = 64.0;
uniform float pitch_w = 40.0;
uniform float box_depth = 12.0;
uniform float box_hw = 12.0;
uniform float six_depth = 4.0;
uniform float six_hw = 6.5;
uniform float circle_r = 6.0;
uniform float spot = 8.5;
uniform float arc_r = 5.0;
uniform float line_w = 0.12;
uniform float stripes = 12.0;                 // 길이 방향 깎은 줄 수
uniform vec2 grass_half = vec2(36.0, 23.0);   // 잔디가 끝나는 곳(광고판 뒤)
// 중계 화면 잔디: 맑은 초록(올리브·갈색 기운 줄임), 깎은 줄은 명도 차이로만
uniform vec3 grass_a : source_color = vec3(0.19, 0.36, 0.12);
uniform vec3 grass_b : source_color = vec3(0.245, 0.44, 0.155);
uniform vec3 grass_dry : source_color = vec3(0.30, 0.44, 0.16);   // 마른 곳 = 노란 초록(갈색 아님)
uniform vec3 worn : source_color = vec3(0.34, 0.40, 0.21);
uniform vec3 apron : source_color = vec3(0.46, 0.30, 0.24);
uniform vec3 line_col : source_color = vec3(0.92, 0.93, 0.90);
uniform float sheen = 0.2;    // 보는 방향에 따른 줄무늬 강조(잔디결 반사)
// 잔디 타일(반복, 밝기·색 결만 곱한다) + 골문 앞·센터 마모 데칼(한 번만, clamp)
uniform sampler2D grass_tile : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D goal_wear : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D center_wear : source_color, filter_linear_mipmap, repeat_disable;
uniform float tile_m = 4.0;        // 타일 한 장 크기(m)
uniform float tile_gain = 1.5;     // 타일 결 강조(원본 대비가 낮다)
uniform float decal_gain = 0.8;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float seg(float d, float aa) {
	return 1.0 - smoothstep(line_w * 0.5 - aa, line_w * 0.5 + aa, abs(d));
}

// 축 정렬 사각형 테두리
float rect(vec2 p, vec2 lo, vec2 hi, float aa) {
	float l = 0.0;
	if (p.y >= lo.y - line_w && p.y <= hi.y + line_w) {
		l = max(l, seg(p.x - lo.x, aa));
		l = max(l, seg(p.x - hi.x, aa));
	}
	if (p.x >= lo.x - line_w && p.x <= hi.x + line_w) {
		l = max(l, seg(p.y - lo.y, aa));
		l = max(l, seg(p.y - hi.y, aa));
	}
	return l;
}

void fragment() {
	vec2 p = wpos.xz;
	float aa = max(fwidth(p.x), fwidth(p.y)) * 0.75;
	float hl = pitch_l * 0.5;
	float hw = pitch_w * 0.5;
	// 큰 얼룩(색 변화)·중간 얼룩·잔결(가까이서만)
	float n1 = vnoise(p * 0.06);
	float n2 = vnoise(p * 0.27 + 7.3);
	float n3 = vnoise(vec2(p.x * 9.0, p.y * 2.2));          // 깎은 방향 잔디결
	float fine = mix(n3, 0.5, smoothstep(0.03, 0.12, aa));   // 멀면 평균으로
	// 깎은 줄무늬(경계는 부드럽게)
	float sw = pitch_l / stripes;
	float sp = (p.x + hl) / sw;
	float tri = abs(fract(sp * 0.5) - 0.5) * 2.0;
	float ew = fwidth(sp) + 0.015;
	float band = smoothstep(0.5 - ew, 0.5 + ew, tri);
	// 깎은 방향이 줄마다 반대: 카메라가 x 방향으로 비스듬히 볼수록 대비가 커진다
	vec3 vdir = normalize(wpos - CAMERA_POSITION_WORLD);
	float k = 1.0 + sheen * abs(vdir.x);
	vec3 mid = (grass_a + grass_b) * 0.5;
	vec3 g = mid + (mix(grass_a, grass_b, band) - mid) * k;
	g = mix(g, grass_dry, smoothstep(0.5, 0.95, n1) * 0.25);
	g *= 0.94 + 0.08 * n1 + 0.05 * n2 + 0.08 * (fine - 0.5);
	// 잔디 타일 결: 평균색(마지막 밉)으로 나눠 기존 색은 유지
	vec3 tl = texture(grass_tile, p / tile_m).rgb;
	vec3 tm = textureLod(grass_tile, vec2(0.5), 10.0).rgb;
	g *= max(vec3(1.0) + (tl / max(tm, vec3(0.01)) - 1.0) * tile_gain, vec3(0.0));
	// 닳은 곳: 페널티 점(절차) + 골문 앞·센터 서클(데칼, 이미지 가로 = 골라인 방향)
	float wear = 0.0;
	vec4 dc = vec4(0.0);
	for (int s = -1; s <= 1; s += 2) {
		float gx = float(s) * hl;
		wear = max(wear, (1.0 - smoothstep(0.3, 1.6, length(p - vec2(gx - float(s) * spot, 0.0)))) * 0.7);
		vec2 du = vec2(p.y / (six_hw * 2.2), (p.x - (gx - float(s) * six_depth * 0.45)) / (six_depth * 2.6)) + 0.5;
		vec4 d = texture(goal_wear, du);
		dc = mix(dc, d, d.a);
	}
	vec4 cw = texture(center_wear, p / (circle_r * 1.6) + 0.5);
	dc = mix(dc, cw, cw.a);
	wear = clamp(wear * (0.5 + 0.8 * n2), 0.0, 1.0);
	g = mix(g, worn * (0.92 + 0.16 * n3), wear * 0.45);
	g = mix(g, dc.rgb, clamp(dc.a * decal_gain, 0.0, 1.0));
	// 광고판 뒤: 트랙
	bool on_grass = abs(p.x) <= grass_half.x && abs(p.y) <= grass_half.y;
	if (!on_grass) {
		g = apron * (0.93 + 0.08 * n2 + 0.04 * (fine - 0.5));
	}
	// 선
	float l = rect(p, vec2(-hl, -hw), vec2(hl, hw), aa);
	if (abs(p.y) <= hw) {
		l = max(l, seg(p.x, aa));
	}
	l = max(l, seg(length(p) - circle_r, aa));
	l = max(l, 1.0 - smoothstep(0.15 - aa, 0.15 + aa, length(p)));
	for (int s = -1; s <= 1; s += 2) {
		float sx = float(s);
		float gx = sx * hl;
		vec2 lo = vec2(min(gx, gx - sx * box_depth), -box_hw);
		vec2 hi = vec2(max(gx, gx - sx * box_depth), box_hw);
		l = max(l, rect(p, lo, hi, aa));
		vec2 lo2 = vec2(min(gx, gx - sx * six_depth), -six_hw);
		vec2 hi2 = vec2(max(gx, gx - sx * six_depth), six_hw);
		l = max(l, rect(p, lo2, hi2, aa));
		vec2 sp2 = vec2(gx - sx * spot, 0.0);
		l = max(l, 1.0 - smoothstep(0.13 - aa, 0.13 + aa, length(p - sp2)));
		// 페널티 아크(박스 밖 부분만)
		if ((p.x - (gx - sx * box_depth)) * sx < 0.0) {
			l = max(l, seg(length(p - sp2) - arc_r, aa));
		}
		// 코너 아크
		if (abs(p.x) <= hl && abs(p.y) <= hw) {
			l = max(l, seg(length(p - vec2(gx, -hw)) - 1.0, aa));
			l = max(l, seg(length(p - vec2(gx, hw)) - 1.0, aa));
		}
	}
	vec3 lc = line_col * (0.94 + 0.06 * n2);
	ALBEDO = mix(g, lc, l * 0.95);
	ROUGHNESS = 0.95;
}
