extends "arenes.gd"
# film des nouveautés, 30 images par seconde (à lancer avec --image) : PART=fil|armes|reveil|soleil|eveil|entree|dos
var n := 0; var part := ""; var garde := 0.0; var st := 0.0; var tour := 0
func image():
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dos.path_join("fd_%s_%04d.jpg" % [part, n]), 0.92); n += 1
func film(s, b = null, coups := true):
	for i in int(s * 30):
		await get_tree().process_frame
		if b and is_instance_valid(b) and not b.mort: piloter(b, coups)
		await image()
func piloter(b, coups):
	var w = (b.global_position - h.global_position).slide(Vector3.UP); var d = w.length(); var but = atan2(-w.x, -w.z); h.yaw_cam = lerp_angle(h.yaw_cam, but, 0.16); h.pitch_cam = -0.1; c.vise_force = b.milieu(); garde -= 1.0 / 30.0; st -= 1.0 / 30.0
	var l = Alerte.menaces(h)
	if garde < -0.2 and not l.is_empty() and l[0][2] < 0.2: garde = 0.3; c.parer()
	if c.parade:
		if garde <= 0.0: c.parade = false
		return
	var so = Arene.dedans.sol_ if Arene.dedans else null; var ferme = so == null or so.sous(h.global_position + w.normalized() * 1.2 + Vector3.UP) != null
	if not ferme and h.is_on_floor(): h.velocity.x *= 0.2; h.velocity.z *= 0.2
	if d > c.arme().portee + 1.0 and ferme: h.velocity += w.normalized() * 2.2
	if not coups: return
	if st <= 0.0 and d < 9.0 and c.attente(c.cle_technique()) <= 0.0: st = 1.3; c.technique(); tour += 1; c.choisir(tour % 6); return
	if d < c.arme().portee + 1.0: c.frapper()
func equiper(id, av, niv := 26):
	c.maitrise.tout_debloque = true
	for cl in [id, av]: c.maitrise.sorts[Combat.cle_arme(cl)] = {"niv": 10, "xp": 0.0}
	c.duo = [id, av]; c.niveaux_spe = [niv, niv]; c.calculer_stats(true); c.recompiler(); c.pv = c.pv_max; h.changer_classe(id)
