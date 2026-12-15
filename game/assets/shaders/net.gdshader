// 골망: 밉맵 그물 질감(반투명 섞기) + 멀거나 해상도가 낮으면 평균 반투명 흰색으로 섞어 깜빡임을 없앤다.
// 골이 들어가면 부풀어 오른다(bulge, hit_local).
shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_opaque, blend_mix;

uniform sampler2D net_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float cells_per_m = 7.0;
uniform float tile_cells = 8.0;   // 타일 한 장의 그물 칸 수
uniform float alpha_gain = 2.0;   // 타일 선이 가늘어 진하게
uniform float coverage = 0.24;   // 그물 질감 평균 알파(멀리서 수렴값)
uniform vec2 size = vec2(4.0, 2.4);
uniform float bulge = 0.0;
uniform vec3 hit_local = vec3(0.0);
uniform vec3 bulge_dir = vec3(1.0, 0.0, 0.0);

void vertex() {
	float d = length(VERTEX - hit_local);
	VERTEX += bulge_dir * bulge * exp(-d * d * 0.6);
}

void fragment() {
	vec2 g = UV * size * cells_per_m;
	float a = min(texture(net_tex, g / tile_cells).a * alpha_gain, 1.0);
	// 화면에서 한 칸이 약 2px보다 작아지면 평균값으로
	float cpp = max(length(dFdx(g)), length(dFdy(g)));
	a = mix(a, coverage, smoothstep(0.25, 0.5, cpp));
	ALBEDO = vec3(0.93, 0.93, 0.92);
	ALPHA = a * 0.92;
}
