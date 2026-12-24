class_name ArenaChantier
extends Arene
## Le chantier des Ateliers, en pleine ville : Kaitaï-09 se bat chez lui, entre les vrais immeubles, avec la circulation au-dessus.
## Aux deux tiers de sa vie il abat les cheminées d'usine en travers de la cour (attire-le dessous : elles le blessent aussi) ;
## au dernier tiers la police boucle le quartier et les conteneurs tombent du ciel, en feu.

const HAUT := 46.0                       # hauteur d'une cheminée
const GROS := 2.3
const COINS := [Vector3(33, 0, -31), Vector3(-33, 0, -31), Vector3(-33, 0, 31), Vector3(33, 0, 31)]

var num := 0
var touche_lui := 0                      # combien de cheminées il a reçues
var _cheminees: Array = []               # [pivot, debout]
var _restes: Array = []
var _gyros: Array = []
var _prochaine := 0.0
var _pluie_t := 0.0
var _t := 0.0


func en_ville() -> bool:
	return true


func centre() -> Vector3:
	return monde.envers.to_global(Cite.CHANTIER)


func sol(x: float, z: float) -> float:
	var e: Envers = monde.envers
	return e.global_position.y + Cite.sol_net(x - e.global_position.x, z - e.global_position.z)


func depart() -> Vector3:
	var c := centre() + Vector3(0, 0, 30.0)
	return Vector3(c.x, sol(c.x, c.z) + 0.3, c.z)


func _recul() -> float:
	return 8.0


func _batir() -> void:
	rayon = 33.0
	env = monde.envers.env
	_dresser()


func _dresser() -> void:
	for x in _cheminees:
		x[0].queue_free()
	for x in _restes + _gyros:
		if is_instance_valid(x):
			x.queue_free()
	_cheminees.clear()
	_restes.clear()
	_gyros.clear()
	for c: Vector3 in COINS:
		var p := Node3D.new()
		add_child(p)
		var q := centre() + c
		p.global_position = Vector3(q.x, sol(q.x, q.z), q.z)
		p.add_child(_corps_cheminee())
		_cheminees.append([p, true])


## Une cheminée de brique, ses cerclages, ses bandes et son feu rouge
func _corps_cheminee() -> Node3D:
	var n := Node3D.new()
	var brique := Matieres.mat("beton_use")
	var fer := Reveil._metal(Color(0.2, 0.2, 0.22), 0.6, 0.5)
	var rouge := StandardMaterial3D.new()
	rouge.albedo_color = Color(0.5, 0.1, 0.07)
	rouge.roughness = 0.8
	var piece := func(m: Mesh, mat: Material, y: float) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = mat
		mi.position.y = y
		n.add_child(mi)
	var r := func(y: float) -> float: return lerpf(GROS * 1.25, GROS * 0.85, y / HAUT)
	piece.call(Reveil._tube(GROS * 1.7, 3.0, GROS * 1.5, 20), brique, 1.5)
	piece.call(Reveil._tube(r.call(0.0), HAUT, r.call(HAUT), 20), brique, HAUT * 0.5)
	for k in 6:
		var y := 6.0 + k * 6.6
		piece.call(Reveil._tube(r.call(y) + 0.12, 0.45, r.call(y) + 0.12, 20), fer, y)
	for y in [HAUT - 2.0, HAUT - 7.0]:
		piece.call(Reveil._tube(r.call(y) + 0.06, 2.4, r.call(y) + 0.06, 20), rouge, y)
	var feu := StandardMaterial3D.new()
	feu.albedo_color = Color(1, 0.1, 0.05)
	feu.emission_enabled = true
	feu.emission = Color(1, 0.1, 0.05)
	feu.emission_energy_multiplier = 6.0
	piece.call(Reveil._tube(0.3, 0.6, 0.3, 8), feu, HAUT + 0.3)
	return n


func _creer_boss() -> Boss:
	if num > 0 or _cheminees.any(func(x: Array) -> bool: return not x[1]):
		_dresser()
	num = 0
	return Boss.creer(id)


func _vivre(dt: float) -> void:
	_t += dt
	for g in _gyros:
		if is_instance_valid(g):
			(g as Node3D).rotate_y(dt * 5.0)
	if etat != "combat" or not is_instance_valid(boss) or boss.mort:
		return
	var r := boss.pv / boss.pv_max
	var i := 0 if r > 0.66 else (1 if r > 0.33 else 2)
	if i > num:
		tableau(i)
	if num >= 1:
		_prochaine -= dt
		if _prochaine <= 0.0 and boss._cri <= 0.0:
			_prochaine = 13.0 if num == 1 else 17.0
			abattre()
	if num >= 2:
		_pluie_t -= dt
		if _pluie_t <= 0.0:
			_pluie_t = 3.2
			for k in 3:
				_conteneur(heros.global_position + (Vector3.ZERO if k == 0 else Vector3(randf_range(-13, 13), 0, randf_range(-13, 13))), k * 0.35)


