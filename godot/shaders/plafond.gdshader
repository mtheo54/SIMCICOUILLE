shader_type spatial;
// Le plafond du monde à l'envers : la roche sous la terre des hommes, quadrillée de rues allumées (le sol de la ville suspendue).
// COLOR : couleur de la roche du quartier ; UV.x : rues allumées ; UV.y : 1 là où le plafond est une mer
varying vec3 pm;

float h21(vec2 q) {
	q = fract(q * vec2(0.1031, 0.1137));
	q += dot(q, q.yx + 33.33);
	return fract((q.x + q.y) * q.x);
}

void vertex() { pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 q = pm.xz;
	vec2 b = floor(q / 64.0);
	vec2 u = fract(q / 64.0) * 64.0;
	float w = fwidth(q.x) + fwidth(q.y) + 0.05;
	float rue = max(1.0 - smoothstep(2.0, 2.0 + w, abs(u.x - 32.0)), 1.0 - smoothstep(2.0, 2.0 + w, abs(u.y - 32.0)));
	vec3 roche = COLOR.rgb;
	vec3 c = roche * mix(0.75, 1.35, h21(floor(q / 21.0)));
	vec3 lc = h21(b + 4.0) > 0.5 ? vec3(0.06, 0.3, 1.0) : vec3(0.4, 0.1, 1.0);
	// voitures : des points qui filent dans les rues
	float filX = fract(q.x / 19.0 - TIME * 0.8 * (h21(vec2(b.y, 1.0)) > 0.5 ? 1.0 : -1.0));
	float filY = fract(q.y / 19.0 - TIME * 0.8 * (h21(vec2(b.x, 2.0)) > 0.5 ? 1.0 : -1.0));
	float v = step(abs(u.y - 32.0), 1.4) * step(filX, 0.22) + step(abs(u.x - 32.0), 1.4) * step(filY, 0.22);
	ROUGHNESS = 1.0;
	vec3 lueur = (lc * rue * 0.4 + vec3(0.6, 0.8, 1.0) * clamp(v, 0.0, 1.0) * 0.8 * (1.0 - smoothstep(6.0, 16.0, w))) * UV.x;
	// la mer du plafond : houle en aplats, écume et reflets qui dansent
	if (UV.y > 0.01) {
		vec2 g = q / 26.0;
		g += vec2(sin(g.y * 1.7 + TIME * 0.5), cos(g.x * 1.3 - TIME * 0.4)) * 0.55;
		vec2 ig = floor(g);
		float d1 = 9.0;
		float d2 = 9.0;
		for (int i = -1; i <= 1; i++) {
			for (int j = -1; j <= 1; j++) {
				vec2 o = vec2(float(i), float(j));
				float a = h21(ig + o) * 6.28 + TIME * 0.7;
				float d = length(o + 0.5 + 0.36 * vec2(cos(a), sin(a)) - fract(g));
				d2 = d < d1 ? d1 : min(d2, d);
				d1 = min(d1, d);
			}
		}
		float net = clamp(w * 0.03, 0.01, 0.3);
		float ecume = 1.0 - smoothstep(0.05, 0.05 + net, d2 - d1);
		vec3 mer = mix(vec3(0.0, 0.045, 0.3), vec3(0.0, 0.12, 0.55), smoothstep(0.3, 0.3 + net, d1));
		mer = mix(mer, vec3(0.12, 0.62, 1.0), ecume * 0.75);
		c = mix(c, mer, UV.y);
		lueur = mix(lueur, mer * 0.55, UV.y);
	}
	ALBEDO = c;
	EMISSION = lueur + c * 0.5;
}
