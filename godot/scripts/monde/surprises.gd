class_name Surprises
extends Node3D
## Ce qui détourne du chemin, dans le monde du dessus, seul : des coffres bien cachés, un colporteur de passage, une bête immense au
## loin, une étoile qui tombe ; et deux arches de pierre, chacune sur un boss que l'histoire ne réclame pas.
## Les coffres et les arches dépendent de la graine du monde ; le reste arrive toutes les quelques minutes, jamais deux fois de suite.

const COFFRES := 16
const TINTE := 30.0                      # le coffre se laisse entendre
const ENTRE := [170.0, 300.0]            # secondes entre deux surprises
const ARCHES := {"meduse": "arche_ruine", "titan": "arche_ruine"}
const OFFRES := {
	"carte": ["Une carte au trésor", "Un coffre que personne n'a trouvé. Je t'ai mis un point dessus. Moi, j'ai mal au dos."],
	"gourde": ["Une gorgée de sa gourde", "Doucement. Doucement ! Bon. Au moins, tu tiens debout."],
	"grelot": ["Un grelot de colère", "Tant qu'il sonne, tu frappes plus fort. Il sonne cinq minutes. Après, c'est juste un grelot."],
}

var monde: Monde
var trouves := {}                        # numéro du coffre -> vrai
var places: Array[Vector3] = []
var arches := {}                         # id du boss -> place
var grelot := 0.0
var quoi := ""                           # la surprise en cours
var _coffres := {}
var _attente := 200.0
var _derniere := ""
var _fin := 0.0
var _ou := Vector3.ZERO
var _colporteur: Habitant
var _bete: Animal
var _pas := 0.0
var _astre: Node3D
var _garde: Monstre
var _venu := false
var _tinte := 0.0
var _pres := -1
var _arche := ""
var portes := {}                         # entrées des niveaux secrets (Secret) -> place
var _porte := ""
var _coups := 0                          # frappés à la porte
var _immobile := 0.0                     # devant le visage de pierre
var _devine := {}
var _paup: Array = []


func preparer(m: Monde) -> void:
	monde = m
	for x in m.combat.coffres:
		trouves[int(x)] = true
	var gen := m.gen
	var r := RandomNumberGenerator.new()
	r.seed = gen.graine + 4242
	var libre := func(p: Vector2, loin: float) -> bool:
		if gen.hauteur(p.x, p.y) < GenMonde.NIVEAU_EAU + 0.5 or gen.pente(p.x, p.y) > 0.4 or gen.marque[gen.idx(p.x, p.y)] != 0:
			return false
		var ici := Vector3(p.x, gen.hauteur(p.x, p.y), p.y)
		for id in m.repaires.lieux:
			if (m.repaires.lieux[id] as Vector3).distance_to(ici) < 60.0:
				return false
		for x: Array in m.mines.lieux.values() + m.mines.plantees.values():
			if (x[0] as Vector3).distance_to(ici) < 45.0:
				return false
		if m._lieux.any(func(q: Vector2) -> bool: return q.distance_to(p) < 30.0):
			return false
		return not places.any(func(q: Vector3) -> bool: return q.distance_to(ici) < loin) and not arches.values().any(func(q: Vector3) -> bool: return q.distance_to(ici) < 50.0)
	for id: String in ARCHES:
		for essai in 3000:
			var p := Vector2.from_angle(r.randf() * TAU) * r.randf_range(230.0, 430.0)
			if gen.pente(p.x, p.y) < 0.16 and libre.call(p, 50.0) and arches.values().all(func(q: Vector3) -> bool: return Vector2(q.x, q.z).distance_to(p) > 260.0):
				arches[id] = Vector3(p.x, gen.hauteur(p.x, p.y), p.y)
				_batir_arche(id)
				break
	for essai in 6000:
		if places.size() >= COFFRES:
			break
		var p := Vector2.from_angle(r.randf() * TAU) * r.randf_range(GenMonde.R_VILLE + 30.0, 560.0)
		if libre.call(p, 70.0):
			places.append(Vector3(p.x, gen.hauteur(p.x, p.y), p.y))
	for id: String in Secret.FICHES:
		for essai in 4000:
			var p := Vector2.from_angle(r.randf() * TAU) * r.randf_range(170.0, 520.0)
			if gen.pente(p.x, p.y) < 0.2 and libre.call(p, 35.0) and portes.values().all(func(q: Vector3) -> bool: return Vector2(q.x, q.z).distance_to(p) > 200.0):
				portes[id] = Vector3(p.x, gen.hauteur(p.x, p.y), p.y)
				var n := Secret.entree(id)
				add_child(n)
				n.global_position = portes[id]
				n.rotation.y = r.randf() * TAU
				if id == "regard":
					n.position.y -= 0.5
					_paup = n.get_children().slice(-1) + [n.get_child(n.get_child_count() - 4)]
				break


