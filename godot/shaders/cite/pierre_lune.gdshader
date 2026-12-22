shader_type spatial;
#include "res://shaders/cite/commun.gdshaderinc"
// Le sol de la face cachée, ses dents et ses statues : poussière grise très fine, roche brûlée dès que c'est raide.
uniform float roche = 0.0;                 // 0 poussière au sol, 1 pierre partout
varying vec3 pm;
varying vec3 nm;
void vertex() { pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; nm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
float t3(vec3 p, vec3 w) { return nuage(p.zy) * w.x + nuage(p.xz) * w.y + nuage(p.xy) * w.z; }
float crat(vec2 p) {
	// petits impacts, comme de la pluie figée
	vec2 i = floor(p), f = fract(p) - 0.5;
	vec2 h = hach2(i);
	float r = 0.12 + 0.24 * h.x * h.y;
	float d = length(f - (h - 0.5) * 0.4) / r;
	return step(0.45, hach(i + 3.0)) * (smoothstep(1.35, 1.0, d) * smoothstep(0.75, 1.0, d) - 0.9 * smoothstep(0.95, 0.2, d)) * r * 2.5;
}
float relief(vec3 p, vec3 w) {
	return t3(p * 0.9, w) * 0.5 + t3(p * 4.0, w) * 0.16 + (crat(p.xz * 0.45) * 0.5 + crat(p.xz * 1.3 + 4.0) * 0.22) * w.y * (1.0 - roche);
}
void fragment() {
	vec3 n = normalize(nm);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 p = pm - vec3(6000.0, -1500.0, 0.0);
	float e = 0.03 + 0.004 * length(CAMERA_POSITION_WORLD - pm);
	float r0 = relief(p, w);
	vec3 g = vec3(relief(p + vec3(e, 0, 0), w), relief(p + vec3(0, e, 0), w), relief(p + vec3(0, 0, e), w)) - r0;
	g /= e;
	g -= n * dot(g, n);
	float loin = smoothstep(140.0, 20.0, length(CAMERA_POSITION_WORLD - pm));
	vec3 nn = normalize(n - g * 0.55 * loin);
	float raide = max(roche, smoothstep(0.82, 0.6, n.y));
	float gr = nuage(p.xz * 0.12 + 7.0);
	vec3 c = mix(vec3(0.21, 0.205, 0.2), vec3(0.1, 0.1, 0.108), smoothstep(0.35, 0.65, gr));
	c *= 0.7 + 0.6 * r0;
	vec3 pi = vec3(0.135, 0.13, 0.13) * (0.45 + 0.95 * t3(p * vec3(1.6, 0.35, 1.6), w));
	// coulures noires sur la pierre
	pi *= 1.0 - 0.8 * smoothstep(0.55, 0.72, nuage(vec2(p.x * 1.4 + p.z * 1.7, p.y * 0.16)));
	c = mix(c, pi, raide);
	c = mix(c, vec3(0.2, 0.195, 0.19), smoothstep(0.55, 0.9, nn.y) * 0.65 * roche);        // la poussière se pose dessus
	ALBEDO = c;
	ROUGHNESS = mix(0.97, 0.78, raide);
	SPECULAR = 0.12;
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
}
