// Commun aux matières de la ville du dessous : bruit, quartiers, pluie.
global uniform float cite_pluie;          // 0 sec, 1 averse

float hach(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
vec2 hach2(vec2 p) { return vec2(hach(p), hach(p + 17.7)); }
float bruit(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hach(i), hach(i + vec2(1, 0)), f.x), mix(hach(i + vec2(0, 1)), hach(i + vec2(1, 1)), f.x), f.y);
}
float nuage(vec2 p) { return bruit(p) * 0.5 + bruit(p * 2.1 + 5.0) * 0.28 + bruit(p * 4.7 + 9.0) * 0.22; }

float bande(float z, float a, float b) { return smoothstep(-a + 18.0, -a - 18.0, z) * smoothstep(-b - 18.0, -b + 18.0, z); }
// x mousse (jardins), y neige (quartier gelé), z rouille (ateliers), w encens (vieux quartier)
vec4 quartier(float z) { return vec4(bande(z, 448.0, 640.0), bande(z, 1024.0, 1232.0), bande(z, 640.0, 832.0), bande(z, 256.0, 448.0)); }

// misère : les Bas-Fonds en entier, et les deux lisières de la ville
float misere(vec3 p) { return max(bande(p.z, 832.0, 1024.0), smoothstep(120.0, 165.0, abs(p.x)) * 0.6 * (1.0 - bande(p.z, 1024.0, 1300.0))); }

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
