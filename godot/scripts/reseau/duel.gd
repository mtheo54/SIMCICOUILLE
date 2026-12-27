class_name Duel
extends Node
## Combats entre joueurs : un contre un, équipes, clan contre clan, assaut d'un camp. Celui qui lance le défi l'organise : il compose
## les équipes, compte les manches et donne les résultats. Tout se passe dans la Lice, une arène à part ; rien n'y est perdu.
##
## Un coup porté part chez celui qui le reçoit, en part de vie, jamais en points : c'est chez lui qu'il se pare ou s'esquive.
## Au même niveau, il faut une vingtaine de secondes de coups qui portent pour vaincre quelqu'un, quelles que soient les classes (VIE).
## « Niveaux égaux » : chacun frappe comme s'ils avaient tous le même niveau. « Vrais niveaux » : l'écart compte.
## Mode d'emploi : docs/PORTAGE_GODOT.md, « Clans et combats entre joueurs ».

const MODES := {"duel": "DUEL", "equipes": "ÉQUIPES", "clans": "GUILDE CONTRE GUILDE", "assaut": "ASSAUT DE CAMP"}
const APPEL := 45.0
static var VIE := 13.0                   # secondes de coups continus pour venir à bout d'un joueur du même niveau
const COUP_MAX := 0.3                    # un seul coup n'enlève jamais plus que cette part de la vie
const RAFALE := 0.45                     # et un seul adversaire jamais plus que ceci par seconde
const MANCHE := 120.0
const ASSAUT := 240.0
const RETOUR := [7.0, 11.0]              # assaut : secondes avant de revenir, attaquants puis défenseurs
## Dégâts par seconde mesurés sur des monstres (tools/essais/duel.gd), rapportés à la moyenne : chacun est ramené au même point
const FORCE := {"combattant": 1.05, "policier": 1.0, "athlete": 1.03, "medecin": 0.85, "samourai": 0.75, "furry": 1.0, "conducteur": 1.05, "floriste": 1.1, "ingenieur": 1.17, "batisseur": 1.0, "entrepreneur": 0.95, "pilote": 1.2, "scientifique": 1.0, "hors_la_loi": 1.2, "artiste": 0.76, "survivaliste": 1.0, "magicien": 1.7}
const BLEU := Color(0.35, 0.68, 1.0)
const ROUGE := Color(1.0, 0.36, 0.3)

signal change

var etat := ""                           # "", appel, entree, decompte, combat, entre, fin
var orga := 0
var cfg := {}                            # mode, egal, manches (à gagner), contre, equipes, graine, camp
var inscrits: Array = []
var t := 0.0
var manche := 0
var scores := [0, 0]
var vies := {}                           # joueur -> debout ?
var drapeau := 1.0                       # assaut : ce qu'il reste à la bannière
var gagnant := -1
var lice: Lice
var _prets := {}
var _a_envoyer := {}                     # joueur -> [part, élan, étourdi]
var _recu := {}                          # joueur -> part reçue dans la seconde
var _anti := 0.0
var _revient := 0.0
var _t_etat := 0.0
var _sonne := 0


func reseau() -> Node:
	return get_parent()


func monde() -> Node:
	var m = reseau().monde
	return m if m != null and is_instance_valid(m) else null


func _nom(id: int) -> String:
	return String(reseau().joueurs[id].nom) if reseau().joueurs.has(id) else "Parti"


func _dire(texte: String, c := Color(1.0, 0.85, 0.5)) -> void:
	if monde():
		monde().ecran.message(texte, c)


func dans_la_lice() -> bool:
	return etat in ["entree", "decompte", "combat", "entre", "fin"]


## Peut-on être appelé en ce moment ?
func libre() -> bool:
	var m := monde()
	return reseau().actif and etat == "" and m != null and reseau().ma_zone in [0, 1] and Arene.dedans == null and not m.envers.occupe and not m.libre and reseau().course.etat == ""


# ================================================================ le défi

## Qui un défi concerne
func convies(c: Dictionary) -> Array:
	var l: Array = reseau().joueurs.keys().filter(func(i): return i != orga)
	match String(c.mode):
		"duel": return l.filter(func(i): return i == c.contre)
		"clans", "assaut": return l.filter(func(i): return reseau().clans.de(i).nom in [c.nous, c.contre])
	return l


