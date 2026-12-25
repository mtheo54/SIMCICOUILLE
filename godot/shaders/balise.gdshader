shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Une balise : un grand trait de lumière planté au sol, toujours tourné vers la caméra. Fin de loin, il ne descend jamais sous
// quelques pixels ; de près il s'écarte et s'efface.
uniform vec3 teinte : source_color = vec3(1.0, 0.76, 0.12);
uniform float hauteur = 520.0;
uniform float force = 1.0;
uniform float jour = 1.0;
varying float pres;
varying float haut;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	vec2 v = CAMERA_POSITION_WORLD.xz - base.xz;
	float d = length(v);
	vec2 n = v / max(d, 0.001);
	float large = 1.5 + d * 0.017;
	haut = VERTEX.y;
	VERTEX = vec3(n.y, 0.0, -n.x) * VERTEX.x * large + vec3(0.0, VERTEX.y * hauteur, 0.0);
	NORMAL = vec3(n.x, 0.0, n.y);
	pres = smoothstep(5.0, 24.0, d);
}

void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float coeur = smoothstep(0.24, 0.12, x);
	float trait = smoothstep(0.42, 0.3, x);
	float halo = pow(1.0 - x, 2.6);
	float y = haut * hauteur;
	float onde = pow(0.5 + 0.5 * sin(y * 0.11 - TIME * 3.2), 8.0);
	vec3 bord = mix(teinte, teinte * teinte * 0.5, jour);          // en plein jour, un bord plus sombre le détache du ciel
	ALBEDO = mix(mix(teinte, bord, trait), mix(teinte, vec3(1.0), (0.55 + 0.35 * onde) * mix(1.0, 0.45, jour)) * 1.25, coeur);
	float a = max(max(coeur, trait * 0.7), halo * (0.35 + 0.25 * onde));
	ALPHA = a * force * mix(0.16, 0.9, pres) * smoothstep(1.0, 0.45, haut);
}
