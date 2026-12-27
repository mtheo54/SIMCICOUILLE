class_name Plaque
extends Node3D
## La plaque : un grand disque de pierre au milieu de la ville, avec un levier plus haut que le héros. Tant que le chapitre 1 n'est pas
## fini, le levier est rouillé et ne dit rien de plus. Ensuite on le tire : la plaque s'arrache du sol et monte petit à petit jusqu'au
## palais du ciel, en une scène toute prête qui se passe d'un bouton. Les nuages se referment, et cachent le chargement.
## Il y en a une au village et une dans la ville du dessous. Les prétendants battus, elle mène droit à l'Olympia.

const R := 4.4
const HAUT := 0.28
const OR := Color(1.0, 0.82, 0.38)
const DUREE := 11.6

static var nuage: CanvasLayer = null

var monde: Monde
var bas := false                          # celle de la ville du dessous
var _disque: Node3D
var _levier: Node3D
var _lueur: Array[StandardMaterial3D] = []
var _t := 0.0


func preparer(m: Monde, en_bas: bool) -> void:
	monde = m
	bas = en_bas
	_disque = disque()
	add_child(_disque)
	_levier = levier(_disque, Vector3(2.9, HAUT, -1.4))
	_lueur = _disque.get_meta("lueur")


## Le disque seul (le palais en pose un aussi, à l'arrivée)
static func disque() -> Node3D:
	var n := Node3D.new()
	var t := Ruines.Tas.new()
	var clair := Ruines.mat(Color(0.78, 0.73, 0.66))
	var fonce := Ruines.mat(Color(0.5, 0.45, 0.48))
	var or_ := Ruines.mat(Ruines.OR)
	t.tour(fonce, Vector3(0, -0.9, 0), R * 0.55, R * 1.0, 0.95, 16)
	t.tour(or_, Vector3(0, 0.02, 0), R * 1.02, R * 1.0, HAUT - 0.06, 16)
	for a in 3:                               # trois couronnes de dalles, jamais tout à fait jointes
		var r0: float = [0.0, 1.5, 2.9][a]
		var r1: float = [1.4, 2.8, R - 0.12][a]
		var m: int = [6, 10, 16][a]
		for k in m:
			var g0 := (k + 0.05) * TAU / m
			var g1 := (k + 0.95) * TAU / m
			var b := PackedVector3Array([Vector3(cos(g0) * r0, 0.1, sin(g0) * r0), Vector3(cos(g1) * r0, 0.1, sin(g1) * r0), Vector3(cos(g1) * r1, 0.1, sin(g1) * r1), Vector3(cos(g0) * r1, 0.1, sin(g0) * r1)])
			var h := PackedVector3Array()
			for p in b:
				h.append(Vector3(p.x, HAUT - 0.02 * ((k * 7 + a) % 3), p.z))
			t.prisme(clair if (k * 5 + a) % 4 else fonce, b, h)
	for k in 4:                               # quatre bornes, dont une cassée
		var g := (k + 0.5) * TAU / 4.0
		var p := Vector3(cos(g), 0, sin(g)) * (R - 0.45)
		t.bloc(fonce, p + Vector3.UP * 0.5, Vector3(0.62, 0.9, 0.62))
		if k != 1:
			t.tour(or_, p + Vector3.UP * 0.95, 0.3, 0.38, 0.22, 6)
			t.tour(clair, p + Vector3.UP * 1.17, 0.26, 0.05, 0.55, 5)
	var mi := t.rendre()
	n.add_child(mi)
	Toon.appliquer(n, 0.02, false, true, 0.09)
	var lueur: Array[StandardMaterial3D] = []
	for a in 2:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.32, 0.27, 0.26)
		lueur.append(m)
		var tr := Ruines.Tas.new()
		var c := 24 if a == 0 else 12
		for k in c:                           # des signes en carrés, posés dans les joints
			var g := k * TAU / c
			var r := 2.85 if a == 0 else 1.45
			if (k * 5) % 7 != 0:
				tr.bloc(m, Vector3(cos(g) * r, HAUT + 0.01, sin(g) * r), Vector3(0.14, 0.05, 0.3 + 0.18 * (k % 3)), Basis(Vector3.UP, -g + PI * 0.25 * (k % 2)), 1.0)
		var x := tr.rendre()
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(x)
	n.set_meta("lueur", lueur)
	var s := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var c := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for k in 20:                              # le bord en pente : on y monte sans sauter
		var g := k * TAU / 20.0
		pts.append(Vector3(cos(g) * (R + 0.5), -0.15, sin(g) * (R + 0.5)))
		pts.append(Vector3(cos(g) * R, HAUT, sin(g) * R))
	c.points = pts
	f.shape = c
	s.add_child(f)
	n.add_child(s)
	return n