## Ce qui empêche de lancer ce défi, ou ""
func refus(c: Dictionary) -> String:
	if not reseau().actif or reseau().joueurs.size() < 2:
		return "Il faut être au moins deux, en ligne."
	if not libre():
		return "Termine d'abord ce que tu fais."
	if c.mode in ["clans", "assaut"]:
		if not reseau().clans.a_un_clan():
			return "Il te faut une guilde."
		if String(c.contre) == "" or reseau().clans.membres(c.contre).is_empty():
			return "Aucun joueur d'une autre guilde n'est là."
		if c.mode == "assaut" and not reseau().clans.plante(c.contre):
			return "Cette guilde n'a pas de village ici."
	elif c.mode == "duel" and not reseau().joueurs.has(c.contre):
		return "Choisis d'abord ton adversaire."
	return ""


func proposer(c: Dictionary) -> String:
	c.nous = reseau().clans.mien.nom
	var r := refus(c)
	if r != "":
		return r
	orga = reseau().moi
	cfg = c
	etat = "appel"
	inscrits = [orga]
	t = APPEL
	for id in convies(c):
		_appel.rpc_id(id, c, t)
	change.emit()
	return ""


static func _cfg_sure(c: Dictionary) -> Dictionary:
	if not c.get("mode") in MODES:
		return {}
	return {"mode": c.mode, "egal": bool(c.get("egal", true)), "manches": clampi(int(c.get("manches", 2)), 1, 3), "contre": c.get("contre", 0), "nous": String(c.get("nous", ""))}


@rpc("any_peer", "call_remote", "reliable")
func _appel(c: Dictionary, reste: float) -> void:
	var qui := multiplayer.get_remote_sender_id()
	var s := _cfg_sure(c)
	if s.is_empty() or etat != "" or not reseau().actif:
		return
	orga = qui
	cfg = s
	etat = "appel"
	inscrits = [qui]
	t = clampf(reste, 1.0, APPEL)
	if monde():
		Bruits.jouer(monde().heros, "cristal", monde().heros.global_position, 0.8)
		monde().interface.annoncer("%s TE DÉFIE" % _nom(qui).to_upper(), _couleur(qui), titre())
	change.emit()


func _couleur(id: int) -> Color:
	return reseau().COULEURS[int(reseau().joueurs[id].teinte) % reseau().PLACES] if reseau().joueurs.has(id) else Color.GRAY


## « DUEL, NIVEAUX ÉGAUX »
func titre() -> String:
	return "%s, %s" % [MODES[cfg.mode], "NIVEAUX ÉGAUX" if cfg.egal else "VRAIS NIVEAUX"]


func accepter() -> void:
	if etat != "appel" or orga == reseau().moi or inscrits.has(reseau().moi):
		return
	if Arene.dedans or monde().envers.occupe:
		_dire("Termine d'abord ce que tu fais")
		return
	_oui.rpc_id(orga)


func refuser() -> void:
	if etat == "appel" and orga != reseau().moi:
		_non.rpc_id(orga)
		_vider()


@rpc("any_peer", "call_remote", "reliable")
func _oui() -> void:
	var id := multiplayer.get_remote_sender_id()
	if etat != "appel" or orga != reseau().moi or inscrits.has(id) or not convies(cfg).has(id):
		return
	inscrits.append(id)
	_dire("%s relève le défi" % _nom(id), _couleur(id))
	for i in convies(cfg):
		_inscrits.rpc_id(i, inscrits)
	change.emit()


@rpc("any_peer", "call_remote", "reliable")
func _non() -> void:
	var id := multiplayer.get_remote_sender_id()
	if etat == "appel" and orga == reseau().moi and convies(cfg).has(id):
		_dire("%s refuse le défi" % _nom(id), _couleur(id))
		inscrits.erase(id)
		if cfg.mode == "duel":
			_vider()


@rpc("any_peer", "call_remote", "reliable")
func _inscrits(l: Array) -> void:
	if etat == "appel" and multiplayer.get_remote_sender_id() == orga:
		inscrits = l
		change.emit()


