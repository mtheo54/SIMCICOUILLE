shader_type spatial;
// Champignon atomique : surface bosselée (bruit qui déplace les sommets), qui passe du feu blanc-orangé
// à la fumée grise en refroidissant (chaleur de 1 à 0).
render_mode cull_back, shadows_disabled;

uniform float chaleur = 1.0;
uniform float bosses = 0.1;
uniform float eclat = 1.0;
uniform sampler2D bruit : filter_linear_mipmap, repeat_enable;
varying float n;

void vertex() {
	n = textureLod(bruit, UV * vec2(3.0, 2.0) + vec2(TIME * 0.02, -TIME * 0.05), 0.0).r;
	VERTEX += NORMAL * (n - 0.5) * bosses * 2.0;
}

void fragment() {
	float m = texture(bruit, UV * vec2(6.0, 4.0) - vec2(0.0, TIME * 0.08)).r;
	float k = clamp(n * 0.6 + m * 0.6, 0.0, 1.0);
	vec3 fumee = mix(vec3(0.16, 0.14, 0.13), vec3(0.5, 0.45, 0.4), k);
	vec3 feu = mix(vec3(1.0, 0.3, 0.04), vec3(1.0, 0.85, 0.45), k);
	float c = clamp(chaleur * (0.7 + k * 0.6), 0.0, 1.0);
	ALBEDO = mix(fumee, feu * 0.4, c);
	EMISSION = feu * c * c * 5.0 * (0.3 + k) * eclat;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
