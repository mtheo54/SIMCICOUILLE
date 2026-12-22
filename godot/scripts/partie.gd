class_name Partie
extends RefCounted
## La partie en cours : ce que l'accueil transmet au monde (classe, seconde classe, graine) et la sauvegarde
## (user://partie.json) : niveaux, expérience, sorts forgés, maîtrise, parchemins, graine du monde.

const FICHIER := "user://partie.json"

static var classe := "aventurier"                       # tenue du héros
static var duo: Array = ["combattant", "magicien"]      # double classe
static var graine := -1                                 # −1 : au hasard
static var reprise := {}                                # sauvegarde à recharger (vide : nouvelle partie)


## Tenue portée par une première classe
static func tenue(id: String) -> String:
	return id if id in ["magicien", "athlete", "scientifique"] else "aventurier"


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
	var f := FileAccess.open(FICHIER, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))


static func continuer() -> void:
	reprise = lire()
	duo = (reprise.duo as Array).duplicate()
	classe = tenue(duo[0])
	graine = int(reprise.graine)
