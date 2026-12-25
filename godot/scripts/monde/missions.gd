class_name Missions
extends Node3D
## Les missions données par les habitants (textes et chiffres dans Paroles). Une seule à la fois ; accomplie, il faut
## revenir voir celui qui l'a donnée (sauf livraison). Chacune rapporte de l'expérience et de la renommée ; la renommée
## donne des avantages définitifs (RANGS). Genres :
##   tuer, parer, talent : compter ; ramasser : objets lumineux dans un biome ou un quartier ; aller : un lieu
##   livrer, tournee : quelqu'un à voir avant la fin du temps ; betes : des moutons à ramener ; chasse : une élite nommée
##   vagues : tenir un endroit ; escorte : une charrette qui n'avance que si la route est libre

const OR := Color(1.0, 0.62, 0.16)
## renommée → [nom, avantage, clé]
const RANGS := [[0, "Inconnu", "", ""], [2, "Visage familier", "Vie +5 %", "vie"], [5, "Ami du marché", "Talents : attente -10 %", "talent"], [9, "Main sûre", "Dégâts +5 %", "degats"],
	[14, "Bras droit de la garde", "Mana : retour +12 %", "mana"], [20, "Protecteur", "Vie +7 %", "vie_2"], [27, "Figure du pays", "Dégâts +7 %", "degats_2"], [35, "Celui qu'on raconte", "Talents : attente -15 %", "talent_2"]]
const SORTE_VAGUE := ["", "vif", "", "fer", "chef"]

var monde: Node
var active = null                        # Dictionary de la mission en cours, ou null
var phase := ""                          # cours, rendre
var compte := 0
var chrono := 0.0
var faites := {}                         # id → nombre de fois
var renommee := 0
var reves := {}                          # boss → true
var contrat := 0
var _pris := []                          # objets ramassés, personnes livrées
var _graine := -1
var _points: Array[Vector3] = []
var _objets: Array = []                  # [nœud, position, numéro]
var _betes: Array = []
var _proie: Monstre
var _proie_l := Vector3.INF
var _vague := 0
var _troupe: Array = []
var _loin := 0.0
var _attente := 0.0
var _charrette: Node3D
var _boeuf: Animal
var _chemin: Array = []                  # polyligne (Vector2)
var _fait := 0.0
var _embuches: Array = []
var _balise: Node3D
var _t := 0.0


func charger(d: Dictionary) -> void:
	faites = {}
	for k in d.get("faites", {}):
		faites[k] = int(d.faites[k])
	renommee = int(d.get("renommee", 0))
	contrat = int(d.get("contrat", 0))
	reves = {}
	for k in d.get("reves", []):
		reves[k] = true
	var a: String = d.get("active", "")
	active = _trouver(a) if a != "" else null
	phase = String(d.get("phase", "cours")) if active != null else ""
	compte = int(d.get("compte", 0))
	_pris = (d.get("pris", []) as Array).duplicate()
	_graine = int(d.get("graine", -1))
	if active != null and phase == "cours" and active.genre in ["livrer", "tournee"]:
		active = null                      # une course contre la montre ne se reprend pas au milieu
		phase = ""


func etat() -> Dictionary:
	return {"faites": faites, "renommee": renommee, "contrat": contrat, "reves": reves.keys(), "active": active.id if active != null else "", "phase": phase, "compte": compte, "pris": _pris, "graine": _graine}


func preparer(m: Node) -> void:
	monde = m
	if _graine != monde.gen.graine and active != null and phase == "cours":
		compte = 0 if active.genre in ["ramasser", "betes"] else compte
		_pris = []
	_graine = monde.gen.graine
	_ranger()
	if active != null and phase == "cours":
		_poser.call_deferred()


func _trouver(id: String):
	if id.begins_with("contrat"):
		return _contrat(int(id.get_slice("_", 1)))
	for m in Paroles.MISSIONS:
		if m.id == id:
			return m
	return null


## Le contrat numéro n de Berthe : toujours le même pour un même numéro, plus rude à chaque fois
func _contrat(n: int) -> Dictionary:
	var e: Array = Paroles.CONTRATS[(n * 5 + 3) % Paroles.CONTRATS.size()]
	var sorte: String = Elite.SORTES.keys()[(n * 3 + 1) % Elite.SORTES.size()]
	var nom: String = Paroles.NOMS_CONTRAT[(n * 7 + 2) % Paroles.NOMS_CONTRAT.size()]
	return {"id": "contrat_%d" % n, "qui": "berthe", "titre": "Contrat : %s" % nom.capitalize(), "genre": "chasse", "espece": e[0], "sorte": sorte, "nom": nom, "biome": e[1], "suite": 2 + n % 3, "niveau": 1, "xp": 0.9, "plus": 1 + n / 3,
		"dit": ["Encore une bête qui brille. On l'appelle %s. Me demande pas qui trouve les noms." % nom.capitalize(), "%s, et ça vit %s. Tu connais la musique." % [Elite.SORTES[sorte][0].capitalize(), _ou_biome(e[1])]],
		"rappel": "%s, %s." % [nom.capitalize(), _ou_biome(e[1])], "merci": [["Bon travail. Y en aura d'autres. Y en a toujours d'autres.", "Je raye le nom. J'aime bien rayer les noms.", "Un de moins. Tu veux de l'eau ? J'ai que de l'eau."][n % 3]]}