## Le grand levier : un socle à engrenages, une tige plus haute que le héros, une boule rouge
static func levier(parent: Node3D, p: Vector3) -> Node3D:
	var t := Ruines.Tas.new()
	var fer := Ruines.mat(Color(0.27, 0.27, 0.36))
	var or_ := Ruines.mat(Ruines.OR)
	for x: float in [-1.0, 1.0]:
		t.bloc(fer, Vector3(0.42 * x, 0.55, 0), Vector3(0.24, 1.1, 1.5), Basis.IDENTITY, 0.8)
		t.tour(or_, Vector3(0.56 * x, 0.85, 0), 0.42, 0.42, 0.12 * x, 10, Basis(Vector3.BACK, -PI * 0.5))
		for k in 8:
			var g := k * TAU / 8.0
			t.bloc(or_, Vector3(0.62 * x, 0.85 + sin(g) * 0.45, cos(g) * 0.45), Vector3(0.12, 0.17, 0.17), Basis(Vector3.RIGHT, -g), 1.0)
	t.bloc(fer, Vector3(0, 0.14, 0), Vector3(1.4, 0.28, 1.9))
	var socle := Node3D.new()
	socle.add_child(t.rendre())
	Toon.appliquer(socle, 0.02, false, true, 0.09)
	parent.add_child(socle)
	socle.position = p
	var b := Ruines.Tas.new()
	b.tour(Ruines.mat(Color(0.6, 0.58, 0.62)), Vector3(0, -0.2, 0), 0.13, 0.1, 2.9, 7)
	b.tour(or_, Vector3(0, 0.5, 0), 0.2, 0.2, 0.2, 7)
	b.tour(or_, Vector3(0, 2.3, 0), 0.2, 0.16, 0.18, 7)
	var rouge := Ruines.mat(Color(0.88, 0.13, 0.12))
	for e in 4:                               # la boule, à facettes
		var a0 := -PI * 0.5 + e * PI * 0.25
		var a1 := a0 + PI * 0.25
		b.tour(rouge, Vector3(0, 2.95 + sin(a0) * 0.42, 0), maxf(cos(a0) * 0.42, 0.01), maxf(cos(a1) * 0.42, 0.01), (sin(a1) - sin(a0)) * 0.42, 8)
	var n := Node3D.new()
	n.add_child(b.rendre())
	Toon.appliquer(n, 0.02, false, true, 0.09)
	socle.add_child(n)
	n.position.y = 0.85
	n.rotation.x = 0.62
	var s := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.3, 1.6, 1.8)
	f.shape = bx
	f.position.y = 0.8
	s.add_child(f)
	socle.add_child(s)
	return n


## Le chapitre 2 est ouvert : elle obéit
func eveillee() -> bool:
	return monde.trame.jour or Partie.dev


func pres() -> bool:
	return visible and not Arene.dedans and global_position.distance_to(monde.heros.global_position) < R + 1.6


func destination() -> String:
	return "palais" if monde.combat.pretendants < 3 and monde.combat.olympia >= 10 else "olympia"


func invite() -> String:
	if not pres():
		return ""
	if not eveillee():
		return "UN LEVIER ROUILLÉ. IL NE BOUGE PAS"
	if Reseau.actif:
		return "LA PLAQUE NE PORTE QU'UNE PERSONNE : PAS EN LIGNE"
	return "%s : TIRER LE LEVIER" % Touches.nom("agir")


func agir() -> bool:
	if not pres() or monde.envers.occupe or monde.heros.fige:
		return false
	if not eveillee() or Reseau.actif:
		Bruits.jouer(monde.heros, "metal", global_position, 0.6, -2.0)
		var tw := create_tween()
		tw.tween_property(_levier, "rotation:x", 0.55, 0.08)
		tw.tween_property(_levier, "rotation:x", 0.62, 0.2)
		return true
	monter()
	return true


func _process(dt: float) -> void:
	_t += dt
	visible = monde.en_bas == bas and (not bas or monde.trame.jour)
	if not visible or monde.envers.occupe:
		return
	var k := (0.55 + 0.45 * sin(_t * 2.0)) if eveillee() else 0.0
	_eclairer(_lueur, k)


static func _eclairer(l: Array[StandardMaterial3D], k: float) -> void:
	l[0].albedo_color = Color(0.32, 0.27, 0.26).lerp(Color(1.0, 0.8, 0.3), k)
	l[1].albedo_color = Color(0.32, 0.27, 0.26).lerp(Color(0.45, 0.9, 1.0), k)


## Les nuages se referment (k de 0 à 1)
static func couvrir(parent: Node, k: float) -> void:
	if nuage == null:
		nuage = CanvasLayer.new()
		nuage.layer = 18
		var r := ColorRect.new()
		r.name = "r"
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/nuage_pixel.gdshader")
		r.material = m
		nuage.add_child(r)
		parent.get_tree().root.add_child(nuage)
	((nuage.get_node("r") as ColorRect).material as ShaderMaterial).set_shader_parameter("k", k)


