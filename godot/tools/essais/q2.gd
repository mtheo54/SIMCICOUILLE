extends Node
func ok(n, c): print("TEST ", "OK    " if c else "ÉCHEC ", n)
func att(t): await get_tree().create_timer(t).timeout
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://partie.json"))
	Partie.graine = int(OS.get_environment("GR")); Partie.duo = ["combattant", "magicien"]; Partie.classe = "aventurier"
	var m = load("res://scenes/monde.tscn").instantiate(); add_child(m); await att(0.3)
	var q: Quetes = m.quetes; var h = m.heros; var c = m.combat; m.menaces.actif = false
	ok("tableau posé, boussole vers lui", m.tableau != null and q.cible().distance_to(m.tableau.global_position) < 0.1)
	# sanctuaire scellé
	var s = m.sanctuaires[0]; h.global_position = s.global_position + Vector3.UP * 2; await att(0.8); ok("sanctuaire scellé", s.etat == "dort")
	q.accepter(3); ok("niveau requis", not q.acceptee(3))
	c.niveaux_spe = [6, 6]
	for i in 5: q.accepter(i)
	ok("cinq quêtes acceptées", range(5).all(func(i): return q.acceptee(i)))
	# tout faire « pour de vrai » : monstres, sorts, ramassage, marche
	for i in 5:
		q.suivre(i)
		for tour in 8:
			if q.finie(i): break
			var e = Quetes.LISTE[i].etapes[q.etape(i)]; var av: int = q.etape(i)
			match e[0]:
				"tuer":
					for k in 30:
						if q.etape(i) != av: break
						var mo = m.menaces.apparaitre(e[1], h.global_position + Vector3(0, 0, -4), 1); mo.subir(99999.0, Vector3.UP); await get_tree().process_frame
				"lancer":
					for k in 30: if q.etape(i) == av: q.compter("lancer", e[1])
				"aller":
					await att(1.1); var v = q.cible(); h.global_position = v + Vector3.UP * 1.0; h.velocity = Vector3.ZERO; await att(0.6)
				"trouver":
					var n0: int = q._eclats.size()
					var pos = q._eclats.map(func(x): return x[1])
					if tour == 0 or true: print("   éclats ", n0, " biomes ", pos.map(func(p): return m.gen.biome_en(p.x, p.z)), " attendu ", e[1])
					for p in pos:
						h.global_position = p + Vector3.UP * 0.3; h.velocity = Vector3.ZERO; await att(0.25)
				"gardien":
					q.compter("tuer", "gardien")
			ok("%s, étape %d : %s" % [Quetes.LISTE[i].id, av + 1, e[3]], q.etape(i) == av + 1)
		ok("%s révèle le sanctuaire %d" % [Quetes.LISTE[i].id, i], m.sanctuaires[i].revele and m.sanctuaires[i]._colonne != null)
	c.sauver(); var d = Partie.lire(); ok("sauvegardé", d.quetes.etat.size() == 5)
	var q2 := Quetes.new(); q2.charger(d.quetes); ok("relu", q2.etat() .etat.hash() == q.etat().etat.hash() or str(q2.etat().etat) == str(q.etat().etat)); q2.free()
	# épreuve
	h.global_position = s.global_position + Vector3.UP * 3; h.velocity = Vector3.ZERO
	for i in 60:
		await att(0.3); c.pv = c.pv_max; h.global_position = Vector3(s.global_position.x, h.global_position.y, s.global_position.z)
		for x in get_tree().get_nodes_in_group("monstres"): if not x.mort: x.subir(4000.0, Vector3.UP)
		if s.etat == "fini": break
	ok("épreuve puis parchemin, quête terminée", s.etat == "fini" and q.achevee(0) and s._colonne == null)
	m.construire(Partie.graine + 5); await att(0.4); ok("autre monde : révélés conservés", m.sanctuaires[1].revele and m.sanctuaires[0].etat == "fini")
	get_tree().quit()
