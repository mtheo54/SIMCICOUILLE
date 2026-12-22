shader_type sky;
render_mode use_quarter_res_pass;
// Nuit d'orage au-dessus de la ville : nuages bas éclairés par en dessous, trouées d'étoiles, lune voilée, éclairs.
uniform vec3 lueur : source_color = vec3(0.16, 0.12, 0.34);
uniform vec3 haut : source_color = vec3(0.006, 0.009, 0.025);
uniform vec3 brume : source_color = vec3(0.05, 0.07, 0.17);
uniform vec3 vers_lune = vec3(-0.45, 0.42, -0.79);
uniform float couvert = 0.55;
uniform float eclair = 0.0;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
float n3(vec2 p) { return texture(grain, p).r; }
float fb(vec2 p) { return n3(p) * 0.5 + n3(p * 2.07 + 0.31) * 0.27 + n3(p * 4.3 + 0.7) * 0.15 + n3(p * 9.1) * 0.08; }
void sky() {
	vec3 d = EYEDIR;
	if (AT_QUARTER_RES_PASS) {
		// couche de nuages : alpha = densité, couleur = éclairage
		float y = max(d.y, 0.02);
		vec2 p = d.xz / (y + 0.12) * 0.055 + TIME * vec2(0.0011, 0.0006);
		float a = fb(p);
		float b = fb(p + normalize(vers_lune.xz) * 0.012);
		float den = smoothstep(1.0 - couvert - 0.14, 1.0 - couvert + 0.2, a);
		float lum = clamp((a - b) * 3.0 + 0.35, 0.0, 1.0);
		vec3 c = mix(lueur * 0.75, lueur * 0.16, smoothstep(0.0, 0.65, d.y)) * (0.35 + 0.9 * a);
		float m = max(dot(d, normalize(vers_lune)), 0.0);
		c += vec3(0.35, 0.45, 0.75) * lum * (pow(m, 24.0) * 0.5 + 0.03);
		c += vec3(0.6, 0.7, 1.0) * eclair * smoothstep(0.3, 0.8, fb(p * 0.6 + 4.0)) * 1.6;
		COLOR = c;
		ALPHA = den;
	} else {
		vec3 c = mix(brume, haut, smoothstep(-0.02, 0.5, d.y));
		if (d.y > 0.0) {
			vec2 g = floor(d.xz / (d.y + 0.35) * 190.0);
			float h = fract(sin(dot(g, vec2(12.9898, 78.233))) * 43758.5453);
			c += vec3(0.75, 0.85, 1.0) * step(0.9975, h) * fract(h * 917.0) * smoothstep(0.05, 0.4, d.y) * 0.7;
		}
		vec3 l = normalize(vers_lune);
		float a = dot(d, l);
		float disque = smoothstep(0.99925, 0.99945, a);
		vec3 q = d - l * a;
		float mer = n3(q.xy * 7.0 + 0.4) * 0.6 + n3(q.yz * 15.0) * 0.4;
		c = mix(c, vec3(0.95, 0.97, 1.0) * (0.55 + 0.75 * mer) * 2.2, disque);
		c += vec3(0.3, 0.4, 0.75) * (pow(max(a, 0.0), 220.0) * 0.35 + pow(max(a, 0.0), 14.0) * 0.05);
		vec4 nu = QUARTER_RES_COLOR;
		c = mix(c, nu.rgb, nu.a * smoothstep(0.0, 0.06, d.y));
		// au ras de l'horizon : le dôme de lumière de la ville, puis la brume du vide
		c = mix(c, brume + lueur * 0.35, pow(1.0 - clamp(abs(d.y), 0.0, 1.0), 9.0));
		if (d.y < 0.0) c = mix(brume + lueur * 0.35, haut, smoothstep(0.0, -0.4, d.y));
		COLOR = c;
	}
}
