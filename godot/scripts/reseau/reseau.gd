extends Node
## Jeu en ligne : on rejoint le monde de celui qui héberge (huit joueurs au plus).
##
## Le monde est entièrement fabriqué à partir de sa graine : l'hôte l'envoie, chacun construit le même chez lui.
## Chaque ordinateur fait vivre les mêmes monstres, mais un seul décide : le directeur de la zone (en haut, ou dans la ville du
## dessous). C'est le premier arrivé dans la zone ; s'il s'en va, un autre prend la suite sans que rien ne disparaisse.
## Les autres reçoivent ses décisions (naissances, attaques, morts, positions) et lui envoient les coups qu'ils portent.
## Les coups REÇUS se jugent chez celui qui les reçoit : une esquive réussie à l'écran est toujours une esquive.
##
## Le transport est interchangeable : Steam (salon.gd) entre amis, ou une adresse IP. Rien ici ne dépend de Steam.
## Mode d'emploi : docs/PORTAGE_GODOT.md, « Jeu en ligne ».

const VERSION := 10                        # à augmenter dès que les messages ou la génération du monde changent
const PORT := 24555
const PLACES := 8
const COULEURS := [Color(1.0, 0.78, 0.25), Color(0.35, 0.8, 1.0), Color(1.0, 0.45, 0.6), Color(0.55, 1.0, 0.5),
	Color(0.75, 0.55, 1.0), Color(1.0, 0.55, 0.2), Color(0.3, 1.0, 0.85), Color(0.95, 0.95, 1.0)]
## Les seules décisions qu'un directeur peut faire rejouer aux autres
const ORDRES := ["commencer_numero", "_agir", "_commencer", "_nouvelle", "_ordonner", "enrager",
	"lancer", "briser", "ouvrir", "_casser", "_nuit", "_changer", "_faire_la_morte", "_avaler", "_lancer_renvoi"]      # les boss de duel, dans la galerie
## Ce qu'un joueur fait à un boss qu'il ne dirige pas : le directeur le joue pour tous
const DEMANDES := ["se_blesser", "etre_paree", "briser", "ouvrir", "_lancer_renvoi", "_ailleurs"]
const ACTES := ["incanter", "rate", "sort", "coup", "tirer", "salto", "talent", "art", "maitre"]

signal change                             # liste des joueurs, état de la connexion
signal echec(texte: String)

var actif := false                        # une partie en ligne est ouverte
var hote := false
var moi := 1
var pseudo := ""
var port := PORT
var monde: Node
var joueurs := {}                         # id -> {nom, classe, niveau, zone, teinte}
var compagnons := {}                      # id -> Compagnon
const ZONES := 8                          # en haut, ville du dessous, les quatre mines, la lice des duels, puis l'arène de la galerie
const LICE := 6
const SALLE := 7
var directeurs := [0, 0, 0, 0, 0, 0, 0, 0]                # zone -> id
var ma_zone := 0                          # 0 : en haut, 1 : ville du dessous, −1 : seul (face cachée)
var en_menu := false                      # un écran est ouvert : en ligne le jeu ne se fige pas, le héros attend
var sans_credit := false                  # un coup porté par un autre : ni expérience ni maîtrise pour nous
var salon: Salon
var course: CourseAmis                    # courses de skate, départ commun
var clans: Clans                          # clans et camps (servent aussi quand on joue seul)
var salle: Salle                          # la galerie des boss à plusieurs
var duel: Duel                            # combats entre joueurs
var etat := ""                            # ce qui se passe, pour l'écran « En ligne »
var _a_heberger := ""
var _info := {}                           # l'invité : ce que l'hôte a envoyé de son monde
var _attente := false                     # l'hôte n'a pas encore confirmé notre zone
var _ordre := false                       # on exécute une décision du directeur
var _betes := {}                          # numéro -> monstre
var _vus := {}                            # numéro -> [position, vitesse, âge]
var _coups := {}                          # numéro -> [dégâts, impulsion, point] à envoyer
var _nouveaux: Array = []
var _compteur := 0
var _t_moi := 0.0
var _tour_moi := 0
var _t_etats := 0.0
var _t_vise := 0.0
var _t_fiche := 0.0
var _connexion := 0.0
var _voile: CanvasLayer
var _heros_actif := true                  # avant l'ouverture d'un écran


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = 100            # après les monstres et les héros
	multiplayer.connected_to_server.connect(_entre)
	multiplayer.connection_failed.connect(func(): _rompre("Impossible de rejoindre ce monde."))
	multiplayer.server_disconnected.connect(func(): _rompre("L'hôte a fermé son monde."))
	multiplayer.peer_disconnected.connect(_parti)
	salon = Salon.new()
	add_child(salon)
	course = CourseAmis.new()
	course.name = "Course"                  # les messages passent par ce nom : le même chez tous
	add_child(course)
	clans = Clans.new()
	clans.name = "Clans"
	add_child(clans)
	duel = Duel.new()
	duel.name = "Duel"
	add_child(duel)
	salle = Salle.new()
	salle.name = "Salle"
	add_child(salle)


func invite() -> bool:
	return actif and not hote


