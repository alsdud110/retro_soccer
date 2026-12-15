// 잔디 + 경기장 선(셰이더로 그려 해상도와 무관하게 선명). 월드 좌표 x=길이, z=폭.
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
uniform float line_w = 0.13;
uniform vec3 grass_a : source_color = vec3(0.20, 0.50, 0.17);
uniform vec3 grass_b : source_color = vec3(0.24, 0.58, 0.20);
uniform vec3 outside : source_color = vec3(0.17, 0.42, 0.15);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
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
	bool inside = abs(p.x) <= hl + 0.5 && abs(p.y) <= hw + 0.5;
	// 잔디 깎은 줄무늬 + 거친 점 무늬
	float band = mod(floor((p.x + hl) / (pitch_l / 12.0)), 2.0);
	vec3 g = mix(grass_a, grass_b, band);
	if (!inside) {
		g = outside;
	}
	float n = hash(floor(p * 4.0)) * 0.08 + hash(floor(p * 1.3)) * 0.05;
	g *= 0.94 + n;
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
		vec2 sp = vec2(gx - sx * spot, 0.0);
		l = max(l, 1.0 - smoothstep(0.13 - aa, 0.13 + aa, length(p - sp)));
		// 페널티 아크(박스 밖 부분만)
		float arc = seg(length(p - sp) - 5.0, aa);
		if ((p.x - (gx - sx * box_depth)) * sx < 0.0) {
			l = max(l, arc);
		}
		// 코너 아크
		for (int t = -1; t <= 1; t += 2) {
			vec2 c = vec2(gx, float(t) * hw);
			float ca = seg(length(p - c) - 1.0, aa);
			if (abs(p.x) <= hl && abs(p.y) <= hw) {
				l = max(l, ca);
			}
		}
	}
	vec3 col = mix(g, vec3(0.95, 0.96, 0.93), l);
	ALBEDO = col;
	ROUGHNESS = 0.95;
}
