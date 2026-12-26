class_name Repaires
extends Node3D
## Les repaires des sept gros boss : un par biome, toujours au même endroit pour un même monde, signalés par une tête de
## mort sur la carte. Le boss y dort ; vaincu, il ne revient qu'après un moment. Le premier battu donne le grappin.

const RETOUR := 600.0                    # secondes avant qu'un boss vaincu revienne

var monde: Node
var lieux := {}                          # boss -> Vector3 (absent si ce monde n'a pas son biome)
var vivants := {}                        # boss -> Boss
var _morts := {}                         # boss -> temps avant son retour
var _t := 0.0


## Emplacements : appelé avec les bâtiments, avant la végétation (la clairière reste dégagée)
func choisir(m: Node) -> void:
	monde = m
	lieux.clear()
	_morts.clear()
	for id in vivants:
		if is_instance_valid(vivants[id]):
			vivants[id].queue_free()
	vivants.clear()
	var gen: GenMonde = m.gen
	var rng := RandomNumberGenerator.new()
	rng.seed = gen.graine + 913
	var pris: Array = []
	for id in Boss.FICHES:
		var f: Dictionary = Boss.FICHES[id]
		var mieux := Vector2.INF
		var note := -INF
		for essai in 2600:
			var p := Vector2(rng.randf_range(-640, 640), rng.randf_range(-640, 640))
			if p.length() < 230.0 or gen.biome_en(p.x, p.y) != f.biome:
				continue
			var h := gen.hauteur(p.x, p.y)
			if h < GenMonde.NIVEAU_EAU + 0.8:
				continue
			var ok := true
			for q in pris:
				ok = ok and q.distance_to(p) > 130.0
			for q in m._lieux:
				ok = ok and q.distance_to(p) > 90.0
			if not ok:
				continue
			# la plus plate des clairières, et toujours dans le bon biome alentour
			var ecart := 0.0
			var dedans := 0
			for k in 16:
				var a := k * TAU / 8.0
				var loin := 16.0 if k < 8 else 32.0
				var h2 := gen.hauteur(p.x + cos(a) * loin, p.y + sin(a) * loin) if k < 8 else lerpf(h, gen.hauteur(p.x + cos(a) * loin, p.y + sin(a) * loin), 0.5)
				ecart = maxf(ecart, absf(h2 - h) + (12.0 if h2 < GenMonde.NIVEAU_EAU + 0.2 else 0.0))
				dedans += int(gen.biome_en(p.x + cos(a) * loin, p.y + sin(a) * loin) == f.biome)
			var n := dedans * 0.6 - ecart - p.length() * (0.006 if f.niveau < 9 else -0.003)
			if n > note:
				note = n
				mieux = p
		if mieux != Vector2.INF:
			pris.append(mieux)
			lieux[id] = Vector3(mieux.x, gen.hauteur(mieux.x, mieux.y), mieux.y)
			m._batis.append([mieux, 68.0 if id == "ryu" else 52.0, true])


## Décor : le héros sait qu'il entre chez quelqu'un
func decorer() -> void:
	for id in lieux:
		var c: Vector3 = lieux[id]
		var nom: String = Boss.FICHES[id].decor
		var vers := Vector2(-c.x, -c.z).normalized()            # l'entrée regarde la ville
		var a0 := atan2(vers.x, vers.y)
		if nom.begins_with("torii"):
			for k in 3:
				var p := Vector2(c.x, c.z) + vers * (48.0 + k * 15.0)
				_poser(nom, p, a0, 3.4 - k * 0.3)
		elif nom == "os_geant":
			for k in 3:
				_poser(nom, Vector2(c.x, c.z) + vers.rotated(1.3 + k * 1.7) * 46.0, a0 + k * 2.0, 2.8 + 0.6 * k)
		else:
			for k in 6:
				_poser(nom, Vector2(c.x, c.z) + vers.rotated(0.45 + k * (TAU - 0.9) / 5.0) * 46.0, a0 + PI + 0.45 + k, 2.3 + 0.4 * (k % 3))


func _poser(nom: String, p: Vector2, rot: float, ech: float) -> void:
	var h: float = monde.gen.hauteur(p.x, p.y)
	if h > GenMonde.NIVEAU_EAU - 0.5:
		monde.poser(nom, Vector3(p.x, h - 0.25, p.y), rot, ech)


func vaincu(id: String) -> bool:
	return monde.combat.boss_vaincus.has(id)


func present(id: String) -> bool:
	return not _morts.has(id) and not pour_de_bon(monde, id)


## Un boss battu ne revient plus (demandé par le créateur) : on le retrouve dans la galerie. Sauf en ligne, où les autres ne l'ont
## peut-être pas battu, en mode développeur, et pour les combats de l'histoire qui se rejouent autrement.
static func pour_de_bon(m: Monde, id: String) -> bool:
	return m.combat.boss_vaincus.has(id) and not Reseau.actif and not Partie.libre() and not id in ["lune", "soleil", "nuit"]


