class_name Menaces
extends Node3D
## Les monstres du monde du dessus : de petits groupes propres à chaque biome vivent hors de la ville, se promènent,
## et attaquent quand le héros approche. Plus on s'éloigne de la ville, plus ils sont forts. Gemmes d'expérience.

const TABLE := {
	GenMonde.B.PRAIRIE: [["gobelin", 3.0, 2, 4], ["slime", 1.5, 1, 3], ["loup", 1.0, 1, 2], ["sanglier", 2.0, 1, 2], ["abeille", 2.4, 3, 5], ["mimique", 0.3, 1, 1]],
	GenMonde.B.FORET: [["loup", 3.0, 2, 4], ["champignon", 2.0, 2, 4], ["gobelin", 1.0, 2, 3], ["souche", 2.2, 1, 3], ["sanglier", 0.8, 1, 2], ["araignee", 1.0, 1, 2], ["abeille", 1.0, 3, 4], ["mimique", 0.4, 1, 1]],
	GenMonde.B.MARAIS: [["slime", 3.0, 2, 4], ["oeil_volant", 1.5, 1, 3], ["champignon", 0.8, 2, 3], ["crapaud", 3.0, 1, 3], ["feu_follet", 0.8, 1, 1], ["meduse", 1.8, 2, 3], ["crabe", 1.5, 1, 3]],
	GenMonde.B.DESERT: [["scorpion", 3.0, 1, 3], ["oeil_volant", 0.8, 1, 2], ["cactus", 2.6, 1, 3], ["taupe", 1.6, 1, 2], ["mimique", 0.4, 1, 1]],
	GenMonde.B.TOUNDRA: [["squelette", 3.0, 2, 4], ["loup", 1.2, 2, 3], ["bonhomme", 2.8, 1, 3], ["araignee", 2.0, 1, 2], ["mimique", 0.3, 1, 1]],
	GenMonde.B.MONTAGNE: [["cristallin", 1.5, 1, 1], ["squelette", 1.5, 1, 3], ["oeil_volant", 1.0, 2, 3], ["tortue", 1.8, 1, 1], ["chauve_souris", 1.8, 2, 4], ["taupe", 1.8, 1, 3], ["mimique", 0.3, 1, 1]],
	GenMonde.B.ENCHANTEE: [["champignon", 2.0, 3, 5], ["cristallin", 1.0, 1, 2], ["oeil_volant", 1.3, 2, 3], ["feu_follet", 2.6, 1, 3], ["meduse", 2.4, 2, 4], ["mimique", 0.4, 1, 1]],
}

var gen: GenMonde
var heros: Heros
var combat: Combat
var magie: Magie
var actif := true
var _t := 0.0
var _gemmes: Array = []                # [nœud, vitesse, xp, aimantée]
var _modele_gemme: PackedScene


func preparer(g: GenMonde, h: Heros, c: Combat, m: Magie) -> void:
	gen = g
	Danger.relief = g
	heros = h
	combat = c
	magie = m
	for n in get_children():
		n.queue_free()
	_gemmes.clear()
	_t = 2.0


## Niveau des monstres : la distance à la ville, tempérée par le niveau du héros
func niveau(p: Vector3) -> int:
	var loin := maxf(Vector2(p.x, p.z).length() - GenMonde.R_VILLE, 0.0) / 110.0
	return clampi(int(1.0 + loin + Reseau.niveau(0, combat.niveau_heros()) * 0.35), 1, Specialites.NIVEAU_MAX)


