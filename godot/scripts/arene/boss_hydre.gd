class_name BossHydre
extends Boss
## L'hydre des marais : une masse lourde, des cous souples dont chaque tête attaque pour son compte.
## Aux deux tiers puis au tiers de sa vie, une tête de plus jaillit.

const ANNEAUX := 9

var _corps_n: Node3D
var _cous: Array[Dictionary] = []
var _maillages: Array[MeshInstance3D] = []
var _src: Node
var _flash_t := 0.0
var _tour_t := 1.5


func _monter() -> void:
	_forme = CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 2.5 * _g
	_forme.shape = s
	_forme.position.y = 1.4 * _g
	global_position.y += 1.15 * _g               # le ventre repose au sol, pas dedans
	add_child(_forme)
	_src = (load("res://assets/arsenal/lowpoly/boss/hydre.glb") as PackedScene).instantiate()
	_corps_n = Node3D.new()
	add_child(_corps_n)
	var d := _src.find_child("corps", true, false).duplicate() as Node3D
	d.transform = Transform3D.IDENTITY
	_corps_n.add_child(d)
	_corps_n.scale = Vector3.ONE * 1.15 * _g
	Toon.appliquer(_corps_n, 0.02, false, true, 0.06 / (_g * 0.6))
	for i in 3:
		_pousser_cou()


func _pousser_cou() -> void:
	var c := {"tete": _morceau("tete"), "seg": [], "corps": [], "p": global_position + Vector3.UP * 2.0 * _g, "v": Vector3.ZERO, "etat": "", "t": 0.0, "but": Vector3.ZERO, "gueule": 0.0, "pousse": 0.0, "phase": randf() * TAU, "touche": false}
	c.mach = Node3D.new()
	var o: Node3D = _src.find_child("machoire", true, false)
	c.mach.transform = o.transform
	c.m0 = o.transform
	var m := o.duplicate() as Node3D
	m.transform = Transform3D.IDENTITY
	c.mach.add_child(m)
	c.tete.add_child(c.mach)
	for i in ANNEAUX:
		c.seg.append(_morceau("seg"))
	for n in [c.tete, c.seg[2], c.seg[4], c.seg[6], c.seg[8]]:
		var b := AnimatableBody3D.new()
		b.sync_to_physics = false
		b.collision_layer = COUCHE
		b.collision_mask = 0
		b.top_level = true
		var cs := CollisionShape3D.new()
		var s := SphereShape3D.new()
		s.radius = _g
		cs.shape = s
		b.add_child(cs)
		n.add_child(b)
		c.corps.append(b)
	for n in [c.tete] + c.seg:
		Toon.appliquer(n, 0.02, false, true, 0.05 / (_g * 0.6))
	_cous.append(c)
	_maillages.assign(find_children("*", "MeshInstance3D", true, false))


func _morceau(nom: String) -> Node3D:
	var n := Node3D.new()
	var d := _src.find_child(nom, true, false).duplicate() as Node3D
	d.transform = Transform3D.IDENTITY
	n.add_child(d)
	add_child(n)
	n.top_level = true
	return n


func _exit_tree() -> void:
	super()
	if is_instance_valid(_src):
		_src.free()


func milieu() -> Vector3:
	return (_cous[0].tete as Node3D).global_position if not _cous.is_empty() else global_position + Vector3.UP * 2.0


func point_proche(p: Vector3) -> Vector3:
	var c := global_position + Vector3.UP * 1.4 * _g
	var q := c + (p - c).limit_length(2.5 * _g)
	for k in _cous:
		for b in k.corps:
			var r: Vector3 = b.global_position + (p - b.global_position).limit_length(_g)
			if r.distance_to(p) < q.distance_to(p):
				q = r
	return q


func subir(degats: float, impulsion: Vector3, point := Vector3.INF) -> void:
	super(degats, impulsion, point)
	_repousser()


## Blessée, elle fait pousser une tête de plus
func _repousser() -> void:
	if mort or etat != "combat":
		return
	var n := 3 + int(pv < pv_max * 0.67) + int(pv < pv_max * 0.34)
	if _cous.size() < n:
		_pousser_cou()
		Vfx.gerbe(get_parent(), global_position + Vector3.UP * 2.5 * _g, "magie", 70, 2.0 * _g, fiche.couleur)
		_cri_boss(1.2)


func _dormir() -> void:
	super()
	global_position.y += 1.15 * _g
	while _cous.size() > 3:
		var c: Dictionary = _cous.pop_back()
		for n in [c.tete] + c.seg:
			n.queue_free()
	_maillages.clear()
	for m in find_children("*", "MeshInstance3D", true, false):
		if not m.is_queued_for_deletion():
			_maillages.append(m)


func _clignoter() -> void:
	if _flash_t <= 0.0:
		if Pantin._mat_blanc == null:
			Pantin._mat_blanc = StandardMaterial3D.new()
			Pantin._mat_blanc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			Pantin._mat_blanc.albedo_color = Color(1, 1, 1, 0.85)
			Pantin._mat_blanc.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		for m in _maillages:
			if is_instance_valid(m):
				m.material_overlay = Pantin._mat_blanc
	_flash_t = 0.06


