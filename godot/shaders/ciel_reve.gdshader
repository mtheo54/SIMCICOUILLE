shader_type sky;
// Le ciel des arènes de rêve (ArenaReve) : deux couleurs, des nuages, un astre, et ce que l'on veut dessous.
uniform vec3 haut : source_color = vec3(0.1, 0.2, 0.6);
uniform vec3 bas : source_color = vec3(1.0, 0.6, 0.4);
uniform float nuit = 0.0;         // étoiles
uniform float dessous_ = 0.0;     // 0 mer de nuages, 1 ville allumée, tout en bas
uniform vec3 astre = vec3(0.0, 0.4, -1.0);
uniform vec3 astre_c : source_color = vec3(1.0, 0.9, 0.7);
uniform float astre_r = 0.0;      // rayon apparent (0 : pas d'astre)
uniform float anneaux = 0.0;      // des cercles qui s'en vont, comme dans une eau
uniform float folie = 0.0;        // le rêve se dérègle : le ciel tourne sur lui-même, se plisse, se fend
uniform float bascule = 0.0;      // radians : la mer de nuages passe au-dessus
// hachage en entiers : avec un sinus, les cases voisines ne tombent pas d'accord sur leur bord et les nuages se découpent en carrés
float h(vec2 p) { uvec2 q = uvec2(ivec2(p)) * uvec2(1597334673u, 3812015801u); return float((q.x ^ q.y) * 1597334673u) / 4294967295.0; }
float h3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 6; i++) { s += a * n(p); p = p * 2.03 + 11.3; a *= 0.5; } return s; }
float etoiles(vec3 d, float e, float seuil) {
	vec3 q = d * e, i = floor(q);
	float k = h3(i);
	return step(seuil, k) * (1.0 - smoothstep(0.0, 0.2, length(q - i - 0.5))) * (0.3 + 0.7 * fract(k * 913.0));
}
void sky() {
	vec3 d = EYEDIR;
	d.xy = mat2(vec2(cos(bascule), sin(bascule)), vec2(-sin(bascule), cos(bascule))) * d.xy;
	if (folie > 0.0) {
		float ta = folie * (1.0 - abs(d.y)) * 0.9 * sin(TIME * 0.11 + d.y * 5.0);
		d.xz = mat2(vec2(cos(ta), sin(ta)), vec2(-sin(ta), cos(ta))) * d.xz;
		d.y += folie * 0.09 * sin(atan(d.x, d.z) * 6.0 + TIME * 0.5);
		d = normalize(d);
	}
	float y = max(d.y, 0.0);
	vec3 c = mix(bas, haut, 1.0 - exp(-y * 4.2));
	c += vec3(0.8, 0.88, 1.0) * (etoiles(d, 70.0, 0.975) * 1.5 + etoiles(d.zxy, 130.0, 0.965) * 0.8) * nuit * 1.6 * smoothstep(0.0, 0.25, d.y);
	// de gros nuages posés tout autour, éclairés par en haut
	{
		float az = atan(d.x, -d.z);
		vec2 q = vec2(az * 2.6, d.y * 7.0);
		float f = fbm(q + vec2(TIME * 0.004, 0.0)) * 0.62 + fbm(q * 2.7 + 5.0) * 0.38;
		float bosse = 0.30 * fbm(vec2(az * 1.3 + 3.0, 1.0)) + 0.02;
		float m = (1.0 - smoothstep(-0.015, 0.012, d.y - bosse * (0.45 + 1.1 * f)));
		float relief = smoothstep(0.25, 0.75, f + d.y * 1.2);
		vec3 dessus = mix(bas, vec3(1.0, 0.97, 0.93) * max(max(bas.r, bas.g), bas.b), 0.55 * (1.0 - nuit)) * 1.12;
		vec3 dessous = mix(haut, bas, 0.45) * 0.72;
		c = mix(c, mix(dessous, dessus, relief), m * 0.92);
	}
	// de fins cirrus
	if (d.y > 0.02) {
		vec2 q = d.xz / (d.y + 0.18);
		float f = smoothstep(0.52, 0.85, fbm(q * vec2(0.8, 2.2) + TIME * 0.006));
		c = mix(c, bas * 1.05, f * 0.45 * (1.0 - nuit * 0.8));
	}
	if (astre_r > 0.0) {
		vec3 s = normalize(astre);
		float r = acos(clamp(dot(d, s), -1.0, 1.0));
		c += astre_c * exp(-max(r - astre_r, 0.0) * 6.0) * 0.55;
		vec2 q = d.xy * 9.0 / astre_r * 0.2;
		c = mix(c, astre_c * (1.15 - 0.35 * smoothstep(0.4, 0.7, fbm(q + 4.0))), 1.0 - smoothstep(astre_r * 0.985, astre_r, r));
	}
	if (anneaux > 0.0) {
		float r = acos(clamp(dot(d, vec3(0.0, 1.0, 0.0)), -1.0, 1.0));
		c += bas * anneaux * 0.5 * smoothstep(0.8, 1.0, sin(r * 26.0 - TIME * 1.4)) * smoothstep(1.6, 0.6, r);
	}
	// la mer de nuages, dessous
	if (d.y < 0.03) {
		vec2 q = d.xz / max(-d.y + 0.03, 0.02) * 0.9;
		float f = fbm(q * 0.55 + vec2(TIME * 0.012, 0.0));
		float g = fbm(q * 1.5 + f * 2.0);
		vec3 clair = mix(bas, vec3(1.0) * dot(bas, vec3(0.4)), 0.25) * 1.05;
		vec3 ombre = mix(haut, bas, 0.35) * 0.62;
		vec3 m = mix(ombre, clair, smoothstep(0.3, 0.75, f * 0.6 + g * 0.45));
		m = mix(m, bas, exp(d.y * 9.0) * 0.7);
		if (dessous_ > 0.5) {
			vec2 v = d.xz / max(-d.y, 0.02) * 26.0;
			vec2 rue = abs(fract(v * 0.25) - 0.5);
			float feux = step(0.86, h(floor(v * 2.0))) * (1.0 - smoothstep(0.1, 0.5, length(fract(v * 2.0) - 0.5)));
			float loin = exp(d.y * 5.0);
			m = mix(bas * 0.25, vec3(1.0, 0.62, 0.3) * (0.25 * smoothstep(0.42, 0.5, max(rue.x, rue.y)) + feux * 1.4), 1.0 - loin);
			m = mix(m, bas, exp(d.y * 9.0) * 0.8);
		}
		c = mix(c, m, 1.0 - smoothstep(-0.03, 0.03, d.y));
	}
	// le ciel est une vitre fêlée : derrière, il n'y a que du blanc
	if (folie > 0.3) {
		vec3 e = EYEDIR;
		vec2 q = vec2(atan(e.x, -e.z) * 3.0, e.y * 5.0);
		vec2 i0 = floor(q);
		float d1 = 9.0, d2 = 9.0;
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
			vec2 g = i0 + vec2(float(x), float(y));
			float w = length(q - g - vec2(h(g + 91.0), h(g + 17.0)));
			if (w < d1) { d2 = d1; d1 = w; } else if (w < d2) d2 = w;
		}
		float zone = smoothstep(0.62, 0.35, n(q * 0.45 + 3.0));
		float f = (1.0 - smoothstep(0.0, 0.035 * folie, d2 - d1)) * zone * smoothstep(0.3, 0.7, folie);
		c = mix(c, vec3(1.0, 0.97, 0.9) * 1.6, f);
	}
	COLOR = c;
}
