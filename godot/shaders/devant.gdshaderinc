// Ce qui se trouve entre la caméra et le héros devient une trame de points à travers laquelle on le voit.
// Le héros est donné par scripts/monde/heros.gd (_camera). Seulement pour la caméra du jeu : ni les ombres ni les portraits.
global uniform vec4 heros_vue;        // milieu du corps, et force de l'effet (0 : aucun)
global uniform vec3 heros_haut;       // sa verticale
global uniform vec3 heros_camera;     // où est la caméra

bool devant_heros(vec4 frag, vec3 v, mat4 inv_vue, mat4 vue, vec2 ecran, vec3 cam) {
	if (heros_vue.w <= 0.0 || distance(cam, heros_camera) > 0.6) return false;
	vec3 h = (vue * vec4(heros_vue.xyz, 1.0)).xyz;
	float loin = length(h);
	vec3 axe = h / loin;
	float prof = dot(v, axe);
	if (prof > loin - 0.55) return false;
	// le sol devant ses pieds reste plein
	vec3 w = (inv_vue * vec4(v, 1.0)).xyz;
	if (dot(w - heros_vue.xyz, heros_haut) < -0.7) return false;
	vec2 e = (v * (loin / max(prof, 0.05)) - h).xy;
	float k = (1.0 - smoothstep(0.7, 1.75, length(e * vec2(1.0, 0.72)))) * smoothstep(0.55, 1.1, loin - prof) * heros_vue.w;
	if (k <= 0.0) return false;
	// points en quinconce, de plus en plus fins vers le héros
	float pas_ = max(ecran.y / 170.0, 4.0);
	vec2 q = frag.xy / pas_;
	q.x += 0.5 * mod(floor(q.y), 2.0);
	return length(fract(q) - 0.5) > mix(0.74, 0.2, k);
}
#define DEVANT if (devant_heros(FRAGCOORD, VERTEX, INV_VIEW_MATRIX, VIEW_MATRIX, VIEWPORT_SIZE, CAMERA_POSITION_WORLD)) discard;
