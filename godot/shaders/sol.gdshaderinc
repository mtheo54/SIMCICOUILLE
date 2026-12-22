// Sol du monde du dessus, commun au terrain lointain (terrain_toon) et au maillage fin autour du joueur (sol_proche).
// Tout est lu dans des cartes couvrant le monde : couleur et occlusion, champs, voies (distance signée au bord).
// relief_sol() donne la hauteur des détails en mètres : elle soulève VRAIMENT le maillage fin, et sa pente donne
// l'éclairage partout. Elle est toujours positive : le maillage fin reste au-dessus du terrain grossier.

uniform sampler2D t_hauteur : filter_nearest, repeat_disable;
uniform sampler2D t_couleur : filter_linear, repeat_disable;     // rgb sRGB, a = occlusion / 1.25
uniform sampler2D t_champ : filter_linear, repeat_disable;
uniform sampler2D t_voies : filter_nearest, repeat_disable;       // r rue pavée, g place, b route : 0.5 = bord, 1/8 par mètre
uniform float taille = 1600.0;
uniform float pas = 4.0;
uniform vec4 teinte_ombre : source_color = vec4(0.36, 0.33, 0.6, 1.0);
global uniform float details_portee;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float bruit(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

vec2 uv_sommets(vec2 xz) {
	return ((xz + taille * 0.5) / pas + 0.5) / vec2(textureSize(t_couleur, 0));
}

// interpolation à la main : celle de la carte graphique n'a que 256 pas, ce qui trame le relief
vec3 lire_voies(vec2 xz) {
	vec2 f = xz + taille * 0.5 - 0.5;
	ivec2 i = ivec2(floor(f));
	vec2 u = fract(f);
	ivec2 m = textureSize(t_voies, 0) - 1;
	vec3 a = texelFetch(t_voies, clamp(i, ivec2(0), m), 0).rgb;
	vec3 b = texelFetch(t_voies, clamp(i + ivec2(1, 0), ivec2(0), m), 0).rgb;
	vec3 c = texelFetch(t_voies, clamp(i + ivec2(0, 1), ivec2(0), m), 0).rgb;
	vec3 d = texelFetch(t_voies, clamp(i + ivec2(1, 1), ivec2(0), m), 0).rgb;
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// x rue, y place, z route, w champ : 0 à 1, bords irréguliers
vec4 matieres(vec2 xz, out float d_route) {
	vec3 v = lire_voies(xz);
	d_route = (0.5 + 2.6 / 8.0 - v.b) * 8.0;                      // distance à l'axe de la route (m)
	float n = (bruit(xz * 0.8) - 0.5) * 0.16 + (bruit(xz * 3.0) - 0.5) * 0.06;
	float champ = textureLod(t_champ, uv_sommets(xz), 0.0).r + n * 1.5;
	vec4 m = vec4(smoothstep(0.48, 0.52, v.r + n * 0.3), smoothstep(0.48, 0.52, v.g + n * 0.3), smoothstep(0.46, 0.54, v.b + n), smoothstep(0.42, 0.58, champ));
	m.x *= 1.0 - m.y;
	m.z *= (1.0 - m.x) * (1.0 - m.y);
	m.w *= 1.0 - max(max(m.x, m.y), m.z);
	return m;
}

// distance au joint des pavés (même appareil que les pavés en 3D de herbe.gd) et hasard de la pierre
vec2 pierre(vec2 xz, vec2 t) {
	vec2 q = xz / t;
	q.x += mod(floor(q.y), 2.0) * 0.5;
	vec2 f = fract(q);
	return vec2(min(min(f.x, 1.0 - f.x) * t.x, min(f.y, 1.0 - f.y) * t.y), hash(floor(q)));
}

float relief_sol(vec2 xz) {
	float dr;
	vec4 m = matieres(xz, dr);
	float herbe = 1.0 - max(max(m.x, m.y), max(m.z, m.w));
	float grand = bruit(xz * 0.55);
	float moyen = bruit(xz * 1.7 + 9.0);
	float fin = bruit(xz * 6.0);
	// herbe : mottes ; route : creusée, deux ornières, bourrelet au milieu ; champ : sillons ; rues : lit des pierres
	float h_herbe = 0.05 + grand * grand * 0.17 + moyen * moyen * 0.1 + fin * 0.025;
	float orniere = exp(-pow((dr - 1.0) / 0.32, 2.0));
	float h_route = 0.05 + moyen * 0.035 + fin * 0.018 - orniere * 0.04 + smoothstep(1.9, 2.8, dr) * 0.05;
	float s = 0.5 + 0.5 * sin((xz.x + (grand - 0.5) * 0.5) * 6.2832 / 1.1);
	float h_champ = 0.03 + s * 0.2 + fin * 0.05;
	float h = herbe * h_herbe + m.z * h_route + m.w * h_champ + (m.x + m.y) * 0.015;
	return max(h, 0.012);
}

vec3 couleur_sol(vec2 xz, float y, float pente, float proche) {
	// frontières de couleur ondulées : plus de triangles peints
	vec2 gondole = vec2(bruit(xz * 0.35), bruit(xz * 0.35 + 40.0)) - 0.5;
	vec4 t = textureLod(t_couleur, uv_sommets(xz + gondole * 5.0), 0.0);
	vec3 c = pow(t.rgb, vec3(2.2));
	float dr;
	vec4 m = matieres(xz, dr);
	float grand = bruit(xz * 0.55);
	float moyen = bruit(xz * 1.7 + 9.0);
	float fin = bruit(xz * 6.0);
	float large = bruit(xz * 0.06) * 0.6 + bruit(xz * 0.17) * 0.4;
	c *= 0.8 + large * 0.42;                                       // grandes nappes claires et sombres
	c *= mix(1.0, 0.42 + grand * 0.6 + moyen * 0.5, proche);     // creux sombres, mottes claires
	c *= mix(1.0, 0.8 + fin * 0.4, proche);
	vec3 terre = vec3(0.3, 0.17, 0.085) * (0.75 + moyen * 0.4 + fin * 0.2);
	terre *= 1.0 - exp(-pow((dr - 1.0) / 0.35, 2.0)) * 0.25;
	c = mix(c, terre, m.z);
	float s = 0.5 + 0.5 * sin((xz.x + (grand - 0.5) * 0.5) * 6.2832 / 1.1);
	c *= mix(1.0, 0.55 + s * 0.6, m.w * proche);
	vec2 p = pierre(xz, vec2(0.33, 0.27));
	vec3 pave = mix(vec3(0.07, 0.055, 0.045), vec3(0.27, 0.26, 0.25) * (0.7 + p.y * 0.6), mix(0.75, smoothstep(0.012, 0.04, p.x), proche));
	c = mix(c, pave, m.x);
	vec2 q = pierre(xz, vec2(1.4, 0.9));
	vec3 dalle = mix(vec3(0.09, 0.07, 0.055), vec3(0.46, 0.42, 0.35) * (0.8 + q.y * 0.35), mix(0.9, smoothstep(0.02, 0.06, q.x), proche));
	c = mix(c, dalle, m.y);
	// strates sur les falaises
	float roche = smoothstep(0.35, 0.55, pente);
	float strate = bruit(vec2(y * 1.1 + bruit(xz * 0.12) * 5.0, 3.0));
	c *= mix(1.0, 0.7 + strate * 0.55, roche);
	return c * t.a * 1.25;
}

// quatre paliers adoucis : les volumes se lisent tout en gardant l'aspect dessin animé
vec3 lumiere_sol(vec3 n, vec3 dirl, float att, vec3 coul) {
	float e = dot(n, dirl) * 0.5 + 0.5;
	float p = smoothstep(0.42, 0.55, e) * 0.35 + smoothstep(0.58, 0.7, e) * 0.25 + smoothstep(0.72, 0.84, e) * 0.22 + smoothstep(0.86, 0.96, e) * 0.18;
	p *= smoothstep(0.2, 0.7, att);
	return coul / PI * mix(teinte_ombre.rgb * 0.42, vec3(1.08), p);
}
