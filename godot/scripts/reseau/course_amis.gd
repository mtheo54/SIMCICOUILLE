class_name CourseAmis
extends Node
## Course de skate entre amis, départ commun. Celui qui « agit » au départ d'un circuit lance un appel ; les amis présents dans
## la ville du dessous acceptent d'une touche, où qu'ils soient, et tout le monde se retrouve sur la grille. Quand ils sont tous
## là, ou que l'organisateur s'impatiente, le décompte part. Personne n'est venu : course contre les trois adversaires.
##
## Chacun mesure son propre temps : c'est lui qui classe à l'arrivée. Pendant la course, chacun dit où il en est.
## Le décompte d'un invité est raccourci du temps que met le message à venir : les départs sont simultanés.

const ATTENTE := 20.0
const APRES := 60.0                       # le premier arrivé, les autres ont ce délai pour finir

var etat := ""                            # "", appel, course, fini
var orga := 0
var circuit := ""
var inscrits: Array = []                  # dans l'ordre d'arrivée : leur place sur la grille
var avances := {}                         # id → [mètres, vitesse, heure de réception]
var temps := {}
var partis := {}
var t := 0.0
var _sur_grille := false
var _aller := 0.0                         # secondes que met un message de l'organisateur
var _prevenus := {}
var _t_avance := 0.0


func _route(id := "") -> RouteSkate:
	if Reseau.monde and is_instance_valid(Reseau.monde):
		for r in Reseau.monde.envers.circuits:
			if r.id == (id if id != "" else circuit):
				return r
	return null


func _en_bas() -> bool:
	return Reseau.actif and Reseau.ma_zone == 1 and Reseau.monde != null and is_instance_valid(Reseau.monde)


func possible() -> bool:
	return _en_bas() and not Reseau._voisins(1).is_empty()


func _nom(id: int) -> String:
	return Reseau.joueurs[id].nom if Reseau.joueurs.has(id) else "Parti"


func _dire(texte: String, id := 0) -> void:
	if Reseau.monde and is_instance_valid(Reseau.monde):
		Reseau.monde.ecran.message(texte, Reseau.COULEURS[int(Reseau.joueurs[id].teinte) % Reseau.PLACES] if Reseau.joueurs.has(id) else Envers.CYAN)


# ================================================================ l'appel

## Au départ d'un circuit, ou pour une revanche
func proposer(r: RouteSkate) -> void:
	if etat == "appel" and orga != Reseau.moi:
		rejoindre()
	elif etat == "course":
		_dire("La course précédente n'est pas finie")
	elif not possible():
		r.defier()
	else:
		_ouvrir(r.id, Reseau.moi)
		_prevenus.clear()
		_placer()
		_prevenir()


func _ouvrir(c: String, qui: int) -> void:
	etat = "appel"
	circuit = c
	orga = qui
	inscrits = [qui]
	avances = {}
	temps = {}
	partis = {}
	t = ATTENTE
	_sur_grille = false
	_aller = 0.0


func _prevenir() -> void:
	for id in Reseau.joueurs:
		if id != Reseau.moi and _prevenus.get(id, -9) != Reseau.joueurs[id].zone:
			_prevenus[id] = Reseau.joueurs[id].zone
			_appel.rpc_id(id, circuit, t)
			_inscrits.rpc_id(id, inscrits)


@rpc("any_peer", "call_remote", "reliable")
func _appel(c: String, reste: float) -> void:
	var qui := multiplayer.get_remote_sender_id()
	if not RouteSkate.CIRCUITS.has(c) or not Reseau.actif:
		return
	if not _en_bas():
		_dire("%s prépare une course de skate dans la ville du dessous" % _nom(qui), qui)
		return
	if etat == "course" and inscrits.has(Reseau.moi) and not partis.has(Reseau.moi) and not temps.has(Reseau.moi):
		return
	if etat == "appel" and qui > orga:
		return                                # deux appels à la fois : le plus ancien joueur l'emporte
	var deja := etat == "appel" and inscrits.has(Reseau.moi)
	_ouvrir(c, qui)
	t = reste
	Bruits.jouer(Reseau.monde.heros, "cristal", Reseau.monde.heros.global_position, 1.2)
	_dire("%s lance une course : %s" % [_nom(qui), RouteSkate.CIRCUITS[c].nom], qui)
	if deja:
		rejoindre()


func rejoindre() -> void:
	if etat == "appel" and orga != Reseau.moi and not _sur_grille:
		_ping.rpc_id(orga, Time.get_ticks_msec())
		_inscrire.rpc_id(orga)


@rpc("any_peer", "call_remote", "reliable")
func _inscrire() -> void:
	var id := multiplayer.get_remote_sender_id()
	if etat != "appel" or orga != Reseau.moi or inscrits.has(id) or not Reseau.joueurs.has(id) or inscrits.size() >= Reseau.PLACES:
		return
	inscrits.append(id)
	_dire("%s est sur la grille" % _nom(id), id)
	_diffuser()


