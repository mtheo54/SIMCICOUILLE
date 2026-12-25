shader_type spatial;
// Tissu d'une bannière de clan : il pend d'une traverse (y = 0) et ondule de plus en plus vers le bas. Deux tons, comme le reste du monde d'en haut.
render_mode cull_disabled, specular_disabled;
uniform vec3 couleur : source_color = vec3(0.8, 0.2, 0.2);
uniform float force = 1.0;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float bas = clamp(-VERTEX.y * 0.22, 0.0, 1.4);
	float t = TIME * 2.1 + w.x * 0.7 + w.z * 0.9;
	VERTEX.z += (sin(t + VERTEX.y * 1.5) * 0.16 + sin(t * 1.7 + VERTEX.x * 2.2 + VERTEX.y) * 0.07) * bas * force;
}

void fragment() {
	ALBEDO = couleur;
	ROUGHNESS = 1.0;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}

void light() {
	float d = abs(dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += (0.45 + 0.55 * smoothstep(0.25, 0.4, d)) * mix(0.55, 1.0, ATTENUATION) * LIGHT_COLOR / PI * 1.6;
}
