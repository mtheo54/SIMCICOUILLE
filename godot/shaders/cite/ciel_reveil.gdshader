shader_type sky;
// Le ciel autour du Réveil : des nuages de suie qui s'enroulent lentement derrière le cadran, éclairés de rouge par en dessous.
uniform float blanc = 0.0;
uniform float yeux = 0.0;      // la Nuit blanche ouvre les siens, partout dans le ciel
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 5; i++) { s += a * n(p); p = p * 2.07 + 7.3; a *= 0.5; } return s; }
void sky() {
	vec3 d = EYEDIR;
	vec3 c = vec3(0.012, 0.007, 0.018);
	// enroulé autour de l'axe du cadran (-Z, un peu vers le haut)
	vec3 v = normalize(vec3(0.0, 0.32, -1.0)), u = vec3(1.0, 0.0, 0.0), w = cross(u, v);
	float r = acos(clamp(dot(d, v), -1.0, 1.0));
	float a = atan(dot(d, w), dot(d, u)) + 1.6 / (r + 0.35) + TIME * 0.02;
	vec2 q = vec2(cos(a), sin(a)) * (r * 2.6 + 1.0);
	float f = fbm(q * 1.7 + vec2(0.0, TIME * 0.015));
	float g = fbm(q * 3.4 + f * 2.0);
	float nu = smoothstep(0.34, 0.8, f * 0.65 + g * 0.45);
	vec3 rouge = mix(vec3(0.5, 0.05, 0.03), vec3(0.95, 0.32, 0.12), smoothstep(0.5, 0.9, g)) * (0.10 + 0.5 * exp(-r * 1.5));
	vec3 pale = vec3(0.35, 0.42, 0.62) * (0.08 + 0.35 * exp(-r * 1.5));
	c += mix(rouge, pale, blanc) * nu;
	c *= mix(0.35, 1.0, smoothstep(-0.7, 0.1, d.y));
	if (yeux > 0.0) {
		vec2 g = vec2(atan(d.x, -d.z) * 3.2, asin(d.y) * 4.6);
		vec2 id = floor(g), q = (fract(g) - 0.5) * 2.0;
		float al = h(id + 3.0);
		q = (q - (vec2(h(id), h(id + 9.0)) - 0.5) * 0.5) / mix(0.42, 0.8, h(id + 5.0));
		float ouvre = clamp(yeux * 1.6 - al * 0.6, 0.0, 1.0) * (1.0 - smoothstep(0.985, 1.0, sin(TIME * 0.7 + al * 40.0)));
		float bord = 0.42 * ouvre * (1.0 - q.x * q.x) - abs(q.y);
		if (al > 0.45 && abs(q.x) < 1.0 && ouvre > 0.01 && bord > 0.0) {
			float r2 = length(q);
			vec3 o = mix(vec3(0.5, 0.56, 0.7), vec3(0.04, 0.05, 0.09), 1.0 - smoothstep(0.2, 0.24, r2));
			o = mix(o, vec3(1.3), 1.0 - smoothstep(0.05, 0.08, r2));
			c = mix(c, o, smoothstep(0.0, 0.06, bord) * 0.85);
		}
	}
	COLOR = c;
}