static func _ou_biome(b: int) -> String:
	return ["en montagne", "dans la prairie", "en forêt", "dans le désert", "dans la toundra", "au marais", "en forêt enchantée"][[GenMonde.B.MONTAGNE, GenMonde.B.PRAIRIE, GenMonde.B.FORET, GenMonde.B.DESERT, GenMonde.B.TOUNDRA, GenMonde.B.MARAIS, GenMonde.B.ENCHANTEE].find(b)]


# ---------------------------------------------------------------- qui propose quoi

## La prochaine mission de quelqu'un, ou null
func proposee(id: String):
	if Reseau.actif and not Reseau.hote:
		return null                        # les missions se prennent dans son propre monde
	for m in Paroles.MISSIONS:
		if m.qui == id and not faites.has(m.id) and (active == null or active.id != m.id):
			return m
	return _contrat(contrat) if id == "berthe" and (active == null or not String(active.id).begins_with("contrat")) else null


## Combien de missions rendues, contrats compris (les boss en demandent : Arene.MISSIONS)
func rendues() -> int:
	var n := 0
	for k in faites:
		n += int(faites[k])
	return n


func permise(m: Dictionary) -> bool:
	return Partie.dev or monde.combat.niveau_heros() >= int(m.niveau)


func en_cours():
	return active


func a_rendre() -> String:
	return active.qui if active != null and phase == "rendre" else ""


func attend_livraison(id: String) -> bool:
	if active == null or phase != "cours":
		return false
	return (active.genre == "livrer" and active.vers == id) or (active.genre == "tournee" and id in active.vers and not _pris.has(id))


## Remet ce qu'on apporte ; rend ce que la personne en dit
func livrer_a(id: String) -> String:
	if active.genre == "livrer":
		phase = "rendre"
		return ""
	_pris.append(id)
	compte = _pris.size()
	Bruits.jouer(monde.heros, "gemme", monde.heros.global_position, 1.2)
	if compte >= active.vers.size():
		_accompli()
	return {"maud": "Pour moi ? C'est gentil. Tiens, elle est ouverte. Colin…", "anselme": "Une lettre ? Lis-la-moi. Non, lis-la pas.", "isaure": "Pose ça là.", "berthe": "Réceptionné. Circule.", "odilon": "Encore tiède ! La Providence a une croûte dorée.",
		"zelie": "Un croissant ! De lune ? Non ? Dommage. Merci quand même !", "colin": "Pour moi ? D'habitude, c'est moi qui… oh. Merci."}.get(id, "Merci.")


func resume(m: Dictionary) -> String:
	var l := [String(m.titre).to_upper()]
	match m.genre:
		"livrer", "tournee": l.append("%d secondes" % int(m.temps))
		"chasse": l.append("Élite : %s" % Elite.SORTES[m.sorte][0])
		"vagues": l.append("%d vagues, sans reculer" % m.n)
	l.append("+%d expérience, +%d renommée" % [_xp(m), _gloire(m)])
	return "\n".join(l)


func _xp(m: Dictionary) -> int:
	var n: int = (int(monde.combat.niveaux_spe[0]) + int(monde.combat.niveaux_spe[1])) / 2
	return roundi(Specialites.xp_requise(clampi(n, 1, 20)) * 2.0 * float(m.xp) * 0.38 * Difficulte.part_xp() / 5.0) * 5


func _gloire(m: Dictionary) -> int:
	return 2 if m.genre in ["chasse", "vagues", "escorte"] else 1


func accepter(m: Dictionary) -> void:
	_ranger()
	active = m
	phase = "cours"
	compte = 0
	_pris = []
	_vague = 0
	_fait = 0.0
	chrono = float(m.get("temps", 0.0))
	_graine = monde.gen.graine
	monde.interface.annoncer("NOUVELLE MISSION", OR, String(m.titre).to_upper())
	Bruits.jouer(monde.heros, "gemme", monde.heros.global_position, 0.7)
	_poser()
	monde.combat.sauver()


func abandonner() -> void:
	_ranger()
	active = null
	phase = ""
	monde.combat.sauver()


