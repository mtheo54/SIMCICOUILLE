// Commun aux matières de la ville du dessous : bruit, quartiers, pluie.
global uniform float cite_pluie;          // 0 sec, 1 averse
global uniform float cite_leger;          // 1 : qualité basse, chaque matière prend son chemin court (une ou deux images lues, presque pas de bruit)

float hach(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
vec2 hach2(vec2 p) { return vec2(hach(p), hach(p + 17.7)); }
float bruit(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hach(i), hach(i + vec2(1, 0)), f.x), mix(hach(i + vec2(0, 1)), hach(i + vec2(1, 1)), f.x), f.y);
}
float nuage(vec2 p) { return bruit(p) * 0.5 + bruit(p * 2.1 + 5.0) * 0.28 + bruit(p * 4.7 + 9.0) * 0.22; }

// la carte de la ville (voir Plan.image_quartiers et image_misere), posée à plat sur ses deux kilomètres
global uniform sampler2D cite_carte : repeat_disable, filter_linear;
global uniform sampler2D cite_misere : repeat_disable, filter_linear;
vec2 sur_carte(vec3 p) { return (p.xz + vec2(1000.0, 1560.0)) / vec2(2000.0, 1860.0); }
// x mousse (jardins, bois), y neige (quartier gelé, toundra), z rouille (ateliers, canyon), w encens (vieux quartier)
vec4 quartier(vec3 p) { return textureLod(cite_carte, sur_carte(p), 0.0); }
// misère : les Bas-Fonds, un peu le cimetière des machines
float misere(vec3 p) { return textureLod(cite_misere, sur_carte(p), 0.0).r; }

// rides de la pluie dans les flaques
vec2 rides(vec2 p, float t) {
	vec2 n = vec2(0.0);
	for (int k = 0; k < 2; k++) {
		vec2 q = p * (1.7 + float(k) * 1.1) + float(k) * 7.3;
		vec2 c = floor(q), f = fract(q) - 0.5;
		vec2 h = hach2(c + float(k) * 31.0);
		float a = fract(t * (0.9 + h.x * 0.5) + h.y);
		vec2 d = f - (h - 0.5) * 0.5;
		float r = length(d);
		float o = sin((r - a * 0.42) * 62.0) * smoothstep(0.07, 0.0, abs(r - a * 0.42)) * (1.0 - a);
		n += normalize(d + 0.0001) * o;
	}
	return n;
}
