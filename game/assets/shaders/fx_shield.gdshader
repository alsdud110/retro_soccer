// 철벽 방어: 육각 격자 에너지 방패(세로 쿼드). appear = 아래→위 생성, ripple = 공 충돌 파문.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

// 사전곱 알파: occlusion 0 = 순수 가산(빛), 1 = 일반 혼합(색이 초록 잔디에 섞여 바래지 않게)
uniform float occlusion = 0.5;

// 역방향 smoothstep(edge0 > edge1 은 GLSL 미정의 동작 — 모바일 GPU 안전)
float ssr(float a, float b, float x) {
	return 1.0 - smoothstep(b, a, x);
}

uniform vec4 color : source_color = vec4(0.3, 1.0, 0.55, 1.0);
uniform vec4 color2 : source_color = vec4(0.85, 1.0, 0.9, 1.0);
uniform float alpha = 1.0;
uniform float appear = 1.0;
uniform float aspect = 1.4;
uniform float cells = 5.0;
uniform vec2 ripple_center = vec2(0.5, 0.5);
uniform float ripple_t = -1.0;

vec2 hex_local(vec2 uv) {
	const vec2 r = vec2(1.0, 1.7320508);
	vec2 h = r * 0.5;
	vec2 a = mod(uv, r) - h;
	vec2 b = mod(uv - h, r) - h;
	return dot(a, a) < dot(b, b) ? a : b;
}

float hex_dist(vec2 p) {
	p = abs(p);
	return max(dot(p, normalize(vec2(1.0, 1.7320508))), p.x);
}

void fragment() {
	vec2 uv = vec2(UV.x, 1.0 - UV.y);
	vec2 q = vec2(uv.x * aspect, uv.y) * cells;
	vec2 g = hex_local(q);
	vec2 cell_id = q - g;
	float d = hex_dist(g);
	float edge = smoothstep(0.40, 0.49, d);
	float shimmer = 0.5 + 0.5 * sin(TIME * 6.0 + dot(cell_id, vec2(3.1, 1.7)));
	// 판 가장자리 (둥근 사각형 느낌)
	float bx = min(uv.x, 1.0 - uv.x) * aspect;
	float by = min(uv.y, 1.0 - uv.y);
	float border = min(bx, by);
	float frame = ssr(0.07, 0.0, border);
	float mask = smoothstep(0.0, 0.03, border);
	// 생성 스캔
	float scan_line = ssr(0.06, 0.0, abs(uv.y - appear)) * step(appear, 0.999);
	mask *= step(uv.y, appear);
	// 파문
	float rip = 0.0;
	if (ripple_t >= 0.0) {
		float rd = distance(vec2(uv.x * aspect, uv.y), vec2(ripple_center.x * aspect, ripple_center.y));
		rip = ssr(0.1, 0.0, abs(rd - ripple_t * 1.5)) * (1.0 - ripple_t);
		rip += ssr(0.35, 0.0, rd) * (1.0 - ripple_t) * 0.8;
	}
	float fill = 0.07 + edge * (0.35 + 0.25 * shimmer) + frame * 0.7;
	float a = fill * mask + scan_line * 0.9 + rip * (0.5 + edge) * mask;
	float fa = clamp(a * alpha, 0.0, 1.0);
	ALBEDO = (mix(color.rgb, color2.rgb, clamp(frame + rip + scan_line, 0.0, 1.0))) * fa;
	ALPHA = fa * occlusion;
}
