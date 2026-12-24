class_name ArenaCiel
extends ArenaDragon
## Le ciel de Kokuryū : il nous y emporte sur son front. Une île-sanctuaire au-dessus des nuages, des portes rouges, des lanternes ;
## puis l'orage et une lune rouge ; puis l'île qui rétrécit, au milieu de portes grandes comme des montagnes.
## C'est là, en montant, qu'on aperçoit quelqu'un pour la première fois.

var _rouge: StandardMaterial3D
var _noir: StandardMaterial3D
var _portes: Array[Node3D] = []
var _the: Node3D
var _lui: Acteur


func _construire() -> void:
	R0 = 8.5
	R1 = 18.5
	R2 = 27.0
	_matieres(Color(0.62, 0.6, 0.58), Color(0.2, 0.2, 0.26), Color(1.0, 0.72, 0.3), 1.4)
	_rouge = StandardMaterial3D.new()
	_rouge.albedo_color = Color(0.78, 0.11, 0.08)
	_rouge.roughness = 0.5
	_noir = StandardMaterial3D.new()
	_noir.albedo_color = Color(0.07, 0.07, 0.1)
	_noir.roughness = 0.5
	_couronnes(6, 12)
	# des allées gravées, et une lanterne de pierre sur un morceau du bord sur deux
	for m in sol_.l:
		var am: float = m.n.get_meta("angle")
		if m.genre == "moyeu":
			for r in [3.0, 6.6]:
				_sur(m, Reveil._tore(r, r + 0.18), _lisere, Vector3(0, 0.02, 0))
		elif m.genre == "milieu":
			var f := _sur(m, Reveil._boite(2.4, 0.06, R1 - R0 - 0.6), _noir, Vector3(0, 0.0, 0))
			f.rotation.y = -am
		elif m.i % 2 == 0:
			var o := Vector3(sin(am), 0, -cos(am)) * 2.6
			_lanterne(m, o)
	_sur(sol_.l[0], Reveil._tube(1.2, 0.3, 1.0, 8), _lisere, Vector3(0, 0.1, 0))
	# l'entrée, et le bord où il viendra se ranger, sous une porte
	_torii(self, Vector3(0, 0, 25.5), 0.0, 1.0)
	_torii(self, Vector3(25.5, 0, 0), PI * 0.5, 1.15)
	for i in 8:                              # les grandes portes du dernier tableau
		var a := (i + 0.5) * TAU / 8.0        # assez loin, et jamais dans l'axe où il vient se ranger : il passe entre elles
		var t := _torii(self, Vector3(cos(a) * 430.0, -120.0, sin(a) * 430.0), -a, 27.0)
		t.visible = false
		_portes.append(t)
	# des îlots au loin
	var h := RandomNumberGenerator.new()
	h.seed = 4
	for i in 16:
		var a := h.randf() * TAU
		var r := h.randf_range(620, 1050)
		var c := PackedVector2Array()
		var n := h.randi_range(6, 9)
		var g := h.randf_range(14, 46)
		for k in n:
			c.append(Vector2.from_angle(k * TAU / n) * g * h.randf_range(0.7, 1.1))
		var p := Vector3(sin(a) * r, h.randf_range(-60, 160), cos(a) * r)
		_poser(Morceaux.roche(c, g * 0.9, i), _roche, p)
		if i % 2 == 0:
			_torii(self, p, h.randf() * TAU, g * 0.16)
	var jour := {"haut": Color(0.13, 0.2, 0.5), "bas": Color(1.0, 0.56, 0.36), "nuit": 0.0, "astre": Vector3(-0.7, 0.16, -1.0), "astre_c": Color(1.0, 0.86, 0.6), "astre_r": 0.05, "anneaux": 0.0}
	var orage := {"haut": Color(0.02, 0.02, 0.06), "bas": Color(0.26, 0.09, 0.17), "nuit": 0.5, "astre": Vector3(-0.5, 0.45, -1.0), "astre_c": Color(1.0, 0.16, 0.12), "astre_r": 0.24, "anneaux": 0.0}
	var fin := {"haut": Color(0.1, 0.01, 0.06), "bas": Color(0.8, 0.16, 0.14), "nuit": 1.0, "astre": Vector3(0.0, 1.0, -0.15), "astre_c": Color(0.98, 0.95, 0.9), "astre_r": 0.42, "anneaux": 0.8}
	tableaux = [
		{"ciel": jour, "lum": [Vector3(-0.42, 0.6, 0), Color(1.0, 0.78, 0.58), 1.7, Color(0.5, 0.5, 0.75), 0.6, Color(0.95, 0.62, 0.5)]},
		{"ciel": orage, "lum": [Vector3(-0.75, 0.46, 0), Color(1.0, 0.66, 0.6), 1.3, Color(0.34, 0.34, 0.6), 0.9, Color(0.16, 0.05, 0.1)],
			"folie": 0.4, "pesanteur": 0.85, "agite": 0.4, "allure": 1.4, "alors": func() -> void: _message("L'île se brise")},
		{"ciel": fin, "lum": [Vector3(-1.2, 0.2, 0), Color(1.0, 0.86, 0.78), 1.7, Color(0.45, 0.4, 0.62), 0.9, Color(0.45, 0.12, 0.14)],
			"folie": 0.75, "pesanteur": 0.8, "alors": _derniere_course}]


