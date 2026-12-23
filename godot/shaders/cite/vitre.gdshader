shader_type spatial;
#include "res://shaders/devant.gdshaderinc"
#include "res://shaders/cite/commun.gdshaderinc"
// Fenêtre : derrière la vitre, une vraie pièce en perspective (murs, plafonnier, meuble, silhouette, rideaux, stores) calculée au pixel.
// UV : partie entière = numéro de la fenêtre, partie décimale = place dans la vitre.
uniform sampler2D objets : source_color, filter_linear_mipmap;
uniform float allumees = 0.42;
uniform float force = 1.6;
uniform vec3 taille = vec3(1.9, 1.7, 4.0);
uniform float boutique = 0.0;
uniform float voile = 0.5;                // part des fenêtres à rideau
varying float dist;

vec3 temperature(float h) {
	if (h < 0.52) return vec3(1.0, 0.62, 0.3);
	if (h < 0.74) return vec3(1.0, 0.82, 0.6);
	if (h < 0.88) return vec3(0.72, 0.88, 1.0);
	if (h < 0.95) return vec3(0.55, 0.35, 1.0);
	return vec3(0.2, 0.7, 1.0);
}

void vertex() { dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); }

void fragment() {
	DEVANT
	vec2 cel = floor(UV + 0.0001);
	vec2 f = clamp(UV - cel, 0.0, 1.0);
	vec2 id = cel + floor(NODE_POSITION_WORLD.xz * 0.13);
	float h = hach(id), h2 = hach(id + 3.1), h3 = hach(id + 9.7), h4 = hach(id + 21.3);
	float on = max(step(1.0 - allumees, h), step(0.06, h2) * boutique);
	// rayon dans la pièce (x droite, y bas, z vers le fond)
	vec3 v = normalize(-VIEW);
	vec3 d = vec3(dot(v, TANGENT), -dot(v, BINORMAL), -dot(v, NORMAL));
	if (dot(BINORMAL, (VIEW_MATRIX * vec4(0, 1, 0, 0)).xyz) < 0.0) d.y = -d.y;
	d.z = max(d.z, 0.02);
	vec3 o = vec3(f * taille.xy, 0.0);
	// la pièce déborde un peu de la fenêtre
	vec3 lo = vec3(-0.6 - 2.2 * boutique, -0.5, 0.0), hi = vec3(taille.x + 0.6 + 2.2 * boutique, taille.y + 0.8 - 0.6 * boutique, taille.z * (0.7 + 0.6 * h3));
	vec3 tt = (mix(lo, hi, step(0.0, d)) - o) / (abs(d) + 1e-4) / sign(d + 1e-6);
	float t = min(tt.x, min(tt.y, tt.z));
	vec3 p = o + d * t;
	vec3 u = (p - lo) / (hi - lo);
	vec3 mur = mix(vec3(0.5, 0.44, 0.38), vec3(0.36, 0.42, 0.46), h2) * (0.6 + 0.5 * h3);
	vec3 c = mur;
	if (t == tt.y) c = d.y > 0.0 ? mur * vec3(0.45, 0.36, 0.3) : mur * 1.25;
	else if (t == tt.z) {
		// au fond : porte, étagères, tableau
		vec2 q = u.xy;
		float porte = step(abs(q.x - 0.2 - 0.6 * h4), 0.13) * step(0.32, q.y);
		c = mix(c, mur * vec3(0.4, 0.32, 0.26), porte);
		float et = step(abs(q.x - 0.75 + 0.5 * h4), 0.17) * step(0.25, q.y);
		vec3 livres = vec3(hach(floor(q * vec2(46.0, 9.0)) + id), hach(floor(q * vec2(46.0, 9.0)) + id + 2.0), hach(floor(q * vec2(46.0, 9.0)) + id + 5.0)) * 0.55 + 0.1;
		c = mix(c, livres * step(0.16, fract(q.y * 9.0)), et);
	}
	// lumière du plafonnier
	vec3 li = vec3(0.5, 0.06, 0.35 + 0.3 * h4);
	vec3 e3 = (u - li) * (hi - lo);
	c *= 0.18 + 2.3 / (1.0 + dot(e3, e3) * 0.75);
	// meuble et silhouette dans un plan au milieu
	float zp = hi.z * (0.3 + 0.35 * h2);
	float tp = zp / d.z;
	if (tp < t) {
		vec2 q = (o + d * tp).xy;
		float sol = hi.y;
		float mx = lo.x + (hi.x - lo.x) * (0.25 + 0.5 * h3);
		float mb = step(abs(q.x - mx), 0.7) * step(sol - 0.75 - 0.35 * h4, q.y);
		c = mix(c, c * 0.16, mb);
		if (h4 > 0.62) {
			float px = mx + 0.9 * sin(TIME * 0.13 + h * 40.0);
			vec2 k = q - vec2(px, sol - 1.62);
			float pers = max(step(length(k), 0.13), step(length(max(abs(k - vec2(0.0, 0.62)) - vec2(0.12, 0.34), 0.0)), 0.12));
			pers = max(pers, step(abs(abs(k.x) - 0.09), 0.07) * step(0.9, k.y));
			c = mix(c, c * 0.08, pers);
		}
	}
	vec3 lum = temperature(mix(h3, 0.5 + 0.42 * h3, boutique)) * mix(1.0, 1.7, boutique);
	// télévision qui clignote
	if (h4 < 0.12) lum = mix(vec3(0.25, 0.4, 1.0), vec3(0.9, 0.7, 0.8), bruit(vec2(TIME * 3.0, h * 90.0))) * (0.5 + 0.8 * bruit(vec2(TIME * 7.0, h * 50.0)));
	vec3 piece = c * lum;
	if (boutique > 0.5) {
		// rayonnages de boutique, tubes au plafond
		vec2 q = u.xy;
		vec2 k2 = vec2((t == tt.x ? p.z : p.x) * 9.0, p.y * 2.6);
		vec2 g = floor(k2), fg = fract(k2);
		float fam = hach(vec2(floor(g.x / 5.0), g.y) + id);
		vec3 pr = 0.5 + 0.5 * cos(6.28 * (fam + vec3(0.0, 0.33, 0.67)) + hach(g + id));
		pr = mix(vec3(dot(pr, vec3(0.33))), pr, 0.45) * (0.35 + 0.65 * hach(g + id + 4.0));
		float prod = step(0.1, fg.x) * step(fg.x, 0.9) * step(0.3 + 0.35 * hach(vec2(fam, 3.0)), fg.y) * step(fg.y, 0.92);
		float net = smoothstep(0.9, 0.35, max(fwidth(k2.x), fwidth(k2.y)));
		if (t == tt.z || t == tt.x) piece = lum * mix(mix(vec3(0.1), 0.5 + 0.5 * cos(6.28 * (fam + vec3(0.0, 0.33, 0.67))), 0.14) * (0.25 + 0.6 * hach(vec2(floor(g.x / 5.0), g.y) + id)), mix(vec3(0.1), pr * 0.62, prod), net) * (0.6 + 0.5 * smoothstep(hi.y, lo.y, p.y));
		if (t == tt.y && d.y < 0.0) piece = lum * mix(0.25, 3.0, step(fract(p.z * 0.9), 0.16));
	}
	// rideaux, stores
	float ri = step(1.0 - voile, h4) * (1.0 - boutique);
	float mode = fract(h4 * 17.0);
	float tis = mode < 0.45 ? smoothstep(0.02, 0.0, min(f.x, 1.0 - f.x) - 0.12 - 0.3 * h2) : (mode < 0.8 ? step(f.y, 0.25 + 0.75 * h2) : 1.0);
	float pli = mode < 0.45 ? 0.75 + 0.25 * sin(f.x * 90.0) : (mode < 0.8 ? step(0.25, fract(f.y * 26.0)) : 0.8 + 0.2 * sin(f.x * 60.0));
	vec3 toile = mix(vec3(0.8, 0.72, 0.6), vec3(0.5, 0.55, 0.7), h) * pli * lum * 0.5;
	piece = mix(piece, toile, ri * tis);
	if (boutique > 0.5) {
		// un comptoir et des silhouettes devant les rayons
		float tc = 1.6 / d.z;
		if (tc < t && (o + d * tc).y > hi.y - 1.0 - 0.3 * h2 && h3 > 0.35) piece = lum * mix(vec3(0.3, 0.2, 0.13), vec3(0.22, 0.24, 0.28), h2) * 0.55;
	}
	float loin = smoothstep(90.0, 260.0, dist);
	piece = mix(piece, lum * 0.42, loin);
	// saleté et gouttes sur le verre
	float sale = nuage(f * 3.0 + id) * 0.5;
	ALBEDO = vec3(0.012, 0.014, 0.018) + sale * 0.02;
	ROUGHNESS = 0.05 + sale * 0.12;
	METALLIC = 0.0;
	SPECULAR = 0.85;
	EMISSION = piece * piece * mix(0.012, force, on) * (1.0 - sale * 0.4);
}