## L'organisateur renonce, ou personne n'est venu
func annuler() -> void:
	if etat == "appel" and orga == reseau().moi:
		for id in convies(cfg):
			_annule.rpc_id(id)
		_vider()


@rpc("any_peer", "call_remote", "reliable")
func _annule() -> void:
	if multiplayer.get_remote_sender_id() != orga:
		return
	if etat == "appel":
		_dire("Le défi est annulé")
		_vider()


func _vider() -> void:
	etat = ""
	Difficulte.regler_alertes.call_deferred()
	orga = 0
	cfg = {}
	inscrits = []
	vies = {}
	gagnant = -1
	change.emit()


func composer() -> Array:
	var a := []
	var b := []
	match String(cfg.mode):
		"duel":
			a = [orga]
			b = inscrits.filter(func(i): return i != orga)
		"clans", "assaut":
			a = inscrits.filter(func(i): return reseau().clans.de(i).nom == cfg.nous)
			b = inscrits.filter(func(i): return reseau().clans.de(i).nom == cfg.contre)
		_:                                     # les plus forts choisis en premier, un pour chacun, puis dans l'autre sens
			var l := inscrits.duplicate()
			l.sort_custom(func(x, y): return int(reseau().joueurs[x].niveau) > int(reseau().joueurs[y].niveau))
			for i in l.size():
				(a if i % 4 in [0, 3] else b).append(l[i])
	return [a, b]


func complet() -> bool:
	var e := composer()
	return not e[0].is_empty() and not e[1].is_empty()


func commencer() -> void:
	if etat != "appel" or orga != reseau().moi:
		return
	if not complet():
		_dire("Il manque encore un adversaire")
		return
	cfg.equipes = composer()
	cfg.graine = randi() % 100000
	if cfg.mode == "assaut":
		cfg.camp = reseau().clans.camp(cfg.contre).duplicate(true)
		cfg.manches = 1
	var c := cfg
	for id in convies(c):
		if inscrits.has(id):
			_debut.rpc_id(id, c)
		else:
			_annule.rpc_id(id)
	_entrer(c)


@rpc("any_peer", "call_remote", "reliable")
func _debut(c: Dictionary) -> void:
	if etat != "appel" or multiplayer.get_remote_sender_id() != orga or not c.get("equipes") is Array:
		return
	var s := _cfg_sure(c)
	s.equipes = c.equipes
	s.graine = int(c.get("graine", 0))
	s.camp = Clans._camp_sur(c.get("camp", {}))
	if equipe_de(reseau().moi, s) < 0 or (s.mode == "assaut" and s.camp.is_empty()):
		return
	_entrer(s)


func _entrer(c: Dictionary) -> void:
	cfg = c
	etat = "entree"
	scores = [0, 0]
	manche = 0
	gagnant = -1
	drapeau = 1.0
	vies = {}
	for id in joueurs():
		vies[id] = true
	_prets = {}
	_a_envoyer = {}
	t = 40.0
	var m := monde()
	for x in [m.menu, m.forge, m.fiche, m.journal, m.grimoire, m.ecran_clan]:
		if x.visible:
			x.fermer()
	var attente := 8.0
	while attente > 0.0 and (m.envers.occupe or m.heros.fige or Arene.dedans):
		await get_tree().create_timer(0.1).timeout
		attente -= 0.1
		if etat != "entree" or monde() == null:
			return
	if Arene.dedans or m.envers.occupe:
		_abandonner()
		return
	lice = Lice.new()
	lice.id = "lice"
	lice.monde = m
	lice.heros = m.heros
	lice.duel = self
	await lice._ouvrir()
	if etat == "" or lice == null:
		return
	if orga == reseau().moi:
		_prets[orga] = true
	elif reseau().joueurs.has(orga):
		_pret.rpc_id(orga)


@rpc("any_peer", "call_remote", "reliable")
func _pret() -> void:
	if orga == reseau().moi and etat == "entree":
		_prets[multiplayer.get_remote_sender_id()] = true


# ================================================================ qui est qui

