shader_type spatial;
render_mode fog_disabled;
// Peau de Monsieur Lune : roche calcinée, sèche, crevassée. UV.x : creux ; UV.y : le noir qui suinte.
// Au ciel (eclat fort) c'est un croissant blafard ; de près (eclat faible) il ne reste qu'un bord de lumière froide et du noir.
uniform float eclat = 0.9;
uniform float rage = 0.0;
uniform float voile = 0.0;                 // nuages qui passent devant, quand il est au ciel
uniform float coup = 0.0;
uniform vec3 feu : source_color = vec3(0.85, 0.02, 0.03);
varying vec3 po;
varying vec3 no;
void vertex() { po = VERTEX; no = NORMAL; }
float h3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
// bruit de volume et sa pente (yzw)
vec4 vol(vec3 x) {
	vec3 i = floor(x), w = fract(x);
	vec3 u = w * w * w * (w * (w * 6.0 - 15.0) + 10.0), du = 30.0 * w * w * (w * (w - 2.0) + 1.0);
	float a = h3(i), b = h3(i + vec3(1, 0, 0)), c = h3(i + vec3(0, 1, 0)), d = h3(i + vec3(1, 1, 0));
	float e = h3(i + vec3(0, 0, 1)), f = h3(i + vec3(1, 0, 1)), g = h3(i + vec3(0, 1, 1)), h = h3(i + vec3(1, 1, 1));
	float k1 = b - a, k2 = c - a, k3 = e - a, k4 = a - b - c + d, k5 = a - c - e + g, k6 = a - b - e + f, k7 = -a + b + c - d + e - f - g + h;
	return vec4(a + k1 * u.x + k2 * u.y + k3 * u.z + k4 * u.x * u.y + k5 * u.y * u.z + k6 * u.z * u.x + k7 * u.x * u.y * u.z,
		du * vec3(k1 + k4 * u.y + k6 * u.z + k7 * u.y * u.z, k2 + k5 * u.z + k4 * u.x + k7 * u.z * u.x, k3 + k6 * u.x + k5 * u.y + k7 * u.x * u.y));
}
const mat3 TOUR = mat3(vec3(0.0, 0.8, 0.6), vec3(-0.8, 0.36, -0.48), vec3(-0.6, -0.48, 0.64));
vec4 fbm(vec3 p, int n) {
	vec4 r = vec4(0.0);
	float a = 0.5;
	mat3 m = mat3(1.0);
	for (int k = 0; k < n; k++) {
		vec4 v = vol(p);
		r += vec4(a * v.x, a * (v.yzw * m));
		p = TOUR * p * 2.03 + 3.7;
		m = TOUR * m;
		a *= 0.5;
	}
	return r;
}
void fragment() {
	vec3 n = normalize(no);
	float mer = fbm(po * 3.1, 3).x * 1.14;
	vec4 gg = fbm(po * 15.0, 5);
	float f = fbm(po * 90.0 + 5.0, 2).x * 1.33;
	float creux = clamp(UV.x, 0.0, 1.0), noir = smoothstep(0.35, 0.75, 1.0 - UV.y + (gg.x - 0.5) * 0.5);
	vec3 c = mix(vec3(0.62, 0.6, 0.55), vec3(0.17, 0.17, 0.2), smoothstep(0.4, 0.62, mer) * 0.85);
	c *= 0.55 + 0.75 * gg.x;
	c *= 0.75 + 0.45 * f;
	// peau craquelée
	vec4 cr = vol(po * 24.0 + gg.x * 2.0);
	float craq = smoothstep(0.045, 0.0, abs(cr.x - 0.5)) * smoothstep(0.35, 0.6, fbm(po * 4.0 + 9.0, 2).x * 1.3);
	c *= (1.0 - creux * 0.93) * (1.0 - craq * 0.7);
	c = mix(c, vec3(0.004, 0.003, 0.004), noir);
	vec3 pente = gg.yzw - n * dot(gg.yzw, n);
	vec3 nn = normalize(n - pente * 0.4 * (1.0 - noir * 0.8));
	// sa lumière à lui, rasante : elle vient de sous son menton
	float l = clamp(dot(nn, normalize(vec3(-0.62, -0.35, 0.42))), 0.0, 1.0);
	float haut = clamp(dot(nn, normalize(vec3(-0.45, 0.6, 0.6))), 0.0, 1.0);
	float ombre = mix(pow(l, 1.8) * 0.9 + 0.015, 0.05 + pow(haut, 1.5), smoothstep(0.3, 0.8, eclat));
	float nuages = mix(1.0, 0.45 + 0.75 * vol(vec3(po.xy * vec2(1.3, 3.0) + vec2(TIME * 0.02, 0.0), 1.0)).x, voile);
	// quand il enrage, ça s'ouvre et on voit dedans
	float b = abs(fbm(po * 5.3 + mer * 0.6, 3).x - 0.45);
	float faille = smoothstep(0.022, 0.003, b) * smoothstep(0.38, 0.55, mer + 0.08);
	float bat = 0.6 + 0.4 * pow(abs(sin(TIME * 2.6)), 6.0) + 0.3 * pow(abs(sin(TIME * 2.6 + 0.5)), 6.0);
	c *= 1.0 - faille * (0.1 + 0.9 * rage);
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(nn, 0.0)).xyz) * (FRONT_FACING ? 1.0 : -1.0);
	ALBEDO = c * 0.55;
	ROUGHNESS = mix(0.92, 0.12, noir);
	SPECULAR = mix(0.12, 0.7, noir);
	EMISSION = c * ombre * eclat * nuages * mix(vec3(0.72, 0.8, 1.0), vec3(1.0, 0.97, 0.9), smoothstep(0.3, 0.8, eclat)) + feu * faille * rage * 4.0 * bat + vec3(0.35, 0.02, 0.02) * coup;
}