static func dissiper() -> void:
	var n := nuage
	nuage = null
	if not is_instance_valid(n):
		return
	var m := (n.get_node("r") as ColorRect).material as ShaderMaterial
	var tw := n.create_tween()
	tw.tween_method(func(x: float) -> void: m.set_shader_parameter("k", x), 1.0, 0.0, 1.3)
	tw.tween_callback(n.queue_free)


func _exit_tree() -> void:
	if is_instance_valid(nuage) and not Arene.dedans:
		nuage.queue_free()
		nuage = null


# ---------------------------------------------------------------- la montée

func monter() -> void:
	var e: Envers = monde.envers
	var h := monde.heros
	e.occupe = true
	e._passer = false
	monde.interface.invite = ""
	monde.combat.relacher()
	if h.skate.sur:
		h.skate.descendre()
	h.arreter_tout()
	h.fige = true
	monde.interface.visible = false
	var sol := h.global_position
	var base := _disque.position
	var o := global_position
	var cam := Camera3D.new()
	monde.add_child(cam)
	cam.far = 3200.0
	cam.fov = 58.0
	cam.make_current()
	h._cap = PI
	var debris := _debris()
	var clac := false
	var part := false
	var t := 0.0
	while t < DUREE and is_inside_tree():
		if e._passer and t > 0.4:
			t = maxf(t, DUREE - 0.9)          # on passe : droit dans les nuages
			e._passer = false
		var y := 0.0
		if t > 2.3:
			y = 215.0 * pow((t - 2.3) / (DUREE - 2.3), 2.1)
		var secoue := (sin(t * 71.0) * 0.05 if t > 1.35 and t < 3.4 else 0.0)
		_disque.position = base + Vector3(secoue, y, 0)
		var pied := o + Vector3(0.9, HAUT + 0.02 + y, -0.5)
		h.global_position = sol.lerp(pied, smoothstep(0.0, 0.7, t)) if t < 0.7 else pied
		_levier.rotation.x = lerpf(0.62, -0.75, ease(clampf((t - 0.9) / 0.35, 0.0, 1.0), 3.0)) + (sin((t - 1.25) * 40.0) * 0.06 * exp(-(t - 1.25) * 6.0) if t > 1.25 else 0.0)
		if t > 1.25 and not clac:
			clac = true
			Bruits.jouer(h, "metal", pied, 0.5, 8.0)
			Bruits.jouer(h, "craque", pied, 0.6, 6.0)
			monde.ecran.secousse(0.9)
			debris.emitting = true
		if t > 2.3 and not part:
			part = true
			Bruits.jouer(h, "charge", pied, 0.5, 6.0)
			Vfx.onde(monde, o + Vector3.UP * 0.4, OR, 16.0, 0.8)
		_eclairer(_lueur, clampf((t - 1.2) * 2.0, 0.0, 1.0))
		# trois plans : le levier, la plaque vue d'en bas, puis on la suit et la ville rapetisse
		if t < 1.75:
			cam.global_position = o + Vector3(-1.6 + t * 0.35, 2.0, 3.6 - t * 0.5)
			cam.look_at(o + Vector3(2.4, 1.9, -1.4))
		elif t < 4.3:
			cam.global_position = o + Vector3(-7.5, 0.9, 8.5) + Vector3(0.6, 0.2, -0.4) * (t - 1.75)
			cam.look_at(o + Vector3(0, 1.6 + y, 0))
		else:
			var u := (t - 4.3) / (DUREE - 4.3)
			var g := 0.5 + u * 1.5
			cam.global_position = o + Vector3(sin(g) * 9.0, y + lerpf(6.5, 1.2, smoothstep(0.45, 0.95, u)), cos(g) * 9.0)
			cam.look_at(o + Vector3(0, y + lerpf(0.4, 5.0, smoothstep(0.5, 1.0, u)), 0))
		if t > DUREE - 1.6:
			couvrir(self, clampf((t - DUREE + 1.6) / 1.4, 0.0, 1.0))
		await get_tree().process_frame
		t += get_process_delta_time()
	if not is_inside_tree():
		return
	couvrir(self, 1.0)
	await get_tree().process_frame
	debris.queue_free()
	_disque.position = base
	_levier.rotation.x = 0.62
	h.global_position = o + Vector3(0, HAUT + 0.1, 1.6)
	monde.interface.visible = true
	e.occupe = false
	Palais.porte = true
	Arene.entrer(monde, destination())
	get_tree().create_timer(0.2).timeout.connect(cam.queue_free)


func _debris() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = 46
	p.lifetime = 1.5
	var b := BoxMesh.new()
	b.size = Vector3.ONE * 0.22
	b.material = Ruines.mat(Color(0.5, 0.45, 0.48))
	p.mesh = b
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = R
	p.emission_ring_inner_radius = R - 0.8
	p.emission_ring_height = 0.2
	p.direction = Vector3.UP
	p.spread = 35.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 6.5
	p.gravity = Vector3(0, -14, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.7
	_disque.add_child(p)
	return p
