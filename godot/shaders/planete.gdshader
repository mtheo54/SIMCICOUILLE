shader_type spatial;
// Petite planète : facettes de couleur, deux tons francs, et un halo sur le bord.
uniform vec4 halo : source_color = vec4(0.3, 0.6, 1.0, 1.0);

void fragment() {
	float bord = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = COLOR.rgb * 0.22 + halo.rgb * bord * 0.75;
}

void light() {
	float n = smoothstep(0.02, 0.09, dot(NORMAL, LIGHT)) * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR * n * 0.36;
}
