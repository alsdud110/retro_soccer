// 축구공: 정이십면체 꼭짓점 12개 방향 근처를 검은 오각형으로 칠한다(근사).
shader_type spatial;
render_mode diffuse_lambert;

uniform float glow = 0.0;

varying vec3 lp;

void vertex() {
	lp = normalize(VERTEX);
}

void fragment() {
	const float P = 1.61803398875;
	vec3 vs[12] = vec3[](
		vec3(0, 1, P), vec3(0, -1, P), vec3(0, 1, -P), vec3(0, -1, -P),
		vec3(1, P, 0), vec3(-1, P, 0), vec3(1, -P, 0), vec3(-1, -P, 0),
		vec3(P, 0, 1), vec3(-P, 0, 1), vec3(P, 0, -1), vec3(-P, 0, -1));
	float m = -1.0;
	for (int i = 0; i < 12; i++) {
		m = max(m, dot(lp, normalize(vs[i])));
	}
	float black = smoothstep(0.905, 0.915, m);
	vec3 c = mix(vec3(0.97), vec3(0.06), black);
	ALBEDO = mix(c, vec3(1.0, 0.55, 0.1), glow * 0.6);
	ROUGHNESS = 0.45;
	EMISSION = vec3(1.0, 0.5, 0.1) * glow * 2.0;
}
