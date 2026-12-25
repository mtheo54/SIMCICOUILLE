class_name Lanceur
extends RefCounted
## Chez les joueurs, on ouvre le launcher, qui met le jeu à jour puis le lance (tools/publier/Telechargeur.cs). Les tout premiers
## launchers ne savaient pas se remplacer eux-mêmes : le jeu, qui apporte toujours le plus récent (lanceur.exe), le fait pour eux.

static func ranger(noeud: Node) -> void:
	if OS.has_feature("editor") or not OS.has_feature("windows"):
		return
	var ici := OS.get_executable_path().get_base_dir()
	remplacer(noeud, ici.path_join("lanceur.exe"), ici.get_base_dir().path_join("Onirique.exe"), ici.get_file() == "jeu")


## « range » : le jeu est bien là où le launcher l'installe ; ailleurs (zip décompressé à la main), on ne touche à rien
static func remplacer(noeud: Node, neuf: String, vieux: String, range_: bool) -> bool:
	if not range_ or not FileAccess.file_exists(neuf):
		return false
	var bon := FileAccess.get_md5(neuf)
	for k in 10:                             # l'ancien finit de se fermer : Windows refuse de l'écraser tant qu'il tourne
		if FileAccess.file_exists(vieux) and FileAccess.get_md5(vieux) == bon:
			return k > 0
		if DirAccess.copy_absolute(neuf, vieux + ".neuf") == OK and FileAccess.get_md5(vieux + ".neuf") == bon:
			if FileAccess.file_exists(vieux):
				DirAccess.remove_absolute(vieux)
			if not FileAccess.file_exists(vieux):
				DirAccess.rename_absolute(vieux + ".neuf", vieux)
		await noeud.get_tree().create_timer(1.5).timeout
	DirAccess.remove_absolute(vieux + ".neuf")
	return false
