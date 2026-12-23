shader_type canvas_item;
render_mode unshaded;
// Liseré rouge aux bords de l'écran, du côté d'où vient le coup : il s'épaissit, puis devient doré quand il faut parer (voir alerte.gd)
uniform vec4 m[6];               // direction à l'écran (x droite, y bas), part 0 à 1, doré 0 ou 1
uniform float aspect = 1.78;
void fragment() {
	vec2 p = (UV - 0.5) * vec2(aspect, 1.0);
	vec2 b = min(UV, 1.0 - UV) * vec2(aspect, 1.0);
	float d = min(b.x, b.y);     // distance au bord, en hauteurs d'écran
	vec2 n = normalize(p + 1e-5);
	float al = 0.0, vif = 0.0;
	for (int i = 0; i < 6; i++) {
		if (m[i].z <= 0.0) continue;
		float cote = smoothstep(0.35, 0.95, dot(n, normalize(m[i].xy + 1e-5)));
		float ep = mix(0.008, 0.075, m[i].z);
		float x = cote * (step(d, ep * 0.35) * 0.9 + (1.0 - smoothstep(0.0, ep * 1.6, d)) * 0.75) * mix(0.45, 1.0, m[i].z);
		if (x > al) { al = x; vif = m[i].w; }
	}
	COLOR = vec4(mix(vec3(1.0, 0.07, 0.08), vec3(1.0, 0.8, 0.25), vif), clamp(al, 0.0, 0.95));
}
