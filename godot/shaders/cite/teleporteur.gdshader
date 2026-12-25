shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, shadows_disabled;
// Le voile d'un téléporteur : des spirales de lumière qui tournent vers le centre
uniform vec3 teinte : source_color = vec3(0.5, 0.25, 1.0);
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float a = atan(q.y, q.x);
	float s = 0.5 + 0.5 * sin(a * 3.0 + log(r + 0.06) * 7.0 + TIME * 3.4);
	float s2 = 0.5 + 0.5 * sin(a * 5.0 - log(r + 0.06) * 5.0 - TIME * 2.2);
	float k = (0.25 + 0.75 * s * s) * (0.6 + 0.4 * s2) * smoothstep(1.0, 0.92, r);
	ALBEDO = mix(teinte, vec3(1.0), smoothstep(0.5, 0.0, r) * 0.6) * k * 1.6;
	ALPHA = smoothstep(1.0, 0.94, r) * 0.8;
}
