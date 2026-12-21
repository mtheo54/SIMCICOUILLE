shader_type spatial;
// Entonnoir de tornade : bandes de nuages qui tournent et montent, transparent sur les bords.
render_mode cull_disabled, depth_draw_never, shadows_disabled, unshaded;

uniform vec3 couleur : source_color = vec3(0.7, 0.75, 0.75);
uniform vec3 lueur : source_color = vec3(0.0);
uniform float vitesse = 1.6;
uniform float opacite = 0.75;
uniform sampler2D bruit : repeat_enable, filter_linear;

void fragment() {
	vec2 uv = vec2(UV.x * 3.0 + TIME * vitesse * (1.4 - UV.y * 0.8), UV.y * 1.5 - TIME * vitesse * 0.25);
	float n = texture(bruit, uv).r * 0.65 + texture(bruit, uv * 2.3 + 0.3).r * 0.35;
	float bandes = smoothstep(0.35, 0.75, n);
	float bord = pow(abs(dot(NORMAL, VIEW)), 0.6);
	float fondu = smoothstep(0.0, 0.12, UV.y) * smoothstep(1.0, 0.85, UV.y);
	ALBEDO = couleur * (0.7 + 0.8 * n) + lueur * bandes * 2.5;
	ALPHA = clamp((bandes * 0.85 + 0.15) * bord * fondu * opacite, 0.0, 1.0);
}
