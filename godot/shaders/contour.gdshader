shader_type spatial;
// Contour noir des personnages (coque inversée) : on regonfle le modèle et on n'en dessine que l'arrière.
// Pièces low poly : leurs faces ont des normales coupées, le contour se fendrait aux arêtes. Toon.lisser range donc
// la normale moyenne de chaque sommet dans la tangente (radial = 1 : on regonfle depuis le centre de la pièce). L'épaisseur grandit avec la distance pour rester visible de loin.
render_mode unshaded, cull_front, shadows_disabled;
#include "res://shaders/devant.gdshaderinc"
uniform float perce = 1.0;          // 0 : les créatures restent pleines devant le héros

global uniform float contour_portee;
uniform vec4 couleur : source_color = vec4(0.07, 0.04, 0.09, 1.0);
uniform float epaisseur = 0.012;
uniform vec3 centre = vec3(0.0);
uniform float radial = 1.0;

void vertex() {
	vec3 dir = normalize(mix(TANGENT, normalize(VERTEX - centre + vec3(0.0, 1e-4, 0.0)), radial));
	vec4 vue = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float dist = length(vue.xyz);
	float echelle = length(MODEL_MATRIX[0].xyz);
	// (pièces qui rapetissent en mourant : le contour rapetisse avec elles)
	// (alpha du sommet : petites pièces, contour plus fin, voir Toon.lisser)
	// il s'amincit avant la portée réglée ; au-delà, l'objet entier décide de ne plus le dessiner
	// (sommet par sommet, un grand objet à cheval sur la limite étirait des pointes noires jusqu'à son origine)
	float fin = 1.0 - smoothstep(contour_portee * 0.75, contour_portee, dist);
	VERTEX += dir * COLOR.a * epaisseur * fin * clamp(dist * 0.35, 1.0, 5.0) / clamp(echelle, 0.7, 100.0);
	if (length((VIEW_MATRIX * MODEL_MATRIX[3]).xyz) > contour_portee + 25.0) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	if (perce > 0.5) { DEVANT }
	ALBEDO = couleur.rgb;
}
