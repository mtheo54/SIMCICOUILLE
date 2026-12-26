extends "base.gd"
# les clans, seul dans son monde : fonder, planter, bâtir, refuser, enlever, déplacer, garder, revenir, gloire ; l'écran et la construction aux vraies touches. IMAGES=1
var bon := 0; var faux := 0
func v(t, x):
	if x: bon += 1; print("OK   ", t)
	else: faux += 1; print("FAUX ", t)
func touche(a):
	for p in [true, false]:
		var e = InputEventKey.new(); e.physical_keycode = Touches.de(a); e.pressed = p; Input.parse_input_event(e); await att(0.06)
func ou_planter():
	for r in range(120, 600, 12):
		for k in 24:
			var p = Vector2.from_angle(k * TAU / 24.0) * r
			if Reseau.clans.refus_camp(p, "A") == "" and Clans.BATIS.size() > 0:
				var c2 = {"p": [p.x, p.y], "batis": [], "gloire": 0}; var n = 0
				for x in [["maison", 12.0, 0.0, 0.0], ["tour", -12.0, 4.0, 0.0], ["rempart", 0.0, 14.0, 0.0], ["porte", 0.0, -14.0, 0.0], ["echoppe", 8.0, 9.0, 0.5]]: n += int(Reseau.clans.refus_bati(c2, x) == "")
				if n == 5: return p
	return Vector2.INF
