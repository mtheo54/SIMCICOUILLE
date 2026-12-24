shader_type spatial;
render_mode unshaded, blend_mix, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
// Zone d'un coup annoncé, peinte sur le sol tel qu'il est à l'écran (bosses, marches, herbe comprises) : voir alerte.gd.
// La bordure avance du départ du coup (0) à sa limite (1) en s'épaississant ; quand elle touche le trait fin, le coup part.
uniform sampler2D prof : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 c = vec3(1.0, 0.12, 0.1);
uniform float k = 0.0;
uniform float a = 1.0;
uniform float vif = 0.0;          // 1 : c'est le moment de parer
uniform float taille = 3.0;       // rayon du cercle, ou longueur du couloir
uniform float large = 1.0;        // demi-largeur du couloir
uniform bool couloir = false;
uniform vec3 abris[6];              // (x, z, rayon) depuis le centre : derrière eux, sur « ombre » mètres, rien ne brûle
uniform int n_abris = 0;
uniform float ombre = 0.0;
uniform float trou = 0.0;         // part du rayon laissée libre au milieu (une couronne)
uniform float etage = 0.0;         // sol en morceaux : on peint aussi bien plus haut et plus bas que le centre
uniform vec3 centre;
uniform vec2 sens = vec2(0.0, 1.0);
uniform vec2 pente = vec2(0.0);   // pente du sol autour du centre
void fragment() {
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(prof, SCREEN_UV).x, 1.0);
	vec3 w = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz;
	vec3 n = normalize(cross(dFdy(w), dFdx(w)));
	vec2 d = w.xz - centre.xz;
	float h = w.y - centre.y - dot(pente, d);
	// le sol, et l'herbe qui dépasse à peine ; ni les corps ni les murs
	float ici = mix(1.0 - smoothstep(0.35, 0.6, abs(h)), 1.0 - smoothstep(0.7, 1.1, abs(h)) , step(0.55, abs(n.y)));
	if (etage > 0.0) ici = step(0.55, abs(n.y)) * (1.0 - smoothstep(etage - 0.5, etage, abs(h)));
	float r, t;
	float m;
	if (couloir) {
		r = dot(d, sens) / taille;
		t = abs(dot(d, vec2(-sens.y, sens.x)));
		if (r < 0.0 || r > 1.0 || t > large) discard;
	} else {
		r = length(d) / taille;
		t = atan(d.y, d.x) / 6.2832;
		if (r > 1.0 || r < trou) discard;
		for (int i = 0; i < n_abris; i++) {
			float l = length(abris[i].xy);
			vec2 u = abris[i].xy / l;
			float x = dot(d, u);
			if (x > l && x < l + ombre && abs(dot(d, vec2(-u.y, u.x))) < abris[i].z * x / l) discard;
		}
	}
	m = 0.03 / taille;
	float limite = smoothstep(1.0 - 0.09 / taille - m, 1.0 - 0.09 / taille, r);
	if (couloir) limite = max(limite, smoothstep(large - 0.12, large - 0.08, t));
	if (trou > 0.0) limite = max(limite, 1.0 - smoothstep(trou + 0.09 / taille, trou + 0.09 / taille + m, r));
	float ep = mix(0.12, 0.5, k) / taille;
	float front = smoothstep(k - ep - m, k - ep, r) * (1.0 - smoothstep(k, k + m, r));
	float plein = step(r, k) * mix(0.12, 0.34, k);
	float raies = couloir ? step(0.55, fract(r * taille * 0.8 - t * 0.5 - TIME * 1.6)) * 0.14 : step(0.6, fract(t * 24.0 + TIME * 0.8)) * 0.10;
	ALBEDO = mix(c * c * 1.15, vec3(1.35, 0.72, 0.08), vif);
	ALPHA = clamp(max(max(limite, front) * 0.95, plein + raies), 0.0, 1.0) * a * ici;
}
