// 바닥 고리 효과(평면 쿼드, UV 중심 기준).
// mode 0 = 퍼지는 충격파, 1 = 회전 소용돌이, 2 = 안으로 모이는 충전 고리.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

// 사전곱 알파: occlusion 0 = 순수 가산(빛), 1 = 일반 혼합(색이 초록 잔디에 섞여 바래지 않게)
uniform float occlusion = 0.5;

// 역방향 smoothstep(edge0 > edge1 은 GLSL 미정의 동작 — 모바일 GPU 안전)
float ssr(float a, float b, float x) {
	return 1.0 - smoothstep(b, a, x);
}

uniform vec4 color : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform vec4 color2 : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform int mode = 0;
uniform float progress = 0.0;
uniform float alpha = 1.0;
uniform float thickness = 0.08;
uniform float spin = 8.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = 0.0;
	vec3 c = color.rgb;
	if (mode == 0) {
		float e = 1.0 - pow(1.0 - progress, 3.0);
		float R = mix(0.12, 0.96, e);
		float w = thickness * (1.0 - 0.6 * progress);
		float ring = ssr(w, 0.0, abs(r - R));
		float hot = ssr(w * 0.35, 0.0, abs(r - R));
		float fill = ssr(R, R * 0.3, r) * 0.18;
		a = (ring + fill) * (1.0 - progress);
		c = mix(color.rgb, color2.rgb, hot * (1.0 - progress));
	} else if (mode == 1) {
		float ang = atan(p.y, p.x);
		float s = sin(ang * 3.0 + r * 10.0 - TIME * spin);
		float arms = smoothstep(0.35, 1.0, s);
		float band = smoothstep(0.2, 0.5, r) * ssr(1.0, 0.72, r);
		float rim = ssr(0.05, 0.0, abs(r - 0.86));
		a = arms * band * 0.85 + rim * 0.55;
		c = mix(color.rgb, color2.rgb, smoothstep(0.7, 1.0, s) * band * 0.5);
	} else {
		float R = mix(0.95, 0.08, progress);
		float ring = ssr(thickness, 0.0, abs(r - R));
		a = ring * smoothstep(0.0, 0.25, progress) + ssr(0.25, 0.0, r) * progress * 0.6;
		c = mix(color.rgb, color2.rgb, progress);
	}
	float fa = clamp(a * alpha, 0.0, 1.0);
	ALBEDO = (c) * fa;
	ALPHA = fa * occlusion;
}
