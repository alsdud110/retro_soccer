// 선수 유니폼 셰이더. 정점 색(COLOR.rgb)에 바인드 포즈 좌표를 넣어 두고,
// 픽셀마다 부위(머리카락·피부·상의·소매·하의·양말·축구화·장갑)를 판정해 팀 색을 칠한다.
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_back;

uniform vec3 shirt : source_color = vec3(0.1, 0.3, 0.9);
uniform vec3 shirt2 : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 shorts : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 socks : source_color = vec3(0.1, 0.3, 0.9);
uniform vec3 boots : source_color = vec3(0.08, 0.08, 0.08);
uniform vec3 skin : source_color = vec3(0.93, 0.74, 0.58);
uniform vec3 hair : source_color = vec3(0.12, 0.08, 0.05);
uniform vec3 gloves : source_color = vec3(0.93, 0.74, 0.58);
uniform int pattern = 0; // 0 단색, 1 세로 줄무늬, 2 가로 줄무늬
uniform float flash = 0.0; // 필살기 발광
uniform vec3 flash_color : source_color = vec3(1.0, 0.8, 0.2);
uniform float ghost = 0.0;

varying vec3 rest;

void vertex() {
	rest = vec3(COLOR.r * 2.0 - 1.0, COLOR.g * 2.0, COLOR.b - 0.5);
}

void fragment() {
	float x = rest.x;
	float ax = abs(x);
	float y = rest.y;
	float z = rest.z;
	vec3 c = skin;
	float rough = 0.85;
	if (y > 1.745 || (y > 1.58 && z < -0.035 && ax < 0.13)) {
		c = hair;
	} else if (y > 1.49 && ax < 0.13) {
		c = skin;
	} else if (ax > 0.215 && y > 1.2) {
		// 팔 (T 포즈)
		if (ax < 0.40) {
			c = shirt2;
		} else if (ax > 0.70) {
			c = gloves;
		} else {
			c = skin;
		}
	} else if (y > 0.93) {
		c = shirt;
		if (pattern == 1 && mod(floor((x + 1.0) * 14.0), 2.0) < 1.0) {
			c = shirt2;
		} else if (pattern == 2 && mod(floor(y * 14.0), 2.0) < 1.0) {
			c = shirt2;
		}
		if (y > 1.455) {
			c = shirt2; // 칼라
		}
	} else if (y > 0.69) {
		c = shorts;
	} else if (y > 0.52) {
		c = skin;
	} else if (y > 0.105) {
		c = socks;
		if (y > 0.46) {
			c = shirt2; // 양말 띠
		}
	} else {
		c = boots;
		rough = 0.4;
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = 0.25;
	EMISSION = flash_color * flash;
	if (ghost > 0.0) {
		float stripe = step(0.5, fract((SCREEN_UV.y + TIME * 0.6) * 60.0));
		ALBEDO = mix(c, vec3(0.6, 0.9, 1.0), ghost * 0.6);
		EMISSION += vec3(0.3, 0.6, 1.0) * ghost * stripe * 0.6;
	}
}