func _process(dt: float) -> void:
	for id in _morts.keys():
		_morts[id] -= dt
		if _morts[id] <= 0.0:
			_morts.erase(id)
	_t -= dt
	if _t > 0.0 or monde == null or monde.heros == null or not (monde.menaces.actif or not vivants.is_empty()):
		return
	_t = 0.5
	monde.heros.face_boss = vivants.values().any(func(x): return is_instance_valid(x) and x.etat == "combat")
	if not Reseau.dirige_zone(0):
		return
	for id in lieux:
		var d := Reseau.proche(lieux[id], 0, monde.heros)
		var b = vivants.get(id)
		if b != null and not is_instance_valid(b):
			vivants.erase(id)
			b = null
		# visible de loin : on l'aperçoit au-dessus des arbres avant d'arriver chez lui
		if b == null and d < 260.0 and present(id) and monde.menaces.actif:
			appeler(id)
		elif b != null and d > 330.0 and not b.mort:
			b.queue_free()
			vivants.erase(id)


func appeler(id: String) -> Boss:
	var seul := Arene.a_la_sienne(id)
	var b: Boss = BossGeant.new() if seul and id == "ryu" else Boss.creer(id)
	b.horde = monde.menaces
	b.monde = monde.gen
	b.magie = monde.combat.magie
	b.maison = (lieux[id] as Vector3) + Vector3.UP * 0.1
	b.set_meta("sanctuaire", true)         # Menaces ne le compte pas et ne l'efface pas
	# son niveau suit celui du héros s'il l'a dépassé (un boss déjà battu revient plus fort)
	var niv := int(Boss.FICHES[id].niveau) + int(monde.combat.boss_vaincus.get(id, 0)) * 3
	monde.menaces.add_child(b)
	b.global_position = b.maison
	b.preparer(id, niv, monde.heros)
	if seul:
		b.porte = Arene.seuil.bind(monde, id, b)
		if b is BossGeant:
			_coucher(b)
	Reseau.naitre(b)
	b.vaincu.connect(monde.combat.ennemi_vaincu)
	b.vaincu.connect(_battu.bind(id))
	b.reveille.connect(func(x: Boss):
		monde.interface.annoncer(String(x.fiche.nom).to_upper(), x.fiche.couleur, String(x.fiche.titre).to_upper()))
	b.enrage.connect(func(x: Boss): monde.ecran.message("%s s'enrage !" % x.fiche.nom, x.fiche.couleur))
	vivants[id] = b
	return b


## Le dragon noir dort sous la montagne : on n'en voit qu'une bosse, au fond de la clairière. Elle respire.
func _coucher(b: BossGeant) -> void:
	var c: Vector3 = b.maison
	var vers := Vector3(-c.x, 0, -c.z).normalized()
	var t := vers.cross(Vector3.UP)
	var l := PackedVector3Array()
	var o := c - vers * 46.0
	var x := -230.0
	while l.size() < int(BossGeant.N * BossGeant.ECART / BossGeant.PAS) + 14:
		l.append(o + t * x + Vector3.UP * (24.0 - 70.0 * pow(absf(x) / 130.0, 2.0)))
		var pente := 140.0 * x / (130.0 * 130.0)
		x += BossGeant.PAS / sqrt(1.0 + pente * pente)
	b._onde = 0.0
	b._onde_but = 0.0
	b.poser_sur(l)


## Vaincu dans son arène : son repaire se vide pour un temps
func vider_apres(id: String) -> void:
	if lieux.has(id):
		_morts[id] = RETOUR
		if is_instance_valid(vivants.get(id)):
			vivants[id].queue_free()
		vivants.erase(id)
	elif monde.envers.rondes and monde.envers.rondes.repaires.has(id):
		monde.envers.rondes._vides[id] = Rondes.RETOUR_BOSS


func _battu(_c: Cible, id: String) -> void:
	_morts[id] = RETOUR
	vivants.erase(id)
	recompenser(id)


## Victoire sur un boss, d'en haut ou d'en bas
func recompenser(id: String) -> void:
	var f := Boss.fiche_de(id)
	var c: Combat = monde.combat
	var ou: Vector3 = lieux.get(id, monde.envers.rondes.repaires.get(id, monde.heros.global_position) if monde.envers.rondes else monde.heros.global_position)
	if Reseau.actif and monde.heros.global_position.distance_to(ou) > 180.0:
		return                              # d'autres l'ont battu, loin d'ici
	var premier := c.boss_vaincus.is_empty()
	c.boss_vaincus[id] = int(c.boss_vaincus.get(id, 0)) + 1
	if not id in ["lune", "soleil", "nuit"]:
		Reseau.clans.exploit(3)
	c.pv = c.pv_max
	c.mana = c.mana_max
	c.sauver()
	if id in ["lune", "soleil", "nuit"]:
		return                              # on ne les a pas battus, on les a couchés : pas de fanfare (Envers.lune_vaincue, ArenaSoleil)
	monde.ecran.hitstop(0.25)
	monde.ecran.flash_ecran(0.4)
	Bruits.jouer(monde.heros, "victoire", monde.heros.global_position, 1.0, 2.0)
	monde.interface.annoncer("BOSS VAINCU", f.couleur, String(f.nom).to_upper())
	if premier:
		get_tree().create_timer(4.2).timeout.connect(func():
			if is_instance_valid(monde):
				monde.debloquer_grappin())
