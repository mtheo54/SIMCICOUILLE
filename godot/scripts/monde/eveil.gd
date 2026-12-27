class_name Eveil
extends CanvasLayer
## Le tout premier matin. Du noir, des voix penchées sur nous ; c'est au joueur d'ouvrir les yeux (E ou A), et ils se referment.
## Puis le ciel, le fil d'or qui sort de la poitrine, le héros qui se relève, et la caméra qui découvre le pays.
## Une seule fois, au début d'une nouvelle partie (Partie.nouvelle), jamais à plusieurs ni en mode développeur.

const VOIX := ["« Ça respire ? »", "« Oui. Ça dort. »", "« Personne ne dort, ici. »"]
const FIN_MORT := 2.4                    # le corps à terre est la fin de ce mouvement ; on se relève en le remontant

var monde: Node
var _yeux: ShaderMaterial
var _ouvert := 0.0
var _flou := 1.0
var _noir := 1.0
var _mot := ""
var _touche := false
var _part := 0.0
var _d: Control
var _cam: Camera3D
var _fil: MeshInstance3D
var _t := 0.0
var _pov := true
var _lueur: OmniLight3D


static func a_jouer(m: Node) -> bool:
	return Partie.nouvelle and not Partie.dev and not Partie.en_visite and not Reseau.actif and not m.trame.vus.has("eveil")


func _init() -> void:
	layer = 9


func _ready() -> void:
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_yeux = ShaderMaterial.new()
	_yeux.shader = Shader.new()
	# deux paupières courbes, et la vue brouillée de quelqu'un qui n'a pas ouvert les yeux depuis longtemps
	_yeux.shader.code = """shader_type canvas_item;
uniform sampler2D ecran : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float ouvert = 0.0; uniform float flou = 1.0; uniform float noir = 1.0; uniform float t = 0.0;
void fragment() {
	vec2 c = SCREEN_UV - 0.5;
	vec2 double_ = vec2(0.012, 0.004) * flou * sin(t * 0.9);
	vec3 v = textureLod(ecran, SCREEN_UV + double_, flou * 4.5).rgb * 0.5 + textureLod(ecran, SCREEN_UV - double_, flou * 4.5).rgb * 0.5;
	float bord = 0.62 * ouvert * (1.0 - 1.15 * c.x * c.x);
	float dedans = smoothstep(0.0, 0.05 + 0.08 * flou, bord - abs(c.y + 0.03 * (1.0 - ouvert)));
	vec3 paupiere = vec3(0.05, 0.012, 0.012) * (1.0 - noir);
	v *= 1.0 + 0.7 * flou;
	v *= mix(1.0, 1.0 - 0.5 * smoothstep(0.3, 0.75, length(c)), clamp(flou * 2.0, 0.0, 1.0));
	COLOR = vec4(mix(paupiere, v, ouvert >= 1.2 ? 1.0 : dedans), 1.0);
}"""
	r.material = _yeux
	add_child(r)
	_d = Control.new()
	_d.set_anchors_preset(Control.PRESET_FULL_RECT)
	_d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_d.draw.connect(_dessiner)
	add_child(_d)


func _process(dt: float) -> void:
	_t += dt
	_part += dt * 34.0
	_yeux.set_shader_parameter("ouvert", _ouvert)
	_yeux.set_shader_parameter("flou", _flou)
	_yeux.set_shader_parameter("noir", _noir)
	_yeux.set_shader_parameter("t", _t)
	_d.queue_redraw()
	_tisser()


func _dire(t: String) -> void:
	_mot = t
	_part = 0.0


