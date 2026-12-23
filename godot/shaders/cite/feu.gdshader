shader_type spatial;
// Feu des barils et des campements : trois plans croisés, même dessin que shaders/flamme.gdshader
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, fog_disabled;
#include "res://shaders/cite/commun.gdshaderinc"
varying float ph;
void vertex() { ph = hach((MODEL_MATRIX[3]).xz) * 20.0; }
void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float h = UV.y;
	float t = TIME * 1.5 + ph;
	float n1 = nuage(vec2(x * 1.3 + ph, h * 1.5 + t));
	float n2 = nuage(vec2(x * 3.2 - ph, h * 3.4 + t * 1.9));
	x += (n1 - 0.5) * 1.1 * h;                      // la pointe se tord
	float d = 1.0 - abs(x) / mix(0.8, 0.12, h * h);
	float v = d * 0.85 + (n2 * 0.6 + n1 * 0.4 - 0.5) * 1.6 - h * 0.62 + 0.12;
	v *= smoothstep(0.0, 0.1, d) * smoothstep(0.0, 0.05, h) * smoothstep(1.0, 0.8, h);
	float net = smoothstep(0.0, 0.1, v);
	float chaud = clamp(v * 1.4, 0.0, 1.0) * (1.0 - h * 0.6);
	vec3 c = mix(vec3(0.62, 0.02, 0.0), vec3(1.0, 0.17, 0.006), smoothstep(0.03, 0.3, chaud));
	c = mix(c, vec3(1.0, 0.82, 0.38), smoothstep(0.38, 0.8, chaud));
	ALBEDO = c * mix(0.7, 2.6, smoothstep(0.05, 0.85, chaud)) * net;
	ALPHA = net * 0.75;
}