func _echec(pourquoi: String) -> void:
	monde.ecran.message("%s Reviens voir %s pour réessayer." % [pourquoi, Paroles.GENS[active.qui].nom], Color(1.0, 0.5, 0.4))
	ThemeOnirique.son(monde.interface, 200.0, 0.3, -12.0)
	abandonner()


func _accompli() -> void:
	phase = "rendre"
	_ranger()
	Bruits.jouer(monde.heros, "niveau", monde.heros.global_position)
	monde.ecran.message("C'est fait ! Va retrouver %s." % Paroles.GENS[active.qui].nom, OR)
	monde.combat.sauver()


## La récompense ; rend les lignes du bilan [[texte, couleur]…]
func finir() -> Array:
	var m: Dictionary = active
	var g := _gloire(m)
	var x := _xp(m)
	faites[m.id] = int(faites.get(m.id, 0)) + 1
	if String(m.id).begins_with("contrat"):
		contrat += 1
	_ranger()
	active = null
	phase = ""
	var l := [["MISSION ACCOMPLIE", OR], ["+%d EXPÉRIENCE" % x, Color(0.55, 0.9, 1.0)]]
	l.append_array(_gagner_renommee(g))
	monde.combat.gagner_xp(x)
	Bruits.jouer(monde.heros, "niveau", monde.heros.global_position)
	monde.combat.sauver()
	return l


func _gagner_renommee(g: int) -> Array:
	var avant := rang()
	renommee += g
	var l := [["+%d RENOMMÉE" % g, Color(1.0, 0.85, 0.4)]]
	if rang() > avant:
		var r: Array = RANGS[rang()]
		l.append(["%s : %s" % [String(r[1]).to_upper(), r[2]], Color(1.0, 0.95, 0.8)])
		monde.combat.calculer_stats()
	return l


## Rendre à quelqu'un d'en bas le rêve qu'un gros boss portait
func rendre_reve(boss: String, h: Habitant) -> Array:
	reves[boss] = true
	h.reve_rendu = true
	monde.combat.calculer_stats()
	var x := roundi(Specialites.xp_requise(clampi(int(monde.combat.niveaux_spe[0]), 1, 20)) * 0.8)
	monde.combat.gagner_xp(x)
	Vfx.gerbe(monde, h.global_position + Vector3.UP, "magie", 60, 1.2, h.fiche.couleur)
	Bruits.jouer(monde.heros, "niveau", h.global_position, 0.8)
	var l := [["RÊVE RENDU  (%d / %d)" % [reves.size(), Paroles.REVES.size()], h.fiche.couleur], ["VIE +3 %, POUR TOUJOURS", Color(0.6, 1.0, 0.65)]]
	l.append_array(_gagner_renommee(2))
	monde.combat.sauver()
	return l


# ---------------------------------------------------------------- renommée

func rang() -> int:
	var r := 0
	for i in RANGS.size():
		if renommee >= int(RANGS[i][0]):
			r = i
	return r


func _a(cle: String) -> bool:
	for i in rang() + 1:
		if RANGS[i][3] == cle:
			return true
	return false


func mult_vie() -> float:
	return 1.0 + (0.05 if _a("vie") else 0.0) + (0.07 if _a("vie_2") else 0.0) + 0.03 * reves.size()


func mult_degats() -> float:
	return 1.0 + (0.05 if _a("degats") else 0.0) + (0.07 if _a("degats_2") else 0.0)


func mult_talent() -> float:
	return 1.0 - (0.1 if _a("talent") else 0.0) - (0.15 if _a("talent_2") else 0.0)


func mult_mana() -> float:
	return 1.12 if _a("mana") else 1.0


# ---------------------------------------------------------------- déroulement

## Combien, sur combien
func but() -> int:
	return active.vers.size() if active.genre == "tournee" else int(active.get("n", 1))


