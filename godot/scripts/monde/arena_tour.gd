class_name ArenaTour
extends ArenaDragon
## Le toit de la Tour Zéro, au milieu du Centre Néon : Tetsuryū nous a attrapé par le col et posé là. C'est la vraie ville du
## dessous, tout autour, avec sa pluie, ses lumières et ses voitures. Aux deux tiers de sa vie, le sommet de la tour est arraché et
## les dalles du toit flottent ; au dernier tiers, le ciel de la ville se déchire de partout.

const COTE := 15.0                       # côté d'une dalle

var _neon: StandardMaterial3D
var _rose: StandardMaterial3D
var _acier: StandardMaterial3D
var _pluie: GPUParticles3D
var _dechirures: Array = []
var _relief: Relief                      # les toits de la ville autour : le dragon les contourne


func en_ville() -> bool:
	return true


func centre() -> Vector3:
	return monde.envers.to_global(Cite.TOUR)


## De là-haut on voit loin : la brume se lève, et toute la ville brille jusqu'à l'horizon
func _eclairer(so: DirectionalLight3D) -> void:
	super(so)
	env.fog_density = 0.0006
	env.volumetric_fog_enabled = false


func _poser_boss() -> void:
	super()
	var b := _dragon()
	if b == null:
		return
	b.cote = Vector3.LEFT                   # de l'autre côté, la tour voisine est trop près
	b.tour = Vector3(38, 0, -60)            # sa ronde fait le tour de tous les gratte-ciel voisins
	b.tour_r = 292.0
	if _relief == null:
		var hors: Array[RID] = []
		for x: StaticBody3D in b._corps:
			hors.append(x.get_rid())
		_relief = Relief.new()
		_relief.sonder(get_world_3d(), centre(), BossGeant.GROS + 17.0, BossGeant.GROS * 2.0 + 10.0, 32.0, hors)
	b.relief = _relief
	b.poser_le_long(centre() + Vector3(-160, 70, -230), Vector3(1, 0, 0.1).normalized())


## Le ciel est celui de la ville
func _poser_ciel() -> void:
	env = monde.envers.env


func _bord() -> float:
	return COTE * 1.5


func depart() -> Vector3:
	return centre() + Vector3(0, 0.3, 19.0)


func _construire() -> void:
	_matieres(Color(0.24, 0.25, 0.29), Color(0.13, 0.13, 0.17), Color(0.62, 0.4, 1.0), 2.4)
	_dessus.roughness = 0.35                 # le béton est mouillé
	_dessus.metallic = 0.1
	_neon = _lumiere(Color(0.55, 0.35, 1.0), 3.0)
	_rose = _lumiere(Color(1.0, 0.25, 0.45), 3.0)
	_acier = Reveil._metal(Color(0.3, 0.32, 0.38), 0.6, 0.4)
	for i in 9:
		var x := (i % 3 - 1) * COTE
		var z := (i / 3 - 1) * COTE
		var en_plus := []
		var murs := []
		var boite := func(t: Vector3, c: Vector3, mat: Material, solide := false) -> void:
			en_plus.append([Reveil._boite(t.x, t.y, t.z), mat, Transform3D(Basis.IDENTITY, c)])
			if solide:
				murs.append([t, c])
		# le garde-corps lumineux, côté vide ; jamais du côté où il se range (x < 0)
		if i % 3 == 2:
			boite.call(Vector3(0.12, 0.12, COTE - 0.6), Vector3(COTE * 0.5 - 0.15, 0.1, 0), _neon)
		if i / 3 == 0:
			boite.call(Vector3(COTE - 0.6, 0.12, 0.12), Vector3(0, 0.1, -COTE * 0.5 + 0.15), _neon)
		if i % 3 == 0:
			boite.call(Vector3(0.5, 0.05, COTE - 0.6), Vector3(-COTE * 0.5 + 0.6, 0.03, 0), _rose)
		if i == 2:
			boite.call(Vector3(5.0, 3.0, 3.6), Vector3(3.4, 1.5, -3.6), _acier, true)
			for k in 2:
				en_plus.append([Reveil._tube(1.0, 0.25, 1.0, 20), _dessus, Transform3D(Basis.IDENTITY, Vector3(2.2 + k * 2.4, 3.1, -3.6))])
		if i == 8:
			boite.call(Vector3(3.2, 2.2, 3.2), Vector3(4.0, 1.1, 4.0), _acier, true)
			en_plus.append([Reveil._tube(0.16, 13.0, 0.06, 8), _acier, Transform3D(Basis.IDENTITY, Vector3(4.0, 8.5, 4.0))])
			en_plus.append([Reveil._tube(0.22, 0.5, 0.22, 8), _rose, Transform3D(Basis.IDENTITY, Vector3(4.0, 15.2, 4.0))])
		if i == 4:                             # l'aire d'atterrissage
			en_plus.append([Reveil._tore(5.6, 5.95), _lisere, Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0))])
			boite.call(Vector3(0.6, 0.05, 4.4), Vector3(-1.4, 0.03, 0), _lisere)
			boite.call(Vector3(0.6, 0.05, 4.4), Vector3(1.4, 0.03, 0), _lisere)
			boite.call(Vector3(2.4, 0.05, 0.6), Vector3(0, 0.03, 0), _lisere)
		_morceau("moyeu" if i == 4 else ("bord" if i % 2 == 0 else "milieu"), Morceaux.rectangle(COTE - 0.08, COTE - 0.08), Vector2(x, z), 0.0, i, 3.0, en_plus, murs)
		if i in [0, 2, 6, 8]:
			var o := OmniLight3D.new()
			o.light_color = Color(0.7, 0.6, 1.0) if i % 4 == 0 else Color(1.0, 0.6, 0.75)
			o.light_energy = 5.0
			o.omni_range = 26.0
			o.position = Vector3(signf(x) * 5.0, 5.0, signf(z) * 5.0)
			sol_.l[-1].n.add_child(o)
	_pluie = _pleuvoir()
	tableaux = [{},
		{"pesanteur": 0.72, "agite": 0.5, "allure": 1.2, "alors": _decapiter},
		{"pesanteur": 0.7, "alors": _dechirer}]


