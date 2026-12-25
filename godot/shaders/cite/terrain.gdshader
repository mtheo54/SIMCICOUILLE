shader_type spatial;
#include "res://shaders/cite/commun.gdshaderinc"
// Sol de la nature du dessous. COLOR : parts du bois, des cerisiers, des machines, du canyon ; UV2 : toundra, cristal.
// Chaque biome a son sol photo ; la roche perce dès que ça penche, en couches dans le canyon ; veines qui luisent dans le bois et les cristaux.
uniform sampler2D bois_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bois_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D herbe_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D herbe_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D terre_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D terre_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravier_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravier_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roche_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roche_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D neige_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 pm;
varying vec3 nm;
varying vec4 pa;
varying vec2 pb;
void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nm = NORMAL;
	pa = COLOR;
	pb = UV2;
}
void ajoute(sampler2D tc, sampler2D tn, vec2 uv, vec2 dx, vec2 dy, float e, float p, vec3 teinte, inout vec3 c, inout vec4 n, inout float s, float bosse) {
	if (p < 0.01) return;
	vec4 a = textureGrad(tc, uv / e, dx / e, dy / e);
	vec4 b = textureGrad(tn, uv / e, dx / e, dy / e);
	// le plus haut des deux sols l'emporte à la lisière
	float k = p * mix(1.0, 0.25 + 1.5 * a.a, bosse);
	c += a.rgb * teinte * k;
	n += b * k;
	s += k;
}
void fragment() {
	if (cite_leger > 0.5) {
		vec2 uv = pm.xz;
		float s = pa.x + pa.y + pa.z + pa.w + pb.x + pb.y + 0.0001;
		vec3 c = vec3(0.0);
		if (pa.x > 0.02) c += texture(bois_c, uv / 5.0).rgb * vec3(0.4, 0.68, 0.58) * pa.x;
		if (pa.y > 0.02) c += texture(herbe_c, uv / 4.0).rgb * vec3(0.62, 0.78, 0.6) * pa.y;
		if (pa.z + pa.w > 0.02) c += texture(terre_c, uv / 5.0).rgb * mix(vec3(0.75, 0.66, 0.58), vec3(1.2, 0.55, 0.34), pa.w) * (pa.z + pa.w);
		if (pb.y > 0.02) c += texture(gravier_c, uv / 3.4).rgb * vec3(0.42, 0.36, 0.62) * pb.y;
		if (pb.x > 0.02) c += texture(neige_c, uv / 4.0).rgb * vec3(0.8, 0.88, 1.0) * pb.x;
		c *= 1.3 / s;
		float g = bruit(uv * 0.06);
		c *= 0.75 + 0.5 * g;
		float pen = smoothstep(0.86, 0.68, normalize(nm).y);
		if (pen > 0.02) {
			vec3 t = mix(vec3(0.6, 0.6, 0.66), vec3(0.95, 0.42, 0.22), pa.w);
			t = mix(mix(t, vec3(0.4, 0.32, 0.62), pb.y), vec3(0.62, 0.8, 1.05), pb.x);
			c = mix(c, texture(roche_c, vec2(abs(nm.x) > abs(nm.z) ? pm.z : pm.x, -pm.y) / 7.0).rgb * t * mix(2.0, 3.0, pa.w), pen);
		}
		float mou = cite_pluie * (1.0 - pb.x) * (1.0 - pa.w * 0.85);
		ALBEDO = c * (1.0 - 0.28 * mou);
		ROUGHNESS = 0.7;
		SPECULAR = 0.4;
		if (pa.x + pb.y > 0.02) {
			float ve = abs(bruit(uv * 0.23 + bruit(uv * 0.9) * 0.5) - 0.5);
			EMISSION = (vec3(0.05, 0.85, 0.65) * pa.x + vec3(0.45, 0.16, 1.0) * pb.y * 1.3) * smoothstep(0.01 + fwidth(ve) * 0.7, 0.0, ve) * smoothstep(0.42, 0.68, g) * 0.6 * (1.0 - pen * 0.5);
		}
	} else {
		vec2 uv = pm.xz, dx = dFdx(uv), dy = dFdy(uv);
		vec3 nn = normalize(nm);
		float g = nuage(uv * 0.021), g2 = nuage(uv * 0.17 + 4.0);
		vec3 c = vec3(0.0); vec4 n = vec4(0.0); float s = 0.0001;
		float ch = 0.5 + 0.5 * smoothstep(0.35, 0.65, g2);
		ajoute(bois_c, bois_n, uv, dx, dy, 5.0, pa.x, vec3(0.42, 0.72, 0.62) * (0.6 + 0.7 * g), c, n, s, 1.0);
		ajoute(herbe_c, herbe_n, uv, dx, dy, 4.0, pa.y, vec3(0.62, 0.78, 0.6) * (0.7 + 0.6 * g), c, n, s, 1.0);
		ajoute(terre_c, terre_n, uv, dx, dy, 5.0, pa.z * ch + pa.w * 0.75, mix(vec3(0.78, 0.68, 0.6), vec3(1.25, 0.55, 0.34), pa.w), c, n, s, 1.0);
		ajoute(gravier_c, gravier_n, uv, dx, dy, 3.4, pa.z * (1.0 - ch) + pa.w * 0.25 + pb.y, mix(vec3(0.6, 0.55, 0.52), vec3(0.42, 0.36, 0.62), pb.y), c, n, s, 1.0);
		// neige soufflée : elle laisse voir la glace bleue
		float ng = smoothstep(0.62, 0.72, g2 * 0.7 + g * 0.45) * pb.x;
		if (pb.x > 0.01) {
			vec3 a = textureGrad(neige_c, uv / 4.0, dx / 4.0, dy / 4.0).rgb;
			c += mix(a * vec3(0.8, 0.88, 1.0), vec3(0.1, 0.24, 0.36) * (0.6 + a.r), ng) * pb.x;
			n += vec4(0.5, 0.5, 1.0, mix(0.8, 0.07, ng)) * pb.x;
			s += pb.x;
		}
		c *= 1.3 / s; n /= s;
		// grandes taches : la terre n'est jamais d'une seule couleur, et la photo ne se répète pas à l'œil
		vec2 ul = vec2(uv.x * 0.8 + uv.y * 0.6, uv.y * 0.8 - uv.x * 0.6) / 31.0;
		float ml = dot(texture(gravier_c, ul).rgb, vec3(1.0)) + dot(texture(terre_c, ul * 3.7).rgb, vec3(0.8));
		c *= mix(clamp(0.25 + ml * 0.95, 0.35, 1.9), 1.0, pb.x * 0.75);
		c *= mix(vec3(0.72, 0.76, 0.86), vec3(1.22, 1.12, 1.0), smoothstep(0.35, 0.68, nuage(uv * 0.045 + 20.0)));
		// la roche dès que ça penche : projetée de côté, en strates dans le canyon
		float pen = smoothstep(0.86, 0.68, nn.y + (g2 - 0.5) * 0.18);
		if (pen > 0.01) {
			vec2 u1 = vec2(pm.z, -pm.y) / 7.0, u2 = vec2(pm.x, -pm.y) / 7.0;
			float m = smoothstep(0.35, 0.65, abs(nn.z) / (abs(nn.x) + abs(nn.z) + 0.001));
			vec3 r = mix(texture(roche_c, u1).rgb, texture(roche_c, u2).rgb, m);
			vec4 rn = mix(texture(roche_n, u1), texture(roche_n, u2), m);
			float h = pm.y + (g - 0.5) * 14.0 + bruit(uv * 0.3) * 0.7;
			float st = bruit(vec2(h * 0.55, 3.0)) * 0.6 + bruit(vec2(h * 2.3, 8.0)) * 0.4;
			vec3 t = vec3(0.6, 0.6, 0.66);
			t = mix(t, mix(vec3(0.5, 0.16, 0.08), vec3(1.25, 0.62, 0.34), st), pa.w);
			t = mix(t, vec3(0.36, 0.52, 0.46), pa.x);
			t = mix(t, vec3(0.4, 0.32, 0.62), pb.y);
			t = mix(t, vec3(0.62, 0.42, 0.3), pa.z * 0.6);
			t = mix(t, vec3(0.62, 0.8, 1.05), pb.x);
			c = mix(c, r * t * mix(2.0, 3.2, pa.w), pen);
			n = mix(n, rn, pen);
			ng *= 1.0 - pen;
		}
		// de la neige retient dans les creux de la roche
		c = mix(c, vec3(0.7, 0.78, 0.88), pb.x * pen * smoothstep(0.55, 0.8, nn.y + g2 * 0.4) * 0.8);
		float r = clamp(n.a, 0.05, 1.0);
		// pluie : sol assombri, flaques à plat
		float mou = cite_pluie * (1.0 - pb.x) * (1.0 - pa.w * 0.85);
		float fl = mou * (1.0 - pen) * smoothstep(0.985, 0.998, nn.y) * smoothstep(0.55, 0.62, g2 + 0.06);
		c *= mix(1.0, 0.72, mou);
		r = max(mix(r, r * 0.75, mou), 0.45);
		vec3 nt = n.xyz;
		nt = mix(nt, vec3(0.5, 0.5, 1.0), fl);
		if (fl > 0.05) nt.xy += rides(uv, TIME) * 0.12 * smoothstep(26.0, 8.0, length(VERTEX)) * fl;
		r = mix(r, 0.03, fl);
		// veines vivantes
		float ve = abs(bruit(uv * 0.23 + bruit(uv * 0.9) * 0.5) - 0.5);
		float fw = fwidth(ve) + 0.002;
		float veine = smoothstep(0.012 + fw, 0.0, ve) * smoothstep(0.45, 0.7, g) * smoothstep(140.0, 50.0, length(VERTEX));
		float bat = 0.6 + 0.4 * sin(TIME * 0.9 + uv.x * 0.11 + uv.y * 0.07);
		EMISSION = (vec3(0.05, 0.85, 0.65) * pa.x + vec3(0.45, 0.16, 1.0) * pb.y * 1.3) * veine * bat * 0.9 * (1.0 - pen * 0.5);
		ALBEDO = c;
		ROUGHNESS = r;
		SPECULAR = mix(0.4, 0.55, max(fl, ng));
		NORMAL_MAP = nt;
		NORMAL_MAP_DEPTH = 1.0;
	}
}