func scenario():
	part = OS.get_environment("PART") + OS.get_environment("PRISE") + ("_" + OS.get_environment("BOSS") if OS.has_environment("BOSS") else ""); monter(); c.invincible = true; seed(3)
	match OS.get_environment("PART"):
		"maitre":                              # CLASSE= ; PAS= une image sur combien (planche) ; les six coups de maître
			var id = OS.get_environment("CLASSE"); part = id; m.repaires.process_mode = 4; Monstre.aveugle = true; equiper(id, "combattant" if id != "combattant" else "samourai"); place(); await att(0.6); c.invincible = true
			for k in 4: m.menaces.apparaitre("sanglier", h.global_position + Vector3([0, -2.6, 2.8, 0.4][k], 0, [-6.0, -7.5, -7.0, -9.0][k]), 60)
			await att(0.8); var nm = 0; h.yaw_cam = 0.0; h.pitch_cam = -0.16; var pv0 = 0.0
			for x in get_tree().get_nodes_in_group("monstres"): if x.global_position.distance_to(h.global_position) < 20.0: x.pv_max = 9e5; x.pv = 9e5; nm += 1
			c.maitres.fougue = 1.0; await film(0.3); var la = h.global_position; var ok = c.maitres.lancer();
			for k in 90:
				await get_tree().process_frame
				var w = (c.maitres._point() - h.global_position).slide(Vector3.UP)
				await image()
			for x in get_tree().get_nodes_in_group("monstres"): if x.pv_max == 9e5: pv0 += 9e5 - x.pv
			print("  MAITRE %s lancé %s, %d cibles, %d dégâts, fini %s, à %.1f m du départ, au sol %s" % [id, ok, nm, pv0, c.maitres.actif == "", h.global_position.distance_to(la), h.au_sol])
		"grosh":                               # FO= la forme : elle se montre, puis fait ses deux derniers coups
			part = "grosh" + OS.get_environment("FO"); Arene.actives = true; m.repaires.process_mode = 4; Arene.entrer(m, "roi_gobelin", int(OS.get_environment("FO")), 1); await regler(null, func(): return Arene.dedans != null and not m.envers.occupe, 40.0)
			var a = Arene.dedans; var b = a.boss; equiper("magicien", "combattant"); c.invincible = true; h.global_position = a.centre() + Vector3(0, 0.4, b._rayon() + 17.0); await att(0.4); b._attente = 99.0
			var l = b.fiche.attaques.keys(); m.interface.visible = false
			for x in [l[-1]]:
				b._attente = 99.0; h.yaw_cam = 0.0; h.pitch_cam = 0.05; await film(1.4); b._commencer(x); b._attente = 99.0
				for k in int(b._ad * b._l * 30) + 20:
					await get_tree().process_frame; b._attente = 99.0; var w = (b.global_position - h.global_position).slide(Vector3.UP); h.yaw_cam = lerp_angle(h.yaw_cam, atan2(-w.x, -w.z), 0.1); h.pitch_cam = -0.12 ; await image()
		"fil":
			var t = m.trame; t.n = 2; await att(0.4)
			var q = t.cible(); var d = (q - h.global_position).slide(Vector3.UP).normalized(); h.yaw_cam = atan2(-d.x, -d.z); await att(1.0)
			for k in 260:
				await get_tree().process_frame
				var w = (q - h.global_position).slide(Vector3.UP); h.yaw_cam = lerp_angle(h.yaw_cam, atan2(-w.x, -w.z), 0.09); h.pitch_cam = -0.16; h.force_entree = Vector2(0, 1); await image()
		"armes":
			m.repaires.process_mode = 4; Monstre.aveugle = true
			for x in [["athlete", "combattant"], ["samourai", "combattant"]]:
				equiper(x[0], x[1]); place(); await att(0.6)
				for k in 5: var q = h.global_position + Vector3((k - 2) * 2.4, 0, -6.0 - (k % 2) * 2.0); m.menaces.apparaitre("sanglier", q, 30)
				await att(0.4); await film(0.4)
				for k in 4 if x[0] == "samourai" else 3:
					c.choisir(k % 6); c.repos.clear(); c.vise_force = h.global_position + Vector3(-sin(h.yaw_cam), 0.12, -cos(h.yaw_cam)) * 8.0
					for q in 10: c.frapper(); await film(0.1)
					c.repos.clear(); c.technique(); await film(1.4)
				for x2 in get_tree().get_nodes_in_group("monstres"): x2.queue_free()
		"reveil":
			equiper("samourai", "combattant", 24); var a = await entrer("reveil"); var b = await combattre(a); await att(0.6); await film(8.0, b)
			b.pv = b.pv_max * 0.51; b.subir(b.pv_max * 0.03, Vector3.ZERO, b.milieu()); await att(5.0); await film(9.0, b)
		"eveil":
			Partie.dev = true; h.global_position = Vector3(0, m.gen.hauteur(0, 32) + 1.0, 32); var e = Eveil.new(); m.add_child(e); e.jouer(m); var k = 0
			while is_instance_valid(e) and k < 1500:
				k += 1; await get_tree().process_frame
				if k > 50: m.envers._passer = m.envers._passer or (is_instance_valid(e) and e._touche and k % 40 == 0); await image()
			await film(1.0)
		"entree", "colbac":                    # BOSS : l'entrée filmée en entier, puis le combat
			var id = OS.get_environment("BOSS"); equiper("samourai", "combattant"); Arene.entrer(m, id); var k = 0
			while (Arene.dedans == null or m.envers.occupe or h.fige) and k < 1100:
				k += 1; await get_tree().process_frame
				if Arene.dedans and k > 10: await image()
			var a = Arene.dedans; var b = a.boss
			if b is BossGeant: await film(0.6); get_tree().quit(); return
			h.global_position = a.centre() + Vector3(0, 0.4, 24); await film(4.0, b); b.pv = b.pv_max * 0.6; await film(4.0, b); b.pv = b.pv_max * 0.3; await film(5.0, b)
		"dos":                                 # BOSS=ryu|dragon : le dernier tableau, sur le dos
			var id = OS.get_environment("BOSS"); equiper("samourai", "combattant"); var a = await entrer(id); var b = a.boss
			h.global_position = a.centre() + Vector3(0, 0.3, 8); await att(0.6); b._nouvelle("approche"); await regler(a, func(): return b.action == "pose", 40.0)
			h.global_position = a.centre() + Vector3(b.bord - 9.0, 0.4, 0); h.yaw_cam = -PI / 2; h.pitch_cam = -0.05; h.force_entree = Vector2(0, 1); b._dos_t = 9.0
			for k in 45: await get_tree().process_frame; await image()
			for k in 660:
				await get_tree().process_frame; c.pv = maxf(c.pv, c.pv_max * 0.4)
				if k == 300: b.pv = b.pv_max * 0.31; a.tableau(2)
				var pr = null; var mieux = 1e9
				for x in b.ecailles:
					if is_instance_valid(x) and not x.mort and x.global_position.distance_to(h.global_position) < mieux: mieux = x.global_position.distance_to(h.global_position); pr = x
				if pr: var w = pr.global_position - h.global_position; h.yaw_cam = lerp_angle(h.yaw_cam, atan2(-w.x, -w.z), 0.08); h.force_entree = Vector2(0, 1) if w.length() > 5.0 else Vector2.ZERO; c.vise_force = pr.global_position; if w.length() < 7.0: c.frapper()
				h.pitch_cam = -0.14; await image()
		"nuit":                                # les deux parties de la Nuit blanche
			equiper("samourai", "combattant", 24); var a = await entrer("reveil"); var b = await combattre(a)
			for x in [[1, ["failles", "piege"]], [2, ["tranche", "clin"]], [2, ["failles", "couronne"]]]:
				b.reprendre_a(x[0]); await att(2.6); h.global_position = a.centre() + Vector3(0, 0.3, 6); h.velocity = Vector3.ZERO; b.suite = x[1]; b.action = ""; b._attente = 0.2; await film(8.0, b)
		"soleil5":                             # l'Avenue, les toits, la Tour, le ciel à l'envers, minuit
			c.boss_vaincus.lune = 1; equiper("samourai", "combattant"); var a = await entrer("soleil"); var b = await combattre(a)
			for x in [[3, 8.0], [4, 6.0], [9, 9.0], [11, 5.0], [13, 6.0]]:
				b._elan_d = []; b._dissiper(); b.pv = b.pv_max * (1.0 - x[0] / 15.0) - 1.0; b._changer(x[0]); await att(2.4); b._attente = 0.2
				if x[0] == 9: await grimper(a, b, x[1]); continue
				h.global_position = a._refuge(h.global_position) if x[0] in [3, 4] else a.centre() + Vector3(0, 0.4, 8); h.velocity = Vector3.ZERO; await film(x[1], b)
		"lune":                                # il s'agite, puis il se pose
			equiper("samourai", "combattant"); var e = m.envers; c.boss_vaincus.clear(); e.entrer(); e.arriver(e.cab_depart); await att(0.2); e.rondes.actif = false; m.tournee.n = 5; m.tournee._donner(4); e.lune.progres = e.progres(); e.entrer_face(); await att(8.2)
			var b = e.rondes.boss.get("lune"); b._attente = 99.0; var o = b.maison
			for x in [["mains", 5.0], ["maree", 5.0], ["pose", 10.0]]:
				b.action = ""; var w = (b._pos - o).slide(Vector3.UP).normalized(); h.global_position = Danger.au_sol(o + w * (6.0 if x[0] != "pose" else 24.0)) + Vector3.UP * 0.2; b._pose_pv = b.pv; b._poses = 1; b._commencer(x[0], BossLune.DUREE[x[0]])
				for i in int(x[1] * 30):
					await get_tree().process_frame; w = (b._pos - h.global_position).slide(Vector3.UP).normalized(); h.yaw_cam = lerp_angle(h.yaw_cam, atan2(-w.x, -w.z), 0.1); h.pitch_cam = 0.16; b._attente = 99.0; c.vise_force = b.point_proche(h.global_position)
					if x[0] == "pose" and b._coince: c.frapper(); if h.global_position.distance_to(b.point_proche(h.global_position)) > 4.0: h.velocity += w * 1.4
					await image()
		"duel":                                # BOSS=ryu|dragon : sur le dos, les verrous, projeté, puis le duel de loin
			var id = OS.get_environment("BOSS"); equiper("magicien", "combattant"); var a = await entrer(id); var b = a.boss; h.global_position = a.centre() + Vector3(0, 0.3, 8); await att(0.4)
			var suis = func(q, k): h.yaw_cam = lerp_angle(h.yaw_cam, atan2(h.global_position.x - q.x, h.global_position.z - q.z), k); h.pitch_cam = lerpf(h.pitch_cam, 0.12, k)
			if id == "dragon":
				b._nouvelle("ronde"); b._saut_t = 0.4
				for i in 130: await get_tree().process_frame; suis.call(b._tete_p, 0.12); await image()
				b._saut_t = 99.0; b._nouvelle("bout")
			else: b._nouvelle("approche")
			await regler(a, func(): return b.action == "pose", 25.0); h.global_position = b.dos(9.0, 0.0, 1.0); await att(0.5); h.yaw_cam = atan2(-b._repere(b._c, 9.0).basis.z.x, -b._repere(b._c, 9.0).basis.z.z) + PI; b._dos_t = 99.0
			await regler(a, func(): return b.action == "vol", 8.0); await film(3.0); b.ecailles[0].subir(1e6, Vector3.ZERO); await film(0.7); b.ecailles[1].subir(1e6, Vector3.ZERO); await film(2.6); await regler(a, func(): return not b.en_l_air(), 5.0)
			b._ordre = ["ecaille", "ecaille", "flammes" if id == "ryu" else "failles"]
			for i in 330:
				await get_tree().process_frame; b.nu_t = 20.0; suis.call(b.point_proche(h.global_position), 0.14); c.vise_force = b.point_proche(h.global_position); c.mana = c.mana_max
				if c.charge >= 0.0: c.relacher()
				elif i % 16 == 0: c.choisir([0, 2, 4][(i / 16) % 3]); c.lancer()
				await image()
		"fausse":                              # la fausse victoire, l'image qui se déchire, et elle
			c.boss_vaincus["lune"] = 1; c.boss_vaincus["soleil"] = 1; equiper("magicien", "combattant"); Illusion.jouer(m); var k = 0
			while k < 1700 and not (Arene.dedans and Arene.dedans.etat == "combat"):
				k += 1; await get_tree().process_frame
				if Arene.dedans and not h.fige and not m.envers.occupe: h.global_position = Arene.dedans.centre() + Vector3(0, 0.4, 9)
				if k > 6: await image()
			await film(4.0, Arene.dedans.boss)
		"ultime":                              # MONDES=fin,futur… : elle, d'un monde à l'autre
			c.boss_vaincus["soleil"] = 1; m.trame.vus["nuit"] = true; equiper("samourai", "combattant"); var a = await entrer("nuit"); var b = await combattre(a); var i = 0; var duo = {"fin": ["debris", "regard"], "futur": ["rames", "grille"], "cretace": ["rex", "meteores"], "dessin": ["gomme", "crayons"], "pixels": ["blocs", "rangees"], "blanc": ["reflets", "derriere"]}
			var l = OS.get_environment("MONDES").split(",")
			a._montrer(l[0]); a._sous_les_pieds(); await att(1.0)
			for w in l:
				var np = MondeNuit.NOMS.find(w) + 1
				if i > 0: a._passage = false; a.aller(w); await film(0.4, b)
				b.pv = b.pv_max * (6.6 - np) / 6.0; b.nuit = np; b.tempo = b.ALLURES[np]; b._passage_t = 0.0; b.action = ""; b.suite = duo[w].duplicate(); b._attente = 0.5; a._passage = true; i += 1; await film(8.0, b)
		"matin":                               # elle tombe pour de bon, et le jour se lève
			c.boss_vaincus["soleil"] = 1; m.trame.vus["nuit"] = true; equiper("magicien", "combattant"); var a = await entrer("nuit"); await combattre(a); a.etat = "gagne"; a.boss.queue_free(); a._finir()
			for k in 1500:
				await get_tree().process_frame; await image()
				if m.en_bas and not h.fige and m.trame.jour and k > 900: break
			await film(4.0)
		"maison":                              # rentrer chez soi, dormir, et rêver du village
			var t = m.trame; c.boss_vaincus["soleil"] = 1; t.jour = true; equiper("magicien", "combattant"); await t.commencer_en_bas(); await att(4.0); var av = t._lit.global_basis.z
			h.global_position = t._lit_ou + av * 9.0 + Vector3.UP * 0.4; h.yaw_cam = atan2(av.x, av.z); h.pitch_cam = -0.1; await att(0.6)
			for k in 150: await get_tree().process_frame; h.force_entree = Vector2(0, 1) if h.global_position.distance_to(t._lit_ou) > 2.0 else Vector2.ZERO; await image()
			h.force_entree = Vector2.ZERO; await film(0.6); t.agir()
			for k in 700:
				await get_tree().process_frame; await image()
				if not m.en_bas and not h.fige: break
			await film(4.0)
		"chantier":
			equiper("samourai", "combattant"); var a = await entrer("colosse"); var b = a.boss; h.global_position = a.centre() + Vector3(0, 1.5, 22); await att(1.0); await film(5.0, b); b.pv = b.pv_max * 0.6; await film(6.0, b); b.pv = b.pv_max * 0.3; await film(5.0, b)
		"soleil":
			c.boss_vaincus.lune = 1; equiper("samourai", "combattant"); Arene.entrer(m, "soleil"); var k = 0
			while (Arene.dedans == null or m.envers.occupe or h.fige) and k < 1100:
				k += 1; await get_tree().process_frame
				if Arene.dedans and k > 10: await image()
			var a = Arene.dedans; var b = a.boss; h.global_position = a.centre() + Vector3(0, 0.4, 12); await film(6.0, b)
			for i in [1, 2, 3]: b.reprendre_a(i); await film(9.0, b)
	get_tree().quit()
