shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;
// Eau : couleur selon la profondeur réelle, réfraction légère, vaguelettes animées, écume sur les berges.

uniform vec3 shallow : source_color = vec3(0.22, 0.48, 0.46);
uniform vec3 deep : source_color = vec3(0.03, 0.13, 0.17);
uniform float depth_range = 6.0;
uniform vec2 flow = vec2(0.0, 0.0);
uniform sampler2D normal_a : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_b : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_linear_mipmap;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = world_pos.xz;
	vec3 n1 = texture(normal_a, uv * 0.035 + TIME * (vec2(0.012, 0.008) + flow)).rgb;
	vec3 n2 = texture(normal_b, uv * 0.07 - TIME * (vec2(0.009, -0.011) - flow * 1.5)).rgb;
	vec3 n = normalize(mix(n1, n2, 0.5) * 2.0 - 1.0);
	NORMAL_MAP = n * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.22;

	// profondeur de l'eau à ce pixel
	float zd = texture(depth_tex, SCREEN_UV).r;
	vec4 wp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, zd, 1.0);
	wp.xyz /= wp.w;
	float water_depth = clamp(VERTEX.z - wp.z, 0.0, 100.0);
	float t = clamp(water_depth / depth_range, 0.0, 1.0);

	vec2 ruv = SCREEN_UV + n.xz * 0.02 * t;
	vec3 under = texture(screen_tex, ruv).rgb;
	vec3 tint = mix(shallow, deep, t);
	vec3 col = mix(under * mix(vec3(1.0), tint * 2.2, 0.7), tint, smoothstep(0.0, 0.8, t));
	float foam = (1.0 - smoothstep(0.0, 0.18, water_depth)) * 0.12;
	ALBEDO = col + foam;
	ROUGHNESS = 0.06;
	METALLIC = 0.0;
	SPECULAR = 0.35;
	ALPHA = clamp(0.55 + t * 0.6, 0.0, 1.0);
}
