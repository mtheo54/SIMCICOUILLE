shader_type spatial;
// Écorce des arbres : texture, teinte, deux aplats de lumière.
render_mode specular_disabled;
#include "res://shaders/devant.gdshaderinc"
#include "res://shaders/arbres.gdshaderinc"
uniform sampler2D image : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec4 teinte : source_color = vec4(1.0);
uniform float claire = 1.7;
uniform float bouleau = 0.0;             // bandes noires de l'écorce blanche
varying vec3 v_teinte;
varying vec3 v_p;
void vertex() {
	v_teinte = mix(vec3(1.0), COLOR.rgb, 0.5);
	v_p = VERTEX;
	if (efface(MODEL_MATRIX[3].xyz)) { VERTEX = vec3(0.0); }
}
void fragment() {
	DEVANT
	vec3 c = texture(image, UV).rgb * teinte.rgb * claire;
	float b = sin(v_p.y * 9.0 + sin(v_p.x * 14.0) * 1.3 + sin(v_p.z * 11.0)) * sin(v_p.y * 4.3 + 1.0);
	c = mix(c, vec3(0.12, 0.11, 0.12), bouleau * smoothstep(0.72, 0.8, b));
	ALBEDO = c * v_teinte;
	ROUGHNESS = 1.0;
}
void light() {
	float k = smoothstep(-0.05, 0.3, dot(NORMAL, LIGHT)) * ATTENUATION;
	DIFFUSE_LIGHT += mix(vec3(0.3, 0.3, 0.42), vec3(1.0), k) * LIGHT_COLOR / PI * 1.1;
}
