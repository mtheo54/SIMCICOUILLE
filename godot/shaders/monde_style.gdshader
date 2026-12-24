shader_type canvas_item;
// Chaque monde de la Nuit blanche est dessiné autrement (ArenaNuit). genre : 1 affiche de fin du monde, 2 écran du futur,
// 3 vieille pellicule de jungle, 4 dessin au crayon sur papier, 5 gros pixels, 6 page blanche.
uniform sampler2D ecran : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform int genre = 0;
uniform float force = 1.0;
uniform float t = 0.0;
uniform vec2 heros = vec2(0.5, 0.6);      // où il est à l'écran : la page blanche lui laisse ses couleurs
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float lum(vec3 c) { return dot(c, vec3(0.3, 0.59, 0.11)); }
vec3 e(vec2 uv) { return textureLod(ecran, clamp(uv, vec2(0.001), vec2(0.999)), 0.0).rgb; }
float traits(vec2 uv, vec2 px) {
	float a = lum(e(uv + px * vec2(-1, -1))), b = lum(e(uv + px * vec2(1, 1))), c = lum(e(uv + px * vec2(1, -1))), d = lum(e(uv + px * vec2(-1, 1)));
	return length(vec2(a - b, c - d));
}
void fragment() {
	vec2 uv = SCREEN_UV, taille = 1.0 / SCREEN_PIXEL_SIZE;
	vec3 o = e(uv), v = o;
	// ce qui prévient d'un coup (rouge vif, puis doré) reste lisible dans tous les styles
	float alerte = smoothstep(0.26, 0.48, o.r - max(o.g * 1.1, o.b)) * smoothstep(0.38, 0.62, o.r);
	float dore = smoothstep(0.6, 0.8, o.r) * smoothstep(0.4, 0.55, o.g) * smoothstep(0.3, 0.45, o.g - o.b);
	if (genre == 1) {
		// tout tire vers le noir et le rouge ; les hautes lumières restent blanches
		float l = lum(o);
		vec3 a = mix(vec3(0.03, 0.01, 0.03), vec3(0.34, 0.07, 0.2), smoothstep(0.02, 0.42, l));
		a = mix(a, vec3(1.0, 0.93, 0.82), smoothstep(0.42, 0.85, l));
		v = mix(o, a, 0.62);
		v += (h(uv * taille + floor(t * 16.0)) - 0.5) * 0.05;
		v = mix(v, o, max(alerte, dore) * 0.9);
	} else if (genre == 2) {
		vec2 c = uv - 0.5;
		vec2 dec = c * dot(c, c) * 0.02;
		v = vec3(e(uv + dec).r, o.g, e(uv - dec).b);
		v *= 0.94 + 0.06 * sin(uv.y * taille.y * 1.6);
		v += vec3(0.0, 0.05, 0.08) * smoothstep(0.012, 0.0, abs(fract(uv.y * 0.5 - t * 0.13) - 0.5) - 0.002);
	} else if (genre == 3) {
		float l = lum(o);
		v = mix(vec3(l), o, 1.25) * vec3(1.08, 1.02, 0.84);
		v = mix(v, smoothstep(0.0, 1.0, v), 0.4);
		v *= 1.0 - 0.35 * smoothstep(0.35, 0.85, length(uv - 0.5));
	} else if (genre == 4) {
		// crayons de couleur : contours qui tremblent, coloriage qui dépasse, grain du papier
		float pas = floor(t * 6.0);
		vec2 p = uv * taille;
		vec2 tr = (vec2(n(p * 0.02 + pas * 7.0), n(p * 0.02 + 40.0 + pas * 5.0)) - 0.5) * 7.0 / taille;
		vec2 px = 1.5 / taille;
		float ligne = max(traits(uv + tr, px), traits(uv + tr * 0.4, px * 1.8));
		ligne = smoothstep(0.05, 0.2, ligne);
		vec3 co = textureLod(ecran, uv + tr * 1.3, 3.0).rgb;
		float mx = max(max(co.r, co.g), co.b), l = lum(co);
		co = mix(vec3(l), co, 1.7) / max(mx, 0.12) * mix(0.72, 1.0, l);
		float ha = 0.5 + 0.5 * sin((p.x + p.y * 1.3) * 0.55 + n(p * 0.05) * 6.0);
		float hb = 0.5 + 0.5 * sin((p.x * 1.2 - p.y) * 0.6 + n(p * 0.04 + 9.0) * 6.0);
		float couche = smoothstep(0.25, 0.75, ha + 0.55 - l * 0.75) * 0.62 + (l < 0.3 ? smoothstep(0.4, 0.8, hb) * 0.35 : 0.0);
		vec3 papier = vec3(0.98, 0.965, 0.92) - 0.05 * n(p * 0.5);
		float sat = max(max(co.r, co.g), co.b) - min(min(co.r, co.g), co.b);
		v = mix(papier, clamp(co, 0.0, 1.0), clamp(couche * (0.45 + sat * 1.2), 0.0, 0.92));
		// les dangers, au gros feutre
		float feutre = 0.6 + 0.4 * smoothstep(0.2, 0.6, ha);
		alerte = smoothstep(0.045, 0.15, o.r - max(o.g * 1.02, o.b));          // sur le papier blanc, il ne reste qu'un rose
		dore = smoothstep(0.16, 0.3, o.g - o.b) * smoothstep(0.6, 0.8, o.r) * (1.0 - alerte);
		v = mix(v, vec3(0.95, 0.16, 0.12), alerte * feutre);
		v = mix(v, vec3(1.0, 0.74, 0.1), dore * feutre);
		v = mix(v, vec3(0.16, 0.15, 0.22), ligne * (0.72 + 0.28 * n(p * 0.7)));
	} else if (genre == 5) {
		float g = max(round(taille.y / 200.0), 2.0);          // à peu près 200 lignes, comme une vieille machine
		vec2 b = (floor(uv * taille / g) + 0.5) * g / taille;
		vec2 d4 = g * 0.25 / taille;
		vec3 c = (e(b + d4) + e(b - d4) + e(b + d4 * vec2(1, -1)) + e(b + d4 * vec2(-1, 1))) * 0.25;
		vec2 q = mod(floor(uv * taille / g), 4.0);
		float bay = mod(q.x * 2.0 + q.y * 3.0 + q.x * q.y, 4.0) / 4.0 - 0.375;
		c = pow(clamp(mix(vec3(lum(c)), c, 1.35), 0.0, 1.0), vec3(0.85));
		v = floor(c * 7.0 + bay * 0.42 + 0.5) / 7.0;
	} else if (genre == 6) {
		// il ne reste que des traits : tout ce qui n'est ni rouge, ni doré, ni toi, devient blanc ou noir
		float l = lum(o);
		float rouge = smoothstep(0.12, 0.3, o.r - max(o.b, o.g * 0.75));
		float pres = 1.0 - smoothstep(0.07, 0.12, length((uv - heros) * vec2(taille.x / taille.y, 0.62)));
		float ligne = smoothstep(0.1, 0.35, traits(uv, 1.2 / taille));
		vec3 bl = mix(vec3(0.985), vec3(0.03, 0.03, 0.05), max(smoothstep(0.42, 0.12, l), ligne * 0.85));
		v = mix(bl, o, max(rouge, pres * 0.9));
	}
	COLOR = vec4(mix(o, v, force), 1.0);
}
