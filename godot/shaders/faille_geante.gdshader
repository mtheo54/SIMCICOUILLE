shader_type spatial;
// Une faille assez grande pour un dragon : le ciel se déchire en étoile, un tourbillon noir et violet au fond, un bord qui brûle
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float ouverture = 0.0;           // 0 fermée, 1 ouverte
uniform vec3 couleur : source_color = vec3(0.6, 0.3, 1.0);
uniform float graine = 0.0;
float h(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p), a = atan(p.y, p.x);
	float dents = n(vec2(a * 4.0 + graine, TIME * 1.7)) * 0.16 + n(vec2(a * 13.0 + graine * 3.0, TIME * 4.0)) * 0.07;
	float bord = (0.74 + dents) * ouverture;
	float d = r - bord;
	if (d > 0.16 * ouverture || ouverture < 0.01) discard;
	float an = a + 5.0 / (r + 0.25) + TIME * 1.4;
	float bras = n(vec2(an * 1.6, r * 5.0 - TIME * 2.2)) * 0.6 + n(vec2(an * 4.0, r * 14.0 - TIME * 4.0)) * 0.4;
	float etoiles = step(0.992, h(floor(vec2(an * 9.0, r * 40.0)))) * (1.0 - r);
	vec3 fond = mix(vec3(0.004, 0.0, 0.012), couleur * 0.55, smoothstep(0.45, 0.95, bras) * smoothstep(0.05, 0.7, r)) + vec3(etoiles);
	float feu = exp(-abs(d) * 26.0);
	ALBEDO = (d < 0.0 ? fond : vec3(0.0)) + mix(couleur, vec3(1.0), feu * 0.55) * feu * 5.0;
	ALPHA = d < 0.0 ? 1.0 : clamp(feu * 1.6, 0.0, 1.0);
}