## Un boss de l'histoire battu ne revient plus chez lui. S'il a d'autres formes, une arche se dresse à la place : c'est nous qui l'appelons.
func _arches_des_vaincus() -> void:
	for id: String in Formes.LISTE:
		if not arches.has(id) and monde.repaires.lieux.has(id) and Repaires.pour_de_bon(monde, id):
			arches[id] = monde.repaires.lieux[id]
			_batir_arche(id)


func _batir_arche(id: String) -> void:
	var n: Node3D = (monde._scene(ARCHES.get(id, "arche_ruine")) as PackedScene).instantiate()
	Toon.appliquer(n, 0.02, false)
	add_child(n)
	n.global_position = arches[id]
	n.scale = Vector3.ONE * 1.6
	n.rotation.y = atan2(-arches[id].x, -arches[id].z)
	var voile := MeshInstance3D.new()        # un voile de lumière à la couleur du boss
	voile.mesh = Reveil._tube(1.5, 0.08, 1.5, 24)
	voile.material_override = Vfx.mat_lumiere(Boss.fiche_de(id).couleur, 0.45)
	voile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(voile)
	voile.global_position = arches[id] + Vector3.UP * 0.12
	var trait_ := MeshInstance3D.new()
	trait_.mesh = Reveil._tube(0.35, 46.0, 0.05, 10)
	trait_.material_override = Vfx.mat_lumiere(Boss.fiche_de(id).couleur, 0.22)
	trait_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trait_)
	trait_.global_position = arches[id] + Vector3.UP * 23.0


# ---------------------------------------------------------------- à chaque instant

func _calme() -> bool:
	return monde and monde.heros and monde.envers and not monde.en_bas and Arene.dedans == null and not monde.envers.occupe and not Partie.galerie and not Reseau.actif and monde.combat.mort == null


func _process(dt: float) -> void:
	grelot = maxf(grelot - dt, 0.0)
	visible = monde != null and monde.envers != null and not monde.en_bas and Arene.dedans == null
	if not _calme():
		return
	var h: Vector3 = monde.heros.global_position
	_voir_coffres(h, dt)
	_arches_des_vaincus()
	_arche = ""
	for id: String in arches:
		if (arches[id] as Vector3).distance_to(h) < 5.5:
			_arche = id
	_voir_portes(h, dt)
	if quoi != "":
		_fin -= dt
		call("_vivre_" + quoi, dt, h)
		if _fin <= 0.0 and quoi != "":
			finir()
		return
	if monde.premiers_pas or monde.ecran_ouvert() or Vector2(h.x, h.z).length() < GenMonde.R_VILLE:
		return                                # en ville, il n'arrive rien d'extraordinaire
	_attente -= dt
	if _attente <= 0.0:
		var l := ["colporteur", "geant", "etoile"].filter(func(x: String) -> bool: return x != _derniere)
		commencer(l[randi() % l.size()])


func commencer(nom: String) -> bool:
	finir()
	if not call("_naitre_" + nom, monde.heros.global_position):
		_attente = 20.0
		return false
	quoi = nom
	_derniere = nom
	return true