## Ce que l'écran affiche : [titre, consigne, fait, sur, temps restant (ou -1)]
func ligne() -> Array:
	if active == null:
		return []
	if phase == "rendre":
		return [active.titre, "Va retrouver %s" % Paroles.GENS[active.qui].nom, 0, 0, -1.0]
	var n := but()
	var t := ""
	match active.genre:
		"tuer": t = "%s : à vaincre" % Monstre.NOMS[active.espece]
		"parer": t = "Parades nettes, au moment doré"
		"talent": t = "Talents utilisés (%s, %s)" % [Touches.nom("talent1"), Touches.nom("talent2")]
		"ramasser": t = "%s à ramasser" % (String(active.objet).left(1).to_upper() + String(active.objet).substr(1))
		"aller": t = "Monte au plus haut sommet"
		"livrer": t = "Apporte ça à %s" % Paroles.GENS[active.vers].nom
		"tournee": t = "Encore : " + ", ".join((active.vers as Array).filter(func(v): return not _pris.has(v)).map(func(v): return Paroles.GENS[v].nom))
		"betes": t = "Approche-toi : %s te suivra" % ("elle" if n == 1 else "chacun") if _suiveuses() < n else "Ramène-les à %s" % Paroles.GENS[active.qui].nom if n > 1 else "Ramène Biscotte à Pip"
		"chasse": t = String(active.rappel)
		"vagues": t = "Vague %d sur %d" % [_vague, n] if _vague > 0 else "Va te placer à l'endroit marqué"
		"escorte": t = "Un monstre bloque la route" if _bloquee() else "Reste près de la charrette"
	if bool(active.get("bas", false)) != bool(monde.en_bas):
		t = "Prends l'ascenseur : c'est en bas" if active.get("bas", false) else "Remonte : c'est en haut"
	var fait := compte
	if active.genre == "escorte":
		return [active.titre, t, int(100.0 * _fait / maxf(_longueur(), 1.0)), 100, -1.0]
	if active.genre == "betes":
		fait = _suiveuses()
	return [active.titre, t, fait, n if n > 1 and active.genre != "vagues" else 0, chrono if active.genre in ["livrer", "tournee"] else -1.0]


func bilan_texte() -> String:
	var l := ligne()
	return "%s%s" % [l[1], "  (%d sur %d)" % [l[2], l[3]] if int(l[3]) > 1 else "."]


## Un événement du combat
func compter(genre: String, sujet: String) -> void:
	if active == null or phase != "cours":
		return
	if active.genre == genre and (genre != "tuer" or active.espece == sujet):
		compte += 1
		if compte >= but():
			_accompli()


## Où mène la mission (monde), ou INF
func cible() -> Vector3:
	if active == null:
		return Vector3.INF
	var gens: Dictionary = monde.habitants.gens
	var o: Vector3 = monde.heros.global_position
	if phase == "rendre":
		return gens[active.qui].global_position if gens.has(active.qui) and gens[active.qui].bas == bool(monde.en_bas) else Vector3.INF
	if bool(active.get("bas", false)) != bool(monde.en_bas):
		return Vector3.INF
	match active.genre:
		"livrer":
			return gens[active.vers].global_position if gens.has(active.vers) else Vector3.INF
		"tournee":
			var m := Vector3.INF
			for v in active.vers:
				if not _pris.has(v) and gens.has(v) and (m == Vector3.INF or gens[v].global_position.distance_to(o) < m.distance_to(o)):
					m = gens[v].global_position
			return m
		"ramasser":
			var m := Vector3.INF
			for x in _objets:
				if m == Vector3.INF or (x[1] as Vector3).distance_to(o) < m.distance_to(o):
					m = x[1]
			return m
		"betes":
			for b in _betes:
				if is_instance_valid(b) and b.maitre == null:
					return b.global_position
			return gens[active.qui].global_position if gens.has(active.qui) else Vector3.INF
		"chasse":
			return _proie.global_position if is_instance_valid(_proie) and not _proie.mort else _proie_l
		"vagues", "aller":
			return _proie_l
		"escorte":
			return _charrette.global_position if _charrette else Vector3.INF
		"tuer":
			if monde.en_bas:
				return Vector3.INF
			var b: int = {"epouvantail": -1, "feu_follet": GenMonde.B.ENCHANTEE}.get(active.espece, -1)
			return monde.quetes._proche(b) if b >= 0 and monde.gen.biome_en(o.x, o.z) not in [b, GenMonde.B.MARAIS] else Vector3.INF
	return Vector3.INF


func _ranger() -> void:
	for x in _objets:
		if is_instance_valid(x[0]):
			x[0].queue_free()
	_objets.clear()
	for b in _betes:
		if is_instance_valid(b):
			b.queue_free()
	_betes.clear()
	for m in _troupe:
		if is_instance_valid(m):
			m.queue_free()
	_troupe.clear()
	if is_instance_valid(_proie) and not _proie.mort:
		_proie.queue_free()
	_proie = null
	_proie_l = Vector3.INF
	for n in [_charrette, _boeuf, _balise]:
		if is_instance_valid(n):
			n.queue_free()
	_charrette = null
	_boeuf = null
	_balise = null
	_embuches.clear()
	_vague = 0
	_loin = 0.0


