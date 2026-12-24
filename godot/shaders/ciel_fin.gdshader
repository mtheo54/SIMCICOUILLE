shader_type sky;
// La fin du monde, derrière l'image (ArenaNuit) : un vide rouge et noir, l'œil de la Nuit blanche, et des lambeaux du faux ciel
// peint qui pendent encore. Sert aussi au monde du futur (futur > 0).
uniform float futur = 0.0;
uniform float ouvert = 1.0;               // l'œil
uniform float lambeaux = 0.55;            // ce qu'il reste du faux ciel
uniform vec3 regard = vec3(0.0, 0.42, -1.0);
float h(vec2 p) { uvec2 q = uvec2(ivec2(p)) * uvec2(1597334673u, 3812015801u); return float((q.x ^ q.y) * 1597334673u) / 4294967295.0; }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 5; i++) { s += a * n(p); p = p * 2.03 + 11.3; a *= 0.5; } return s; }
void sky() {
	vec3 d = EYEDIR;
	float az = atan(d.x, -d.z);
	vec3 c;
	if (futur < 0.5) {
		// le vide tourne lentement autour de l'œil
		vec3 g = normalize(regard);
		vec3 gx = normalize(cross(vec3(0, 1, 0), g)), gy = cross(g, gx);
		vec2 q = vec2(dot(d, gx), dot(d, gy)) / max(dot(d, g), 0.12);
		float r = length(q), an = atan(q.y, q.x);
		float dev = dot(d, g);
		float tourb = fbm(vec2(an * 1.6 + log(r + 0.05) * 2.6 + TIME * 0.05, log(r + 0.05) * 2.2 - TIME * 0.09) + 20.0);
		tourb = mix(fbm(d.xz * 3.0 + d.y * 4.0 + 7.0), tourb, smoothstep(0.05, 0.35, dev));
		c = mix(vec3(0.012, 0.004, 0.012), vec3(0.62, 0.05, 0.03), smoothstep(0.42, 0.95, tourb) * 0.85);
		c += vec3(0.95, 0.24, 0.08) * exp(-abs(d.y + 0.02) * 7.0) * 0.42;
		c += vec3(1.0, 0.5, 0.25) * smoothstep(0.7, 0.86, tourb) * 0.5;
		if (dev > 0.1) {
			// une amande blanche, un iris rouge, une pupille fendue
			float bord = 0.34 * ouvert * (1.0 - pow(abs(q.x) / 0.78, 2.0));
			float am = bord - abs(q.y);
			float bl = smoothstep(0.0, 0.012, am) * step(abs(q.x), 0.78);
			float ir = length(q);
			vec3 o = vec3(1.0, 0.97, 0.93) * (0.8 + 0.5 * n(q * 30.0));
			o = mix(o, mix(vec3(1.0, 0.45, 0.12), vec3(0.65, 0.02, 0.03), smoothstep(0.08, 0.25, ir)) * (0.65 + 0.9 * n(vec2(an * 14.0, ir * 6.0))), smoothstep(0.27, 0.255, ir));
			o = mix(o, vec3(0.0), smoothstep(0.035, 0.028, abs(q.x) * (1.0 + 2.0 * abs(q.y))) * smoothstep(0.24, 0.22, ir));
			c = mix(c, o * 1.5, bl);
			c += vec3(1.0, 0.35, 0.2) * exp(-abs(am) * 26.0) * 0.6 * step(0.02, ouvert);
		}
		// les lambeaux du ciel d'avant : bleu, de petits nuages, un bord blanc déchiré
		float m = fbm(vec2(az * 2.1 + 5.0, d.y * 3.4 + 2.0)) * 0.72 + n(vec2(az * 9.0, d.y * 14.0)) * 0.1 + n(vec2(az * 40.0, d.y * 60.0)) * 0.03 + 0.12 * smoothstep(0.35, 1.0, d.y) - 0.35 * smoothstep(0.25, 0.75, dev);
		float s = 1.0 - lambeaux;
		float la = step(s, m) * step(-0.02, d.y), pa = step(s - 0.022, m) * step(-0.02, d.y);
		vec3 bleu = mix(vec3(0.72, 0.86, 0.95), vec3(0.2, 0.46, 0.82), smoothstep(0.0, 0.6, d.y));
		bleu = mix(bleu, vec3(1.0), smoothstep(0.55, 0.72, fbm(vec2(az * 3.0, d.y * 7.0) + 31.0)) * 0.8);
		c = mix(c, vec3(1.0, 0.98, 0.93), pa);
		c = mix(c, bleu * (0.82 + 0.18 * smoothstep(s, s + 0.06, m)), la);
	} else {
		c = mix(vec3(0.62, 0.06, 0.42), vec3(0.03, 0.02, 0.16), 1.0 - exp(-max(abs(d.y), 0.0) * 4.0));
		c = mix(c, vec3(0.05, 0.5, 0.75), 0.4 * smoothstep(0.75, 1.0, abs(d.y)));
		// des portées de lumière qui tournent autour de la ville
		for (int i = 0; i < 4; i++) {
			float f = float(i);
			vec3 ax = normalize(vec3(sin(f * 2.1), 0.7 + 0.2 * f, cos(f * 1.7)));
			float r = dot(d, ax) - 0.12 * f + 0.1;
			float a2 = atan(d.x + d.y * 0.4, d.z - d.y * 0.3);
			float trait_ = smoothstep(0.006, 0.0, abs(r)) * step(0.35, fract(a2 * (3.0 + f) + TIME * (0.1 + 0.05 * f)));
			c += mix(vec3(0.1, 0.9, 1.0), vec3(1.0, 0.2, 0.8), fract(f * 0.37)) * trait_ * 0.9;
		}
		vec2 g = vec2(az * 40.0, d.y * 60.0);
		c += vec3(0.4, 0.8, 1.0) * step(0.985, h(floor(g))) * step(0.5, fract(h(floor(g) + 3.0) * 7.0 + TIME * 0.4)) * 0.5;
	}
	COLOR = c;
}
