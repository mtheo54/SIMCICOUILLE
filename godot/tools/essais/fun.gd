extends "galerie.gd"
# les nouveautés du 26/12 : PART=pas (premières minutes) | gestes | serie | vues ; serie et vues dans la galerie
func _ready():
	if OS.get_environment("PART") in ["serie", "vues", "boss_vues", "attaques", "reliques", "formes", "formes_vues"]: super()
	else:
		process_mode = Node.PROCESS_MODE_ALWAYS; await s_ready()
func s_ready():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dos="): dos = a.substr(6)
	DirAccess.make_dir_recursive_absolute(dos)
	Partie.graine = 1234; Partie.duo = ["combattant", "samourai"]; Partie.classe = "combattant"
	m = load("res://scenes/monde.tscn").instantiate(); add_child(m); c = m.combat; h = m.heros; m.menaces.actif = false; await att(0.5)
	if OS.get_environment("PART") == "pas": await pas()
	elif OS.get_environment("PART") == "secrets": await secrets()
	elif OS.get_environment("PART") == "noir_vue":
		c._invuln = 999.0; Arene.actives = true; await att(1.0); Arene.entrer(m, "noir"); var a = await dedans_("noir"); await att(3.0); await photo("nv1"); print("CAM ", h.cam.get_camera_transform().origin - a.centre(), " arm ", h.bras_cam.get_hit_length(), " marge ", h.bras_cam.margin, " masque ", h.bras_cam.collision_mask, " near ", h.cam.near, " off ", h.cam.h_offset, " pivot ", h.pivot_cam.global_position - a.centre())
		var cam = Camera3D.new(); a.add_child(cam); cam.global_position = h.global_position + Vector3(1.5, 6, 2.5); cam.look_at(h.global_position); cam.make_current(); await att(0.3); await photo("nv2"); h.cam.make_current()
		h.yaw_cam = PI * 0.5; await att(1.0); await photo("nv3"); m.interface.visible = false; h.yaw_cam = PI; await att(1.0); await photo("nv4")
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]: print(d, " ", Vector2i(4, 4) + d in a._ouvert[Vector2i(4, 4)])
	elif OS.get_environment("PART") == "olympia": await olympia()
	elif OS.get_environment("PART") == "retour": await retour()
	elif OS.get_environment("PART") == "rapide": await rapide()
	elif OS.get_environment("PART") == "maitre": await maitre()
	elif OS.get_environment("PART") == "defi_vues":
		c.formes = {"titan": 3}; c.reliques = {"caillou": 1, "cime": 2}; c.relique = "cime"; await att(1.0); m.defi.ouvrir("titan"); m.defi.difficulte = 3; m.defi._remplir(); await get_tree().process_frame; await photo("defi_titan"); m.defi.fermer(); await att(0.3); m.defi.ouvrir("roi_gobelin"); await get_tree().process_frame; await get_tree().process_frame; await photo("defi_grosh"); m.defi.fermer()
	elif OS.get_environment("PART") == "monde": await surprises()
	elif OS.get_environment("PART") == "monde_vues": await monde_vues()
	else: await gestes()
	print("== %d bons, %d faux" % [bon, faux]); get_tree().quit()
func pas():
	h.global_position = Vector3(0, m.gen.hauteur(0, 32) + 0.4, 32); await att(0.6); c.tues = 0; m.trame.vus.clear()
	c._invuln = 0.0; c.parade = false; c._parade_repos = 0.0; c._coup_age = 9.0; var n0 = c.parades_nettes; c.subir(3.0, Vector3.ZERO); await att(0.2); c.parer(); c.subir(3.0, Vector3.ZERO); v("touché par l'un, on pare quand même l'autre", c.parades_nettes == n0 + 1)
	c.subir(3.0, Vector3.ZERO); v("le reste de la rafale ne compte pas deux fois", c.parades_nettes == n0 + 1); c.parade = false; c._parade_ouverte = false; await att(0.6); c.pv = c.pv_max
	c.boss_vaincus["roi_gobelin"] = 1; v("un boss battu ne revient pas", not m.repaires.present("roi_gobelin") and m.repaires.present("dragon")); c.boss_vaincus.erase("roi_gobelin")
	v("la note", Note.calcul(7, 5, 0, 0) == 4 and Note.calcul(0, 1, 15, 3) == 0 and Note.calcul(3, 3, 5, 0) == 2)
	Partie.dev = true; v("pas en mode développeur", PremiersPas.lancer(m) == null); Partie.dev = false
	var q = PremiersPas.lancer(m); v("elle commence", q != null and m.premiers_pas == q); await att(0.2)
	for k in 30:
		if q.etape > 0: break
		h.global_position += Vector3(0.7, 0, 0); h.global_position.y = m.gen.hauteur(h.global_position.x, 32) + 0.3; await att(0.05)
	v("marcher suffit", q.etape == 1); await att(0.6); v("une gelée arrive", is_instance_valid(q._cible) and q._cible.espece == "slime")
	if OS.has_environment("IMAGE"): h.regarder(q._cible.global_position); h.yaw_cam = atan2(h.global_position.x - q._cible.global_position.x, h.global_position.z - q._cible.global_position.z); await att(0.5); await photo("pas_1")
	for k in 200:
		if q.etape > 1: break
		for x in get_tree().get_nodes_in_group("monstres"): if not x.mort: x.subir(50.0, Vector3.ZERO)
		await att(0.1)
	v("la battre mène à la parade", q.etape == 2); await att(0.5); c._invuln = 0.0; var bas = 1.0; var lent = false; var t = 0.0
	if OS.has_environment("IMAGE"): h.yaw_cam = atan2(h.global_position.x - q._cible.global_position.x, h.global_position.z - q._cible.global_position.z)
	c.pv = c.pv_max * 0.35
	while q.etape == 2 and t < 40.0:
		await get_tree().process_frame; t += get_process_delta_time(); bas = minf(bas, c.pv / c.pv_max); lent = lent or Engine.time_scale < 0.5
		if is_instance_valid(q._cible) and q._cible._armer > 0.0 and q._cible._armer < 0.15 and t > 8.0: c.parade = false; c.parer(); await att(0.3); c.parade = false
	v("deux parades (%d s)" % t, q.etape == 3); v("le temps ralentit au bon moment", lent); v("on n'y meurt pas (%.2f)" % bas, bas > 0.0 and c.mort == null)
	await att(0.3); v("le talent", c.talents.lancer(0)); await att(0.3); v("puis le petit chef", q.etape == 4); await att(0.6)
	v("il a son nom", is_instance_valid(q._cible) and q._cible.elite != null and q._cible.elite.propre == "Bram le Racketteur")
	if OS.has_environment("IMAGE"): h.yaw_cam = atan2(h.global_position.x - q._cible.global_position.x, h.global_position.z - q._cible.global_position.z); await att(0.4); await photo("pas_2")
	var xp0 = c.xp[0] + c.niveaux_spe[0] * 1000.0; if is_instance_valid(q._cible): q._cible.subir(9999.0, Vector3.ZERO)
	await att(0.6); v("vaincu : c'est fini, il a progressé", m.premiers_pas == null and c.xp[0] + c.niveaux_spe[0] * 1000.0 > xp0 and m.trame.vus.has("premiers_pas"))
	v("elle ne revient pas", PremiersPas.lancer(m) == null); m.trame.vus.clear(); c.tues = 0; q = PremiersPas.lancer(m); h.global_position += Vector3(0, 0, 90); await att(0.3); v("s'éloigner la passe", m.premiers_pas == null and m.trame.vus.has("premiers_pas"))