func apparaitre(esp: String, p: Vector3, niv: int, eveil := 20.0, elite := "") -> Monstre:
	var m := Monstre.new()
	m.horde = self
	m.monde = gen
	m.eveil = eveil
	m.magie = magie
	add_child(m)
	m.preparer(esp, niv, heros)
	m.global_position = Vector3(p.x, gen.hauteur(p.x, p.z) + 0.15, p.z)
	m.maison = m.global_position
	m.floor_max_angle = deg_to_rad(58.0)
	m.floor_snap_length = 0.5
	m.vaincu.connect(combat.ennemi_vaincu)
	if elite != "":
		Elite.de(m, elite)
	var fin := m.pantin.scale
	m.pantin.scale = fin * 0.05
	m.create_tween().tween_property(m.pantin, "scale", fin, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Reseau.naitre(m)
	return m


## Une gelée vaincue se sépare en deux petites
func diviser(m: Monstre) -> void:
	for i in 2:
		var p := m.global_position + Vector3(0.7 if i else -0.7, 0, randf_range(-0.4, 0.4))
		var f := apparaitre("slime", p, m.niveau, m.eveil)
		f.petit = true
		if m.has_meta("mission"):
			f.set_meta("mission", true)
		get_tree().call_group("missions", "renfort", m, f)
		f.alerte = true
		f.pv_max = m.pv_max * (0.35 if m.elite == null else 0.18)
		f.pv = f.pv_max
		f._xp *= 0.4
		f._vitesse *= 1.1
		f._degats *= 0.6
		f.scale = Vector3.ONE * 0.58


func _physics_process(dt: float) -> void:
	_maj_gemmes(dt)
	if not Reseau.dirige_zone(0):
		return                             # un autre joueur décide de ce qui apparaît ici
	if not _file.is_empty() and Engine.get_physics_frames() % 4 == 0:
		apparaitre.callv(_file.pop_front())
	_t -= dt
	if _t > 0.0 or not actif:
		return
	_t = 0.7
	var o := Reseau.un_heros(0, heros).global_position
	var n := 0
	for m in get_tree().get_nodes_in_group("monstres"):
		if m.has_meta("sanctuaire") or m.has_meta("premiers_pas"):
			continue
		var mp := (m as Node3D).global_position
		if not m.has_meta("mission") and not (m is Boss) and Vector2(mp.x, mp.z).length() < GenMonde.R_VILLE + 10.0:
			m.queue_free()
			continue
		var d := Reseau.proche(mp, 0, heros)
		if m.has_meta("mission") and d < 260.0:
			continue                         # une mission le garde
		if d > 130.0 or mp.y < -40.0:
			m.queue_free()
		elif mp.distance_to(o) < 130.0:
			n += 1
	if n >= int(Qualite.v("monstres")):
		return
	for essai in 8:
		var a := randf() * TAU
		var p := o + Vector3(cos(a), 0, sin(a)) * randf_range(38.0, 95.0)
		if Vector2(p.x, p.z).length() < GenMonde.R_VILLE + 45.0 or absf(p.x) > 660.0 or absf(p.z) > 660.0 or Reseau.proche(p, 0, heros) < 36.0 or Reseau.clans.abrite(p):
			continue
		if gen.hauteur(p.x, p.z) < GenMonde.NIVEAU_EAU + 0.6 or gen.pente(p.x, p.z) > 0.7:
			continue
		# jamais juste devant les yeux du joueur
		var cam := get_viewport().get_camera_3d()
		if cam and cam.is_position_in_frustum(p) and p.distance_to(o) < 60.0:
			continue
		if gen.marque[gen.idx(p.x, p.z)] == 4:
			if randf() < 0.5:
				_groupe("epouvantail", p, 1)
				if randf() < 0.6:
					_groupe("corbeau", p, randi_range(2, 3))
				return
		if gen.hauteur(p.x, p.z) < GenMonde.NIVEAU_EAU + 1.6 and randf() < 0.45:
			_groupe("crabe", p, randi_range(1, 3))      # au bord de l'eau
			return
		var table: Array = TABLE[gen.biome_en(p.x, p.z)]
		var tot := 0.0
		for e in table:
			tot += float(e[1])
		var r := randf() * tot
		for e in table:
			r -= float(e[1])
			if r <= 0.0:
				_groupe(e[0], p, randi_range(e[2], e[3]))
				return


var _file: Array = []                    # monstres à faire apparaître, un par pas : un groupe entier ferait sauter une image


## Le genre d'élite qui mène ce groupe, ou rien
func _meneur(niv: int) -> String:
	return String(Elite.SORTES.keys()[randi() % Elite.SORTES.size()]) if niv >= 3 and randf() < float(Difficulte.d().elite) else ""


func _groupe(esp: String, p: Vector3, n: int) -> void:
	n += int(Difficulte.d().groupe) if not esp in ["epouvantail", "mimique"] else 0
	var chef := _meneur(niveau(p))
	for i in n:
		var q := p + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)) if n > 1 else p
		if gen.hauteur(q.x, q.z) > GenMonde.NIVEAU_EAU + 0.4:
			_file.append([esp, q, niveau(q), 9.0 if esp == "epouvantail" else 20.0, chef])
			chef = ""


func gemme(pos: Vector3, xp: float) -> void:
	if _modele_gemme == null:
		_modele_gemme = load("res://assets/arsenal/lowpoly/gemme.glb")
	var g: Node3D = _modele_gemme.instantiate()
	add_child(g)
	g.global_position = pos + Vector3.UP * 0.5
	g.scale = Vector3.ONE * (1.3 + minf(xp / 25.0, 1.6))
	_gemmes.append([g, Vector3(randf_range(-2, 2), 5.0, randf_range(-2, 2)), xp * (3.0 if Partie.rapide else 1.0), false, 0.0])


func _maj_gemmes(dt: float) -> void:
	var but := heros.global_position + Vector3.UP * 0.9
	var aimant := 14.0 if combat.syn("corps+metier") else 5.0
	for e in _gemmes.duplicate():
		var g: Node3D = e[0]
		e[4] += dt
		if not is_instance_valid(g) or e[4] > 90.0:
			if is_instance_valid(g):
				g.queue_free()
			_gemmes.erase(e)
			continue
		g.rotation.y += dt * 4.0
		var d := g.global_position.distance_to(but)
		if d < aimant and e[4] > 0.45:
			e[3] = true
		if e[3]:
			e[1] = (e[1] as Vector3).lerp((but - g.global_position).normalized() * (18.0 + e[4]), 1.0 - exp(-dt * 9.0))
			if d < 0.8:
				combat.gagner_xp(e[2])
				Bruits.jouer(heros, "gemme", but)
				Vfx.gerbe(self, g.global_position, "magie", 6, 0.3, Color(0.4, 0.9, 1.0))
				g.queue_free()
				_gemmes.erase(e)
				continue
		else:
			var sol := Danger.sol(g.global_position.x, g.global_position.z) + 0.45
			e[1].y -= 16.0 * dt
			if g.global_position.y < sol and e[1].y < 0.0:
				g.global_position.y = sol
				e[1] = Vector3(e[1].x * 0.4, -e[1].y * 0.35, e[1].z * 0.4)
		g.global_position += e[1] * dt
