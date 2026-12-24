shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// La tête de Monsieur Soleil : un disque qui bout, deux yeux fermés de contentement, des rayons découpés qui tournent.
// eclipse 1 : le disque est noir, il ne reste que la couronne.
uniform vec4 teinte : source_color = vec4(1.0, 0.8, 0.3, 1.0);
uniform float eclipse = 0.0;
uniform float coup = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	float e = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * e, INV_VIEW_MATRIX[1] * e, INV_VIEW_MATRIX[2] * e, MODEL_MATRIX[3]);
}
float rayons(vec2 p, float nb, float tour, float a0, float a1) {
	float a = atan(p.y, p.x) / 6.28318 * nb + tour;
	float t = abs(fract(a) - 0.5) * 2.0;
	float r = length(p);
	return step(r, mix(a1, a0, t));
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	p.y = -p.y;
	float r = length(p);
	float R = 0.32;
	vec3 c = teinte.rgb;
	float bout = n(p * 9.0 + vec2(TIME * 0.5, -TIME * 0.3)) * 0.5 + n(p * 22.0 - TIME * 0.6) * 0.5;
	vec3 vif = pow(c, vec3(1.7));            // la brume et l'exposition le délavent : on part plus franc
	vec3 disque = mix(vif * 1.25, vif * 1.3 + vec3(0.42, 0.34, 0.16) * max(c.r - 0.3, 0.0) * 1.4, smoothstep(0.3, 0.85, bout) * (1.0 - r / R * 0.6));
	// deux arcs : les yeux clos, et un sourire poli
	vec2 y = vec2(abs(p.x) - 0.125, p.y - 0.05);
	float oeil = smoothstep(0.022, 0.012, abs(length(y - vec2(0.0, 0.02)) - 0.062)) * step(y.y, 0.02);
	float bouche = smoothstep(0.02, 0.01, abs(length(p - vec2(0.0, 0.0)) - 0.17)) * step(p.y, -0.115);
	float trait = max(oeil, bouche);
	disque = mix(disque, vec3(0.32, 0.1, 0.02), trait);
	vec3 nuit = vec3(0.004, 0.004, 0.012) + vec3(1.3, 1.4, 1.7) * trait;
	disque = mix(disque, nuit, eclipse);
	float d = smoothstep(R, R - 0.012, r);
	// les rayons, deux couronnes découpées qui tournent en sens contraire
	float g = rayons(p, 12.0, TIME * 0.12, 0.37, 0.64 + 0.03 * sin(TIME * 2.0));
	float f = rayons(p, 12.0, -TIME * 0.12 + 0.5, 0.36, 0.50);
	vec3 cr = mix(vif * 1.2, vec3(0.9, 0.95, 1.2), eclipse);
	float ra = max(g, f) * (1.0 - d);
	float halo = exp(-max(r - R, 0.0) * 6.5) * smoothstep(1.0, 0.7, r) * 0.55;
	vec3 col = disque * d + cr * mix(0.72, 1.15, f) * ra;
	col = mix(col, vec3(2.0), coup * 0.6 * max(d, ra));
	float al = max(d, ra);
	ALBEDO = col * al + mix(c, vec3(0.7, 0.8, 1.2), eclipse) * halo * (1.0 - al);
	ALPHA = al;
}
