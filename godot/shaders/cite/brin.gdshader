shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/devant.gdshaderinc"
#include "res://shaders/cite/commun.gdshaderinc"
// Herbes, roseaux et feuilles de bambou : du pied sombre à la pointe claire, couchés par le vent ; lueur : la pointe éclaire.
uniform vec3 pied : source_color = vec3(0.03, 0.05, 0.02);
uniform vec3 pointe : source_color = vec3(0.3, 0.42, 0.16);
uniform vec3 lueur : source_color = vec3(0.0);
uniform float vent = 1.0;
varying vec3 pm;
varying float al;
void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	al = hach(floor(pm.xz * 5.0));
	float t = TIME * 1.5 + pm.x * 0.3 + pm.z * 0.23;
	float a = vent * max(VERTEX.y, 0.0) * 0.12;
	VERTEX.x += (sin(t) + 0.35 * sin(t * 3.1 + al * 6.0)) * a;
	VERTEX.z += cos(t * 0.8 + al * 2.0) * a * 0.6;
}
void fragment() {
	DEVANT
	vec4 q = quartier(pm);
	float u = clamp(UV.y, 0.0, 1.0);
	vec3 c = mix(pied, pointe, u) * (0.7 + 0.6 * al);
	c = mix(c, vec3(0.7, 0.76, 0.84), q.y * 0.7 * u);
	ALBEDO = c;
	EMISSION = lueur * pow(u, 6.0) * (0.7 + 0.3 * sin(TIME + al * 6.0)) * 3.0;
	BACKLIGHT = c * 0.8;
	ROUGHNESS = mix(0.7, 0.4, cite_pluie);
	SPECULAR = 0.3;
	NORMAL = normalize(mix(NORMAL * (FRONT_FACING ? 1.0 : -1.0), (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.6));
}