func gestes():
	var t = c.talents; var g = t.gestes; p = Vector2(3.945, 164.228); place(); c._invuln = 999.0
	var x = m.menaces.apparaitre("tortue", h.global_position + Vector3(0, 0, 3), 5); x.pv_max = 1e9; x.pv = 1e9; x.set_physics_process(false); await att(0.8)
	for id in Specialites.LISTE:
		c.duo = [id, "medecin" if id != "medecin" else "combattant"]; c.calculer_stats(true); g._touches.clear(); g._sans_frapper = 0.0; g._riposte = 0.0; g._rente = 0.0; g._technique = 0; g._immobile = 0.0; g._dash = 9.0; g._meme = null
		var mu = func(): return g._mult(id, x, 50.0)
		var sans = 0.0; var avec = 0.0; var vel = h.velocity; var sol = h.au_sol; var pos = x.global_position
		h.velocity = Vector3.ZERO; h.au_sol = true; if id == "furry" or id == "artiste" or id == "scientifique" or id == "medecin": pass
		else: sans = mu.call()
		match id:
			"magicien": c.mana = 1.0
			"ingenieur": g.technique()
			"batisseur": g._immobile = 1.0
			"combattant": g._riposte = 2.0
			"pilote": h.au_sol = false; h.velocity.y = -9.0
			"hors_la_loi": g._dash = 0.1
			"policier": x._armer = 0.4
			"entrepreneur": g._rente = 0.5
			"survivaliste": x.global_position += Vector3(0, 0, 25)
			"athlete": h.velocity = Vector3(16, 0, 0)
			"samourai": g._sans_frapper = 2.5
		if id in ["furry", "artiste", "scientifique", "medecin"]:
			var n = {"furry": 9, "artiste": 3, "scientifique": 6, "medecin": 6}[id]; c.pv = c.pv_max * 0.5
			for k in n - 1: sans = maxf(sans, mu.call())
		avec = mu.call(); h.velocity = vel; h.au_sol = sol; x.global_position = pos; x._armer = 0.0
		v("%s : %s (%.2f puis %.2f)" % [id, Gestes.LISTE[id][0], sans, avec], sans == 0.0 and (avec > 1.05 or (id == "medecin" and c.pv > c.pv_max * 0.5)))
	c.duo = ["samourai", "athlete"]; g._sans_frapper = 3.0; g.amplifie(x, 50.0); v("un éclat, et on repart de zéro", g._sans_frapper == 0.0 and g._fete.has("samourai")); v("tous décrits", Gestes.LISTE.size() == Specialites.LISTE.size())
func surprises():
	var s = m.surprises; h.global_position = Vector3(0, m.gen.hauteur(0, 200) + 0.4, 200); await att(0.5); c._invuln = 999.0
	v("%d coffres, toujours les mêmes" % s.places.size(), s.places.size() == Surprises.COFFRES); v("deux arches", s.arches.size() == 2); v("loin des mines et des sanctuaires", (s.places + s.arches.values()).all(func(q): return m.mines.lieux.values().all(func(x): return x[0].distance_to(q) >= 45.0) and m._lieux.all(func(x): return x.distance_to(Vector2(q.x, q.z)) >= 30.0)))
	var s2 = Surprises.new(); s2.monde = m; m.add_child(s2); s2.preparer(m); v("même graine, mêmes places", s2.places == s.places and s2.arches == s.arches); s2.queue_free()
	var vie = c.pv_max; h.global_position = s.places[0] + Vector3(1.2, 0.4, 0); await att(0.5); v("le bouton du coffre", s.invite().contains("COFFRE") and m.interface.invite.contains("COFFRE") and s._coffres.has(0))
	v("il s'ouvre", s.agir() and s.trouves.has(0) and c.coffres == [0]); await att(0.3); v("la vie maximum monte", c.pv_max > vie and s.invite() == ""); v("c'est dans la sauvegarde", c.etat_partie().get("coffres", []) == [0] if c.has_method("etat_partie") else true)
	h.global_position = Vector3(0, m.gen.hauteur(0, 200) + 0.4, 200); await att(0.3)
	v("le colporteur arrive", s.commencer("colporteur") and is_instance_valid(s._colporteur)); h.global_position = s._colporteur.global_position + Vector3(0, 0.3, 1.8); h.velocity = Vector3.ZERO; await att(1.0)
	v("on peut lui parler", m.habitants.proche == s._colporteur and m.habitants.agir() and m.dialogue.visible); m.dialogue.fermer(); get_tree().paused = false
	s._donner("grelot"); v("le grelot", s.mult_degats() > 1.2); s._donner("carte"); var pt = m.trame.fil.point(); v("la carte montre un coffre", s.places.any(func(q): return Vector2(q.x, q.z).distance_to(Vector2(pt.x, pt.z)) < 1.0))
	s.finir(); await att(0.2); v("il repart", m.habitants.passants.all(func(x): return is_instance_valid(x)))
	v("la bête immense", s.commencer("geant")); var p0 = s._bete.global_position; await att(3.0); v("elle marche (%.1f m)" % s._bete.global_position.distance_to(p0), s._bete.global_position.distance_to(p0) > 8.0)
	h.global_position = s._bete.global_position + Vector3(20, 0, 0); await att(0.2); v("de près, elle devient lumière", s.quoi == "")
	h.global_position = Vector3(0, m.gen.hauteur(0, 200) + 0.4, 200); await att(0.3); v("l'étoile tombe", s.commencer("etoile")); h.global_position = s._ou + Vector3(2, 0.4, 0); await att(0.4); v("quelqu'un la garde", is_instance_valid(s._garde) and s.quoi == "etoile")
	s._garde.subir(1e6, Vector3.ZERO); await att(0.3); v("on la ramasse", s.quoi == "")
	Arene.actives = true; h.global_position = s.arches.titan + Vector3(1, 0.4, 0); await att(0.4); v("l'arche conseille un niveau : %s" % s.invite(), s.invite().contains("NIVEAU CONSEILLÉ 17") and s.invite().contains("DÉFIER")); s.agir(); await att(0.1)
	v("au niveau %d, l'écran du défi s'ouvre" % c.niveau_heros(), m.defi.visible and get_tree().paused and Arene.dedans == null); print("     ", m.defi.avis())
	v("une seule forme au début", Formes.ouvertes(c, "titan") == 1); m.defi.difficulte = 3; v("plus dur, niveau conseillé plus haut", m.defi.conseille() == 26); v("relique en jeu", m.defi.en_jeu() == ["caillou", true])
	m.defi.fermer(); v("on peut renoncer", not get_tree().paused and Arene.dedans == null); Qualite.o.difficulte = 1; s.agir(); m.defi.difficulte = 2; m.defi.combattre()
	await jusque(func(): return Arene.dedans != null and not m.envers.occupe, 40.0); v("  Basalte est là, sans niveau requis", Arene.dedans != null and Arene.dedans.boss is BossTitan); v("  dans la difficulté choisie", int(Qualite.o.difficulte) == 2)
	var a = Arene.dedans; h.global_position = a.centre() + Vector3(0, 0.4, 14); await att(1.0); a.boss.pv = 0.0; a.boss.succomber(); await jusque(func(): return Arene.dedans == null and not m.envers.occupe, 30.0); v("vaincu : on revient à l'arche", Arene.dedans == null and h.global_position.distance_to(s.arches.titan) < 12.0 and int(c.boss_vaincus.titan) == 1)
	v("sa difficulté lui est rendue", int(Qualite.o.difficulte) == 1); v("relique gagnée et portée", c.reliques == {"caillou": 2} and c.relique == "caillou" and Reliques.mult_vie(c) > 1.2); v("la deuxième forme s'ouvre", Formes.ouvertes(c, "titan") == 2 and s.invite().contains("COURONNÉ")); v("dans la sauvegarde", c.etat_partie().formes.titan == 1 and c.etat_partie().reliques.caillou == 2 and "reliques" in Partie.HEROS)
