shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley;
// Feuillage : cartes de feuilles découpées (alpha), vent, lumière qui traverse les feuilles,
// variation de teinte par arbre (selon sa position dans le monde).

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float alpha_cut = 0.42;
uniform vec3 tint : source_color = vec3(1.0);
uniform float wind = 1.0;
uniform float translucency = 0.45;

varying float hue_shift;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }

void vertex() {
	vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	hue_shift = hash(floor(origin.xz * 0.5)) - 0.5;
	// le vent plie davantage le haut de l'arbre ; COLOR.r = souplesse (0 au tronc, 1 au bout des branches)
	float h = max(VERTEX.y, 0.0);
	float t = TIME * 1.3 + origin.x * 0.05 + origin.z * 0.07;
	float sway = (sin(t) * 0.6 + sin(t * 2.7 + VERTEX.x) * 0.25) * wind * 0.012 * h;
	float flutter = sin(TIME * 7.0 + VERTEX.x * 3.0 + VERTEX.z * 2.0) * 0.04 * COLOR.r * wind;
	VERTEX.x += sway + flutter;
	VERTEX.z += sway * 0.6 - flutter * 0.5;
	VERTEX.y += flutter * 0.5;
}

void fragment() {
	vec4 c = texture(albedo_tex, UV);
	// au loin, les mipmaps rendent les feuilles plus transparentes : on abaisse le seuil pour garder des couronnes pleines
	float dist = length(VERTEX);
	float cut = mix(alpha_cut, 0.08, smoothstep(25.0, 320.0, dist));
	// cartes vues par la tranche : on les efface, sinon les feuilles s'étirent en traînées
	vec3 face_n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float facing = abs(dot(face_n, VIEW));
	cut = mix(0.98, cut, smoothstep(0.2, 0.5, facing));
	// tout près de la caméra (caméra qui traverse un arbre) : le feuillage s'efface en tramé au lieu de boucher l'écran
	float near_fade = smoothstep(0.8, 3.0, dist);
	float dither = fract(sin(dot(floor(FRAGCOORD.xy), vec2(12.9898, 78.233))) * 43758.5453);
	if (c.a < cut || near_fade < dither) {
		discard;
	}
	c.rgb /= max(c.a, 0.25);   // couleur non assombrie par le bord des feuilles
	vec3 col = min(c.rgb, vec3(1.0)) * tint;
	col *= 1.0 + hue_shift * 0.22;
	// au loin, les couronnes simplifiées n'ont plus d'ombres internes : on les assombrit un peu
	col *= mix(1.0, 0.78, smoothstep(60.0, 260.0, dist));
	col.r *= 1.0 + hue_shift * 0.25;
	ALBEDO = col;
	ROUGHNESS = 0.78;
	SPECULAR = 0.25;
	BACKLIGHT = col * translucency;
	AO = mix(0.55, 1.0, COLOR.g);       // COLOR.g = 0 au cœur de la couronne, 1 à l'extérieur
	AO_LIGHT_AFFECT = 0.4;
	// Godot retourne la normale des faces arrière : on l'annule, car les normales des cartes pointent hors de la couronne
	// (éclairage doux, en volume, identique des deux côtés)
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
