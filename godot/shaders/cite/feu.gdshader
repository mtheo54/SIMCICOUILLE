shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
#include "res://shaders/cite/commun.gdshaderinc"
varying float ph;
void vertex() { ph = hach((MODEL_MATRIX[3]).xz) * 20.0; }
void fragment() {
	vec2 u = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float t = TIME * 1.7 + ph;
	float y = UV.y;
	float n = nuage(vec2(u.x * 1.8 + ph, (1.0 - y) * 2.6 * -1.0 + y * 0.0 + t * 1.2)) ;
	n = nuage(vec2(u.x * 2.2 + ph, y * 2.4 + t));
	float h = y;
	float f = smoothstep(0.0, 0.5, n * 1.35 - h * 0.95 - abs(u.x) * (0.55 + h * 0.8) + 0.12);
	f *= smoothstep(0.0, 0.08, h) * smoothstep(1.0, 0.6, h);
	ALBEDO = mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.68, 0.22), f) * f * 3.2;
}
