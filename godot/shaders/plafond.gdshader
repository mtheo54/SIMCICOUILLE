shader_type spatial;
// Le plafond du monde à l'envers : la roche sous la terre des hommes, quadrillée de rues allumées (le sol de la ville suspendue).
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
	vec3 c = mix(vec3(0.05, 0.04, 0.15), vec3(0.085, 0.06, 0.24), h21(b));
	vec3 lc = h21(b + 4.0) > 0.5 ? vec3(0.06, 0.3, 1.0) : vec3(0.4, 0.1, 1.0);
	// voitures : des points qui filent dans les rues
	float filX = fract(q.x / 19.0 - TIME * 0.8 * (h21(vec2(b.y, 1.0)) > 0.5 ? 1.0 : -1.0));
	float filY = fract(q.y / 19.0 - TIME * 0.8 * (h21(vec2(b.x, 2.0)) > 0.5 ? 1.0 : -1.0));
	float v = step(abs(u.y - 32.0), 1.4) * step(filX, 0.22) + step(abs(u.x - 32.0), 1.4) * step(filY, 0.22);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	EMISSION = lc * rue * 0.4 + vec3(0.6, 0.8, 1.0) * clamp(v, 0.0, 1.0) * 0.8 * (1.0 - smoothstep(6.0, 16.0, w)) + c * 0.5;
}
