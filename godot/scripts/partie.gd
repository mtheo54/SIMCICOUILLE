class_name Partie
extends RefCounted
## La partie en cours : ce que l'accueil transmet au monde (classe, seconde classe, graine) et la sauvegarde
## (user://partie.json) : niveaux, expérience, sorts forgés, maîtrise, parchemins, graine du monde.

const FICHIER := "user://partie.json"
const FICHIER_RAPIDE := "user://rapide.json"            # le mode rapide a sa propre partie : l'aventure ne risque rien
static var rapide := false                              # mode rapide (Rapide)


static func fichier() -> String:
	return FICHIER_RAPIDE if rapide else FICHIER


static var classe := "aventurier"                       # tenue du héros
static var skin := "defaut"                             # skin cosmétique / troll (fkc, mcdon, gigachad, gigachat, banane, cone, sus)
static var duo: Array = ["combattant", "magicien"]      # double classe
static var graine := -1                                 # −1 : au hasard
static var reprise := {}                                # sauvegarde à recharger (vide : nouvelle partie)
static var dev := false                                 # mode développeur : la sauvegarde est lue, jamais écrite
static var galerie := false                             # galerie des boss : tout est ouvert, rien ne s'écrit dans la partie (Galerie)
static var nouvelle := false                            # une partie qui commence : le héros se réveille (Eveil)
static var en_visite := false                           # dans le monde d'un autre : seul notre héros s'enregistre
## ce qui appartient au héros, et le suit de monde en monde ; le reste (graine, quêtes, tournée) appartient au monde
const HEROS := ["notes", "olympia", "pretendants", "porte_ciel", "formes", "reliques", "relique", "secrets", "duo", "niveaux", "xp", "grilles", "armes", "choix_arme", "maitrise", "parchemins", "trouvailles", "memoire", "tues", "choix", "boss", "skate", "etoiles", "circuits_2", "descente_11", "eclats_cite_3", "missions", "trame", "clan"]


## Tenue portée par une première classe
static func tenue(id: String) -> String:
	return id if id in Heros.CLASSES else "aventurier"


static func existe() -> bool:
	return FileAccess.file_exists(fichier())


static func lire() -> Dictionary:
	var d := _lue(fichier())
	return d if not d.is_empty() else _lue(fichier() + ".avant")       # abîmée (coupure de courant…) : celle d'avant


static func _lue(chemin: String) -> Dictionary:
	if not FileAccess.file_exists(chemin):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(chemin))
	if not (d is Dictionary) or not d.has("duo") or not d.has("graine"):
		return {}
	for s in d.duo:
		if not Specialites.LISTE.has(s):
			return {}
	return d


static func ecrire(d: Dictionary) -> void:
	if galerie:
		_garder_equipement(d)
		return
	if dev:
		return
	if en_visite:
		# nos progrès rejoignent notre propre partie, dont le monde ne bouge pas
		var a_nous := lire()
		if a_nous.is_empty():
			a_nous = {"graine": randi() % 100000, "quetes": {}}
		for k in HEROS:
			if d.has(k):
				a_nous[k] = d[k]
		d = a_nous
	# écrite à côté, relue, puis mise à sa place : le jeu peut se fermer n'importe quand sans abîmer la partie
	var ou := fichier()
	var neuf := ou + ".neuf"
	var texte := JSON.stringify(d)
	var f := FileAccess.open(neuf, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(texte)
	f.close()
	if FileAccess.get_file_as_string(neuf) != texte:
		return                              # disque plein : l'ancienne reste
	if not _lue(ou).is_empty():
		DirAccess.copy_absolute(ou, ou + ".avant")
	DirAccess.rename_absolute(neuf, ou)


## Mode développeur ou galerie : les portes sont ouvertes, et l'histoire ne nous emmène nulle part
static func libre() -> bool:
	return dev or galerie


# ---------------------------------------------------------------- la galerie des boss

const EQUIPEMENT := "user://galerie.json"
const PORTE := ["duo", "grilles", "armes", "choix", "choix_arme"]      # ce qu'on y retrouve d'une fois sur l'autre
static var reglages := {}                                # et les niveaux qu'on s'y est donnés : {classes, sorts, defaut} (Galerie)


static func entrer_galerie() -> void:
	if lire().is_empty():
		reprise = {}
		graine = -1
		en_visite = false
		nouvelle = false
	else:
		continuer()
	preparer_galerie()


## Les classes, les sorts et les armes de la dernière fois, à part de ceux de l'aventure
static func preparer_galerie() -> void:
	galerie = true
	reglages = {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(EQUIPEMENT)) if FileAccess.file_exists(EQUIPEMENT) else null
	if not d is Dictionary or not (d as Dictionary).has_all(PORTE) or (d.duo as Array).size() != 2:
		return
	for s in d.duo:
		if not Specialites.LISTE.has(s):
			return
	duo = (d.duo as Array).duplicate()
	classe = tenue(duo[0])
	if d.get("reglages") is Dictionary:
		reglages = d.reglages
	if not reprise.is_empty():
		for k: String in PORTE:
			reprise[k] = d[k]


static func _garder_equipement(d: Dictionary) -> void:
	var x := {}
	for k: String in PORTE:
		x[k] = d.get(k, [])
	x.reglages = reglages
	var f := FileAccess.open(EQUIPEMENT, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(x))


static func continuer() -> void:
	nouvelle = false
	en_visite = false
	reprise = lire()
	duo = (reprise.duo as Array).duplicate()
	classe = tenue(duo[0])
	graine = int(reprise.graine)


## Entrer dans le monde d'un autre : on y vient avec notre héros, ses niveaux et ses sorts ; les quêtes sont celles de ce monde
static func visiter(g: int, quetes: Dictionary) -> void:
	rapide = false
	if existe() and not lire().is_empty():
		continuer()
		var t: Dictionary = reprise.get("tournee", {})
		reprise["tournee"] = {"n": t.get("n", 0), "phase": "porte", "commence": t.get("commence", false), "lampes": []}
		reprise["quetes"] = quetes
	else:
		reprise = {}
	en_visite = true
	graine = g
