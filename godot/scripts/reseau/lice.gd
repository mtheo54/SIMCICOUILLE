class_name Lice
extends Arene
## L'arène des combats entre joueurs : une île de pierre en plein ciel, des piliers pour se cacher, des gradins d'où l'on regarde
## quand on est à terre. Pour un assaut, l'île est plus grande et porte le camp attaqué, tel que son clan l'a bâti.
## Ce qui s'y passe (manches, coups, résultats) est tenu par Duel ; ici, le décor, les places et les tours du camp.

const PORTEE_TOUR := 24.0
const CAMP := Vector3(0, 0, -22)         # le camp attaqué, depuis le centre
const COUP_TOUR := 0.09                  # part de vie

var duel: Duel
var rivaux := {}                         # joueur (0 : bannière) -> Adversaire
var _tours: Array = []                   # [nœud, attente]
var _pierre: StandardMaterial3D
var _gradin := Vector3.ZERO


func centre() -> Vector3:
	return Vector3(-5600, 1300, 5200)


func sol(x: float, z: float) -> float:
	var d := Vector2(x - centre().x, z - centre().z).length()
	return centre().y if d < rayon + 6.0 else centre().y - 60.0


func zone_reseau() -> int:
	return Reseau.LICE


func _recul() -> float:
	return 1.5


func assaut() -> bool:
	return duel.cfg.mode == "assaut"


func depart() -> Vector3:
	var e := maxi(duel.nous(), 0)
	var l: Array = duel.cfg.equipes[e]
	var i := maxi(l.find(Reseau.moi), 0)
	var x := (i - (l.size() - 1) * 0.5) * 3.2
	if assaut():
		return centre() + (Vector3(x, 0.3, rayon - 8.0) if e == 0 else CAMP + Vector3(x, 0.3, 4.5))
	return centre() + Vector3(x, 0.3, (rayon - 6.0) * (1.0 if e == 0 else -1.0))


# ---------------------------------------------------------------- le décor

func _batir() -> void:
	name = "Lice"
	rayon = 58.0 if assaut() else (22.0 if duel.joueurs().size() <= 2 else 28.0)
	env = (monde._env as Environment).duplicate()
	env.fog_density = 0.0002
	env.volumetric_fog_enabled = false
	_pierre = Delires.matiere(Color(0.62, 0.58, 0.52))
	var h := RandomNumberGenerator.new()
	h.seed = int(duel.cfg.graine)
	# l'île : un plateau, un bord de roche dessous
	var c := PackedVector2Array()
	for k in 40:
		c.append(Vector2.from_angle(k * TAU / 40.0) * (rayon + 7.0 + h.randf_range(-1.0, 1.4)))
	_dalle(Morceaux.roche(c, 16.0, 5), Color(0.46, 0.42, 0.4), Vector3(0, -0.06, 0))
	_dalle(_disque(rayon + 5.6), Color(0.42, 0.56, 0.3) if assaut() else Color(0.72, 0.66, 0.55), Vector3(0, -0.02, 0))
	if not assaut():
		for r in [[rayon * 0.72, Color(0.62, 0.56, 0.47)], [rayon * 0.4, Color(0.74, 0.69, 0.58)], [2.6, Color(0.5, 0.44, 0.38)]]:
			_dalle(_disque(r[0]), r[1], Vector3(0, 0.0 + 0.01 * (30.0 - float(r[0])) / 30.0, 0))
	var corps := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = rayon + 6.0
	cy.height = 4.0
	cs.shape = cy
	cs.position.y = -2.0
	corps.add_child(cs)
	add_child(corps)
	_muret()
	_gradins()
	if assaut():
		_camp()
	else:
		_obstacles(h)
	for e in 2:                                # les couleurs des deux camps, de part et d'autre
		for s in [-1.0, 1.0]:
			var b := Camp.banniere(_couleurs(e), 7.0)
			add_child(b)
			var a: float = (PI * 0.5 if e == 0 else -PI * 0.5) + s * 0.32
			b.position = Vector3(cos(a), 0, sin(a)) * (rayon + 3.4)
			b.rotation.y = 0.0 if e == 1 else PI


func _couleurs(e: int) -> Dictionary:
	if duel.cfg.mode in ["clans", "assaut"]:
		var c: Dictionary = Reseau.clans.connus().get([duel.cfg.nous, duel.cfg.contre][e], {})
		if not c.is_empty():
			return c
	return {"nom": "", "blason": ["epee", "flamme"][e], "teinte": [5, 0][e]}


func _dalle(m: Mesh, c: Color, p: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = Toon._toon(Delires.matiere(c), m, 0.0, false, true)
	mi.position = p
	add_child(mi)


func _disque(r: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = 0.02
	c.radial_segments = 48
	c.rings = 0
	return c


## Un muret de pierres tout autour : le bord du combat se voit
func _muret() -> void:
	var n := int(rayon * 1.7)
	var b := BoxMesh.new()
	b.size = Vector3(3.2, 1.1, 0.8)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = b
	mm.instance_count = n
	for i in n:
		var a := i * TAU / n
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI * 0.5 - a) * Basis.from_scale(Vector3(rayon * TAU / n / 3.2 * 1.06, 0.85 + 0.3 * float(i % 3 == 0), 1.0)), Vector3(cos(a), 0, sin(a)) * (rayon + 1.2) + Vector3.UP * 0.45))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Toon._toon(_pierre, b, 0.02, false, true)
	add_child(mi)