# ================================================================ ouvrir, rejoindre, quitter

## Depuis l'accueil : l'ouverture se fait dès que le monde est construit
func heberger_bientot(mode: String) -> void:
	_a_heberger = mode


## Ouvre le monde en cours. mode : « steam » ou « ip »
func heberger(mode: String) -> void:
	if actif:
		return
	if mode == "steam":
		etat = "Ouverture du salon Steam…"
		change.emit()
		salon.ouvrir()                        # la suite dans ouvert()
		return
	var p := ENetMultiplayerPeer.new()
	if OS.has_environment("ONIRIQUE_ESSAI"):
		p.set_bind_ip("127.0.0.1")
	if p.create_server(port, PLACES - 1) != OK:
		etat = ""
		echec.emit("Le port %d est déjà pris." % port)
		return
	ouvert(p)


## Le salon (ou le serveur) est prêt
func ouvert(p: MultiplayerPeer) -> void:
	multiplayer.multiplayer_peer = p
	actif = true
	hote = true
	moi = 1
	etat = ""
	ma_zone = _zone_actuelle()
	directeurs = [0, 0, 0, 0, 0, 0, 0, 0]
	joueurs = {1: _fiche_moi()}
	_elire()
	_recenser()
	change.emit()


func rejoindre_ip(adresse: String) -> void:
	if actif:
		return
	var p := ENetMultiplayerPeer.new()
	if p.create_client(adresse, port) != OK:
		echec.emit("Adresse incorrecte.")
		return
	rejoindre(p)


## Transport prêt à se connecter (adresse IP ou salon Steam)
func rejoindre(p: MultiplayerPeer) -> void:
	etat = "Connexion…"
	_connexion = 20.0
	multiplayer.multiplayer_peer = p
	change.emit()


func _entre() -> void:
	moi = multiplayer.get_unique_id()
	_patienter(1)
	_bonjour.rpc_id(1, VERSION, _nom())


## La construction du monde fige un ordinateur plusieurs secondes : on ne coupe pas pour si peu
func _patienter(id: int) -> void:
	var e := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if e and e.get_peer(id):
		e.get_peer(id).set_timeout(0, 60000, 90000)


func quitter() -> void:
	if not actif and etat == "":
		return
	course.fermer()
	duel.fermer()
	if hote:
		salon.fermer()
	elif actif:
		salon.quitter()
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	for id in compagnons:
		if is_instance_valid(compagnons[id]):
			compagnons[id].queue_free()
	compagnons.clear()
	joueurs.clear()
	_betes.clear()
	_vus.clear()
	_coups.clear()
	_nouveaux.clear()
	actif = false
	hote = false
	moi = 1
	etat = ""
	_info = {}
	_attente = false
	_connexion = 0.0
	if en_menu:
		en_menu = false                       # l'écran est encore ouvert : seul de nouveau, le jeu se fige
		get_tree().paused = true
		if monde and is_instance_valid(monde):
			monde.heros.actif = _heros_actif
	change.emit()


## La liaison est tombée : l'invité garde ce qu'il a gagné et revient à l'accueil
func _rompre(texte: String) -> void:
	var etait := actif
	if etait and monde and is_instance_valid(monde):
		monde.combat.sauver()
	quitter()
	en_menu = false
	_voiler("")
	echec.emit(texte)
	if etait:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/accueil.tscn")
		_annoncer.call_deferred(texte)


func _annoncer(texte: String) -> void:
	_voiler(texte)
	await get_tree().create_timer(2.5).timeout
	_voiler("")


## Écran noir et une phrase, par-dessus tout
func _voiler(texte: String) -> void:
	if _voile:
		_voile.queue_free()
		_voile = null
	if texte == "":
		return
	_voile = CanvasLayer.new()
	_voile.layer = 90
	add_child(_voile)
	var f := ColorRect.new()
	f.color = ThemeOnirique.NUIT
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	_voile.add_child(f)
	var l := ThemeOnirique.texte(texte, 40, ThemeOnirique.OR, true)
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	f.add_child(l)


# ---------------------------------------------------------------- accueil d'un invité

@rpc("any_peer", "call_remote", "reliable")
func _bonjour(version: int, nom: String) -> void:
	if not hote:
		return
	var id := multiplayer.get_remote_sender_id()
	if version != VERSION:
		_refus.rpc_id(id, "Vos jeux n'ont pas la même version : mettez-les à jour tous les deux.")
		return
	if joueurs.size() >= PLACES:
		_refus.rpc_id(id, "Ce monde est complet.")
		return
	_patienter(id)
	if monde:
		monde.ecran.message("%s arrive…" % nom.left(24), COULEURS[1])
	_bienvenue.rpc_id(id, {"graine": monde.gen.graine, "quetes": monde.quetes.etat(), "hote": _nom(),
		"sanctuaires": monde.sanctuaires.map(func(s): return [s.etat, s.vague]), "camps": clans.camps.values(), "galerie": Partie.galerie})


@rpc("authority", "call_remote", "reliable")
func _refus(texte: String) -> void:
	_rompre(texte)