func finir() -> void:
	quoi = ""
	_attente = randf_range(ENTRE[0], ENTRE[1])
	if is_instance_valid(_colporteur):
		monde.habitants.passants.erase(_colporteur)
		if monde.habitants.proche == _colporteur:
			monde.habitants.proche = null
		_fumee(_colporteur.global_position)
		_colporteur.queue_free()
	for n in [_bete, _astre]:
		if is_instance_valid(n):
			n.queue_free()
	_colporteur = null
	_bete = null
	_astre = null


func _fumee(p: Vector3) -> void:
	Vfx.gerbe(monde.sorts, p + Vector3.UP, "fumee", 26, 1.2)


## Un endroit plat et sec, à cette distance du héros, plutôt devant lui
func _place(h: Vector3, d: float) -> Vector3:
	var av: Vector3 = (-monde.cam.global_basis.z).slide(Vector3.UP).normalized()
	for i in 40:
		var q := h + av.rotated(Vector3.UP, (i + 1) / 2 * (0.3 if i % 2 else -0.3)) * d * randf_range(0.85, 1.15)
		if absf(q.x) < 640.0 and absf(q.z) < 640.0 and Vector2(q.x, q.z).length() > GenMonde.R_VILLE + 8.0 and monde.gen.hauteur(q.x, q.z) > GenMonde.NIVEAU_EAU + 0.4 and monde.gen.pente(q.x, q.z) < 0.35:
			return Vector3(q.x, monde.gen.hauteur(q.x, q.z), q.z)
	return Vector3.INF


# ---------------------------------------------------------------- les entrées des niveaux secrets

## Ni balise ni repère : une phrase, la première fois qu'on passe à côté. Chaque entrée apprend déjà la règle de ce qu'elle cache.
func _voir_portes(h: Vector3, dt: float) -> void:
	var avant := _porte
	_porte = ""
	for id: String in portes:
		var d := (portes[id] as Vector3).distance_to(h)
		if d < 45.0 and not _devine.has(id) and not monde.combat.secrets.has(id):
			_devine[id] = true
			monde.ecran.message({"noir": "Une porte, par ici. Sans maison autour.", "haut": "Il y a du vent, tout près. Il vient d'en bas.", "regard": "On te regarde. Ou bien on fait semblant de dormir."}[id], Secret.FICHES[id].couleur)
		if d < (3.2 if id != "regard" else 7.0):
			_porte = id
	if _porte != avant:
		_coups = 0
		_immobile = 0.0
	if _porte == "regard":
		_immobile = _immobile + dt if monde.heros.velocity.slide(Vector3.UP).length() < 0.4 else 0.0
	for p in _paup:
		(p as Node3D).scale.y = move_toward((p as Node3D).scale.y, 0.05 if _porte == "regard" and _immobile > 3.0 else 1.0, dt * 3.0)


# ---------------------------------------------------------------- les coffres

func _voir_coffres(h: Vector3, dt: float) -> void:
	_pres = -1
	_tinte -= dt
	for i in places.size():
		if trouves.has(i):
			continue
		var d := places[i].distance_to(h)
		if d < 90.0 and not _coffres.has(i):
			_coffres[i] = _coffre(places[i], i)
		elif d > 120.0 and _coffres.has(i):
			(_coffres[i] as Node3D).queue_free()
			_coffres.erase(i)
		if d < TINTE and _tinte <= 0.0:       # plus on approche, plus il tinte vite
			_tinte = lerpf(0.7, 3.0, d / TINTE)
			Bruits.jouer(monde.heros, "gemme", places[i], 1.5, 4.0)
			Vfx.gerbe(monde.sorts, places[i] + Vector3.UP * 0.8, "etincelles", 8, 0.5, Color(1.0, 0.85, 0.4))
		if d < 2.8:
			_pres = i


