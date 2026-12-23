shader_type spatial;
// Route de skate suspendue : bitume lisse et trempé. UV en mètres : x en travers depuis l'axe, y le long de la route.
uniform sampler2D coul : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 teinte_a : source_color = vec3(0.12, 0.6, 1.0);
uniform vec3 teinte_b : source_color = vec3(0.55, 0.16, 1.0);
uniform float longueur = 1300.0;
float trait(float x, float c, float l) { float w = fwidth(x) + 0.001; return smoothstep(l + w, l, abs(x - c)); }
void fragment() {
	float x = UV.x, s = UV.y;
	vec3 a = texture(coul, UV / 3.0).rgb;
	vec3 b = texture(coul, UV / 8.3 + 0.37).rgb;
	vec3 c = mix(a, b, 0.45) * vec3(0.75, 0.8, 1.15) + 0.008;
	float eau = smoothstep(0.35, 0.65, b.g * 3.0 + 0.25 * sin(s * 0.21 + x * 0.5));
	// joints des plaques, tous les 12 m
	float joint = smoothstep(0.05, 0.0, (0.5 - abs(fract(s / 12.0) - 0.5)) * 12.0);
	c *= 1.0 - 0.6 * joint;
	vec3 lum = mix(teinte_a, teinte_b, 0.5 + 0.5 * sin(s / longueur * 18.0));
	float ligne = trait(abs(x), 7.35, 0.09) + trait(abs(x), 6.95, 0.03);
	// chevrons qui montrent le sens, estompés
	float v = fract((s - abs(x) * 0.8) / 30.0) * 30.0;
	float chev = trait(v, 12.0, 0.55) * step(abs(x), 2.6) + trait(v, 14.4, 0.3) * step(abs(x), 2.6);
	float loin = smoothstep(160.0, 60.0, length(VERTEX));
	ALBEDO = mix(c, lum * 0.5, chev * 0.35 * loin);
	ROUGHNESS = mix(0.62, 0.16, eau) * mix(0.8, 1.1, texture(orm, UV / 3.0).g);
	SPECULAR = 0.55;
	EMISSION = lum * (ligne * 2.6 + chev * 0.16 * loin);
}
