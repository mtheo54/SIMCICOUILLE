shader_type spatial;
// Tours suspendues autour des circuits de skate : façade sombre, fenêtres par étages, arêtes et bandeaux de néon.
// INSTANCE_CUSTOM : largeur, hauteur, profondeur (m), graine ; COLOR : couleur du néon
varying vec3 p;
varying vec3 nl;
varying flat vec4 dim;
varying flat vec3 neon;

float h2(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	dim = INSTANCE_CUSTOM;
	neon = COLOR.rgb;
	p = VERTEX;
	nl = NORMAL;
}

void fragment() {
	vec3 q = (p + 0.5) * dim.xyz;
	bool cote = abs(nl.y) < 0.5;
	float u = abs(nl.x) > 0.5 ? q.z : q.x;
	float l = abs(nl.x) > 0.5 ? dim.z : dim.x;
	vec3 lum = vec3(0.0);
	if (cote) {
		vec2 g = vec2(u / 2.6, q.y / 3.6);
		vec2 c = floor(g);
		vec2 f = fract(g);
		vec2 w = fwidth(g);
		float net = clamp(1.4 - max(w.x, w.y) * 1.6, 0.0, 1.0);
		float vitre = smoothstep(0.1, 0.1 + w.x + 0.02, f.x) * smoothstep(0.92, 0.92 - w.x - 0.02, f.x) * smoothstep(0.28, 0.28 + w.y + 0.02, f.y) * smoothstep(0.86, 0.86 - w.y - 0.02, f.y);
		float a = h2(c + dim.w * 91.0);
		float allume = step(0.56, a) * (0.35 + 0.65 * h2(c.yx + dim.w * 17.0));
		vec3 teinte = mix(mix(neon, vec3(0.55, 0.75, 1.0), 0.45), vec3(1.0, 0.72, 0.95), step(0.9, a));
		lum += teinte * mix(0.13, vitre * allume, net) * 1.15;
		float ar = min(u, l - u);
		float e = fwidth(u);
		lum += neon * smoothstep(0.42 + e, 0.2, ar) * 5.0;
		float b = abs(fract(q.y / 25.2 + dim.w) - 0.5) * 25.2;
		lum += neon * smoothstep(0.34 + fwidth(q.y), 0.16, b) * 3.4;
	} else {
		float ar = min(min(q.x, dim.x - q.x), min(q.z, dim.z - q.z));
		lum += neon * (smoothstep(0.7, 0.3, ar) * 4.0 + (nl.y < 0.0 ? 0.22 : 0.02));
	}
	ALBEDO = vec3(0.022, 0.02, 0.055);
	METALLIC = 0.5;
	ROUGHNESS = 0.35;
	EMISSION = lum;
}