func retour():                         # Grosh battu : plus personne chez lui, une arche à la place, et sa deuxième forme
	var s = m.surprises; var l = m.repaires.lieux.roi_gobelin; Arene.actives = true; c.invincible = true; c.reliques = {}; c.relique = ""; await att(0.3)
	v("pas d'arche tant qu'il est debout", not s.arches.has("roi_gobelin") and m.repaires.present("roi_gobelin"))
	Arene.entrer(m, "roi_gobelin", 1, 1); await jusque(func(): return Arene.dedans != null and not m.envers.occupe, 40.0); var a = Arene.dedans; v("Grosh, première forme", a.boss is BossGobelin and a.boss.forme == 1 and a.boss.fiche.nom == "Grosh")
	h.global_position = a.centre() + Vector3(0, 0.4, 14); await att(1.0); a.boss.pv = 0.0; a.boss.succomber(); await jusque(func(): return Arene.dedans == null and not m.envers.occupe, 30.0)
	v("la première ne laisse pas de relique", c.reliques.is_empty() and int(c.formes.roi_gobelin) == 1); v("il ne revient pas chez lui", not m.repaires.present("roi_gobelin"))
	h.global_position = l + Vector3(1.5, 0.5, 0); h.velocity = Vector3.ZERO; await att(0.6); v("une arche à sa place : %s" % s.invite(), s.arches.has("roi_gobelin") and s.invite().contains("CUIRASSÉ")); if DisplayServer.get_name() != "headless": h.global_position = l + Vector3(-l.x, 0, -l.z).normalized() * 16.0 + Vector3.UP; viser(l); await att(1.2); await photo("grosh_arche"); h.global_position = l + Vector3(1.5, 0.5, 0); await att(0.5)
	v("elle ouvre le défi", s.agir()); await att(0.2); v("à la deuxième forme, relique en jeu", m.defi.visible and m.defi.forme == 2 and m.defi.en_jeu() == ["louche", true]); if DisplayServer.get_name() != "headless": await photo("grosh_defi")
	m.defi.forme = 1; v("rien à gagner contre la première", m.defi.en_jeu().is_empty()); m.defi.forme = 2; m.defi.combattre(); await jusque(func(): return Arene.dedans != null and not m.envers.occupe, 40.0); a = Arene.dedans; v("le voilà cuirassé", a.boss.forme == 2)
	h.global_position = a.centre() + Vector3(0, 0.4, 14); await att(1.0); a.boss.pv = 0.0; a.boss.succomber(); await jusque(func(): return Arene.dedans == null and not m.envers.occupe, 30.0); v("relique gagnée, la troisième s'ouvre", c.reliques.has("louche") and Formes.ouvertes(c, "roi_gobelin") == 3)
func viser(p): h.yaw_cam = atan2(h.global_position.x - p.x, h.global_position.z - p.z); h.pitch_cam = -0.1
func devant(p, d):
	for i in 16:
		var q = p + Vector3(sin(i * TAU / 16), 0, cos(i * TAU / 16)) * d; q.y = m.gen.hauteur(q.x, q.z)
		if absf(q.y - p.y) < 1.5 and q.y > GenMonde.NIVEAU_EAU + 0.3: h.global_position = q + Vector3.UP * 0.4; h.velocity = Vector3.ZERO; viser(p); return
	h.global_position = p + Vector3(0, 0.4, d); viser(p)
