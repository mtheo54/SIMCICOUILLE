shader_type spatial;
render_mode cull_back;
// Les tours de l'an trois mille (ArenaNuit) : verre noir, étages de lumière, réclames qui défilent. INSTANCE_CUSTOM : teinte, hasard, -, -
varying vec3 p;
varying vec3 nn;
varying vec4 k;
varying float haut;
float h(vec2 q) { return fract(sin(dot(q, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() {
	k = INSTANCE_CUSTOM;
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	p = VERTEX * s;
	haut = s.y;
	nn = NORMAL;
}
void fragment() {
	vec2 q = abs(nn.x) > 0.5 ? p.zy : p.xy;
	float cote = 1.0 - step(0.5, abs(nn.y));
	vec3 a = mix(vec3(0.05, 0.85, 1.0), vec3(1.0, 0.12, 0.7), step(0.5, k.x));
	a = mix(a, vec3(0.55, 0.35, 1.0), step(0.82, k.x));
	vec2 c = floor(q / vec2(1.6, 3.2));
	vec2 f = fract(q / vec2(1.6, 3.2));
	float fen = step(0.52, h(c + k.y * 91.0)) * step(0.18, f.x) * step(f.x, 0.86) * step(0.3, f.y) * step(f.y, 0.75);
	float bande = step(0.93, h(vec2(c.y, k.y * 37.0)));
	float vert = step(0.94, h(vec2(floor(q.x / 2.4), k.y * 17.0))) * smoothstep(0.35, 0.0, abs(fract(q.x / 2.4) - 0.5));
	float coule = smoothstep(0.75, 1.0, fract(q.y / 60.0 - TIME * 0.35 + k.y));
	// une réclame géante, des signes qui n'en sont pas
	float zone = step(0.55, k.y) * step(abs(q.y - haut * 0.12), 13.0) * step(abs(q.x), 7.0);
	vec2 s = q * vec2(0.55, 0.55) + vec2(0.0, TIME * 2.0);
	float signe = step(0.5, h(floor(s) + floor(TIME * 0.7 + k.y * 9.0))) * step(0.12, fract(s.x)) * step(0.12, fract(s.y));
	ALBEDO = vec3(0.012, 0.014, 0.03);
	METALLIC = 0.7;
	ROUGHNESS = 0.22;
	vec3 e = mix(vec3(0.5, 0.75, 1.0), vec3(1.0, 0.75, 0.5), h(c.yx + k.y)) * fen * 0.75 * (1.0 - zone);
	e += a * (bande * 1.6 + vert * (0.8 + 4.0 * coule));
	e += a * zone * (0.25 + 1.9 * signe);
	EMISSION = e * cote;
}
