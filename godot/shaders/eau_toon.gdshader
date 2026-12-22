shader_type spatial;
// Eau dessin animé : couleur franche, petites vagues, reflets en bandes et écume qui ondule.
render_mode cull_disabled, depth_draw_always;

uniform vec4 profond : source_color = vec4(0.12, 0.42, 0.78, 0.86);
uniform vec4 clair : source_color = vec4(0.35, 0.78, 0.95, 0.86);

varying vec3 p_monde;

void vertex() {
	p_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(p_monde.x * 0.15 + TIME * 1.2) * 0.12 + cos(p_monde.z * 0.12 + TIME) * 0.12;
}

void fragment() {
	float b = sin(p_monde.x * 0.08 + sin(p_monde.z * 0.05 + TIME * 0.6) * 2.0 + TIME * 0.4);
	float bande = smoothstep(0.92, 0.97, b);
	ALBEDO = mix(profond.rgb, clair.rgb, 0.35 + 0.15 * sin(p_monde.z * 0.03 + TIME * 0.3)) + vec3(bande * 0.5);
	ALPHA = profond.a;
	ROUGHNESS = 0.15;
	SPECULAR = 0.6;
}
