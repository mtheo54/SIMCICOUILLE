shader_type spatial;
// Feu original du jeu : chaque particule est une langue rongée par un bruit qui monte. Cœur presque blanc, corps, bord,
// puis elle noircit en fumée. Alpha prémultiplié : la flamme ajoute sa lumière, la fumée cache ce qu'il y a derrière.
render_mode blend_premul_alpha, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;   // sinon le brouillard dessine tout le carré

uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 coeur : source_color = vec3(1.0, 0.93, 0.62);
uniform vec3 corps : source_color = vec3(1.0, 0.46, 0.07);
uniform vec3 bord : source_color = vec3(0.75, 0.07, 0.02);
uniform vec3 suie : source_color = vec3(0.085, 0.08, 0.088);
uniform float force = 1.25;
uniform float fumee = 0.0;        // 0 : flamme ; 1 : volute de fumée
uniform float vitesse = 0.9;
uniform float chaleur = 1.0;      // en dessous de 1 : moins de cœur blanc (feux larges, où les langues se cumulent)
uniform sampler2D profondeur : hint_depth_texture, repeat_disable, filter_nearest;
uniform float allonge = 1.0;      // au-dessus de 1, langues étirées vers le haut
uniform float jet = 0.0;          // 1 : la langue suit sa vitesse (axe Y de la particule) au lieu de monter

varying float vie;
varying float graine;

void vertex() {
	mat4 mv = VIEW_MATRIX * mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	float a = INSTANCE_CUSTOM.x * fumee;
	mv = mv * mat4(vec4(cos(a), -sin(a), 0.0, 0.0), vec4(sin(a), cos(a), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	mv = mv * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz) * allonge, 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	if (jet > 0.5) {
		// de trois quarts, la langue s'étire dans le sens du jet ; vue dans l'axe, elle redevient ronde
		vec3 centre = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz;
		vec3 vue = normalize(-centre);
		vec3 y = normalize((VIEW_MATRIX * vec4(MODEL_MATRIX[1].xyz, 0.0)).xyz);
		vec3 plat = y - vue * dot(y, vue);
		float l = length(plat);
		plat = l > 0.02 ? plat / l : vec3(0.0, 1.0, 0.0);
		float g = length(MODEL_MATRIX[1].xyz);
		mv = mat4(vec4(cross(plat, vue) * g, 0.0), vec4(plat * g * mix(1.0, allonge, l), 0.0), vec4(vue * g, 0.0), vec4(centre, 1.0));
	}
	MODELVIEW_MATRIX = mv;
	vie = INSTANCE_CUSTOM.y;
	graine = fract(float(INSTANCE_ID) * 0.6180339);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.y = -p.y;
	float t = TIME * vitesse;
	vec2 g = vec2(graine * 7.3, graine * 3.1);
	float n1 = texture(bruit, UV * 0.42 + g + vec2(0.0, t)).r;
	float n2 = texture(bruit, UV * 0.85 + g.yx + vec2(t * 0.15, t * 1.7)).r;
	// la pointe se tord plus que la base
	float haut = clamp(p.y * 0.5 + 0.5, 0.0, 1.0);
	p.x += (n1 - 0.5) * mix(0.25, 1.15, haut) * (1.0 - fumee * 0.4);
	// goutte : large en bas, effilée en haut
	float large = mix(mix(0.78, 0.16, haut * haut), 0.8, fumee);
	float d = 1.0 - length(vec2(p.x / large, p.y * mix(p.y > 0.0 ? 1.02 : 1.25, 1.2, fumee)));
	float v = d * 0.95 + (n2 * 0.65 + n1 * 0.35 - 0.5) * 1.5 - mix(0.0, 0.5, vie * vie) - 0.02;
	v *= smoothstep(0.0, 0.12, d + 0.1);
	float net = smoothstep(0.0, mix(0.1, 0.45, fumee), v) * smoothstep(0.0, 0.06, vie);
	float chaud = clamp(v * 1.5, 0.0, 1.0) * (1.0 - vie) * 1.15 + pow(1.0 - vie, 3.0) * 0.4;
	chaud *= chaleur;
	vec3 c = mix(bord, corps, smoothstep(0.03, 0.3, chaud));
	c = mix(c, coeur, smoothstep(0.4, 0.8, chaud));
	c *= force * mix(0.55, 1.5, smoothstep(0.05, 0.85, chaud));
	float fin = smoothstep(1.0, 0.72, vie);
	float noirci = smoothstep(0.6, 1.0, vie);
	vec3 flamme = c * net * (1.0 - noirci) * COLOR.a;
	float a_flamme = net * mix(0.8, 0.45, noirci) * fin * COLOR.a;
	float relief = mix(0.55, 1.7, clamp(n2 * 1.2 - p.y * 0.1 + 0.05, 0.0, 1.0));
	float a_fumee = net * 0.8 * fin * COLOR.a;
	// au départ, la fumée garde un reflet de la braise
	vec3 vol = (suie * relief + bord * 0.16 * smoothstep(0.35, 0.05, vie)) * a_fumee;
	// se fond dans le sol et les murs au lieu d'y être coupée net
	vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(profondeur, SCREEN_UV).r, 1.0);
	float doux = clamp((VERTEX.z - q.z / q.w) / 0.35, 0.0, 1.0);
	ALBEDO = doux * mix(flamme + suie * 0.4 * a_flamme * noirci, vol, fumee);
	ALPHA = doux * mix(a_flamme, a_fumee, fumee);
}
