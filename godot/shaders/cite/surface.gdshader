shader_type spatial;
render_mode cull_back;
#include "res://shaders/devant.gdshaderinc"
#include "res://shaders/cite/commun.gdshaderinc"
// Matière photo : couleur, relief, occlusion/rugosité/métal ; coulures, crasse, pluie, et le quartier par-dessus (mousse, neige, rouille).
uniform sampler2D coul : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rel : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mousse : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float echelle = 3.0;
uniform vec3 teinte : source_color = vec3(1.0);
uniform float relief = 1.0;
uniform float rugueux = 1.0;
uniform float metal = 1.0;
uniform float crasse = 0.6;
uniform float nu = 0.0;                   // 1 : ni mousse ni neige (petites pièces, intérieurs)
instance uniform vec4 variante = vec4(1.0, 1.0, 1.0, 0.0);
varying vec3 pm;
varying vec3 nm;

void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nm = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	if (cite_leger > 0.5) {
		DEVANT
		vec2 uv = UV / echelle;
		vec3 c = texture(coul, uv).rgb * teinte * variante.rgb * (1.0 - 0.25 * crasse);
		vec3 o = texture(orm, uv).rgb;
		float haut = smoothstep(0.55, 0.85, nm.y);
		vec4 q = quartier(pm) * (1.0 - nu);
		c = mix(c, c * 0.5 + vec3(0.02, 0.05, 0.02), q.x * 0.6);
		c = mix(c, vec3(0.74, 0.8, 0.88), q.y * haut);
		float mouil = cite_pluie * (1.0 - q.y) * (1.0 - nu * 0.6);
		ALBEDO = c * (1.0 - 0.22 * mouil);
		ROUGHNESS = clamp(o.g * rugueux * mix(1.0, mix(0.62, 0.42, haut), mouil), 0.05, 1.0);
		METALLIC = o.b * metal * (1.0 - q.y * haut);
		SPECULAR = 0.5;
	} else {
		DEVANT
		vec2 uv = UV / echelle;
		vec3 c = texture(coul, uv).rgb;
		vec3 o = texture(orm, uv).rgb;
		vec3 n = texture(rel, uv).rgb;
		c *= teinte * variante.rgb;
		vec2 h = abs(nm.y) > 0.6 ? pm.xz : vec2(pm.x * abs(nm.z) + pm.z * abs(nm.x), pm.y);
		float g = nuage(h * 0.21 + variante.w * 13.0);
		float haut = smoothstep(0.55, 0.85, nm.y);
		// coulures verticales sur les murs, dépôts au sol
		float coul_ = bruit(vec2(h.x * 2.3, h.y * 0.12)) * bruit(vec2(h.x * 7.0, h.y * 0.35 + 4.0));
		float sale = mix(smoothstep(0.18, 0.62, coul_), smoothstep(0.45, 0.8, g), haut) * crasse;
		c = mix(c, c * vec3(0.34, 0.31, 0.29), sale);
		c *= mix(1.0, 0.72 + 0.5 * g, crasse);
		float r = clamp(o.g * rugueux + sale * 0.15, 0.04, 1.0);
		float m = o.b * metal;
		vec4 q = quartier(pm) * (1.0 - nu);
		// misère : murs plus noirs, boue et poussière au sol
		float mis = misere(pm) * (1.0 - nu);
		c *= 1.0 - mis * 0.4 * smoothstep(0.2, 0.55, coul_ + g * 0.25) * (1.0 - haut);
		float boue = mis * haut * smoothstep(0.38, 0.62, g * 0.6 + bruit(h * 1.1) * 0.4);
		c = mix(c, vec3(0.115, 0.09, 0.06) * (0.6 + 0.7 * g), boue * 0.88);
		r = mix(r, 0.92, boue);
		// rouille : elle coule des métaux et des bords
		float ro = q.z * smoothstep(0.5, 0.75, g + coul_ * 0.5) * 0.7;
		c = mix(c, vec3(0.22, 0.085, 0.03) * (0.5 + g), ro);
		m *= 1.0 - ro;
		r = mix(r, 0.85, ro);
		// mousse : dessus, puis mange les murs par le bas et par plaques
		float mo = q.x * smoothstep(0.55, 0.72, g * 0.8 + haut * 0.22 + bruit(h * 1.9) * 0.2);
		c = mix(c, texture(mousse, h * 0.3).rgb * vec3(0.3, 0.3, 0.24), mo);
		r = mix(r, 0.95, mo);
		m *= 1.0 - mo;
		n = mix(n, vec3(0.5, 0.5, 1.0), mo * 0.6);
		// pluie : film d'eau, flaques dans les creux
		float mouil = cite_pluie * (1.0 - q.y) * (1.0 - nu * 0.6);
		float fl = haut * mouil * smoothstep(0.52, 0.6, nuage(pm.xz * 0.19 + 3.0) + (1.0 - o.r) * 0.2);
		c *= mix(1.0, mix(0.85, 0.7, haut), mouil * (1.0 - m) * 0.8);
		r = mix(r, r * mix(0.62, 0.42, haut), mouil);
		r = mix(r, 0.03, fl);
		n = mix(n, vec3(0.5, 0.5, 1.0), fl);
		if (fl > 0.05) {
			float loin = smoothstep(26.0, 8.0, length(VERTEX));
			n.xy += rides(pm.xz, TIME) * 0.12 * loin * fl;
		}
		// neige
		float ne = q.y * smoothstep(0.35, 0.75, nm.y + (g - 0.5) * 0.7);
		ne = max(ne, q.y * smoothstep(0.7, 0.9, g + bruit(h * 5.0) * 0.25) * 0.55);
		c = mix(c, vec3(0.78, 0.84, 0.92) * (0.85 + 0.15 * bruit(h * 9.0)), ne);
		r = mix(r, 0.75, ne);
		m *= 1.0 - ne;
		ALBEDO = c;
		ROUGHNESS = r;
		METALLIC = m;
		AO = o.r;
		AO_LIGHT_AFFECT = 0.4;
		SPECULAR = 0.5;
		NORMAL_MAP = n;
		NORMAL_MAP_DEPTH = relief * (1.0 - ne * 0.7);
	}
}
