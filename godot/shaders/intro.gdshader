shader_type canvas_item;
render_mode unshaded;
// Un tableau peint qui prend du relief : l'image glisse selon sa carte de profondeur, la brume coule entre les plans,
// des braises montent, et le tableau suivant mange le précédent comme de l'encre qui brûle.
uniform sampler2D a : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D a_r : filter_linear, repeat_disable;
uniform sampler2D b : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D b_r : filter_linear, repeat_disable;
uniform sampler2D bruit : filter_linear_mipmap, repeat_enable;
uniform vec4 cam_a = vec4(0.5, 0.5, 1.0, 0.0);      // centre visé, zoom, inclinaison
uniform vec4 cam_b = vec4(0.5, 0.5, 1.0, 0.0);
uniform vec2 glisse_a = vec2(0.0);                  // déplacement de l'œil : ce qui est près bouge plus
uniform vec2 glisse_b = vec2(0.0);
uniform vec3 teinte_a : source_color = vec3(0.6, 0.4, 1.0);
uniform vec3 teinte_b : source_color = vec3(0.6, 0.4, 1.0);
uniform vec2 braises = vec2(0.0);                   // quantité, pour a et b
uniform float melange = 0.0;
uniform float temps = 0.0;
uniform float lumiere = 1.0;
uniform float eclair = 0.0;
uniform vec4 eteinte = vec4(0.0);                   // la fenêtre qui s'éteint (en coordonnées de l'image)
uniform float extinction = 0.0;
uniform float ratio = 1.7778;

vec2 viser(vec2 uv, vec4 c) {
	vec2 p = (uv - 0.5) * vec2(ratio, 1.0);
	float s = sin(c.w), k = cos(c.w);
	p = mat2(vec2(k, s), vec2(-s, k)) * p;
	float r = ratio / 1.77778;                      // écran plus large ou plus haut que l'image : on remplit
	p *= r > 1.0 ? 1.0 / r : 1.0;
	return p / vec2(1.77778, 1.0) / c.z + c.xy;
}

vec4 tableau(sampler2D im, sampler2D re, vec2 uv, vec4 c, vec2 g, vec3 teinte) {
	vec2 q = viser(uv, c), p = q;
	float d = 0.0;
	for (int i = 0; i < 6; i++) {
		d = texture(re, p).r;
		p = mix(p, q - g * (d - 0.25), 0.7);
	}
	vec3 t = texture(im, p).rgb;
	// brume : deux nappes qui glissent, surtout loin
	float n = texture(bruit, p * vec2(0.9, 1.3) + vec2(temps * 0.011, temps * 0.004)).r * texture(bruit, p * vec2(1.7, 2.1) - vec2(temps * 0.017, 0.0)).r;
	float loin = 1.0 - smoothstep(0.05, 0.75, d);
	t += teinte * smoothstep(0.16, 0.52, n) * (0.05 + 0.16 * loin) * smoothstep(0.0, 0.7, p.y + 0.25);
	// les lumières respirent
	float l = dot(t, vec3(0.3, 0.6, 0.1));
	t *= 1.0 + 0.07 * smoothstep(0.55, 1.0, l) * sin(temps * 2.1 + p.x * 9.0);
	return vec4(t, d);
}

float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

vec3 etincelles(vec2 uv, float n, vec3 teinte) {
	vec3 s = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		float k = float(i), e = 5.0 + k * 3.5;
		vec2 p = uv * vec2(ratio, 1.0) * e + vec2(sin(temps * 0.5 + k * 2.0 + uv.y * 4.0) * 0.35, temps * (0.55 + 0.22 * k));
		vec2 c = floor(p), f = fract(p) - 0.5;
		float r = h1(c + k * 17.0);
		vec2 o = vec2(h1(c + 3.1), h1(c + 7.7)) - 0.5;
		float d = length((f - o * 0.7) * vec2(1.0, 0.75));
		float t = (0.022 + 0.045 * h1(c + 9.0)) * (1.2 - 0.18 * k);
		s += step(1.0 - 0.34 * n, r) * (smoothstep(t, 0.0, d) + 0.22 * smoothstep(t * 4.5, 0.0, d)) * (0.55 + 0.45 * sin(temps * 5.0 + r * 60.0));
	}
	return s * mix(teinte, vec3(1.0, 0.85, 0.6), 0.35) * 1.5;
}

void fragment() {
	vec2 uv = UV;
	vec4 A = tableau(a, a_r, uv, cam_a, glisse_a, teinte_a);
	if (extinction > 0.0) {
		vec2 p = viser(uv, cam_a), g = glisse_a;
		p -= g * (texture(a_r, p).r - 0.25);
		vec2 d = abs(p - eteinte.xy) - eteinte.zw;
		float k = 1.0 - smoothstep(-0.002, 0.004, max(d.x, d.y));
		float lueur = exp(-length(max(d, 0.0) * vec2(1.7, 1.0)) * 26.0) * 0.35;
		A.rgb = mix(A.rgb, vec3(0.012, 0.016, 0.045), k * extinction);
		A.rgb *= 1.0 - lueur * extinction * (1.0 - k);
	}
	A.rgb += etincelles(uv, braises.x, teinte_a);
	vec3 c = A.rgb;
	if (melange > 0.0) {
		vec4 B = tableau(b, b_r, uv, cam_b, glisse_b, teinte_b);
		B.rgb += etincelles(uv, braises.y, teinte_b);
		// bord d'encre : du bruit étiré, avec une vague du centre vers les bords
		float n = texture(bruit, uv * vec2(0.55 * ratio, 0.9)).r * 0.62 + texture(bruit, uv * vec2(3.2, 1.1) + 0.3).r * 0.24 + length((uv - 0.5) * vec2(1.0, 0.7)) * 0.42;
		float s = mix(-0.12, 1.18, melange);
		float m = smoothstep(s + 0.02, s - 0.02, n);
		float bord = smoothstep(0.11, 0.0, abs(n - s - 0.02));
		c = mix(A.rgb * (1.0 - 0.85 * smoothstep(0.24, 0.02, n - s)), B.rgb, m);
		c += mix(teinte_b, vec3(1.0, 0.9, 0.75), 0.3) * pow(bord, 3.0) * 1.25;
	}
	c *= lumiere;
	c += eclair * vec3(1.0, 0.95, 0.88);
	float v = length((uv - 0.5) * vec2(1.05, 1.15));
	c *= 1.0 - 0.75 * smoothstep(0.38, 0.86, v);
	c += (h1(uv * 913.0 + fract(temps * 7.3)) - 0.5) * 0.035;
	COLOR = vec4(c, 1.0);
}
