// 관중 띠: 계단 한 줄마다 세운 사각형에 픽셀 관중 아틀라스(assets/stadium/crowd, 8 외형 × 4 자세)를 좌석마다 골라 붙인다.
// UV = (좌석 번호, 줄 번호 + 줄 안 위치[위 0]), COLOR = (팀 치우침, 대기 흐림, 그늘, -).
// 자세 행: 0 앉음, 1 박수, 2 만세, 3 머플러. 칸은 정사각이라 가운데 crop만큼만 좌석 폭에 쓴다.
// 팀 팬은 팀 색에 가까운 외형 열(team_a_cols/team_b_cols, stadium.gd가 고름)에서만 뽑는다. 알파 잘라내기.
// excite가 높을수록 일어나는 좌석이 늘고 자세 교대 + 들썩임.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float cols = 8.0;
uniform float frames = 4.0;
uniform vec2 cell_px = vec2(128.0, 128.0);
uniform float crop = 0.62;
uniform vec2 team_a_cols = vec2(0.0, 1.0);
uniform vec2 team_b_cols = vec2(2.0, 3.0);
uniform float excite = 0.0;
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
	if (r < empty_frac) {
		discard;   // 빈 자리
	}
	float c = floor(r4 * 7.999);
	if (r2 < team_frac) {
		vec2 tc = r3 < bias ? team_b_cols : team_a_cols;
		c = r4 < 0.5 ? tc.x : tc.y;
	}
	// 프레임: 흥분한 좌석은 일어나 2↔3 교대, 나머지는 가끔 박수
	float fr = 0.0;
	float bob = 0.0;
	float t = TIME * (1.6 + 1.6 * r5) + r3 * 20.0;
	if (r5 < excite * 1.05 - 0.05) {
		fr = 2.0 + mod(floor(t), 2.0);
		bob = floor(abs(sin(t * 3.14159)) * 3.0 * excite + 0.5) * 0.03;
	} else if (fract(TIME * 0.11 + r4 * 7.0) > 0.93 - excite * 0.3) {
		fr = 1.0;
	}
	float fy = clamp(f.y + bob, 0.0, 1.0 - 0.5 / cell_px.y);
	vec2 auv = vec2((c + 0.5 + (f.x - 0.5) * crop) / cols, (fr + fy) / frames);
	vec2 scale = vec2(crop / cols, 1.0 / frames);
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
