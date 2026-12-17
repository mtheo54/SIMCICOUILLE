shader_type sky;
// Ciel physique : diffusion de Rayleigh (bleu) et de Mie (halo autour du soleil), d'après le PhysicalSkyMaterial
// de Godot (MIT) ; nuages en deux couches (cumulus éclairés par le soleil, voile de cirrus), étoiles la nuit.

uniform float rayleigh = 2.0;
uniform vec3 rayleigh_color : source_color = vec3(0.26, 0.41, 0.58);
uniform float mie = 0.005;
uniform float mie_eccentricity = 0.8;
uniform vec3 mie_color : source_color = vec3(0.69, 0.729, 0.812);
uniform float turbidity = 8.0;
uniform vec3 ground_color : source_color = vec3(0.12, 0.11, 0.1);
uniform float exposure = 0.55;
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.42;
uniform float cloud_speed = 0.003;
uniform float night : hint_range(0.0, 1.0) = 0.0;

const vec3 UP = vec3(0.0, 1.0, 0.0);

// hachage sans sinus (Dave Hoskins) : le sinus perd sa précision sur les grandes coordonnées et dessine des facettes
float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p, int oct) {
	float s = 0.0, a = 0.5;
	for (int i = 0; i < 7; i++) {
		if (i >= oct) break;
		s += a * noise(p);
		p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return s;
}
float hg(float c, float g) {
	return 0.0795774715 * (1.0 - g * g) / pow(1.0 + g * g - 2.0 * g * c, 1.5);
}

vec3 atmosphere(vec3 d, vec3 sun_dir, float sun_e) {
	float zenith_angle = clamp(dot(UP, sun_dir), -1.0, 1.0);
	float sun_energy = max(0.0, 1.0 - exp(-((PI * 0.5) - acos(zenith_angle)))) * sun_e;
	float sun_fade = 1.0 - clamp(1.0 - exp(sun_dir.y), 0.0, 1.0);
	vec3 rb = (rayleigh - (1.0 - sun_fade)) * rayleigh_color * 0.0001;
	vec3 mb = turbidity * mie * mie_color * 0.000434;
	float zenith = acos(max(0.0, dot(UP, d)));
	float om = 1.0 / (cos(zenith) + 0.15 * pow(93.885 - degrees(zenith), -1.253));
	vec3 ext = exp(-(rb * 8.4e3 * om + mb * 1.25e3 * om));
	float ct = dot(d, sun_dir);
	vec3 brt = rb * (3.0 / (16.0 * PI)) * (1.0 + pow(ct * 0.5 + 0.5, 2.0));
	vec3 bmt = mb * hg(ct, mie_eccentricity);
	vec3 lin = pow(sun_energy * ((brt + bmt) / (rb + mb)) * (1.0 - ext), vec3(1.5));
	lin *= mix(vec3(1.0), pow(sun_energy * ((brt + bmt) / (rb + mb)) * ext, vec3(0.5)), clamp(pow(1.0 - zenith_angle, 5.0), 0.0, 1.0));
	lin *= mix(ground_color, vec3(1.0), smoothstep(-0.1, 0.1, d.y));
	float disk = smoothstep(cos(0.0095), cos(0.0065), ct);
	vec3 col = lin + sun_energy * ext * disk * 4.0;
	return pow(col, vec3(1.0 / (1.2 + 1.2 * sun_fade)));
}

void sky() {
	vec3 d = EYEDIR;
	vec3 sun_dir = normalize(LIGHT0_DIRECTION);
	float se = LIGHT0_ENERGY * 18.0;
	vec3 col = atmosphere(d, sun_dir, se) * exposure;
	if (d.y > 0.0) {
		float ct = dot(d, sun_dir);
		float h = d.y + 0.06;
		vec2 wind = vec2(TIME * cloud_speed, TIME * cloud_speed * 0.35);
		// cirrus : voile fin et étiré, très haut
		vec2 uvc = d.xz / h * 0.35 + wind * 2.0;
		float ci = fbm(uvc * vec2(1.0, 4.0), 5);
		ci = smoothstep(0.5, 0.85, ci) * 0.35;
		col = mix(col, vec3(1.0) * exposure * 2.2 * (0.8 + 0.4 * hg(ct, 0.6)), ci * smoothstep(0.0, 0.25, d.y));
		// cumulus : densité + éclairage par une seconde lecture décalée vers le soleil
		vec2 uv = d.xz / h * 0.8 + wind;
		float n = fbm(uv * 1.3, 7);
		float cov = 0.62 - cloud_cover * 0.32;
		float c = smoothstep(cov, cov + 0.22, n);
		float n2 = fbm(uv * 1.3 + sun_dir.xz * 0.09, 6);
		float shadow = clamp((n2 - n) * 4.0 + 0.55, 0.0, 1.0);
		vec3 sun_lit = vec3(1.0, 0.97, 0.92) * exposure * 2.6;
		vec3 base = atmosphere(normalize(vec3(d.x, 0.15, d.z)), sun_dir, se) * exposure * 0.9;
		vec3 cc = mix(sun_lit, base, shadow * 0.75);
		cc += sun_lit * hg(ct, 0.75) * 0.6 * (1.0 - c);     // bords lumineux face au soleil
		float fade = smoothstep(0.0, 0.12, d.y);
		col = mix(col, cc * (1.0 - night * 0.85), c * fade * 0.95);
	}
	if (night > 0.01 && d.y > 0.0) {
		vec2 sp = d.xz / (d.y + 0.3) * 160.0;
		col += vec3(step(0.997, hash(floor(sp)))) * night * smoothstep(0.0, 0.3, d.y);
	}
	COLOR = col;
}