func _coffre(p: Vector3, i: int) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.global_position = p
	n.rotation.y = i * 1.7
	var bois := StandardMaterial3D.new()
	bois.albedo_color = Color(0.45, 0.26, 0.13)
	var or_ := Reveil._metal(Color(1.0, 0.75, 0.28), 0.5, 0.35)
	for x in [[Reveil._boite(1.1, 0.55, 0.7), bois, Vector3(0, 0.28, 0)], [Reveil._boite(1.16, 0.26, 0.76), bois, Vector3(0, 0.7, 0)],
			[Reveil._boite(1.2, 0.08, 0.8), or_, Vector3(0, 0.56, 0)], [Reveil._boite(0.12, 0.88, 0.8), or_, Vector3(0.4, 0.42, 0)], [Reveil._boite(0.12, 0.88, 0.8), or_, Vector3(-0.4, 0.42, 0)],
			[Reveil._boite(0.2, 0.24, 0.1), or_, Vector3(0, 0.55, 0.4)]]:
		var mi := MeshInstance3D.new()
		mi.mesh = x[0]
		mi.material_override = x[1]
		n.add_child(mi)
		mi.position = x[2]
	Toon.appliquer(n, 0.015, false)
	return n


func _ouvrir(i: int) -> void:
	trouves[i] = true
	var c := monde.combat
	c.coffres = trouves.keys()
	var p := places[i]
	if _coffres.has(i):
		(_coffres[i] as Node3D).queue_free()
		_coffres.erase(i)
	Vfx.gerbe(monde.sorts, p + Vector3.UP * 0.6, "etincelles", 70, 1.6, Color(1.0, 0.8, 0.3))
	Vfx.onde(monde.sorts, p + Vector3.UP * 0.3, Color(1.0, 0.8, 0.3), 5.0, 0.5)
	Bruits.jouer(monde.heros, "victoire", p, 1.4, -4.0)
	c.gagner_xp(140.0 + 45.0 * c.niveau_heros())
	c.calculer_stats(false)
	c.soigner(c.pv_max * 0.5)
	monde.interface.annoncer("COFFRE %d SUR %d" % [trouves.size(), places.size()], Color(1.0, 0.8, 0.3), "Ta vie maximum monte de 1 %")
	c.sauver()


func mult_vie() -> float:
	return 1.0 + 0.01 * trouves.size()


func mult_degats() -> float:
	return 1.25 if grelot > 0.0 else 1.0


# ---------------------------------------------------------------- le colporteur

func _naitre_colporteur(h: Vector3) -> bool:
	var p := _place(h, 34.0)
	if p == Vector3.INF:
		return false
	_colporteur = Habitant.new().preparer("colporteur", {"nom": "Ambroise", "modele": "vieil", "couleur": Color(1.0, 0.75, 0.3), "voix": 210.0, "action": _marchander}, monde.gen)
	monde.habitants.add_child(_colporteur)
	_colporteur.global_position = p
	_colporteur.poste = p
	_colporteur.face = atan2(h.x - p.x, h.z - p.z)
	_colporteur.rotation.y = _colporteur.face
	monde.habitants.passants.append(_colporteur)
	var ch: Node3D = (monde._scene("charrette") as PackedScene).instantiate()
	Toon.appliquer(ch, 0.02, false)
	_colporteur.add_child(ch)
	ch.position = Vector3(1.9, 0, -0.9)
	_fumee(p)
	_fin = 150.0
	Bruits.jouer(monde.heros, "sonnette", p, 1.6, 8.0)
	monde.interface.message("Une clochette, tout près : un colporteur s'est arrêté", Color(1.0, 0.85, 0.5))
	return true


func _vivre_colporteur(_dt: float, h: Vector3) -> void:
	if not is_instance_valid(_colporteur) or (_colporteur.global_position.distance_to(h) > 150.0):
		finir()


func _marchander() -> void:
	var d := monde.dialogue
	d.dire(["Ambroise, colporteur. Je vends de tout, et je n'accepte pas l'argent : on en fait quoi, ici ?", "Choisis une chose. Une seule. Après je replie, j'ai quelqu'un à voir qui n'existe pas encore."], func() -> void:
		var l := []
		for x: String in OFFRES:
			if x != "carte" or trouves.size() < places.size():
				l.append([OFFRES[x][0], func() -> void:
					_donner(x)
					d.dire([OFFRES[x][1]], func() -> void:
						d.fermer()
						finir())])
		l.append(["Rien, merci", d.fermer])
		d.choisir(l))