## Prépare les lieux de la mission (rappelé à la première descente pour celles d'en bas)
func _poser() -> void:
	if active == null or phase != "cours":
		return
	var bas: bool = active.get("bas", false)
	if bas and not monde.envers.construit:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = monde.gen.graine * 13 + absi(hash(active.id)) % 100000
	match active.genre:
		"ramasser":
			if not _objets.is_empty():
				return
			_points = _semer_bas(int(active.zone), int(active.n), rng) if bas else _semer(int(active.biome), int(active.n), rng, 60.0)
			for k in _points.size():
				if not _pris.has(k) and not _pris.has(float(k)):
					_objets.append([_objet(_points[k]), _points[k], k])
		"aller":
			_proie_l = monde.quetes._sommet
			_balise = _colonne(_proie_l, OR)
		"betes":
			compte = 0
			var gars: Vector3 = monde.habitants.gens[active.qui].global_position if monde.habitants.gens.has(active.qui) else Vector3(0, 0, 18)
			for k in int(active.n):
				var p := _pre(rng, float(active.loin))
				var a := Animal.new()
				a.espece = "mouton"
				add_child(a)
				a.preparer("mouton", monde.gen, null, rng)
				a.global_position = p
				a.enclos = Vector2(p.x, p.z)
				_betes.append(a)
			_proie_l = gars
		"chasse":
			if _proie_l == Vector3.INF:
				var l := _semer_bas(int(active.zone), 1, rng) if bas else _semer(int(active.biome), 1, rng, 60.0)
				_proie_l = l[0]
		"vagues":
			if active.ou == "porte":
				var r: Array = monde.gen.routes[0]
				var i := 0
				while i < r.size() - 1 and (r[i] as Vector2).length() < GenMonde.R_VILLE + 34.0:
					i += 1
				_proie_l = Vector3(r[i].x, monde.gen.hauteur(r[i].x, r[i].y), r[i].y)
			elif monde.habitants.gens.has(active.ou):
				_proie_l = monde.habitants.gens[active.ou].global_position
			if _balise == null and _proie_l != Vector3.INF:
				_balise = _colonne(_proie_l, OR)
		"escorte":
			_atteler()


## n endroits dégagés d'un biome, assez loin les uns des autres ; les plus proches de la ville d'abord
func _semer(b: int, n: int, rng: RandomNumberGenerator, ecart: float) -> Array[Vector3]:
	var coins: Array = (monde.quetes._coins.get(b, []) as Array).duplicate()
	if coins.is_empty():
		for k in monde.quetes._coins:
			coins += monde.quetes._coins[k]
	coins.sort_custom(func(x: Vector2, y: Vector2): return x.length() < y.length())
	coins = coins.slice(0, maxi(coins.size() * 2 / 3, mini(coins.size(), 12)))
	var l: Array[Vector3] = []
	for essai in 900:
		if l.size() >= n:
			break
		if essai % 120 == 119:
			ecart *= 0.7
		var p: Vector2 = coins[rng.randi() % coins.size()] + Vector2(rng.randf_range(-10, 10), rng.randf_range(-10, 10))
		var h: float = monde.gen.hauteur(p.x, p.y)
		if h < GenMonde.NIVEAU_EAU + 0.8 or monde.gen.pente(p.x, p.y) > 0.75 or not monde._libre(p, 3.0):
			continue
		var q := Vector3(p.x, h, p.y)
		if l.all(func(x): return x.distance_to(q) > ecart):
			l.append(q)
	while l.size() < n:
		var c: Vector2 = coins[rng.randi() % coins.size()]
		l.append(Vector3(c.x, monde.gen.hauteur(c.x, c.y), c.y))
	return l


## Un pré autour de la ville, à une distance donnée
func _pre(rng: RandomNumberGenerator, loin: float) -> Vector3:
	for essai in 400:
		var a := rng.randf() * TAU
		var r := loin * rng.randf_range(0.85, 1.2)
		var p := Vector2(sin(a), cos(a)) * r
		var h: float = monde.gen.hauteur(p.x, p.y)
		if h > GenMonde.NIVEAU_EAU + 1.0 and monde.gen.pente(p.x, p.y) < 0.4 and monde._libre(p, 3.0):
			return Vector3(p.x, h, p.y)
	return Vector3(0, monde.gen.hauteur(0, 150), 150)


## En bas : dans les dégagements d'un quartier ou d'un biome
func _semer_bas(zone: int, n: int, rng: RandomNumberGenerator) -> Array[Vector3]:
	var e: Envers = monde.envers
	var l: Array[Vector3] = []
	var c: Array = e.cite.places.filter(func(p): return Cite.zone(p[0].x, p[0].z) == zone)
	if c.is_empty():
		c = e.cite.places
	for essai in 500:
		if l.size() >= n:
			break
		var p: Array = c[rng.randi() % c.size()]
		var r := float(p[1]) * 0.6
		var g: Vector3 = e.to_global((p[0] as Vector3) + Vector3(rng.randf_range(-r, r), 0, rng.randf_range(-r, r)))
		var t := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(g + Vector3.UP * 6.0, g + Vector3.DOWN * 6.0, 1))
		var ecart := 26.0 if essai < 250 else 9.0
		if t.is_empty() or (t.normal as Vector3).y < 0.8 or l.any(func(x): return x.distance_to(t.position) < ecart) or not monde.habitants._vide(t.position, 0.5):
			continue
		l.append(t.position)
	while l.size() < n:
		l.append(e.to_global(c[rng.randi() % c.size()][0]))
	return l


