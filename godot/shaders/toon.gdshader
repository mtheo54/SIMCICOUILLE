shader_type spatial;
#include "res://shaders/devant.gdshaderinc"
uniform float perce = 1.0;          // 0 : les créatures restent pleines devant le héros
// Rendu « dessin animé » des personnages et monstres low poly :
// deux aplats de lumière bien tranchés (clair / ombre colorée), reflet de bord, petit reflet brillant,
// et une texture peinte à la main simulée : grain de couleur, dessus plus clair, dessous plus chaud et plus sombre.

global uniform float cite_pluie;          // 1 dans la ville du dessous
uniform vec4 couleur : source_color = vec4(1.0);
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform sampler2D tex_px : source_color, filter_nearest;
uniform bool a_texture = false;
uniform bool triplanar_px = false;
uniform float echelle_px = 0.7;
uniform vec4 lueur : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float force_lueur = 0.0;
uniform vec4 teinte_ombre : source_color = vec4(0.42, 0.32, 0.62, 1.0);
uniform float bord = 0.55;          // reflet de bord (côté éclairé)
uniform float brillance = 0.35;     // petit reflet brillant
uniform float grain = 0.09;         // grain de la « peinture »

uniform vec4 lisere : source_color = vec4(0.0, 0.0, 0.0, 1.0);   // liseré lumineux (ryū noir : sinon on ne verrait qu'une tache)
uniform float recoit_ombres = 1.0;   // 0 pour les bras en vue première personne

// texture « pixel art en 3D » (monstres, armes) : taille d'un pixel en mètres (0 = sans), et quantité de crasse
uniform float pixels = 0.0;
uniform float contraste = 1.0;    // des taches moins marquées sur les grandes surfaces (la pierre du palais)
uniform float crasse = 0.6;
uniform bool fondu = false;          // bâtiments fondus ensemble (Leger.Fonte) : leurs couleurs sont dans les sommets

varying vec3 n_obj;
varying vec3 p_obj;
varying vec3 v_nuance;     // teinte des ombres
varying vec3 v_teinte;     // teinte par instance (MultiMesh : chaque arbre un peu différent), blanc sinon
varying float v_ombres;
varying vec3 n_monde;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float bruit(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	p_obj = VERTEX;
	n_obj = NORMAL;
	v_teinte = COLOR.rgb;
	v_nuance = teinte_ombre.rgb;
	if (fondu) {
		v_teinte *= COLOR.rgb;
		v_nuance = CUSTOM0.rgb;
	}
	v_ombres = recoit_ombres;
	n_monde = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (perce > 0.5) { DEVANT }
	vec3 c = couleur.rgb * v_teinte;
	if (a_texture) {
		if (triplanar_px) {
			vec3 an_t = abs(normalize(n_obj));
			vec2 uv_t = an_t.x > an_t.y && an_t.x > an_t.z ? p_obj.zy : (an_t.y > an_t.z ? p_obj.xz : p_obj.xy);
			c *= texture(tex_px, uv_t * echelle_px).rgb;
		} else {
			c *= texture(tex, UV).rgb;
		}
	}
	// peinture : coups de pinceau (deux échelles de bruit) et petites taches
	float n = bruit(p_obj * 11.0) * 0.6 + bruit(p_obj * 31.0) * 0.4;
	c *= 1.0 - grain + 2.0 * grain * n;
	float tache = smoothstep(0.82, 0.86, bruit(p_obj * 47.0));
	c = mix(c, c * 1.18, tache * 0.5);
	// dessus éclairci, dessous plus chaud et plus sombre (comme une ombre portée peinte)
	float haut = n_monde.y;
	c *= mix(vec3(0.78, 0.72, 0.8), vec3(1.0), smoothstep(-0.7, 0.1, haut));
	c *= 1.0 + 0.1 * smoothstep(0.3, 0.9, haut);
	if (pixels > 0.0) {
		// la face est projetée sur son plan principal puis découpée en carrés : chaque carré a UNE couleur
		vec3 an = abs(normalize(n_obj));
		vec2 q = an.x > an.y && an.x > an.z ? p_obj.zy : (an.y > an.z ? p_obj.xz : p_obj.xy);
		vec3 t = vec3(floor(q / pixels), an.x > an.y && an.x > an.z ? 7.0 : (an.y > an.z ? 13.0 : 29.0));
		float h1 = hash(t * 0.731 + 3.1);
		float tache_l = bruit(vec3(t.xy * 0.21, t.z));
		// quatre tons seulement, avec un tramage au hasard entre deux tons
		float ton = floor((tache_l * 0.75 + h1 * 0.35) * 4.0) / 3.0;
		c *= mix(vec3(1.0), mix(vec3(0.5, 0.46, 0.56), vec3(1.22, 1.18, 1.08), clamp(ton, 0.0, 1.0)), contraste);
		// crasse : plaques de boue, plus nombreuses vers le bas des formes, et points rouillés
		float boue = bruit(vec3(t.xy * 0.34, t.z + 40.0)) + h1 * 0.18 - n_monde.y * 0.1;
		c = mix(c, vec3(0.085, 0.058, 0.035), step(1.0 - crasse * 0.45, boue) * 0.72 * contraste);
		c = mix(c, vec3(0.3, 0.1, 0.04), step(0.985, h1) * crasse);
		// palette réduite (en luminosité perçue : les noirs restent noirs)
		c = floor(sqrt(max(c, 0.0)) * 20.0 + 0.5) / 20.0;
		c *= c;
	}
	ALBEDO = c;
	ROUGHNESS = 0.7;
	SPECULAR = 0.2;
	EMISSION = lueur.rgb * force_lueur + lisere.rgb * smoothstep(0.5, 0.85, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
}

void light() {
	float d = dot(NORMAL, LIGHT);
	float ombre_portee = mix(1.0, smoothstep(0.35, 0.55, ATTENUATION), v_ombres);
	if (!LIGHT_IS_DIRECTIONAL) ombre_portee = 1.0;
	// deux aplats : ombre colorée / lumière, avec une frontière nette
	float clair = smoothstep(0.0, 0.06, d) * ombre_portee;
	float plein = smoothstep(0.5, 0.56, d) * ombre_portee;
	float bande = clair * 0.75 + plein * 0.25;
	vec3 l = LIGHT_COLOR / PI;
	if (!LIGHT_IS_DIRECTIONAL) {
		// chaque lampe s'éteint avec la distance (sinon son carré de calcul se voit sur les murs) et ne brûle pas le dessin
		l *= ATTENUATION;
		l /= 1.0 + mix(0.7, 1.6, step(0.5, cite_pluie)) * max(l.r, max(l.g, l.b));
	}
	DIFFUSE_LIGHT += l * mix(v_nuance * 0.6 + 0.08, vec3(1.0), bande);
	// reflet de bord, seulement du côté éclairé
	float fr = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	DIFFUSE_LIGHT += l * smoothstep(0.62, 0.68, fr) * bord * clair;
	// petit reflet brillant, net
	vec3 h = normalize(VIEW + LIGHT);
	SPECULAR_LIGHT += l * smoothstep(0.93, 0.95, dot(NORMAL, h)) * brillance * clair;
}