func dedans_(id): await jusque(func(): return Arene.dedans != null and not m.envers.occupe and not h.fige, 30.0); v("%s : on y est" % id, Arene.dedans is Secret and Arene.dedans.id == id); return Arene.dedans
func dehors(): await jusque(func(): return Arene.dedans == null and not m.envers.occupe, 20.0); await att(0.3)
func secrets():
	var s = m.surprises; c._invuln = 999.0; m.menaces.actif = false; Arene.actives = true; var im = DisplayServer.get_name() != "headless"
	v("trois entrées cachées, loin les unes des autres", s.portes.size() == 3); print("   ", s.portes)
	for id in s.portes:
		if im: h.global_position = s.portes[id] + Vector3(0, 0.5, 12); await att(0.8); var cam = Camera3D.new(); m.add_child(cam); cam.global_position = s.portes[id] + Vector3(4, 3.2, 8); cam.look_at(s.portes[id] + Vector3.UP * 1.4); cam.make_current(); await att(0.4); await photo("sec_%s_porte" % id); h.cam.make_current(); cam.queue_free()
	# le labyrinthe
	h.global_position = s.portes.noir + Vector3(1.5, 0.4, 0); await att(0.4); v("une porte où frapper", m.interface.invite.contains("FRAPPER")); s.agir(); s.agir(); await att(0.2); v("  deux coups ne suffisent pas", Arene.dedans == null and not m.envers.occupe); s.agir()
	var a = await dedans_("noir"); if a == null: return
	v("  cinq bougies, toutes atteignables", a.bougies.size() == 5 and a.bougies.all(func(b): return a._route(Vector2i(4, 4), b.q).size() >= 3)); print("    cam ", h.cam.global_position - a.centre(), " héros ", h.global_position - a.centre(), " bras ", h.bras_cam.spring_length, " vu ", h.is_visible_in_tree(), " active ", get_viewport().get_camera_3d() == h.cam, " ", get_viewport().get_camera_3d().get_path()); if im: await att(3.5); await photo("sec_noir")
	var d0 = a._route(a._case(a.elle.global_position), Vector2i(4, 4)).size(); await att(6.0); var d1 = a._route(a._case(a.elle.global_position), Vector2i(4, 4)).size(); v("  elle vient (à %d cases, puis %d)" % [d0, d1], d1 < d0)
	h.global_position = a.centre() + a.bougies[0].p + Vector3(1.2, 0.3, 0); await att(0.3); v("  une bougie s'allume", a.allumees() == 1); if im: var cam2 = Camera3D.new(); a.add_child(cam2); cam2.global_position = a.elle.global_position + a.elle.global_basis.z * 4.5 + Vector3.UP * 2.0; cam2.look_at(a.elle.global_position + Vector3.UP * 2.2); cam2.make_current(); await att(0.1); await photo("sec_noir_elle"); h.cam.make_current(); cam2.queue_free()
	a.elle.global_position = h.global_position + Vector3(6.0, 0, 0); await att(3.0); v("  à l'abri, elle n'approche pas", a.elle.global_position.distance_to(a.centre() + a.bougies[0].p) > 4.5 and a.allumees() == 1)
	h.global_position = a.centre() + a._au(Vector2i(0, 8)) + Vector3.UP * 0.3; await att(0.1); a.elle.global_position = h.global_position + Vector3(1.0, 0, 0); a._boude = 0.0; await att(0.3); v("  prise : retour à l'entrée, une bougie de moins", a.allumees() == 0 and h.global_position.distance_to(a.depart()) < 2.0)
	for b in a.bougies: a.elle.global_position = a.centre() + a._au(Vector2i(8 if b.q.x < 4 else 0, 8 if b.q.y < 4 else 0)); h.global_position = a.centre() + b.p + Vector3(1.2, 0.3, 0); await att(0.2)
	v("  les cinq", a.allumees() == 5 and not a.fini); h.global_position = a.depart(); await att(0.3); v("  réussi, avec sa relique", a.fini and c.secrets == ["noir"] and c.reliques.has("bougie")); await dehors(); v("  revenu à la porte", h.global_position.distance_to(s.portes.noir) < 6.0)
	# la chute
	h.global_position = s.portes.haut + Vector3(2.4, 0.6, 0); await att(0.4); v("un puits", m.interface.invite.contains("SAUTER")); s.agir(); a = await dedans_("haut"); if a == null: return
	if im: await att(0.6); await photo("sec_haut_depart")
	for tour in 2:
		h.global_position = a.centre() + Vector3(0, -3, -6); var t = 0.0; var photo_ = im and tour == 1; var debut = a.essais
		while t < 60.0 and not a.fini and (a.essais == debut):
			await get_tree().physics_frame; t += get_physics_process_delta_time(); var y = h.global_position.y - a.centre().y; var suite = a.anneaux.filter(func(x): return x.p.y < y)
			if tour == 0: h.global_position.x = a.centre().x + 45.0
			elif not suite.is_empty(): var e = (a.centre() + suite[0].p - h.global_position).slide(Vector3.UP); h.velocity = e.limit_length(1.0) * minf(e.length() * 3.0, 7.0) + Vector3.UP * h.velocity.y
			if photo_ and t > 6.0: photo_ = false; await photo("sec_haut")
		if tour == 0: v("  sans anneau, on recommence d'en haut", a.essais == debut + 1 and not a.fini and a.pris == 0)
		else: v("  à la vitesse d'un joueur, on attrape %d anneaux sur %d en %.0f s (il en faut %d)" % [a.pris, a.anneaux.size(), t, a.requis()], a.fini)
	await dehors(); v("  revenu au puits", c.secrets.size() == 2 and h.global_position.distance_to(s.portes.haut) < 6.0)
	# un, deux, trois
	h.global_position = s.portes.regard + Vector3(0, 0.6, 5.0); h.velocity = Vector3.ZERO; await att(1.0); v("il faut rester immobile", m.interface.invite.contains("NE BOUGE PLUS")); s.agir(); v("  avant, rien", not m.envers.occupe); await att(3.2); v("  puis on entre", m.interface.invite.contains("ENTRER")); s.agir(); a = await dedans_("regard"); if a == null: return
	await jusque(func(): return a._regarde, 10.0); if im: await att(0.6); await photo("sec_regard")
	await jusque(func(): return not a._regarde, 10.0); h.global_position = a.centre() + Vector3(0, 0.3, -30); a._ligne = 1; a.essais = 0; await jusque(func(): return a._regarde and a._depuis > 0.7, 10.0); h.global_position += Vector3(0, 0, -1.5); a._ligne = 1; await att(0.15); v("  vu en train de bouger : retour à la ligne", a.essais == 1 and absf(h.global_position.z - a.centre().z + 24.0) < 1.5)
	var t1 = 0.0
	while t1 < 90.0 and not a._pres_du_nez(h.global_position): await get_tree().physics_frame; var dt1 = get_physics_process_delta_time(); t1 += dt1; h.velocity = Vector3.ZERO; h.global_position += Vector3(0, 0, -6.0 * dt1) if not a._regarde and a._compte < 3 else Vector3.ZERO; h.global_position.x = a.centre().x + 9.6
	if im: var cam3 = Camera3D.new(); a.add_child(cam3); cam3.global_position = a.centre() + Vector3(5, 5, -92); cam3.look_at(a._tete.global_position + Vector3.UP * 7.5); cam3.make_current(); a._regarde = true; a._reste = 3.0; a._fige = h.global_position; await att(0.4); await photo("sec_regard_pres"); h.cam.make_current()
	v("  en s'arrêtant à temps, on arrive (%.0f s, vu %d fois)" % [t1, a.essais], a._pres_du_nez(h.global_position) and a.essais == 1); await att(0.1); v("  on lui ferme les yeux", a.agir() and a.fini); await dehors()
	v("les trois sont dans la sauvegarde", c.secrets.size() == 3 and c.etat_partie().secrets.size() == 3 and c.reliques.size() == 3)