func tableau(i: int) -> void:
	num = i
	monde.ecran.secousse(1.0)
	Bruits.jouer(heros, "boum", heros.global_position, 0.45, 6.0)
	boss._cri_boss(1.0)
	if i == 1:
		monde.ecran.message("Il abat les cheminées ! Attire-le dessous", Color(1.0, 0.6, 0.2))
		_prochaine = 1.5
	else:
		monde.ecran.message("La police boucle le quartier. Le ciel lâche sa cargaison", Color(1.0, 0.35, 0.2))
		_pluie_t = 1.5
		_boucler()


## Une cheminée encore debout s'abat en travers de la cour, du côté du héros
func abattre() -> void:
	var debout: Array = _cheminees.filter(func(x: Array) -> bool: return x[1])
	if debout.is_empty():
		_dresser_ombre()
		return
	var h := heros.global_position
	debout.sort_custom(func(a: Array, b: Array) -> bool: return a[0].global_position.distance_to(h) > b[0].global_position.distance_to(h))
	var x: Array = debout[0]
	x[1] = false
	var p: Node3D = x[0]
	var d := (h - p.global_position).slide(Vector3.UP).normalized()
	var c := (centre() - p.global_position).slide(Vector3.UP).normalized()
	d = c.rotated(Vector3.UP, clampf(c.signed_angle_to(d, Vector3.UP), -0.42, 0.42))
	Bruits.jouer(self, "craque", p.global_position, 0.4, 10.0)
	Vfx.gerbe(self, p.global_position + Vector3.UP * 2.0, "poussiere", 60, 5.0)
	Danger.bande(self, p.global_position, d, HAUT + 1.0, GROS + 0.9, 2.3, boss._degats * 1.6, heros, _tombee.bind(p, d), 3.0)
	var axe := Vector3.UP.cross(d).normalized()
	var tw := p.create_tween()
	tw.tween_method(func(u: float) -> void: p.basis = Basis(axe, u * PI * 0.5), 0.0, 1.0, 2.3).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)


func _tombee(_q: Vector3, p: Node3D, d: Vector3) -> void:
	var a := p.global_position
	for k in 10:
		var q := a + d * (3.0 + k * 4.6)
		q.y = sol(q.x, q.z)
		Vfx.gerbe(self, q + Vector3.UP, "poussiere", 34, 4.5)
		if k % 3 == 0:
			Vfx.gerbe(self, q + Vector3.UP, "etincelles", 24, 2.5)
			Vfx.onde(self, q + Vector3.UP * 0.4, Color(0.8, 0.7, 0.6), 9.0, 0.4)
	Bruits.jouer(self, "boum", a + d * 22.0, 0.5, 12.0)
	Bruits.jouer(self, "metal", a + d * 22.0, 0.35, 8.0)
	heros.secouer(1.1)
	# il était dessous : la cheminée le blesse, et il s'arrête, sonné
	if is_instance_valid(boss) and boss.etat == "combat":
		var e := (boss.global_position - a).slide(Vector3.UP)
		if e.dot(d) > 0.0 and e.dot(d) < HAUT and absf(e.dot(d.cross(Vector3.UP))) < GROS + 3.6:
			touche_lui += 1
			boss.subir(boss.pv_max * 0.045 / maxf(Cible.force, 0.01), Vector3.ZERO, boss.milieu())
			if not boss.mort:
				(boss as BossColosse)._suite = 0
				boss._commencer("repos", 3.4)
				monde.ecran.message("La cheminée l'a sonné !", Color(1.0, 0.8, 0.4))
	# elle s'enfonce à moitié : un muret par-dessus lequel on saute, puis plus rien
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	add_child(b)
	var m := a + d * HAUT * 0.5
	b.global_transform = Transform3D(Basis.looking_at(d, Vector3.UP), Vector3(m.x, sol(m.x, m.z), m.z))
	var cs := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = Vector3(GROS * 1.7, 1.1, HAUT - 5.0)
	cs.shape = f
	cs.position.y = 0.5
	b.add_child(cs)
	_restes.append(b)
	if is_instance_valid(boss):
		boss.add_collision_exception_with(b)
	var h := heros.global_position
	var l := b.global_transform.affine_inverse() * h
	if absf(l.x) < GROS * 0.85 + 0.4 and absf(l.z) < HAUT * 0.5 and l.y < 1.2:      # jamais dans le héros
		heros.global_position.y = b.global_position.y + 1.3
	p.position.y -= GROS * 0.6
	var tw := b.create_tween()               # si l'on recommence entre-temps, il disparaît avec elle
	tw.tween_interval(9.0)
	tw.tween_callback(func() -> void: cs.disabled = true)
	tw.tween_property(p, "position:y", p.position.y - GROS * 3.0, 1.6)
	tw.tween_callback(p.hide)
	tw.tween_callback(b.queue_free)


