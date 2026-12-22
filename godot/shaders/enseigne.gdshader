shader_type spatial;
render_mode unshaded, cull_disabled;
// Enseignes en MultiMesh : INSTANCE_CUSTOM = (case de la planche 8 × 4, graine de clignotement, 1 si tête en bas, réserve)
uniform sampler2D planche : source_color, filter_linear_mipmap_anisotropic;
varying flat vec4 info;

void vertex() { info = INSTANCE_CUSTOM; }

void fragment() {
	vec2 uv = UV;
	if (!FRONT_FACING) { uv.x = 1.0 - uv.x; }
	if (info.z > 0.5) { uv = 1.0 - uv; }
	float n = floor(info.x + 0.5);
	vec2 c = vec2(mod(n, 8.0), floor(n / 8.0));
	vec3 t = texture(planche, (c + clamp(uv, 0.006, 0.994)) / vec2(8.0, 4.0)).rgb;
	// quelques enseignes fatiguées clignotent ; un reflet passe de temps en temps
	float k = info.y > 0.86 ? step(0.25, fract(sin(floor(TIME * 11.0) + info.y * 77.0) * 43.7)) * 0.75 + 0.25 : 1.0;
	float reflet = smoothstep(0.06, 0.0, abs(fract(TIME * 0.12 + info.y * 5.0) * 4.0 - uv.y - uv.x * 0.3));
	ALBEDO = t * t * (1.45 * k) + t * 0.12 + reflet * 0.16;
}