func _diffuser() -> void:
	for id in Reseau._voisins(1):
		_inscrits.rpc_id(id, inscrits)


@rpc("any_peer", "call_remote", "reliable")
func _inscrits(l: Array) -> void:
	if etat != "appel" or multiplayer.get_remote_sender_id() != orga:
		return
	inscrits = l
	if inscrits.has(Reseau.moi) and not _sur_grille:
		_placer()


func _placer() -> void:
	var r := _route()
	if r == null:
		return
	_sur_grille = true
	for autre in Reseau.monde.envers.circuits:
		autre.oublier()
	r.attendre(inscrits.find(Reseau.moi))


@rpc("any_peer", "call_remote", "reliable")
func _ping(m: int) -> void:
	_pong.rpc_id(multiplayer.get_remote_sender_id(), m)


@rpc("any_peer", "call_remote", "reliable")
func _pong(m: int) -> void:
	if multiplayer.get_remote_sender_id() == orga:
		_aller = clampf((Time.get_ticks_msec() - m) / 2000.0, 0.0, 0.5)


# ================================================================ la course

## L'organisateur n'attend plus personne
func partir() -> void:
	if etat != "appel" or orga != Reseau.moi:
		return
	var r := _route()
	if inscrits.size() < 2:
		for id in Reseau.joueurs:
			if id != Reseau.moi:
				_annule.rpc_id(id)
		_oublier()
		if r:
			r.defier()
		return
	for id in Reseau._voisins(1):
		_depart.rpc_id(id, inscrits)
	_lancer(0.0)


@rpc("any_peer", "call_remote", "reliable")
func _depart(l: Array) -> void:
	if etat != "appel" or multiplayer.get_remote_sender_id() != orga:
		return
	inscrits = l
	if _sur_grille and inscrits.has(Reseau.moi):
		_lancer(_aller)
	else:
		_oublier()                            # ils partent sans nous


func _lancer(retard: float) -> void:
	etat = "course"
	t = 0.0
	for id in inscrits:
		avances[id] = [0.0, 0.0, 0]
	var r := _route()
	if r:
		r.decompter(retard)


func _process(dt: float) -> void:
	if etat == "appel":
		t = maxf(t - dt, 0.0)
		if orga == Reseau.moi:
			_prevenir()
			if t <= 0.0 or (t < ATTENTE - 1.0 and inscrits.size() > Reseau._voisins(1).size()):
				partir()
		elif t <= 0.0:
			t = 0.0
	elif etat == "course":
		if not temps.is_empty():
			t += dt
			if t > APRES:
				for id in inscrits:
					if not temps.has(id):
						partis[id] = true
				_bilan()
				return
		var r := _route()
		_t_avance -= dt
		if r and r.phase == "course" and r.amis and _t_avance <= 0.0:
			_t_avance = 0.1
			for id in inscrits:
				if id != Reseau.moi and Reseau.joueurs.has(id):
					_avance.rpc_id(id, r.avance, r.heros.velocity.length())


@rpc("any_peer", "call_remote", "unreliable_ordered", 2)
func _avance(m: float, vit: float) -> void:
	var id := multiplayer.get_remote_sender_id()
	if etat == "course" and inscrits.has(id):
		avances[id] = [m, clampf(vit, 0.0, 80.0), Time.get_ticks_msec()]


## Notre héros passe la ligne (RouteSkate._arriver)
func arrive(chrono: float) -> void:
	if etat != "course":
		return
	temps[Reseau.moi] = chrono
	for id in inscrits:
		if id != Reseau.moi and Reseau.joueurs.has(id):
			_arrive.rpc_id(id, chrono)
	_bilan()


@rpc("any_peer", "call_remote", "reliable")
func _arrive(chrono: float) -> void:
	var id := multiplayer.get_remote_sender_id()
	if etat == "course" and inscrits.has(id) and not temps.has(id):
		temps[id] = chrono
		_dire("%s passe la ligne : %s" % [_nom(id), Envers.temps(chrono)], id)
		_bilan()


## Notre héros a quitté la route, ou la ville
func abandonner() -> void:
	if etat == "course" and inscrits.has(Reseau.moi) and not temps.has(Reseau.moi):
		partis[Reseau.moi] = true
		for id in inscrits:
			if id != Reseau.moi and Reseau.joueurs.has(id):
				_abandon.rpc_id(id)
		_bilan()
	elif etat == "appel" and _sur_grille:
		for id in Reseau.joueurs:
			if id != Reseau.moi:
				if orga == Reseau.moi:
					_annule.rpc_id(id)
				elif id == orga:
					_abandon.rpc_id(id)
		_oublier()


