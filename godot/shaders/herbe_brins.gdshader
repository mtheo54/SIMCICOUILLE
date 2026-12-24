shader_type spatial;
// Brins d'herbe (MultiMesh autour du joueur) : couleur par instance, pied sombre, pointe claire,
// balancement au vent qui se propage en vagues, éclairage dessin animé et lumière qui traverse les brins.
render_mode cull_disabled;

varying vec3 v_col;
varying float v_h;

void vertex() {
	v_col = COLOR.rgb;
	v_h = clamp(VERTEX.y, 0.0, 1.0);
	vec3 wp = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float vague = sin(TIME * 1.7 + wp.x * 0.11 + wp.z * 0.07) * 0.5 + sin(TIME * 3.1 + wp.x * 0.5) * 0.15;
	VERTEX.x += vague * 0.22 * v_h * v_h;
	VERTEX.z += cos(TIME * 1.3 + wp.z * 0.09) * 0.1 * v_h * v_h;
	NORMAL = vec3(0.0, 1.0, 0.0);
	// collée à la caméra, elle se couche : on voit toujours le héros
	VERTEX.y *= mix(0.12, 1.0, smoothstep(0.7, 1.8, distance((MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz, CAMERA_POSITION_WORLD)));
}

void fragment() {
	ALBEDO = mix(v_col * 0.42, v_col * 1.08, v_h);
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	BACKLIGHT = v_col * 0.3;
}

void light() {
	float d = dot(NORMAL, LIGHT);
	float ombre = LIGHT_IS_DIRECTIONAL ? smoothstep(0.35, 0.55, ATTENUATION) : 1.0;
	float clair = smoothstep(0.0, 0.08, d) * ombre;
	vec3 l = LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);
	DIFFUSE_LIGHT += l * mix(vec3(0.38, 0.36, 0.55), vec3(1.0), clair);
}