func grimper(a, b, dur):                # de plaque en plaque, comme le contrôle « grimpe »
	var so = a.sol_.solides().filter(func(q): return q.n.global_position.y - a.centre().y > 2.0); so.sort_custom(func(x, y): return x.n.global_position.y < y.n.global_position.y)
	h.global_position = so[0].n.global_position + Vector3.UP * 0.4; h.velocity = Vector3.ZERO; a._course = 4.0; var but = null; var t0 = 0
	for k in int(dur * 60):
		await get_tree().physics_frame; var y = h.global_position.y
		if but == null or not but.solide() or (h.is_on_floor() and y > but.n.global_position.y - 0.4 and (but.n.global_position - h.global_position).slide(Vector3.UP).length() < 4.0) or k - t0 > 150:
			var l = a.sol_.solides().filter(func(q): return q.n.global_position.y > y + 0.9 and q.n.global_position.y < y + 4.2); l.sort_custom(func(p, q): return p.n.global_position.distance_to(h.global_position) < q.n.global_position.distance_to(h.global_position)); but = l[0] if l.size() else null; t0 = k
		if but:
			var e = (but.n.global_position - h.global_position).slide(Vector3.UP); var d = e.normalized() * minf(e.length() * 4.0, 11.0); h.velocity.x = d.x; h.velocity.z = d.z; if e.length() > 1.0: h.yaw_cam = lerp_angle(h.yaw_cam, atan2(-e.x, -e.z), 0.05)
			var ss = a.sol_.sous(h.global_position + d * 0.12 + Vector3.UP * 0.3); h.pitch_cam = 0.02
			if h.is_on_floor(): if ss == null or ss.n.global_position.y < y - 1.0: h._tampon = 0.1
			elif h.velocity.y < 2.0 and y < but.n.global_position.y + 0.5: h._tampon = 0.1
		if k % 2 == 0: await image()