## Les quatre sont tombées : d'autres se dressent, plus loin dans la fumée
func _dresser_ombre() -> void:
	for i in _cheminees.size():
		var p: Node3D = _cheminees[i][0]
		p.basis = Basis.IDENTITY
		var q: Vector3 = centre() + (COINS[i] as Vector3)
		p.global_position = Vector3(q.x, sol(q.x, q.z) - HAUT - 2.0, q.z)
		p.show()
		_cheminees[i][1] = true
		create_tween().tween_property(p, "global_position:y", sol(q.x, q.z), 2.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		Vfx.gerbe(self, Vector3(q.x, sol(q.x, q.z) + 1.0, q.z), "poussiere", 50, 5.0)
	monde.ecran.message("Il en pousse d'autres : c'est un rêve, après tout", Color(1.0, 0.6, 0.2))


## Un conteneur lâché par un camion volant : annoncé, puis il reste là un moment, en feu
func _conteneur(p: Vector3, retard: float) -> void:
	await _attendre(retard + 0.02)
	if dedans != self or etat != "combat" or not is_instance_valid(boss) or boss.mort:
		return
	var e := (p - centre()).slide(Vector3.UP).limit_length(rayon - 4.0)
	p = centre() + e
	p.y = sol(p.x, p.z)
	var x := Matieres.modele("conteneur")
	var b := StaticBody3D.new()
	b.collision_layer = 0
	b.collision_mask = 0
	var mi := MeshInstance3D.new()
	mi.mesh = x[0]
	b.add_child(mi)
	var cs := CollisionShape3D.new()
	cs.shape = x[1] if x[1] else (x[0] as Mesh).create_convex_shape()
	b.add_child(cs)
	add_child(b)
	_restes.append(b)
	var lacet := randf() * TAU
	b.global_transform = Transform3D(Basis.from_euler(Vector3(randf_range(-0.6, 0.6), lacet, randf_range(-0.6, 0.6))), p + Vector3(0, 70, 0))
	Vfx.feu_continu(b, 1.6, Color(1.0, 0.45, 0.12))
	var tw := b.create_tween().set_parallel(true)
	tw.tween_property(b, "global_position", p, 1.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(b, "rotation", Vector3(0, lacet, 0), 1.7).set_ease(Tween.EASE_IN)
	Danger.zone(self, p, 4.0, 1.7, boss._degats * 1.1, heros, func(q: Vector3) -> void:
		Vfx.boule(self, q + Vector3.UP, Color(1.0, 0.5, 0.15), 5.0, 0.35)
		Vfx.gerbe(self, q, "poussiere", 40, 3.0)
		Bruits.jouer(self, "metal", q, 0.4, 8.0)
		Bruits.jouer(self, "choc", q, 0.5, 6.0)
		heros.secouer(0.4)
		if is_instance_valid(b) and heros.global_position.distance_to(q) > 4.4:
			b.collision_layer = 1, 3.0)
	await _attendre(8.5)
	if is_instance_valid(b):
		b.collision_layer = 0
		var t2 := b.create_tween()
		t2.tween_property(b, "global_position:y", p.y - 4.0, 1.2)
		t2.tween_callback(b.queue_free)


## Gyrophares rouges et bleus tout autour de la cour, et la sirène au loin
func _boucler() -> void:
	for k in 8:
		var a := k * TAU / 8.0 + 0.2
		var q := centre() + Vector3(cos(a), 0, sin(a)) * 31.0
		var n := Node3D.new()
		add_child(n)
		n.global_position = Vector3(q.x, sol(q.x, q.z) + 2.4, q.z)
		var s := SpotLight3D.new()
		s.light_color = Color(1.0, 0.12, 0.1) if k % 2 else Color(0.2, 0.35, 1.0)
		s.light_energy = 26.0
		s.spot_range = 46.0
		s.spot_angle = 24.0
		s.light_volumetric_fog_energy = 2.5
		n.add_child(s)
		n.rotation.y = k * 0.8
		_gyros.append(n)
	Bruits.jouer(self, "sirene", centre(), 1.7, 6.0)


func _presenter() -> void:
	var b := boss
	await Entree.jouer(monde, id, "CHANTIER 9, LES ATELIERS", global_transform, [
		[Vector3(26, 46, 74), Vector3(18, 34, 60), Vector3(0, 4, 0)],
		[Vector3(-15, 2.2, 21), Vector3(-10, 3.0, 19), Vector3(0, 9, 0)],
		[Vector3(5, 5.0, 30), Vector3(3, 6.0, 25), Vector3(0, 9.5, 0), func() -> void:
			if is_instance_valid(b):
				b._cri_boss(1.0), 1.2]],
		["Ici, on démolissait la nuit. Les plans ont disparu, pas la machine.",
		"ORDRE EN COURS : TOUT."])

