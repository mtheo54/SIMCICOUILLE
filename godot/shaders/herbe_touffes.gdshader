shader_type spatial;
// Touffes d'herbe texturées (MultiMesh autour du joueur) : planche de quatre cases (touffe, touffe basse, fleurs, épis),
// herbe teintée par instance et fleurs gardant leurs couleurs, rafales lues dans une image de vent,
// herbe couchée là où passent le héros et les monstres. D'après l'idée de SimpleGrassTextured (IcterusGames, licence MIT).
render_mode cull_disabled, specular_disabled;

uniform sampler2D touffes : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D vent : filter_linear_mipmap, repeat_enable;
uniform vec4 presses[12];                 // xyz, force : ce qui couche l'herbe
uniform int nb_presses = 0;

varying vec3 v_col;
varying float v_h;
varying float v_rafale;
varying flat float v_case;

void vertex() {
	v_col = COLOR.rgb;
	v_case = floor(COLOR.a * 4.0 + 0.5);
	v_h = clamp(VERTEX.y, 0.0, 1.0);
	vec3 pied = MODEL_MATRIX[3].xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float haut = max(w.y - pied.y, 0.0);
	float k = v_h * v_h;
	// rafales : l'image de vent glisse sur le monde
	v_rafale = textureLod(vent, pied.xz * 0.011 - vec2(TIME * 0.055, TIME * 0.021), 0.0).r;
	float fremit = sin(TIME * 3.4 + pied.x * 2.1 + pied.z * 1.7) * 0.07;
	w.xz += vec2(0.93, 0.36) * haut * k * (v_rafale * 0.75 - 0.12 + fremit);
	w.y -= haut * k * v_rafale * 0.16;
	for (int i = 0; i < nb_presses; i++) {
		vec2 d = pied.xz - presses[i].xz;
		float f = (1.0 - smoothstep(0.15, 1.25, length(d))) * presses[i].w * (1.0 - smoothstep(0.8, 2.0, abs(presses[i].y - pied.y)));
		w.xz += normalize(d + vec2(0.001)) * haut * f * 0.95;
		w.y -= haut * f * 0.78;
	}
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
	// collée à la caméra, elle se couche : on voit toujours le héros
	VERTEX.y *= mix(0.12, 1.0, smoothstep(0.7, 1.8, distance((MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz, CAMERA_POSITION_WORLD)));
}

void fragment() {
	vec4 t = texture(touffes, vec2((clamp(UV.x, 0.01, 0.99) + v_case) * 0.25, UV.y));
	float sat = max(t.r, max(t.g, t.b)) - min(t.r, min(t.g, t.b));
	float fleur = step(1.5, v_case) * smoothstep(0.04, 0.1, sat);
	vec3 herbe = v_col * (0.34 + 1.15 * t.g) * mix(0.62, 1.0, v_h) * (0.94 + 0.22 * v_rafale * v_h);
	ALBEDO = mix(herbe, t.rgb, fleur);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 1.0;
}

void light() {
	float ombre = LIGHT_IS_DIRECTIONAL ? smoothstep(0.35, 0.55, ATTENUATION) : 1.0;
	float clair = smoothstep(0.0, 0.08, dot(NORMAL, LIGHT)) * ombre;
	vec3 l = LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);
	DIFFUSE_LIGHT += l * mix(vec3(0.38, 0.36, 0.55), vec3(1.0), clair);
}
