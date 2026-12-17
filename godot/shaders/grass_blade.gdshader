shader_type spatial;
render_mode cull_disabled, skip_vertex_transform;
// Brins d'herbe : se courbent avec le vent, sombres au pied et clairs au bout, chaque brin a sa teinte
// (quelques brins secs, quelques fleurs), reflet satiné, lumière qui traverse le brin (contre-jour).
// UV.y = 0 au pied, 1 au bout ; UV2.x = hasard du brin. COLOR = couleur du sol (particule), COLOR.a = hasard de la touffe.

uniform vec2 wind_direction = vec2(1.0, 0.6);
varying float tip;
varying vec2 rnd;
varying float blade;
varying float dist;

void vertex() {
	tip = UV.y;
	rnd = INSTANCE_CUSTOM.rg;
	blade = fract(UV2.x + COLOR.a * 7.13);
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float scale = pow(INSTANCE_CUSTOM.a * INSTANCE_CUSTOM.a, 0.707);
	float force = INSTANCE_CUSTOM.b * tip * tip * scale;
	force = pow(max(force, 0.0), 0.75);
	vec2 dir = normalize(wind_direction);
	float wobble = sin(TIME * 2.2 * (1.0 + rnd.x + rnd.y) + w.x * 0.3 + blade * 6.0) * 0.18 * (1.0 - INSTANCE_CUSTOM.b);
	w.xz -= (vec2(-dir.y, dir.x) * wobble + dir) * force * 0.6;
	w.y -= INSTANCE_CUSTOM.b * force * tip * 0.35;
	dist = length(w - CAMERA_POSITION_WORLD);
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
	// au loin, la normale se rapproche de celle du sol : la prairie se fond dans le terrain
	vec3 n = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	n = normalize(mix(n, vec3(0.0, 1.0, 0.0), clamp(0.25 + dist / 60.0, 0.0, 0.85)));
	NORMAL = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
}

void fragment() {
	vec3 ground = COLOR.rgb;
	// teinte du brin : plus ou moins vert, plus ou moins jaune
	vec3 c = ground * mix(0.8, 1.25, blade);
	c = mix(c, c * vec3(1.15, 1.05, 0.7), smoothstep(0.6, 1.0, rnd.y) * 0.5);
	// pied sombre (ombre de la touffe), bout plus clair et un peu plus jaune
	c *= mix(0.35, 1.0, smoothstep(0.0, 0.7, tip));
	c = mix(c, c * vec3(1.25, 1.2, 0.85), smoothstep(0.75, 1.0, tip) * 0.6);
	// brins secs
	float dry = step(0.93, blade);
	c = mix(c, vec3(0.32, 0.27, 0.14) * mix(0.6, 1.0, tip), dry * 0.85);
	// rares fleurs au bout des brins (blanches, jaunes, mauves)
	float flower = step(0.985, fract(blade * 13.7 + rnd.x)) * smoothstep(0.88, 0.95, tip) * step(dist, 30.0);
	vec3 fc = blade < 0.33 ? vec3(0.9, 0.88, 0.8) : (blade < 0.66 ? vec3(0.95, 0.75, 0.15) : vec3(0.55, 0.4, 0.8));
	c = mix(c, fc, flower);
	ALBEDO = c;
	ROUGHNESS = mix(0.5, 0.75, dry);
	SPECULAR = 0.35;
	BACKLIGHT = c * vec3(0.6, 0.75, 0.35) * (1.0 - flower);
	AO = mix(0.3, 1.0, smoothstep(0.0, 0.6, tip));
	AO_LIGHT_AFFECT = 0.5;
}
