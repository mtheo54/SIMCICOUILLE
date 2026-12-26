shader_type spatial;
render_mode skip_vertex_transform, cull_disabled;
// Chemins, places et champs des villages : dessinés un peu plus près de l'œil que leur vraie place,
// pour que le petit relief du sol ne les recouvre pas par endroits.
varying vec3 teinte;

void vertex() {
	teinte = COLOR.rgb;
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = v * (1.0 - 0.35 / max(length(v), 2.0));
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	ALBEDO = teinte;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 0.95;
}
