shader_type spatial;
#include "res://shaders/devant.gdshaderinc"
#include "res://shaders/cite/commun.gdshaderinc"
// Roche de la nature du dessous : photo projetée sur trois axes, teinte de chaque bloc (COLOR), strates si a < 1 ; mousse, neige, pluie selon la carte.
uniform sampler2D coul : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rel : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mousse : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 pm;
varying vec3 nm;
varying vec4 teinte;
void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nm = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	teinte = COLOR;
}
void fragment() {
	if (cite_leger > 0.5) {
		DEVANT
		vec3 an = abs(nm);
		vec2 u = an.y > an.x && an.y > an.z ? pm.xz : (an.x > an.z ? pm.zy : pm.xy);
		vec4 q = quartier(pm);
		vec3 c = texture(coul, u / 5.0).rgb * teinte.rgb;
		c = mix(c, vec3(0.05, 0.08, 0.035), q.x * smoothstep(0.4, 0.9, nm.y) * 0.8);
		ALBEDO = mix(c, vec3(0.74, 0.8, 0.88), q.y * smoothstep(0.4, 0.7, nm.y));
		ROUGHNESS = 0.75;
		SPECULAR = 0.4;
	} else {
		DEVANT
		vec3 b = pow(abs(normalize(nm)), vec3(4.0));
		b /= b.x + b.y + b.z;
		float e = 5.0;
		vec3 c = texture(coul, pm.zy / e).rgb * b.x + texture(coul, pm.xz / e).rgb * b.y + texture(coul, pm.xy / e).rgb * b.z;
		vec4 n = texture(rel, pm.zy / e) * b.x + texture(rel, pm.xz / e) * b.y + texture(rel, pm.xy / e) * b.z;
		float g = nuage(pm.xz * 0.3 + pm.y * 0.17), g2 = bruit(pm.xz * 1.7 + pm.y);
		float h = pm.y + (g - 0.5) * 2.0;
		float st = bruit(vec2(h * 0.7, 3.0)) * 0.6 + bruit(vec2(h * 2.9, 8.0)) * 0.4;
		c *= teinte.rgb * (0.7 + 0.6 * g) * mix(0.55 + 0.9 * st, 1.0, teinte.a);
		vec4 q = quartier(pm);
		float haut = nm.y;
		float mo = q.x * smoothstep(0.45, 0.8, haut * 0.55 + g * 0.6);
		c = mix(c, texture(mousse, pm.xz * 0.35).rgb * vec3(0.32, 0.4, 0.28), mo);
		float mou = cite_pluie * (1.0 - q.y);
		float r = clamp(n.a * mix(1.0, 0.6, mou), 0.05, 1.0);
		c *= mix(1.0, 0.78, mou);
		float ne = q.y * smoothstep(0.4, 0.7, haut + (g2 - 0.5) * 0.3);
		c = mix(c, vec3(0.78, 0.84, 0.92), ne);
		ALBEDO = c;
		ROUGHNESS = mix(r, 0.8, max(ne, mo));
		SPECULAR = 0.4;
		// relief : la pente de la photo, sans tangentes
		vec3 vn = normalize(NORMAL);
		vec2 d = (n.xy - 0.5) * 2.0;
		vec3 t = normalize(cross(vn, vec3(0.0, 1.0, 0.02)));
		NORMAL = normalize(vn + (t * d.x + cross(t, vn) * d.y) * 0.9 * (1.0 - ne * 0.7));
	}
}
