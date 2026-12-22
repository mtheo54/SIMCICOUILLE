shader_type spatial;
// Terrain du monde du dessus : facettes plates (couleur par triangle, donnée par le générateur), éclairage dessin
// animé en deux aplats, et DÉTAILS DE SURFACE avec du relief (bosselage calculé dans le shader, qui accroche la
// lumière) : pavés arrondis et joints dans les rues, grandes dalles sur la place, terre battue, cailloux et ornières
// sur les routes, sillons dans les champs, strates dans la roche, scintillement de la neige, et dans l'herbe :
// touffes plus sombres, trèfles, petites fleurs, cailloux et terre. Les détails s'estompent avec la distance.
// UV = (pavés, dalles), UV2 = (route, champ) : poids par sommet, interpolés entre les sommets.
render_mode cull_disabled;

uniform vec4 teinte_ombre : source_color = vec4(0.42, 0.36, 0.62, 1.0);
uniform float grain = 0.05;
uniform float relief = 1.0;
global uniform float details_portee;

varying vec3 p_monde;
varying vec4 v_mat;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec2 hash2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

float bruit(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// cellules de Voronoï : x = distance au bord, y = hasard de la cellule, z = distance au centre
vec3 voronoi(vec2 x) {
	vec2 n = floor(x);
	vec2 f = fract(x);
	float d1 = 8.0;
	float d2 = 8.0;
	vec2 id = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = hash2(n + g) * 0.85 + 0.075;
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = n + g;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec3(sqrt(d2) - sqrt(d1), hash(id), sqrt(d1));
}

// hauteur des détails de surface au point xz (sert au relief)
float hauteur_details(vec2 xz, float y, float sol, float pave, float dalle, float route, float champ, float roche) {
	float h = 0.0;
	if (sol > 0.01) {
		float touffes = smoothstep(0.45, 0.75, bruit(xz * 0.9) * 0.7 + bruit(xz * 3.1) * 0.3);
		vec3 tr = voronoi(xz * 2.2);
		float trefle = (1.0 - smoothstep(0.12, 0.2, tr.z)) * step(0.7, tr.y);
		vec3 cx = voronoi(xz * 1.3 + 5.0);
		float caillou = (1.0 - smoothstep(0.08, 0.12, cx.z)) * step(0.9, cx.y);
		h += sol * (touffes * 0.05 + trefle * 0.03 + caillou * (1.0 - cx.z / 0.12) * 0.06);
	}
	if (pave > 0.01) {
		vec3 v = voronoi(xz * 2.8);
		h += pave * smoothstep(0.0, 0.14, v.x) * (1.0 - v.z * 0.7) * 0.07;
	}
	if (dalle > 0.01) {
		vec2 t = xz / vec2(1.4, 0.9);
		t.x += step(1.0, mod(floor(t.y), 2.0)) * 0.5;
		vec2 f = fract(t);
		float bd = min(min(f.x, 1.0 - f.x) * 1.4, min(f.y, 1.0 - f.y) * 0.9);
		h += dalle * (smoothstep(0.0, 0.07, bd) * 0.04 + bruit(xz * 4.0) * 0.006);
	}
	if (route > 0.01) {
		vec3 v = voronoi(xz * 5.0);
		float gravier = (1.0 - smoothstep(0.1, 0.16, v.z)) * step(0.72, v.y);
		h += route * (gravier * 0.035 + bruit(xz * 6.0) * 0.02);
	}
	if (champ > 0.01) {
		h += champ * sin(xz.x * 3.14159 * 1.25) * 0.06;
	}
	if (roche > 0.01) {
		h += roche * (sin(y * 2.2 + bruit(xz * 0.3) * 6.0) * 0.12 + bruit(xz * 2.0) * 0.06);
	}
	return h;
}

void vertex() {
	p_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_mat = vec4(UV, UV2);
}

void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));      // couleurs des sommets en sRGB
	vec2 xz = p_monde.xz;
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float dist = length(p_monde - CAMERA_POSITION_WORLD);
	float proche = details_portee > 0.0 ? 1.0 - smoothstep(details_portee * 0.6, details_portee, dist) : 0.0;
	float n = bruit(xz * 1.5) * 0.6 + bruit(xz * 0.4) * 0.4;
	c *= 1.0 - grain + 2.0 * grain * n;
	float h = 0.0;
	float force = 0.0;
	float pave = smoothstep(0.35, 0.6, v_mat.x);
	float dalle = smoothstep(0.35, 0.6, v_mat.y);
	float route = smoothstep(0.35, 0.6, v_mat.z);
	float champ = smoothstep(0.35, 0.6, v_mat.w);
	float pente = 1.0 - nw.y;
	if (proche > 0.0) {
		// --- herbe et sol nu (par défaut) ---
		float sol = (1.0 - pave) * (1.0 - dalle) * (1.0 - route) * (1.0 - champ) * (1.0 - smoothstep(0.35, 0.5, pente));
		if (sol > 0.01) {
			float touffes = smoothstep(0.45, 0.75, bruit(xz * 0.9) * 0.7 + bruit(xz * 3.1) * 0.3);
			vec3 cg = c * mix(1.08, 0.78, touffes);
			// trèfles : petites taches rondes plus claires
			vec3 tr = voronoi(xz * 2.2);
			float trefle = (1.0 - smoothstep(0.12, 0.2, tr.z)) * step(0.7, tr.y);
			cg = mix(cg, cg * vec3(1.05, 1.18, 0.95), trefle * 0.7);
			// petites fleurs blanches et jaunes
			vec3 fl = voronoi(xz * 3.7 + 17.0);
			float fleur = (1.0 - smoothstep(0.04, 0.07, fl.z)) * step(0.93, fl.y);
			cg = mix(cg, fl.y > 0.965 ? vec3(1.0, 0.85, 0.2) : vec3(0.95, 0.95, 0.9), fleur);
			// terre et cailloux
			float terre = smoothstep(0.78, 0.86, bruit(xz * 0.55 + 31.0));
			cg = mix(cg, vec3(0.32, 0.22, 0.13), terre * 0.55);
			vec3 cx = voronoi(xz * 1.3 + 5.0);
			float caillou = (1.0 - smoothstep(0.08, 0.12, cx.z)) * step(0.9, cx.y);
			cg = mix(cg, vec3(0.5, 0.49, 0.47) * (0.8 + cx.y * 0.3), caillou);
			c = mix(c, cg, sol * proche);
			h += sol * (touffes * 0.25 + trefle * 0.15 + caillou * (1.0 - cx.z / 0.12) * 0.8 - terre * 0.2);
			force += sol * 0.6;
		}
		// --- pavés arrondis ---
		if (pave > 0.01) {
			vec3 v = voronoi(xz * 2.8);
			float bord = smoothstep(0.02, 0.14, v.x);
			vec3 pierre = vec3(0.56, 0.54, 0.52) * (0.78 + v.y * 0.4) * mix(vec3(1.0), vec3(1.06, 1.0, 0.92), step(0.5, hash(vec2(v.y, 3.0))));
			pierre *= 0.92 + bruit(xz * 9.0) * 0.16;
			vec3 joint = vec3(0.18, 0.15, 0.12);
			c = mix(c, mix(joint, pierre, bord), pave);
			h += pave * bord * (1.0 - v.z * 0.6) * 1.2;
			force += pave * 1.6;
		}
		// --- grandes dalles (place) : appareil à joints décalés ---
		if (dalle > 0.01) {
			vec2 t = xz / vec2(1.4, 0.9);
			t.x += step(1.0, mod(floor(t.y), 2.0)) * 0.5;
			vec2 id = floor(t);
			vec2 f = fract(t);
			float bd = min(min(f.x, 1.0 - f.x) * 1.4, min(f.y, 1.0 - f.y) * 0.9);
			float bord = smoothstep(0.015, 0.07, bd);
			float r = hash(id);
			vec3 pierre = vec3(0.7, 0.67, 0.6) * (0.82 + r * 0.3);
			float fissure = (1.0 - smoothstep(0.0, 0.015, abs(bruit(xz * 2.5 + r * 10.0) - 0.5))) * step(0.7, r);
			pierre *= 1.0 - fissure * 0.4;
			c = mix(c, mix(vec3(0.25, 0.22, 0.18), pierre, bord), dalle);
			h += dalle * (bord * 0.9 - fissure * 0.4 + (bruit(xz * 4.0) - 0.5) * 0.15);
			force += dalle * 1.3;
		}
		// --- route de terre : cailloux, ornières ---
		if (route > 0.01) {
			vec3 terreR = c * (0.85 + bruit(xz * 3.0) * 0.3);
			vec3 v = voronoi(xz * 5.0);
			float gravier = (1.0 - smoothstep(0.1, 0.16, v.z)) * step(0.72, v.y);
			terreR = mix(terreR, vec3(0.55, 0.52, 0.48) * (0.8 + v.y * 0.3), gravier);
			float orniere = smoothstep(0.55, 0.75, bruit(xz * vec2(0.6, 6.0))) * 0.5 + smoothstep(0.55, 0.75, bruit(xz * vec2(6.0, 0.6))) * 0.5;
			terreR *= 1.0 - orniere * 0.15;
			c = mix(c, terreR, route);
			h += route * (gravier * 0.9 - orniere * 0.5 + bruit(xz * 6.0) * 0.2);
			force += route * 1.0;
		}
		// --- champs : sillons ---
		if (champ > 0.01) {
			float s = sin(xz.x * 3.14159 * 1.25);
			c *= 1.0 - champ * (0.12 - s * 0.12);
			h += champ * s * 0.6;
			force += champ * 0.8;
		}
		// --- roche : strates sur les pentes ---
		float roche = smoothstep(0.35, 0.55, pente);
		if (roche > 0.01) {
			float st = sin(p_monde.y * 2.2 + bruit(xz * 0.3) * 6.0);
			c *= 1.0 - roche * (0.1 - st * 0.1);
			h += roche * (st * 0.5 + bruit(vec2(xz.x + xz.y, p_monde.y) * 2.0) * 0.3);
			force += roche * 1.2;
		}
	}
	// neige : scintillement
	float neige = smoothstep(0.85, 0.92, min(c.r, min(c.g, c.b)));
	float etincelle = step(0.985, hash(floor(xz * 6.0) + floor(TIME * 2.0))) * neige * proche;
	// relief : pente exacte des détails (trois échantillons), projetée sur la facette
	vec3 nb = nw;
	if (proche > 0.0 && relief > 0.0) {
		float sol2 = (1.0 - pave) * (1.0 - dalle) * (1.0 - route) * (1.0 - champ) * (1.0 - smoothstep(0.35, 0.5, pente));
		float roche2 = smoothstep(0.35, 0.55, pente);
		float e = 0.03;
		float h0 = hauteur_details(xz, p_monde.y, sol2, pave, dalle, route, champ, roche2);
		float hx = hauteur_details(xz + vec2(e, 0.0), p_monde.y, sol2, pave, dalle, route, champ, roche2);
		float hz = hauteur_details(xz + vec2(0.0, e), p_monde.y, sol2, pave, dalle, route, champ, roche2);
		vec3 g = vec3((hx - h0) / e, 0.0, (hz - h0) / e) * proche * relief;
		g -= nw * dot(g, nw);
		nb = normalize(nw - g);
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(nb, 0.0)).xyz);
	ALBEDO = c;
	EMISSION = vec3(etincelle * 0.8);
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}

void light() {
	float d = dot(NORMAL, LIGHT);
	float ombre = smoothstep(0.35, 0.55, ATTENUATION);
	float clair = smoothstep(0.0, 0.08, d) * ombre;
	float plein = smoothstep(0.45, 0.55, d) * ombre;
	vec3 l = LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += l * mix(teinte_ombre.rgb * 0.6 + 0.08, vec3(1.0), clair * 0.75 + plein * 0.25);
}
