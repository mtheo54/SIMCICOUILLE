shader_type sky;
render_mode use_quarter_res_pass;
// Nuit d'orage au-dessus de la ville : nuages bas éclairés par en dessous, trouées d'étoiles, lune voilée, éclairs.
uniform vec3 lueur : source_color = vec3(0.16, 0.12, 0.34);
uniform vec3 haut : source_color = vec3(0.006, 0.009, 0.025);
uniform vec3 brume : source_color = vec3(0.05, 0.07, 0.17);
uniform vec3 vers_lune = vec3(-0.02, 0.42, -0.9);
uniform float presence = 1.0;             // 0 quand Monsieur Lune est descendu en ville
uniform float couvert = 0.55;
uniform float eclair = 0.0;
uniform float jour = 0.0;                 // le matin s'est levé sur la ville du dessous
uniform vec3 vers_soleil = vec3(0.0, 0.7, -0.7);
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
float n3(vec2 p) { return texture(grain, p).r; }
float fb(vec2 p) { return n3(p) * 0.5 + n3(p * 2.07 + 0.31) * 0.27 + n3(p * 4.3 + 0.7) * 0.15 + n3(p * 9.1) * 0.08; }
void sky() {
	vec3 d = EYEDIR;
	if (AT_QUARTER_RES_PASS) {
		// couche de nuages : alpha = densité, couleur = éclairage
		float y = max(d.y, 0.02);
		vec2 p = d.xz / (y + 0.12) * 0.055 + TIME * vec2(0.0011, 0.0006);
		float a = fb(p);
		float b = fb(p + normalize(vers_lune.xz) * 0.012);
		float den = smoothstep(1.0 - couvert - 0.14, 1.0 - couvert + 0.2, a);
		float lum = clamp((a - b) * 3.0 + 0.35, 0.0, 1.0);
		vec3 c = mix(lueur * 0.75, lueur * 0.16, smoothstep(0.0, 0.65, d.y)) * (0.35 + 0.9 * a);
		float m = max(dot(d, normalize(vers_lune)), 0.0);
		c += vec3(0.35, 0.45, 0.75) * lum * (pow(m, 18.0) * 0.7 * presence + 0.03);
		c += vec3(0.6, 0.7, 1.0) * eclair * smoothstep(0.3, 0.8, fb(p * 0.6 + 4.0)) * 1.6;
		// de jour : de vrais nuages blancs, dorés du côté du soleil
		vec3 s = normalize(vers_soleil);
		float vs = pow(max(dot(d, s), 0.0), 6.0);
		float bas = 1.0 - smoothstep(0.05, 0.6, s.y);
		vec3 cj = mix(vec3(0.62, 0.7, 0.82), vec3(1.25, 1.2, 1.12), lum) + vec3(1.0, 0.7, 0.4) * vs * 0.5;
		cj = mix(cj, cj * vec3(1.1, 0.62, 0.5), bas);
		COLOR = mix(c, cj, jour);
		ALPHA = mix(den, den * 0.8, jour);
	} else {
		vec3 c = mix(brume, haut, smoothstep(-0.02, 0.5, d.y));
		if (d.y > 0.0) {
			vec2 g = floor(d.xz / (d.y + 0.35) * 190.0);
			float h = fract(sin(dot(g, vec2(12.9898, 78.233))) * 43758.5453);
			c += vec3(0.75, 0.85, 1.0) * step(0.9975, h) * fract(h * 917.0) * smoothstep(0.05, 0.4, d.y) * 0.7;
		}
		vec3 l = normalize(vers_lune);
		float a = dot(d, l);
		// le croissant lui-même est un vrai modèle (lune.gd) : ici, seulement son halo
		c += vec3(0.3, 0.4, 0.75) * (pow(max(a, 0.0), 40.0) * 0.16 + pow(max(a, 0.0), 10.0) * 0.06) * presence;
		// de jour
		vec3 s = normalize(vers_soleil);
		float hs = smoothstep(-0.05, 0.6, s.y);
		float vs = max(dot(d, s), 0.0);
		vec3 cj = mix(mix(vec3(1.0, 0.6, 0.36), vec3(0.66, 0.8, 0.95), hs), mix(vec3(0.24, 0.28, 0.55), vec3(0.12, 0.33, 0.74), hs), smoothstep(0.0, 0.62, d.y));
		cj += vec3(1.0, 0.62, 0.3) * pow(vs, 9.0) * mix(0.7, 0.22, hs) + vec3(1.0, 0.85, 0.6) * pow(vs, 160.0) * 0.8;
		cj += vec3(1.0, 0.92, 0.75) * smoothstep(0.9990, 0.9994, vs) * 14.0;
		c = mix(c, cj, jour);
		vec4 nu = QUARTER_RES_COLOR;
		c = mix(c, nu.rgb, nu.a * smoothstep(0.0, 0.06, d.y));
		// au ras de l'horizon : le dôme de lumière de la ville, puis la brume du vide
		vec3 hor = brume + lueur * 0.35 * (1.0 - jour);
		c = mix(c, hor, pow(1.0 - clamp(abs(d.y), 0.0, 1.0), mix(9.0, 14.0, jour)));
		if (d.y < 0.0) c = mix(hor, mix(haut, vec3(0.3, 0.42, 0.6), jour), smoothstep(0.0, -0.4, d.y));
		COLOR = c;
	}
}
