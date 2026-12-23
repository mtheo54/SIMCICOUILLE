shader_type spatial;
render_mode cull_back;
#include "res://shaders/devant.gdshaderinc"
// Matière unie des objets de la ville du dessous (Matieres._simple) : comme la matière ordinaire de Godot, avec la trame de devant.gdshaderinc
uniform vec4 couleur : source_color = vec4(1.0);
uniform sampler2D image : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D image_lueur : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D rel : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float relief = 0.0;
uniform float projete = 0.0;              // > 0 : le relief est posé à plat selon la face, à cette échelle
uniform float peinte = 0.0;               // 1 : la couleur vient de chaque exemplaire
uniform float metal = 0.0;
uniform float rugueux = 0.5;
uniform float reflet = 0.5;
uniform vec3 lueur : source_color = vec3(0.0);
uniform float force = 0.0;
uniform float vernis = 0.0;
varying vec3 po;
varying vec3 no;
void vertex() { po = VERTEX; no = NORMAL; }
void fragment() {
	DEVANT
	ALBEDO = couleur.rgb * texture(image, UV).rgb * mix(vec3(1.0), COLOR.rgb, peinte);
	METALLIC = metal;
	ROUGHNESS = rugueux;
	SPECULAR = reflet;
	EMISSION = lueur * texture(image_lueur, UV).rgb * force;
	if (relief > 0.0) {
		vec3 a = abs(no);
		vec2 q = projete > 0.0 ? (a.x > a.y && a.x > a.z ? po.zy : (a.y > a.z ? po.xz : po.xy)) * projete : UV;
		NORMAL_MAP = texture(rel, q).rgb;
		NORMAL_MAP_DEPTH = relief;
	}
	CLEARCOAT = vernis;
	CLEARCOAT_ROUGHNESS = 0.05;
}