@rpc("authority", "call_remote", "reliable")
func _bienvenue(info: Dictionary) -> void:
	if hote or actif:
		return
	if monde and is_instance_valid(monde):
		monde.combat.sauver()                 # on quitte son propre monde proprement
	actif = true
	_connexion = 0.0
	_info = info
	etat = ""
	clans.recevoir_tout(info.get("camps", []))
	ma_zone = 0
	directeurs = [0, 0, 0, 0, 0, 0, 0, 0]
	monde = null
	Partie.galerie = false
	Partie.dev = false
	Partie.visiter(int(info.graine), info.quetes)
	if info.get("galerie", false):
		Partie.preparer_galerie()             # on y vient au niveau maximum, et rien ne s'écrit
	_voiler(("Tu entres dans la galerie de %s…" if Partie.galerie else "Tu entres dans le monde de %s…") % String(info.hote).left(24))
	get_tree().paused = false
	en_menu = false
	await get_tree().create_timer(0.1).timeout      # le temps d'afficher la phrase
	get_tree().change_scene_to_file("res://scenes/monde.tscn")


## Appelé par Monde une fois construit
func monde_pret(m: Node) -> void:
	monde = m
	clans.monde_pret()
	if _a_heberger != "":
		var mode := _a_heberger
		_a_heberger = ""
		heberger(mode)
	elif invite():
		for i in mini(m.sanctuaires.size(), (_info.sanctuaires as Array).size()):
			m.sanctuaires[i].reprendre(String(_info.sanctuaires[i][0]), int(_info.sanctuaires[i][1]))
		_attente = true
		_pret.rpc_id(1, _fiche_moi())
		_voiler("")
		m.interface.annoncer("EN LIGNE", COULEURS[1], ("LA GALERIE DE %s" if Partie.galerie else "LE MONDE DE %s") % String(_info.hote).to_upper().left(24))


func monde_ferme(m: Node) -> void:
	if monde == m:
		if actif:
			quitter()
		monde = null


@rpc("any_peer", "call_remote", "reliable")
func _pret(fiche: Dictionary) -> void:
	if not hote:
		return
	var id := multiplayer.get_remote_sender_id()
	var prises := joueurs.values().map(func(j): return j.teinte)
	fiche.teinte = range(PLACES).filter(func(k): return not prises.has(k))[0]
	fiche.arme = arme_sure(fiche.get("arme", []))
	fiche.clan = Clans.sur(fiche.get("clan", {}))
	joueurs[id] = fiche
	_elire()
	if monde:
		monde.ecran.message("%s a rejoint ton monde" % fiche.nom, COULEURS[fiche.teinte])
		_quetes.rpc_id(id, monde.quetes.etat())


func _parti(id: int) -> void:
	if not joueurs.has(id):
		return
	if monde and is_instance_valid(monde):
		monde.ecran.message("%s est parti" % joueurs[id].nom, COULEURS[joueurs[id].teinte])
	if hote:
		joueurs.erase(id)
		_elire()


func _nom() -> String:
	if pseudo != "":
		return pseudo
	return salon.nom() if salon.pret else "Joueur"


func _fiche_moi() -> Dictionary:
	var f := {"nom": _nom().left(24), "classe": "aventurier", "tenue": Partie.skin, "niveau": 1, "zone": ma_zone, "teinte": 0, "arme": [], "clan": Clans.sur(clans.mien)}
	if monde and is_instance_valid(monde):
		f.classe = monde.heros.classe
		f.niveau = monde.combat.niveau_heros()
		f.arme = monde.heros.arme_cle.duplicate()
	return f


# ================================================================ zones et directeurs

## On quitte la zone : ses monstres ne nous concernent plus, et les effacer ici ne les efface pas chez les autres
func partir() -> void:
	_betes.clear()
	_vus.clear()
	_coups.clear()
	_nouveaux.clear()


func _zone_actuelle() -> int:
	if monde == null:
		return 0
	if Arene.dedans:
		return Arene.dedans.zone_reseau()
	return (-1 if monde.envers.chez_lune else 1) if monde.en_bas else 0


## Le héros change de monde (Monde.basculer_dessous) ou part seul sur la face cachée (−1)
func zone(z: int) -> void:
	if not actif or z == ma_zone:
		return
	if ma_zone == 1:
		course.abandonner()
		course.fermer()
	ma_zone = z
	_attente = true
	partir()                                  # ceux qui restent gardent leurs monstres
	if hote:
		joueurs[1].zone = z
		_elire()
	else:
		_ma_zone.rpc_id(1, z)


