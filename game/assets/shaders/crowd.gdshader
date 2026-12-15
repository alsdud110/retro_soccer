// 관중 띠: 계단 한 줄마다 세운 사각형에 저해상도 픽셀 관중 아틀라스(stadium.gd가 만든다)를 좌석마다 골라 붙인다.
// UV = (좌석 번호, 줄 번호 + 줄 안 위치[위 0]), COLOR = (팀 치우침, 대기 흐림, 그늘, -).
// 아틀라스: 가로 cols 칸(0..23 A팀 팬, 24..47 B팀 팬, 48..61 일반, 62..63 빈 의자) × 세로 4 프레임
//   (0 앉음, 1 박수, 2 일어나 팔 듦, 3 머플러·깃발·손 흔들기). 알파 잘라내기(불투명 패스, 섞기 없음).
// excite가 높을수록 일어나는 좌석이 늘고 프레임 교대 + 들썩임.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float cols = 64.0;
uniform float frames = 4.0;
uniform vec2 cell_px = vec2(16.0, 32.0);
uniform float excite = 0.0;
uniform vec3 team_a : source_color = vec3(0.85, 0.1, 0.1);   // (아틀라스에 이미 구워짐, 호환용)
uniform vec3 team_b : source_color = vec3(1.0, 0.85, 0.1);
uniform vec3 haze_col : source_color = vec3(0.74, 0.78, 0.84);
uniform float empty_frac = 0.05;
uniform float team_frac = 0.5;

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
	float r4 = hash(cell + 93.0);
	float r5 = hash(cell + 7.7);
	// 칸(인물) 고르기
	float c;
	if (r < empty_frac) {
		c = 62.0 + step(0.5, r2);
	} else if (r2 < team_frac) {
		c = (r3 < bias ? 24.0 : 0.0) + floor(r4 * 23.999);
	} else {
		c = 48.0 + floor(r4 * 13.999);
	}
	// 프레임: 흥분한 좌석은 일어나 2↔3 교대, 나머지는 가끔 박수
	float fr = 0.0;
	float bob = 0.0;
	float t = TIME * (1.6 + 1.6 * r5) + r3 * 20.0;
	if (r5 < excite * 1.05 - 0.05) {
		fr = 2.0 + mod(floor(t), 2.0);
		bob = floor(abs(sin(t * 3.14159)) * 3.0 * excite + 0.5) / cell_px.y;
	} else if (fract(TIME * 0.11 + r4 * 7.0) > 0.93 - excite * 0.3) {
		fr = 1.0;
	}
	float fy = clamp(f.y + bob, 0.0, 1.0 - 0.5 / cell_px.y);
	vec2 auv = vec2((c + f.x) / cols, (fr + fy) / frames);
	vec2 scale = vec2(1.0 / cols, 1.0 / frames);
	vec2 dx = dFdx(UV) * scale;
	vec2 dy = dFdy(UV) * scale;
	vec4 tx = textureGrad(atlas, auv, dx, dy);
	// 밉맵에서 알파가 옅어져 사람이 사라지지 않게(멀수록 알파를 키움)
	vec2 ts = vec2(cols, frames) * cell_px;
	float lod = log2(max(max(length(dx * ts), length(dy * ts)), 1.0));
	float a = tx.a * (1.0 + lod * 0.3);
	vec3 col = tx.rgb;
	if (!FRONT_FACING) {
		col = col * 0.35 + vec3(0.04);   // 뒤에서 보면 어두운 뒷모습
	}
	col *= 0.86 * (1.0 - 0.5 * shade);
	col = mix(col, haze_col, clamp(haze, 0.0, 1.0));
	ALBEDO = col;
	EMISSION = col * 0.15;   // 역광 스탠드도 읽히게
	ROUGHNESS = 1.0;
	ALPHA = a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