func joueurs() -> Array:
	return (cfg.get("equipes", [[], []])[0] as Array) + cfg.get("equipes", [[], []])[1]


func equipe_de(id: int, c := {}) -> int:
	var l: Array = (c if not c.is_empty() else cfg).get("equipes", [[], []])
	return 0 if l[0].has(id) else (1 if l[1].has(id) else -1)


func nous() -> int:
	return equipe_de(reseau().moi)


func couleur_equipe(e: int) -> Color:
	if cfg.mode in ["clans", "assaut"]:
		var c: Dictionary = reseau().clans.connus().get([cfg.nous, cfg.contre][e], {})
		if not c.is_empty():
			var k := Blason.couleur(int(c.teinte))
			return k.lightened(0.25) if k.get_luminance() < 0.35 else k
	return [BLEU, ROUGE][e]


func nom_equipe(e: int) -> String:
	if cfg.mode in ["clans", "assaut"]:
		return String([cfg.nous, cfg.contre][e])
	if cfg.mode == "duel" and not cfg.equipes[e].is_empty():
		return _nom(cfg.equipes[e][0]).to_upper().left(16)
	return ["LES BLEUS", "LES ROUGES"][e]


## 0 : la bannière
func debout(id: int) -> bool:
	return etat == "combat" and (drapeau > 0.0 if id == 0 else bool(vies.get(id, false)))


func part_de(id: int) -> float:
	if id == 0:
		return drapeau
	if not bool(vies.get(id, false)):
		return 0.0
	if id == reseau().moi:
		return clampf(monde().combat.pv / monde().combat.pv_max, 0.0, 1.0)
	var c = reseau().compagnons.get(id)
	return clampf(c.pv, 0.0, 1.0) if c != null and is_instance_valid(c) else 0.0


## Tous les participants présents, sauf nous
func _autres() -> Array:
	return joueurs().filter(func(i): return i != reseau().moi and reseau().joueurs.has(i))


# ================================================================ les coups

## Dégâts par seconde d'un héros de ce niveau (mesurés : 150 au niveau 3, 420 au niveau 19)
static func reference(niv: int) -> float:
	return 100.0 + 17.0 * niv


## Un coup sur quelqu'un d'en face ; rend la part de vie qu'il devrait enlever
func frapper(id: int, degats: float, elan: Vector3, etourdi: float) -> float:
	if etat != "combat" or not bool(vies.get(reseau().moi, false)) or not debout(id):
		return 0.0
	var c: Combat = monde().combat
	var moi_niv := c.niveau_heros()
	var lui: int = int(reseau().joueurs[id].niveau) if id and not cfg.egal and reseau().joueurs.has(id) else moi_niv
	var k: float = FORCE.magicien if c.avec_magie() else (float(FORCE.get(c.duo[0], 1.0)) + float(FORCE.get(c.duo[1], 1.0))) * 0.5
	var part := minf(degats / (reference(lui) * VIE * k), COUP_MAX)
	var a: Array = _a_envoyer.get(id, [0.0, Vector3.ZERO, 0.0])
	_a_envoyer[id] = [a[0] + part, (a[1] + elan).limit_length(14.0), maxf(a[2], etourdi)]
	return part


func _envoyer() -> void:
	for id in _a_envoyer:
		var a: Array = _a_envoyer[id]
		if id == 0:
			if orga == reseau().moi:
				_banniere(a[0])
			else:
				_sur_banniere.rpc_id(orga, a[0])
		elif reseau().joueurs.has(id):
			_coup.rpc_id(id, a[0], a[1], a[2])
	_a_envoyer.clear()


