shader_type spatial;
// Couronne d'éclipse : rayons lumineux qui partent du disque noir (panneau toujours face caméra).
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 couleur : source_color = vec3(1.0, 0.9, 0.7);
uniform float intensite = 3.0;
uniform float disque = 0.33;

float h(float x) { return fract(sin(x * 12.9898) * 43758.5453); }

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float n = 90.0;
	float k = (a + 3.14159) / 6.28318 * n;
	float i = floor(k);
	float ray = mix(h(i), h(i + 1.0), smoothstep(0.0, 1.0, fract(k)));
	ray = pow(ray, 3.0) * (0.6 + 0.4 * sin(TIME * 2.0 + i));
	float dehors = max(r - disque, 0.0);
	float halo = exp(-dehors * 14.0) * 1.0 + exp(-dehors * 3.0) * ray * 1.4;
	halo *= step(disque * 0.97, r) * smoothstep(1.0, 0.7, r);
	ALBEDO = couleur * intensite * halo;
	ALPHA = clamp(halo, 0.0, 1.0);
}
