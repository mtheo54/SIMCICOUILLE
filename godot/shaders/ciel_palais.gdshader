shader_type sky;
// Le ciel du palais : des bandes de couleur, de gros nuages carrés, et un trou à la place du soleil.
uniform vec3 haut : source_color = vec3(0.17, 0.2, 0.5);
uniform vec3 milieu : source_color = vec3(0.86, 0.47, 0.5);
uniform vec3 bas : source_color = vec3(1.0, 0.78, 0.5);
uniform vec3 nuage : source_color = vec3(1.0, 0.92, 0.84);
uniform vec3 ombre : source_color = vec3(0.68, 0.45, 0.6);
float h(vec2 p) { uvec2 q = uvec2(ivec2(p)) * uvec2(1597334673u, 3812015801u); return float((q.x ^ q.y) * 1597334673u) / 4294967295.0; }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float amas(vec2 p) { return n(p) * 0.55 + n(p * 2.1 + 7.0) * 0.3 + n(p * 4.3 + 3.0) * 0.15; }
void sky() {
	vec3 d = EYEDIR;
	const float P = 0.011;                                          // la taille d'un carré de ciel
	vec2 q = floor(vec2(atan(d.x, -d.z), d.y) / P) * P;
	float y = floor(clamp(q.y, 0.0, 1.0) * 15.0) / 15.0;
	vec3 c = y < 0.3 ? mix(bas, milieu, y / 0.3) : mix(milieu, haut, min((y - 0.3) / 0.45, 1.0));
	// là où était le soleil : un disque vide, au bord qui brûle encore
	vec2 e = vec2(q.x * 0.89, asin(q.y) - 0.45);
	float r = length(e);
	float a = atan(e.y, e.x);
	float rayon = step(0.5, fract(a * 12.0 / 6.2832 + floor(TIME * 2.0) * 0.02)) * step(r, 0.36) * step(0.21, r);
	c = mix(c, vec3(1.0, 0.86, 0.5), rayon * 0.55);
	c = mix(c, vec3(1.0, 0.7, 0.25), step(r, 0.2) * step(0.165, r));
	c = mix(c, haut * 0.55, step(r, 0.165));
	// la mer de nuages, puis les amas au-dessus de l'horizon
	vec2 p = q * vec2(2.2, 7.0) + vec2(floor(TIME * 3.0) * 0.003, 0.0);
	float f = amas(p) - smoothstep(-0.05, 0.42, q.y) * 0.62 + 0.1;
	if (f > 0.42) c = f > 0.56 ? nuage : mix(ombre, nuage, 0.5);
	if (q.y < 0.0) {
		float g = amas(vec2(q.x * 3.0, q.y * 11.0) + 20.0);
		c = mix(ombre, nuage, step(0.42, g) * 0.3 + step(0.6, g) * 0.32);
		c = mix(c, bas, clamp(1.0 + q.y * 5.0, 0.0, 1.0) * 0.4);
	}
	COLOR = c;
}