func _process(dt: float) -> void:
	if _flash_t > 0.0:
		_flash_t -= dt
		if _flash_t <= 0.0:
			for m in _maillages:
				if is_instance_valid(m):
					m.material_overlay = null


func _sommeil(dt: float) -> void:
	_physique(dt, Vector3.ZERO)
	_animer(dt / _l, Vector3.INF)


func _vivre(dt: float, e: Vector3, plat: float) -> void:
	_repousser()
	var reel := dt
	dt /= _l
	_cri = maxf(_cri - dt, 0.0)
	var vers := Vector3(e.x, 0, e.z).normalized()
	var v := vers * _vitesse * (1.3 if fureur else 1.0) if plat > 9.0 * _g and _cri <= 0.0 else Vector3.ZERO
	var pas := global_position + v.normalized() * 3.0 * _g
	if monde and (monde.hauteur(pas.x, pas.z) < GenMonde.NIVEAU_EAU - 0.6 or Vector2(pas.x - maison.x, pas.z - maison.z).length() > 26.0):
		v = Vector3.ZERO
	_physique(reel, v)
	_corps_n.rotation.y = lerp_angle(_corps_n.rotation.y, atan2(vers.x, vers.z), 1.0 - exp(-dt * 1.6))
	if _cri <= 0.0:
		_tour_t -= dt
	if _tour_t <= 0.0:
		# une tête libre passe à l'attaque ; enragée, de temps en temps, toutes soufflent ensemble
		var libres := _cous.filter(func(c): return c.etat == "" and c.pousse > 0.95)
		if fureur and libres.size() == _cous.size() and randf() < 0.35:
			for i in _cous.size():
				_ordonner(i, "souffle")
			_tour_t = 4.2
		elif not libres.is_empty():
			var c: Dictionary = libres[randi() % libres.size()]
			_ordonner(range(_cous.size()).filter(func(i): return is_same(_cous[i], c))[0], "mord" if plat < 11.0 * _g and randf() < 0.75 else "crache")
			_tour_t = randf_range(0.7, 1.2) * (0.7 if fureur else 1.0)
	_animer(dt, joueur.global_position)


func _ordonner(i: int, a: String) -> void:
	if i < 0 or i >= _cous.size() or Reseau.retenir(self, "_ordonner", [i, a]):
		return
	var c: Dictionary = _cous[i]
	c.etat = a
	c.t = 0.0
	c.touche = false
	c.but = Danger.au_sol(joueur.global_position)
	match a:
		"mord":
			_zone(c.but, 2.0, 0.85, 1.1, func(q: Vector3): _choc_sol(q, 1.8))
		"souffle":
			Bruits.jouer(self, "incante", global_position, 0.7, 4.0)


