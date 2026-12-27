shader_type spatial;
render_mode cull_disabled;
// La crinière de la bête : de longues mèches qui poussent (« pousse » de 0 à 1), chacune à son tour, puis ondulent au vent de la course.
// CUSTOM0 : racine de la mèche, et son tour de pousser ; UV.y : de la racine (0) à la pointe (1) ; COLOR.r : mèche claire ou sombre.
uniform float pousse = 1.0;
uniform float vent = 0.0;
uniform vec4 racine : source_color = vec4(0.07, 0.05, 0.12, 1.0);
uniform vec4 pointe : source_color = vec4(0.72, 0.12, 0.3, 1.0);
uniform float trait_ = 0.0;          // plus grand que 0 : c'est le contour
varying float v_t;
varying float v_c;

void vertex() {
	float p = clamp(pousse * 1.7 - CUSTOM0.w * 0.7, 0.0, 1.0);
	p = p * p * (3.0 - 2.0 * p);
	vec3 r = CUSTOM0.xyz;
	vec3 v = mix(r, VERTEX, p);
	float s = UV.y * UV.y;
	float a = CUSTOM0.w * 21.0;
	v += vec3(sin(TIME * 2.3 + a), cos(TIME * 1.9 + a) * 0.6, sin(TIME * 1.7 + a * 1.3)) * 0.022 * s * p;
	v += vec3(sin(TIME * 13.0 + a + UV.y * 5.0), cos(TIME * 11.0 + a + UV.y * 4.0), 0.0) * 0.03 * s * vent * p;
	v += normalize((inverse(MODEL_MATRIX) * vec4(0.0, -1.0, 0.0, 0.0)).xyz) * 0.24 * s * p;      // elles retombent, quelle que soit la posture
	VERTEX = v + NORMAL * trait_ * p * (1.0 - UV.y * 0.7);
	v_t = UV.y;
	v_c = COLOR.r;
}

void fragment() {
	if (trait_ > 0.0) {
		if (FRONT_FACING) { discard; }
		ALBEDO = vec3(0.02, 0.012, 0.03);
		SPECULAR = 0.0;
	} else {
		float m = smoothstep(0.25, 1.0, v_t + (v_c - 0.5) * 0.5);
		vec3 c = mix(racine.rgb * (0.75 + v_c * 0.7), pointe.rgb, m);
		c *= 0.9 + 0.2 * step(0.5, fract(UV.x * 3.0 + v_c));
		ALBEDO = c;
		EMISSION = pointe.rgb * m * m * 0.18;
		ROUGHNESS = 0.8;
		SPECULAR = 0.1;
	}
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}

void light() {
	if (trait_ <= 0.0) {
		float l = smoothstep(0.02, 0.12, dot(NORMAL, LIGHT)) * ATTENUATION;
		DIFFUSE_LIGHT += LIGHT_COLOR * (0.22 + 0.78 * l) / PI;
	}
}
