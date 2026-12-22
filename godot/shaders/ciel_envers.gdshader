shader_type sky;
// Le ciel du monde à l'envers est EN BAS : une lune immense, des étoiles et des nappes de nuages sous les pieds ;
// au-dessus, la nuit de la roche.
uniform vec3 lune_dir = vec3(-0.4, -0.35, -0.85);
uniform vec3 horizon = vec3(0.018, 0.04, 0.2);
uniform vec3 nuages = vec3(0.1, 0.02, 0.3);
uniform float taille_lune = 0.34;
uniform float aurore = 0.0;

float h31(vec3 q) {
	q = fract(q * 0.1031);
	q += dot(q, q.zyx + 31.32);
	return fract((q.x + q.y) * q.z);
}

float bruit(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	float a = h31(vec3(i, 1.0)), b = h31(vec3(i + vec2(1, 0), 1.0)), c = h31(vec3(i + vec2(0, 1), 1.0)), d = h31(vec3(i + vec2(1, 1), 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void sky() {
	vec3 d = EYEDIR;
	float y = d.y;
	vec3 bas = mix(vec3(0.045, 0.012, 0.17), nuages, 0.35);
	vec3 fond = vec3(0.004, 0.004, 0.035);
	vec3 c = mix(horizon, bas, smoothstep(0.0, -0.35, y));
	c = mix(c, fond, smoothstep(-0.35, -0.95, y));
	c = mix(c, vec3(0.008, 0.007, 0.035), smoothstep(0.0, 0.3, y));
	// étoiles
	vec3 g = d * 130.0;
	vec3 ci = floor(g);
	float e = h31(ci);
	float et = step(0.985, e) * (1.0 - smoothstep(0.08, 0.3, length(fract(g) - 0.5)));
	c += et * vec3(0.7, 0.8, 1.0) * smoothstep(0.02, -0.25, y) * (0.6 + 0.4 * sin(TIME * 2.0 + e * 900.0));
	// aurore : rideaux verts et violets qui ondulent sous l'horizon
	if (aurore > 0.01) {
		float az = atan(d.x, -d.z);
		for (int k = 0; k < 3; k++) {
			float fk = float(k);
			float pied = -0.1 - 0.11 * fk + 0.07 * sin(az * (3.0 + fk) + TIME * (0.16 + 0.05 * fk) + fk * 2.0) + 0.025 * sin(az * 13.0 - TIME * 0.3);
			float hr = (pied - y) / (0.2 + 0.05 * fk);
			float raies = 0.55 + 0.45 * bruit(vec2(az * 42.0 + fk * 9.0, TIME * 0.6));
			float f = step(0.0, hr) * pow(clamp(1.0 - hr, 0.0, 1.0), 2.0) * raies;
			c += mix(vec3(0.06, 0.8, 0.5), vec3(0.4, 0.12, 0.95), clamp(hr * 1.6 + 0.25 * fk, 0.0, 1.0)) * f * 0.6 * aurore;
		}
	}
	// la lune : disque, deux aplats de cratères, anneau de trame
	vec3 l = normalize(lune_dir);
	vec3 r = normalize(cross(l, vec3(0.0, 1.0, 0.0)));
	vec3 u = cross(r, l);
	float av = dot(d, l);
	vec2 q = vec2(dot(d, r), dot(d, u)) / max(av, 0.01) * (0.34 / taille_lune);
	float R = 0.34;
	float ray = length(q);
	if (av > 0.0) {
		vec2 tr = q * 46.0;
		float point_ = length(fract(tr) - 0.5);
		float taille = 0.5 * smoothstep(R * 2.1, R * 1.02, ray);
		c = mix(c, vec3(0.07, 0.15, 0.85), (1.0 - smoothstep(taille - 0.06, taille, point_)) * step(0.05, taille) * 0.75);
		float disque = 1.0 - smoothstep(R, R + 0.004, ray);
		vec3 lu = mix(vec3(0.34, 0.55, 1.0), vec3(0.62, 0.78, 1.0), step(length(q - vec2(-0.05, 0.05)), R * 0.86));
		float cr = 0.0;
		cr = max(cr, step(length(q - vec2(0.12, 0.09)), 0.062));
		cr = max(cr, step(length(q - vec2(-0.13, -0.05)), 0.085));
		cr = max(cr, step(length(q - vec2(0.05, -0.17)), 0.048));
		cr = max(cr, step(length(q - vec2(-0.03, 0.2)), 0.035));
		cr = max(cr, step(length(q - vec2(0.2, -0.06)), 0.03));
		lu = mix(lu, vec3(0.22, 0.36, 0.92), cr);
		// liseré d'ombre violette
		lu = mix(lu, vec3(0.2, 0.1, 0.8), step(R * 0.98, length(q - vec2(-0.045, 0.045))));
		c = mix(c, lu, disque);
	}
	// nappes de nuages, à bord net, étirées
	if (y < -0.03) {
		vec2 n = d.xz / -y;
		for (int k = 0; k < 2; k++) {
			float fk = float(k);
			vec2 w = n * (0.9 + fk * 0.8) + vec2(TIME * 0.012 * (1.0 + fk), fk * 7.0);
			float b = bruit(w) * 0.6 + bruit(w * 2.3) * 0.3 + bruit(w * 5.0) * 0.1;
			float nu = smoothstep(0.56, 0.585, b) * smoothstep(-0.03, -0.12, y);
			c = mix(c, k == 0 ? mix(vec3(0.02, 0.045, 0.3), horizon * 1.6, 0.6) : nuages, nu * 0.62);
		}
	}
	COLOR = c;
}
