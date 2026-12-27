shader_type spatial;
render_mode unshaded, shadows_disabled;
// Un feu en petits cubes : chacun monte, rétrécit et change de couleur par à-coups. COLOR.r : son décalage ; UV2 : le pied du cube.
uniform float fumee = 0.0;
varying float vie;
void vertex() {
	float t = floor(TIME * 11.0) / 11.0;
	vie = fract(COLOR.r + t * mix(0.75, 1.2, COLOR.g));
	vec3 pied = vec3(UV2.x, 0.0, UV2.y);
	vec3 v = VERTEX - pied;
	float s = (1.0 - vie * 0.85) * smoothstep(0.0, 0.08, vie);
	VERTEX = pied * (1.0 - vie * 0.75) + v * s + vec3(sin(floor(vie * 8.0) * 2.1 + COLOR.r * 30.0) * 0.09, vie * (1.7 + COLOR.b), 0.0);
}
void fragment() {
	float k = floor(vie * 6.0);
	vec3 c = k < 1.0 ? vec3(1.0, 0.95, 0.62) : k < 2.0 ? vec3(1.0, 0.78, 0.2) : k < 4.0 ? vec3(1.0, 0.42, 0.06) : k < 5.0 ? vec3(0.8, 0.13, 0.05) : vec3(0.23, 0.14, 0.2);
	ALBEDO = c * c;
}
