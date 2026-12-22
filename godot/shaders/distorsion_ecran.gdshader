shader_type canvas_item;
// Distorsion de la vision (plein écran, sous l'interface) : ondes de choc qui déforment l'image en anneau,
// « pincements » gravitationnels qui aspirent l'image vers un point, tourbillons, et une légère séparation
// des couleurs sur les très gros coups. Tout vient du script ecran_distorsion.gd (positions déjà à l'écran).

uniform sampler2D ecran : hint_screen_texture, filter_linear_mipmap;
uniform vec4 ondes[6];        // centre (uv), rayon (en hauteurs d'écran), force
uniform vec4 pinces[4];       // centre (uv), rayon, force (positive : aspire vers le centre)
uniform vec4 tourbillons[4];  // centre (uv), rayon, angle (radians)
uniform vec4 lentilles[4];    // centre (uv), rayon d'influence (négatif : cœur opaque), rayon d'Einstein
uniform float aberration = 0.0;
uniform float ratio = 1.7778;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 asp = vec2(ratio, 1.0);
	vec2 dec = vec2(0.0);
	for (int i = 0; i < 6; i++) {
		vec4 o = ondes[i];
		if (o.w <= 0.0) {
			continue;
		}
		vec2 d = (uv - o.xy) * asp;
		float r = length(d);
		float e = max(o.z * 0.22, 0.008);
		float x = (r - o.z) / e;
		float bosse = exp(-x * x) * x;                 // creux puis bosse : l'image se tord en traversant l'anneau
		dec += (d / max(r, 1e-4)) / asp * bosse * o.w * 0.065;
	}
	for (int i = 0; i < 4; i++) {
		vec4 p = pinces[i];
		if (p.w == 0.0) {
			continue;
		}
		vec2 d = (uv - p.xy) * asp;
		float r = length(d);
		float k = 1.0 - smoothstep(0.0, p.z, r);
		// on va chercher l'image plus loin du centre : tout semble aspiré vers le point
		dec += (d / max(r, 1e-4)) / asp * k * k * p.w * p.z * 0.65;
	}
	for (int i = 0; i < 4; i++) {
		vec4 t = tourbillons[i];
		if (t.w == 0.0) {
			continue;
		}
		vec2 d = (uv - t.xy) * asp;
		float r = length(d);
		float k = 1.0 - smoothstep(0.0, t.z, r);
		float a = t.w * k * k;
		vec2 tourne = vec2(d.x * cos(a) - d.y * sin(a), d.x * sin(a) + d.y * cos(a));
		dec += (tourne - d) / asp;
	}
	// lentilles gravitationnelles : comme près d'un astre très massif, la lumière est courbée ;
	// autour, l'image s'étire en anneau (anneau d'Einstein), au centre le fond se replie et s'inverse
	for (int i = 0; i < 4; i++) {
		vec4 L = lentilles[i];
		if (L.w <= 0.0) {
			continue;
		}
		vec2 d = (uv - L.xy) * asp;
		float r = length(d);
		float te = L.w * 1.2;
		// masse « adoucie » (cœur diffus de rayon rc > te) : la lumière est courbée vers la masse et le centre
		// n'est grossi qu'un peu (×1,6), sans repli, sans anneau dur ni image inversée (pas de « donut »)
		float rc = te * 1.6;
		// la courbure grandit de façon exponentielle en approchant du centre (terme en exp(-r/λ)),
		// tout en restant sans repli (vérifié : grossissement final ≈ ×3, pas de « donut »)
		float lam = te * 0.7;
		float alpha = te * te * r / (r * r + rc * rc) + r * 0.3 * exp(-r / lam);
		vec2 dir = d / max(r, 1e-5);
		// torsion : l'espace s'enroule un peu, de plus en plus près du centre
		float tors = 0.55 * exp(-r / (te * 0.9));
		dir = vec2(dir.x * cos(tors) - dir.y * sin(tors), dir.x * sin(tors) + dir.y * cos(tors));
		vec2 source = dir * (r - alpha);
		float zone = abs(L.z);
		float w = 1.0 - smoothstep(zone * 0.5, zone, r);
		if (L.z < 0.0) {
			// astre opaque (éclipse, trou noir) : on ne replie pas le fond à travers lui
			w *= smoothstep(te * 0.2, te * 0.7, r);
		}
		dec += (source - d) * w / asp;
	}
	vec2 u = uv + dec;
	vec3 c;
	if (aberration > 0.0005) {
		vec2 dir = (uv - 0.5) * aberration;
		c = vec3(texture(ecran, u + dir).r, texture(ecran, u).g, texture(ecran, u - dir).b);
	} else {
		c = texture(ecran, u).rgb;
	}
	COLOR = vec4(c, 1.0);
}
