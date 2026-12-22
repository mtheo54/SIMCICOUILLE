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
void fragment() {
	vec4 q = quartier(pm.z);
	vec2 uv = UV / 3.0;
	float g = nuage(pm.xz * 0.13);
	float g2 = nuage(pm.xz * 0.7 + 8.0);
	vec3 a = texture(coul, uv).rgb;
	vec3 b = texture(coul, uv * 0.37 + 0.3).rgb;
	vec3 c = (mix(a, b, 0.4) * 1.8 + 0.022) * (0.75 + 0.6 * g);
	vec3 n = texture(rel, uv).rgb;
	vec3 o = texture(orm, uv).rgb;
	// rustines de goudron, fissures
	vec2 rc = floor(pm.xz / vec2(4.5, 6.5));
	vec2 rf = fract(pm.xz / vec2(4.5, 6.5));
	float rust = step(0.8, hach(rc)) * step(0.12, rf.x) * step(rf.x, 0.5 + 0.4 * hach(rc + 2.0)) * step(0.1, rf.y) * step(rf.y, 0.45 + 0.5 * hach(rc + 5.0));
	c = mix(c, c * 0.55, rust);
	float fis = smoothstep(0.025, 0.0, abs(bruit(pm.xz * 0.55) - 0.5)) * smoothstep(0.55, 0.7, g2);
	c *= 1.0 - 0.75 * fis;
	// pavés dans le vieux quartier
	float pv = smoothstep(0.4, 0.6, q.w);
	vec2 up = pm.xz / 3.2;
	c = mix(c, texture(pave_c, up).rgb * 0.75, pv);
	n = mix(n, texture(pave_n, up).rgb, pv);
	o = mix(o, texture(pave_o, up).rgb, pv);
	float r = mix(0.82, 0.7, rust);
	// peinture au sol, usée
	float x = UV.x, l = UV2.x, k = UV2.y;
	float us = smoothstep(0.32, 0.6, g2 + 0.25 * a.r * 3.0);
	float p = 0.0;
	if (k > 5.6) {
		p = max(trait(x, -0.14, 0.06), trait(x, 0.14, 0.06));
		p = max(p, trait(abs(x), l - 0.35, 0.06));
		if (l > 5.5) p = max(p, trait(abs(x), l * 0.5, 0.06) * step(fract(UV.y / 7.0), 0.45));
	}
	if (k > 5.0 && k < 5.5) p = max(p, step(abs(x), l - 0.3));
	if (k > 0.7 && k < 4.2) p = max(p, step(fract(x / 1.1 + 0.25), 0.5) * step(abs(x), l - 0.5));
	p *= us * (1.0 - pv) * (1.0 - rust * 0.7);
	c = mix(c, vec3(0.62, 0.62, 0.58), p * 0.85);
	r = mix(r, 0.5, p);
	// traces de roues, caniveaux : l'eau s'y tient
	float orn = trait(abs(abs(x) - l * 0.5), 0.85, 0.35);
	float eau = nuage(pm.xz * vec2(0.23, 0.17)) + orn * 0.1 + smoothstep(1.0, 0.0, l - abs(x)) * 0.16 - pv * 0.05;
	float mou = cite_pluie * (1.0 - q.y);
	float fl = smoothstep(0.53, 0.63, eau) * mou;
	c *= mix(1.0, 0.7, mou);
	r = mix(r, r * 0.42, mou);
	r = mix(r, 0.02, fl);
	n = mix(n, vec3(0.5, 0.5, 1.0), fl * 0.96);
	float loin = smoothstep(26.0, 8.0, length(VERTEX));
	n.xy += rides(pm.xz, TIME) * 0.11 * loin * mou * (0.35 + 0.65 * fl);
	// neige tassée, terre et mousse
	float ne = q.y * smoothstep(0.25, 0.55, g2 + 0.2 - orn * 0.35 + smoothstep(2.0, 0.0, l - abs(x)) * 0.4);
	c = mix(c, vec3(0.72, 0.78, 0.88), ne);
	r = mix(r, 0.7, ne);
	float mo = q.x * smoothstep(0.55, 0.72, g + smoothstep(3.5, 0.0, l - abs(x)) * 0.35);
	c = mix(c, vec3(0.035, 0.06, 0.018) * (0.6 + g2), mo);
	r = mix(r, 0.9, mo * (1.0 - fl));
	ALBEDO = c;
	ROUGHNESS = r;
	AO = o.r;
	SPECULAR = 0.55;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = 1.1;
}
