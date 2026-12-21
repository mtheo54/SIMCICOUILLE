shader_type spatial;
// Disque d'accrétion : anneau de matière qui tourbillonne et brûle (additif).
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 chaud = vec3(2.0, 0.85, 0.3);
uniform vec3 froid = vec3(0.7, 0.2, 1.2);
uniform float r_in = 0.32;

float bruit(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	float a = fract(sin(dot(i, vec2(12.9, 78.2))) * 43758.5);
	float b = fract(sin(dot(i + vec2(1, 0), vec2(12.9, 78.2))) * 43758.5);
	float c = fract(sin(dot(i + vec2(0, 1), vec2(12.9, 78.2))) * 43758.5);
	float d = fract(sin(dot(i + vec2(1, 1), vec2(12.9, 78.2))) * 43758.5);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float tourne = a * 3.0 + TIME * 2.2 / max(r, 0.2) + r * 9.0;
	float n = bruit(vec2(tourne * 1.4, r * 18.0)) * 0.65 + bruit(vec2(tourne * 4.0, r * 40.0)) * 0.35;
	float bande = smoothstep(r_in, r_in + 0.06, r) * smoothstep(1.0, 0.55, r);
	vec3 c = mix(froid, chaud, smoothstep(0.9, r_in, r));
	float k = bande * (0.35 + n * 0.9);
	ALBEDO = c * k;
	ALPHA = clamp(k, 0.0, 1.0);
}