@rpc("any_peer", "call_remote", "reliable")
func _coup(part: float, elan: Vector3, etourdi: float) -> void:
	var id := multiplayer.get_remote_sender_id()
	if etat != "combat" or not bool(vies.get(reseau().moi, false)) or equipe_de(id) < 0 or equipe_de(id) == nous() or not (is_finite(part) and elan.is_finite()):
		return
	var c: Combat = monde().combat
	var h: Heros = monde().heros
	var deja: float = _recu.get(id, 0.0)
	part = clampf(part, 0.0, minf(COUP_MAX, maxf(RAFALE - deja, 0.0)))
	elan = elan.limit_length(14.0)
	if part <= 0.0:
		if not h.intouchable() and not c.parade:
			h.velocity += h.grav.transposed() * elan * 0.6
			_sonner(etourdi)
		return
	if c.parade and c._invuln > 0.0:
		return                                  # le reste d'une rafale déjà parée
	if not c.parade and not h.intouchable():
		c._invuln = 0.0                         # l'instant de grâce après un coup vaut contre les monstres, pas contre une rafale de joueur
	var nettes := c.parades_nettes
	var avant := c.pv
	h.subir(part * c.pv_max, elan)
	if c.parades_nettes > nettes:
		_coup.rpc_id(id, 0.05, (h.avant_monde() + Vector3.UP * 0.4) * 6.0, 0.6)      # la riposte
	elif c.pv < avant:
		_recu[id] = deja + part
		_sonner(etourdi)


func _sonner(s: float) -> void:
	if s > 0.0 and _anti <= 0.0:
		monde().combat._etourdi = maxf(monde().combat._etourdi, minf(s, 0.9))
		_anti = 4.0


@rpc("any_peer", "call_remote", "reliable")
func _sur_banniere(part: float) -> void:
	var id := multiplayer.get_remote_sender_id()
	if orga == reseau().moi and equipe_de(id) == 0 and bool(vies.get(id, false)):
		_banniere(clampf(part, 0.0, COUP_MAX * 2.0))


## La bannière tient plus longtemps qu'un joueur, d'autant plus que les attaquants sont nombreux
func _banniere(part: float) -> void:
	if etat != "combat" or drapeau <= 0.0:
		return
	drapeau = maxf(drapeau - part / (2.0 + 1.5 * cfg.equipes[0].size()), 0.0)
	if drapeau <= 0.0:
		_finir_manche(0)


## Notre héros vient de perdre toute sa vie : vrai si c'est à la Lice de s'en occuper (Combat._tomber)
func a_terre() -> bool:
	if not dans_la_lice():
		return false
	var c: Combat = monde().combat
	if etat != "combat" or not bool(vies.get(reseau().moi, false)):
		c.pv = maxf(c.pv, 1.0)
		return true
	c._interrompre()
	c.pv = 0.0
	_a_envoyer.clear()
	if cfg.mode == "assaut":
		_revient = RETOUR[nous()]
	for id in _autres():
		_terre.rpc_id(id)
	_tombe(reseau().moi)
	lice.eliminer()
	return true


@rpc("any_peer", "call_remote", "reliable")
func _terre() -> void:
	_tombe(multiplayer.get_remote_sender_id())


func _tombe(id: int) -> void:
	if not bool(vies.get(id, false)):
		return
	vies[id] = false
	if etat == "combat":
		_dire("%s à terre" % ("Te voilà" if id == reseau().moi else "%s est" % _nom(id)), couleur_equipe(maxi(equipe_de(id), 0)))
	_juger()
	change.emit()


## Assaut : on revient se battre
@rpc("any_peer", "call_remote", "reliable")
func _debout_a_nouveau() -> void:
	var id := multiplayer.get_remote_sender_id()
	if vies.has(id):
		vies[id] = true


# ================================================================ les manches (tenues par l'organisateur)

func _juger() -> void:
	if orga != reseau().moi or etat != "combat" or cfg.mode == "assaut":
		return
	for e in 2:
		if not (cfg.equipes[e] as Array).any(func(i): return bool(vies.get(i, false))):
			_finir_manche(1 - e)
			return


func _lancer_manche() -> void:
	for id in _autres():
		_manche.rpc_id(id, manche + 1, scores, cfg.equipes)
	_ouvrir_manche(manche + 1)


@rpc("any_peer", "call_remote", "reliable")
func _manche(n: int, s: Array, e: Array) -> void:
	if multiplayer.get_remote_sender_id() != orga or not dans_la_lice() or s.size() != 2 or e.size() != 2:
		return
	scores = s
	cfg.equipes = e
	_ouvrir_manche(n)


