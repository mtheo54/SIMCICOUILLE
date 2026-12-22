shader_type spatial;
render_mode fog_disabled, cull_disabled;
#include "res://shaders/cite/commun.gdshaderinc"
// Les yeux des cratères. Fermés, ce sont des bosses de pierre ; ils s'ouvrent un par un (eveil 0..1) et regardent tous au même endroit.
uniform float eveil = 0.0;
uniform float rage = 0.0;
uniform float eclat = 0.9;
uniform float sombre = 1.0;                // ceux du sol : enterrés, sales
uniform vec3 cible = vec3(0.0, 0.0, 5.0);  // ce qu'ils fixent, dans le repère de la lune
varying vec3 po;
void vertex() { po = VERTEX; }
void fragment() {
	float id = floor(UV.x / 10.0);
	vec2 p = vec2(UV.x - id * 10.0 - 5.0, 1.0 - UV.y);
	float h = hach(vec2(id, 3.0)), h2 = hach(vec2(id, 8.0));
	// ouverture : chacun son tour, chacun son clignement
	float o = smoothstep(h * 0.85, h * 0.85 + 0.15, eveil);
	float cl = fract(TIME * (0.11 + 0.1 * h2) + h * 7.0);
	o *= 1.0 - smoothstep(0.02, 0.0, abs(cl - 0.5) - 0.012);
	float fente = o * 0.62 * sqrt(max(1.0 - p.x * p.x * 1.35, 0.0));
	float vu = smoothstep(0.05, -0.02, abs(p.y) - fente) * step(0.02, o);
	vec3 v = normalize(cible - po);
	vec2 reg = clamp(v.xy * 1.1, vec2(-0.42), vec2(0.42)) + 0.03 * vec2(sin(TIME * 13.0 * h + id), cos(TIME * 11.0 * h2 + id)) * step(0.8, bruit(vec2(TIME * 2.0, id)));
	float d = length(p - reg);
	float ir = 0.34 + 0.08 * h2, pu = mix(0.05, 0.13, h) ;
	vec3 blanc = vec3(0.55, 0.52, 0.42) * (0.6 + 0.5 * nuage(p * 4.0 + id));
	blanc = mix(blanc, vec3(0.3, 0.0, 0.01), smoothstep(0.12, 0.02, abs(bruit(p * 6.0 + id) - 0.5)) * smoothstep(0.3, 0.9, d));
	vec3 c = mix(blanc, mix(vec3(0.7, 0.75, 0.72), vec3(0.75, 0.02, 0.012), rage) * (0.4 + 0.8 * bruit(vec2(atan(p.y - reg.y, p.x - reg.x) * 9.0, id))) * (1.0 - 0.8 * smoothstep(ir * 0.7, ir, d)), smoothstep(ir + 0.03, ir - 0.03, d));
	c *= smoothstep(pu - 0.01, pu + 0.03, d);
	vec3 peau = vec3(0.13, 0.125, 0.125) * (0.5 + 0.8 * nuage(p * 5.0 + id * 3.0)) * (0.25 + 0.75 * smoothstep(0.0, 0.1, abs(abs(p.y) - fente))) * (1.0 - 0.6 * dot(p, p));
	peau *= sombre * sombre;
	c *= mix(sombre, 1.0, smoothstep(ir + 0.03, ir - 0.03, d) * rage);
	ALBEDO = mix(peau, c * 0.5, vu);
	ROUGHNESS = mix(0.9, 0.06, vu);
	EMISSION = mix(peau * eclat * 0.7, c * (0.5 + 0.8 * rage) * (0.5 + 0.5 * eclat), vu);
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}
