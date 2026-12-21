shader_type spatial;
// Bouclier : sphère faite de cellules (Voronoï) aux arêtes lumineuses, plus visible sur les bords.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 couleur : source_color = vec3(1.0, 0.75, 0.3);
uniform float intensite = 1.6;
uniform vec3 point_coup = vec3(0.0, 10.0, 0.0);
uniform float coup = 0.0;
varying vec3 p_obj;

vec3 h3(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453);
}

void vertex() { p_obj = VERTEX; }

void fragment() {
	vec3 p = normalize(p_obj) * 4.0;
	vec3 i = floor(p), f = fract(p);
	float d1 = 8.0, d2 = 8.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			for (int z = -1; z <= 1; z++) {
				vec3 g = vec3(float(x), float(y), float(z));
				vec3 o = h3(i + g);
				o = 0.5 + 0.4 * sin(TIME * 0.6 + 6.28 * o);
				float d = length(g + o - f);
				if (d < d1) {
					d2 = d1;
					d1 = d;
				} else if (d < d2) {
					d2 = d;
				}
			}
		}
	}
	float arete = 1.0 - smoothstep(0.02, 0.09, d2 - d1);
	float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.5);
	float onde = coup * exp(-pow(distance(normalize(p_obj), normalize(point_coup)) * 3.0, 2.0)) * 3.0;
	float v = arete * (0.35 + fres * 1.2) + fres * 0.35 + onde;
	ALBEDO = couleur * intensite * v;
	ALPHA = clamp(v, 0.0, 1.0);
}
