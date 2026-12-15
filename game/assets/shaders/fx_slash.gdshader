// 베기 호(부채꼴 띠 메시). UV.x = 호 진행(0..1), UV.y = 안(0)→밖(1).
// progress 0..1 동안 칼끝이 호를 따라 지나가며 뒤로 꼬리가 사라진다.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

// 사전곱 알파: occlusion 0 = 순수 가산(빛), 1 = 일반 혼합(색이 초록 잔디에 섞여 바래지 않게)
uniform float occlusion = 0.5;

// 역방향 smoothstep(edge0 > edge1 은 GLSL 미정의 동작 — 모바일 GPU 안전)
float ssr(float a, float b, float x) {
	return 1.0 - smoothstep(b, a, x);
}

uniform vec4 color : source_color = vec4(1.0, 0.2, 0.28, 1.0);
uniform vec4 color2 : source_color = vec4(1.0, 0.92, 0.92, 1.0);
uniform float progress = 0.0;
uniform float alpha = 1.0;

void fragment() {
	float head = progress * 1.35;
	float u = UV.x;
	float behind = head - u;
	float tail = ssr(0.65, 0.0, behind) * step(0.0, behind);
	float v = UV.y;
	// 바깥쪽이 날카롭고 안쪽은 부드럽게
	float prof = smoothstep(0.0, 0.7, v) * ssr(1.0, 0.85, v);
	float core = smoothstep(0.75, 0.92, v) * ssr(1.0, 0.93, v);
	float fade = 1.0 - smoothstep(0.6, 1.0, progress);
	float fa = clamp((prof * 0.8 + core) * tail * fade * alpha, 0.0, 1.0);
	ALBEDO = (mix(color.rgb, color2.rgb, core * tail)) * fa;
	ALPHA = fa * occlusion;
}
