class_name Partie
extends RefCounted
## La partie en cours : ce que l'accueil transmet au monde (classe, seconde classe, graine) et la sauvegarde
## (user://partie.json) : niveaux, expérience, sorts forgés, maîtrise, parchemins, graine du monde.

const FICHIER := "user://partie.json"

static var classe := "aventurier"                       # tenue du héros
static var duo: Array = ["combattant", "magicien"]      # double classe
static var graine := -1                                 # −1 : au hasard
static var reprise := {}                                # sauvegarde à recharger (vide : nouvelle partie)
static var dev := false                                 # mode développeur : la sauvegarde est lue, jamais écrite
static var nouvelle := false                            # une partie qui commence : le héros se réveille (Eveil)
static var en_visite := false                           # dans le monde d'un autre : seul notre héros s'enregistre
## ce qui appartient au héros, et le suit de monde en monde ; le reste (graine, quêtes, tournée) appartient au monde
const HEROS := ["duo", "niveaux", "xp", "grilles", "armes", "choix_arme", "maitrise", "parchemins", "trouvailles", "memoire", "tues", "choix", "boss", "skate", "etoiles", "circuits_2", "descente_11", "eclats_cite_3", "missions", "trame", "clan"]


## Tenue portée par une première classe
static func tenue(id: String) -> String:
	return id if id in Heros.CLASSES else "aventurier"


static func existe() -> bool:
	return FileAccess.file_exists(FICHIER)


static func lire() -> Dictionary:
	if not existe():
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(FICHIER))
	if not (d is Dictionary) or not d.has("duo") or not d.has("graine"):
		return {}
	for s in d.duo:
		if not Specialites.LISTE.has(s):
			return {}
	return d


static func ecrire(d: Dictionary) -> void:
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
	var f := FileAccess.open(FICHIER, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))


static func continuer() -> void:
	nouvelle = false
	en_visite = false
	reprise = lire()
	duo = (reprise.duo as Array).duplicate()
	classe = tenue(duo[0])
	graine = int(reprise.graine)


## Entrer dans le monde d'un autre : on y vient avec notre héros, ses niveaux et ses sorts ; les quêtes sont celles de ce monde
static func visiter(g: int, quetes: Dictionary) -> void:
	if existe() and not lire().is_empty():
		continuer()
		var t: Dictionary = reprise.get("tournee", {})
		reprise["tournee"] = {"n": t.get("n", 0), "phase": "porte", "commence": t.get("commence", false), "lampes": []}
		reprise["quetes"] = quetes
	else:
		reprise = {}
	en_visite = true
	graine = g
