shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
#include "res://shaders/devant.gdshaderinc"
#include "res://shaders/cite/commun.gdshaderinc"
// Feuillage : rameaux photo, bercés par le vent, chacun sa teinte ; la lumière des rues passe au travers.
uniform sampler2D image : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 teinte : source_color = vec3(0.3, 0.4, 0.25);
uniform vec3 autre : source_color = vec3(0.45, 0.4, 0.15);
uniform float gris = 0.0;                 // 1 : la photo ne donne que les nervures, la teinte fait la couleur
varying vec3 pm;
varying float al;
void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	al = hach(floor(pm.xz * 2.3) + floor(pm.y * 2.3));
	float a = smoothstep(1.5, 8.0, VERTEX.y);
	float t = TIME * 1.3 + pm.x * 0.35 + pm.z * 0.27;
	VERTEX.x += (sin(t) * 0.09 + sin(t * 3.7 + pm.y * 2.0) * 0.025) * a;
	VERTEX.z += (cos(t * 0.8) * 0.07 + sin(t * 4.3 + pm.y * 2.6) * 0.025) * a;
}
void fragment() {
	DEVANT
	vec4 c = texture(image, UV);
	vec4 q = quartier(pm);
	vec3 k = mix(c.rgb, vec3(pow(dot(c.rgb, vec3(0.3, 0.6, 0.1)), 0.6)), gris) * mix(teinte, autre, al * al * 0.8) * (0.65 + 0.7 * al);
	float dessus = clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, 0.0, 1.0);
	k = mix(k, vec3(0.75, 0.8, 0.88), q.y * smoothstep(0.1, 0.7, dessus + al * 0.4 - 0.2) * 0.85);
	ALBEDO = k;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.38;
	ROUGHNESS = mix(0.6, 0.38, cite_pluie * (1.0 - q.y));
	SPECULAR = 0.35;
	BACKLIGHT = k * 0.9;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
