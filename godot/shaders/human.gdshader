shader_type spatial;
// Peau. Les vêtements sont de vrais maillages (tools/blender/make_clothes.py) posés par-dessus :
// on ne dessine pas la peau qu'ils cachent, pour qu'elle ne traverse jamais le tissu quand on bouge.
// COLOR.r = position le long du bras (0 = pas un bras), COLOR.g = position le long de la jambe,
// COLOR.b = poids « pied », UV2.x = hauteur du sommet au repos (m).

uniform sampler2D skin_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D nrm_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 skin_tint = vec3(1.0);
uniform vec4 cover_top = vec4(0.42, 0.08, 0.0, 1.0);   // manches, descente sous la taille, encolure, porté
uniform vec4 cover_bot = vec4(0.94, 0.0, 1.0, 0.0);    // longueur, jupe, porté
uniform vec2 waist_neck = vec2(1.15, 1.5);

varying vec4 bc;

void vertex() {
	float at = COLOR.r < 0.05 ? -1.0 : (COLOR.r - 0.1) / 0.75;
	float lt = COLOR.g < 0.05 ? -1.0 : (COLOR.g - 0.1) / 0.75;
	bc = vec4(UV2.x, at, lt, COLOR.b);
}

void fragment() {
	float h = bc.x, at = bc.y, lt = bc.z, ft = bc.w;
	float W = waist_neck.x, N = waist_neck.y;
	bool arm = at > -0.5, leg = lt > -0.5;
	bool hidden = false;
	// chaussures
	if (ft > 0.6 || (leg && lt > 0.95)) hidden = true;
	// haut
	if (cover_top.w > 0.5) {
		if (arm && at < cover_top.x - 0.04) hidden = true;
		if (!arm && !leg && h > W - cover_top.y + 0.025 && h < N - cover_top.z - 0.02) hidden = true;
		if (leg && lt < 0.0 && h > W - cover_top.y + 0.03) hidden = true;
	}
	// bas
	if (cover_bot.z > 0.5 && ft < 0.5) {
		float len = cover_bot.y > 0.5 ? 0.3 : cover_bot.x - 0.04;
		if (leg && lt < len) hidden = true;
		if (!arm && !leg && h < W - 0.01) hidden = true;
	}
	if (hidden) discard;
	ALBEDO = texture(skin_tex, UV).rgb * skin_tint;
	NORMAL_MAP = texture(nrm_tex, UV).rgb;
	ROUGHNESS = 0.58;
	SPECULAR = 0.4;
	// peau : légère diffusion de la lumière (oreilles, nez)
	BACKLIGHT = ALBEDO * vec3(0.35, 0.12, 0.08);
}
