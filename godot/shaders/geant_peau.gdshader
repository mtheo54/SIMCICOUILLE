shader_type spatial;
// La peau d'un dragon de mille deux cents mètres : écailles emboîtées (noir), ou blindage à rivets et lignes de lumière (acier)
#include "res://shaders/geant.gdshaderinc"
uniform vec3 fond : source_color = vec3(0.02, 0.02, 0.03);
uniform vec3 bord : source_color = vec3(0.17, 0.18, 0.27);
uniform vec3 ventre : source_color = vec3(0.16, 0.02, 0.03);
uniform vec3 feu : source_color = vec3(1.0, 0.1, 0.12);
uniform float acier = 0.0;
uniform float rage = 0.0;
uniform float douleur = 0.0;             // la peau brûle celui qui s'y tient : des veines s'allument autour de lui
uniform vec3 heros;
uniform float armure = 0.0;              // le bouclier : un treillis de lumière qui court sur tout le corps
uniform vec3 armure_c : source_color = vec3(1.0, 0.6, 0.2);
uniform float nu = 0.0;                  // le bouclier est brisé : la chair luit entre les écailles
varying float bout;                      // 0 : la partie qui sort de la faille, 1 : celle qui y entre
varying vec2 q;                           // mètres : le long du corps, autour du corps
varying float an;
varying vec3 pm;
varying vec3 tx;
varying vec3 tz;
float ha(vec2 p) { uvec2 k = uvec2(ivec2(p)) * uvec2(1597334673u, 3812015801u); return float((k.x ^ k.y) * 1597334673u) / 4294967295.0; }
float no(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(ha(i), ha(i + vec2(1, 0)), f.x), mix(ha(i + vec2(0, 1)), ha(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	float u = UV.x;
	bout = u >= coupe ? 1.0 : 0.0;
	an = UV.y * TAU;
	mat3 r = repere_de(u);
	float ra = rayon_de(u);
	vec3 n = r[0] * sin(an) + r[1] * cos(an);
	VERTEX = centre_de(u) + n * ra;
	NORMAL = n;
	tx = r[0] * cos(an) - r[1] * sin(an);
	tz = r[2];
	q = vec2(u * 42.0, (UV.y - 0.5) * TAU * 34.0);
	pm = VERTEX;
}
// une écaille : renvoie (hauteur, bord, hasard, pente en travers)
vec4 ecaille(vec2 p, float t) {
	p /= t;
	float rg = floor(p.x);
	vec4 best = vec4(0.0);
	for (int k = 1; k >= 0; k--) {         // chaque rang recouvre le suivant
		float r2 = rg - float(k);
		float dx = p.x - r2;                 // 0 à 2 vers la queue
		float y = p.y + 0.5 * mod(r2, 2.0);
		float cy = floor(y) + 0.5;
		float dy = y - cy;
		float long_ = 1.55 - dy * dy * 3.2;
		if (dx < long_) {
			float b = smoothstep(0.0, 0.16, long_ - dx);
			best = vec4(dx * 0.6, 1.0 - b, ha(vec2(r2, cy)), dy);
			break;
		}
	}
	return best;
}
float maille(vec2 p) {                    // distance au bord d'un hexagone
	vec2 r = vec2(1.0, 1.7320508), h = r * 0.5;
	vec2 a = mod(p, r) - h, b = mod(p - h, r) - h;
	vec2 g = dot(a, a) < dot(b, b) ? a : b;
	g = abs(g);
	return 0.5 - max(dot(g, normalize(r)), g.x);
}
void fragment() {
	if (bout > 0.001 && bout < 0.999) discard;       // l'entre-deux : il n'est nulle part
	float haut = cos(an);
	vec3 n = normalize(NORMAL);
	vec3 vx = normalize((VIEW_MATRIX * vec4(tx, 0.0)).xyz), vz = normalize((VIEW_MATRIX * vec4(tz, 0.0)).xyz);
	float loin = clamp(-VERTEX.z / 260.0, 0.0, 1.0);
	float v = no(q * 0.05) * 0.6 + no(q * 0.013 + 7.0) * 0.6;
	float pres = length(pm - heros);
	if (acier < 0.5) {
		vec4 a = ecaille(q, 5.0), b = ecaille(q * vec2(1.0, 1.0) + 2.3, 1.25);
		float ven = smoothstep(-0.35, -0.7, haut);
		vec3 c = mix(fond, bord, a.y * (0.75 + 0.5 * a.z) * (1.0 - loin * 0.4));
		c = mix(c, bord * 0.6, b.y * 0.22 * (1.0 - smoothstep(20.0, 90.0, -VERTEX.z)));
		c *= 0.7 + 0.7 * v;
		c = mix(c, ventre * (0.5 + 0.7 * a.z), ven);
		ALBEDO = c;
		ROUGHNESS = mix(0.4, 0.7, a.z);
		SPECULAR = 0.22;
		n = normalize(n - vz * (0.28 - a.x * 0.5) * (1.0 - loin) + vx * a.w * 0.55 * (1.0 - loin) + vx * b.w * 0.18 * (1.0 - smoothstep(10.0, 60.0, -VERTEX.z)));
		// entre les écailles, la braise
		float joint = a.y * smoothstep(0.55, 0.95, no(q * 0.03 + vec2(-TIME * 0.35, 0.0)) + rage * 0.35);
		EMISSION = feu * joint * (0.5 + 2.2 * rage) + feu * a.y * nu * (0.8 + 0.5 * sin(TIME * 6.0 + q.x * 0.05));
		EMISSION += feu * a.y * 3.0 * douleur * smoothstep(9.0, 2.0, pres) * (0.7 + 0.3 * sin(TIME * 9.0 - pres));
	} else {
		vec2 g = q / vec2(14.0, 9.0);
		vec2 i = floor(g + vec2(0.0, 0.0));
		g.y += 0.5 * mod(i.x, 2.0);
		i = floor(g);
		vec2 f = fract(g);
		vec2 e = min(f, 1.0 - f) * vec2(14.0, 9.0);
		float jo = 1.0 - smoothstep(0.10, 0.22, min(e.x, e.y));
		float ch = 1.0 - smoothstep(0.22, 0.6, min(e.x, e.y));
		float k = ha(i);
		vec2 g2 = fract(q / vec2(14.0, 9.0) * vec2(3.0, 2.0)) - 0.5;
		float fin = (1.0 - smoothstep(0.02, 0.035, min(abs(g2.x), abs(g2.y) * 1.4))) * step(0.55, k) * (1.0 - loin);
		vec2 riv = abs(e - vec2(0.75));
		float rv = (1.0 - smoothstep(0.12, 0.2, length(riv))) * (1.0 - loin);
		vec3 c = mix(fond, bord, 0.35 + 0.65 * k) * (0.75 + 0.5 * v);
		c = mix(c, fond * 0.25, jo);
		c = mix(c, bord * 1.4, rv * 0.7);
		c *= 1.0 - fin * 0.5;
		// bandes de chantier usées, par endroits
		float bande = step(0.93, k) * step(0.5, fract((q.x + q.y) * 0.22));
		c = mix(c, vec3(0.75, 0.5, 0.06) * (0.6 + 0.5 * v), bande * smoothstep(0.4, 0.7, no(q * 0.4)));
		ALBEDO = c;
		METALLIC = 0.75;
		ROUGHNESS = 0.36 + 0.25 * v;
		n = normalize(n + (vx * sign(f.y - 0.5) * step(e.y, e.x) + vz * sign(0.5 - f.x) * step(e.x, e.y)) * ch * 0.5 * (1.0 - loin));
		float ligne = (1.0 - smoothstep(0.25, 0.5, abs(abs(an) - 0.62) * 34.0)) + (1.0 - smoothstep(0.25, 0.5, abs(TAU - an - 0.62) * 34.0));
		float puls = 0.35 + 0.65 * smoothstep(0.6, 1.0, sin(q.x * 0.03 + TIME * 3.0) * 0.5 + 0.5);
		EMISSION = feu * ligne * puls * (2.5 + 3.0 * rage);
		EMISSION += feu * jo * (rage * 1.2 + nu * 2.2 + 4.0 * douleur * smoothstep(9.0, 2.0, pres) * (0.6 + 0.4 * sin(TIME * 20.0 + pres * 3.0)));
	}
	NORMAL = n;
	if (armure > 0.01) {
		float m = 1.0 - smoothstep(0.02, 0.09, maille(q / 9.0));
		float vague = smoothstep(0.75, 1.0, sin(q.x * 0.018 - TIME * 2.4) * 0.5 + 0.5);
		float rase = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
		EMISSION += armure_c * armure * (m * (0.04 + 0.9 * vague) * (1.0 - 0.55 * loin) + rase * 0.22);
	}
}
