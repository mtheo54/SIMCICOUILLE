shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Des files de véhicules volants : chaque instance avance sur son axe Z et recommence. INSTANCE_CUSTOM : vitesse, départ, teinte, -
varying vec4 k;
void vertex() {
	k = INSTANCE_CUSTOM;
	VERTEX.z += (fract(k.y + TIME * k.x) - 0.5) * 700.0;
}
void fragment() {
	ALBEDO = (k.z < 0.5 ? vec3(1.0, 0.95, 0.85) : vec3(1.0, 0.1, 0.12)) * 2.2;
}
