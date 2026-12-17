shader_type spatial;
// Chaussée vivante : trois asphaltes (CC0 ambientCG) mélangés, rapiéçages, fissures, traces de roues usées,
// flaques au bord, taches d'huile, peinture usée, plaques d'égout, avec un relief par parallaxe.
// UV.x = position en travers (0..1), UV.y = distance le long du tronçon (m), UV2.x = longueur du tronçon (m).

uniform sampler2D asph_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;   // usé
uniform sampler2D asph_a_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asph_a_h : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D asph_b : source_color, filter_linear_mipmap_anisotropic, repeat_enable;   // neuf, grain fin
uniform sampler2D asph_b_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asph_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;   // vieux, sombre
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;     // bruit doux (taches, usure)
uniform sampler2D crack_tex : filter_linear_mipmap, repeat_enable;     // cellules : bords = fissures
uniform float width = 10.0;        // largeur de la chaussée (m)
uniform float lanes = 1.0;         // 1 = ligne centrale + lignes de rive
uniform float crosswalk = 1.0;
uniform float wear = 1.0;          // 0 = route neuve, 1 = route bien usée
uniform float tex_scale = 0.4;
uniform float puddles = 1.0;      // quantité de flaques (la ligne au-dessus : répétitions par mètre)

varying vec3 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float band(float x, float c, float w) { return smoothstep(w, w * 0.5, abs(x - c)); }

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float u = UV.x;
	float v = UV.y;
	float L = UV2.x;
	vec2 m = vec2((u - 0.5) * width, v);       // coordonnées en mètres dans le tronçon

	// --- parallaxe : on déplace les UV de texture selon la hauteur de l'asphalte (relief des gravillons)
	vec3 vw = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec2 tuv = wpos.xz * tex_scale;
	vec2 dir = vw.xz / max(vw.y, 0.25) * 0.035 * tex_scale;   // 3,5 cm de relief
	float layer = 1.0;
	vec2 cur = tuv;
	float hcur = texture(asph_a_h, cur).r;
	for (int i = 0; i < 8; i++) {
		if (hcur >= layer) break;
		layer -= 0.125;
		cur -= dir * 0.125;
		hcur = texture(asph_a_h, cur).r;
	}
	tuv = cur;

	// --- mélange des asphaltes à grande échelle
	float n1 = texture(noise_tex, wpos.xz * 0.012).r;
	float n2 = texture(noise_tex, wpos.xz * 0.05 + 0.37).r;
	float n3 = texture(noise_tex, wpos.xz * 0.21 + 0.71).r;
	vec3 ca = texture(asph_a, tuv).rgb;
	vec3 cb = texture(asph_b, tuv * 1.3).rgb;
	vec3 cc = texture(asph_c, tuv * 0.9).rgb;
	float k_old = smoothstep(0.55, 0.75, n1) * wear;
	vec3 col = mix(cb * 0.95, ca, smoothstep(0.3, 0.6, n1 * 0.7 + n2 * 0.3));
	col = mix(col, cc * 1.25, k_old * 0.7);
	vec3 nrm = mix(texture(asph_b_n, tuv * 1.3).rgb, texture(asph_a_n, tuv).rgb, 0.6);
	float rough = 0.88;

	// --- rapiéçages : rectangles d'asphalte plus récent (plus sombre, bord marqué)
	vec2 cell = floor(m / vec2(4.0, 7.0));
	float pick = hash(cell + floor(wpos.xz / 97.0));
	if (pick > 1.0 - 0.18 * wear) {
		vec2 f = fract(m / vec2(4.0, 7.0));
		vec2 lo = vec2(hash(cell + 3.1), hash(cell + 5.7)) * 0.35;
		vec2 hi = lo + 0.35 + vec2(hash(cell + 9.2), hash(cell + 1.3)) * 0.3;
		float in_p = step(lo.x, f.x) * step(f.x, hi.x) * step(lo.y, f.y) * step(f.y, hi.y);
		float edge = in_p * (1.0 - smoothstep(0.0, 0.03, min(min(f.x - lo.x, hi.x - f.x), min(f.y - lo.y, hi.y - f.y))));
		col = mix(col, cb * 0.62, in_p);
		col *= 1.0 - edge * 0.35;
		rough = mix(rough, 0.8, in_p);
	}

	// --- fissures (bords de cellules), surtout là où la route est vieille
	float cr = texture(crack_tex, wpos.xz * 0.09).r;
	float crack = smoothstep(0.035, 0.0, cr) * smoothstep(0.35, 0.75, n2 + k_old * 0.4) * wear;
	col *= 1.0 - crack * 0.6;
	nrm = mix(nrm, vec3(0.5 + (n3 - 0.5) * 0.8, 0.5, 0.75), crack * 0.6);

	// --- traces de roues : bandes plus lisses et plus foncées au milieu de chaque voie
	float lane_u = abs(u - 0.5) * 2.0;    // 0 au centre, 1 au bord
	float tracks = band(lane_u, 0.32, 0.1) + band(lane_u, 0.72, 0.1);
	col *= 1.0 - tracks * 0.12 * wear;
	rough -= tracks * 0.1 * wear;

	// --- taches d'huile au milieu des voies
	float oil = smoothstep(0.78, 0.86, texture(noise_tex, wpos.xz * 0.35 + 0.13).r) * band(lane_u, 0.5, 0.25) * wear;
	col = mix(col, col * 0.45, oil * 0.8);
	rough -= oil * 0.25;

	// --- flaques le long du caniveau (sombres, presque miroir)
	float puddle = smoothstep(0.72 - puddles * 0.06, 0.76 - puddles * 0.06, texture(noise_tex, wpos.xz * 0.08 + 0.55).r) * smoothstep(0.8, 0.97, lane_u) * wear * min(puddles, 1.0);
	col = mix(col, col * 0.55, puddle);
	rough = mix(rough, 0.04, puddle);
	nrm = mix(nrm, vec3(0.5, 0.5, 1.0), puddle);

	// --- marquages peints, usés par endroits
	float paint = 0.0;
	paint += band(u, 0.5, 0.07 / width) * step(fract(v / 6.0), 0.55) * lanes;
	paint += (band(u, 0.35 / width, 0.07 / width) + band(u, 1.0 - 0.35 / width, 0.07 / width)) * lanes;
	float zebra = step(0.5, fract(m.x / 1.0 + 0.25)) * step(0.6, abs(m.x) + 0.6) * step(abs(m.x), width * 0.5 - 0.5);
	float ends = (step(0.6, v) * step(v, 3.6) + step(L - 3.6, v) * step(v, L - 0.6)) * crosswalk;
	paint = max(paint, zebra * ends);
	float stop_line = crosswalk * lanes * band(v, 4.3, 0.22) * step(u, 0.5) + crosswalk * lanes * band(v, L - 4.3, 0.22) * step(0.5, u);
	paint = max(paint, stop_line);
	float worn = smoothstep(0.25, 0.6, n3 + (1.0 - tracks) * 0.3 - wear * 0.2);
	paint *= mix(1.0, worn, wear) * clamp(texture(asph_a_h, tuv).r * 1.4 + 0.2, 0.0, 1.0);
	col = mix(col, vec3(0.86, 0.86, 0.82), clamp(paint, 0.0, 1.0) * 0.9);
	rough = mix(rough, 0.65, paint);

	// --- plaques d'égout (une tous les ~35 m sur une voie)
	float mh_v = fract(v / 35.0) * 35.0 - 17.0;
	vec2 mh = vec2(m.x + width * 0.22, mh_v);
	float r = length(mh);
	if (r < 0.42 && L > 20.0) {
		float rings = sin(r * 60.0) * 0.5 + 0.5;
		float grid = step(0.5, fract(mh.x * 6.0)) * step(0.5, fract(mh.y * 6.0));
		col = mix(vec3(0.16, 0.16, 0.17), vec3(0.24, 0.23, 0.22), grid * 0.6 + rings * 0.2);
		rough = 0.45;
		nrm = vec3(0.5 + 0.15 * (grid - 0.5), 0.5, 1.0);
		float rim = smoothstep(0.36, 0.42, r);
		col *= 1.0 - rim * 0.4;
	}

	ALBEDO = col;
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = 1.2;
	ROUGHNESS = clamp(rough, 0.03, 1.0);
	SPECULAR = 0.45;
}