func _ouvrir_manche(n: int) -> void:
	manche = n
	etat = "decompte"
	t = 3.6
	_sonne = 4
	drapeau = 1.0
	gagnant = -1
	_a_envoyer.clear()
	_recu.clear()
	vies = {}
	for id in joueurs():
		vies[id] = true
	if lice and is_instance_valid(lice):
		lice.placer_manche()
	change.emit()


func _finir_manche(g: int) -> void:
	if orga != reseau().moi or etat != "combat":
		return
	if g >= 0:
		scores[g] += 1
	for id in _autres():
		_resultat.rpc_id(id, g, scores)
	_montrer_resultat(g)


@rpc("any_peer", "call_remote", "reliable")
func _resultat(g: int, s: Array) -> void:
	if multiplayer.get_remote_sender_id() == orga and dans_la_lice() and s.size() == 2:
		scores = s
		_montrer_resultat(g)


func _montrer_resultat(g: int) -> void:
	etat = "entre"
	gagnant = g
	t = 4.0
	_a_envoyer.clear()
	monde().combat.relacher()
	Bruits.jouer(monde().heros, "sonnette", monde().heros.global_position, 0.7 if g != nous() else 1.1, 0.0)
	change.emit()


func fini() -> bool:
	return scores.max() >= int(cfg.manches) or manche >= int(cfg.manches) * 2 + 1


@rpc("any_peer", "call_remote", "reliable")
func _fin(g: int) -> void:
	if multiplayer.get_remote_sender_id() == orga and dans_la_lice():
		_terminer(g)


func _terminer(g: int) -> void:
	etat = "fin"
	gagnant = g
	t = 6.0
	if g >= 0 and nous() >= 0:
		var c: Clans = reseau().clans
		c.duels[0 if g == nous() else 1] += 1
		monde().combat.sauver()
		if g == nous() and c.a_un_clan() and not cfg.equipes[1 - g].any(func(i): return c.de(i).nom == c.mien.nom):
			c.exploit({"assaut": 6, "clans": 4}.get(cfg.mode, 1))
	change.emit()


# ================================================================ partir

## On quitte le combat en cours (menu du clan, ou impossible d'entrer)
func abandonner() -> void:
	if etat == "appel":
		annuler()
		refuser()
	elif dans_la_lice():
		_abandonner()


func _abandonner() -> void:
	for id in _autres():
		_parti.rpc_id(id)
	_quitter_lice()


@rpc("any_peer", "call_remote", "reliable")
func _parti() -> void:
	_retirer(multiplayer.get_remote_sender_id())


func _retirer(id: int) -> void:
	if not dans_la_lice() or equipe_de(id) < 0:
		return
	_dire("%s a quitté le combat" % _nom(id), couleur_equipe(equipe_de(id)))
	vies.erase(id)
	_prets.erase(id)
	for e in cfg.equipes:
		e.erase(id)
	if id == orga:
		if etat != "fin":
			_dire("Le combat s'arrête : l'organisateur est parti")
		_quitter_lice()
		return
	if orga == reseau().moi and etat != "fin":
		for e in 2:
			if cfg.equipes[e].is_empty():
				for i in _autres():
					_fin.rpc_id(i, 1 - e)
				_terminer(1 - e)
				return
		_juger()


## La liste des joueurs a changé (Reseau)
func verifier() -> void:
	if etat == "appel":
		if not reseau().joueurs.has(orga):
			_vider()
		else:
			inscrits = inscrits.filter(func(i): return reseau().joueurs.has(i))
	elif dans_la_lice():
		for id in joueurs():
			if not reseau().joueurs.has(id):
				_retirer(id)


## La partie en ligne se ferme
func fermer() -> void:
	if dans_la_lice():
		_quitter_lice()
	elif etat != "":
		_vider()


func _quitter_lice() -> void:
	var l := lice
	lice = null
	_vider()
	if monde():
		var c: Combat = monde().combat
		c.pv = c.pv_max
		c.mana = c.mana_max
		c._etourdi = 0.0
	if l and is_instance_valid(l):
		l.partir()


# ================================================================ à chaque pas