func _colonne(p: Vector3, c: Color, h := 22.0) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.global_position = p
	var m := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.6
	cy.bottom_radius = 0.4
	cy.height = h
	cy.radial_segments = 12
	cy.cap_top = false
	cy.cap_bottom = false
	m.mesh = cy
	m.position.y = h * 0.5
	m.material_override = Quetes.lumiere(c, 0.4)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(m)
	return n


func _objet(p: Vector3) -> Node3D:
	var n := _colonne(p, OR, 12.0)
	var g: Node3D = (load("res://assets/arsenal/lowpoly/gemme.glb") as PackedScene).instantiate()
	g.name = "gemme"
	g.scale = Vector3.ONE * 2.2
	g.position.y = 0.9
	n.add_child(g)
	return n


func _physics_process(dt: float) -> void:
	if monde == null or active == null or phase != "cours" or monde.heros == null or monde.envers.occupe:
		return
	var bas: bool = active.get("bas", false)
	if active.genre in ["livrer", "tournee"]:
		chrono -= dt
		if chrono <= 0.0:
			_echec("Trop tard !")
			return
	if bas != bool(monde.en_bas):
		return
	_t += dt
	var h: Heros = monde.heros
	var o := h.global_position
	match active.genre:
		"ramasser":
			if _objets.is_empty():
				_poser()
			for x in _objets.duplicate():
				var g: Node3D = (x[0] as Node3D).get_node("gemme")
				g.rotation.y += dt * 2.0
				g.position.y = 0.9 + sin(_t * 2.0 + x[2]) * 0.12
				if (x[1] as Vector3).distance_to(o) < 2.6:
					_pris.append(x[2])
					_objets.erase(x)
					x[0].queue_free()
					Bruits.jouer(h, "gemme", x[1])
					Vfx.gerbe(monde, x[1] + Vector3.UP, "magie", 24, 0.7, OR)
					compte += 1
					if compte >= but():
						_accompli()
						return
		"aller":
			if o.distance_to(_proie_l) < 9.0:
				_accompli()
		"betes":
			_mener()
		"chasse":
			if _proie_l == Vector3.INF:
				_poser()
			_chasser(o)
		"vagues":
			if _proie_l == Vector3.INF:
				_poser()
			else:
				_tenir(dt, o)
		"escorte":
			_rouler(dt, o)


# ---------------------------------------------------------------- moutons

func _suiveuses() -> int:
	return _betes.filter(func(b): return is_instance_valid(b) and b.maitre != null).size()


func _mener() -> void:
	var h: Heros = monde.heros
	for b: Animal in _betes:
		if b.maitre == null and b.global_position.distance_to(h.global_position) < 4.5:
			var file := _suiveuses()
			b.maitre = h
			b.ecart = 2.2 + 1.3 * file
			Bruits.jouer(h, "gemme", b.global_position, 0.9)
			monde.ecran.message("Biscotte te suit." if active.n == 1 else "Un mouton te suit (%d sur %d)." % [file + 1, active.n], OR)
	var g: Habitant = monde.habitants.gens.get(active.qui)
	if g and _suiveuses() >= int(active.n) and _betes.all(func(b): return b.global_position.distance_to(g.global_position) < 14.0) and h.global_position.distance_to(g.global_position) < 9.0:
		var l := _betes.duplicate()
		_betes.clear()
		_accompli()
		for b: Animal in l:               # elles restent brouter près de lui un moment
			b.maitre = null
			b.enclos = Vector2(g.global_position.x, g.global_position.z)
			get_tree().create_timer(60.0).timeout.connect(func():
				if is_instance_valid(b):
					b.queue_free())


# ---------------------------------------------------------------- chasse

func _horde() -> Menaces:
	return monde.envers.rondes if monde.en_bas else monde.menaces


func _sol(p: Vector3) -> Vector3:
	return Vector3(p.x, Danger.sol(p.x, p.z), p.z) if not monde.en_bas else p


