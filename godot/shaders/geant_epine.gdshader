shader_type spatial;
render_mode cull_disabled;
// Les épines et plaques du dos : chaque exemplaire connaît sa place sur le corps (INSTANCE_CUSTOM : anneau, angle, taille, hasard)
#include "res://shaders/geant.gdshaderinc"
#include "res://shaders/devant.gdshaderinc"
uniform vec3 couleur : source_color = vec3(0.03, 0.03, 0.05);
uniform vec3 pointe : source_color = vec3(0.6, 0.05, 0.08);
uniform float metal = 0.0;
uniform float lueur = 0.0;
varying float k;
varying float h;
void vertex() {
	float u = INSTANCE_CUSTOM.x, a = INSTANCE_CUSTOM.y, s = INSTANCE_CUSTOM.z;
	mat3 r = repere_de(u);
	vec3 n = r[0] * sin(a) + r[1] * cos(a);
	vec3 t = r[0] * cos(a) - r[1] * sin(a);
	float ra = rayon_de(u);
	s *= ra / 34.0;
	h = VERTEX.y;
	k = INSTANCE_CUSTOM.w;
	vec3 p = VERTEX;
	p.z -= p.y * p.y * (0.5 + 0.25 * k + 0.08 * sin(TIME * 1.3 + u * 1.7));   // couchées vers la queue, elles respirent
	mat3 b = mat3(t, n, r[2]);
	VERTEX = centre_de(u) + n * (ra - 0.6) + b * (p * s);
	NORMAL = normalize(b * NORMAL);
}
void fragment() {
	DEVANT
	if (!IN_SHADOW_PASS && distance(CAMERA_POSITION_WORLD, heros_camera) < 0.6 && length(VERTEX) < 5.0) discard;   // collée à la caméra : on ne verrait qu'elle
	float b = smoothstep(0.45, 1.0, h);
	ALBEDO = mix(couleur * (0.8 + 0.5 * k), pointe, b * 0.85);
	METALLIC = metal;
	ROUGHNESS = 0.5;
	EMISSION = pointe * b * lueur;
}