func _animer(dt: float, h: Vector3) -> void:
	_asseoir(_corps_n, dt, 0.95 * _g)
	var by := _corps_n.global_basis.orthonormalized()
	var n := _cous.size()
	for i in n:
		var c: Dictionary = _cous[i]
		c.pousse = move_toward(c.pousse, 1.0, dt * 0.9)
		c.t += dt * (1.15 if fureur else 1.0)
		var ec := (i - (n - 1) * 0.5)
		var racine := _corps_n.global_position + by * Vector3(ec * 0.75, 2.0, 1.5 - absf(ec) * 0.4) * _g
		# au repos : les têtes ondulent en éventail, à des hauteurs différentes
		var but := racine + by * Vector3(ec * 2.3 + sin(_t * 1.1 + c.phase) * 0.8, 4.6 - absf(ec) * 0.9 + sin(_t * 1.7 + c.phase * 2.0) * 0.5, 2.9 + cos(_t * 0.9 + c.phase) * 0.6) * _g
		var gueule := 0.12 + 0.1 * sin(_t * 2.0 + c.phase)
		var raide := 26.0
		if etat == "dort":
			but = racine + by * Vector3(ec * 2.0, -1.2 + sin(_t * 1.1 + c.phase) * 0.12, 3.4 - absf(ec) * 0.4) * _g
			gueule = 0.0
		if _cri > 0.0:
			but += Vector3.UP * 1.2 * _g
			gueule = 1.0
		match c.etat:
			"mord":
				if c.t < 0.72:
					but = racine + by * Vector3(ec * 2.0, 6.2, 0.6) * _g
					gueule = 0.9
				elif c.t < 1.25:
					but = c.but + Vector3.UP * 0.9 * _g
					gueule = 0.9 if c.t < 0.84 else 0.0
					raide = 330.0
				else:
					c.etat = ""
			"crache":
				gueule = smoothstep(0.1, 0.55, c.t) * (1.0 - smoothstep(0.75, 0.95, c.t))
				if c.t < 0.55:
					but += by * Vector3(0, 0.8, -1.2) * _g
				if c.t > 0.62 and not c.touche:
					c.touche = true
					var p0: Vector3 = c.tete.global_position + c.tete.global_basis.z.normalized() * 1.8 * _g
					var ou := Danger.au_sol(joueur.global_position)
					Bruits.jouer(self, "bloup", p0, 0.5, 4.0)
					_zone(ou, 2.2, 1.05, 0.9, func(q: Vector3):
						Vfx.gerbe(get_parent(), q, "magie", 40, 1.2 * _z, fiche.couleur)
						# la flaque d'acide reste et brûle deux fois
						_zone(q, 2.2, 0.9, 0.4, func(q2: Vector3): _zone(q2, 2.2, 0.9, 0.4)))
					Danger.tir(get_parent(), p0, Danger.cloche(p0, ou, 1.05 * _l / (1.15 if fureur else 1.0)), 0.0, null, fiche.couleur, {"gravite": 18.0, "taille": 0.42 * _g, "vie": 1.1 * _l})
				if c.t > 1.1:
					c.etat = ""
			"souffle":
				gueule = smoothstep(0.2, 0.9, c.t) * (1.0 - smoothstep(2.9, 3.2, c.t))
				if c.t > 1.0 and c.t < 3.0:
					var p0: Vector3 = c.tete.global_position + c.tete.global_basis.z.normalized() * 1.8 * _g
					if fmod(c.t, 0.11) < dt * 1.15:
						var d: Vector3 = (c.tete.global_basis.z.normalized() + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.07).normalized()
						Danger.tir(get_parent(), p0, d * 32.0, _degats * 0.3, joueur, fiche.couleur, {"vie": 1.3, "taille": 0.75, "rayon": 1.2, "force": 2.0, "trainee": false})
				if c.t > 3.3:
					c.etat = ""
		but = racine.lerp(but, c.pousse)
		c.v += ((but - c.p) * raide - c.v * 2.0 * sqrt(raide) * 0.8) * dt
		c.p += c.v * dt
		c.gueule = lerpf(c.gueule, gueule, 1.0 - exp(-dt * 14.0))
		var p: Vector3 = c.p
		p.y = maxf(p.y, Danger.sol(p.x, p.z) + 0.7 * _g)
		# cou : courbe de Bézier qui sort vers le haut et arrive derrière la tête
		var regard: Vector3 = by.z if h == Vector3.INF else ((c.but + Vector3.UP * 0.4 if c.etat == "mord" else h + Vector3.UP * 0.9) - p).normalized()
		if c.etat == "mord" and c.t > 0.72:
			regard = (regard + Vector3.DOWN * 0.4).normalized() if regard.length() > 0.1 else by.z
		var b1: Vector3 = racine + (Vector3.UP * 2.6 * float(c.pousse) - by.z * 0.4) * _g
		var b2: Vector3 = p + (Vector3.UP * 0.5 - regard * 2.4) * _g
		var prec := racine
		for k in ANNEAUX:
			var u := (k + 0.5) / ANNEAUX
			var q := racine.bezier_interpolate(b1, b2, p, u)
			var q2 := racine.bezier_interpolate(b1, b2, p, u + 0.06)
			var dir := (q2 - q).normalized() if q2.distance_to(q) > 0.001 else Vector3.UP
			var suiv := racine.bezier_interpolate(b1, b2, p, (k + 1.0) / ANNEAUX)
			var g := _g * lerpf(1.45, 0.85, u) * maxf(c.pousse, 0.1)
			(c.seg[k] as Node3D).global_transform = Transform3D(BossChaine._base(dir, 0.0).scaled_local(Vector3(g, g, maxf(prec.distance_to(suiv) / 1.05, 0.1))), q)
			prec = suiv
		(c.tete as Node3D).global_transform = Transform3D(BossChaine._base(regard, sin(_t * 1.3 + c.phase) * 0.15).scaled(Vector3.ONE * 1.5 * _g * maxf(c.pousse, 0.1)), p)
		(c.mach as Node3D).transform = c.m0 * Transform3D(Basis(Vector3.RIGHT, c.gueule * 0.75), Vector3.ZERO)
		for b in c.corps:
			b.global_position = (b.get_parent() as Node3D).global_position


## Les têtes retombent une à une
func _agonie(dt: float) -> void:
	_fin_t += dt
	_animer(dt, global_position + _corps_n.global_basis.z * 20.0 + Vector3.UP * (4.0 - _fin_t * 5.0))
	for i in _cous.size():
		var c: Dictionary = _cous[i]
		c.etat = ""
		if _fin_t > 0.5 + i * 0.4 and (c.tete as Node3D).visible:
			for s in [c.tete] + c.seg:
				(s as Node3D).visible = false
				Vfx.gerbe(get_parent(), s.global_position, "magie", 12, _g, fiche.couleur)
			Vfx.boule(get_parent(), c.p, fiche.couleur, 2.4 * _g, 0.4)
			Bruits.jouer(self, "impact", c.p, 0.8 + i * 0.1)
	if _fin_t > 3.0:
		set_physics_process(false)
		_butin()
		queue_free()
