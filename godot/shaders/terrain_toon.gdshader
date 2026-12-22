shader_type spatial;
// Terrain du monde du dessus : facettes plates (une couleur par triangle, donnée par le générateur),
// éclairage dessin animé en deux aplats comme les personnages, léger grain peint.

uniform vec4 teinte_ombre : source_color = vec4(0.42, 0.36, 0.62, 1.0);
uniform float grain = 0.05;

varying vec3 p_monde;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	p_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));      // couleurs des sommets en sRGB
	float n = hash(floor(p_monde.xz * 1.5)) * 0.6 + hash(floor(p_monde.xz * 0.4)) * 0.4;
	c *= 1.0 - grain + 2.0 * grain * n;
	ALBEDO = c;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}

void light() {
	float d = dot(NORMAL, LIGHT);
	float ombre = smoothstep(0.35, 0.55, ATTENUATION);
	float clair = smoothstep(0.0, 0.08, d) * ombre;
	float plein = smoothstep(0.45, 0.55, d) * ombre;
	vec3 l = LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += l * mix(teinte_ombre.rgb * 0.6 + 0.08, vec3(1.0), clair * 0.75 + plein * 0.25);
}
