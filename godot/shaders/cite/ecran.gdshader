shader_type spatial;
#include "res://shaders/devant.gdshaderinc"
#include "res://shaders/cite/commun.gdshaderinc"
// Écran géant à diodes : publicités qui défilent, trame visible de près, image qui décroche parfois.
uniform sampler2D planche : source_color, filter_linear_mipmap;
uniform float force = 2.4;
void fragment() {
	DEVANT
	float asp = 2.2;
	vec2 u = UV;
	float hs = hach(floor(NODE_POSITION_WORLD.xz));
	float t = TIME * 0.16 + hs * 9.0;
	float n = floor(t), f = fract(t);
	float dec = step(0.93, bruit(vec2(TIME * 5.0, hs * 20.0)));
	u.x += dec * (hach(vec2(floor(u.y * 24.0), floor(TIME * 20.0))) - 0.5) * 0.15;
	vec2 g = u;
	// images : tirées de la planche (enseignes larges), agrandies et balayées
	float a = floor(hach(vec2(n, hs)) * 8.0), b = floor(hach(vec2(n + 1.0, hs)) * 8.0);
	vec2 q = fract(vec2(g.x / asp, g.y));
	float vol = smoothstep(0.86, 1.0, f);
	float s = step(1.0 - vol, q.x);
	float k = mix(a, b, s);
	vec2 cel = vec2(mod(k, 4.0) / 4.0, 0.75 + floor(k / 4.0) * 0.125);
	vec3 c = texture(planche, cel + (q * 0.94 + 0.03) * vec2(0.25, 0.125)).rgb;
	vec3 fond = mix(vec3(0.05, 0.1, 0.9), vec3(0.7, 0.1, 0.9), 0.5 + 0.5 * sin(q.x * 3.0 + q.y * 4.0 + TIME * 0.8 + n));
	c = mix(fond * (0.25 + 0.75 * step(0.5, fract(q.x * 8.0 + q.y * 3.0 - TIME * 0.4))), c, 0.8);
	c += vec3(0.1, 0.5, 1.0) * smoothstep(0.03, 0.0, abs(q.y - fract(TIME * 0.23))) * 0.5;
	// diodes
	vec2 px = UV * 160.0;
	float pres = smoothstep(0.45, 0.12, max(fwidth(px.x), fwidth(px.y)));
	vec2 d = fract(px) - 0.5;
	c *= mix(1.0, smoothstep(0.5, 0.2, length(d)) * 1.9, pres);
	ALBEDO = vec3(0.01);
	ROUGHNESS = 0.35;
	EMISSION = c * c * force;
}
