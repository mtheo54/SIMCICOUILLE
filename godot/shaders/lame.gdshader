shader_type spatial;
// Lame d'énergie : croissant lumineux qui se dessine d'un bout à l'autre (panneau horizontal).
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 couleur : source_color = vec3(1.0, 0.45, 0.9);
uniform float intensite = 4.0;
uniform float avance = 1.0;   // 0 → 1 : la lame balaie
uniform float fondu = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p - vec2(0.0, 0.85));
	float a = atan(p.x, -(p.y - 0.85));                  // -π..π, 0 en bas
	float t = (a + 1.2) / 2.4;                            // 0..1 le long de l'arc
	float epais = 0.16 * sin(clamp(t, 0.0, 1.0) * 3.14159);
	float arc = 1.0 - smoothstep(0.0, epais + 0.005, abs(r - 1.35));
	float dans = step(0.0, t) * step(t, 1.0) * step(t, avance);
	float coeur = 1.0 - smoothstep(0.0, epais * 0.35 + 0.003, abs(r - 1.35));
	float v = (arc * 0.8 + coeur) * dans * fondu * smoothstep(avance - 0.6, avance, t);
	ALBEDO = mix(couleur, vec3(1.0), coeur * 0.7) * intensite * v;
	ALPHA = clamp(v, 0.0, 1.0);
}
