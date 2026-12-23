extends "base.gd"
# recherche de plantage, en vraie fenêtre : PART=pause|sorts1|sorts2|libre ; écrit ce qu'il fait avant de le faire
func _ready():
	Partie.dev = true; super()
func img(k):
	for i in k: await get_tree().process_frame
func dit(t): print("[%d] %s   mémoire %d Mo, vidéo %d Mo, nœuds %d, orphelins %d" % [Time.get_ticks_msec() / 1000, t, OS.get_static_memory_usage() / 1048576, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576, get_tree().get_node_count(), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])
func scenario():
	var part = OS.get_environment("PART"); m.menaces.actif = true
	if part == "pause":
		for i in 25:
			m.menu.ouvrir(); await img(1 + i % 7); m.menu.fermer(); await img(3)
			m.forge.ouvrir(); await img(4); m.forge.fermer(); await img(2)
			m.fiche.ouvrir(); await img(4); m.fiche.fermer(); await img(2)
			m.journal.ouvrir(false); await img(4); m.journal.fermer() if m.journal.has_method("fermer") else null; await img(2)
			if i % 5 == 0: dit("menus %d" % i)
		for i in 3: dit("nouveau monde"); m.construire(100 + i); await img(60)
		for i in 5: c.changer_duo(0, ["athlete", "scientifique", "magicien", "combattant", "medecin"][i]); await img(20); m.menu.ouvrir(); await img(10); m.menu.fermer()
		dit("fin")
	elif part == "bas":
		# descendre, remonter, redescendre ; mesure le plus long blocage de l'image
		for tour in 3:
			dit("descente %d" % tour); var t0 = Time.get_ticks_msec(); var pire = 0
			m.dev.aller_bas(m.dev.lieu_bas.bind(tour * 2))
			for i in 90:
				var a = Time.get_ticks_msec(); await img(1); pire = maxi(pire, Time.get_ticks_msec() - a)
			dit("en bas, %d ms, plus long blocage %d ms" % [Time.get_ticks_msec() - t0, pire])
			for i in 4:
				c.grilles[0] = Runes.grille_de(["Fusion nucléaire", "Tempête", "Éclipse éternelle", "Faille"][i]); c.recompiler(); c.choisir(0); c.bloque = 0.0; c.surcharge = 0.0; c.epuise = 0.0; c._etourdi = 0.0
				c.force_clic = true; c.lancer(); await img(40); c.force_clic = false; await img(50); m.menu.ouvrir(); await img(6); m.menu.fermer()
			dit("remonte"); m.dev.aller_haut(Vector2(0, 0)); await img(120)
		dit("fin")
	else:
		var l = Runes.RECETTES; var de = 0 if part == "sorts1" else 19
		for i in range(de, mini(de + 19, l.size())):
			dit(l[i].nom); c.grilles[0] = Runes.grille_de(l[i].nom); c.recompiler(); c.choisir(0); c.bloque = 0.0; c.surcharge = 0.0; c.epuise = 0.0; c._etourdi = 0.0
			m.dev.apparaitre(["gobelin", "slime", "loup", "champignon"][i % 4], 3); await img(5)
			c.force_clic = true; h.pitch_cam = -0.35; c.lancer(); await img(60); c.force_clic = false; await img(100)
			m.menu.ouvrir(); await img(8); m.menu.fermer(); await img(20); m.dev.vider()
		await img(400); dit("fin")
	print("TERMINE")
