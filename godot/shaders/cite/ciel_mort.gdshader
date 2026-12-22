shader_type sky;
// Le ciel de la face cachée : pas d'air, pas de nuages. Des étoiles qui ne scintillent pas, et tout là-haut, minuscule,
// la ville d'où l'on vient, la tête en bas.
uniform float force = 1.0;
uniform float rouge = 0.0;
const vec3 VILLE = vec3(0.33, 0.8, 0.5);
float h1(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float h2(vec2 p) { return h1(vec3(p, 1.7)); }
float etoiles(vec3 d, float e, float seuil) {
	vec3 q = d * e, i = floor(q);
	float h = h1(i);
	vec3 c = i + 0.25 + 0.5 * vec3(h1(i + 11.0), h1(i + 23.0), h1(i + 37.0));
	return step(seuil, h) * smoothstep(0.17, 0.0, length(q - c)) * (0.25 + 0.75 * fract(h * 913.0));
}
void sky() {
	vec3 d = EYEDIR;
	vec3 c = vec3(0.0011, 0.0013, 0.0028);
	c += vec3(0.8, 0.87, 1.0) * (etoiles(d, 90.0, 0.985) * 0.9 + etoiles(d.zxy, 170.0, 0.985) * 0.45);
	// une traînée de poussière
	float b = abs(dot(d, normalize(vec3(0.5, 0.35, 0.8))));
	c += vec3(0.004, 0.005, 0.011) * exp(-b * b * 30.0);
	// la ville : une plaque de lumières, rues en damier, brouillard violet autour
	vec3 v = normalize(VILLE), u = normalize(cross(v, vec3(0.0, 0.0, 1.0))), w = cross(v, u);
	if (dot(d, v) > 0.5) {
		vec2 p = vec2(dot(d, u), dot(d, w)) * vec2(1.0, 0.42);
		float r = length(p);
		vec2 g = p * 400.0, i = floor(g), f = fract(g) - 0.5;
		float bord = smoothstep(0.085, 0.035, r + 0.03 * h2(floor(p * 90.0)));
		float rue = step(0.2, abs(fract(p.x * 70.0) - 0.5)) * step(0.14, abs(fract(p.y * 90.0) - 0.5));
		vec3 t = mix(vec3(1.0, 0.72, 0.4), mix(vec3(0.3, 0.6, 1.0), vec3(0.75, 0.3, 1.0), h2(i + 5.0)), step(0.45, h2(i + 9.0)));
		c += t * step(0.5, h2(i)) * smoothstep(0.42, 0.1, length(f)) * bord * mix(3.4, 0.9, rue);
		c += vec3(0.16, 0.12, 0.42) * exp(-r * 20.0) * 0.4;
	}
	c = mix(c, vec3(0.045, 0.0008, 0.002) * (0.15 + smoothstep(0.45, -0.05, d.y)), rouge * 0.6);
	COLOR = c * force;
}