func _message(t: String) -> void:
	monde.ecran.message(t, Color(1.0, 0.3, 0.25))


func _derniere_course() -> void:
	_message("L'île s'en va par morceaux")


func tableau(i: int) -> void:
	super(i)
	_monte = 0.0
	for p in _portes:
		p.visible = false

var _monte := 0.0                        # au dernier tableau, les grandes portes sortent des nuages, l'une après l'autre


func _sur(m: Morceaux.Morceau, me: Mesh, mat: Material, p: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = me
	mi.material_override = mat
	mi.position = p
	m.n.add_child(mi)
	return mi


func _lanterne(m: Morceaux.Morceau, o: Vector3) -> void:
	for x in [[Reveil._tube(0.55, 0.3, 0.45, 6), _roche, 0.15], [Reveil._tube(0.2, 1.4, 0.18, 6), _roche, 1.0], [Reveil._tube(0.5, 0.2, 0.55, 6), _roche, 1.8], [Reveil._tube(0.36, 0.55, 0.36, 6), _lisere, 2.15], [Reveil._tube(0.85, 0.5, 0.1, 6), _noir, 2.65]]:
		_sur(m, x[0], x[1], o + Vector3.UP * float(x[2]))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.7, 0.35)
	l.light_energy = 1.6
	l.omni_range = 9.0
	l.position = o + Vector3.UP * 2.6
	m.n.add_child(l)


## Une porte : deux piliers, deux linteaux dont le dernier se relève aux bouts. e : échelle (1 : sept mètres de haut)
func _torii(parent: Node3D, p: Vector3, rot: float, e: float) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = p
	n.rotation.y = rot
	n.scale = Vector3.ONE * e
	for x in [[Reveil._tube(0.34, 7.0, 0.28, 12), _rouge, Vector3(-3.6, 3.5, 0)], [Reveil._tube(0.34, 7.0, 0.28, 12), _rouge, Vector3(3.6, 3.5, 0)],
			[Reveil._tube(0.5, 0.7, 0.45, 12), _noir, Vector3(-3.6, 0.35, 0)], [Reveil._tube(0.5, 0.7, 0.45, 12), _noir, Vector3(3.6, 0.35, 0)],
			[Reveil._boite(8.6, 0.45, 0.4), _rouge, Vector3(0, 5.5, 0)], [Reveil._boite(9.4, 0.5, 0.7), _rouge, Vector3(0, 7.0, 0)], [Reveil._boite(10.4, 0.28, 0.95), _noir, Vector3(0, 7.38, 0)], [Reveil._boite(0.7, 1.1, 0.25), _lisere, Vector3(0, 6.25, 0)]]:
		var mi := MeshInstance3D.new()
		mi.mesh = x[0]
		mi.material_override = x[1]
		mi.position = x[2]
		n.add_child(mi)
	for c in [-1.0, 1.0]:
		var mi := MeshInstance3D.new()
		mi.mesh = Reveil._boite(1.5, 0.28, 0.95)
		mi.material_override = _noir
		mi.position = Vector3(c * 5.75, 7.6, 0)
		mi.rotation.z = c * 0.32
		n.add_child(mi)
	return n


func _forme(m: Morceaux.Morceau, t: float, i: int) -> Array:
	var b: Vector3 = m.n.get_meta("base")
	var k := m.i
	match i:
		1:                                     # l'archipel : le bord s'écarte, sauf du côté où il se range
			if m.genre == "bord":
				if b.normalized().x > 0.8:
					return [b, 0.0, true]
				return [b * 1.16 + Vector3.UP * (sin(t * 0.6 + k * 1.9) * 1.2 + 0.8), sin(t * 0.3 + k) * 0.1, k % 3 != 1]
			return [b + Vector3.UP * sin(t * 0.5 + k) * 0.25, 0.0, true]
		2:                                     # le cœur de l'île, et le bord où il se range
			return [b + Vector3.UP * sin(t * 0.5 + k) * 0.3, 0.0, m.genre != "bord" or b.normalized().x > 0.8]
	return [b, 0.0, true]


