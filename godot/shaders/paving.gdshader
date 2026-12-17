shader_type spatial;
// Revêtements (trottoirs, bordures, caniveaux, place) projetés dans le monde, avec relief par parallaxe,
// dalles éventuelles (joints), salissures et variations de teinte pour casser la répétition.

uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_h : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_r : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float tex_scale = 0.5;         // répétitions par mètre
uniform float depth = 0.03;            // relief (m)
uniform float slab = 0.0;              // taille des dalles (m), 0 = pas de joints
uniform float dirt = 0.5;              // salissures
uniform float rot = 0.0;               // rotation de la texture (radians)

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	// projection : dessus -> xz, côtés -> plan vertical
	vec2 p = abs(wnrm.y) > 0.6 ? wpos.xz : (abs(wnrm.x) > abs(wnrm.z) ? wpos.zy : wpos.xy);
	mat2 R = mat2(vec2(cos(rot), sin(rot)), vec2(-sin(rot), cos(rot)));
	p = R * p;
	vec2 uv = p * tex_scale;
	if (abs(wnrm.y) > 0.6 && depth > 0.0) {
		vec3 vw = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		vec2 d2 = R * vw.xz;
		vec2 dir = d2 / max(vw.y, 0.25) * depth * tex_scale;
		float layer = 1.0;
		float h = texture(tex_h, uv).r;
		for (int i = 0; i < 10; i++) {
			if (h >= layer) break;
			layer -= 0.1;
			uv -= dir * 0.1;
			h = texture(tex_h, uv).r;
		}
	}
	vec3 col = texture(tex, uv).rgb * tint;
	vec3 nrm = texture(tex_n, uv).rgb;
	float rough = texture(tex_r, uv).r;
	// dalles : joints sombres en creux, teinte légèrement différente par dalle
	if (slab > 0.0 && abs(wnrm.y) > 0.6) {
		vec2 s = p / slab;
		vec2 f = fract(s);
		float j = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)) * slab;
		float joint = smoothstep(0.012, 0.002, j);
		col *= (0.92 + hash(floor(s)) * 0.14) * (1.0 - joint * 0.55);
		nrm = mix(nrm, vec3(0.5, 0.5, 0.6), joint);
		rough = mix(rough, 1.0, joint);
	}
	// variations et salissures (plus sombres dans les creux)
	float n1 = texture(noise_tex, wpos.xz * 0.03).r;
	float n2 = texture(noise_tex, wpos.xz * 0.21 + 0.4).r;
	float hh = texture(tex_h, uv).r;
	col *= 0.9 + n1 * 0.2;
	col = mix(col, col * vec3(0.72, 0.68, 0.6), smoothstep(0.5, 0.85, n2) * dirt * (1.2 - hh));
	ALBEDO = col;
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = 1.3;
	ROUGHNESS = rough;
	AO = mix(0.6, 1.0, hh);
	AO_LIGHT_AFFECT = 0.3;
}
