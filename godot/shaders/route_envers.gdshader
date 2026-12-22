shader_type spatial;
// Chaussée de la grande descente : bitume nuit, bandes néon, chevrons qui coulent vers le bas, grands aplats peints.
varying float dv;

float ligne(float x, float l, float w) {
	return 1.0 - smoothstep(l, l + w, abs(x));
}

float h11(float x) { return fract(sin(x * 91.7) * 4371.3); }

void fragment() {
	float x = UV.x;
	float s = UV.y;
	float wx = fwidth(x) + 0.005;
	float ws = fwidth(s) + 0.005;
	float loin = smoothstep(0.6, 3.0, ws);
	vec3 bleu = vec3(0.03, 0.16, 0.95);
	vec3 cyan = vec3(0.08, 0.7, 1.0);
	vec3 violet = vec3(0.36, 0.05, 0.95);
	vec3 c = mix(vec3(0.05, 0.045, 0.17), vec3(0.075, 0.05, 0.22), step(0.5, fract(s / 6.0)) * (1.0 - loin));
	// grands triangles peints, un par tronçon de 48 m
	float z = floor(s / 48.0);
	float zs = fract(s / 48.0) * 48.0;
	float r = h11(z + 3.0);
	float cote = r > 0.5 ? 1.0 : -1.0;
	float tri = step(abs(zs - 24.0) * 0.42, (x * cote + 8.0) * 0.62) * step(9.0, zs + 2.0) * step(x * cote, 1.0 + 6.0 * r);
	c = mix(c, r > 0.5 ? vec3(0.03, 0.06, 0.26) : vec3(0.09, 0.03, 0.27), tri);
	// trame de points sur les bords
	vec2 g = vec2(x, s) * 1.6;
	g.x += step(0.5, fract(g.y * 0.5)) * 0.5;
	float pt = length(fract(g) - 0.5);
	float ray = 0.48 * smoothstep(3.0, 8.0, abs(x));
	c = mix(c, vec3(0.1, 0.07, 0.42), (1.0 - smoothstep(ray, ray + 0.08, pt)) * (1.0 - loin) * step(0.02, ray));
	vec3 e = vec3(0.0);
	// lignes de rive
	e += cyan * ligne(abs(x) - 7.35, 0.09, wx) * 1.1;
	e += violet * ligne(abs(x) - 6.95, 0.05, wx) * 1.2;
	// axe : chevrons qui coulent dans le sens de la descente
	float ch = fract((s - abs(x) * 0.9 - TIME * 9.0) / 24.0) * 24.0;
	float dans = 1.0 - smoothstep(1.7, 1.7 + wx, abs(x));
	e += mix(bleu, cyan, 0.35) * ligne(ch - 2.0, 0.5, ws) * dans * 0.95;
	e += violet * ligne(ch - 4.4, 0.32, ws) * dans;
	// petites marques de distance
	float m = fract(s / 12.0) * 12.0;
	e += vec3(0.35, 0.45, 1.0) * ligne(m - 6.0, 0.1, ws) * step(5.6, abs(x)) * step(abs(x), 6.6) * 0.7;
	ALBEDO = c;
	ROUGHNESS = 0.55;
	SPECULAR = 0.25;
	EMISSION = e + c * 0.12;
}
