shader_type spatial;
// Le mur de lumière qui avale l'Avenue (et la mer de lumière sous la Tour) : on voit au travers tant qu'il est loin
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float pres = 0.0;

float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float b(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = UV * vec2(18.0, 9.0);
	float n = b(p + vec2(0.0, TIME * 1.7)) * 0.6 + b(p * 2.7 - vec2(TIME * 0.8, -TIME * 2.6)) * 0.4;
	float bord = smoothstep(0.0, 0.22, UV.x) * smoothstep(1.0, 0.78, UV.x) * smoothstep(0.0, 0.35, UV.y);
	float veines = pow(1.0 - abs(n * 2.0 - 1.0), 6.0);
	vec3 c = mix(vec3(1.0, 0.55, 0.16), vec3(1.0, 0.94, 0.78), smoothstep(0.35, 0.8, n));
	ALBEDO = c * (1.1 + 1.2 * veines + pres * 1.4);
	float pres_cam = smoothstep(3.0, 16.0, length(VERTEX));     // tout contre la caméra, il s'efface : on doit voir où l'on court
	ALPHA = mix(0.16, 1.0, pres_cam) * clamp(bord * (0.28 + 0.4 * n + 0.5 * veines + 0.45 * pres), 0.0, 0.97);
}
