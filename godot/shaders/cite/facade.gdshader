shader_type spatial;
#include "res://shaders/devant.gdshaderinc"
#include "res://shaders/cite/commun.gdshaderinc"
// Façade photo d'une tour : couleur, relief, et la photo de nuit des fenêtres allumées.
uniform sampler2D coul : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rel : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nuit : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float echelle = 38.4;
uniform vec2 trame = vec2(16.0, 12.0);
uniform float force = 2.0;
uniform vec3 teinte : source_color = vec3(1.0);
instance uniform vec4 variante = vec4(1.0, 1.0, 1.0, 0.0);
varying vec3 pm;
varying vec3 nm;
void vertex() { pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; nm = MODEL_NORMAL_MATRIX * NORMAL; }
void fragment() {
	DEVANT
	vec2 uv = UV / echelle;
	vec2 dec = floor(vec2(hach(NODE_POSITION_WORLD.xz + 0.5), hach(NODE_POSITION_WORLD.zx + 2.0)) * trame) / trame;
	vec3 c = texture(coul, uv).rgb * teinte * variante.rgb;
	vec3 o = texture(orm, uv).rgb;
	vec4 q = quartier(pm);
	float x = pm.x * abs(nm.z) + pm.z * abs(nm.x);
	float g = bruit(vec2(x * 0.9, pm.y * 0.05)) * bruit(vec2(x * 3.0, pm.y * 0.12));
	c *= 1.0 - 0.5 * smoothstep(0.2, 0.6, g);
	c = mix(c, vec3(0.03, 0.045, 0.02), q.x * smoothstep(0.45, 0.7, nuage(vec2(x, pm.y) * 0.08)) * 0.8);
	c = mix(c, vec3(0.7, 0.78, 0.88), q.y * smoothstep(0.5, 0.75, nuage(vec2(x, pm.y) * 0.11)) * 0.5);
	ALBEDO = c;
	ROUGHNESS = clamp(o.g * mix(1.0, 0.75, cite_pluie), 0.05, 1.0);
	METALLIC = o.b * 0.6;
	AO = o.r;
	SPECULAR = 0.6;
	NORMAL_MAP = texture(rel, uv).rgb;
	vec3 e = texture(nuit, uv + dec).rgb;
	// par immeuble et par zone, des plateaux entiers éteints
	float z = step(0.32, hach(floor(vec2(uv.x * 1.3, uv.y * trame.y * 0.5)) + dec * 40.0));
	EMISSION = e * e * force * mix(0.15, 1.0, z) * (1.0 + 2.2 * smoothstep(150.0, 600.0, length(VERTEX)));
}
