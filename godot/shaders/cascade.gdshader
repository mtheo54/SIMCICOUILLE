shader_type spatial;
// Chute d'eau dessin animé : filets d'eau qui défilent vers le bas, bandes d'écume, bords qui s'effilochent.
render_mode cull_disabled, unshaded, depth_draw_always;

uniform vec4 eau : source_color = vec4(0.45, 0.78, 1.0, 0.92);
uniform vec4 ecume : source_color = vec4(0.95, 0.98, 1.0, 1.0);
uniform float vitesse = 1.6;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float bruit(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	float filets = bruit(vec2(uv.x * 14.0, uv.y * 3.0 - TIME * vitesse * 2.0));
	float filets2 = bruit(vec2(uv.x * 30.0 + 7.0, uv.y * 6.0 - TIME * vitesse * 3.1));
	float blanc = smoothstep(0.62, 0.7, filets * 0.6 + filets2 * 0.5);
	blanc = max(blanc, smoothstep(0.85, 1.0, uv.y));            // écume en bas
	blanc = max(blanc, smoothstep(0.08, 0.0, uv.y) * 0.8);      // lèvre en haut
	vec3 c = mix(eau.rgb * (0.85 + 0.25 * filets), ecume.rgb, blanc);
	float bord = smoothstep(0.0, 0.08, uv.x) * smoothstep(1.0, 0.92, uv.x);
	float effiloche = step(0.25, bruit(vec2(uv.x * 22.0, uv.y * 4.0 - TIME * vitesse * 2.5)) + bord * 0.9);
	ALBEDO = c;
	ALPHA = eau.a * effiloche * (0.6 + 0.4 * bord);
}