func _donner(x: String) -> void:
	var c := monde.combat
	match x:
		"carte":
			var mieux := Vector3.INF
			for i in places.size():
				if not trouves.has(i) and (mieux == Vector3.INF or places[i].distance_to(monde.heros.global_position) < mieux.distance_to(monde.heros.global_position)):
					mieux = places[i]
			if mieux != Vector3.INF:
				monde.trame.fil.poser(Vector2(mieux.x, mieux.z), 0.0)
		"gourde":
			c.pv = c.pv_max
			c.mana = c.mana_max
			c.repos.clear()
			c.talents.vider()
		"grelot":
			grelot = 300.0
	Bruits.jouer(monde.heros, "gemme", monde.heros.global_position, 1.0, 6.0)
	c.change.emit()


# ---------------------------------------------------------------- la bête immense

func _naitre_geant(h: Vector3) -> bool:
	var r := RandomNumberGenerator.new()
	r.randomize()
	var av: Vector3 = (-monde.cam.global_basis.z).slide(Vector3.UP).normalized()
	_bete = Animal.new()
	add_child(_bete)
	_bete.preparer(["cerf", "ours", "renard"][r.randi() % 3], monde.gen, monde.heros, r)
	_bete.pilote = true
	_bete.scale = Vector3.ONE * 80.0
	_bete.remove_from_group("animaux")
	for mi in _bete.find_children("*", "GeometryInstance3D", true, false):
		(mi as GeometryInstance3D).transparency = 0.35
		(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cote := av.cross(Vector3.UP) * (1.0 if r.randf() < 0.5 else -1.0)
	_bete.global_position = _au_sol(h + av * 290.0 - cote * 260.0)
	_ou = cote
	_bete.rotation.y = atan2(cote.x, cote.z)
	_fin = 75.0
	_pas = 0.0
	monde.interface.message("Le sol tremble. Quelque chose d'immense passe au loin", Color(0.8, 0.85, 1.0))
	return true


func _au_sol(p: Vector3) -> Vector3:
	return Vector3(p.x, maxf(monde.gen.hauteur(clampf(p.x, -690.0, 690.0), clampf(p.z, -690.0, 690.0)), GenMonde.NIVEAU_EAU) - 1.0, p.z)


func _vivre_geant(dt: float, h: Vector3) -> void:
	var p := _au_sol(_bete.global_position + _ou * 8.0 * dt)
	p.y = lerpf(_bete.global_position.y, p.y, 1.0 - exp(-dt * 0.8))
	_bete.global_position = p
	_bete.pantin.visible = true
	_bete.trotter(1.1, dt * 0.14)            # à cette taille, chaque pas prend son temps
	_pas -= dt
	if _pas <= 0.0:
		_pas = 1.9
		var d := p.distance_to(h)
		Bruits.jouer(monde.heros, "boum", h + (p - h).normalized() * 40.0, 0.5, -6.0)
		monde.ecran.secousse(clampf(30.0 / d, 0.05, 0.3))
	if Vector2(p.x - h.x, p.z - h.z).length() < 85.0:      # qui la rejoint la voit se défaire en lumière
		for i in 14:
			Vfx.gerbe(monde.sorts, p + Vector3(randf_range(-30, 30), randf_range(5, 60), randf_range(-30, 30)), "magie", 40, 7.0, Color(0.75, 0.85, 1.0))
		monde.interface.annoncer("ELLE T'A VU", Color(0.75, 0.85, 1.0), "Puis il n'y a plus eu que la lumière")
		Bruits.jouer(monde.heros, "niveau", h, 0.7, 4.0)
		monde.combat.gagner_xp(260.0 + 60.0 * monde.combat.niveau_heros())
		finir()


# ---------------------------------------------------------------- l'étoile tombée

func _naitre_etoile(h: Vector3) -> bool:
	var p := _place(h, 95.0)
	if p == Vector3.INF:
		return false
	_ou = p
	_astre = Node3D.new()
	add_child(_astre)
	_astre.global_position = p
	var or_ := Color(1.0, 0.88, 0.5)
	var b := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.7
	s.height = 1.4
	b.mesh = s
	b.material_override = Vfx.mat_lumiere(or_ * 1.6)
	_astre.add_child(b)
	b.position.y = 1.1
	var f := MeshInstance3D.new()
	f.mesh = Reveil._tube(0.8, 70.0, 0.1, 12)
	f.material_override = Vfx.mat_lumiere(or_, 0.28)
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_astre.add_child(f)
	f.position.y = 35.0
	var l := OmniLight3D.new()
	l.light_color = or_
	l.light_energy = 3.0
	l.omni_range = 14.0
	_astre.add_child(l)
	l.position.y = 2.0
	monde.magie.faisceau(p + Vector3(60, 130, -40), p, 1.6, or_, 0.9, 4.0)
	Vfx.boule(monde.sorts, p, or_, 9.0, 0.7)
	Bruits.jouer(monde.heros, "tonnerre", h + (p - h).normalized() * 30.0, 0.7, 2.0)
	monde.ecran.secousse(0.35)
	_venu = false
	_fin = 160.0
	monde.interface.message("Une étoile vient de tomber. Va voir avant qu'elle s'éteigne", or_)
	return true


func _vivre_etoile(_dt: float, h: Vector3) -> void:
	var d := _ou.distance_to(h)
	if d < 32.0 and not _venu:          # quelqu'un d'autre l'a vue tomber
		_venu = true
		var niv: int = monde.menaces.niveau(_ou)
		_garde = monde.menaces.apparaitre(["gobelin", "loup", "sanglier"][randi() % 3], _ou + Vector3(2.5, 0, 1.0), niv, 30.0, ["vif", "orage", "chef"][randi() % 3])
	if d < 3.2 and (not is_instance_valid(_garde) or _garde.mort):
		var c := monde.combat
		c.gagner_xp(200.0 + 60.0 * c.niveau_heros())
		c.mana = c.mana_max
		c.talents.vider()
		Vfx.boule(monde.sorts, _ou + Vector3.UP, Color(1.0, 0.88, 0.5), 5.0, 0.5)
		Bruits.jouer(monde.heros, "niveau", h, 1.1, 4.0)
		monde.interface.annoncer("UN VŒU ?", Color(1.0, 0.85, 0.45), "Trop tard, elle s'est éteinte. Mais tu te sens plus fort")
		finir()


# ---------------------------------------------------------------- le bouton

func invite() -> String:
	if not _calme():
		return ""
	if _pres >= 0:
		return "%s : OUVRIR LE COFFRE" % Touches.nom("agir")
	match _porte:
		"noir": return "%s : FRAPPER%s" % [Touches.nom("agir"), ["", "  (UNE FOIS)", "  (DEUX FOIS)"][mini(_coups, 2)]]
		"haut": return "%s : SAUTER DEDANS" % Touches.nom("agir")
		"regard": return "%s : ENTRER DANS SON REGARD" % Touches.nom("agir") if _immobile > 3.0 else "IL DORT…  NE BOUGE PLUS"
	if _arche != "":
		var f := Formes.fiche(_arche, Formes.ouvertes(monde.combat, _arche))
		return "%s : DÉFIER %s   (NIVEAU CONSEILLÉ %d)" % [Touches.nom("agir"), String(f.nom).to_upper(), f.niveau]
	return ""


func agir() -> bool:
	if not _calme() or monde.heros.fige:
		return false
	if _pres < 0 and _porte != "":
		if _porte == "regard" and _immobile <= 3.0:
			return false
		if _porte == "noir":
			_coups += 1
			Bruits.jouer(monde.heros, "choc", portes.noir, 1.6, 2.0)
			if _coups < 3:
				return true
		_coups = 0
		_immobile = 0.0
		Arene.entrer(monde, _porte)
		return true
	if _pres >= 0:
		_ouvrir(_pres)
		_pres = -1
		return true
	if _arche != "":
		monde.defi.ouvrir(_arche)
		return true
	return false