## Un balcon au-dessus du combat, pour ceux qui sont à terre
func _gradins() -> void:
	_gradin = Vector3(rayon + 9.0, 7.0, 0)
	var b := BoxMesh.new()
	b.size = Vector3(6, 0.6, 16)
	_dalle(b, Color(0.5, 0.36, 0.24), _gradin - Vector3.UP * 0.3)
	var corps := StaticBody3D.new()
	add_child(corps)
	corps.position = _gradin
	for x in [[Vector3(6, 0.6, 16), Vector3(0, -0.3, 0)], [Vector3(0.3, 1.0, 16), Vector3(-2.85, 0.5, 0)], [Vector3(0.3, 4, 16), Vector3(3, 2, 0)], [Vector3(6, 4, 0.3), Vector3(0, 2, 8)], [Vector3(6, 4, 0.3), Vector3(0, 2, -8)]]:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = x[0]
		cs.shape = bx
		cs.position = x[1]
		corps.add_child(cs)
	var barre := BoxMesh.new()
	barre.size = Vector3(0.18, 0.18, 16)
	_dalle(barre, Color(0.36, 0.24, 0.15), _gradin + Vector3(-2.85, 0.95, 0))
	var pied := BoxMesh.new()
	pied.size = Vector3(0.5, 14, 0.5)
	for z in [-7.5, -2.5, 2.5, 7.5]:
		_dalle(pied, Color(0.36, 0.24, 0.15), _gradin + Vector3(-2.7, -7.2, z))
		var p := BoxMesh.new()
		p.size = Vector3(0.16, 1.0, 0.16)
		_dalle(p, Color(0.36, 0.24, 0.15), _gradin + Vector3(-2.85, 0.45, z))


func _meuble(nom: String, p: Vector3, a: float, ech: float) -> Node3D:
	var n: Node3D = monde.poser(nom, centre() + p, a, ech)
	n.reparent(self)
	return n


## De quoi se cacher, pareil des deux côtés : personne n'est avantagé
func _obstacles(h: RandomNumberGenerator) -> void:
	var sorte := h.randi() % 3
	var r := rayon
	var l: Array = [
		[["pilier_ruine", 0.55, 0.3, 1.5], ["pilier_ruine", 0.55, 1.57, 1.5], ["pilier_ruine", 0.3, 0.9, 1.3], ["caisse", 0.62, 1.0, 2.0]],
		[["rocher_grand", 0.5, 0.0, 0.7], ["rocher_grand", 0.42, 1.25, 0.6], ["tonneau", 0.7, 0.7, 1.6], ["caisse", 0.2, 0.3, 2.0]],
		[["arche_ruine", 0.0, 0.0, 1.0], ["pilier_ruine", 0.6, 0.5, 1.5], ["caisse", 0.5, 1.4, 2.2], ["tonneau", 0.45, 1.65, 1.6]]][sorte]
	for x in l:
		var p := Vector3(cos(x[2]), 0, sin(x[2])) * r * float(x[1])
		_meuble(x[0], p, float(x[2]), x[3])
		if float(x[1]) > 0.0:
			_meuble(x[0], -p, float(x[2]) + PI, x[3])


func _camp() -> void:
	var c: Dictionary = duel.cfg.camp
	var b := Camp.banniere(c, 9.0)
	add_child(b)
	b.position = CAMP
	for x in c.batis:
		if Vector2(x[1], x[2]).length() > 31.0:
			continue                             # l'île ne porte que le cœur du village
		var n := Camp.poser(monde, self, x, centre() + CAMP + Vector3(x[1], -0.05, x[2]), c)
		if x[0] == "tour":
			_tours.append([n, randf() * 2.0])


# ---------------------------------------------------------------- les places

func _poser_boss() -> void:
	etat = "attente"
	Difficulte.regler_alertes()


func _placer() -> void:
	super()
	var v := (centre() + (CAMP if assaut() and duel.nous() == 0 else Vector3.ZERO)) - heros.global_position
	if assaut() and duel.nous() == 1:
		v = Vector3(0, 0, 1)
	heros.yaw_cam = atan2(-v.x, -v.z)
	heros._cap = heros.yaw_cam + PI
	heros.sans_lissage()