func _chasser(o: Vector3) -> void:
	if is_instance_valid(_proie):
		return
	_proie = null
	if _proie_l.distance_to(o) > (62.0 if not monde.en_bas else 46.0):
		return
	var d: Menaces = _horde()
	var niv: int = maxi(d.niveau(_proie_l), int(active.niveau)) + int(active.get("plus", 1))
	_proie = d.apparaitre(active.espece, _sol(_proie_l) + Vector3.UP * 0.15, niv, 26.0, active.sorte)
	_proie.elite.propre = active.nom
	_proie.set_meta("mission", true)
	_proie.vaincu.connect(func(_c):
		if active != null and phase == "cours" and active.genre == "chasse":
			monde.interface.annoncer(String(active.nom), OR, "VAINCU")
			_accompli())
	for k in int(active.get("suite", 0)):
		var a := TAU * k / float(active.suite)
		var p := _proie_l + Vector3(sin(a), 0, cos(a)) * 3.5
		_troupe.append(d.apparaitre(active.espece, _sol(p) + Vector3.UP * 0.2, maxi(niv - 2, 1), 24.0))


# ---------------------------------------------------------------- tenir un endroit

func _tenir(dt: float, o: Vector3) -> void:
	var d := o.distance_to(_proie_l)
	if _vague == 0:
		if d < 9.0:
			_vague = 1
			_attente = 2.0
			if is_instance_valid(_balise):
				_balise.visible = false
			monde.interface.annoncer("ILS ARRIVENT", OR, "TIENS LA PLACE")
		return
	_loin = _loin + dt if d > 42.0 else 0.0
	if _loin > 6.0 or monde.combat.pv <= 0.0:
		_echec("Tu as quitté la place.")
		return
	if _loin > 0.5 and fmod(_loin, 2.0) < dt:
		monde.ecran.message("Reviens défendre la place !", Color(1.0, 0.5, 0.4))
	_troupe = _troupe.filter(func(m): return is_instance_valid(m) and not m.mort)
	if _attente > 0.0:
		_attente -= dt
		if _attente <= 0.0:
			_lancer_vague()
		return
	if _troupe.is_empty():
		compte = _vague
		if _vague >= int(active.n):
			_accompli()
			return
		_vague += 1
		_attente = 3.0
		monde.combat.soigner(monde.combat.pv_max * 0.12)
		monde.interface.annoncer("VAGUE %d" % _vague, OR)


func _enter_tree() -> void:
	add_to_group("missions")


## Une gelée de la troupe s'est séparée : ses moitiés comptent aussi
func renfort(mere: Node, petite: Node) -> void:
	if mere in _troupe:
		_troupe.append(petite)


func _lancer_vague() -> void:
	var d: Menaces = _horde()
	var esp: Array = active.troupes
	var n := 2 + _vague + int(Difficulte.d().groupe)
	var base := randf() * TAU
	var niv: int = maxi(d.niveau(_proie_l), int(active.niveau))
	for k in n:
		var p := Vector3.INF
		for essai in 14:
			var a := base + k * 0.5 + essai * 0.7
			var r := randf_range(15.0, 22.0) if essai < 8 else randf_range(7.0, 14.0)
			var q := _proie_l + Vector3(sin(a), 0, cos(a)) * r
			if monde.en_bas:
				var t := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 5.0, q + Vector3.DOWN * 5.0, 1))
				if t.is_empty() or absf(t.position.y - _proie_l.y) > 2.5 or not monde.habitants._vide(t.position, 0.6):
					continue
				p = t.position
			elif Vector2(q.x, q.z).length() > GenMonde.R_VILLE + 8.0 and monde.gen.pente(q.x, q.z) < 0.7 and monde.gen.hauteur(q.x, q.z) > GenMonde.NIVEAU_EAU + 0.4:
				p = _sol(q)
			if p != Vector3.INF:
				break
		if p == Vector3.INF:
			p = _proie_l + Vector3(sin(base + k), 0, cos(base + k)) * 5.0
		var e: String = esp[(k + _vague) % mini(esp.size(), _vague + 1)]
		var elite: String = SORTE_VAGUE[clampi(_vague - 1, 0, 4)] if k == 0 and int(Qualite.o.difficulte) > 0 else ""
		var m := d.apparaitre(e, p + Vector3.UP * (3.2 if e == "guetteur" else 0.2), niv, 60.0, elite)
		m.set_meta("mission", true)
		m.alerte = true
		_troupe.append(m)


# ---------------------------------------------------------------- escorte

func _longueur() -> float:
	var l := 0.0
	for i in _chemin.size() - 1:
		l += (_chemin[i] as Vector2).distance_to(_chemin[i + 1])
	return l


func _au(d: float) -> Vector2:
	for i in _chemin.size() - 1:
		var l := (_chemin[i] as Vector2).distance_to(_chemin[i + 1])
		if d <= l:
			return (_chemin[i] as Vector2).lerp(_chemin[i + 1], d / maxf(l, 0.01))
		d -= l
	return _chemin[-1]