## Il emporte le sommet de la tour : il ne reste que les dalles du toit, qui flottent
func _decapiter() -> void:
	monde.ecran.message("Il arrache le sommet de la tour !", Color(0.7, 0.5, 1.0))
	var t: StaticBody3D = monde.envers.cite.tour_haut
	t.visible = true                         # il s'enfonce et penche, dans la fumée ; il ne disparaît pas d'un coup
	_chute = create_tween()
	_chute.tween_method(func(u: float) -> void:
		t.position = _haut0 + Vector3(-60.0 * u * u, -190.0 * u * u, 0)
		t.rotation = Vector3(0, 0, 0.5 * u * u), 0.0, 1.0, 5.0)
	_chute.tween_callback(func() -> void: t.visible = false)
	for k in 14:
		var tw := create_tween()
		tw.tween_interval(k * 0.22)
		tw.tween_callback(func() -> void:
			var p := centre() + Vector3(randf_range(-22, 22), randf_range(-55, -8) - k * 5.0, randf_range(-22, 22))
			Vfx.boule(self, p, Color(1.0, 0.55, 0.2), randf_range(5.0, 9.0), 0.6)
			Vfx.gerbe(self, p, "fumee", 24, 6.0))
	Bruits.jouer(self, "boum", centre(), 0.4, 9.0)

var _chute: Tween
var _haut0 := Vector3.INF


func _dechirer() -> void:
	monde.ecran.message("Le ciel de la ville se déchire", Color(0.7, 0.5, 1.0))
	for k in 7:
		if k > 0:
			await _attendre(1.2)               # une déchirure après l'autre
		if num != 2 or _fermee or not is_inside_tree():
			return
		var a := k * TAU / 7.0 + 0.3
		var d := Vector3(cos(a), 0, sin(a))
		_dechirures.append(FailleGeante.ouvrir(self, centre() + d * 420.0 + Vector3.UP * (120.0 + 70.0 * sin(k * 2.1)), -d, 95.0, 0.0, Color(0.62, 0.32, 1.0) if k % 2 else Color(0.3, 0.5, 1.0)))


func tableau(i: int) -> void:
	var t: StaticBody3D = monde.envers.cite.tour_haut
	if _haut0 == Vector3.INF:
		_haut0 = t.position
	_sommet(i == 0)
	super(i)
	if i < 2:
		for f in _dechirures:
			f.queue_free()
		_dechirures.clear()


