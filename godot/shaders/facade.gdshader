shader_type spatial;
// Façades des tours suspendues : rangées de fenêtres allumées au hasard, dessinées sur le plan de chaque face.
// De loin, les fenêtres se fondent en une lueur moyenne (sinon elles scintilleraient).
uniform vec4 couleur : source_color = vec4(0.07, 0.09, 0.3, 1.0);
uniform float graine = 0.0;
varying vec3 p;
varying vec3 nl;
varying flat float alea;
varying flat vec3 teinte_q;       // teinte du quartier (par instance)

float h21(vec2 q) {
	q = fract(q * vec2(0.1031, 0.1137));
	q += dot(q, q.yx + 33.33);
	return fract((q.x + q.y) * q.x);
}

void vertex() {
	teinte_q = COLOR.rgb;
	// en mètres réels, quelle que soit l'échelle de la tour
	vec3 e = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	p = VERTEX * e;
	nl = NORMAL;
	alea = fract(dot(MODEL_MATRIX[3].xyz, vec3(0.0137, 0.0071, 0.0193)));
}

void fragment() {
	vec3 a = normalize(nl);
	vec2 t = normalize(vec2(-a.z, a.x) + vec2(1e-5, 0.0));
	vec2 q = vec2(dot(p.xz, t), p.y);
	float f = floor(atan(a.z * 0.955 + a.x * 0.296, a.x * 0.955 - a.z * 0.296) * 3.0 + 0.41) * 17.0 + alea * 400.0 + graine;
	vec3 base = couleur.rgb;
	vec3 lum = vec3(0.0);
	if (abs(a.y) < 0.7) {
		vec2 mod_ = vec2(4.6, 5.2);
		vec2 c = floor(q / mod_);
		vec2 u = fract(q / mod_);
		float px = max(fwidth(q.x) / mod_.x, fwidth(q.y) / mod_.y);
		float vitre = step(0.16, u.x) * step(u.x, 0.84) * step(0.22, u.y) * step(u.y, 0.74);
		// des étages entiers allumés, des colonnes sombres, le reste au hasard
		float etage = h21(vec2(c.y, f));
		float bloc = h21(vec2(floor(c.x / 4.0), floor(c.y / 6.0)) + f);
		float al = h21(c + f);
		float allume = step(0.72 - 0.5 * step(0.86, etage) - 0.3 * step(0.7, bloc), al);
		float teinte = h21(c * 1.7 + f + 9.0);
		vec3 lc = teinte < 0.34 ? vec3(0.16, 0.6, 1.0) : (teinte < 0.62 ? vec3(0.1, 0.22, 1.0) : (teinte < 0.86 ? vec3(0.48, 0.16, 1.0) : vec3(0.78, 0.85, 1.0)));
		float moyen = 0.2 + 0.25 * step(0.7, bloc);
		float loin = smoothstep(0.25, 0.8, px);
		lum = mix(lc * vitre * allume, mix(vec3(0.12, 0.25, 0.9), vec3(0.4, 0.16, 0.9), step(0.5, bloc)) * moyen, loin);
		base *= mix(mix(1.0, 0.55, vitre * (1.0 - allume)), 0.85, loin);
		// ceintures techniques
		float bande = step(0.93, fract(q.y / 62.4));
		lum *= 1.0 - bande;
		base *= 1.0 - 0.45 * bande;
	}
	base *= teinte_q;
	lum *= teinte_q;
	ALBEDO = base;
	ROUGHNESS = 0.8;
	EMISSION = lum * 0.95 + base * 0.35;
}
