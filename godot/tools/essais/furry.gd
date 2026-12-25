extends "base.gd"


func verifier(nom, bon):
	print(("OK   " if bon else "FAUX "), nom)


func _ready():
	if OS.get_environment("PART") != "menu":
		await super._ready()
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dos="):
			dos = a.substr(6)
	var accueil = load("res://scenes/accueil.tscn").instantiate()
	add_child(accueil)
	var images := DisplayServer.get_name() != "headless"
	if images:
		await att(2.0)
		await photo("accueil_furry")
	accueil._aller("heros")
	await get_tree().process_frame
	var boutons = accueil._points.get_children()
	var chat = boutons.filter(func(b): return b.libelle == "FURRY")[0]
	chat.grab_focus()
	await att(0.5)
	var cadre = get_viewport().get_visible_rect()
	verifier("tous les héros tiennent dans le menu", boutons.all(func(b): return cadre.encloses(b.get_global_rect())))
	verifier("le choix de FURRY forme le duo Chat de lune", Partie.classe == "furry" and Partie.duo == ["furry", "magicien"] and "Chat de lune" in accueil._duo_texte.text)
	verifier("le héros choisi est le seul visible", accueil._heros.filter(func(x): return x.visible).map(func(x): return x.classe) == ["furry"])
	if images:
		await att(2.7)
		await photo("choix_furry")
	get_tree().quit()


func scenario():
	Monstre.aveugle = true
	c.duo = ["furry", "policier"]
	c.niveaux_spe = [1, 1]
	c.calculer_stats(true)
	c.recompiler()
	c.choisir(0)
	await att(0.2)
	verifier("deux griffes équipées", h.classe == "furry" and h._prises.size() == 2 and c.arme().famille == "furry")
	var os = h.squelette.find_bone("queue_2")
	var pose = h.squelette.get_bone_pose_rotation(os)
	await att(0.4)
	verifier("la pointe de la queue bouge", not pose.is_equal_approx(h.squelette.get_bone_pose_rotation(os)))
	h.force_entree = Vector2.RIGHT
	h._double_saut()
	verifier("le bond félin suit la direction choisie", h.velocity.x > Heros.MARCHE and h.velocity.y > 0.0)
	h.force_entree = Vector2.ZERO
	place()
	c.a_dashe()
	await att(2.1)
	verifier("le bonus expire en deux secondes", c._affut == 0.0)
	verifier("pas de cible, pas de charge dépensée", not c.talents.lancer(0) and c.talents.pret("furry"))
	var bande = []
	for i in 4:
		var cible = m.menaces.apparaitre("gobelin", Vector3(p.x + i, 0, p.y - 1.5), 10)
		cible.pv_max = 99999
		cible.pv = 99999
		bande.append(cible)
	await att(0.25)
	c.pv = c.pv_max * 0.5
	var parti = c.talents.lancer(0)
	verifier("Neuf vies touche le groupe et plafonne à 9 %", parti and bande.all(func(x): return x.pv < 99999) and is_equal_approx(c.pv, 0.59 * c.pv_max))
	verifier("le talent se recharge", not c.talents.lancer(0) and c.talents.jauge("furry")[1] > 15.0)
	for x in bande:
		x.queue_free()
	await att(0.6)
	var temoin = m.menaces.apparaitre("gobelin", Vector3(p.x, 0, p.y - 1.5), 10, 20.0, "")
	await att(0.2)
	var avant = temoin.pv
	var degats = c.talents.amplifie(temoin, c.degats_arme(c.arme())) * Cible.force
	c.vise_force = temoin.milieu()
	c.a_dashe()
	c.frapper()
	verifier("le premier coup consomme le bonus", c._affut == 0.0 and c._coup_t > 0.0)
	await att(0.2)
	verifier("le coup sur un gobelin inflige 50 % de plus", is_equal_approx(avant - temoin.pv, 1.5 * degats))
	c.vise_force = Vector3.INF
	var paires := 0
	for forme in 5:
		h.armer("furry", forme, "rubis", forme == 4)
		if h._tenues.all(func(x): return x != null and x.get_node("modele").mesh.get_surface_count() > 0):
			paires += 1
	verifier("les cinq formes équipent les deux mains", paires == 5)
	c.changer_duo(1, "furry")
	c.choisir(3)
	verifier("en seconde classe, les griffes restent disponibles", h.classe == "policier" and h.arme_cle[0] == "furry")
	verifier("le duo est sauvegardé", Partie.lire().duo == ["policier", "furry"])
