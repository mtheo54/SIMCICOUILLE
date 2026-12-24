// Le corps des dragons géants (BossGeant) : une ligne d'anneaux envoyée par le jeu, lissée ici. u : numéro d'anneau, avec décimales.
const int NB = 30;
uniform vec4 anneaux_[30];              // centre, rayon
vec3 centre_de(float u) {
	u = clamp(u, 0.0, float(NB - 1) - 0.001);
	int i = int(u);
	float t = u - float(i);
	vec3 a = anneaux_[max(i - 1, 0)].xyz, b = anneaux_[i].xyz, c = anneaux_[min(i + 1, NB - 1)].xyz, d = anneaux_[min(i + 2, NB - 1)].xyz;
	return 0.5 * (2.0 * b + (c - a) * t + (2.0 * a - 5.0 * b + 4.0 * c - d) * t * t + (3.0 * b - a - 3.0 * c + d) * t * t * t);
}
float rayon_de(float u) {
	u = clamp(u, 0.0, float(NB - 1) - 0.001);
	int i = int(u);
	return mix(anneaux_[i].w, anneaux_[min(i + 1, NB - 1)].w, u - float(i));
}
// repère : x sur le côté, y vers le dos, z vers la tête
mat3 repere_de(float u) {
	vec3 z = normalize(centre_de(u - 0.08) - centre_de(u + 0.08));
	vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), z));
	return mat3(x, cross(z, x), z);
}
