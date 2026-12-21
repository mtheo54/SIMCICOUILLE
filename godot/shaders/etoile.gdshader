shader_type spatial;
// Étoile d'impact (coup qui porte) : branches pointues, toujours face caméra.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, depth_test_disabled;

uniform vec3 couleur : source_color = vec3(1.0, 0.25, 0.2);
uniform float intensite = 3.0;
uniform float fondu = 1.0;
uniform float branches = 8.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float s = pow(abs(cos(a * branches * 0.5)), 18.0) * 0.75 + 0.25;
	float v = smoothstep(s, s * 0.4, r) + exp(-r * 7.0);
	ALBEDO = mix(couleur, vec3(1.0), exp(-r * 5.0)) * intensite * v * fondu;
	ALPHA = clamp(v * fondu, 0.0, 1.0);
}
