extends "base.gd"
# pourcentage de complétion : calcul, secret, menu pause. PART=calcul|vues
var bon := 0; var faux := 0
func v(t, c):
	if c: bon += 1; print("OK   ", t)
	else: faux += 1; print("FAUX ", t)
func g(d, id):
	for x in Progres.calculer(d).groupes:
		if x.id == id: return x
	return {}
func _ready():
	get_viewport().disable_3d = OS.get_environment("PART") == "vues"
	super()
func pc(d): return Progres.calculer(d).pour_cent
func ph(n): get_viewport().disable_3d = false; await photo(n); get_viewport().disable_3d = true
func plein():
	var d = {"niveaux": [10, 11], "boss": {}, "parchemins": Runes.PARCHEMINS.duplicate(), "maitrise": {}, "quetes": {"etat": {}}, "eclats_cite_2": range(Progres.ECLATS_VILLE), "descente_10": 200.0, "skate": 3000, "tournee": {}}
	for e in Maitrise.BASES: if e != "lune": d.maitrise[Maitrise.BASES[e]] = {"niv": 10, "xp": 0}
	for b in Boss.FICHES: d.boss[b] = 1
	d.boss["colosse"] = 1; d.boss["dragon"] = 1
	return d
func dits(d):          # tout ce que la page écrit
	var s = ""
	for x in Progres.calculer(d).groupes:
		s += x.nom + x.aide
		for l in x.lignes: s += l.nom + l.detail
	return s.to_lower()
func scenario():
	if OS.get_environment("PART") == "vues": await vues(); return
	var vide = c.etat_partie()
	v("partie neuve : 0 %% (%d)" % pc(vide), pc(vide) == 0)
	v("dictionnaire vide accepté", pc({}) == 0)
	var poids = 0.0
	for x in Progres.calculer(vide).groupes: poids += x.poids
	v("les poids font 100 (%.1f)" % poids, is_equal_approx(poids, 100.0))
	var d = plein()
	v("tout fait : 100 %% (%d)" % pc(d), pc(d) == 100)
	for x in Progres.calculer(d).groupes: if x.faits != x.sur: v("complet : " + x.nom, false)
	var presque = plein(); presque.eclats_cite_2 = range(Progres.ECLATS_VILLE - 1)
	v("un éclat manque : 99 %", pc(presque) == 99)
	# le secret
	for t in [["neuve", vide], ["complète", d]]:
		var s = dits(t[1])
		v("rien ne trahit le secret, partie " + t[0], not ("monsieur lune" in s) and not ("clair de lune" in s) and not ("croissant" in s) and not ("porte bleue" in s) and not ("carnet" in s) and not ("secret" in s) and not ("berceuse" in s) and not ("marée" in s))
	v("les noms des boss non battus sont cachés", not ("kokury" in dits(vide)) and not ("kaita" in dits(vide)) and "kokury" in dits(d))
	d.tournee = {"commence": true, "n": 0}
	v("porte bleue trouvée : une ligne SECRET, toujours 100 %", not g(d, "secret").is_empty() and pc(d) == 100)
	v("Monsieur Lune toujours pas nommé", not ("monsieur lune" in dits(d)))
	d.tournee = {"commence": true, "n": 5}
	v("cinq services : 105 %% (%d), sans le nommer" % pc(d), pc(d) == 105 and not ("monsieur lune" in dits(d)))
	d.boss["lune"] = 1
	v("Monsieur Lune endormi : 110 %% (%d)" % pc(d), pc(d) == 110 and "monsieur lune" in dits(d))
	# comme à l'accueil : à travers le fichier
	Partie.ecrire(d.merged({"duo": ["magicien", "combattant"], "graine": 5})); v("relu depuis la sauvegarde : 110 %", pc(Partie.lire()) == 110)
	# en jeu, ça bouge
	c.boss_vaincus["yeti"] = 1; var a = pc(c.etat_partie()); v("un boss battu fait monter le chiffre (%d)" % a, a > 0)
	m.quetes.accepter(0); m.quetes._avancer(0); for i in 6: m.quetes._avancer(0)
	v("une étape de quête aussi", g(c.etat_partie(), "quetes").k > 0.05)
	# le menu
	m.menu.ouvrir(); await att(0.2)
	v("la tuile affiche le même chiffre", m.menu._tuiles[10].jauge == pc(c.etat_partie()))
	m.menu._tuiles[10].pressed.emit(); await att(0.3)
	v("la page s'ouvre", m.menu._progres.visible and not m.menu._toile.visible)
	var e = InputEventKey.new(); e.physical_keycode = KEY_ESCAPE; e.keycode = KEY_ESCAPE; e.pressed = true
	Input.parse_input_event(e); await att(0.2)
	v("Échap revient à la pause, sans la fermer", not m.menu._progres.visible and m.menu.visible and m.menu._toile.visible)
	var e2 = e.duplicate(); e2.pressed = false; Input.parse_input_event(e2); await att(0.1); Input.parse_input_event(e.duplicate()); await att(0.2)
	v("Échap ferme ensuite la pause", not m.menu.visible and not get_tree().paused)
	# le compte des éclats
	m.envers.construire(); v("éclats attendus %d, posés %d" % [Progres.ECLATS_VILLE, m.envers._eclats.size()], m.envers._eclats.size() > Progres.ECLATS_VILLE + 30)
	print("bilan %d bons, %d faux" % [bon, faux])
func vues():
	m.interface.visible = false
	c.niveaux_spe = [9, 4]; c.boss_vaincus = {"roi_gobelin": 2, "chene": 1, "yeti": 1}; c.maitrise.niveau_heros = 12
	for x in [["Boule de feu", 7], ["Éclat de givre", 5], ["Rafale", 5], ["Étincelle", 3], ["Missile arcanique", 4]]: c.maitrise.regler(x[0], x[1])
	c.maitrise.parchemins["Éclipse éternelle"] = true; m.quetes.accepter(1); m.quetes._etat["ouragan"].etape = 1
	m.envers.pris = {1: true, 2: true, 3: true, 7: true, 9: true, 12: true, 14: true}; h.skate.record = 1240; c.calculer_stats(true)
	await att(0.5); get_viewport().disable_3d = false; await att(0.3); m.menu.ouvrir(); await att(1.0); await photo("g0"); m.menu._tuiles[10].grab_focus(); await att(0.6); await photo("g1")
	get_viewport().disable_3d = true
	m.menu._voir_progres(); await att(1.4); await photo("g2"); m.menu._progres._bandes[1].grab_focus(); await att(0.4); await photo("g3"); m.menu._progres._bandes[4].grab_focus(); await att(0.4); await photo("g4")
	var d = plein(); d.tournee = {"commence": true, "n": 5}; d.boss["lune"] = 1; m.menu._progres.ouvrir(d); m.menu._progres._bandes[8].grab_focus(); await att(1.4); await photo("g5")
