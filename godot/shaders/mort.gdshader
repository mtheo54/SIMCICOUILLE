shader_type canvas_item;
// Le monde perd ses couleurs autour du héros, puis l'image se referme sur lui comme un iris découpé dans du papier
uniform sampler2D ecran : hint_screen_texture, repeat_disable, filter_linear;
uniform float gris = 0.0;
uniform float iris = 1.4;          // rayon de l'ouverture, en hauteurs d'écran
uniform vec2 centre = vec2(0.5, 0.55);
uniform float aspect = 1.78;
uniform vec3 encre : source_color = vec3(0.055, 0.03, 0.09);

void fragment() {
	vec3 c = textureLod(ecran, SCREEN_UV, 0.0).rgb;
	vec2 p = (SCREEN_UV - centre) * vec2(aspect, 1.0);
	float d = length(p);
	float a = atan(p.y, p.x);
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 g = mix(vec3(0.09, 0.03, 0.1), vec3(1.0, 0.86, 0.88), smoothstep(0.02, 0.95, l));
	float rouge = smoothstep(0.12, 0.4, c.r - max(c.g, c.b));
	c = mix(c, mix(g, vec3(1.0, 0.12, 0.25) * (0.4 + l), rouge), gris);
	c *= 1.0 - gris * 0.6 * smoothstep(0.25, 0.95, d);
	float bord = iris + (sin(a * 7.0 + 1.3) * 0.022 + sin(a * 13.0) * 0.012) * smoothstep(0.0, 0.3, iris);
	float t = smoothstep(bord - 0.004, bord + 0.004, d);
	float lisere = smoothstep(bord - 0.034, bord - 0.03, d) * (1.0 - t) * step(0.001, iris) * step(iris, 1.25);
	c = mix(c, vec3(1.0, 0.16, 0.3), lisere);
	COLOR = vec4(mix(c, encre, t), 1.0);
}