## Début de manche : chacun à sa place, tout est plein, rien ne se recharge
func placer_manche() -> void:
	var c: Combat = monde.combat
	c.relacher()
	c._interrompre()
	c.pv = c.pv_max
	c.mana = c.mana_max
	c.surcharge = 0.0
	c.bloque = 0.0
	c.repos.clear()
	c.usure.clear()
	c.talents.jauges.clear()
	c.bouclier_pv = 0.0
	c._etourdi = 0.0
	c._invuln = 0.0
	c.reste_t = 9999.0                       # « Je reste là » ne sert pas entre joueurs
	if heros.skate.sur:
		heros.skate.descendre()
	heros._tapis_t = 0.0
	_placer()
	heros.arreter_tout()
	heros.fige = true
	for n in get_tree().get_nodes_in_group("menace"):
		(n as Node).queue_free()
	for r in rivaux.values():
		if is_instance_valid(r):
			r.queue_free()
	rivaux.clear()
	for id in duel.cfg.equipes[1 - maxi(duel.nous(), 0)]:
		var k = Reseau.compagnons.get(id)
		if k != null and is_instance_valid(k):
			_rival(id, k)
	if assaut() and duel.nous() == 0:
		_rival(0, null)


func _rival(id: int, k: Compagnon) -> void:
	var r := Adversaire.new()
	add_child(r)
	if id:
		r.preparer(duel, id, k)
	else:
		r.preparer(duel, 0, null, 8.0, 0.8)
		r.position = CAMP
	rivaux[id] = r


## Notre héros est à terre : il s'écroule, puis regarde la suite du balcon
func eliminer() -> void:
	monde.combat.relacher()
	heros.fige = false
	heros.tomber()                           # se relève par « refuge » (recommencer)


func recommencer() -> void:
	if _fermee:
		return
	if duel.etat == "combat" and not bool(duel.vies.get(Reseau.moi, false)):
		heros.global_position = centre() + _gradin + Vector3(0, 0.3, (randi() % 5 - 2) * 2.0)
		heros.velocity = Vector3.ZERO
		heros.yaw_cam = PI * 0.5
		heros.pitch_cam = -0.35
		heros.sans_lissage()
		heros.pivot_cam.global_position = heros.global_position + Vector3.UP * 1.55
	elif duel.etat in ["entree", "decompte"]:
		_placer()


## Assaut : retour au combat
func revenir() -> void:
	var c: Combat = monde.combat
	c.pv = c.pv_max
	c.mana = c.mana_max
	c._invuln = 2.0
	heros.fige = false
	_placer()
	monde.ecran.flash_ecran(0.4)


func _au_balcon() -> bool:
	return duel.etat == "combat" and not bool(duel.vies.get(Reseau.moi, true)) and heros._tapis_t <= 0.0


func _physics_process(dt: float) -> void:
	if dedans != self or _fermee:
		return
	var h := heros.global_position
	heros.recul_boss = _recul()
	heros.face_boss = false
	monde.interface.invite = ""
	if _au_balcon():
		if (h - centre() - _gradin).length() > 14.0:
			recommencer()
		return
	var e := (h - centre()).slide(Vector3.UP)
	if e.length() > rayon:
		var d := e.normalized()
		heros.global_position = Vector3(centre().x + d.x * rayon, h.y, centre().z + d.z * rayon)
		heros.velocity -= d * maxf(heros.velocity.dot(d), 0.0)
	if h.y < centre().y - 5.0:
		_repecher(h)
	if assaut() and duel.etat == "combat" and duel.nous() == 0:
		_tirer(dt)


## Les tours du camp : chacune vise l'attaquant à sa portée ; le trait se voit venir et se pare
func _tirer(dt: float) -> void:
	for x in _tours:
		x[1] -= dt
		if x[1] > 0.0 or not is_instance_valid(x[0]):
			continue
		x[1] = 0.4
		var de: Vector3 = (x[0] as Node3D).global_position + Vector3.UP * 9.6
		var but := heros.global_position + Vector3.UP * 1.0
		if de.distance_to(but) > PORTEE_TOUR + 9.0:
			continue
		# une tour ne vise qu'un attaquant : le plus proche d'elle
		var pres := true
		for id in duel.cfg.equipes[0]:
			var k = Reseau.compagnons.get(id)
			if k != null and is_instance_valid(k) and duel.debout(id) and k.global_position.distance_to(de) < heros.global_position.distance_to(de):
				pres = false
		if not pres:
			continue
		x[1] = 3.2
		var t := maxf(de.distance_to(but) / 22.0, 0.5)
		Bruits.jouer(heros, "tir", de, 0.7)
		Danger.tir(self, de + (but - de).normalized() * 2.6, (but + heros.velocity.slide(Vector3.UP) * t * 0.5 - de).normalized() * 22.0, monde.combat.pv_max * COUP_TOUR, heros, Blason.couleur(int(duel.cfg.camp.teinte)).lightened(0.2), {"taille": 0.28, "force": 5.0, "guide": 0.5})


func agir() -> bool:
	return false


## Retour dans le monde
func partir() -> void:
	monde.combat.reste_t = 0.0
	heros._tapis_t = 0.0
	if not is_inside_tree():                   # on partait pendant l'ouverture
		return
	while monde.envers.occupe:
		await get_tree().process_frame
	sortir()


func ranger() -> void:
	for r in rivaux.values():
		if is_instance_valid(r):
			r.queue_free()
	rivaux.clear()
	super()
	Difficulte.regler_alertes()
