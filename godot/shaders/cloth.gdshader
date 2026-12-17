shader_type spatial;
render_mode cull_disabled;
// Tissu des vêtements modélisés dans Blender (tools/blender/make_clothes.py).
// Trame du tissu (textures CC0 ambientCG), plis aux coudes / genoux / chevilles / taille, côtes aux poignets,
// patte de boutonnage ou fermeture éclair, semelle des chaussures, intérieur du vêtement plus sombre.
// COLOR.r = position le long du bras, COLOR.g = le long de la jambe (0 = aucun), COLOR.a = 1 devant ;
// UV = projection du tissu (m / 2), UV2 = (hauteur au repos, x au repos).

uniform sampler2D fabric : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fabric_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fabric_r : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(0.5);
uniform vec3 tint2 : source_color = vec3(0.9);   // semelle, boutons
uniform float fabric_scale = 12.0;               // répétitions de la texture par unité UV
uniform float keep_color = 0.0;                  // 1 = garder la couleur de la texture (jean)
uniform int kind = 0;        // 0 simple, 1 jean, 2 chemise, 3 veste, 4 chaussures, 5 maille côtelée
uniform float waist = 1.15;
uniform float folds = 1.0;

varying vec4 bc;      // hauteur, bras, jambe, devant
varying vec2 rest;

void vertex() {
	float at = COLOR.r < 0.05 ? -1.0 : (COLOR.r - 0.1) / 0.75;
	float lt = COLOR.g < 0.05 ? -1.0 : (COLOR.g - 0.1) / 0.75;
	bc = vec4(UV2.x, at, lt, COLOR.a);
	rest = UV2;
}

float band(float x, float c, float w) { return smoothstep(w, 0.0, abs(x - c)); }

// relief des plis (en mètres)
float fold_height(vec2 uv) {
	float h = 0.0;
	float wob = sin(uv.x * 37.0 + uv.y * 23.0) * 0.6 + sin(uv.y * 61.0 - uv.x * 13.0) * 0.4;
	if (bc.y > -0.5) {
		// coude (pli en accordéon) et poignet
		h += sin(bc.y * 110.0 + wob * 2.5) * band(bc.y, 0.5, 0.13) * 0.0035;
		h += sin(bc.y * 160.0 + wob * 2.0) * band(bc.y, 0.95, 0.08) * 0.0025;
	} else if (bc.z > -0.5) {
		// genou, derrière du genou, chevilles qui s'empilent
		h += sin(bc.z * 90.0 + wob * 2.5) * band(bc.z, 0.5, 0.12) * 0.004;
		h += sin(bc.z * 140.0 + wob * 3.0) * band(bc.z, 0.88, 0.09) * 0.005 * (kind == 1 || kind == 5 ? 1.0 : 0.3);
		h += sin(bc.z * 60.0 + rest.y * 40.0) * band(bc.z, 0.05, 0.1) * 0.003;
	} else {
		// taille : plis en biais
		h += sin(bc.x * 120.0 + rest.y * 45.0 + wob) * band(bc.x, waist - 0.03, 0.12) * 0.003;
	}
	return h * folds;
}

void fragment() {
	vec2 uv = UV * fabric_scale;
	vec3 tex = texture(fabric, uv).rgb;
	vec3 col = mix(tex * tint * 2.2, tex * mix(vec3(1.0), tint * 2.0, 0.35), keep_color);
	vec3 nrm = texture(fabric_n, uv).rgb;
	float rough = clamp(texture(fabric_r, uv).r * 0.4 + 0.6, 0.0, 1.0);
	float spec = 0.3;

	// plis : relief calculé à l'écran (bump)
	float fh = fold_height(UV);
	vec3 dpx = dFdx(VERTEX), dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL), r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(fh) * r1 + dFdy(fh) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad * 1.0);
	col *= 1.0 - clamp(-fh * 90.0, 0.0, 0.22);     // creux des plis plus sombres

	float front = bc.w;
	float x = abs(rest.y);
	if (kind == 1) {
		// jean : délavé sur le devant des cuisses et aux genoux, couture au milieu devant
		float fade = (bc.z > -0.5 ? band(bc.z, 0.3, 0.25) + band(bc.z, 0.5, 0.08) * 0.6 : 0.0) * front;
		col = mix(col, col * 1.35 + vec3(0.02, 0.03, 0.05), clamp(fade, 0.0, 1.0) * 0.45);
		float fly = (bc.z < -0.5) ? band(x, 0.0, 0.004) * front : 0.0;
		col = mix(col, vec3(0.5, 0.33, 0.15), fly * 0.8);
	} else if (kind == 2 && front > 0.5 && bc.y < -0.5 && bc.z < -0.5) {
		// chemise : patte de boutonnage et boutons
		float placket = band(x, 0.0, 0.016);
		col *= 1.0 - band(x, 0.016, 0.0025) * 0.3;
		float btn = band(fract(bc.x * 11.0), 0.5, 0.06) * band(x, 0.0, 0.006) * step(waist - 0.12, bc.x);
		col = mix(col, tint2, btn);
		rough = mix(rough, 0.3, btn);
		nrm = mix(nrm, vec3(0.5, 0.5, 1.0), placket * 0.5);
	} else if (kind == 3 && front > 0.5 && bc.y < -0.5) {
		// veste : fermeture éclair
		float zip = band(x, 0.0, 0.006);
		float teeth = step(0.5, fract(bc.x * 260.0));
		col = mix(col, vec3(0.08), zip * (0.6 + teeth * 0.3));
		rough = mix(rough, 0.35, zip);
		spec = mix(spec, 0.6, zip);
	} else if (kind == 4) {
		// chaussures : semelle (bande du bas), lacets sur le dessus du pied
		float sole = smoothstep(0.03, 0.022, bc.x);
		col = mix(col, tint2, sole);
		rough = mix(rough, 0.75, sole);
		nrm = mix(nrm, vec3(0.5, 0.5, 1.0), sole);
		col *= 1.0 - band(bc.x, 0.03, 0.002) * 0.4;
	}
	// côtes de maille (bas du sweat, poignets, chevilles du jogging)
	if (kind == 5) {
		float cuff = max(band(bc.y, 1.0, 0.06) * step(-0.5, bc.y), band(bc.z, 0.96, 0.05) * step(-0.5, bc.z));
		cuff = max(cuff, (bc.y < -0.5 && bc.z < -0.5) ? smoothstep(waist - 0.04, waist - 0.07, bc.x) : 0.0);
		float ribs = sin((UV.x + UV.y) * 700.0) * 0.5 + 0.5;
		col *= 1.0 - cuff * ribs * 0.18;
		nrm = mix(nrm, vec3(0.5 + (ribs - 0.5) * 0.4, 0.5, 1.0), cuff * 0.7);
	}
	// intérieur du vêtement (on le voit au col, aux manches) : plus sombre
	if (!FRONT_FACING) {
		col *= 0.45;
		NORMAL = -NORMAL;
	}
	ALBEDO = col;
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = rough;
	SPECULAR = spec;
	// tissu : un peu de lumière diffusée au bord (effet velouté)
	RIM = 0.25;
	RIM_TINT = 0.6;
	BACKLIGHT = col * 0.08;
}