func _sommet(la: bool) -> void:
	var t: StaticBody3D = monde.envers.cite.tour_haut
	if la:
		if _chute:
			_chute.kill()
		if _haut0 != Vector3.INF:
			t.position = _haut0
			t.rotation = Vector3.ZERO
	t.visible = la or (_chute != null and _chute.is_running())
	t.collision_layer = 1 if la else 0


func ranger() -> void:
	_sommet(true)
	super()


func _lumiere(c: Color, k: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = k
	return m


func _pleuvoir() -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.amount = 700
	g.lifetime = 0.9
	g.preprocess = 1.0
	g.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(22, 1, 22)
	pm.direction = Vector3(0.12, -1, 0)
	pm.spread = 1.0
	pm.initial_velocity_min = 24.0
	pm.initial_velocity_max = 30.0
	pm.gravity = Vector3.ZERO
	g.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.018, 0.75)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.7, 0.75, 1.0, 0.22)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	q.material = m
	g.draw_pass_1 = q
	g.visibility_aabb = AABB(Vector3(-30, -40, -30), Vector3(60, 60, 60))
	add_child(g)
	return g


func _forme(m: Morceaux.Morceau, t: float, i: int) -> Array:
	var b: Vector3 = m.n.get_meta("base")
	var k := m.i
	match i:
		1:                                     # les dalles s'écartent et flottent ; deux manquent ; celles du quai tiennent
			var e := b * (1.0 if b.x < -1.0 else 1.13)
			return [e + Vector3.UP * (sin(t * 0.55 + k * 1.7) * (0.3 if b.x < -1.0 else 1.5)), (0.0 if b.x < -1.0 else sin(t * 0.25 + k) * 0.12), k != 1 and k != 8]
		2:
			return [b + Vector3.UP * (sin(t * 0.5 + k * 1.3) * (0.25 if b.x < -1.0 else 0.9)), 0.0, k in [0, 3, 4, 5, 6]]
	return [b, 0.0, true]


func _physics_process(dt: float) -> void:
	super(dt)
	var b := _dragon()
	if b == null or dedans != self:
		return
	_pluie.global_position = heros.cam.global_position + Vector3.UP * 14.0 if heros.cam.current else centre() + Vector3.UP * 14.0
	if b.etat == "scene":
		var l: Array = b.get_meta("route")
		var but := centre() + (l[0] as Vector3)
		if l.size() > 1 and b._tete_p.distance_to(but) < 70.0:
			l.pop_front()
		b._vers(dt, but, b.get_meta("allure"), 0.9, 1.4)
	elif b.etat == "dort":
		b._tourner(dt, heros.global_position)


func _presenter() -> void:
	var b := _dragon()
	b.poser_le_long(centre() + Vector3(-260, -190, -300), Vector3(0.5, 0.75, 0.4).normalized())
	b.etat = "scene"
	b.set_meta("route", [Vector3(-60, 60, -190), Vector3(180, 90, -120), Vector3(240, 70, 120), Vector3(0, 80, 260), Vector3(-240, 70, 60)])
	b.set_meta("allure", 85.0)
	await Entree.jouer(monde, "dragon", "TOIT DE LA TOUR ZÉRO, CENTRE NÉON", global_transform, [
		[Vector3(70, 40, 120), Vector3(60, 46, 100), Vector3(-90, -10, -200), func() -> void: b._cri_boss(0.9), 0.6],
		[Vector3(-14, 2.0, 16), Vector3(-9, 2.4, 17), Vector3(40, 60, -70)],
		[Vector3(40, 60, 60), Vector3(24, 70, 66), Vector3(0, -30, 0)],
		[Vector3(-36, 26, 66), Vector3(-28, 24, 58), Vector3(10, 34, -40), func() -> void:
			b.poser_le_long(centre() + Vector3(20, 62, -215), Vector3(0.12, -0.05, 1).normalized())
			b.set_meta("route", [Vector3(24, 58, -180)])
			b.set_meta("allure", 5.0)
			b._regard = centre() + Vector3(-30, 20, 60)
			b._gueule = 1.0
			b._cri_boss(1.0), 1.4]],
		["Il t'a attrapé par le col, comme on ramasse un chat.",
		"Un kilomètre de blindage tourne autour de la tour.",
		"Il t'a posé sur le toit. Il n'y a pas d'escalier."])
	if is_instance_valid(b):
		b.etat = "dort"
		b._regard = Vector3.INF
		b._gueule = 0.0
