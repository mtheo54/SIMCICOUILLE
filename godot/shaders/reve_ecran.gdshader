shader_type canvas_item;
// Le rêve qui se dérègle : bandes qui glissent, couleurs qui se séparent, image qui ondule, qui se replie en miroir ou s'inverse.
uniform sampler2D ecran : hint_screen_texture, filter_linear;
uniform float tranches = 0.0;     // glissement des bandes
uniform float couleurs = 0.0;     // séparation des couleurs vers les bords
uniform float onde = 0.0;         // l'image respire
uniform float miroir = 0.0;       // repliée en kaléidoscope
uniform float inverse = 0.0;      // négatif
uniform float tourne = 0.0;       // spirale autour du centre
uniform float delave = 0.0;       // vers le blanc et noir
uniform float t = 0.0;
float h(float x) { return fract(sin(x * 127.1) * 43758.5453); }
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = uv - 0.5;
	float r = length(c);
	if (tourne != 0.0) { float a = tourne * (1.0 - smoothstep(0.0, 0.75, r)); c = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * c; }
	if (miroir > 0.0) {
		float a = atan(c.y, c.x), s = 6.28318 / 6.0;
		float b = abs(mod(a + t * 0.2, s) - s * 0.5);
		c = mix(c, vec2(cos(b), sin(b)) * r, miroir);
	}
	uv = c + 0.5;
	uv += vec2(sin(uv.y * 9.0 + t * 1.7), cos(uv.x * 7.0 + t * 1.3)) * 0.012 * onde;
	float pas = floor(t * 14.0);
	float bande = floor(uv.y * mix(9.0, 34.0, h(pas)));
	float saute = step(0.62, h(bande + pas * 3.7));
	uv.x += (h(bande * 1.7 + pas) - 0.5) * 0.24 * tranches * saute;
	vec2 e = c * couleurs * (0.4 + r) * 0.05 + vec2(0.012, 0.0) * tranches * saute;
	uv = clamp(uv, vec2(0.001), vec2(0.999));
	vec3 v = vec3(texture(ecran, clamp(uv + e, 0.001, 0.999)).r, texture(ecran, uv).g, texture(ecran, clamp(uv - e, 0.001, 0.999)).b);
	v = mix(v, vec3(dot(v, vec3(0.3, 0.59, 0.11))), delave);
	v = mix(v, 1.0 - v, inverse);
	COLOR = vec4(v, 1.0);
}