func _atteler() -> void:
	if _charrette:
		return
	var r: Array = monde.gen.routes[int(active.route) % monde.gen.routes.size()]
	_chemin = []
	var l := 0.0
	for p: Vector2 in r:
		if p.length() < GenMonde.R_VILLE + 12.0:
			continue
		if not _chemin.is_empty():
			l += p.distance_to(_chemin[-1])
		_chemin.append(p)
		if l > float(active.long):
			break
	_fait = 0.0
	var long := _longueur()
	_embuches = [long * 0.22, long * 0.5, long * 0.78]
	_charrette = (load("res://assets/monde/charrette.glb") as PackedScene).instantiate()
	add_child(_charrette)
	Toon.appliquer(_charrette, 0.02, false)
	var cocher := Habitant.new().preparer("cocher", {"nom": "", "modele": "colin" if active.qui == "colin" else "passant", "couleur": Color.WHITE, "voix": 300.0}, monde.gen)
	cocher.geste = "Sitting_Idle"
	cocher.name = "cocher"
	_charrette.add_child(cocher)
	_boeuf = Animal.new()
	add_child(_boeuf)
	var rng := RandomNumberGenerator.new()
	_boeuf.preparer("sanglier", monde.gen, null, rng)
	_boeuf.pilote = true
	_boeuf.scale = Vector3.ONE * 1.35
	_placer_charrette(0.0, 0.1)


func _bloquee() -> bool:
	if _charrette == null:
		return false
	for m in get_tree().get_nodes_in_group("monstres"):
		if not (m as Monstre).mort and (m as Node3D).global_position.distance_to(_charrette.global_position) < 17.0:
			return true
	return false


func _placer_charrette(v: float, dt: float) -> void:
	var a := _au(_fait)
	var b := _au(_fait + 3.6)
	var ha: float = monde.gen.hauteur(a.x, a.y)
	var hb: float = monde.gen.hauteur(b.x, b.y)
	var pa := Vector3(a.x, ha, a.y)
	var pb := Vector3(b.x, hb, b.y)
	if pa.distance_to(pb) > 0.5:
		var z := (pb - pa).normalized()
		var x := Vector3.UP.cross(z).normalized()
		var but := Basis(x, z.cross(x), z)
		_charrette.global_transform = Transform3D(_charrette.global_basis.orthonormalized().slerp(but, 1.0 - exp(-dt * 4.0)) if dt < 0.09 else but, pa)
		_boeuf.global_position = pb
		_boeuf.rotation.y = lerp_angle(_boeuf.rotation.y, atan2(z.x, z.z), 1.0 - exp(-dt * 6.0))
	_boeuf.trotter(v, dt)


func _rouler(dt: float, o: Vector3) -> void:
	if _charrette == null:
		_poser()
		return
	var d: float = o.distance_to(_charrette.global_position)
	(_charrette.get_node("cocher") as Habitant).vivre(dt, monde.heros, d)
	var libre := not _bloquee()
	var v := 2.7 if libre and d < 22.0 else 0.0
	_fait += v * dt
	_placer_charrette(v, dt)
	_loin = _loin + dt if d > 75.0 else 0.0
	if _loin > 12.0:
		_echec("La charrette a fait demi-tour sans toi.")
		return
	if _loin > 0.5 and fmod(_loin, 4.0) < dt:
		monde.ecran.message("La charrette t'attend, ne la laisse pas !", Color(1.0, 0.5, 0.4))
	if not _embuches.is_empty() and _fait > float(_embuches[0]):
		_embuches.pop_front()
		_embuscade()
	if _fait >= _longueur() - 4.0 and libre:
		_accompli()


func _embuscade() -> void:
	var c := _au(_fait + 13.0)
	var niv: int = maxi(monde.menaces.niveau(Vector3(c.x, 0, c.y)), int(active.niveau))
	var b: int = monde.gen.biome_en(c.x, c.y)
	var table: Array = Menaces.TABLE[b]
	var esp: String = table[randi() % table.size()][0]
	for k in 3 + int(Difficulte.d().groupe):
		var p := c + Vector2.from_angle(k * 2.1) * randf_range(3.0, 7.0)
		if monde.gen.hauteur(p.x, p.y) < GenMonde.NIVEAU_EAU + 0.3:
			p = c
		var m: Monstre = monde.menaces.apparaitre(esp, Vector3(p.x, 0, p.y), niv, 40.0, "chef" if k == 0 and _embuches.is_empty() and int(Qualite.o.difficulte) > 0 else "")
		m.alerte = true
		m.set_meta("mission", true)
		_troupe.append(m)
	monde.interface.annoncer("EMBUSCADE", OR)
