shader_type spatial;
// Rendu « dessin animé » des personnages et monstres low poly :
// deux aplats de lumière bien tranchés (clair / ombre colorée), reflet de bord, petit reflet brillant,
// et une texture peinte à la main simulée : grain de couleur, dessus plus clair, dessous plus chaud et plus sombre.

uniform vec4 couleur : source_color = vec4(1.0);
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform bool a_texture = false;
uniform vec4 lueur : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float force_lueur = 0.0;
uniform vec4 teinte_ombre : source_color = vec4(0.42, 0.32, 0.62, 1.0);
uniform float bord = 0.55;          // reflet de bord (côté éclairé)
uniform float brillance = 0.35;     // petit reflet brillant
uniform float grain = 0.09;         // grain de la « peinture »

uniform float recoit_ombres = 1.0;   // 0 pour les bras en vue première personne

varying vec3 p_obj;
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
	v_teinte = COLOR.rgb;
	v_ombres = recoit_ombres;
	n_monde = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 c = couleur.rgb * v_teinte;
	if (a_texture) {
		c *= texture(tex, UV).rgb;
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
	ALBEDO = c;
	ROUGHNESS = 0.7;
	SPECULAR = 0.2;
	EMISSION = lueur.rgb * force_lueur;
}

void light() {
	float d = dot(NORMAL, LIGHT);
	float ombre_portee = mix(1.0, smoothstep(0.35, 0.55, ATTENUATION), v_ombres);
	// deux aplats : ombre colorée / lumière, avec une frontière nette
	float clair = smoothstep(0.0, 0.06, d) * ombre_portee;
	float plein = smoothstep(0.5, 0.56, d) * ombre_portee;
	float bande = clair * 0.75 + plein * 0.25;
	vec3 l = LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += l * mix(teinte_ombre.rgb * 0.6 + 0.08, vec3(1.0), bande);
	// reflet de bord, seulement du côté éclairé
	float fr = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	DIFFUSE_LIGHT += l * smoothstep(0.62, 0.68, fr) * bord * clair;
	// petit reflet brillant, net
	vec3 h = normalize(VIEW + LIGHT);
	SPECULAR_LIGHT += l * smoothstep(0.93, 0.95, dot(NORMAL, h)) * brillance * clair;
}
