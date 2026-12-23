shader_type spatial;
#include "res://shaders/devant.gdshaderinc"
#include "res://shaders/cite/commun.gdshaderinc"
// Vitres d'autobus : plafonnier, barres, passagers assis en silhouette. Coordonnées de l'objet (y hauteur, z longueur).
varying vec3 pl;
varying float gr;
void vertex() { pl = VERTEX; gr = float(INSTANCE_ID) * 7.3; }
void fragment() {
	DEVANT
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz);
	// un peu de parallaxe : le plan des sièges est 60 cm derrière la vitre
	vec3 vl = normalize((inverse(mat3(MODEL_MATRIX)) * v));
	vec3 p = pl + vl * (0.6 / max(abs(vl.x), 0.25));
	float s = p.z / 0.95 + 40.0 + gr;
	float h = hach(vec2(floor(s), gr + step(0.0, pl.x)));
	vec2 q = vec2((fract(s) - 0.5) * 0.95, p.y);
	float tete = step(length((q - vec2(0.0, 2.02)) * vec2(1.0, 0.85)), 0.12);
	float corps = step(length(max(abs(q - vec2(0.0, 1.55)) - vec2(0.1, 0.22), 0.0)), 0.12);
	float pers = max(tete, corps) * step(0.45, h);
	float siege = step(abs(q.x + 0.24), 0.05) * step(q.y, 1.85);
	float barre = step(abs(fract(p.z / 1.9) - 0.5), 0.008);
	vec3 lum = mix(vec3(1.0, 0.8, 0.55), vec3(0.75, 0.9, 1.0), step(0.5, hach(vec2(gr, 2.0))));
	vec3 c = lum * (0.35 + 0.9 * smoothstep(1.2, 2.5, p.y)) + lum * 2.5 * smoothstep(0.06, 0.0, abs(p.y - 2.52));
	c *= mix(1.0, 0.06, max(max(pers, siege), barre));
	ALBEDO = vec3(0.012);
	ROUGHNESS = 0.05;
	SPECULAR = 0.8;
	EMISSION = c * 0.8;
}
