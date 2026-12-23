shader_type spatial;
#include "res://shaders/devant.gdshaderinc"
#include "res://shaders/cite/commun.gdshaderinc"
// Cristal ou glace vive : le coeur luit, les arêtes accrochent la lumière, des failles courent dedans. COLOR : teinte de chaque bouquet.
uniform vec3 profond : source_color = vec3(0.12, 0.03, 0.3);
uniform vec3 clair : source_color = vec3(0.62, 0.35, 1.0);
uniform float force = 1.6;
uniform float bat = 1.0;                  // le cristal respire, la glace non
varying vec3 pl;
varying vec3 pm;
varying vec3 teinte;
void vertex() { pl = VERTEX; pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; teinte = COLOR.rgb; }
void fragment() {
	DEVANT
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	// on regarde « dedans » : le motif glisse avec la vue
	vec3 v = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec3 p = pl - v * 0.7;
	float a = bruit(p.xy * 1.3 + p.z), b = bruit(p.zy * 2.7 + 4.0);
	float faille = smoothstep(0.05, 0.0, abs(a - 0.5)) * 0.6 + smoothstep(0.035, 0.0, abs(b - 0.5)) * 0.4;
	float x = abs(fract(UV.x) - 0.5) * 2.0;
	float arete = smoothstep(0.93, 1.0, x);
	float k = mix(1.0, 0.72 + 0.28 * sin(TIME * 0.8 + pm.x * 0.13 + pm.z * 0.09), bat);
	vec3 c = mix(profond, clair, f * 0.8 + faille * 0.5) * teinte;
	ALBEDO = c * 0.5;
	EMISSION = (profond * 0.6 + clair * (faille * 0.55 + f * 0.45 + arete * 0.35) + clair * smoothstep(0.9, 0.0, UV.y) * 0.25) * teinte * force * k;
	ROUGHNESS = 0.08 + 0.12 * a;
	SPECULAR = 0.8;
	METALLIC = 0.0;
}