## Il monte. Et sur un éclat de marbre, au milieu du ciel, quelqu'un prend le thé.
func _presenter() -> void:
	var b := _dragon()
	var deja: bool = monde.trame.vus.has("ryu")
	if not deja:
		_poser_l_inconnu()
	b.poser_le_long(centre() + Vector3(-90, -330, -420), Vector3(0.15, 0.95, 0.25).normalized())
	b.etat = "scene"
	var route := func(l: Array, v: float) -> void:
		b.set_meta("route", l)
		b.set_meta("allure", v)
	route.call([Vector3(-60, 120, -300), Vector3(60, 170, -150), Vector3(260, 120, 0), Vector3(150, 90, 230), Vector3(-200, 80, 200), Vector3(-230, 60, -100)], 95.0)
	_mene = true
	await Entree.jouer(monde, "ryu", "AU-DESSUS DES NUAGES", global_transform, [
		[Vector3(40, -20, 60), Vector3(50, 20, 80), Vector3(-70, 40, -300), func() -> void: b._cri_boss(0.9), 0.8],
		[Vector3(-176.5, 64.6, 98.5), Vector3(-175.6, 64.2, 96.6), Vector3(-180, 63.4, 90)],
		[Vector3(-181.4, 64.3, 94.2), Vector3(-181.0, 64.4, 93.6), Vector3(-180.3, 63.75, 90)],
		[Vector3(30, 26, 74), Vector3(-10, 34, 82), Vector3(0, 0, 0)],
		[Vector3(-40, 30, 70), Vector3(-30, 28, 62), Vector3(10, 34, -40), func() -> void:
			b.poser_le_long(centre() + Vector3(20, 62, -215), Vector3(0.12, -0.05, 1).normalized())
			route.call([Vector3(24, 58, -180)], 5.0)
			b._regard = centre() + Vector3(-30, 20, 60)
			b._gueule = 1.0
			b._cri_boss(1.0), 1.4]],
		["Il t'a pris sur son front, comme une poussière. Il monte.",
		"Plus haut que les oiseaux, quelqu'un prend le thé. Il regarde passer.",
		"« Tiens. Un invité. Pas le mien. Pas encore. »",
		"Kokuryū te lâche là où personne ne peut fuir."])
	_mene = false
	if is_instance_valid(b):
		b.etat = "dort"
		b._regard = Vector3.INF
		b._gueule = 0.0
	if is_instance_valid(_the):
		_the.queue_free()
		_lui = null

var _mene := false


func _vivre(dt: float) -> void:
	super(dt)
	if _lui:
		_lui.vivre(dt, Vector3.ZERO, 0.9, true)
	if num == 2:                             # on passe dans les portes, jamais au travers d'un pilier : celle qui nous barrerait la vue s'efface
		_monte += dt
		var o := get_viewport().get_camera_3d().global_position
		for i in _portes.size():
			var p := _portes[i]
			var e := smoothstep(0.0, 1.0, (_monte - i * 1.1) / 5.0)
			p.position.y = -120.0 - 260.0 * (1.0 - e)
			if e <= 0.0:
				continue
			var q := p.to_local(o)
			var dans := absf(q.x) < 2.9 and q.y < 4.9
			p.visible = absf(q.z) > (1.0 if p.visible else 1.8) or dans or absf(q.x) > 7.5 or q.y > 9.0


## Pendant la petite scène, le dragon suit une route ; à l'attente, il tourne au loin
func _physics_process(dt: float) -> void:
	super(dt)
	var b := _dragon()
	if b == null or dedans != self:
		return
	if _lui and not _lui.is_queued_for_deletion() and _mene:
		_lui.vivre(dt, Vector3.ZERO, 0.6, true)
	if b.etat == "scene":
		var l: Array = b.get_meta("route")
		var but := centre() + (l[0] as Vector3)
		if l.size() > 1 and b._tete_p.distance_to(but) < 70.0:
			l.pop_front()
		b._vers(dt, but, b.get_meta("allure"), 0.9, 1.4)
	elif b.etat == "dort":
		b._tourner(dt, heros.global_position)


func _poser_l_inconnu() -> void:
	_the = Node3D.new()
	add_child(_the)
	_the.position = Vector3(-180, 62, 90)
	var marbre := StandardMaterial3D.new()
	marbre.albedo_color = Color(0.88, 0.84, 0.78)
	marbre.roughness = 0.45
	var or_ := Reveil._metal(Color(1.0, 0.72, 0.26), 0.55, 0.28)
	var c := PackedVector2Array()
	for k in 9:
		c.append(Vector2.from_angle(k * TAU / 9.0) * (3.0 + 0.7 * sin(k * 2.3)))
	for x in [[Morceaux.roche(c, 2.4, 3), marbre, Vector3.ZERO], [Reveil._tube(0.75, 0.07, 0.75, 24), marbre, Vector3(1.3, 0.95, 0.3)], [Reveil._tube(0.08, 0.95, 0.06, 10), or_, Vector3(1.3, 0.47, 0.3)], [Reveil._tube(0.2, 0.3, 0.15, 16), or_, Vector3(1.1, 1.14, 0.25)], [Reveil._tube(0.07, 0.09, 0.1, 12), marbre, Vector3(1.6, 1.03, 0.4)]]:
		var mi := MeshInstance3D.new()
		mi.mesh = x[0]
		mi.material_override = x[1]
		mi.position = x[2]
		_the.add_child(mi)
	_lui = Acteur.new()
	_the.add_child(_lui)
	_lui.installer("samourai")
	BossSoleil._vetir(_lui)
	_lui.rotation.y = 0.0