func scenario():
	var k = Reseau.clans; Monstre.aveugle = true
	v("aucun clan au départ", not k.a_un_clan() and k.camps.is_empty())
	v("un nom vide est refusé", not k.fonder("  ", "etoile", 1))
	k.fonder("les renards d'or de la vallée", "tour", 4); v("fondé : %s" % k.mien.nom, k.mien.nom == "LES RENARDS D'OR D" and k.mien.blason == "tour")
	k.fonder("Les Veilleurs", "epee", 5)
	v("pas en ville", k.refus_camp(Vector2(0, 60), k.mien.nom) != "")
	var p = ou_planter(); v("il y a de la place : %s" % p, p != Vector2.INF)
	h.global_position = Vector3(p.x + 6, m.gen.hauteur(p.x + 6, p.y) + 0.5, p.y); h.velocity = Vector3.ZERO; await att(0.5)
	k.demander("planter", [p.x, p.y]); v("camp planté", k.plante() and k.lieu().distance_to(Vector3(p.x, k.lieu().y, p.y)) < 0.1 and k._noeuds.has("LES VEILLEURS"))
	for x in [["maison", 12.0, 0.0, 0.0], ["tour", -12.0, 4.0, 0.0], ["rempart", 0.0, 14.0, 0.0], ["porte", 0.0, -14.0, 0.0], ["echoppe", 8.0, 9.0, 0.5]]: k.demander("batir", x)
	v("cinq bâtiments (%d)" % k.camp().batis.size(), k.camp().batis.size() == 5)
	k.demander("batir", ["maison", 12.5, 0.5, 0.0]); v("deux maisons ne se chevauchent pas", k.camp().batis.size() == 5)
	k.demander("batir", ["donjon", -8.0, -14.0, 0.0]); v("le donjon attend le niveau 4", k.camp().batis.size() == 5 and k.refus_bati(k.camp(), ["donjon", -8.0, -14.0, 0.0]).contains("NIVEAU 4"))
	v("le prix est pris dans la caisse (%d)" % k.camp().tresor, k.camp().tresor == 300 - 40 - 45 - 10 - 30 - 50); k.demander("batir", ["maison", 60.0, 0.0, 0.0]); k.demander("batir", ["rien", 3.0, 0.0, 0.0]); k.demander("batir", ["maison", "x"]); v("loin, inconnu ou abîmé : refusé", k.camp().batis.size() == 5)
	await att(0.4)
	if OS.has_environment("IMAGES"): await voir("clan_camp", p, 26.0, 9.0)
	v("aucune bête ne naît au camp", k.abrite(k.lieu()) and not k.abrite(k.lieu() + Vector3(80, 0, 0)))
	v("on s'y relève", k.refuge(h.global_position) != Vector3.INF)
	# la vie remonte près de sa bannière
	c.pv = c.pv_max * 0.3; c._sans_coup = 99.0; var pv0 = c.pv; await att(1.5); v("la vie remonte près de la bannière (%.0f → %.0f)" % [pv0, c.pv], c.pv > pv0 + c.pv_max * 0.03)
	# construire aux vraies touches
	PoseCamp.ouvrir(m, false); await att(0.4); v("on bâtit vu du ciel", PoseCamp.en_cours.ciel and get_viewport().get_camera_3d() == PoseCamp.en_cours._cam and not h.actif); PoseCamp.en_cours.du_ciel(false); v("et à pied", h.actif and h.cam.current); v("mode construction", PoseCamp.en_cours != null and PoseCamp.en_cours.visible)
	var x0 = PoseCamp.en_cours; x0._changer(PoseCamp.noms().find("tonneau") - x0.genre); var pose = false
	for a in 16:
		h.yaw_cam = a * TAU / 16.0; h.pitch_cam = -0.35; await att(0.3)
		if x0.refus == "": pose = true; break
	v("un endroit libre pour des tonneaux (%s)" % x0.refus, pose); if OS.has_environment("IMAGES"): await photo("clan_pose")
	x0._poser(); await att(0.3); v("tonneaux posés", k.camp().batis.any(func(b): return b[0] == "tonneau"))
	v("on vise ce qu'on vient de poser", x0.vise == k.camp().batis.size() - 1); k.demander("enlever", [x0.vise]); v("enlevé", k.camp().batis.size() == 5)
	x0.fermer(); await att(0.2); v("fini de construire", PoseCamp.en_cours == null)
	# gloire et niveaux
	for i in 4: k.exploit(3)
	v("gloire %d, niveau %d" % [k.camp().gloire, k.niveau()], k.camp().gloire == 12 and k.niveau() == 2)
	# le village : chemins peints, habitants, argent, festin
	k.camp().tresor = 3000; k.camp().gloire = 75; PoseCamp.ouvrir(m, false); await att(0.3); var y0 = PoseCamp.en_cours; y0._changer(PoseCamp.noms().find("chemin") - y0.genre); var n0 = k.camp().batis.size()
	for i in 12: y0._p = k.lieu() + Vector3(-20.0 + i * 4.0, 0, -7.0); var b0 = y0.bati(); if k.refus_bati(k.camp(), b0) == "": k.demander("batir", b0)
	v("un chemin se peint sur la grille (%d dalles)" % (k.camp().batis.size() - n0), k.camp().batis.size() - n0 >= 5)
	for g in ["place", "champ", "champ", "champ", "fontaine", "taverne", "longue", "longue", "maison", "chaumiere", "moulin", "etal", "statue", "puits", "cerisier", "cerisier", "arbre", "arbre", "lanterne", "lanterne", "etendard", "cristaux", "torii"]:
		var ok = false
		for r in range(8, 46, 3):
			for a in 20:
				if ok: break
				var pas = 4.0 if Clans.BATIS[g].has("trait") else 0.25; var z = Vector2.from_angle(a * TAU / 20.0 + r) * r; var b1 = [g, snappedf(z.x, pas), snappedf(z.y, pas), 0.0 if pas == 4.0 else snappedf(atan2(-z.x, -z.y), 0.01)]
				if k.refus_bati(k.camp(), b1) == "": k.demander("batir", b1); ok = true
	var bi = Clans.bilan(k.camp()); print("   ", bi, " ", Clans.occupees(k.camp())); v("un village qui vit : %d habitants, +%d pièces" % [bi.hab, bi.rend], bi.hab >= 15 and bi.rend >= 15); await att(0.6)
	v("des gens dans les rues (%d)" % k._noeuds[k.mien.nom]._gens.size(), k._noeuds[k.mien.nom]._gens.size() >= 5); var t0 = k.camp().tresor; k._encaisser(); v("la caisse se remplit", k.camp().tresor == t0 + bi.rend)
	h.global_position = k.lieu() + Vector3(0, 0.6, 3.0); await att(1.2); var pm = c.pv_max; v("le festin %s" % k.festoyer(), k.festin > 800.0 and c.pv_max > pm * 1.1 and k.camp().tresor == t0 + bi.rend - 120); k.festin = 0.0; c.calculer_stats()
	if OS.has_environment("IMAGES"): v("l'herbe est coupée (%d)" % m.herbe.tondu.size(), m.herbe.tondu.size() > 300); y0._changer(2); y0._p = k.lieu() + Vector3(15, 0, 15); await att(3.6); await photo("guilde_ciel"); y0._changer(1); y0._haut = 80.0; await att(1.0); await photo("guilde_ciel2"); y0.fermer(); await att(0.3); await voir("guilde", p, 34.0, 13.0); h.yaw_cam = 0.6; h.pitch_cam = -0.1; await att(1.5); await photo("guilde_pied"); await voir("guilde_haut", p, 24.0, 26.0)
	else: y0.fermer()
	k.camp().gloire = 12
	# garder et relire
	var e = c.etat_partie(); var t = JSON.stringify({"clan": e.clan, "camps": e.camps}); var avant = k.camps.duplicate(true)
	k.camps = {}; k.mien = Clans.VIDE.duplicate(); k.charger(JSON.parse_string(t)); k.monde_pret(); v("relu de la sauvegarde", k.mien.nom == "LES VEILLEURS" and JSON.stringify(k.camps) == JSON.stringify(avant) and k.plante())
	if JSON.stringify(k.camps) != JSON.stringify(avant): print(k.camps, "\n", avant)
	k.charger({"clan": {"nom": 5}, "camps": {"camps": {"x": {"nom": "X", "blason": 3, "teinte": 99, "p": [1], "batis": [[1, 2]]}}}}); v("une sauvegarde abîmée ne casse rien", not k.a_un_clan()); k.charger(JSON.parse_string(t)); k.monde_pret()
	# revenir
	h.global_position = Vector3(0, m.gen.hauteur(0, 32) + 0.5, 32); await att(0.3); var r = k.rentrer(); await att(1.5); v("retour au camp %s" % r, r == "" and h.global_position.distance_to(k.lieu()) < 15.0)
	# l'écran, à la touche
	m.ecran_clan.ouvrir(); await att(0.4); v("l'écran s'ouvre", m.ecran_clan.visible and m.ecran_ouvert()); if OS.has_environment("IMAGES"): await photo("clan_ecran")
	m.ecran_clan._vers("defi"); await att(0.3); if OS.has_environment("IMAGES"): await photo("clan_defi")
	m.ecran_clan._vers("fonder"); await att(0.3); if OS.has_environment("IMAGES"): await photo("clan_fonder")
	m.ecran_clan.fermer(); v("il se ferme", not m.ecran_clan.visible); v("pas de combat seul", Reseau.duel.proposer({"mode": "equipes", "egal": true, "manches": 1, "contre": 0}) != "")
	if OS.has_environment("IMAGES"): m.menu.ouvrir(); await att(0.8); await photo("clan_pause"); m.menu.fermer(); m.ouvrir_carte(true); await att(0.4); await photo("clan_carte"); m.ouvrir_carte(false)
	# déplacer
	var q = Vector2.INF
	for a in 40:
		var z = p + Vector2.from_angle(a * 0.4) * (60.0 + a * 3.0)
		if k.refus_camp(z, k.mien.nom) == "": q = z; break
	k.demander("planter", [q.x, q.y]); v("camp déplacé", k.lieu().distance_to(Vector3(q.x, k.lieu().y, q.y)) < 0.1); await att(0.3)
	k.quitter(); v("on quitte, le camp reste", not k.a_un_clan() and k.plante("LES VEILLEURS")); k.rejoindre("LES VEILLEURS"); v("on revient", k.mien.blason == "epee")
	print("bilan ", bon, " bons, ", faux, " faux")
func voir(nom, p, d, y):
	var cam = Camera3D.new(); m.add_child(cam); cam.fov = 60; var y0 = m.gen.hauteur(p.x, p.y)
	for k in 3:
		cam.global_position = Vector3(p.x, y0 + y, p.y) + Vector3(cos(k * 2.1 + 0.6), 0, sin(k * 2.1 + 0.6)) * d; cam.look_at(Vector3(p.x, y0 + 3.0, p.y)); cam.current = true; await att(0.3); cam.current = true; await photo("%s_%d" % [nom, k])
	cam.queue_free(); h.cam.make_current()
