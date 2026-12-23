shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
#include "res://shaders/devant.gdshaderinc"
#include "res://shaders/cite/commun.gdshaderinc"
// Motif plat posé sur un sol ou un mur : graffiti, affiche, coulure, tache, papiers. La pluie le lustre, le temps le ronge.
uniform sampler2D image : source_color, filter_linear_mipmap_anisotropic;
varying vec3 pm;
void vertex() { pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	DEVANT
	vec4 c = texture(image, UV);
	float g = nuage(pm.xz * 1.7 + pm.y * 1.3);
	ALBEDO = c.rgb * c.rgb * (0.75 + 0.35 * g);
	ALPHA = c.a * smoothstep(0.12, 0.42, g + 0.12);
	ROUGHNESS = mix(0.8, 0.4, cite_pluie);
	SPECULAR = 0.4;
}