func maitre():
	var x = c.maitres; v("cinq classes principales, FURRY, et personne d'oublié", Maitres.PRINCIPALES.size() == 5 and Maitres.ordre().size() == Specialites.LISTE.size() and Specialites.LISTE.keys().all(func(k): return Maitres.LISTE.has(Maitres.de(k))))
	v("chaque enchaînement a sa pose et son nom", Maitres.LISTE.keys().all(func(k): return Maitres.POSES.has("m_" + k) and x.has_method("_" + k)))
	x.fougue = 0.0; x._frein = 0.09; for k in 60: x.nourrir(0.012)
	v("on ne remplit pas la jauge d'une rafale (%.2f)" % x.fougue, x.fougue < 0.12); await att(2.0); for k in 60: x.nourrir(0.012)
	v("elle monte avec le temps (%.2f)" % x.fougue, x.fougue > 0.12 and x.fougue < 0.25); var f0 = x.fougue; c._parade_nette(); v("une parade nette la remplit bien plus", x.fougue > f0 + 0.12); v("trop tôt : rien ne part", not x.lancer() and x.actif == "")
	c.duo = ["policier", "magicien"]; c.niveaux_spe = [10, 10]; c.calculer_stats(true); m.repaires.process_mode = 4; x.fougue = 1.0; for q in get_tree().get_nodes_in_group("cibles"): if q.global_position.distance_to(h.global_position) < 40.0: q.queue_free()
	await att(0.3); v("personne à portée : la jauge reste pleine", not x.lancer() and x.fougue == 1.0); c.invincible = false; var g = m.menaces.apparaitre("sanglier", h.global_position + Vector3(0, 0, -5), 30); await att(0.5); g.pv_max = 1e6; g.pv = 1e6; c._invuln = 0.0; c.pv = c.pv_max; v("un policier emprunte celui du combattant", x.lancer() and x.actif == "combattant" and x.fougue == 0.0)
	await att(0.5); c.subir(200.0, Vector3.ZERO); v("intouchable pendant l'enchaînement", c.pv == c.pv_max); await att(3.0); v("il finit, debout, la main rendue (%d dégâts)" % (1e6 - g.pv), x.actif == "" and h._art == "" and h.salto.rotation.x == 0.0 and g.pv < 1e6 - 150.0 and not h.fige); var p0 = h.global_position; h.force_entree = Vector2(0, 1); await att(0.6); h.force_entree = Vector2.ZERO; v("il repart", h.global_position.distance_to(p0) > 1.5)
	x.fougue = 1.0; x.lancer(); await att(0.3); c._invuln = 0.0; c.pv = 1.0; c.invincible = false; c.subir(1e6, Vector3.ZERO, true); await att(0.1); v("tué en plein milieu : tout s'arrête", x.actif == "" and h.mort); c.mort.passer(); await att(0.6); v("et l'on se relève droit", not h.mort and h.salto.rotation.x == 0.0 and c.pv == c.pv_max)
	Touches.manette = true; v("à la manette : %s" % Touches.nom("maitre"), Touches.nom("maitre").contains("+")); Touches.manette = false
func rapide():
	var im = DisplayServer.get_name() != "headless"; Partie.rapide = true; var r = Rapide.new(); m.rapide = r; m.add_child(r); r.preparer(m); r.partir(); Arene.actives = true; v("sa propre sauvegarde", Partie.fichier() == "user://rapide.json")
	v("quinze minutes, douze boss", Rapide.TEMPS == 900.0 and Rapide.liste().size() == 12); v("le grappin est là", h.grappin.debloque()); v("pas d'histoire", m.trame.chapitre().is_empty() and m.trame.ligne().is_empty())
	c.niveaux_spe[0] = 1; c.niveaux_spe[1] = 1; c.xp = [0.0, 0.0]; c.gagner_xp(100.0); var x1 = c.xp[0] + (0 if c.niveaux_spe[0] == 1 else 140); await att(1.2); v("le temps file (%.1f)" % r.reste, r.reste < 899.5 and r.reste > 890.0); r.ouvrir(); await att(0.3); v("la liste", r.ecran.visible and m.ecran_ouvert() and r._grille.get_child_count() == 12)
	if im: await photo("rapide_liste")
	var t0 = r.reste; r._aller("roi_gobelin"); await att(0.2); v("droit au défi", m.defi.visible and m.defi.id == "roi_gobelin"); v("l'horloge attend dans un menu", absf(r.reste - t0) < 0.05); m.defi.combattre()
	await jusque(func(): return Arene.dedans != null and Arene.dedans.boss != null and not m.envers.occupe, 40.0); await att(0.5); var b = Arene.dedans.boss; var pv0 = b.pv_max; b.pv = pv0 * 0.5
	if im: await att(1.5); await photo("rapide_combat")
	r.reste = 0.05; await att(0.3); v("temps écoulé", r.reste < 0.0 and Rapide.k == 1.0); r.reste = -100.2; await att(0.2); v("+5 %% au bout de cent secondes, en plein combat (%.3f)" % (b.pv_max / pv0), absf(b.pv_max / pv0 - 1.05) < 0.002 and absf(b.pv / b.pv_max - 0.5) < 0.02 and Rapide.recu() > 1.04); v("Soleil et Nuit blanche intouchés", Rapide.pour("soleil") == 1.0 and Rapide.pour("nuit") == 1.0)
	if im: await photo("rapide_apres")
	c._invuln = 999.0; b._cri = 0.0; Arene.dedans._gagne(); await jusque(func(): return Arene.dedans == null and not m.envers.occupe, 40.0); v("battu : %s" % r.ligne(), r.battus() == 1 and r.ligne().contains("1 SUR 12")); var e = c.etat_partie(); v("gardé", e.rapide.reste < -90.0)
	for id in Rapide.liste(): c.boss_vaincus[id] = 1
	await att(0.3); v("tous battus, record %s" % Rapide.ecrit(Rapide.meilleur()), r.fini and Rapide.meilleur() > 0.0); Partie.rapide = false; r.queue_free(); m.rapide = null; await att(0.1); v("tout redevient normal", Rapide.k == 1.0 and Rapide.courant == null)
