shader_type canvas_item;
// Le palais du ciel : gros pixels et couleurs comptées. L'interface, posée au-dessus, reste nette.
uniform sampler2D ecran : hint_screen_texture, repeat_disable, filter_nearest;
uniform float taille = 3.0;       // un gros pixel, en pixels d'une image de 1080 lignes
uniform float teintes = 26.0;     // nombre de paliers par couleur
const mat4 BAYER = mat4(vec4(0.0, 12.0, 3.0, 15.0), vec4(8.0, 4.0, 11.0, 7.0), vec4(2.0, 14.0, 1.0, 13.0), vec4(10.0, 6.0, 9.0, 5.0));
void fragment() {
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
	float k = max(floor(taille * res.y / 1080.0 + 0.5), 1.0);
	vec2 c = floor(SCREEN_UV * res / k);
	vec3 x = textureLod(ecran, (c + 0.5) * k / res, 0.0).rgb;
	ivec2 b = ivec2(mod(c, 4.0));
	float t = BAYER[b.x][b.y] / 16.0 - 0.47;
	COLOR = vec4(floor(x * teintes + 0.5 + t * 0.8) / teintes, 1.0);
}
