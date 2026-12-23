extends Node
# de l'accueil au mode développeur, avec une partie déjà commencée : la sauvegarde ne doit pas changer d'un octet
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	var f = FileAccess.open(Partie.FICHIER, FileAccess.WRITE)
	f.store_string(JSON.stringify({"duo": ["athlete", "magicien"], "niveaux": [4, 3], "xp": [0, 0], "grilles": [], "maitrise": {}, "parchemins": [], "graine": 4321, "quetes": {}})); f.close()
	var avant = FileAccess.get_file_as_string(Partie.FICHIER)
	if get_parent() != get_tree().root: return
	await get_tree().process_frame
	var a = load("res://scenes/accueil.tscn").instantiate(); get_tree().root.add_child(a); get_tree().current_scene = a
	await get_tree().create_timer(1.0).timeout
	a._developper()
	for i in 1200:
		await get_tree().process_frame
		var s = get_tree().current_scene
		if s is Monde and s.dev: break
	var m = get_tree().current_scene
	print("OK   le monde s'ouvre en mode développeur" if m is Monde and m.dev else "FAUX pas de mode développeur")
	print("OK   avec le héros de la partie" if m.heros.classe == "athlete" and m.combat.niveau_heros() == 6 and m.gen.graine == 4321 else "FAUX héros")
	m.combat.sauver(); m.dev.niveau(20); m.combat.sauver(); m.menu.ouvrir(); m.menu._accueil()
	for i in 200:
		await get_tree().process_frame
		if get_tree().current_scene and not get_tree().current_scene is Monde: break
	await get_tree().process_frame
	print("OK   sauvegarde intacte" if FileAccess.get_file_as_string(Partie.FICHIER) == avant else "FAUX sauvegarde changée")
	print("OK   mode quitté à l'accueil" if not Partie.dev and Cible.force == 1.0 else "FAUX mode encore actif")
	get_tree().quit()
