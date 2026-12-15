// 관중 띠: 계단 한 줄마다 세운 사각형에 앉은 사람(머리·몸통)과 빈 의자를 그린다.
// UV = (좌석 번호, 줄 번호 + 줄 안 위치[위 0]), COLOR = (팀 치우침, 대기 흐림, 그늘, -).
// 반복문 없음. excite가 높으면 들썩인다.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;

uniform float excite = 0.0;
uniform vec3 team_a : source_color = vec3(0.85, 0.1, 0.1);
uniform vec3 team_b : source_color = vec3(1.0, 0.85, 0.1);
uniform vec3 back_col : source_color = vec3(0.30, 0.30, 0.32);   // 뒤 줄 챌판과 맞춘 바탕
uniform vec3 seat_col : source_color = vec3(0.17, 0.22, 0.38);   // 빈 의자(남색 계열)
uniform vec3 haze_col : source_color = vec3(0.74, 0.78, 0.84);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 15731.743);
}

void fragment() {
	vec2 cell = floor(UV);
	vec2 f = fract(UV);
	float bias = COLOR.r;
	float haze = COLOR.g;
	float shade = COLOR.b;
	float r = hash(cell);
	float r2 = hash(cell + 17.0);
	float r3 = hash(cell + 51.0);
	vec3 col = back_col;
	// 빈 의자 등받이(아래쪽)
	float seat = step(0.55, f.y) * step(0.1, f.x) * step(f.x, 0.9);
	col = mix(col, seat_col, seat);
	if (r > 0.1) {
		vec3 shirt;
		if (r2 < 0.5) {
			shirt = (r3 < bias) ? team_b : team_a;
		} else {
			vec3 rc = vec3(hash(cell + 3.0), hash(cell + 7.0), hash(cell + 11.0));
			shirt = mix(rc, vec3(0.45), 0.5) * 0.9;   // 일반 관중은 차분한 색
		}
		float bob = (sin(TIME * (7.0 + r * 5.0) + r * 30.0) * 0.5 + 0.5) * excite * 0.14;
		float by = f.y + bob;
		float body = step(0.2, f.x) * step(f.x, 0.8) * step(0.42, by);
		vec2 hc = vec2(0.5, 0.26 - bob);
		float head = step(length((f - hc) * vec2(0.55, 0.9)), 0.1);   // 칸 0.55×0.9m 기준 반지름 0.1m
		vec3 skin = mix(vec3(0.88, 0.7, 0.55), vec3(0.42, 0.29, 0.2), step(0.75, r3));
		if (!FRONT_FACING) {
			skin = vec3(0.12, 0.09, 0.07);   // 뒤에서 보면 머리카락
		}
		col = mix(col, shirt, body);
		col = mix(col, skin * 0.9, head);
		// 응원 깃발(흥분할 때)
		if (r > 0.96 && excite > 0.3) {
			col = mix(col, team_a, step(f.y, 0.35) * step(abs(f.x - 0.5), 0.45));
		}
	}
	col *= 1.0 - 0.45 * shade;
	col = mix(col, haze_col, clamp(haze, 0.0, 1.0));
	ALBEDO = col;
	EMISSION = col * 0.15;   // 역광 스탠드도 읽히게
	ROUGHNESS = 1.0;
}
