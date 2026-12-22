shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/cite/commun.gdshaderinc"
// Vapeur d'égout : elle monte, s'effiloche, prend la couleur des enseignes.
varying vec3 pm;
varying float ph;
void vertex() {
	ph = hach((MODEL_MATRIX[3]).xz) * 30.0;
	float h = VERTEX.y / 3.6;
	VERTEX.x += (sin(TIME * 0.5 + ph) * 0.35 + 0.35) * h * h;
	VERTEX.z += cos(TIME * 0.4 + ph) * 0.3 * h * h;
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float x = fract(UV.x + 0.0001) * 2.0 - 1.0;
	float h = 1.0 - fract(UV.y + 0.00001);
	h = clamp((pm.y - (MODEL_MATRIX[3]).y) / 3.6, 0.0, 1.0);
	float n = nuage(vec2(x * 1.3 + ph + floor(UV.x) * 5.0, h * 2.6 - TIME * 0.42 + ph));
	float bord = smoothstep(0.22 + h * 0.75, 0.0, abs(x));
	float a = bord * smoothstep(0.34, 0.75, n) * smoothstep(0.0, 0.06, h) * smoothstep(1.0, 0.25, h);
	a *= smoothstep(0.6, 2.4, length(VERTEX)) * abs(dot(NORMAL, VIEW));
	ALBEDO = vec3(0.62, 0.66, 0.74);
	ALPHA = clamp(a * 0.62, 0.0, 1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	BACKLIGHT = vec3(0.6);
}
