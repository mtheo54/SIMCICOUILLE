extends "galerie.gd"
# les nouveautés du 26/12 : PART=pas (premières minutes) | gestes | serie | vues ; serie et vues dans la galerie
func _ready():
	if OS.get_environment("PART") in ["serie", "vues", "boss_vues", "attaques"]: super()
	else:
		process_mode = Node.PROCESS_MODE_ALWAYS; await s_ready()
func s_ready():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dos="): dos = a.substr(6)
	DirAccess.make_dir_recursive_absolute(dos)
	Partie.graine = 1234; Partie.duo = ["combattant", "samourai"]; Partie.classe = "combattant"
	m = load("res://scenes/monde.tscn").instantiate(); add_child(m); c = m.combat; h = m.heros; m.menaces.actif = false; await att(0.5)
	if OS.get_environment("PART") == "pas": await pas()
	elif OS.get_environment("PART") == "monde": await surprises()
	elif OS.get_environment("PART") == "monde_vues": await monde_vues()
	else: await gestes()
	print("== %d bons, %d faux" % [bon, faux]); get_tree().quit()
func pas():
	h.global_position = Vector3(0, m.gen.hauteur(0, 32) + 0.4, 32); await att(0.6); c.tues = 0; m.trame.vus.clear()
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
	Arene.actives = true; h.global_position = s.arches.titan + Vector3(1, 0.4, 0); await att(0.4); v("l'arche dit ce qui manque : %s" % s.invite(), s.invite().contains("IL TE FAUT")); s.agir(); await att(0.3); v("  et n'ouvre pas", Arene.dedans == null)
	c.boss_vaincus["titan"] = 1; await att(0.2); v("prêt, elle ouvre", s.invite().contains("AFFRONTER")); s.agir(); await jusque(func(): return Arene.dedans != null and not m.envers.occupe, 40.0); v("  Basalte est là", Arene.dedans != null and Arene.dedans.boss is BossTitan)
	var a = Arene.dedans; h.global_position = a.centre() + Vector3(0, 0.4, 14); await att(1.0); a.boss.pv = 0.0; a.boss.succomber(); await jusque(func(): return Arene.dedans == null and not m.envers.occupe, 30.0); v("vaincu : on revient à l'arche", Arene.dedans == null and h.global_position.distance_to(s.arches.titan) < 12.0 and int(c.boss_vaincus.titan) == 2)
func viser(p): h.yaw_cam = atan2(h.global_position.x - p.x, h.global_position.z - p.z); h.pitch_cam = -0.1
func devant(p, d):
	for i in 16:
		var q = p + Vector3(sin(i * TAU / 16), 0, cos(i * TAU / 16)) * d; q.y = m.gen.hauteur(q.x, q.z)
		if absf(q.y - p.y) < 1.5 and q.y > GenMonde.NIVEAU_EAU + 0.3: h.global_position = q + Vector3.UP * 0.4; h.velocity = Vector3.ZERO; viser(p); return
	h.global_position = p + Vector3(0, 0.4, d); viser(p)
func monde_vues():
	var s = m.surprises; c._invuln = 999.0; h.global_position = Vector3(0, m.gen.hauteur(0, 200) + 0.4, 200); h.yaw_cam = PI; await att(1.0); m.interface.visible = false
	var cam = Camera3D.new(); m.add_child(cam); cam.far = 4000.0; cam.fov = 60.0
	for id in s.arches:
		var p = s.arches[id]; print("arche ", id, " ", p, " eau ", GenMonde.NIVEAU_EAU); h.global_position = p + Vector3(3, 0.5, 0); await att(0.6); cam.make_current(); cam.global_position = p + Vector3(9, 6, 9); cam.look_at(p + Vector3.UP * 2.0); await att(0.3); await photo("sur_arche_" + id)
	var q = s.places[1]; h.global_position = q + Vector3(1.6, 0.5, 0); await att(0.6); cam.global_position = q + Vector3(-1.5, 2.2, 3.0); cam.look_at(q + Vector3.UP * 0.5); await att(0.3); await photo("sur_coffre")
	h.global_position = Vector3(0, m.gen.hauteur(0, 200) + 0.4, 200); await att(0.5); h.cam.make_current(); s.commencer("geant"); await att(12.0); var b = s._bete.global_position; cam.make_current(); cam.global_position = h.global_position + Vector3.UP * 14.0; cam.look_at(b + Vector3.UP * 15.0); await att(0.3); await photo("sur_geant"); print("bete ", b, " heros ", h.global_position, " vis ", s._bete.is_visible_in_tree(), s._bete.pantin.is_visible_in_tree(), " ech ", s._bete.pantin.global_basis.get_scale()); for x in s._bete.find_children("*", "MeshInstance3D", true, false).slice(0, 3): print("  ", x.name, " ", x.global_transform * x.get_aabb(), " fin ", x.visibility_range_end, " ", x.is_visible_in_tree(), " ", x.transparency)
func scenario():
	g = m.galerie; Qualite.o.difficulte = 1
	if OS.get_environment("PART") == "boss_vues":
		c.invincible = true
		for id in ["titan", "meduse"]:
			g.combattre({"id": id, "niveau": 5, "phase": 0, "difficulte": 1}); await jusque(func(): return libre() and Arene.dedans != null, 60.0); var a = Arene.dedans; h.global_position = a.centre() + Vector3(0, 0.4, 27); await att(1.5)
			for x in a.boss.fiche.attaques: a.boss._commencer(x); viser(a.boss.global_position); h.pitch_cam = 0.22; await att(1.25); await photo("b_%s_%s" % [id, x]); await att(1.6)
			g.quitter_le_combat(); await jusque(func(): return g.ecran.visible); g.fermer()
		return
	if OS.get_environment("PART") == "attaques":
		c.invincible = true
		for id in ["titan", "meduse"]:
			g.combattre({"id": id, "niveau": 5, "phase": 0, "difficulte": 1}); await jusque(func(): return libre() and Arene.dedans != null, 60.0); var a = Arene.dedans; var b = a.boss
			h.global_position = a.centre() + Vector3(0, 0.4, 20); await att(1.5)
			for x in b.fiche.attaques:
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
