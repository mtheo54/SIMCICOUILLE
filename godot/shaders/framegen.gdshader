shader_type canvas_item;
// Génération d'images universelle par flux optique sur GPU (fonctionne sur TOUS les GPU : GTX 1050, AMD, Intel).
// Interpole une image intermédiaire entre tex_prev (T-1) et tex_curr (T) en estimant les vecteurs de mouvement par blocs.

uniform sampler2D tex_prev : filter_linear, repeat_disable;
uniform sampler2D tex_curr : filter_linear, repeat_disable;
uniform int mode = 2;             // 1 = léger (rapide), 2 = flux optique bidirectionnel
uniform float facteur = 0.5;      // 0.5 = image pile au milieu entre T-1 et T
uniform float nettete = 0.35;     // léger affûtage CAS

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

// Estime le vecteur de mouvement local (en UV) entre tex_prev et tex_curr par recherche multi-échelle
vec2 estimer_flux(vec2 uv, vec2 px) {
	vec3 c0 = texture(tex_curr, uv).rgb;
	float l0 = luma(c0);
	vec2 meilleur = vec2(0.0);
	float err_min = length(c0 - texture(tex_prev, uv).rgb);
	// Si l'image a très peu bougé ici, pas besoin de chercher
	if (err_min < 0.03) {
		return vec2(0.0);
	}
	// Recherche grossière (pas de 6 px) puis fine (pas de 2 px) sur 8 directions
	const vec2 dirs[8] = vec2[8](
		vec2(1.0, 0.0), vec2(-1.0, 0.0), vec2(0.0, 1.0), vec2(0.0, -1.0),
		vec2(0.707, 0.707), vec2(-0.707, 0.707), vec2(0.707, -0.707), vec2(-0.707, -0.707)
	);
	for (int d = 0; d < 8; d++) {
		vec2 off = dirs[d] * px * 6.0;
		vec3 p = texture(tex_prev, clamp(uv + off, vec2(0.001), vec2(0.999))).rgb;
		float err = length(c0 - p) + abs(l0 - luma(p)) * 0.5;
		if (err < err_min) {
			err_min = err;
			meilleur = off;
		}
	}
	vec2 base = meilleur;
	for (int d = 0; d < 8; d++) {
		vec2 off = base + dirs[d] * px * 2.0;
		vec3 p = texture(tex_prev, clamp(uv + off, vec2(0.001), vec2(0.999))).rgb;
		float err = length(c0 - p) + abs(l0 - luma(p)) * 0.5;
		if (err < err_min) {
			err_min = err;
			meilleur = off;
		}
	}
	return meilleur;
}

void fragment() {
	vec2 uv = UV;
	vec2 px = 1.0 / vec2(textureSize(tex_curr, 0));
	vec3 col_curr = texture(tex_curr, uv).rgb;
	vec3 col_prev = texture(tex_prev, uv).rgb;
	// Détection de coupure / changement brutal (ex. flash ou téléportation) : on évite le ghosting
	float diff_globale = length(col_curr - col_prev);
	vec3 resultat = col_curr;
	if (mode == 1) {
		float k = diff_globale > 0.65 ? 1.0 : facteur;
		resultat = mix(col_prev, col_curr, k);
	} else {
		if (diff_globale > 0.72) {
			resultat = col_curr;
		} else {
			vec2 flux = estimer_flux(uv, px);
			vec2 uv_p = clamp(uv + flux * (1.0 - facteur), vec2(0.001), vec2(0.999));
			vec2 uv_c = clamp(uv - flux * facteur, vec2(0.001), vec2(0.999));
			vec3 wp = texture(tex_prev, uv_p).rgb;
			vec3 wc = texture(tex_curr, uv_c).rgb;
			float desaccord = length(wp - wc);
			// Si les deux warps concordent, on interpole proprement ; sinon on privilégie l'image courante
			float poids = mix(facteur, 0.85, smoothstep(0.18, 0.45, desaccord));
			resultat = mix(wp, wc, poids);
		}
	}
	// Léger affûtage CAS pour garder la netteté sur les contours toon
	if (nettete > 0.01) {
		vec3 n = texture(tex_curr, uv + vec2(0.0, -px.y)).rgb;
		vec3 s = texture(tex_curr, uv + vec2(0.0, px.y)).rgb;
		vec3 e = texture(tex_curr, uv + vec2(px.x, 0.0)).rgb;
		vec3 w = texture(tex_curr, uv + vec2(-px.x, 0.0)).rgb;
		vec3 moyenne = (n + s + e + w) * 0.25;
		resultat = clamp(resultat + (resultat - moyenne) * nettete, vec3(0.0), vec3(1.0));
	}
	COLOR = vec4(resultat, 1.0);
}