func _physics_process(dt: float) -> void:
	if etat == "":
		return
	var m := monde()
	if m == null:
		return
	t -= dt
	_anti = maxf(_anti - dt, 0.0)
	for id in _recu:
		_recu[id] = maxf(float(_recu[id]) - dt * RAFALE, 0.0)
	var chef: bool = orga == reseau().moi
	match etat:
		"appel":
			if chef:
				if complet() and inscrits.size() == convies(cfg).size() + 1 or (t <= 0.0 and complet()):
					commencer()
				elif t <= 0.0:
					_dire("Personne n'a relevé le défi")
					annuler()
			elif t <= -6.0:
				_vider()
		"entree":
			if chef and _prets.has(orga) and (_prets.size() >= joueurs().size() or t <= 0.0):
				for id in joueurs().filter(func(i): return not _prets.has(i)):
					for i in _autres():
						_absent.rpc_id(i, id)
					_retirer(id)
				if etat == "entree":
					_lancer_manche()
			elif t <= -25.0:
				_abandonner()
		"decompte":
			var n := ceili(t)
			if n < _sonne and n >= 0:
				_sonne = n
				Bruits.jouer(m.heros, "cristal" if n > 0 else "sonnette", m.heros.global_position, 0.8 if n > 0 else 1.3)
			if t <= 0.0:
				etat = "combat"
				t = ASSAUT if cfg.mode == "assaut" else MANCHE
				m.heros.fige = false
		"combat":
			if Engine.get_physics_frames() % 8 == 0:
				_envoyer()
			if not bool(vies.get(reseau().moi, true)):
				m.combat.pv = 0.0
				if cfg.mode == "assaut":
					_revient -= dt
					if _revient <= 0.0:
						vies[reseau().moi] = true
						for id in _autres():
							_debout_a_nouveau.rpc_id(id)
						lice.revenir()
			if chef:
				_t_etat -= dt
				if _t_etat <= 0.0 and cfg.mode == "assaut":
					_t_etat = 0.3
					for id in _autres():
						_etat_banniere.rpc_id(id, drapeau, t)
				if t <= 0.0:
					_finir_manche(1 if cfg.mode == "assaut" else _aux_points())
			else:
				t = maxf(t, 0.0)
		"entre":
			if chef and t <= 0.0:
				if fini():
					var g := -1 if scores[0] == scores[1] else (0 if scores[0] > scores[1] else 1)
					for id in _autres():
						_fin.rpc_id(id, g)
					_terminer(g)
				else:
					_lancer_manche()
		"fin":
			if t <= 0.0:
				_quitter_lice()


@rpc("any_peer", "call_remote", "reliable")
func _absent(id: int) -> void:
	if multiplayer.get_remote_sender_id() == orga:
		if id == reseau().moi:
			_quitter_lice()
		else:
			_retirer(id)


@rpc("any_peer", "call_remote", "unreliable")
func _etat_banniere(p: float, reste: float) -> void:
	if multiplayer.get_remote_sender_id() == orga and etat == "combat":
		drapeau = p
		t = reste


## Au bout du temps : l'équipe à qui il reste le plus de vie
func _aux_points() -> int:
	var s := [0.0, 0.0]
	for e in 2:
		for id in cfg.equipes[e]:
			s[e] += part_de(id) / maxf(cfg.equipes[e].size(), 1.0)
	return -1 if absf(s[0] - s[1]) < 0.02 else (0 if s[0] > s[1] else 1)


# ================================================================ la touche « agir »

func invite() -> String:
	if etat != "appel":
		return ""
	if orga == reseau().moi:
		return "%s : COMMENCER À %d" % [Touches.nom("agir"), inscrits.size()] if complet() else "DÉFI LANCÉ, ON ATTEND UNE RÉPONSE (%d)" % ceili(maxf(t, 0.0))
	return "EN PLACE, ÇA VA COMMENCER" if inscrits.has(reseau().moi) else "%s : RELEVER LE DÉFI DE %s (%s)" % [Touches.nom("agir"), _nom(orga).to_upper().left(16), titre()]


func agir() -> bool:
	if etat != "appel":
		return false
	if orga == reseau().moi:
		if not complet():
			return false
		commencer()
	elif inscrits.has(reseau().moi):
		return false
	else:
		accepter()
	return true
