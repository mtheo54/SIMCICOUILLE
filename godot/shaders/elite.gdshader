shader_type spatial;
// Lueur d'une créature d'élite : son contour brille et une bande de lumière monte le long de son corps.
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;

uniform vec3 couleur : source_color = vec3(1.0, 0.6, 0.2);
varying float haut;

void vertex() {
	haut = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	VERTEX += NORMAL * 0.012;
}

void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float bande = smoothstep(0.75, 1.0, sin(haut * 3.0 - TIME * 4.0));
	ALBEDO = couleur * (f * 1.5 + bande * 0.3 + 0.1);
}
