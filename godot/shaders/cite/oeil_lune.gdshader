shader_type spatial;
render_mode fog_disabled;
#include "res://shaders/cite/commun.gdshaderinc"
// L'œil de Monsieur Lune : iris d'ambre, pupille en croissant. Il regarde vers +Z.
uniform float dilate = 0.0;                // -1 pupille en fente, 1 grande ouverte
uniform float rage = 0.0;
uniform float charge = 0.0;                // il va tirer
varying vec3 po0;
void vertex() { po0 = VERTEX; }
void fragment() {
	vec3 po = normalize(po0);
	float a = acos(clamp(po.z, -1.0, 1.0));
	vec2 p = normalize(po.xy + 1e-5) * a;
	float t = atan(p.y, p.x);
	float iris = 0.6;
	vec3 blanc = vec3(0.86, 0.8, 0.66) * (0.8 + 0.25 * nuage(po.xy * 5.0));
	float v = abs(bruit(vec2(t * 5.0, a * 2.5)) - 0.5) + abs(bruit(vec2(t * 11.0 + 4.0, a * 5.0)) - 0.5) * 0.5;
	blanc = mix(blanc, vec3(0.6, 0.06, 0.05), smoothstep(0.09, 0.02, v) * smoothstep(iris, 1.2, a) * (0.55 + 0.45 * rage));
	float fib = bruit(vec2(t * 24.0, a * 5.0)) * 0.6 + bruit(vec2(t * 60.0, a * 9.0)) * 0.4;
	vec3 ambre = mix(mix(vec3(1.0, 0.6, 0.08), vec3(0.62, 0.2, 0.02), smoothstep(0.25, iris, a)), mix(vec3(1.0, 0.16, 0.1), vec3(0.4, 0.0, 0.05), smoothstep(0.25, iris, a)), rage);
	ambre *= 0.55 + 0.9 * fib;
	ambre *= 1.0 - 0.75 * smoothstep(iris - 0.09, iris, a);
	// pupille : un croissant
	float r = 0.27 + 0.1 * dilate;
	float pup = smoothstep(r + 0.012, r - 0.012, length(p)) * smoothstep(r * 0.78 - 0.012, r * 0.78 + 0.012, length(p - vec2(r * (0.5 + 0.25 * dilate), r * 0.1)));
	float di = smoothstep(iris + 0.015, iris - 0.015, a);
	vec3 c = mix(blanc, ambre, di);
	c = mix(c, vec3(0.004), pup);
	ALBEDO = c * 0.5;
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
	float omb = 0.35 + 0.65 * smoothstep(0.75, -0.2, po.y);
	EMISSION = c * (0.75 + 1.4 * di * (1.0 - pup)) * omb + (vec3(1.0, 0.75, 0.3) + vec3(0.0, -0.5, -0.1) * rage) * charge * (2.0 * di + pup * 9.0);
}
