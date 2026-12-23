shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/devant.gdshaderinc"
#include "res://shaders/cite/commun.gdshaderinc"
// Champignons géants. genre : 0 pied, 1 chapeau (taches et veines), 2 lamelles (la lumière). COLOR : couleur de la lueur.
uniform float genre = 0.0;
uniform sampler2D rel : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 pl;
varying vec3 pm;
varying vec3 lueur;
varying float al;
void vertex() {
	pl = VERTEX;
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lueur = COLOR.rgb;
	vec3 o = MODEL_MATRIX[3].xyz;
	al = hach(floor(o.xz * 0.7));
	// il respire à peine
	VERTEX.xz *= 1.0 + 0.012 * sin(TIME * 0.7 + al * 6.28 + VERTEX.y * 0.3);
}
void fragment() {
	DEVANT
	float t = 0.7 + 0.3 * sin(TIME * 0.9 + al * 6.28);
	float mou = cite_pluie;
	vec3 c; vec3 e = vec3(0.0); float r = 0.6;
	if (genre < 0.5) {
		float f = bruit(vec2(UV.x * 9.0, UV.y * 0.7));
		c = mix(vec3(0.34, 0.33, 0.3), vec3(0.62, 0.6, 0.52), f) * mix(0.55, 1.0, smoothstep(0.0, 3.0, pl.y));
		c = mix(c, lueur * 0.4, 0.2);
		e = lueur * smoothstep(0.55, 0.75, f) * 0.05;
		r = 0.75;
	} else if (genre < 1.5) {
		// chapeau : UV.x fait le tour, UV.y du bord (0) au sommet (1)
		vec2 q = pl.xz * (6.0 / (1.0 + length(pl.xz)));
		float g = nuage(pm.xz * 0.6);
		c = mix(vec3(0.05, 0.1, 0.13), vec3(0.16, 0.08, 0.22), al) * (0.6 + 0.9 * g);
		c = mix(c, lueur * 0.22, 0.35);
		vec2 m = pm.xz * 1.15, i = floor(m), f = fract(m) - 0.5;
		vec2 h = hach2(i);
		float ta = step(0.45, hach(i + 5.0)) * smoothstep(0.05, -0.02, length(f - (h - 0.5) * 0.5) - 0.1 - 0.16 * h.x);
		e = lueur * ta * 1.1 * t + lueur * smoothstep(0.16, 0.0, UV.y) * 0.5 * t;
		c = mix(c, lueur * 0.5, ta);
		r = mix(0.45, 0.14, mou);
	} else {
		float l = abs(fract(UV.x * 90.0) - 0.5) * 2.0;
		float a = smoothstep(0.15, 0.7, l);
		c = lueur * 0.25;
		e = lueur * mix(0.35, 1.5, a) * mix(0.75, 1.25, UV.y) * t * 1.25;
		r = 0.7;
	}
	ALBEDO = c;
	EMISSION = e;
	ROUGHNESS = r;
	SPECULAR = 0.45;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
