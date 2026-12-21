shader_type spatial;
// Faisceau : cœur blanc, gaine colorée, énergie qui défile le long du rayon (cylindre, axe Y).
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 couleur : source_color = vec3(1.0, 0.2, 0.2);
uniform float intensite = 3.0;
uniform float force = 1.0;

void fragment() {
	float bord = abs(dot(NORMAL, VIEW));
	float coeur = pow(bord, 6.0);
	float flux = 0.75 + 0.25 * sin(UV.y * 60.0 - TIME * 40.0) * sin(UV.x * 6.28 * 3.0 + TIME * 7.0);
	vec3 c = mix(couleur, vec3(1.0), coeur * 0.8);
	float v = (pow(bord, 1.5) * 0.9 + coeur) * flux * force;
	ALBEDO = c * intensite * v;
	ALPHA = clamp(v, 0.0, 1.0);
}
