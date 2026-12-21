shader_type spatial;
// Cercle de runes : anneaux concentriques, bande de glyphes qui tourne, étoile à six branches.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 couleur : source_color = vec3(1.0, 0.5, 0.2);
uniform float intensite = 2.5;
uniform float apparition = 1.0;    // 0 → 1 : les anneaux se dessinent
uniform float vitesse = 0.4;
uniform float graine = 1.0;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + graine * 13.1) * 43758.5453); }

float anneau(float r, float c, float e) { return 1.0 - smoothstep(0.0, e, abs(r - c)); }

float segment(vec2 p, vec2 a, vec2 b, float e) {
	vec2 pa = p - a, ba = b - a;
	float t = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return 1.0 - smoothstep(0.0, e, length(pa - ba * t));
}

// un glyphe : quelques traits tirés au hasard dans une petite grille 3×3
float glyphe(vec2 q, vec2 id) {
	float v = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 a = floor(vec2(h(id + float(i)), h(id + float(i) + 7.0)) * 3.0) / 2.0;
		vec2 b = floor(vec2(h(id + float(i) + 3.0), h(id + float(i) + 11.0)) * 3.0) / 2.0;
		v = max(v, segment(q, a, b, 0.09));
	}
	return v;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float trace = clamp((a + 3.14159) / 6.28318, 0.0, 1.0);
	float ok = step(trace, apparition * 1.05);
	float v = 0.0;
	v += anneau(r, 0.97, 0.012) + anneau(r, 0.91, 0.006);
	v += anneau(r, 0.62, 0.008) + anneau(r, 0.57, 0.005);
	// bande de glyphes qui tourne
	float ar = a + TIME * vitesse;
	float n = 28.0;
	float cell = floor((ar + 3.14159) / 6.28318 * n);
	float fa = fract((ar + 3.14159) / 6.28318 * n);
	if (r > 0.65 && r < 0.88) {
		vec2 q = vec2(fa, (r - 0.67) / 0.19);
		q = (q - 0.5) * vec2(1.25, 1.15) + 0.5;
		if (q.x > 0.0 && q.x < 1.0 && q.y > 0.0 && q.y < 1.0)
			v += glyphe(q, vec2(cell, 3.0)) * 0.9;
	}
	// étoile à six branches qui tourne dans l'autre sens
	vec2 s = p * mat2(vec2(cos(-TIME * vitesse * 0.6), -sin(-TIME * vitesse * 0.6)), vec2(sin(-TIME * vitesse * 0.6), cos(-TIME * vitesse * 0.6)));
	for (int i = 0; i < 6; i++) {
		float a0 = float(i) * 1.0472;
		vec2 A = vec2(cos(a0), sin(a0)) * 0.57;
		vec2 B = vec2(cos(a0 + 2.0944), sin(a0 + 2.0944)) * 0.57;
		v += segment(s, A, B, 0.008) * 0.8;
	}
	v += anneau(r, 0.18, 0.01) * 0.8;
	v *= step(r, 1.0) * mix(ok, 1.0, step(0.999, apparition));
	float lueur = exp(-pow((r - 0.94) * 6.0, 2.0)) * 0.12;
	ALBEDO = couleur * intensite * (v + lueur);
	ALPHA = clamp(v + lueur, 0.0, 1.0);
}