@rpc("any_peer", "call_remote", "reliable")
func _abandon() -> void:
	_sans(multiplayer.get_remote_sender_id())


@rpc("any_peer", "call_remote", "reliable")
func _annule() -> void:
	if etat == "appel" and multiplayer.get_remote_sender_id() == orga:
		_lacher()


func _sans(id: int) -> void:
	if not inscrits.has(id) or partis.has(id):
		return
	if etat == "course" and not temps.has(id):
		partis[id] = true
		_dire("%s abandonne la course" % _nom(id), id)
		_bilan()
	elif etat == "appel" and orga == Reseau.moi:
		inscrits.erase(id)
		_diffuser()


## La liste des joueurs a changé : quelqu'un a pu partir ou remonter
func verifier() -> void:
	if etat in ["", "fini"]:
		return
	if etat == "appel" and orga != Reseau.moi and (not Reseau.joueurs.has(orga) or Reseau.joueurs[orga].zone != 1):
		_lacher()
		return
	for id in inscrits.duplicate():
		if id != Reseau.moi and (not Reseau.joueurs.has(id) or Reseau.joueurs[id].zone != 1):
			_sans(id)


## L'appel est annulé : on redevient libre
func _lacher() -> void:
	var r := _route()
	var y_etait := _sur_grille
	_oublier()
	if y_etait and r:
		r.oublier()
		_dire("La course est annulée")


func _oublier() -> void:
	etat = ""
	inscrits = []
	_sur_grille = false


func fermer() -> void:
	if etat == "appel":
		_lacher()
	else:
		_oublier()


## Tout le monde est arrivé, ou a abandonné
func _bilan() -> void:
	var r := _route()
	if r and r.amis and r.phase == "fini":
		r.place = place(r.avance)
	if not inscrits.all(func(id): return temps.has(id) or partis.has(id)):
		return
	etat = "fini"
	if r and r.amis and r.phase == "fini":
		r.bilan_t = 9.0                       # le classement final reste affiché, le temps d'une revanche
	var l := classement()
	if not l.is_empty() and l[0].temps > 0.0:
		_dire("Victoire de %s" % l[0].nom if l[0].id != Reseau.moi else "Tu gagnes la course !", l[0].id)


# ================================================================ affichage

## Mètres parcourus par un coureur, prolongés depuis son dernier message
func ou_en_est(id: int) -> float:
	if id == Reseau.moi:
		var r := _route()
		return r.avance if r else 0.0
	var a: Array = avances.get(id, [0.0, 0.0, 0])
	return a[0] + a[1] * minf((Time.get_ticks_msec() - a[2]) / 1000.0, 0.3)


## Pour comparer : à égalité, au départ, l'ordre de la grille décide, le même sur tous les écrans
func _rang(id: int, avance: float) -> float:
	return avance - inscrits.find(id) * 0.5


func place(avance: float) -> int:
	var p := 1
	for id in inscrits:
		if id == Reseau.moi or partis.has(id):
			continue
		if temps.has(Reseau.moi):
			p += int(temps.has(id) and temps[id] < temps[Reseau.moi])
		else:
			p += int(temps.has(id) or _rang(id, ou_en_est(id)) > _rang(Reseau.moi, avance))
	return p


## [{id, nom, couleur, temps, avance, parti}], du premier au dernier
func classement() -> Array:
	var l := inscrits.map(func(id): return {"id": id, "nom": _nom(id), "temps": float(temps.get(id, 0.0)), "avance": ou_en_est(id), "parti": partis.has(id),
		"couleur": Reseau.COULEURS[int(Reseau.joueurs[id].teinte) % Reseau.PLACES] if Reseau.joueurs.has(id) else Color.GRAY})
	l.sort_custom(func(a, b):
		if a.parti != b.parti:
			return b.parti
		if (a.temps > 0.0) != (b.temps > 0.0):
			return a.temps > 0.0
		return a.temps < b.temps if a.temps > 0.0 else _rang(a.id, a.avance) > _rang(b.id, b.avance))
	return l


func _libre() -> bool:
	if not _en_bas() or etat != "appel" or orga == Reseau.moi or _sur_grille or t <= 0.0:
		return false
	var r: RouteSkate = Reseau.monde.envers.route
	return not (r and r.en_route and r.duel and r.phase in ["course", "decompte"]) and not Reseau.monde.envers.occupe


func invite() -> String:
	return "%s : REJOINDRE LA COURSE DE %s   (%s, %d S)" % [Touches.nom("agir"), _nom(orga).to_upper(), RouteSkate.CIRCUITS[circuit].nom, ceili(t)] if _libre() else ""


func agir() -> bool:
	if not _libre():
		return false
	rejoindre()
	return true
