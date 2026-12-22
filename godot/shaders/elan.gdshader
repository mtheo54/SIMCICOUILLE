shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix;
// Plaque d'élan : flèches qui défilent vers l'avant
void fragment() {
	float t = fract(UV.y * 3.0 - abs(UV.x - 0.5) * 1.1 + TIME * 2.4);
	float f = step(t, 0.45);
	float bord = step(0.46, abs(UV.x - 0.5));
	vec3 c = mix(vec3(0.05, 0.1, 0.8), vec3(0.25, 0.95, 1.0), f);
	ALBEDO = mix(c, vec3(0.7, 0.2, 1.0), bord) * 1.05;
	ALPHA = 0.94;
}
