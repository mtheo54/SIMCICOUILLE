shader_type spatial;
// Distorsion « dans la carte » : l'image derrière l'objet est relue décalée.
// mode 0 : brume de chaleur (panneau tourné vers la caméra, l'air ondule en montant)
// mode 1 : dôme de choc (sphère : surtout sur les bords)
// mode 2 : anneau au sol (le sol se tord en anneau qui s'élargit ; « avance » de 0 à 1)
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D ecran : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D bruit : repeat_enable, filter_linear;
uniform int mode = 0;
uniform float force = 0.02;
uniform float fondu = 1.0;
uniform float avance = 0.5;

void vertex() {
	if (mode == 0) {
		// panneau qui reste vertical mais fait face à la caméra
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)), 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0), MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	}
}

void fragment() {
	vec2 dec = vec2(0.0);
	float a = 0.0;
	float opaque = -1.0;        // si >= 0 : alpha propre (on ne recouvre que là où ça se déforme vraiment)
	if (mode == 0) {
		vec2 q = UV * vec2(1.5, 1.0) + vec2(0.0, TIME * 0.7);
		dec = vec2(texture(bruit, q).r, texture(bruit, q + vec2(0.37, 0.61)).r) - 0.5;
		a = smoothstep(0.0, 0.25, UV.x) * smoothstep(1.0, 0.75, UV.x) * smoothstep(0.0, 0.2, UV.y) * smoothstep(1.0, 0.45, UV.y);
		// le haut du panneau (UV.y petit) ondule plus fort que le bas
		a *= 0.6 + 0.4 * (1.0 - UV.y);
	} else if (mode == 1) {
		float f = 1.0 - abs(dot(NORMAL, VIEW));
		dec = vec2(NORMAL.x, -NORMAL.y);
		a = pow(f, 1.6);
	} else {
		vec2 p = UV * 2.0 - 1.0;
		float r = length(p);
		float e = 0.14;
		float x = (r - avance) / e;
		float bosse = exp(-x * x) * x;
		vec3 dir_vue = (VIEW_MATRIX * MODEL_MATRIX * vec4(p.x, 0.0, p.y, 0.0)).xyz;
		dec = normalize(vec2(dir_vue.x, -dir_vue.y) + 1e-5) * bosse;
		a = step(r, 1.0) * smoothstep(1.0, 0.85, r);
		opaque = clamp(abs(bosse) * 3.5, 0.0, 1.0) * a;
	}
	ALBEDO = texture(ecran, SCREEN_UV + dec * force * fondu * a).rgb;
	ALPHA = clamp((opaque >= 0.0 ? opaque : a) * fondu * 2.0, 0.0, 1.0);
}
