shader_type spatial;
// Lentille gravitationnelle autour du trou noir : on relit l'image derrière la sphère en la tordant
// (anneau d'Einstein) avec un liseré violet brûlant. Le cœur noir est une sphère opaque à part.
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;

uniform sampler2D ecran : hint_screen_texture, filter_linear_mipmap;
uniform float force = 0.06;
uniform float coeur = 0.55;       // rayon relatif du cœur noir
uniform vec3 lisere = vec3(1.1, 0.5, 1.6);

void fragment() {
	float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0);          // 1 au centre, 0 sur le bord
	float r = sqrt(1.0 - f * f);                            // distance au centre, projetée (0 à 1)
	vec2 dehors = normalize(vec2(NORMAL.x, -NORMAL.y) + 1e-4);
	// la lumière qui passe près du trou est déviée : on va chercher l'image plus loin vers l'extérieur
	float dev = force * coeur * coeur / max(r * r, 0.05);
	vec3 fond = textureLod(ecran, SCREEN_UV + dehors * dev, 0.0).rgb;
	float anneau = exp(-pow((r - coeur * 1.08) * 16.0, 2.0));
	ALBEDO = fond * (1.0 - 0.35 * smoothstep(1.0, coeur, r)) + lisere * anneau;
	// au centre, on laisse voir le cœur noir (sphère opaque) ; seul l'anneau lumineux le borde
	ALPHA = smoothstep(0.0, 0.25, 1.0 - r) * max(smoothstep(coeur * 0.9, coeur * 1.02, r), anneau);
}
