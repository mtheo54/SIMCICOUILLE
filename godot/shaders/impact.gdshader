shader_type canvas_item;
// « Impact frames » façon anime : négatif noir et blanc avec traits d'encre, puis rouge et noir,
// et lignes de vitesse qui partent du point d'impact.

uniform sampler2D ecran : hint_screen_texture, filter_linear_mipmap;
uniform float k = 0.0;          // part de l'image stylisée (0 à 1)
uniform float mode = 0.0;       // 0 : négatif noir et blanc, 1 : rouge et noir
uniform float lignes = 0.0;     // intensité des lignes de vitesse
uniform vec2 centre = vec2(0.5);
uniform float graine = 0.0;

float h(float x) { return fract(sin(x * 127.1 + graine * 31.7) * 43758.5453); }
float L(vec2 u) { vec3 q = texture(ecran, u).rgb; return dot(q, vec3(0.3, 0.59, 0.11)); }

void fragment() {
	vec3 col = texture(ecran, SCREEN_UV).rgb;
	vec2 px = SCREEN_PIXEL_SIZE * 1.5;
	float l = L(SCREEN_UV);
	float gx = L(SCREEN_UV + vec2(px.x, 0.0)) - L(SCREEN_UV - vec2(px.x, 0.0));
	float gy = L(SCREEN_UV + vec2(0.0, px.y)) - L(SCREEN_UV - vec2(0.0, px.y));
	float bord = smoothstep(0.05, 0.14, length(vec2(gx, gy)));
	float g = smoothstep(0.35, 0.75, l);
	float asp = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 d = (SCREEN_UV - centre) * vec2(asp, 1.0);
	float r = length(d), a = atan(d.y, d.x);
	// mode 0 : planche de manga (papier blanc, encre noire sur les zones sombres et les contours)
	float papier = smoothstep(0.22, 0.38, l);
	vec3 cadre = mode < 0.5 ? vec3(papier * (1.0 - bord))
		: mix(vec3(0.02, 0.0, 0.0), vec3(1.0, 0.08, 0.04), step(0.5, g)) + bord * vec3(1.0);
	vec3 o = mix(col, cadre, k);
	float trait = step(0.82, h(floor(a * 140.0) + 3.0)) * smoothstep(0.12, 0.5, r) * (0.6 + 0.4 * h(floor(a * 140.0) + 7.0));
	o = mix(o, (mode < 0.5 && k > 0.5) ? vec3(0.0) : vec3(1.0), trait * lignes);
	COLOR = vec4(o, 1.0);
}
