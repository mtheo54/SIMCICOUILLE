shader_type spatial;
// Terrain (tous paliers de détail) : volumes et couleurs lus dans les cartes du monde, voir sol.gdshaderinc.
render_mode cull_disabled;

#include "res://shaders/sol.gdshaderinc"

varying vec3 p_monde;
varying vec3 n_monde;

void vertex() {
	p_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n_monde = NORMAL;
}

void fragment() {
	vec3 nw = normalize(n_monde);
	float dist = length(p_monde - CAMERA_POSITION_WORLD);
	float proche = 1.0 - smoothstep(max(details_portee, 1.0) * 0.5, max(details_portee, 1.0), dist);
	float pente = 1.0 - nw.y;
	vec2 xz = p_monde.xz;
	ALBEDO = couleur_sol(xz, p_monde.y, pente, proche);
	if (proche > 0.01) {
		float e = 0.05;
		float h0 = relief_sol(xz);
		vec2 g = vec2(relief_sol(xz + vec2(e, 0.0)) - h0, relief_sol(xz + vec2(0.0, e)) - h0) / e;
		nw = normalize(nw - vec3(g.x, 0.0, g.y) * 1.5 * proche * (1.0 - smoothstep(0.3, 0.55, pente)));
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	// une lampe s'éteint avec la distance ; le soleil a son ombre franche
	DIFFUSE_LIGHT += LIGHT_IS_DIRECTIONAL ? lumiere_sol(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR) : lumiere_sol(NORMAL, LIGHT, 1.0, LIGHT_COLOR) * ATTENUATION;
}
