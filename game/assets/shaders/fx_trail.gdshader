// 필살 슛 불꽃 꼬리 리본. UV.x = 머리(0) → 꼬리(1), UV.y = 폭(0..1).
// 사전곱 알파 혼합, 절차 노이즈로 일렁이는 불꽃 가장자리. 텍스처 없음(모바일).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

// 사전곱 알파: occlusion 0 = 순수 가산(빛), 1 = 일반 혼합(색이 초록 잔디에 섞여 바래지 않게)
uniform float occlusion = 0.5;

uniform vec4 core_color : source_color = vec4(1.0, 0.96, 0.82, 1.0);
uniform vec4 edge_color : source_color = vec4(1.0, 0.38, 0.04, 1.0);
uniform float intensity = 1.0;
uniform float flame = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float u = UV.x;
	float v = abs(UV.y * 2.0 - 1.0);
	float n = vnoise(vec2(u * 7.0 - TIME * 10.0, UV.y * 3.0 + TIME * 1.7)) * 0.6
		+ vnoise(vec2(u * 15.0 - TIME * 17.0, UV.y * 6.0)) * 0.4;
	// 꼬리로 갈수록 가장자리가 노이즈로 찢어진다
	float rag = mix(1.0, 0.45 + 0.75 * n, flame * smoothstep(0.05, 0.6, u));
	float body = 1.0 - smoothstep(0.35 * rag, rag, v);
	float core = pow(max(1.0 - v * 1.8, 0.0), 2.0) * pow(1.0 - u, 2.0);
	float along = pow(1.0 - u, 1.3);
	vec3 edge = mix(edge_color.rgb, vec3(0.75, 0.08, 0.02), smoothstep(0.2, 0.9, u));
	vec3 c = mix(edge, core_color.rgb, clamp(core * 1.6, 0.0, 1.0));
	float fa = clamp(body * along * (0.55 + 0.6 * n) + core, 0.0, 1.0);
	ALBEDO = (c * intensity) * fa;
	ALPHA = fa * occlusion;
}
