shader_type spatial;
// Faille dans l'espace : une déchirure aux bords en dents de scie. Dedans, on voit l'autre côté
// (image d'une 2e caméra placée à la sortie, relue en coordonnées d'écran = vrai portail).
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D vue : source_color, filter_linear;
uniform float ouverture = 0.0;      // 0 fermée → 1 ouverte
uniform vec3 bord_couleur : source_color = vec3(0.6, 0.9, 1.0);
uniform float graine = 3.0;
uniform bool fenetre = false;     // vrai : image calée sur la faille (vue de l'arrivée) ; faux : portail en coordonnées d'écran

float h(float x) { return fract(sin(x * 91.7 + graine * 17.3) * 43758.5453); }

// demi-largeur de la fente à la hauteur y (0..1), irrégulière
float largeur(float y) {
	float n = floor(y * 9.0);
	float f = fract(y * 9.0);
	float a = mix(h(n), h(n + 1.0), f);
	float forme = sin(y * 3.14159);            // pointue en haut et en bas
	return forme * (0.22 + 0.2 * a) * ouverture;
}

float decalage(float y) {
	float n = floor(y * 7.0);
	float f = smoothstep(0.0, 1.0, fract(y * 7.0));
	return (mix(h(n + 40.0), h(n + 41.0), f) - 0.5) * 0.16;
}

void fragment() {
	float y = UV.y;
	float x = UV.x - 0.5 - decalage(y);
	float l = largeur(y);
	float d = abs(x) - l;                        // < 0 : dans la fente
	float bord = 1.0 - smoothstep(0.0, 0.035, abs(d));
	float dedans = step(d, 0.0);
	vec3 fond = fenetre ? texture(vue, UV).rgb : texture(vue, SCREEN_UV).rgb;
	float eclat = bord * (0.7 + 0.6 * h(floor(y * 40.0) + floor(TIME * 12.0)));
	// un léger voile coloré près du bord, pour qu'on voie bien que c'est une fenêtre vers ailleurs
	float voile = dedans * (1.0 - smoothstep(0.0, 0.12, -d)) * 0.6;
	ALBEDO = fond * dedans * (1.0 + voile) + bord_couleur * (eclat * 3.5 + voile * 1.5);
	ALPHA = clamp(dedans + eclat, 0.0, 1.0);
	if (ALPHA < 0.02) discard;
}
