shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/devant.gdshaderinc"
#include "res://shaders/cite/commun.gdshaderinc"
// Linge, stores, toiles des étals : une couleur par pièce, un léger mouvement.
varying vec3 pm;
void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += NORMAL * sin(TIME * 2.3 + pm.x * 2.0 + pm.y * 1.3) * 0.02;
}
void fragment() {
	DEVANT
	float h = hach(floor(pm.xz * 0.9) + floor(pm.y * 0.35));
	vec3 c = h < 0.25 ? vec3(0.42, 0.05, 0.05) : (h < 0.5 ? vec3(0.06, 0.1, 0.26) : (h < 0.75 ? vec3(0.45, 0.42, 0.36) : vec3(0.07, 0.2, 0.17)));
	c *= 0.75 + 0.25 * sin(UV.x * 40.0) * 0.5 + 0.3 * bruit(pm.xy * 6.0);
	ALBEDO = c;
	ROUGHNESS = 0.9;
	BACKLIGHT = c * 0.6;
}
