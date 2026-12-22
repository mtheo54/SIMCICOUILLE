shader_type spatial;
// Maillage fin autour du joueur : la grille suit la caméra et la carte graphique la soulève selon le relief
// du monde (carte des hauteurs) plus les détails de relief_sol(). Vrai volume : mottes, talus, ornières, sillons.
render_mode cull_disabled;

#include "res://shaders/sol.gdshaderinc"

uniform float rayon = 24.0;
varying vec3 p_monde;
varying vec3 n_monde;

float haut(ivec2 i) {
	return texelFetch(t_hauteur, clamp(i, ivec2(0), textureSize(t_hauteur, 0) - 1), 0).r;
}

void vertex() {
	vec2 xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec2 f = (xz + taille * 0.5) / pas;
	ivec2 i = ivec2(floor(f));
	vec2 u = fract(f);
	float a = haut(i);
	float b = haut(i + ivec2(1, 0));
	float c = haut(i + ivec2(0, 1));
	float d = haut(i + ivec2(1, 1));
	// même découpe en triangles que le terrain
	vec2 g = u.x > u.y ? vec2(b - a, d - b) : vec2(d - c, c - a);
	float y = a + g.x * u.x + g.y * u.y;
	vec3 facette = normalize(vec3(-g.x / pas, 1.0, -g.y / pas));
	vec2 l = mix(vec2(b - a, c - a), vec2(d - c, d - b), u.yx);
	n_monde = normalize(mix(facette, normalize(vec3(-l.x / pas, 1.0, -l.y / pas)), 0.55));
	// au bord de la grille le relief s'enfonce sous le terrain ; sur les falaises aussi
	float bord = smoothstep(rayon * 0.78, rayon * 0.98, length(VERTEX.xz));
	float raide = smoothstep(0.3, 0.45, 1.0 - facette.y);
	y += mix(relief_sol(xz), -0.12, max(bord, raide));
	p_monde = vec3(xz.x, y, xz.y);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p_monde, 1.0)).xyz;
}

void fragment() {
	vec2 xz = p_monde.xz;
	vec3 nw = normalize(n_monde);
	float pente = 1.0 - nw.y;
	ALBEDO = couleur_sol(xz, p_monde.y, pente, 1.0);
	float e = 0.05;
	float h0 = relief_sol(xz);
	vec2 g = vec2(relief_sol(xz + vec2(e, 0.0)) - h0, relief_sol(xz + vec2(0.0, e)) - h0) / e;
	nw = normalize(nw - vec3(g.x, 0.0, g.y) * 1.5);
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	// une lampe s'éteint avec la distance ; le soleil a son ombre franche
	DIFFUSE_LIGHT += LIGHT_IS_DIRECTIONAL ? lumiere_sol(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR) : lumiere_sol(NORMAL, LIGHT, 1.0, LIGHT_COLOR) * ATTENUATION;
}
