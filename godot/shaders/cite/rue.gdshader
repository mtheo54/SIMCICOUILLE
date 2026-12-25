shader_type spatial;
#include "res://shaders/cite/commun.gdshaderinc"
// Chaussée trempée. UV en mètres (x en travers depuis l'axe, y en long) ; UV2.x demi-largeur, UV2.y distance au carrefour le plus proche (négatif : dans le carrefour).
uniform sampler2D coul : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rel : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pave_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pave_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pave_o : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 pm;
void vertex() { pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float trait(float x, float c, float l) { float w = fwidth(x) + 0.001; return smoothstep(l + w, l, abs(x - c)); }
// distance au bord de la cellule la plus proche (faïençage du bitume) et numéro de la cellule
vec2 mailles(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	float a = 9.0, b = 9.0, n = 0.0;
	for (int y = -1; y < 2; y++) for (int x = -1; x < 2; x++) {
		vec2 g = vec2(float(x), float(y));
		float d = length(g + hach2(i + g) * 0.9 - f);
		if (d < a) { b = a; a = d; n = hach(i + g + 3.0); }
		else if (d < b) b = d;
	}
	return vec2(b - a, n);
}
// nid-de-poule : profondeur 0..1 au point p (cases de 5,5 m, une sur quatre environ, plus dans les quartiers pauvres)
float trou(vec2 p, float mis) {
	vec2 i = floor(p / 5.5), f = fract(p / 5.5) - 0.5;
	float h = hach(i + 21.0);
	if (h > 0.13 + mis * 0.3) return 0.0;
	vec2 d = (f - (hach2(i + 4.0) - 0.5) * 0.55) * 5.5;
	d.x *= 1.0 + hach(i + 9.0) * 0.7;
	float r = mix(0.28, 0.85, hach(i + 13.0)) * (1.0 + mis * 0.45);
	float b = (bruit(p * 3.1) - 0.5) * 0.42 + (bruit(p * 9.0) - 0.5) * 0.13;
	return smoothstep(r, r * 0.62, length(d) + b * r * 1.5);
}
void fragment() {
	if (cite_leger > 0.5) {
		vec4 q = quartier(pm);
		float x = UV.x, l = UV2.x, k = UV2.y;
		vec3 c = (texture(coul, UV / 3.0).rgb * 1.8 + 0.022) * 0.95;
		float pv = smoothstep(0.4, 0.6, q.w);
		if (pv > 0.01) c = mix(c, texture(pave_c, pm.xz / 3.2).rgb * 0.7, pv);
		float p = 0.0;
		if (k > 5.6) {
			p = max(max(trait(x, -0.14, 0.06), trait(x, 0.14, 0.06)), trait(abs(x), l - 0.35, 0.06));
			if (l > 5.5) p = max(p, trait(abs(x), l * 0.5, 0.06) * step(fract(UV.y / 7.0), 0.45));
		}
		if (k > 5.0 && k < 5.5) p = max(p, step(abs(x), l - 0.3));
		if (k > 0.7 && k < 4.2) p = max(p, step(fract(x / 1.1 + 0.25), 0.5) * step(abs(x), l - 0.5));
		c = mix(c, vec3(0.5, 0.5, 0.47), p * 0.75 * (1.0 - pv));
		float mou = cite_pluie * (1.0 - q.y);
		float fl = mou * smoothstep(0.5, 0.64, bruit(pm.xz * vec2(0.46, 0.34)));
		ALBEDO = mix(c * mix(1.0, 0.7, mou), vec3(0.72, 0.78, 0.86), q.y * 0.6);
		ROUGHNESS = mix(mix(0.8, 0.5, mou), 0.08, fl);
		SPECULAR = 0.5;
	} else {
		vec4 q = quartier(pm);
		float mis = misere(pm);
		float x = UV.x, l = UV2.x, k = UV2.y;
		float pres = smoothstep(75.0, 35.0, length(VERTEX));   // le détail fin s'efface au loin
		vec2 uv = UV / 3.0;
		float g = nuage(pm.xz * 0.13);
		float g2 = nuage(pm.xz * 0.7 + 8.0);
		vec3 a = texture(coul, uv).rgb;
		vec3 b = texture(coul, uv * 0.37 + 0.3).rgb;
		vec3 c = (mix(a, b, 0.4) * 1.8 + 0.022) * (0.75 + 0.6 * g);
		vec3 n = texture(rel, uv).rgb;
		vec3 o = texture(orm, uv).rgb;
		// chaque portion a été refaite à une époque différente : teinte et grain changent d'un tronçon à l'autre
		float tz = UV.y + bruit(vec2(UV.x * 0.8, UV.y * 0.05)) * 1.1;
		float por = hach(vec2(floor(tz / 23.0), floor(l * 3.0) + 3.0));
		c *= mix(vec3(0.62, 0.64, 0.68), vec3(1.25, 1.2, 1.12), por);
		float joint = smoothstep(0.045, 0.0, (0.5 - abs(fract(tz / 23.0) - 0.5)) * 23.0);
		// rustines de goudron aux bords coulés
		vec2 rc = floor(pm.xz / vec2(4.5, 6.5));
		vec2 rf = fract(pm.xz / vec2(4.5, 6.5));
		vec2 rm = (vec2(0.3, 0.29) + 0.2 * hach2(rc + 2.0)) * 0.5;
		vec2 rd = (abs(rf - 0.45) - rm) * vec2(4.5, 6.5) + (g2 - 0.5) * 0.12;
		float rb = max(rd.x, rd.y);
		float ru = step(hach(rc), 0.2 + mis * 0.22);
		float rust = ru * smoothstep(0.03, -0.03, rb);
		float coule = ru * smoothstep(0.1, 0.03, abs(rb + 0.02));
		c = mix(c, c * (0.38 + 0.4 * hach(rc + 7.0)), rust);
		// tranchée rebouchée, tout le long d'un tronçon : l'eau et les câbles passent dessous
		float th = hach(vec2(floor(UV.y / 64.0), floor(l * 3.0) + 40.0));
		float tx = abs(x - (th - 0.5) * l * 1.1 + (bruit(vec2(UV.y * 0.4, 1.0)) - 0.5) * 0.12) - 0.42;
		float tr = step(0.38, fract(th * 7.0)) * step(5.0, k);
		float tranche = tr * smoothstep(0.03, -0.02, tx);
		coule = max(coule, tr * smoothstep(0.07, 0.02, abs(tx)) * 0.9);
		c = mix(c, c * 0.6 + 0.004, tranche);
		// fissures longues, certaines colmatées au goudron brillant ; faïençage là où la chaussée fatigue
		float orn0 = trait(abs(abs(x) - l * 0.5), 0.85, 0.35);
		float fb = bruit(pm.xz * 0.42 + 3.0) + bruit(pm.xz * 2.6) * 0.16;
		float fw = fwidth(fb) + 0.004;
		float fis = smoothstep(fw + 0.006, 0.0, abs(fb - 0.58)) * smoothstep(0.42, 0.6, g2);
		float colm = smoothstep(0.028 + fw, 0.018, abs(bruit(pm.xz * vec2(0.33, 0.2) + 31.0) + bruit(pm.xz * 1.3) * 0.12 - 0.55)) * smoothstep(0.5, 0.6, nuage(pm.xz * 0.09 + 60.0)) * (1.0 - rust);
		float fat = smoothstep(0.6 - mis * 0.08, 0.72 - mis * 0.08, nuage(pm.xz * 0.27 + 15.0) + orn0 * 0.05) * (1.0 - rust) * pres;
		vec2 m1 = vec2(1.0, 0.5);
		if (fat > 0.01) m1 = mailles(pm.xz * 6.5 + vec2(bruit(pm.xz * 4.0), bruit(pm.xz * 4.0 + 9.0)) * 1.1);
		float fai = smoothstep(0.1, 0.02, m1.x) * fat * (0.55 + 0.45 * bruit(pm.xz * 2.1));
		c *= 1.0 - 0.8 * max(fis * (1.0 - rust), fai);
		c *= mix(1.0, 0.93 + 0.09 * m1.y, fat);
		coule = max(coule, colm);
		c = mix(c, vec3(0.012, 0.012, 0.014), coule * 0.9);
		c *= 1.0 - joint * 0.7;
		// taches d'huile, traces de gomme
		vec2 hc = floor(pm.xz / 3.7), hf = (fract(pm.xz / 3.7) - 0.5) * 3.7 - (hach2(hc + 50.0) - 0.5) * 1.8;
		float huile = step(hach(hc + 33.0), 0.22) * smoothstep(0.75, 0.15, length(hf) + (g2 - 0.5) * 0.9);
		float gx = (th - 0.5) * 3.0 + sin(UV.y * 0.07 + th * 20.0) * 1.3;
		float gz = UV.y / 31.0 + th * 9.0, gf = fract(gz);
		float gomme = max(trait(x, gx - 0.8, 0.09), trait(x, gx + 0.8, 0.09) * 0.7) * step(0.55, hach(vec2(floor(gz), floor(l * 3.0) + 70.0))) * smoothstep(0.1, 0.35, gf) * smoothstep(0.72, 0.5, gf) * (0.5 + 0.7 * a.g * 4.0) * step(5.0, k);
		c *= 1.0 - 0.62 * max(huile, gomme * 0.8);
		// pavés dans le vieux quartier
		float pv = smoothstep(0.4, 0.6, q.w);
		vec2 up = pm.xz / 3.2;
		c = mix(c, texture(pave_c, up).rgb * 0.75 * (0.7 + 0.5 * g), pv);
		n = mix(n, texture(pave_n, up).rgb, pv);
		o = mix(o, texture(pave_o, up).rgb, pv);
		float r = mix(0.82, 0.7, rust);
		r = mix(r, 0.3, max(coule, huile * 0.8) * (1.0 - pv));
		// peinture au sol : usée par les roues, écaillée, coupée par les réparations
		float us = smoothstep(0.32, 0.6, g2 + 0.25 * a.r * 3.0 - mis * 0.16) * (1.0 - 0.85 * fai);
		float p = 0.0;
		if (k > 5.6) {
			p = max(trait(x, -0.14, 0.06), trait(x, 0.14, 0.06));
			p = max(p, trait(abs(x), l - 0.35, 0.06));
			if (l > 5.5) p = max(p, trait(abs(x), l * 0.5, 0.06) * step(fract(UV.y / 7.0), 0.45));
		}
		if (k > 5.0 && k < 5.5) p = max(p, step(abs(x), l - 0.3));
		if (k > 0.7 && k < 4.2) p = max(p, step(fract(x / 1.1 + 0.25), 0.5) * step(abs(x), l - 0.5));
		p *= us * (1.0 - pv) * (1.0 - rust * 0.85) * (1.0 - coule) * (1.0 - tranche * 0.9);
		c = mix(c, vec3(0.62, 0.62, 0.58) * (1.0 - 0.5 * max(huile, gomme)), p * 0.85);
		r = mix(r, 0.5, p);
		// nids-de-poule : bord noir cassé, gravier au fond, eau dormante
		float t0 = 0.0;
		vec2 pente_t = vec2(0.0);
		if (pres > 0.01 && k > -4.5) {
			t0 = trou(pm.xz, mis);
			float e = 0.03;
			pente_t = vec2(trou(pm.xz + vec2(e, 0.0), mis) - t0, trou(pm.xz + vec2(0.0, e), mis) - t0) / e;
			t0 *= pres * (1.0 - pv * 0.7); pente_t *= pres * (1.0 - pv * 0.7);
			float grav = bruit(pm.xz * 26.0);
			vec3 fond = mix(vec3(0.05, 0.043, 0.036), vec3(0.17, 0.15, 0.13), grav * grav) * (0.7 + 0.6 * g2);
			c = mix(c, fond, smoothstep(0.25, 0.6, t0));
			c *= 1.0 - 0.7 * smoothstep(0.0, 0.22, t0) * smoothstep(0.6, 0.3, t0);
			r = mix(r, 0.95, t0);
		}
		// traces de roues, caniveaux : l'eau s'y tient
		float orn = orn0;
		float eau = nuage(pm.xz * vec2(0.23, 0.17)) + orn * 0.1 + smoothstep(1.0, 0.0, l - abs(x)) * 0.16 - pv * 0.05;
		float mou = cite_pluie * (1.0 - q.y);
		float dans = smoothstep(0.72, 0.84, t0);
		float fl = max(smoothstep(0.53, 0.63, eau) * (1.0 - smoothstep(0.02, 0.2, t0)), dans * step(0.02, mou + mis)) * max(mou, dans * (1.0 - q.y));
		c *= mix(1.0, 0.7, mou);
		c = mix(c, c * 0.55 + vec3(0.006, 0.005, 0.002), dans * fl);
		r = mix(r, r * 0.42, mou);
		r = mix(r, 0.02, fl);
		n = mix(n, vec3(0.5, 0.5, 1.0), fl * 0.96);
		n.xy += clamp(pente_t * vec2(-1.0, 1.0) * 0.09, vec2(-0.42), vec2(0.42)) * (1.0 - fl);
		n.xy += (m1.y - 0.5) * vec2(0.016, 0.012) * fat;
		float loin = smoothstep(26.0, 8.0, length(VERTEX));
		n.xy += rides(pm.xz, TIME) * 0.11 * loin * mou * (0.35 + 0.65 * fl);
		// boue, sable et poussière des Bas-Fonds, qui s'amassent sur les bords
		float bo = mis * smoothstep(0.46, 0.72, g * 0.55 + g2 * 0.35 + smoothstep(2.6, 0.0, l - abs(x)) * 0.32 - orn * 0.12);
		c = mix(c, vec3(0.105, 0.083, 0.055) * (0.55 + 0.8 * g2), bo * 0.85);
		r = mix(r, mix(0.95, 0.5, mou), bo * (1.0 - fl));
		// neige tassée, terre et mousse
		float ne = q.y * smoothstep(0.25, 0.55, g2 + 0.2 - orn * 0.35 + smoothstep(2.0, 0.0, l - abs(x)) * 0.4);
		c = mix(c, vec3(0.72, 0.78, 0.88), ne);
		r = mix(r, 0.7, ne);
		float mo = max(q.x * smoothstep(0.55, 0.72, g + smoothstep(3.5, 0.0, l - abs(x)) * 0.35), fai * q.x);
		c = mix(c, vec3(0.035, 0.06, 0.018) * (0.6 + g2), mo);
		r = mix(r, 0.9, mo * (1.0 - fl));
		ALBEDO = c;
		ROUGHNESS = r;
		AO = o.r * (1.0 - 0.6 * smoothstep(0.1, 0.5, t0) * (1.0 - dans));
		SPECULAR = 0.55;
		NORMAL_MAP = n;
		NORMAL_MAP_DEPTH = 1.1;
	}
}
