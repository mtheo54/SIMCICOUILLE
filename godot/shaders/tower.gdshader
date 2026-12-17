shader_type spatial;
// Façades des tours du quartier d'affaires, sans texture : tout est calculé à partir des coordonnées en mètres.
//   UV       = (abscisse le long de la façade, hauteur depuis le pied de la tour), en mètres
//   COLOR    = teinte (verre ou mur), COLOR.a = style : 0 mur-rideau, 0.5 bandeaux et fenêtres en ruban, 1 pierre
//   UV2      = (graine de la tour, hauteur du hall vitré)
// Chaque vitre a sa rugosité et une infime inclinaison : les reflets du ciel se brisent d'une vitre à l'autre,
// comme sur un vrai mur-rideau. Le détail fin s'efface avec la distance (pas de moiré).
render_mode cull_back;

varying vec3 v_tint;
varying float v_style;
varying float v_seed;
varying float v_lobby;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// 1 sur une ligne de largeur w (en fraction de cellule) au bord de la cellule, adoucie selon la taille du pixel
float edge_line(float x, float w) {
	float f = fract(x);
	float d = min(f, 1.0 - f);
	float aa = max(fwidth(x), 1e-4);
	return 1.0 - smoothstep(w * 0.5 - aa, w * 0.5 + aa, d);
}

// 1 dans la bande [a, b] de la cellule (fraction), adoucie
float band(float x, float a, float b) {
	float f = fract(x);
	float aa = max(fwidth(x), 1e-4);
	return smoothstep(a - aa, a + aa, f) * (1.0 - smoothstep(b - aa, b + aa, f));
}

void vertex() {
	v_tint = COLOR.rgb;
	v_style = COLOR.a;
	v_seed = UV2.x;
	v_lobby = UV2.y;
}

void fragment() {
	vec2 uv = UV;
	bool lobby = uv.y < v_lobby;
	float floor_h = v_style > 0.75 ? 3.4 : 3.8;
	float bay = v_style > 0.75 ? 2.6 : (v_style > 0.25 ? 3.2 : 1.55);
	if (lobby) {
		floor_h = max(v_lobby, 1.0);
		bay = 3.0;
	}
	vec2 cell = vec2(uv.x / bay, (uv.y - (lobby ? 0.0 : v_lobby)) / floor_h);
	vec2 id = floor(cell) + vec2(v_seed * 13.1, v_seed * 7.7);
	float r1 = hash12(id);
	float r2 = hash12(id + 19.7);
	// quand une cellule fait moins de ~3 pixels, on passe à la couleur moyenne de la façade
	float far = smoothstep(0.12, 0.45, max(fwidth(cell.x), fwidth(cell.y)));

	vec3 glass = v_tint * 0.22;
	vec3 frame = vec3(0.5, 0.52, 0.55);
	vec3 alb;
	float metal;
	float rough;
	float is_glass;

	if (lobby) {
		// hall : grandes baies toute hauteur, intérieur clair et chaud
		float mull = edge_line(cell.x, 0.05);
		float sill = band(cell.y, 0.0, 0.04) + band(cell.y, 0.96, 1.0);
		float fr = clamp(mull + sill, 0.0, 1.0);
		vec3 inside = vec3(0.42, 0.38, 0.32) * (0.7 + 0.5 * r1);
		alb = mix(mix(glass * 1.4, inside, 0.45), frame * 0.6, fr);
		metal = mix(0.55, 0.9, fr);
		rough = mix(0.06, 0.3, fr);
		is_glass = 1.0 - fr;
	} else if (v_style < 0.25) {
		// mur-rideau : allège opaque au niveau des planchers, montants fins
		float spandrel = band(cell.y, 0.0, 0.2);
		float mull = edge_line(cell.x, 0.07);
		float transom = edge_line(cell.y, 0.03);
		float fr = clamp(mull + transom, 0.0, 1.0);
		float blinds = step(0.72, r1) * (1.0 - spandrel);          // stores baissés derrière certaines vitres
		vec3 pane = mix(glass, v_tint * 0.45 + 0.12, blinds * 0.5);
		pane = mix(pane, v_tint * 0.32, spandrel);
		alb = mix(pane, frame, fr);
		metal = mix(0.85, 0.9, fr);
		rough = mix(0.035 + r2 * 0.07 + blinds * 0.06, 0.32, fr);
		is_glass = (1.0 - fr) * (1.0 - spandrel);
	} else if (v_style < 0.75) {
		// bandeaux clairs et fenêtres en ruban
		float wall = band(cell.y, 0.0, 0.42);
		float mull = edge_line(cell.x, 0.05) * (1.0 - wall);
		vec3 concrete = mix(vec3(0.5, 0.51, 0.52), v_tint, 0.35) * (0.94 + 0.06 * r2);
		float blinds = step(0.7, r1);
		vec3 pane = mix(glass, v_tint * 0.5 + 0.1, blinds * 0.45);
		alb = mix(mix(pane, frame * 0.8, mull), concrete, wall);
		metal = mix(mix(0.85, 0.8, mull), 0.0, wall);
		rough = mix(mix(0.05 + r2 * 0.06, 0.3, mull), 0.75, wall);
		is_glass = (1.0 - wall) * (1.0 - mull);
	} else {
		// pierre et fenêtres percées
		float win = band(cell.x, 0.22, 0.78) * band(cell.y, 0.22, 0.86);
		vec3 stone = v_tint * (0.9 + 0.12 * r2);
		float frame_l = clamp(band(cell.x, 0.19, 0.81) * band(cell.y, 0.19, 0.89) - win, 0.0, 1.0);
		vec3 pane = mix(vec3(0.05, 0.06, 0.07), vec3(0.32, 0.3, 0.27), step(0.75, r1) * 0.6);
		alb = mix(mix(stone, stone * 0.75, frame_l), pane, win);
		metal = win * 0.8;
		rough = mix(0.82, 0.08 + r2 * 0.06, win);
		is_glass = win;
	}
	// moyenne lointaine : surtout le reflet du ciel sur du verre sombre
	vec3 avg = v_style > 0.75 ? v_tint * 0.85 : (v_style > 0.25 ? mix(glass, mix(vec3(0.5, 0.51, 0.52), v_tint, 0.35), 0.45) : v_tint * 0.26);
	float avg_metal = v_style > 0.75 ? 0.15 : (v_style > 0.25 ? 0.5 : 0.85);
	float avg_rough = v_style > 0.75 ? 0.7 : (v_style > 0.25 ? 0.35 : 0.1);
	ALBEDO = mix(alb, avg, far);
	METALLIC = mix(metal, avg_metal, far);
	ROUGHNESS = mix(rough, avg_rough, far);
	SPECULAR = 0.5;
	// légère inclinaison propre à chaque vitre
	vec2 tilt = (vec2(r1, r2) - 0.5) * 0.06 * is_glass * (1.0 - far);
	NORMAL_MAP = vec3(0.5 + tilt.x, 0.5 + tilt.y, 1.0);
}
