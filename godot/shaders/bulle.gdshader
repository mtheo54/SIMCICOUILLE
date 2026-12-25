shader_type spatial;
render_mode unshaded, cull_back, blend_mix, depth_draw_never, shadows_disabled;
// Bulle de savon : presque rien au milieu, un bord irisé, deux reflets de fenêtre.
uniform vec3 teinte : source_color = vec3(0.6, 0.95, 0.9);

void fragment() {
	float f = 1.0 - max(dot(NORMAL, VIEW), 0.0);
	vec3 iris = 0.5 + 0.5 * cos(6.28 * (f * 1.6 + UV.y * 1.2 + sin(TIME + UV.x * 6.0) * 0.12 + vec3(0.0, 0.33, 0.67)));
	vec3 n = NORMAL;
	float reflet = smoothstep(0.93, 0.96, dot(n, normalize(vec3(-0.45, 0.6, 0.66)))) + 0.5 * smoothstep(0.985, 0.992, dot(n, normalize(vec3(0.5, -0.5, 0.7))));
	ALBEDO = mix(teinte, iris, 0.55) + reflet;
	ALPHA = clamp(pow(f, 2.2) * 0.85 + 0.07 + reflet * 0.8, 0.0, 1.0);
}