@rpc("any_peer", "call_remote", "reliable")
func _ma_zone(z: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if hote and joueurs.has(id):
		joueurs[id].zone = clampi(z, -1, ZONES - 1)
		_elire()


## L'hôte : chaque zone garde son directeur tant qu'il y est
func _elire() -> void:
	for z in ZONES:
		if z == SALLE:                        # dans la galerie, c'est toujours l'hôte
			directeurs[z] = 1 if joueurs.has(1) and joueurs[1].zone == SALLE else 0
			continue
		if not joueurs.has(directeurs[z]) or joueurs[directeurs[z]].zone != z:
			var l := joueurs.keys().filter(func(i): return joueurs[i].zone == z)
			directeurs[z] = l.min() if not l.is_empty() else 0
	for id in joueurs:
		if id != 1:
			_liste.rpc_id(id, joueurs, directeurs)
	_appliquer_liste()


@rpc("authority", "call_remote", "reliable")
func _liste(l: Dictionary, d: Array) -> void:
	joueurs = l
	directeurs = d
	_appliquer_liste()


func _appliquer_liste() -> void:
	if monde == null or not is_instance_valid(monde):
		return
	for id in compagnons.keys():
		if not joueurs.has(id):
			compagnons[id].queue_free()
			compagnons.erase(id)
	for id in joueurs:
		if id == moi:
			continue
		if not compagnons.has(id):
			var c := Compagnon.new()
			monde.add_child(c)
			c.installer(id, joueurs[id], monde)
			compagnons[id] = c
		compagnons[id].fiche(joueurs[id])
	if _attente and joueurs.has(moi) and joueurs[moi].zone == ma_zone:
		_attente = false
		if ma_zone == LICE or ma_zone == SALLE:
			pass                             # la lice : ni monstres ni directeur ; la galerie : son boss s'inscrit tout seul (Salle)
		elif ma_zone >= 0 and directeurs[ma_zone] != moi:
			# on arrive chez un directeur : nos monstres laissent la place aux siens
			_balayer(ma_zone)
			_demander_zone.rpc_id(directeurs[ma_zone], ma_zone)
		else:
			_recenser()
	course.verifier()
	duel.verifier()
	change.emit()


func dirige_zone(z: int) -> bool:
	return not actif or ma_zone < 0 or (not _attente and directeurs[z] == moi)


## Est-ce nous qui décidons pour ce monstre ?
func dirige(m: Node) -> bool:
	return m is Adversaire or not actif or ma_zone < 0 or dirige_zone(_zone_de(m))


func _zone_de(m: Node) -> int:
	if m is Boss and m.get_parent() is Arene:
		return (m.get_parent() as Arene).zone_reseau()
	return 1 if m.horde is Rondes else (2 + (m.horde as Mine.Garde).mine.numero if m.horde is Mine.Garde else 0)


## Ceux qui peuplent une zone
func _horde(z: int) -> Menaces:
	if z == SALLE:
		return null
	if z >= 2:
		return (Arene.dedans as Mine).garde if Arene.dedans is Mine else null
	return monde.envers.rondes if z == 1 else monde.menaces


## Faut-il prévenir les autres ? (oui si nous dirigeons, et si quelqu'un est là)
func _emet(z: int) -> bool:
	return actif and ma_zone == z and not _attente and directeurs[z] == moi


func _voisins(z: int) -> Array:
	return joueurs.keys().filter(func(i): return i != moi and joueurs[i].zone == z)


# ---------------------------------------------------------------- qui est où

## Tous les héros d'une zone : le nôtre et ceux des autres
func heros_de(z: int) -> Array:
	var l := []
	if monde and is_instance_valid(monde):
		if ma_zone == z or not actif:
			l.append(monde.heros)
		if actif and ma_zone >= 0:
			if z == SALLE and salle.terre.has(moi):
				l.clear()                    # un boss ne s'acharne pas sur celui qui est à terre
			for id in compagnons:
				if joueurs.has(id) and joueurs[id].zone == z and not (z == SALLE and salle.terre.has(id)):
					l.append(compagnons[id])
	return l


func plus_pres(p: Vector3, z: int, defaut: Node3D) -> Node3D:
	if not actif:
		return defaut
	var mieux := defaut
	var d := INF
	for h in heros_de(z):
		var e: float = h.global_position.distance_squared_to(p)
		if e < d:
			d = e
			mieux = h
	return mieux


## Distance du héros le plus proche
func proche(p: Vector3, z: int, defaut: Node3D) -> float:
	return plus_pres(p, z, defaut).global_position.distance_to(p)


## Un des héros de la zone, au hasard : c'est autour de lui que la vie apparaît
func un_heros(z: int, defaut: Node3D) -> Node3D:
	var l := heros_de(z) if actif else []
	return l[randi() % l.size()] if not l.is_empty() else defaut


## Niveau moyen des joueurs de la zone
func niveau(z: int, defaut: int) -> int:
	if not actif or ma_zone < 0:
		return defaut
	var l := joueurs.values().filter(func(j): return j.zone == z)
	if l.is_empty():
		return defaut
	var s := 0.0
	for j in l:
		s += float(j.niveau)
	return roundi(s / l.size())


## Les coups d'un monstre se jugent chez chacun, pour son propre héros
## j sans type : un coup encore en l'air peut désigner quelqu'un qui vient de partir
func victime(j) -> Node3D:
	if not is_instance_valid(j):
		return monde.heros if j != null and is_instance_valid(monde) else null
	return monde.heros if actif and monde else j


# ================================================================ monstres

## À la naissance d'un monstre ou d'un boss (Menaces, Rondes, Repaires)
func naitre(m: Cible) -> void:
	if not actif or _ordre or ma_zone < 0:
		return
	if m is Boss and dirige(m):
		# plus on est nombreux, plus un boss tient
		m.pv_max = round(m.pv_max * (1.0 + 0.6 * _voisins(_zone_de(m)).size()))
		m.pv = m.pv_max
	_compteur += 1
	_inscrire(m, moi * 100000 + _compteur)
	_nouveaux.append(m)                       # envoyé en fin d'image : celui qui l'a créé peut encore le régler


func _inscrire(m: Cible, n: int) -> void:
	var connu := m.has_meta("numero")
	m.set_meta("numero", n)
	_betes[n] = m
	if not connu:
		m.vaincu.connect(_tue)
		m.tree_exiting.connect(_disparu.bind(m))


## En ouvrant la partie (ou seul dans une zone) : ce qui vit déjà reçoit un numéro
func _recenser() -> void:
	if not actif or ma_zone < 0 or monde == null or directeurs[ma_zone] != moi:
		return
	for m in get_tree().get_nodes_in_group("monstres"):
		if m is Monstre and m.horde and not m.mort and not m.is_queued_for_deletion() and _zone_de(m) == ma_zone and not _betes.values().has(m):
			_compteur += 1
			_inscrire(m, moi * 100000 + _compteur)
			_nouveaux.append(m)


func _balayer(z: int) -> void:
	for m in get_tree().get_nodes_in_group("monstres"):
		if m is Monstre and m.horde and _zone_de(m) == z:
			m.queue_free()
	if z == 0:
		monde.repaires.vivants.clear()
		monde.menaces._file.clear()
	elif z >= 2:
		if _horde(z):
			_horde(z)._tenus.clear()
			_horde(z)._file.clear()
	elif monde.envers.rondes:
		monde.envers.rondes.boss.clear()
		monde.envers.rondes._tenus.clear()
	_betes.clear()
	_vus.clear()


func _fiche_bete(m: Monstre) -> Array:
	var metas := {}
	for k in ["sanctuaire", "sbire", "lieu", "elite"]:
		if m.has_meta(k):
			metas[k] = m.get_meta(k)
	return [m.get_meta("numero"), m is Boss, m.espece, m.global_position, m.maison, m.niveau, m.eveil, m.pv, m.pv_max, m.scale.x, m.petit, m._degats, m._xp, metas]


@rpc("any_peer", "call_remote", "reliable")
func _demander_zone(z: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not _emet(z):
		return
	_naissances.rpc_id(id, z, _betes.values().filter(func(m): return is_instance_valid(m) and not m.mort and not m.is_queued_for_deletion() and not _nouveaux.has(m) and _zone_de(m) == z).map(_fiche_bete))
	_absents.rpc_id(id, z, monde.repaires._morts if z == 0 else _horde(z)._vides)
	if z == 0:
		for i in monde.sanctuaires.size():
			_sanctuaire.rpc_id(id, i, monde.sanctuaires[i].etat, monde.sanctuaires[i].vague)


@rpc("any_peer", "call_remote", "reliable")
func _naissances(z: int, l: Array) -> void:
	if not _du_directeur(z) or _horde(z) == null:
		return
	for f in l:
		if _betes.has(f[0]) and is_instance_valid(_betes[f[0]]):
			continue
		_ordre = true
		var m: Monstre
		var horde := _horde(z)
		if f[1]:
			if Boss.fiche_de(f[2]).is_empty() or f[2] == "lune":
				_ordre = false
				continue
			m = horde.appeler(f[2]) if z == 1 else monde.repaires.appeler(f[2])
		else:
			m = horde.apparaitre(f[2], f[3], f[5], f[6])
		_ordre = false
		m.global_position = f[3]
		m.maison = f[4]
		m.niveau = f[5]
		m.pv_max = f[8]
		m.pv = f[7]
		m.scale = Vector3.ONE * float(f[9])
		m.petit = f[10]
		m._degats = f[11]
		m._xp = f[12]
		for k in f[13]:
			m.set_meta(k, f[13][k])
		if f[13].has("elite") and Elite.SORTES.has(f[13].elite):
			Elite.de(m, f[13].elite, false)
		if z >= 1 and f[13].has("lieu"):
			horde._tenus[f[13].lieu] = (horde._tenus.get(f[13].lieu, []) as Array) + [m]
		_inscrire(m, f[0])
	change.emit()


@rpc("any_peer", "call_remote", "reliable")
func _absents(z: int, d: Dictionary) -> void:
	if _du_directeur(z):
		if z == 0:
			monde.repaires._morts = d
		elif _horde(z):
			_horde(z)._vides = d


func _du_directeur(z: int) -> bool:
	return actif and monde != null and ma_zone == z and multiplayer.get_remote_sender_id() == directeurs[z]


func _tue(m: Cible) -> void:
	var n: int = m.get_meta("numero")
	if _emet(_zone_de(m)):
		for id in _voisins(ma_zone):
			_mort.rpc_id(id, ma_zone, n, m._recul)
	_betes.erase(n)
	_vus.erase(n)


@rpc("any_peer", "call_remote", "reliable")
func _mort(z: int, n: int, recul: Vector3) -> void:
	var m = _betes.get(n)
	if not _du_directeur(z) or m == null or not is_instance_valid(m) or m.mort:
		return
	m._recul = recul
	m.pv = 0.0
	_ordre = true
	m.succomber()
	_ordre = false


func _disparu(m: Cible) -> void:
	var n: int = m.get_meta("numero")
	if not _betes.has(n) or _betes[n] != m:
		return
	_betes.erase(n)
	_vus.erase(n)
	if not m.mort and monde and is_instance_valid(monde) and _emet(_zone_de(m)):
		for id in _voisins(ma_zone):
			_retrait.rpc_id(id, ma_zone, n)


@rpc("any_peer", "call_remote", "reliable")
func _retrait(z: int, n: int) -> void:
	var m = _betes.get(n)
	if _du_directeur(z) and m != null and is_instance_valid(m) and not m.mort:
		m.queue_free()


## Une décision d'un monstre. Chez le directeur : elle part aux autres et se joue. Chez les autres : vrai, on attend son ordre.
func retenir(m: Cible, nom: String, args := []) -> bool:
	if not actif or _ordre or ma_zone < 0:
		return false
	if not dirige(m):
		return true
	if m.has_meta("numero"):
		for id in _voisins(ma_zone):
			_decision.rpc_id(id, ma_zone, m.get_meta("numero"), nom, args, m.global_position, _id_de(m.joueur))
	return false


## Ce que nous faisons à un boss dirigé par un autre (parade nette, coup retourné contre lui…). Vrai : c'est parti, il en décidera.
func demander(m: Cible, nom: String, args := []) -> bool:
	if not actif or _ordre or ma_zone < 0 or dirige(m):
		return false
	if m.has_meta("numero") and directeurs[ma_zone] > 0:
		_demande.rpc_id(directeurs[ma_zone], ma_zone, m.get_meta("numero"), nom, args)
	return true


@rpc("any_peer", "call_remote", "reliable")
func _demande(z: int, n: int, nom: String, args: Array) -> void:
	var m = _betes.get(n)
	if _emet(z) and nom in DEMANDES and m != null and is_instance_valid(m) and not m.mort and m.has_method(nom):
		m.callv(nom, args)


## Faire la même chose chez tout le monde en même temps, sans se l'envoyer
func en_silence(f: Callable) -> void:
	var avant := _ordre
	_ordre = true
	f.call()
	_ordre = avant


@rpc("any_peer", "call_remote", "reliable")
func _decision(z: int, n: int, nom: String, args: Array, p: Vector3, cible: int) -> void:
	var m = _betes.get(n)
	if not _du_directeur(z) or not nom in ORDRES or m == null or not is_instance_valid(m) or m.mort or not m.has_method(nom):
		return
	var j := _heros_id(cible)
	if j:
		m.joueur = j
	_vus[n] = [p, Vector3.ZERO, 0.0]
	m.alerte = true
	if m is Boss and m.etat == "dort":
		m._reveil()
	_ordre = true
	m.callv(nom, args)
	_ordre = false


func _id_de(h: Node3D) -> int:
	return (h as Compagnon).id if h is Compagnon else moi


func _heros_id(id: int) -> Node3D:
	if id == moi:
		return monde.heros
	return compagnons.get(id)


# ---------------------------------------------------------------- coups portés

## Un coup sur un monstre que nous ne dirigeons pas : l'effet se voit tout de suite, le directeur compte les dégâts
func coup(m: Cible, degats: float, impulsion: Vector3, point: Vector3) -> bool:
	if not actif or _ordre or dirige(m):
		return false
	if m.mort or not m.has_meta("numero"):
		return true
	var n: int = m.get_meta("numero")
	var c: Array = _coups.get(n, [0.0, Vector3.ZERO, point])
	_coups[n] = [c[0] + degats, c[1] + impulsion, point if point != Vector3.INF else c[2]]
	if degats > 0.0:
		m.alerte = true
		m.touche.emit(m, degats)
		get_tree().call_group("joueur", "credit_degats", minf(degats, maxf(m.pv, 0.0)))
		m._cumul += degats
		if m._t_chiffre <= 0.0 or degats >= 25.0:
			Vfx.nombre(m.get_parent(), (m.point_proche(point) if m is Boss and point != Vector3.INF else m.milieu()) + Vector3.UP * 0.8, m._cumul)
			m._cumul = 0.0
			m._t_chiffre = 0.3
		m.clignoter()
	return true


@rpc("any_peer", "call_remote", "reliable")
func _porter_coups(z: int, l: Array) -> void:
	if not _emet(z):
		return
	sans_credit = true
	for c in l:
		var m = _betes.get(c[0])
		if m != null and is_instance_valid(m) and not m.mort:
			m.subir(maxf(float(c[1]), 0.0), c[2], c[3])
	sans_credit = false


# ================================================================ à chaque pas

func _process(dt: float) -> void:
	if _connexion > 0.0:
		_connexion -= dt
		if _connexion <= 0.0 and not actif:
			_rompre("Pas de réponse. L'hôte est-il bien en ligne ?")


func _physics_process(dt: float) -> void:
	if not actif or monde == null or not is_instance_valid(monde) or not joueurs.has(moi):
		return
	_t_fiche -= dt
	if _t_fiche <= 0.0:
		_t_fiche = 1.0
		_ma_fiche()
	_t_moi -= dt
	if _t_moi <= 0.0:
		_t_moi = 0.05
		if joueurs.size() > 1:
			var d := Compagnon.emballer(monde.heros, monde.combat)
			_tour_moi += 1
			for id in joueurs:
				if id != moi and (joueurs[id].zone == ma_zone or _tour_moi % 10 == 0):      # à huit, inutile de tout dire à qui est ailleurs
					_position.rpc_id(id, d)
	if ma_zone < 0 or ma_zone == LICE:
		return
	if _emet(ma_zone):
		_diriger(dt)
	else:
		_suivre(dt)


func _diriger(dt: float) -> void:
	var voisins := _voisins(ma_zone)
	if not _nouveaux.is_empty():
		var l := _nouveaux.filter(func(m): return is_instance_valid(m) and not m.mort and not m.is_queued_for_deletion())
		_nouveaux.clear()
		for id in voisins:
			_naissances.rpc_id(id, ma_zone, l.map(_fiche_bete))
	_t_vise -= dt
	if _t_vise <= 0.0:
		_t_vise = 0.4
		for n in _betes:
			var m = _betes[n]
			# il ne change pas de proie au milieu d'une attaque
			if is_instance_valid(m) and m.joueur and not (m._en_numero or m._armer > 0.0 or (m is BossDuel and m.action != "")):
				if not m.has_meta("mat"):            # ceux des cauchemars choisissent eux-mêmes (Cauchemars)
					m.joueur = plus_pres(m.global_position, ma_zone, monde.heros)
	_t_etats -= dt
	if _t_etats > 0.0 or voisins.is_empty():
		return
	_t_etats = 0.08
	var b := StreamPeerBuffer.new()
	var combien := 0
	for n in _betes:
		var m = _betes[n]
		if not is_instance_valid(m) or m.mort:
			continue
		var boss: Boss = m as Boss
		if m is BossChaine:
			for id in voisins:
				_serpent.rpc_id(id, ma_zone, n, m._angle, m._cap, m._sens, m._t)
		b.put_64(n)
		for x in [m.global_position.x, m.global_position.y, m.global_position.z, m.pv]:
			b.put_float(x)
		b.put_u8(int(m.alerte) | (2 if boss and boss.etat == "combat" else 0) | (4 if boss and boss.fureur else 0) | (8 if m._refait else 0))
		b.put_32(_id_de(m.joueur) if m.joueur else 0)
		combien += 1
		if combien == 30:
			for id in voisins:
				_etats.rpc_id(id, ma_zone, b.data_array)
			b = StreamPeerBuffer.new()
			combien = 0
	if combien > 0:
		for id in voisins:
			_etats.rpc_id(id, ma_zone, b.data_array)


@rpc("any_peer", "call_remote", "unreliable")
func _etats(z: int, d: PackedByteArray) -> void:
	if not _du_directeur(z):
		return
	var b := StreamPeerBuffer.new()
	b.data_array = d
	while b.get_available_bytes() >= 29:      # 8 numéro, 12 place, 4 vie, 1 état, 4 proie
		var n := b.get_64()
		var p := Vector3(b.get_float(), b.get_float(), b.get_float())
		var pv := b.get_float()
		var f := b.get_u8()
		var c := b.get_32()
		var m = _betes.get(n)
		if m == null or not is_instance_valid(m) or m.mort:
			continue
		var v := Vector3.ZERO
		if _vus.has(n) and _vus[n][2] > 0.02:
			v = ((p - _vus[n][0]) / maxf(_vus[n][2], 0.05)).limit_length(40.0)
		_vus[n] = [p, v, 0.0]
		m.pv = pv
		m._refait = m._refait or f & 8 != 0
		var j := _heros_id(c)
		if c != 0 and j and not (m._en_numero or m._armer > 0.0):
			m.joueur = j
		if m is Boss:
			_ordre = true
			if f & 2 and m.etat == "dort":
				m._reveil()
			elif not f & 2 and m.etat == "combat":
				m._dormir()
			if f & 4 and not m.fureur:
				m.enrager()
			_ordre = false
		else:
			m.alerte = f & 1 != 0


## Un serpent tourne autour de sa proie : même angle, même cap, donc même ronde
@rpc("any_peer", "call_remote", "unreliable")
func _serpent(z: int, n: int, angle: float, cap: Vector3, sens: float, t: float) -> void:
	var m := _betes.get(n) as BossChaine
	if _du_directeur(z) and m and not m.mort and cap.length() > 0.5:
		m._angle = angle
		m._cap = cap.normalized()
		m._sens = sens
		m._t = t


## Les monstres vivent chez nous comme chez le directeur ; on les ramène en douceur là où il les voit
func _suivre(dt: float) -> void:
	for n in _vus:
		var m = _betes.get(n)
		if m == null or not is_instance_valid(m) or m.mort:
			continue
		var s: Array = _vus[n]
		s[2] += dt
		if m is Boss and m._vol_plane:
			continue                          # en plein saut : sa trajectoire est déjà tracée
		var e: Vector3 = s[0] + s[1] * minf(s[2], 0.2) - m.global_position
		if e.length() > (20.0 if m is Boss else 8.0):
			m.global_position = s[0]
			m.reset_physics_interpolation()
		else:
			m.global_position += e * (1.0 - exp(-dt * (5.0 if m is BossChaine else 7.0)))
	if not _coups.is_empty() and Engine.get_physics_frames() % 5 == 0 and not _attente and directeurs[ma_zone] > 0:
		var l := []
		for n in _coups:
			l.append([n] + _coups[n])
		_coups.clear()
		_porter_coups.rpc_id(directeurs[ma_zone], ma_zone, l)


# ================================================================ héros

@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _position(d: Array) -> void:
	var c = compagnons.get(multiplayer.get_remote_sender_id())
	if c != null and is_instance_valid(c):
		c.recevoir(d)


## Changement de tenue ou de niveau
func _ma_fiche() -> void:
	if not actif or not joueurs.has(moi):
		return
	var f := _fiche_moi()
	if f.classe == joueurs[moi].classe and f.niveau == joueurs[moi].niveau and f.arme == joueurs[moi].get("arme", []) and f.clan == joueurs[moi].get("clan", {}):
		return
	if hote:
		joueurs[1].classe = f.classe
		joueurs[1].niveau = f.niveau
		joueurs[1].arme = f.arme
		joueurs[1].clan = f.clan
		_elire()
	else:
		joueurs[moi].classe = f.classe
		joueurs[moi].niveau = f.niveau
		joueurs[moi].arme = f.arme
		joueurs[moi].clan = f.clan
		_sa_fiche.rpc_id(1, f.classe, f.niveau, f.arme, f.clan)


@rpc("any_peer", "call_remote", "reliable")
func _sa_fiche(classe: String, niv: int, arme: Array, clan: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if hote and joueurs.has(id) and classe in Heros.CLASSES:
		joueurs[id].classe = classe
		joueurs[id].niveau = niv
		joueurs[id].arme = arme_sure(arme)
		joueurs[id].clan = Clans.sur(clan)
		_elire()


## Une arme venue du réseau : [famille, forme, cœur, légendaire], ou rien si elle n'a pas de sens
static func arme_sure(a: Variant) -> Array:
	if not a is Array or (a as Array).size() != 4 or not a[0] is String or not a[1] is int or not a[2] is String or not a[3] is bool:
		return []
	return [a[0], clampi(a[1], 0, 4), a[2], a[3]] if Armes.FAMILLES.has(a[0]) and Armes.COEURS.has(a[2]) else []


## Un geste de notre héros, à rejouer chez ceux qui sont au même endroit
func acte(nom: String, args := []) -> void:
	if not actif or ma_zone < 0 or joueurs.size() < 2:
		return
	for id in _voisins(ma_zone):
		_acte.rpc_id(id, nom, args)


@rpc("any_peer", "call_remote", "reliable")
func _acte(nom: String, args: Array) -> void:
	var id := multiplayer.get_remote_sender_id()
	var c = compagnons.get(id)
	if c != null and is_instance_valid(c) and nom in ACTES and joueurs.has(id) and joueurs[id].zone == ma_zone:
		c.callv("acte_" + nom, args)


# ================================================================ quêtes et sanctuaires : ceux du monde de l'hôte

## Vrai : l'invité a transmis à l'hôte, il ne compte pas lui-même
func quete(genre: String, args: Array) -> bool:
	if not invite():
		return false
	_vers_quetes.rpc_id(1, genre, args)
	return true


@rpc("any_peer", "call_remote", "reliable")
func _vers_quetes(genre: String, args: Array) -> void:
	if hote and monde and genre in ["compter", "accepter", "ramasser", "atteindre"]:
		monde.quetes.callv(genre + "_pour" if genre == "accepter" else genre, args)
		quetes_changent()


## L'hôte : l'état des quêtes a changé
func quetes_changent() -> void:
	if hote and monde:
		for id in joueurs:
			if id != 1:
				_quetes.rpc_id(id, monde.quetes.etat())


@rpc("authority", "call_remote", "reliable")
func _quetes(d: Dictionary) -> void:
	if monde:
		monde.quetes.recevoir(d)


func sanctuaire(s: Sanctuaire) -> void:
	if _emet(0):
		for id in _voisins(0):
			_sanctuaire.rpc_id(id, monde.sanctuaires.find(s), s.etat, s.vague)


@rpc("any_peer", "call_remote", "reliable")
func _sanctuaire(i: int, e: String, v: int) -> void:
	if _du_directeur(0) and i >= 0 and i < monde.sanctuaires.size():
		monde.sanctuaires[i].reprendre(e, v)


# ================================================================ écrans

## Un écran s'ouvre ou se ferme. Seul, le jeu se fige ; à plusieurs il continue, et le héros attend.
func pause(oui: bool) -> void:
	if not actif:
		en_menu = false
		get_tree().paused = oui
		return
	get_tree().paused = false
	if monde and is_instance_valid(monde) and oui != en_menu:
		if oui:
			_heros_actif = monde.heros.actif
			monde.heros.actif = false
			monde.combat.relacher()
		else:
			monde.heros.actif = _heros_actif
	en_menu = oui
