// 필살기 잔상(스켈레톤 자세를 구운 메시용). 윤곽광 + 깜빡임 + 주사선.
// split = 화면 공간 미세 이동(색수차 분리용, next_pass 와 반대 방향).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_never, shadows_disabled;

// 사전곱 알파: occlusion 0 = 순수 가산(빛), 1 = 일반 혼합(색이 초록 잔디에 섞여 바래지 않게)
uniform float occlusion = 0.5;

uniform vec4 color : source_color = vec4(0.35, 0.8, 1.0, 1.0);
uniform float alpha = 0.5;
uniform float flicker = 0.0;
uniform float scan = 0.0;
uniform float seed = 0.0;
uniform vec2 split = vec2(0.0);

float hash1(float x) {
	return fract(sin(x * 91.345 + seed * 17.13) * 43758.5453);
}

void vertex() {
	if (split != vec2(0.0)) {
		vec3 off_w = (INV_VIEW_MATRIX * vec4(split, 0.0, 0.0)).xyz;
		VERTEX += transpose(mat3(MODEL_MATRIX)) * off_w;
	}
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	float a = 0.22 + rim * 0.95;
	float f = mix(1.0, 0.25 + 0.75 * step(0.35, hash1(floor(TIME * 22.0))), flicker);
	float s = mix(1.0, 0.65 + 0.35 * sin(FRAGCOORD.y * 1.3 + TIME * 30.0), scan);
	float fa = clamp(a * alpha * f * s, 0.0, 1.0);
	ALBEDO = (color.rgb) * fa;
	ALPHA = fa * occlusion;
}