func olympia():
	var im = DisplayServer.get_name() != "headless"; c._invuln = 999.0; Arene.actives = true; for i in 2: c.niveaux_spe[i] = 20
	c.calculer_stats(); Arene.entrer(m, "olympia"); await jusque(func(): return Arene.dedans != null and not m.envers.occupe and not h.fige, 40.0); var a = Arene.dedans
	v("on est sur le parvis", a is Olympia and a.phase == "parvis" and h.global_position.y > a.centre().y - 1.0); await att(1.0)
	if im: await photo("oly_parvis"); await vue(a, Vector3(0, 7, 21), Vector3(0, 4, -10), "oly_statues")
	h.global_position = a.centre() + Vector3(0, 0.4, -20); await att(0.4); v("la porte propose le 9e : %s" % m.interface.invite, m.interface.invite.contains("DÉFIER LE 9E")); a.agir(); v("on choisit la difficulté", m.defi.visible and m.defi.id == "olympe_9"); await get_tree().process_frame
	if im: await photo("oly_defi")
	m.defi.difficulte = 1; m.defi.combattre(); await att(0.3); v("l'escalier se bâtit", a.phase == "montee" and a.marches.size() == 12)
	var pires = []
	for g in range(9, 0, -1):
		a.monter(g); var av = Vector3(0, 0, -24.0); var dt_ = 0.0; var mx = 0.0; var hx = 0.0
		for x in a.marches: mx = maxf(mx, (x.p - av).slide(Vector3.UP).length() - dt_ - x.t * 0.5 + (3.2 if x.genre == "glisse" else 0.0)); hx = maxf(hx, x.p.y - av.y); av = x.p; dt_ = x.t * 0.5
		pires.append("%d: %d marches, %.1f m, +%.1f" % [g, a.marches.size(), mx, hx]); if mx > 11.5 or hx > 2.6: v("montée %d faisable" % g, false)
	print("   ", pires); v("aucun saut hors de portée", true)
	a.monter(9); await att(0.3); if im: await vue(a, a._haut * 0.35 + Vector3(26, 22, 14), a._haut * 0.55, "oly_escalier")
	var t = 0.0; h.global_position = a.centre() + Vector3(0, 0.4, -20); var i = 0; var saut2 = false; var chutes = 0
	while t < 75.0 and a.phase == "montee":            # un robot qui court et saute, sans tricher
		await get_tree().physics_frame; t += 1.0 / 60.0; var l = h.global_position - a.centre()
		i = 0
		for k in a.marches.size(): if a._sur(a.marches[k], h.global_position): i = k + 1
		if h.au_sol: set_meta("i", i)
		i = get_meta("i", 0); var but = a.marches[i].n.position if i < a.marches.size() else a._haut
		var e = (but - l).slide(Vector3.UP); h.yaw_cam = atan2(-e.x, -e.z); h.force_entree = Vector2(0, 1) if e.length() > 0.7 else Vector2.ZERO
		var bord = true; if h.au_sol and i > 0: var q = a.marches[i - 1]; var r = l + e.normalized() * 0.7 - q.n.position; bord = absf(r.x) > q.t * 0.5 or absf(r.z) > q.t * 0.5
		elif h.au_sol: bord = l.z < -23.0
		if h.au_sol and bord and h.velocity.length() > 4.0: await tape("saut"); saut2 = false
		elif not h.au_sol and not saut2 and h.velocity.y < 0.5: saut2 = true; await tape("saut")
	h.force_entree = Vector2.ZERO; v("un robot grimpe jusqu'en haut en %.0f s" % t, a.phase == "haut")
	for g in ([9, 6, 1] if not im else [9, 8, 7, 6, 5, 4, 3, 2, 1]):
		if a.rang != g: a.monter(g)
		a.phase = "haut"; h.global_position = a.centre() + a._haut + Vector3(0, 0.4, 12); await att(0.5); v("%d : %s attend le bouton" % [g, a.boss.fiche.nom], a.boss.etat == "dort" and m.interface.invite.contains("COMMENCER")); a.agir(); await att(0.3); v("  il se bat", a.boss.etat == "combat")
		for coup in a.boss.fiche.coups.reduce(func(x, y): return x + y.filter(func(z): return not z in x), []):
			if im and coup in ["triple", "fente", "derriere", "saut", "lames"]: continue
			a.boss.suite.clear(); a.boss._cri = 0.0; h.global_position = a.centre() + a._haut + Vector3(0, 0.4, 12); a.boss.global_position = a.centre() + a._haut + Vector3(0, 0, -4); a.boss.lancer(coup); await att(1.4 if im else 0.9); if im: await vue(a, a._haut + Vector3(9, 8, 19), a._haut + Vector3(0, 1, 2), "oly_%d_%s" % [g, coup])
			await att(maxf(a.boss._ad / a.boss.tempo - 1.0, 0.1) if not im else 0.4)
		if im: a.boss._balayer_menaces(); a.boss._cri = 9.0; await vue(a, a.boss.global_position - a.centre() + a.boss._dir * (2.3 * a.boss._g + 1.0) + Vector3.UP * 1.5 * a.boss._g, a.boss.global_position - a.centre() + Vector3.UP * 1.15 * a.boss._g, "oly_%d" % g); if im: a.boss._elan_d = []; a.boss._haut = 0.0; a.boss.action = ""; a.boss._cri = 9.0; await att(2.2); await portrait_oly(a, g)
		var pv0 = a.boss.pv; a.boss.subir(9.9e6, Vector3.ZERO); v("  un coup énorme ne le tue pas (%.0f %%)" % (100.0 * (1.0 - a.boss.pv / pv0)), a.boss.pv > pv0 * 0.7)
	h.global_position = a.centre() + a._haut + Vector3(40, -12, 0); await att(0.3); v("tomber ramène au bord", absf(h.global_position.y - a.centre().y - a._haut.y) < 3.0)
	a.recommencer(); v("mort : on reste en haut", a.phase == "haut" and a.boss.etat == "dort"); a.agir(); await att(0.2); c.olympia = 2
	a.boss.pv = 1.0; a.boss._seau = 0.0; a.boss._absent = false; a.boss.subir(500.0, Vector3.ZERO); await att(0.2); v("vaincu, et on est premier", a.boss.mort and c.olympia == 1 and c.reliques.has("laurier")); await jusque(func(): return a.phase == "parvis" and not m.envers.occupe, 15.0); await att(0.4); v("retour au parvis, plus personne au-dessus", Olympia.suivant(c) == 0 and h.global_position.distance_to(a.depart()) < 4.0)
	h.global_position = a.depart(); await att(0.2); a.agir(); await jusque(func(): return Arene.dedans == null and not m.envers.occupe, 20.0); v("on redescend", Arene.dedans == null and Danger.sol(0, 32) > -50.0 and c.etat_partie().olympia == 1)
func tape(x): for p in [true, false]: var e = InputEventKey.new(); e.physical_keycode = Touches.de(x); e.pressed = p; Input.parse_input_event(e); await get_tree().physics_frame
func portrait_oly(a, g):
	var b = a.boss; var cam = Camera3D.new(); a.add_child(cam); cam.global_position = b.global_position + b._dir.rotated(Vector3.UP, 0.35) * (2.0 * b._g + 0.8) + Vector3.UP * 1.2 * b._g; cam.look_at(b.global_position + Vector3.UP * 1.1 * b._g); cam.make_current(); h.visible = false
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false): n.set_meta("vu", n.visible); n.visible = false
	await get_tree().process_frame; await get_tree().process_frame; await RenderingServer.frame_post_draw
	var im = get_viewport().get_texture().get_image(); var hh = int(im.get_height() * 0.9); var l = int(hh * 1.62); im = im.get_region(Rect2i((im.get_width() - l) / 2, int(im.get_height() * 0.05), l, hh)); im.resize(720, 444, Image.INTERPOLATE_LANCZOS); im.convert(Image.FORMAT_RGB8); im.save_jpg(ProjectSettings.globalize_path("res://assets/galerie/olympe_%d.jpg" % g), 0.88)
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false): n.visible = n.get_meta("vu", true)
	cam.queue_free(); h.visible = true; h.cam.make_current()
func vue(a, p, but, nom): var cam = Camera3D.new(); a.add_child(cam); cam.far = 3000.0; cam.position = p; cam.look_at(a.centre() + but); cam.make_current(); await get_tree().process_frame; await photo(nom); h.cam.make_current(); cam.queue_free()
func monde_vues():
	var s = m.surprises; c._invuln = 999.0; h.global_position = Vector3(0, m.gen.hauteur(0, 200) + 0.4, 200); h.yaw_cam = PI; await att(1.0); m.interface.visible = false
	var cam = Camera3D.new(); m.add_child(cam); cam.far = 4000.0; cam.fov = 60.0
	for id in s.arches:
		var p = s.arches[id]; print("arche ", id, " ", p, " eau ", GenMonde.NIVEAU_EAU); h.global_position = p + Vector3(3, 0.5, 0); await att(0.6); cam.make_current(); cam.global_position = p + Vector3(9, 6, 9); cam.look_at(p + Vector3.UP * 2.0); await att(0.3); await photo("sur_arche_" + id)
	var q = s.places[1]; h.global_position = q + Vector3(1.6, 0.5, 0); await att(0.6); cam.global_position = q + Vector3(-1.5, 2.2, 3.0); cam.look_at(q + Vector3.UP * 0.5); await att(0.3); await photo("sur_coffre")
	h.global_position = Vector3(0, m.gen.hauteur(0, 200) + 0.4, 200); await att(0.5); h.cam.make_current(); s.commencer("geant"); await att(12.0); var b = s._bete.global_position; cam.make_current(); cam.global_position = h.global_position + Vector3.UP * 14.0; cam.look_at(b + Vector3.UP * 15.0); await att(0.3); await photo("sur_geant"); print("bete ", b, " heros ", h.global_position, " vis ", s._bete.is_visible_in_tree(), s._bete.pantin.is_visible_in_tree(), " ech ", s._bete.pantin.global_basis.get_scale()); for x in s._bete.find_children("*", "MeshInstance3D", true, false).slice(0, 3): print("  ", x.name, " ", x.global_transform * x.get_aabb(), " fin ", x.visibility_range_end, " ", x.is_visible_in_tree(), " ", x.transparency)
