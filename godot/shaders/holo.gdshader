shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Hologramme : la carpe géante nage (ondulation de la tête vers la queue), lignes de balayage, bords plus vifs.
uniform vec4 couleur : source_color = vec4(0.2, 0.55, 1.0, 1.0);
uniform vec4 couleur2 : source_color = vec4(0.6, 0.2, 1.0, 1.0);
uniform float nage = 1.0;
varying vec3 p;

void vertex() {
	float k = clamp((30.0 - VERTEX.z) / 60.0, 0.0, 1.0);      // 0 à la tête (+Z), 1 à la queue
	VERTEX.x += sin(TIME * 1.7 - k * 4.2) * (0.5 + 9.0 * k * k) * nage;
	p = VERTEX;
}

void fragment() {
	float bord = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 1.6);
	float l = 0.62 + 0.38 * step(0.45, fract(p.y * 0.9 - TIME * 0.7));
	// écailles
	vec2 e = vec2(p.z, p.y) * 0.55;
	e.x += step(0.5, fract(e.y * 0.5)) * 0.5;
	float ec = smoothstep(0.36, 0.46, length(fract(e) - vec2(0.35, 0.5)));
	vec3 c = mix(couleur.rgb, couleur2.rgb, smoothstep(12.0, -20.0, p.z) * 0.8 + 0.2 * ec);
	ALBEDO = c * (0.2 + 0.24 * ec + bord * 0.9) * l;
	ALPHA = 0.85;
}