func _dessiner() -> void:
	var v := _d.get_viewport_rect().size
	if _mot != "":
		var f := ThemeOnirique.gras()
		var mot := _mot.substr(0, int(_part))
		var l := f.get_string_size(_mot, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
		var p := Vector2((v.x - l) * 0.5, v.y * 0.86)
		_d.draw_string_outline(f, p, mot, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, 12, Color(0, 0, 0, 0.75))
		_d.draw_string(f, p, mot, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(0.96, 0.94, 0.88))
	if _touche:
		var pas := int(_t * 7.0)
		var bat := 1.0 + 0.04 * sin(_t * 5.0)
		Decoupe.etiquette(_d, Vector2(v.x * 0.5 - 170.0, v.y * 0.72), "%s : OUVRE LES YEUX" % Touches.nom("agir"), int(46 * bat), Color(0.04, 0.04, 0.06), Color(1.0, 0.8, 0.16), 0.0, 63, pas, Color.TRANSPARENT, 1.0)


func _attendre(s: float) -> bool:              # faux : le monde a été quitté
	var t := 0.0
	monde.envers._passer = false
	while t < s and not (monde.envers._passer and t > 0.3):
		await get_tree().process_frame
		if not is_inside_tree():
			return false
		t += get_process_delta_time()
	return true


# ---------------------------------------------------------------- la scène

func jouer(m: Node) -> void:
	monde = m
	var h: Heros = m.heros
	var e: Envers = m.envers
	m.trame._occupe = true
	e.occupe = true
	m.combat.relacher()
	m.combat._invuln = 90.0
	h.velocity = Vector3.ZERO
	h.fige = true
	h.visible = false
	m.interface.visible = false
	m.interface.process_mode = Node.PROCESS_MODE_DISABLED
	h.global_position = _place(m, h.global_position)
	h.sans_lissage()
	h._cap = PI
	h.yaw_cam = 0.0
	h.pitch_cam = -0.12
	h.coucher(FIN_MORT)
	# le jour se lève avec lui
	var so: DirectionalLight3D = m._soleil
	var garde := [so.rotation, so.light_color, so.light_energy]
	so.rotation = Vector3(-0.16, garde[0].y, 0)
	so.light_color = Color(1.0, 0.7, 0.45)
	so.light_energy = 1.0
	_cam = Camera3D.new()
	add_child(_cam)
	_cam.fov = 62.0
	_cam.far = 3000.0
	_cam.make_current()
	_fil = MeshInstance3D.new()
	_fil.mesh = ImmediateMesh.new()
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = Color(2.2, 1.55, 0.35)
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	_fil.material_override = mt
	_fil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fil.custom_aabb = AABB(Vector3(-60, -20, -60), Vector3(120, 60, 120))
	m.add_child(_fil)
	_lueur = OmniLight3D.new()
	_lueur.light_color = Color(1.0, 0.75, 0.25)
	_lueur.light_energy = 0.0
	_lueur.omni_range = 5.0
	m.add_child(_lueur)
	await _scene(h, m, so, garde)
	_fil.queue_free()
	_lueur.queue_free()
	if not is_inside_tree() or not is_instance_valid(m):
		return
	so.rotation = garde[0]
	so.light_color = garde[1]
	so.light_energy = garde[2]
	h.lever()
	h.visible = true
	h.fige = false
	h.cam.make_current()
	m.interface.visible = true
	m.interface.process_mode = Node.PROCESS_MODE_INHERIT
	m.combat._invuln = 1.5
	e.occupe = false
	m.trame._occupe = false
	m.trame.vus["eveil"] = true
	m.combat.sauver()
	if not OS.has_environment("ONIRIQUE_ESSAI") and not Partie.dev and not Reseau.actif:
		var intro := IntroEveil.new()
		m.add_child(intro)
		intro.preparer(m)
		intro.demarrer(m, h.global_position)
	else:
		PremiersPas.lancer(m)
	queue_free()


## Un endroit dégagé de la place, où l'on puisse s'allonger de tout son long
func _place(m: Node, o: Vector3) -> Vector3:
	var esp: PhysicsDirectSpaceState3D = m.get_world_3d().direct_space_state
	for r in [0.0, 3.0, 6.0, 9.0, 12.0]:
		for k in 8:
			var p: Vector3 = o + Vector3(sin(k * TAU / 8.0), 0, cos(k * TAU / 8.0)) * r
			p.y = m.gen.hauteur(p.x, p.z)
			var q := PhysicsShapeQueryParameters3D.new()
			var b := BoxShape3D.new()
			b.size = Vector3(5.5, 1.6, 6.5)
			q.shape = b
			q.transform.origin = p + Vector3.UP * 1.3
			q.collision_mask = 1
			q.exclude = [m.heros.get_rid()]
			if esp.intersect_shape(q, 1).is_empty() and m.habitants.gens.values().all(func(g): return (g as Node3D).global_position.distance_to(p) > 4.0):
				return p + Vector3.UP * 0.05
	return o


func _poitrine() -> Vector3:
	var h: Heros = monde.heros
	return h.squelette.to_global(h.squelette.get_bone_global_pose(h.squelette.find_bone("torse")).origin) + h.squelette.global_basis * (h.squelette.get_bone_global_pose(h.squelette.find_bone("torse")).basis * Vector3(0, 0.02, 0.2))


## Le fil : il monte de la poitrine, hésite, et s'en va vers le village
func _tisser() -> void:
	if _fil == null or not is_instance_valid(_fil) or monde == null:
		return
	var im: ImmediateMesh = _fil.mesh
	im.clear_surfaces()
	var pousse := clampf((_t - 7.0) / 5.0, 0.0, 1.0) if not _pov else clampf(_flou * -1.6 + 1.2, 0.0, 1.0)
	if pousse <= 0.01:
		return
	var o := _poitrine()
	var c := get_viewport().get_camera_3d().global_position
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var prec := o
	for i in 90:
		var u := i / 89.0
		if u > pousse:
			break
		var p := o + Vector3(sin(u * 7.0 + _t * 0.5) * 0.7 * u, 1.5 * sin(minf(u * 2.4, 1.0) * PI * 0.5) - 0.5 * u + sin(u * 13.0 - _t * 1.2) * 0.13 * minf(u * 6.0, 1.0), -u * u * 34.0)
		var cote := ((p - prec) if i else Vector3.UP).cross(c - p).normalized() * (0.012 + 0.012 * u) * clampf(p.distance_to(c) * 0.6, 0.35, 4.0)
		im.surface_add_vertex(p + cote)
		im.surface_add_vertex(p - cote)
		prec = p
	im.surface_end()
	_lueur.global_position = o + Vector3.UP * 0.5
	_lueur.light_energy = pousse * (0.7 + 0.2 * sin(_t * 2.0))


func _scene(h: Heros, m: Node, so: DirectionalLight3D, garde: Array) -> void:
	var o := h.global_position
	# 1. dans le noir : des voix
	if not await _attendre(1.6): return
	for v in VOIX:
		_dire(v)
		Bruits.jouer(m, "murmure", o + Vector3.UP, randf_range(0.9, 1.2), -8.0)
		if not await _attendre(2.3): return
	_dire("")
	# 2. ouvrir les yeux : trois fois, et ils retombent les deux premières
	h.visible = false
	var tete := o + Vector3(0, 0.42, 1.3)
	for k in 3:
		_touche = true
		var x := 0.0
		m.envers._passer = false
		while not (m.envers._passer and x > 0.25) and x < 5.0:
			_viser(tete, k * 0.33)
			await get_tree().process_frame
			if not is_inside_tree(): return
			x += get_process_delta_time()
		_touche = false
		Bruits.jouer(m, "pas", o, 0.5, -10.0)
		_noir = 0.75 - 0.25 * k
		var haut: float = [0.3, 0.6, 1.25][k]
		var bas: float = [0.0, 0.1, 1.25][k]
		x = 0.0
		var dur: float = [1.5, 1.7, 2.4][k]
		while x < dur:
			var u := x / dur
			_ouvert = lerpf(haut, bas, smoothstep(0.45, 1.0, u)) * smoothstep(0.0, 0.3, u)
			_flou = lerpf([1.0, 0.8, 0.55][k], [0.85, 0.6, 0.12][k], u)
			_viser(tete, k * 0.33 + u * 0.33)
			await get_tree().process_frame
			if not is_inside_tree(): return
			x += get_process_delta_time()
	# 3. le ciel, et le fil qui monte de la poitrine
	_dire("Tu ne te souviens de rien. Même pas d'avoir fermé les yeux.")
	var y := 0.0
	m.envers._passer = false
	while y < 4.6 and not (m.envers._passer and y > 0.4):
		_flou = maxf(_flou - get_process_delta_time() * 0.06, 0.0)
		_viser(tete, 1.0 + y * 0.12)
		await get_tree().process_frame
		if not is_inside_tree(): return
		y += get_process_delta_time()
	# 4. de l'extérieur : il est couché sur les pavés, puis se relève
	_pov = false
	_t = 9.0
	_flou = 0.0
	_ouvert = 1.25
	h.visible = true
	var plans := [
		[3.6, Vector3(2.3, 0.5, 1.9), Vector3(1.9, 0.75, 1.5), Vector3(0, 0.35, 0.6), 62.0, "Un fil d'or sort de ta poitrine. Ça ne fait pas mal."],
		[4.4, Vector3(-1.7, 0.9, -2.7), Vector3(-1.3, 1.25, -2.9), Vector3(0, 0.95, 0.1), 50.0, "Il s'en va quelque part. Il t'attendait."],
		[5.2, Vector3(1.6, 1.5, 3.4), Vector3(3.6, 6.0, 9.5), Vector3(0, 1.7, -3.0), 60.0, {"nom": "Le pays qu'on rêve", "titre": "Premier acte", "couleur": Color(1.0, 0.8, 0.16)}]]
	for i in plans.size():
		var p: Array = plans[i]
		var carte: Entree = null
		if p[5] is Dictionary:
			_dire("")
			carte = Entree.montrer(self, p[5])
		else:
			_dire(p[5])
		_cam.fov = p[4]
		var x := 0.0
		m.envers._passer = false
		while x < p[0] and not (m.envers._passer and x > 0.35):
			var u: float = x / p[0]
			if i == 0:
				h.coucher(FIN_MORT, 0.0)
			elif i == 1:                         # il roule sur un genou, regarde ses mains, puis se lève
				h.coucher(lerpf(FIN_MORT, 1.0, smoothstep(0.0, 0.34, u)), smoothstep(0.12, 0.42, u), smoothstep(0.62, 0.95, u))
			else:
				h.lever()
			var jour := clampf((i + u) / 2.6, 0.0, 1.0)
			jour = smoothstep(0.0, 1.0, jour)
			so.rotation = Vector3(-0.16, garde[0].y, 0).lerp(garde[0], jour)
			so.light_color = Color(1.0, 0.7, 0.45).lerp(garde[1], jour)
			so.light_energy = lerpf(1.0, garde[2], jour)
			var c := _libre(m, o + Vector3.UP * 1.2, o + (p[1] as Vector3).lerp(p[2], smoothstep(0.0, 1.0, u)))
			_cam.global_position = c
			_cam.look_at(o + (p[3] as Vector3), Vector3.UP)
			await get_tree().process_frame
			if not is_inside_tree(): return
			x += get_process_delta_time()
		if carte:
			carte.fermer()
	_dire("")
	# 5. la caméra rejoint sa place derrière l'épaule
	h.lever()
	var de := _cam.global_transform
	var f0 := _cam.fov
	var x := 0.0
	while x < 0.9:
		var u := smoothstep(0.0, 1.0, x / 0.9)
		_cam.global_transform = de.interpolate_with(h.cam.global_transform, u)
		_cam.fov = lerpf(f0, h.cam.fov, u)
		await get_tree().process_frame
		if not is_inside_tree(): return
		x += get_process_delta_time()


## Couché sur le dos : le ciel, puis le regard descend vers la poitrine d'où monte le fil
func _viser(tete: Vector3, u: float) -> void:
	var leve := lerpf(1.35, 0.42, smoothstep(0.6, 1.5, u)) + sin(_t * 0.8) * 0.02
	_cam.global_position = tete + Vector3(0, sin(_t * 1.3) * 0.012, 0)
	_cam.basis = Basis.from_euler(Vector3(leve, sin(_t * 0.31) * 0.05, sin(_t * 0.43) * 0.05))


func _libre(m: Node, de: Vector3, a: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(de, a, 1, [m.heros.get_rid()])
	var t: Dictionary = m.get_world_3d().direct_space_state.intersect_ray(q)
	return a if t.is_empty() else (t.position as Vector3).lerp(de, 0.12)
