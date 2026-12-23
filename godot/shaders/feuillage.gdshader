shader_type spatial;
// Feuillage des arbres : cartes de feuilles découpées, deux aplats de lumière comme le reste du jeu, vent.
// COLOR porte la teinte de l'arbre (MultiMesh) et l'ombre au cœur du houppier (sommets).
render_mode cull_disabled, specular_disabled;
#include "res://shaders/devant.gdshaderinc"
#include "res://shaders/arbres.gdshaderinc"
uniform sampler2D feuilles : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 teinte : source_color = vec4(0.45, 0.7, 0.25, 1.0);
uniform vec4 teinte_haut : source_color = vec4(0.65, 0.85, 0.35, 1.0);
uniform vec4 teinte_ombre : source_color = vec4(0.62, 0.68, 0.85, 1.0);
uniform float garde_texture = 0.35;      // part de la couleur d'origine des feuilles
uniform float vent = 0.09;
uniform float hauteur = 7.0;
varying vec3 v_teinte;
varying float v_haut;

void vertex() {
	v_haut = clamp(VERTEX.y / hauteur, 0.0, 1.0);
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float ph = dot(w, vec3(0.5, 0.35, 0.65));
	float t = TIME * 1.1;
	float o = 0.5 * sin(t + ph) + 0.3 * sin(2.3 * t + 1.3 * ph) + 0.2 * sin(5.0 * t + 4.0 * ph);
	VERTEX.xz += vec2(1.0, 0.35) * o * vent * (0.35 + (1.0 - UV.y));
	if (efface(MODEL_MATRIX[3].xyz)) { VERTEX = vec3(0.0); }
	v_teinte = COLOR.rgb;
}

void fragment() {
	DEVANT
	vec2 ts = vec2(textureSize(feuilles, 0));
	vec2 dx = dFdx(UV * ts), dy = dFdy(UV * ts);
	float mip = clamp(0.5 * log2(max(dot(dx, dx), dot(dy, dy))), 0.0, 3.5);
	vec4 f = textureLod(feuilles, UV, mip);
	float l = dot(f.rgb, vec3(0.3, 0.6, 0.1));
	vec3 c = mix(teinte.rgb, teinte_haut.rgb, smoothstep(0.35, 1.0, v_haut)) * (0.72 + 1.1 * l);
	ALBEDO = mix(c, f.rgb * 1.6 * teinte_haut.rgb, garde_texture) * v_teinte;
	ALPHA = f.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 1.0;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float k = smoothstep(-0.05, 0.22, nl) * ATTENUATION;
	float travers = pow(clamp(dot(-LIGHT, VIEW), 0.0, 1.0), 3.0) * 0.5 * ATTENUATION;   // le soleil passe à travers les feuilles
	// une lampe s'éteint avec la distance, même dans l'ombre : sinon le carré où elle est calculée se voit dans les feuilles
	float portee = LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION;
	DIFFUSE_LIGHT += mix(teinte_ombre.rgb * 0.45, vec3(1.0), k) * portee * LIGHT_COLOR / PI * 1.15 + teinte_haut.rgb * LIGHT_COLOR * travers / PI;
}
