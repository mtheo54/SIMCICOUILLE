shader_type canvas_item;
// On entre dans un nuage : il se referme carré par carré.
uniform float k = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 c = floor(UV * vec2(48.0, 27.0));
	float x = h(c) * 0.6 + h(floor(c / 4.0)) * 0.4;
	COLOR = vec4(mix(vec3(1.0, 0.93, 0.85), vec3(1.0, 0.83, 0.74), step(0.5, h(c + 9.0)) * 0.35 * (1.0 - smoothstep(0.7, 1.0, k))), step(x, k * 1.02 - 0.01));
}
