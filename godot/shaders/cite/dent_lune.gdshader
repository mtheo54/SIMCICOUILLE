shader_type spatial;
render_mode fog_disabled, cull_disabled;
#include "res://shaders/cite/commun.gdshaderinc"
// Dents et ongles : racine noire de gencive pourrie, os jauni, stries, pointe usée. 1 - UV.y : 0 racine, 1 pointe.
uniform float eclat = 0.9;
uniform float rage = 0.0;
varying vec3 po;
void vertex() { po = VERTEX; }
void fragment() {
	float y = clamp(1.0 - UV.y, 0.0, 1.0);
	float s = bruit(vec2(po.x * 210.0 + po.y * 160.0, po.z * 14.0));
	float n = nuage(po.xz * 24.0 + po.y * 11.0);
	vec3 c = mix(vec3(0.03, 0.006, 0.006), vec3(0.5, 0.4, 0.23), smoothstep(0.22, 0.5, y + (n - 0.5) * 0.3));
	c = mix(c, vec3(0.72, 0.68, 0.56), smoothstep(0.5, 0.95, y));
	c *= 0.55 + 0.55 * s;
	c *= mix(0.35, 1.0, smoothstep(0.3, 0.5, n));
	ALBEDO = c;
	ROUGHNESS = 0.22;
	SPECULAR = 0.6;
	EMISSION = c * (0.1 + 0.4 * eclat) * mix(vec3(1.0), vec3(1.0, 0.35, 0.25), rage * 0.6);
}
