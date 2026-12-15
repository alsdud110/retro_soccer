// 관중석: 경사면 UV를 좌석 칸으로 나눠 사람(머리·옷)을 그린다. excite가 높으면 들썩인다.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;

uniform vec2 seats = vec2(120.0, 14.0);   // 가로 칸 수, 세로 줄 수
uniform float excite = 0.0;
uniform vec3 team_a : source_color = vec3(0.85, 0.1, 0.1);
uniform vec3 team_b : source_color = vec3(1.0, 0.85, 0.1);
uniform vec3 concrete : source_color = vec3(0.42, 0.42, 0.46);
uniform float side_bias = 0.5;   // 0이면 A팀 팬, 1이면 B팀 팬 위주

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 15731.743);
}

void fragment() {
	vec2 g = UV * seats;
	vec2 cell = floor(g);
	vec2 f = fract(g);
	float r = hash(cell);
	float r2 = hash(cell + 17.0);
	float r3 = hash(cell + 51.0);
	// 계단: 칸 아래쪽 20%는 좌석 단 콘크리트
	vec3 col = concrete * (0.8 + 0.2 * f.y);
	float bob = (sin(TIME * (7.0 + r * 5.0) + r * 30.0) * 0.5 + 0.5) * excite * 0.22;
	bool present = r > 0.12;
	if (present) {
		vec3 shirt;
		float pick = r2;
		if (pick < 0.55) {
			shirt = (r3 < side_bias) ? team_b : team_a;
		} else {
			shirt = vec3(hash(cell + 3.0), hash(cell + 7.0), hash(cell + 11.0)) * 0.8 + 0.1;
		}
		// 몸통(칸 아래쪽부터), 머리(위쪽 원)
		float by = f.y + bob;   // UV.y 위쪽이 0 → 아래로 증가
		float body = step(0.18, f.x) * step(f.x, 0.82) * step(0.55, by) * step(by, 1.05);
		vec2 hc = vec2(0.5, 0.38) - vec2(0.0, bob);
		float head = step(length((f - hc) * vec2(1.0, 1.1)), 0.17);
		vec3 skin = mix(vec3(0.95, 0.78, 0.62), vec3(0.45, 0.3, 0.2), step(0.75, r3));
		col = mix(col, shirt, body);
		col = mix(col, skin, head);
		// 깃발·응원 도구 가끔
		if (r > 0.97 && excite > 0.3) {
			col = mix(col, team_a, step(f.y, 0.3));
		}
	}
	ALBEDO = col;
	EMISSION = col * 0.35;
	ROUGHNESS = 1.0;
}
