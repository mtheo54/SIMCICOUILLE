shader_type spatial;
#include "res://shaders/devant.gdshaderinc"
#include "res://shaders/cite/commun.gdshaderinc"
// Caissons lumineux et néons : quelques-uns grésillent.
uniform sampler2D planche : source_color, filter_linear_mipmap_anisotropic;
uniform float force = 2.6;
void fragment() {
	DEVANT
	vec3 c = texture(planche, UV).rgb;
	float h = hach(floor(UV * vec2(8.0, 2.66)) + floor(NODE_POSITION_WORLD.xz * 0.7));
	float k = 1.0;
	if (h > 0.86) k = 0.35 + 0.65 * step(0.3, bruit(vec2(TIME * 14.0, h * 70.0))) * step(0.12, bruit(vec2(TIME * 1.7, h * 31.0)));
	ALBEDO = c * 0.35;
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
	EMISSION = pow(c, vec3(1.35)) * force * k;
}
