shader_type spatial;
render_mode fog_disabled;
#include "res://shaders/cite/commun.gdshaderinc"
// L'œil de Monsieur Lune : globe jauni, mouillé, injecté de noir ; un iris presque blanc et une pupille minuscule. Il regarde vers +Z.
uniform float dilate = 0.0;                // -1 tête d'épingle, 1 il t'a vu
uniform float rage = 0.0;
uniform float charge = 0.0;                // il va tirer
uniform float ferme = 0.0;                 // 1 : peau tirée par-dessus, il dort
uniform float eclat = 0.9;
varying vec3 po0;
void vertex() { po0 = VERTEX; }
void fragment() {
	vec3 po = normalize(po0);
	float a = acos(clamp(po.z, -1.0, 1.0));
	vec2 p = normalize(po.xy + 1e-5) * a;
	float t = atan(p.y, p.x);
	float iris = 0.36;
	vec3 blanc = mix(vec3(0.62, 0.58, 0.44), vec3(0.4, 0.3, 0.2), smoothstep(0.7, 1.3, a)) * (0.7 + 0.4 * nuage(po.xy * 7.0));
	float v = 1.0;
	for (int k = 0; k < 3; k++) {
		float fk = float(k);
		float w = t * (3.0 + fk * 4.0) + (bruit(vec2(a * 9.0 + fk * 7.0, t * 2.0)) - 0.5) * 3.0;
		v = min(v, abs(fract(w) - 0.5) * (0.5 + a));
	}
	float vei = smoothstep(0.075, 0.015, v) * smoothstep(iris + 0.06, 1.05, a);
	blanc = mix(blanc, mix(vec3(0.16, 0.01, 0.02), vec3(0.4, 0.0, 0.0), rage), vei * 0.92);
	float fib = bruit(vec2(t * 26.0, a * 6.0)) * 0.6 + bruit(vec2(t * 70.0, a * 12.0)) * 0.4;
	vec3 pale = mix(vec3(0.75, 0.78, 0.7), vec3(0.6, 0.012, 0.008), rage) * (0.35 + 0.9 * fib);
	pale *= 1.0 - 0.95 * smoothstep(iris - 0.1, iris, a);
	float r = max(0.07 + 0.055 * dilate, 0.022);
	float bord = r * (1.0 + 0.16 * sin(t * 5.0 + 1.0) * sin(t * 3.0));
	float pup = smoothstep(bord + 0.012, bord - 0.006, a);
	float di = smoothstep(iris + 0.02, iris - 0.02, a);
	blanc *= mix(1.0, 0.6, rage);
	vec3 c = mix(blanc, pale, di);
	c = mix(c, vec3(0.0), pup);
	// il dort : une peau fine, veinée, tirée sur le globe, avec une fente
	vec3 peau = vec3(0.2, 0.19, 0.19) * (0.6 + 0.6 * nuage(po.xy * 9.0)) * (1.0 - 0.85 * smoothstep(0.05, 0.0, abs(po.y + 0.25 + po.x * po.x * 0.3)));
	float ou = 1.0 - ferme;
	float vu = smoothstep(ou * 1.15 + 0.02, ou * 1.15 - 0.02, abs(po.y + 0.12) + (1.0 - ou) * po.x * po.x * 0.5) * step(0.01, ou);
	c = mix(peau * 0.6, c, vu);
	di *= vu;
	pup *= vu;
	ALBEDO = c * 0.4;
	ROUGHNESS = mix(0.8, 0.04, vu);
	SPECULAR = mix(0.2, 0.9, vu);
	CLEARCOAT = vu;
	float omb = (0.25 + 0.75 * smoothstep(0.9, -0.1, po.y)) * (0.3 + 0.7 * smoothstep(1.5, 0.5, a));
	EMISSION = c * (0.42 + 1.5 * di) * omb * mix(0.35, 1.0, vu * (0.5 + 0.5 * eclat) + 0.3) + mix(vec3(0.85, 0.95, 1.0), vec3(1.0, 0.12, 0.06), rage) * charge * (1.6 * di + pup * 14.0);
}
