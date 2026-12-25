shader_type spatial;
// Boule à facettes : de petits miroirs carrés ; quelques-uns attrapent la lumière, chacun à son tour.
varying vec2 tuile;

float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void vertex() { tuile = UV * vec2(36.0, 22.0); }

void fragment() {
	vec2 i = floor(tuile);
	vec2 f = fract(tuile);
	float joint = step(0.08, f.x) * step(0.08, f.y) * step(f.x, 0.92) * step(f.y, 0.92);
	float n = h(i);
	float brille = pow(max(sin(TIME * (1.5 + n * 2.5) + n * 40.0), 0.0), 12.0);
	vec3 c = mix(vec3(0.55, 0.6, 0.7), vec3(0.92, 0.95, 1.0), n);
	ALBEDO = c * mix(0.15, 1.0, joint);
	METALLIC = 0.85 * joint;
	ROUGHNESS = 0.12 + 0.2 * n;
	EMISSION = joint * (c * 0.25 + brille * mix(vec3(1.0), 0.5 + 0.5 * cos(6.28 * (n + vec3(0.0, 0.33, 0.67))), 0.6) * 3.0);
}