func scenario():
	g = m.galerie; Qualite.o.difficulte = 1
	if OS.get_environment("PART").begins_with("formes"):
		c.invincible = true; var images = OS.get_environment("PART") == "formes_vues"; var qui = OS.get_environment("QUI") if OS.has_environment("QUI") else "titan"
		for fo in (OS.get_environment("FO") if OS.has_environment("FO") else "2,3,4,5").split(","):
			var f = int(fo); g.combattre({"id": qui, "niveau": 5, "phase": 0, "difficulte": 1, "forme": f}); await jusque(func(): return libre() and Arene.dedans != null, 60.0); var a = Arene.dedans; var b = a.boss; b._attente = 99.0
			h.global_position = a.centre() + Vector3(0, 0.4, 30); viser(a.centre()); await att(1.5); b._attente = 99.0
			if images:
				var cam = Camera3D.new(); a.add_child(cam); cam.fov = 55.0; cam.make_current(); m.interface.visible = false; b._cri = 0.0
				b.global_position = a.centre(); await att(0.6); cam.global_position = a.centre() + Vector3(20, 9, 62); cam.look_at(a.centre() + Vector3.UP * 15.0); await att(0.2); await photo(("" if qui == "titan" else "grosh_") + "forme_%d" % f)
				b.action = ""; b._dir = Vector3.BACK; b.pantin.rotation.y = 0.0; await att(1.4); cam.global_position = b.global_position + Vector3(-0.5, 0.5, 1.25 if f < 5 else 1.5) * b.fiche.taille[1]; cam.look_at(b.global_position + Vector3.UP * b.fiche.taille[1] * (0.58 if f < 5 else 0.66)); await att(0.1); m.interface.visible = false; await photo(("" if qui == "titan" else "grosh_") + "portrait_%d" % f)
				if b.get("_petit"): cam.global_position = b._petit.global_position + Vector3(-5, 5, 17); cam.look_at(b._petit.global_position + Vector3.UP * 4.0); await att(0.1); m.interface.visible = false; await photo("grosh_petit")
				cam.global_position = b.global_position + Vector3(0.12, 0.62, 0.95) * b.fiche.taille[1] * 1.15; cam.look_at(b.global_position + Vector3.UP * b.fiche.taille[1] * 0.68); await att(0.2); await photo(("" if qui == "titan" else "grosh_") + "forme_%d_pres" % f)
				if f > 1:
					b._commencer(Formes.LISTE[qui][f - 1].attaques.keys()[-1]); await att(1.9); cam.global_position = a.centre() + Vector3(0, 55, 50); cam.look_at(a.centre()); await att(0.1); await photo(("" if qui == "titan" else "grosh_") + "forme_%d_coup" % f)
				cam.queue_free(); m.interface.visible = true
			else:
				v("forme %d : %s, haut de %d m" % [f, b.fiche.nom, b.fiche.taille[1]], b.fiche.nom == Formes.LISTE[qui][f - 1].nom and b.forme == f and is_equal_approx(b._g, Formes.LISTE[qui][f - 1].geant)); v("  posé au sol, dans son arène", absf(b.global_position.y - a.centre().y) < 1.0)
				var x = Formes.LISTE[qui][f - 1].attaques.keys()[-1]; b.global_position = a.centre(); h.global_position = a.centre() + Vector3(0, 0.4, b._rayon() + 10.0); b._commencer(x)
				var vues = {}; var t = 0.0; var touche = 0; var points = []
				for i in 400: points.append(a.centre() + Vector3.FORWARD.rotated(Vector3.UP, i * 2.4) * lerpf(b._rayon() + 2.0, 40.0, sqrt(i / 400.0)))
				var par = {}
				while t < 5.0:
					await get_tree().process_frame; t += get_process_delta_time(); b._attente = 99.0; b.global_position = a.centre()
					for z in a.find_children("*", "", true, false):
						if z is Danger.Zone and not vues.has(z): vues[z] = 1; var cle = snappedf(t + z.delai, 0.5); par[cle] = par.get(cle, []) + [points.filter(func(p): return z.dessus(p - z.global_position, 0.0))]
				var pire = 0.0
				for k2 in par:
					var pris = {}
					for l in par[k2]: for p in l: pris[p] = 1
					pire = maxf(pire, pris.size() / 400.0)
				v("  %s : %d zones, au pire %d %% du sol d'un coup, il reste où aller" % [x, vues.size(), pire * 100], vues.size() >= 4 and pire > 0.02 and pire < 0.93)
				b.subir(b.pv_max * 0.6, Vector3.ZERO, b.milieu()); v("  il s'enrage à mi-vie", b.fureur); b.subir(1e7, Vector3.ZERO, b.milieu()); await att(3.2); v("  il tombe", not is_instance_valid(b) or b.mort)
				await jusque(func(): return Arene.dedans == null and libre(), 20.0); await att(0.3); g.fermer(); continue
			g.quitter_le_combat(); await jusque(func(): return g.ecran.visible); g.fermer()
		return
	if OS.get_environment("PART") == "reliques":
		v("dans la galerie, toutes les formes et toutes les reliques", Formes.ouvertes(c, "titan") == 5 and Reliques.a_soi(c).size() == Reliques.LISTE.size())
		for x in Reliques.LISTE:
			for r in 4: print("   ", x, " ", r, " : ", Reliques.texte(x, r))
		v("aucune phrase cassée", Reliques.LISTE.keys().all(func(x): return not Reliques.texte(x, 3).contains("%d") and not Reliques.texte(x, 3).contains("%%")))
		c.reliques = {}; c.relique = ""; c.calculer_stats(true); var vie = c.pv_max; Reliques.porter(c, "caillou"); v("le caillou : vie +15 %", absf(c.pv_max / vie - 1.15) < 0.01); c.reliques = {"caillou": 3}; Reliques.porter(c, "caillou"); v("  gagné en Cauchemar : +30 %", absf(c.pv_max / vie - 1.3) < 0.01)
		c.relique = ""; c.calculer_stats(true); var de = c.talents.encaisse(100.0); c.relique = "ecorce"; v("peau de montagne : on encaisse moins", c.talents.encaisse(100.0) < de * 0.8)
		c.relique = "volcan"; c.reliques = {}; g.combattre({"id": "titan", "niveau": 5, "phase": 0, "difficulte": 1, "forme": 1}); await jusque(func(): return libre() and Arene.dedans != null, 60.0); var b = Arene.dedans.boss; h.global_position = Arene.dedans.centre() + Vector3(0, 0.4, 14); await att(1.0); var p0 = b.pv; c._parade_nette(); v("cœur de volcan : la parade blesse (%d)" % (p0 - b.pv), b.pv < p0)
		c.relique = "plume"; h.au_sol = false; v("plume : plus fort en l'air", Reliques.mult_degats(c, b) > 1.3); h.au_sol = true; v("  pas au sol", Reliques.mult_degats(c, b) == 1.0)
		var e = g.ecran; e.choisir("titan"); e.reglage.forme = 5; v("la galerie envoie la forme", e._combat().forme == 5)
		return
	if OS.get_environment("PART") == "boss_vues":
		c.invincible = true
		for id in ["titan", "meduse"]:
			g.combattre({"id": id, "niveau": 5, "phase": 0, "difficulte": 1}); await jusque(func(): return libre() and Arene.dedans != null, 60.0); var a = Arene.dedans; h.global_position = a.centre() + Vector3(0, 0.4, 27); await att(1.5)
			for x in a.boss.fiche.attaques: a.boss._commencer(x); viser(a.boss.global_position); h.pitch_cam = 0.22; await att(1.25); await photo("b_%s_%s" % [id, x]); await att(1.6)
			g.quitter_le_combat(); await jusque(func(): return g.ecran.visible); g.fermer()
		return
	if OS.get_environment("PART") == "attaques":
		c.invincible = true
		for id in (["titan", "meduse"] if not OS.has_environment("QUI") else [OS.get_environment("QUI")]):
			g.combattre({"id": id, "niveau": 5, "phase": 0, "difficulte": 1, "forme": int(OS.get_environment("FO")) if OS.has_environment("FO") else 1}); await jusque(func(): return libre() and Arene.dedans != null, 60.0); var a = Arene.dedans; var b = a.boss
			h.global_position = a.centre() + Vector3(0, 0.4, 20); await att(1.5)
			for x in (b.fiche.attaques if not OS.has_environment("FO") else ["pillage", "cavalcade", "croix", "partage"]):
				b._attente = 99.0; b.action = ""; await att(2.5); h.global_position = b.global_position + (h.global_position - b.global_position).slide(Vector3.UP).normalized() * 14.0; h.global_position.y = a.sol(h.global_position.x, h.global_position.z) + 0.3; h.velocity = Vector3.ZERO
				var alertes = 0; var t = 0.0; var n0 = c.parades_nettes; c.pv = c.pv_max; var pris = [0]; b._attente = 99.0; b._commencer(x); c.invincible = false; c._invuln = 0.0
				while t < 5.0:
					await get_tree().process_frame; t += get_process_delta_time(); alertes = maxi(alertes, a.find_children("*", "", true, false).filter(func(n): return n is Danger.Zone or n is Danger.Tir).size() if alertes == 0 else 0); b._attente = 99.0
					if c.pv < c.pv_max: pris[0] = 1; c.pv = c.pv_max
				c.invincible = true; v("%s, %s : annoncé, et touche qui ne bouge pas" % [id, x], pris[0] == 1)
			v("%s encaisse" % id, b.pv == b.pv_max); b.subir(500.0, Vector3.ZERO, b.milieu()); v("  et perd de la vie", b.pv < b.pv_max)
			g.quitter_le_combat(); await jusque(func(): return g.ecran.visible); g.fermer()
		return
	if OS.get_environment("PART") == "vues":
		g.ouvrir(); await att(0.6); await photo("fun_galerie"); g.fermer(); var s = Serie.new(); s.preparer(g, false, 1); g.add_child(s); s.rang = 2; s.pris = {"force": 0.2}; s.proposer(); await att(0.5); await photo("fun_bonus"); s.visible = false; Serie.cours = null; s.queue_free(); Reseau.pause(false)
		m.fiche.ouvrir(); await att(0.5); await photo("fun_fiche"); return
	c.invincible = true; g.ouvrir(); g.lancer_serie(false); var s = Serie.cours; v("cinq boss différents, sans les secrets", s.ordre.size() == 5 and not s.ordre.any(func(x): return x in ["lune", "soleil", "nuit", "reveil"] or s.ordre.count(x) > 1)); print("  ", s.ordre)
	var vie = c.pv_max; var ordre = s.ordre.filter(func(x): return not x in ["ryu", "dragon"]); while ordre.size() < 5: ordre.append("yeti")
	s.ordre = ordre
	for i in 5:
		var ok = await jusque(func(): return libre() and Arene.dedans != null, 60.0); await att(0.3); var a = Arene.dedans
		v("combat %d : %s niveau %d" % [i + 1, ordre[i], a.boss.niveau if ok else -1], ok and a.boss.espece == ordre[i] and a.boss.niveau == s.niveau + i * 4)
		h.global_position += (a.centre() - h.global_position).slide(Vector3.UP).normalized() * 6.0; await att(1.5); c.pv = c.pv_max * 0.4; a.boss.pv = 0.0; a.boss.succomber()
		if i == 4: break
		v("  un bonus à choisir", await jusque(func(): return s.visible, 25.0) and s._choix.size() == 3 and m.ecran_ouvert() and c.pv < c.pv_max * 0.85)
		if i == 0: s._choix = ["vie"]; s.prendre("vie"); v("  plus de vie", c.pv_max > vie * 1.2)
		elif i == 1: s.prendre("force"); v("  plus fort", is_equal_approx(Serie.mult_degats(c), 1.2 if c.pv >= c.pv_max * 0.4 else 1.2))
		elif i == 2: s.prendre("souffle"); c.pv = 1.0; v("  deuxième souffle, une fois", Serie.releve(c) and not Serie.releve(c))
		else: get_viewport().gui_get_focus_owner(); await bouton(JOY_BUTTON_A); v("  à la manette aussi", not s.visible)
	v("finie : « %s »" % g.resultat, await jusque(func(): return g.ecran.visible, 25.0) and g.resultat.contains("LES 5 BOSS") and not Serie.en_cours()); v("les bonus s'en vont", is_equal_approx(c.pv_max, vie))
	v("record retenu", Partie.reglages.get("records", {}).has("serie")); g.niveau_classe(0, 12); v("et gardé", Partie.reglages.records.has("serie"))
	g.lancer_serie(true); s = Serie.cours; var o1 = s.ordre.duplicate(); s.ordre[0] = "yeti"; var s2 = Serie.new(); s2.preparer(g, true, 1); v("défi du jour : le même pour tous", o1 == s2.ordre); s2.free(); Serie.cours = s
	await jusque(func(): return libre() and Arene.dedans != null, 60.0); var a = Arene.dedans; h.global_position = a.centre() + Vector3(0, 0.5, 10); await att(0.5); c.invincible = false; c._tomber(); c.mort.passer()
	v("tomber l'arrête : « %s »" % g.resultat, await jusque(func(): return g.ecran.visible, 25.0) and not Serie.en_cours() and Arene.dedans == null); print("  ", g.resultat)
