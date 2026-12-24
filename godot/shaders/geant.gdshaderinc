// Le corps des dragons géants (BossGeant) : une ligne d'anneaux envoyée par le jeu, lissée ici. u : numéro d'anneau, avec décimales.
// Quand il passe dans une faille, son corps est à deux endroits : avant l'anneau « coupe », la ligne qui sort ; après, celle qui entre encore.
const int NB = 30;
uniform vec4 anneaux_[30];              // centre, rayon
uniform vec4 suite_[30];
uniform float coupe = 1000.0;
vec4 an_(int i, bool q) { return q ? suite_[i] : anneaux_[i]; }
vec3 centre_q(float u, bool q) {
	u = clamp(u, 0.0, float(NB - 1) - 0.001);
	int i = int(u);
	float t = u - float(i);
	vec3 a = an_(max(i - 1, 0), q).xyz, b = an_(i, q).xyz, c = an_(min(i + 1, NB - 1), q).xyz, d = an_(min(i + 2, NB - 1), q).xyz;
	return 0.5 * (2.0 * b + (c - a) * t + (2.0 * a - 5.0 * b + 4.0 * c - d) * t * t + (3.0 * b - a - 3.0 * c + d) * t * t * t);
}
vec3 centre_de(float u) { return centre_q(u, u >= coupe); }
float rayon_de(float u) {
	u = clamp(u, 0.0, float(NB - 1) - 0.001);
	int i = int(u);
	return mix(anneaux_[i].w, anneaux_[min(i + 1, NB - 1)].w, u - float(i));
}
// repère : x sur le côté, y vers le dos, z vers la tête
mat3 repere_de(float u) {
	bool q = u >= coupe;
	vec3 z = normalize(centre_q(u - 0.08, q) - centre_q(u + 0.08, q));
	vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), z));
	return mat3(x, cross(z, x), z);
}
