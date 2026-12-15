// 골망: 격자 알파 + 골이 들어가면 부풀어 오른다(bulge, hit_pos).
shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_opaque;

uniform float cells = 12.0;
uniform vec2 size = vec2(4.0, 2.4);
uniform float bulge = 0.0;
uniform vec3 hit_local = vec3(0.0);
uniform vec3 bulge_dir = vec3(1.0, 0.0, 0.0);

void vertex() {
	float d = length(VERTEX - hit_local);
	VERTEX += bulge_dir * bulge * exp(-d * d * 0.6);
}

void fragment() {
	vec2 g = UV * size * cells / 2.0;
	vec2 f = abs(fract(g) - 0.5);
	float aa = fwidth(g.x) * 1.2;
	float line = 1.0 - smoothstep(0.5 - 0.09 - aa, 0.5 - 0.09 + aa, max(f.x, f.y));
	ALBEDO = vec3(0.96);
	ALPHA = line * 0.9;
	ALPHA_SCISSOR_THRESHOLD = 0.35;
}
