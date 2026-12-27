extends "base.gd"
# Les boss de duel dans leur arène : PART=reveil|soleil (combat complet), cadran (la quête secrète), *_vues (photos)
var bon := 0; var faux := 0
func v(t, k):
	if k: bon += 1; print("OK   ", t)
	else: faux += 1; print("FAUX ", t)
func monter(niv := 26):
	c.niveaux_spe = [niv, niv]; c.calculer_stats(); c.pv = c.pv_max; c.mana = c.mana_max
func entrer(id):
	Arene.entrer(m, id)
	for k in 200:
		await att(0.1); m.envers._passer = true
		if Arene.dedans and not m.envers.occupe and not h.fige: break
	return Arene.dedans
func combattre(a):
	h.global_position = a.centre() + Vector3(0, 0.3, minf(13.0, (a.depart() - a.centre()).z - 5.0)); await att(0.3)      # hors du cercle
	return a.boss
func scenario():
	var part = OS.get_environment("PART"); monter()
	print("  vie ", c.pv_max); match part:
		"reveil": await reveil()
		"nuit": await nuit()
		"nuit_b": await nuit_b()
		"audit": await audit()
		"lisible": await lisible()
		"nuit_vues": await nuit_vues()
		"ult_vues": await ult_vues()
		"ult_a": await ult_a()
		"ult_ips": await ult_ips()
		"ult_b": await ult_b()
		"ult_c": await ult_c()
		"jour": await jour()
		"police": await police()
		"neuve": await neuve()
		"jour_vues": await jour_vues()
		"fete_vues": await fete_vues()
		"soleil": await soleil()
		"soleil_b": await soleil_b()
		"duree": await duree()
		"tirs": await tirs()
		"verrous": await verrous()
		"sols": await sols()
		"marche_dos": await marche_dos()
		"ecaille": await ecaille()
		"chantier": await chantier()
		"chantier_vues": await chantier_vues()
		"cadran": await cadran()
		"tableaux": await tableaux()
		"avenue": await avenue()
		"grimpe": await grimpe()
		"geant": await geant()
		"theme": await theme()
		"theme_vues": await theme_vues()
		"seuil": await seuil()
		"eveil": await eveil()
		"eveil_vues": await eveil(true)
		"geant_b": await geant_b()
		"murs": await murs()
		"change": await change()
		"relief": await relief_()
		"geant_vues": await geant_vues()
		"entree": await entree()
		"mesure": await mesure()
		"classes": await classes()
		"plonge": await plonge()
		"cadran_vues": await cadran_vues()
		"reveil_vues": await reveil_vues(true)
		"reveil_vues2": await reveil_vues(false)
func calme(b): b._cri = 0.0; b.action = ""; b.suite.clear(); b._attente = 99.0; b._balayer_menaces()
func reveil():
	var t = m.trame; t.n = t._rang("reveil"); var avant = h.global_position
	var a = await entrer("reveil"); v("on entre au pied du Réveil", a is ArenaReveil and h.cam.current and a.etat == "attente")
	v("rien ne commence à l'entrée", a.boss.etat == "dort"); await att(0.3); v("on peut renoncer", m.interface.invite.contains("RENONCER"))
	var b = await combattre(a); v("le combat commence", a.etat == "combat" and b.etat == "combat" and h.face_boss)
	c.invincible = true; c.pv = c.pv_max
	for x in ["balancier", "aiguilles", "heures", "engrenages", "sonnerie"]:
		calme(b); await att(0.3); b._attente = 0.0; b.suite = [x]; var ann = false; var coups = [0]; var f = func(_n): pass
		var pv0 = c._invuln; var touche = 0; var t0 = 0.0
		h.global_position = a.centre() + Vector3(0, 0.1, 13)
		while t0 < 8.0 and (t0 < 0.5 or b.action != ""):
			await att(0.1); t0 += 0.1; c._invuln = 0.0 if touche == 0 else c._invuln
			if not Alerte.menaces(h).is_empty(): ann = true
			if c._sans_coup < 0.17: touche += 1
			b._attente = 9.0
		v("%s : annoncé, et touche qui ne bouge pas" % x, ann and touche > 0)
	calme(b); await att(0.5); c.invincible = false; c.pv = 5.0; h.subir(500.0, Vector3.ZERO, true); await att(4.4)
	v("tombé : on se relève à l'entrée, boss neuf", a.etat == "attente" and a.essais == 1 and c.pv == c.pv_max and a.boss.pv == a.boss.pv_max and not h.fige and h.global_position.distance_to(a.depart()) < 1.5)
	b = await combattre(a); c.invincible = true; calme(b); b.lancer("repos"); await att(1.2); var pv = b.pv; b.subir(100.0, Vector3.ZERO, b.milieu()); v("arrêté, il prend davantage", pv - b.pv > 150.0)
	b.subir(b.pv_max * 9.0, Vector3.ZERO, b.milieu()); v("une bombe ne le casse pas d'un coup", b.phase == 1 and b.pv > b.pv_max * 0.9); b._seau = 0.0; b.pv = b.pv_max * 0.668; b.subir(b.pv_max, Vector3.ZERO, b.milieu()); await att(0.3); v("sa barre vidée, le balancier casse", b.phase == 0); b.subir(1000.0, Vector3.ZERO); v("intouchable pendant la chute", absf(b.pv - b.pv_max * 2.0 / 3.0) < 1.0)
	for k in 90: if b.phase != 2: await att(0.1)
	v("la Nuit blanche se lève", b.phase == 2 and b.corps.visible and b.fiche.nom == "La Nuit blanche")
	calme(b); h.global_position = a.centre() + Vector3(0, 0.1, 4); await att(0.3); c.invincible = true
	b._vitesse = 0.0; b.global_position = a.centre(); var g0 = b.garde; var n0 = c.parades_nettes; b.lame(0, 0.5, 6.0, 1.0); await att(0.35); c._invuln = 0.0; c.parer(); await att(0.4); c.parade = false; v("un coup paré net entame sa garde", c.parades_nettes == n0 + 1 and b.garde == g0 + 1)
	b.garde = b.garde_max - 1; await att(1.0); b.global_position = a.centre(); h.global_position = a.centre() + Vector3(0, 0.1, 4); b.lame(0, 0.5, 6.0, 1.0); await att(0.35); c._invuln = 0.0; c.parer(); await att(0.4); c.parade = false; v("la dernière la brise", b.action == "repos")
	calme(b); b.reprendre_a(2); calme(b); b._passage_t = 0.0; b.pv = 1.0; b._seau = 0.0; b.subir(500.0, Vector3.ZERO, b.milieu()); await att(0.4); v("elle tombe", b.mort and c.boss_vaincus.has("reveil")); await att(4.5)
	var f = m.find_children("*", "EcranFin", true, false); f = f if not f.is_empty() else get_tree().root.find_children("*", "EcranFin", true, false)
	v("on choisit la fin (deux portes, pas trois)", not f.is_empty() and f[0]._portes.size() == 2)
	f[0].prendre(0); for k in 40: if is_instance_valid(f[0]): f[0]._avancer(); f[0]._avancer(); await get_tree().create_timer(0.12, true, false, true).timeout
	await att(2.5); v("histoire finie, retour au monde", t.finie() and t.fin == "eteindre" and Arene.dedans == null and not h.fige and h.global_position.distance_to(avant) < 3.0 and h.cam.current and not get_tree().paused)
func vers_nuit(a, b, n):                 # tout de suite à la partie n de la Nuit blanche, elle ne fait rien
	b.reprendre_a(n); calme(b); b._vitesse = 0.0; await att(3.2); calme(b); b._elan_d = []; b._attente = 99.0
func nuit():                            # la Nuit blanche, ses attaques à elle, à chaque partie (N=1-2-3-4)
	var t = m.trame; t.n = t._rang("reveil"); seed(int(env("GRAINE", "4"))); var a = await entrer("reveil"); var b = await combattre(a); c.invincible = true
	for n in env("N", "1-2").split("-"):
		n = int(n); await vers_nuit(a, b, n); v("partie %d : barre pleine, bon cadran" % n, b.nuit == n and a.num == n and absf(b.barres()[0] - 1.0) < 0.01 and b.barres()[1] == 3 and b.barres()[2] == 3 - n)
		var pl = a.sol_.solides().size(); print("  partie %d : %d morceaux, tempo %.2f" % [n, pl, b.tempo]); v("  de quoi tenir debout", pl >= [25, 25, 21][n])
		for x in {1: ["failles", "piege", "couronne"], 2: ["tranche", "clin", "failles", "minuit"]}[n]:
			calme(b); b._elan_d = []; if b._absent: b.reparaitre(a.centre())
			await att(0.3); h.global_position = a.centre() + Vector3(0, 0.2, 6); h.velocity = Vector3.ZERO; b._derniere = ""; b.suite = [x]; b._attente = 0.0; var ann = false; var touche = 0; var t0 = 0.0
			while t0 < 9.0 and (t0 < 0.4 or b.action == x):
				await att(0.1); t0 += 0.1; if not Alerte.menaces(h).is_empty(): ann = true
				if c._sans_coup < 0.17: touche += 1
				b._attente = 99.0; c.pv = c.pv_max; if touche == 0: c._invuln = 0.0
				if h.global_position.y < a.centre().y - 3.0: h.global_position = a.centre() + Vector3(0, 0.2, 5); h.velocity = Vector3.ZERO
			await att(0.8); v("  %s : annoncé, et touche qui ne bouge pas" % x, ann and touche > 0); v("  %s : elle est revenue" % x, not b._absent and b.corps.visible)
func nuit_b():                          # esquiver la blesse, le piège, tomber, mourir et reprendre, les coups à la mesure du héros
	var t = m.trame; t.n = t._rang("reveil"); seed(int(env("GRAINE", "4"))); var a = await entrer("reveil"); var b = await combattre(a); c.invincible = true; await vers_nuit(a, b, 1); c.invincible = false
	h.global_position = a.centre() + Vector3(0, 0.2, 8); h.velocity = Vector3.ZERO; await att(0.3); var p0 = b.pv; var e0 = b.esquives; c.pv = c.pv_max; c._invuln = 0.0
	b.cercle(h.global_position, 3.0, 1.0, 1.0); await att(1.0 / b.tempo - 0.1); h._dash_t = 0.18; h._dash_vit = Vector3(12, 0, 0); await att(0.4); v("un coup esquivé de justesse la blesse", b.esquives == e0 + 1 and b.pv < p0 and c.pv == c.pv_max)
	await att(1.0); p0 = b.pv; b.cercle(h.global_position + Vector3(9, 0, 0), 3.0, 1.0, 1.0); await att(1.4); v("un coup évité sans esquive ne lui fait rien", b.pv == p0)
	calme(b); b._elan_d = []; h.global_position = a.centre() + Vector3(0, 0.2, 8); h.velocity = Vector3.ZERO; b.global_position = a.centre() + Vector3(0, 0, -4); await att(0.3); c.invincible = true; b.lancer("piege"); p0 = b.pv; var k = 0
	while b._at < 1.27 and k < 200: k += 1; await get_tree().physics_frame
	h._dash_t = 0.18; h._dash_vit = Vector3(12, 0, 0); await att(0.6); v("esquivée au dernier moment, elle tombe dans sa faille", b.action == "repos" and b.pv < p0)
	calme(b); h.global_position = a.centre() + Vector3(0, 0.2, 8); h.velocity = Vector3.ZERO; b.global_position = a.centre() + Vector3(0, 0, -4); h._dash_t = 0.0; await att(1.0); b.lancer("piege"); await att(0.4); h.global_position.x += 7.0; await att(1.25); v("un simple pas de côté : elle ressort dans le dos", b.action == "piege" and b.global_position.distance_to(h.global_position) < 5.0); await att(0.8)
	calme(b); c.invincible = false; c.bouclier_pv = 0.0; c.pv = c.pv_max; c._invuln = 0.0; h._dash_t = 0.0; b.frapper(1.2, Vector3.BACK); print("  un grand coup laisse %d sur %d" % [c.pv, c.pv_max]); v("un grand coup fait mal, sans plus : c'est la première rencontre", c.pv > c.pv_max * 0.4 and c.pv < c.pv_max * 0.75)
	c.pv = c.pv_max; b._seau = 0.0; p0 = b.pv; b.subir(b.pv_max * 5.0, Vector3.ZERO, b.milieu()); v("une bombe n'enlève presque rien", b.pv < p0 and (p0 - b.pv) < b.pv_max * 0.02)
	c.pv = c.pv_max * 0.2; b._nuit(2); v("d'une partie à l'autre, on reprend son souffle", absf(c.pv / c.pv_max - 0.7) < 0.05)
	await vers_nuit(a, b, 2); c.invincible = false; c.pv = c.pv_max; c._invuln = 0.0; var ch = a.chutes; h.global_position = a.centre() + Vector3(70, -12, 0); h.velocity = Vector3.DOWN; await att(1.6); v("tomber coûte la moitié de la vie, et on revient", a.chutes == ch + 1 and absf(c.pv / c.pv_max - 0.5) < 0.12 and h.global_position.y > a.centre().y - 4.0); print("  vie ", c.pv / c.pv_max, " chutes ", a.chutes, " à ", h.global_position - a.centre())
	v("grappin prêté", a.grappin_prete()); c.pv = 5.0; c._invuln = 0.0; h.subir(5000.0, Vector3.ZERO, true); await att(4.6); b = a.boss; v("tombé : on se relève à l'entrée", a.etat == "attente" and h.global_position.distance_to(a.depart()) < 2.5 and h.au_sol); v("et l'on reprend à la même partie", b.nuit == 2 and b.phase == 2 and b.corps.visible and a.num == 2)
	h.global_position = a.centre() + Vector3(0, 0.3, -6); await att(0.5); b = a.boss; c.invincible = true; v("le combat reprend", a.etat == "combat" and b.etat == "combat")
	await vers_nuit(a, b, 2)
	var acts = {}; var ang = 0.0; var y = 0.0; b._vitesse = 8.0; b._attente = 0.3
	for j in 260: await att(0.1); acts[b.action] = 1; ang += 0.03; h.global_position = a.centre() + Vector3(sin(ang), 0, cos(ang)) * 9.0 + Vector3.UP * 0.2; h.velocity = Vector3.ZERO; y = maxf(y, absf(b._y - a.centre().y)); c.pv = c.pv_max; if absf(b._y - a.centre().y) >= 3.0 and not acts.has("haut"): acts["haut"] = [b.action, b._at, b._y - a.centre().y, b.nuit]; print("  trop haut ou trop bas : ", acts.haut)
	v("elle enchaîne sans se figer", acts.size() >= 6); v("elle reste sur le cadran", y < 3.0); print("  ", acts.keys())
func nuit_vues():
	seed(3); var a = await entrer("reveil"); var b = await combattre(a); c.invincible = true
	for x in [[1, "failles", 1.9], [1, "piege", 0.7], [2, "tranche", 1.0], [2, "clin", 0.62], [2, "failles", 1.6], [2, "", 0.3]]:
		await vers_nuit(a, b, x[0])
		if b._absent: b.reparaitre(a.centre())
		h.global_position = a.centre() + Vector3(1.5, 0.3, 7.0); h.velocity = Vector3.ZERO; b.global_position = a.centre() + Vector3(-1, 0, -5); h.yaw_cam = 0.0; h.pitch_cam = -0.02
		if x[1] != "": b.suite = [x[1]]; b._attente = 0.0
		await att(x[2]); await photo("nb_%d_%s" % [x[0], x[1]])
func reveil_vues(un):
	var a = await entrer("reveil"); await att(0.5); await photo("reveil_entree")
	var b = await combattre(a); c.invincible = true; c.pv = c.pv_max; await att(2.2)
	if un: for x in [["balancier", 1.0, "1"], ["balancier", 1.45, "2"], ["aiguilles", 2.8, "3"], ["heures", 1.9, "4"], ["engrenages", 1.8, "5"], ["sonnerie", 2.6, "6"], ["repos", 1.5, "7"]]:
		calme(b); await att(0.4); h.global_position = a.centre() + Vector3(1, 0.1, 15); h.velocity = Vector3.ZERO; h.yaw_cam = 0.0; h.pitch_cam = -0.08; b.suite = [x[0]]; b._attente = 0.0; await att(x[1]); await photo("reveil_" + x[2])
	calme(b); b.pv = b.pv_max * 0.501; b.subir(200.0, Vector3.ZERO, b.milieu()); await att(1.35); await photo("reveil_8"); await att(1.5); h.global_position = a.centre() + Vector3(1, 0.1, 9); await att(0.5); await photo("reveil_9"); await att(3.0)
	if not un: for x in [["fente", 0.55, "a"], ["triple", 0.75, "b"], ["triple", 1.95, "c"], ["saut", 0.6, "d"], ["saut", 1.25, "e"], ["lames", 0.95, "f"], ["couronne", 0.75, "g"], ["pluie", 1.6, "h"], ["cadran", 3.2, "i"]]:
		calme(b); b._elan_d = []; await att(0.3); h.global_position = a.centre() + Vector3(1.5, 0.1, 12); h.velocity = Vector3.ZERO; b.global_position = a.centre() + Vector3(0, 0, 4); h.yaw_cam = 0.0; h.pitch_cam = -0.05; b.suite = [x[0]]; b._attente = 0.0; await att(x[1]); await photo("reveil_" + x[2])

func ult(id := "nuit"):
	c.boss_vaincus["lune"] = 1; c.boss_vaincus["soleil"] = 1; m.trame.vus["nuit"] = true
	var a = await entrer(id); await att(0.3); return a
func vers_partie(a, b, n): a._passage = false; b.reprendre_a(n); calme(b); b._elan_d = []; await att(0.7); a._passage = false; b._passage_t = 0.0
func ult_a():                          # chaque coup neuf : annoncé, et il touche qui ne bouge pas. MONDES=fin,futur…
	var a = await ult(); var b = await combattre(a); v("le combat commence", a.etat == "combat" and b.etat == "combat" and a.ici.nom == "fin")
	var l = {"fin": ["regard", "debris", "envoi"], "futur": ["grille", "rames"], "cretace": ["rex", "pietine", "meteores", "planeurs"], "dessin": ["gomme", "crayons"], "pixels": ["blocs", "rangees"], "blanc": ["reflets"]}
	for n in OS.get_environment("MONDES").split(","):
		for x in l[n]:
			calme(b); a._passage = false; a._montrer(n); c.invincible = true; c.pv = c.pv_max; await att(0.5); calme(b); a._montrer(n); h.velocity = Vector3.ZERO; h.global_position = a.centre() + Vector3(0, 0.4, 9); a._sous_les_pieds(); await att(0.3); b.suite = [x]; b._attente = 0.0
			var t0 = 0.0; var ann = false; var touche = 0; var faux_ = 0
			while t0 < 6.0 and (t0 < 0.5 or b.action != "" or not get_tree().get_nodes_in_group("menace").is_empty()):
				await att(0.05); t0 += 0.05; c._invuln = 0.0 if touche == 0 else c._invuln; b._attente = 9.0
				if not Alerte.menaces(h).is_empty(): ann = true
				if c._sans_coup < 0.08: touche += 1
				if x == "envoi" and touche: a._passage = false
			v("%s, %s : annoncé, et touche qui ne bouge pas" % [n, x], ann and touche > 0)
func ult_ips():                        # images par seconde dans chaque monde, elle qui se bat (à lancer seul, en 1920x1080)
	var a = await ult(); var b = await combattre(a); c.invincible = true; Engine.max_fps = 0; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for n in MondeNuit.NOMS:
		b.nuit = 2; a._passage = false; a._montrer(n); a._sous_les_pieds(); await att(1.0); var i = 0; var pire = 0.0; var t0 = Time.get_ticks_usec(); var av = t0
		while Time.get_ticks_usec() - t0 < 5000000: await get_tree().process_frame; i += 1; var x = Time.get_ticks_usec(); pire = maxf(pire, (x - av) / 1000.0); av = x; a._passage = true; c.pv = c.pv_max
		print("  %s : %d images/s, la plus longue %.0f ms" % [n, i / 5.0, pire])
	m.trame.jour = true; a._passage = false; await a.sortir(); await m.trame.commencer_en_bas(); await att(3.0); var j = 0; var t1 = Time.get_ticks_usec()
	while Time.get_ticks_usec() - t1 < 5000000: await get_tree().process_frame; j += 1
	print("  la ville de jour, devant chez soi : %d images/s" % (j / 5.0))
func ult_b():                          # les reflets, l'envoi, la chute, la mort, les six parties, la fausse mort, la fin et le jour
	var a = await ult(); var b = await combattre(a); c.invincible = true; calme(b); await att(0.4)
	h.global_position = a.centre() + Vector3(0, 0.3, 8); h.velocity = Vector3.ZERO; c.pv = c.pv_max; c.invincible = false
	var n = Coups.Couloir.new(); n.d = Vector3(0, 0, 1); n.longueur = 20.0; n.large = 2.0; n.faux = true; b._mettre(n, a.centre(), 0.5, 1.0, func(_q): pass); await att(0.15); v("un reflet ne prévient pas", Alerte.menaces(h).is_empty()); await att(0.8); v("et ne touche personne", c.pv == c.pv_max)
	c.invincible = true; b.lancer("reflets"); await att(1.0); var vus = b._reflets.filter(func(r): return r[0].visible).size(); v("cinq reflets et elle", vus == 5 and b.corps.visible); calme(b); b._dissiper(); v("elles n'ont pas d'ombre", b._reflets[0][0].find_children("*", "MeshInstance3D", true, false).all(func(g): return g.cast_shadow == 0))
	c.invincible = false; a._passage = false; calme(b); h.global_position = a.centre() + Vector3(0, 0.3, 8); h.velocity = Vector3.ZERO; await att(0.4); c.pv = c.pv_max; c._invuln = 0.0; b.lancer("envoi"); var k = 0
	while a.ici.nom == "fin" and k < 40: k += 1; await att(0.05); c.pv = c.pv_max
	v("touché, on est jeté dans un autre monde", a.ici.nom != "fin" and h.global_position.y > a.centre().y - 5.0); print("  ", a.ici.nom, " ", h.velocity); calme(b); await att(1.6); v("et l'on y retombe sur ses pieds", h.global_position.y > a.centre().y - 6.0)
	a._passage = false; a._montrer("futur"); calme(b); c.pv = c.pv_max; c._invuln = 0.0; var ch = a.chutes; h.global_position = a.centre() + Vector3(52, -10, 0); h.velocity = Vector3.DOWN; await att(1.6); v("tomber coûte la moitié de la vie", a.chutes == ch + 1 and absf(c.pv / c.pv_max - 0.5) < 0.12); v("grappin prêté", a.grappin_prete())
	c.pv = c.pv_max; b._seau = 0.0; var p0 = b.pv; b._passage_t = 0.0; b.subir(b.pv_max * 5.0, Vector3.ZERO, b.milieu()); v("une bombe n'enlève presque rien", b.pv < p0 and (p0 - b.pv) < b.pv_max * 0.01)
	c.invincible = true
	for q in [[2, "futur"], [3, "cretace"], [4, "dessin"]]:
		b._seau = 0.0; b._passage_t = 0.0; b.pv = b.pv_max * (6.0 - q[0] + 1.0) / 6.0 + 40.0; a._passage = false; b.subir(400.0, Vector3.ZERO, b.milieu()); await att(0.6); v("partie %d : %s" % q, b.nuit == q[0] and a.ici.nom == q[1]); calme(b); b._passage_t = 0.0
	v("le monde du dessous n'y est pour rien", not m.trame.jour)
	c.invincible = false; c.pv = 5.0; c._invuln = 0.0; h.subir(5000.0, Vector3.ZERO, true); await att(4.6); b = a.boss; v("tombé : on reprend à la même partie", a.etat == "attente" and b.nuit == 4 and h.global_position.distance_to(a.depart()) < 3.0)
	c.invincible = true; h.global_position = a.centre() + Vector3(0, 0.4, 8); await att(0.6); b = a.boss; calme(b); b._seau = 0.0; b._passage_t = 0.0; b.pv = b.pv_max * 2.0 / 6.0 + 40.0; b.subir(400.0, Vector3.ZERO, b.milieu()); await att(1.2)
	v("elle tombe, on croit avoir gagné", b._fausse > 0.0 and not b.mort and b.corps._anim == "tapis" and a.etat == "combat"); p0 = b.pv; b.subir(900.0, Vector3.ZERO, b.milieu()); v("et rien ne la blesse à terre", b.pv == p0); await att(5.0)
	v("non : elle est derrière nous", b.nuit == 5 and b._fausse < 0.0 and b.corps.visible and not b._absent)
	calme(b); b._attente = 0.2; var mondes_ = {}
	for j in 340: await att(0.1); mondes_[a.ici.nom] = 1; c.pv = c.pv_max; h.velocity.x *= 0.5
	print("  mondes traversés en 34 s : ", mondes_.keys()); v("les mondes défilent", mondes_.size() >= 3)
	for j in 80: if b._absent: await att(0.1)      # disparue, rien ne la touche : on attend qu'elle revienne
	calme(b); a._passage = false; b._seau = 0.0; b._passage_t = 0.0; b.pv = b.pv_max / 6.0 + 40.0; b.subir(400.0, Vector3.ZERO, b.milieu()); await att(0.8); v("la page blanche", b.nuit == 6 and a.ici.nom == "blanc")
	calme(b); b._seau = 0.0; b._passage_t = 0.0; b.pv = 20.0; b.subir(400.0, Vector3.ZERO, b.milieu()); await att(0.5); v("elle ferme les yeux", b.mort and a.etat == "gagne")
	for j in 900:
		await att(0.1); m.envers._passer = true
		if m.trame.jour and not h.fige: break
	print("  jour ", m.trame.jour, " bas ", m.en_bas, " k ", m.envers.jour, " arène ", Arene.dedans, " figé ", h.fige, " occupé ", m.envers.occupe, " voile ", m.envers.voile.k)
	v("le jour se lève en bas", m.trame.jour and m.en_bas and m.envers.jour == 1.0 and Arene.dedans == null); v("on est debout au belvédère", h.au_sol and h.visible and h.cam.current)
	await att(8.0); v("elle reste secrète : ni journal, ni pourcentage", not JSON.stringify(m.interface.messages if "messages" in m.interface else "").contains("Nuit"))
func ult_c():                          # après Monsieur Soleil : la fête, puis l'image se déchire
	c.boss_vaincus["lune"] = 1; var cad = m.trame.cadran; for x in Cadran.HEURES: cad.trouvees[x] = true
	v("avant lui, pas de déchirure", not cad.dechire()); c.boss_vaincus["soleil"] = 1; v("après lui, une déchirure l'attend au cadran", cad.dechire()); h.global_position = cad.lieu + Vector3(0, 0.5, 2.4); await att(0.6); v("on nous le propose", cad.invite().contains("DERRIÈRE") and cad._faille != null)
	h.global_position = Vector3(0, m.gen.hauteur(0, 32) + 0.6, 32); await att(0.5); Illusion.jouer(m); await att(1.5); v("on croit avoir gagné, et l'on marche librement", Illusion.en_cours and not h.fige and Arene.dedans == null and not cad.dechire())
	var gel = false; var parle = false
	for j in 700:
		await att(0.1)
		if m.habitants.gens.values().any(func(g): return g.process_mode == Node.PROCESS_MODE_DISABLED): gel = true
		if m.envers.occupe: parle = true
		if parle: m.envers._passer = true
		if Arene.dedans and not m.envers.occupe and not h.fige: break
	v("tout le monde se fige", gel); v("l'image se déchire : la voilà", Arene.dedans is ArenaNuit and Arene.dedans.boss is BossNuit and Arene.dedans.boss.corps.visible); v("tout le monde bouge de nouveau, derrière", m.habitants.gens.values().all(func(g): return g.process_mode == Node.PROCESS_MODE_INHERIT) and not Illusion.en_cours)
	var a = Arene.dedans; await att(0.5); v("on peut renoncer", m.interface.invite.contains("RENONCER")); await a.sortir(); await att(0.5); v("et revenir par le cadran", not m.en_bas and cad.dechire() and not m.trame.jour); var img = m.find_children("*", "Dechirure", true, false); v("aucune image oubliée", img.is_empty())
func police():                         # l'excès de vitesse, la poursuite, les herses, le combat, le répit
	var e = m.envers; var im = DisplayServer.get_name() != "headless"; c._invuln = 999.0; await m.trame.commencer_en_bas(); await att(1.0); var po = e.police; e.rondes.actif = true; Monstre.aveugle = false; Arene.actives = false
	var dep = e.to_global(Vector3(0, Cite.sol(0, -70) + 0.4, -70)); h.global_position = dep; h.velocity = Vector3.ZERO; await att(0.6); h.yaw_cam = 0.0; h.skate.monter(); await att(0.2)
	h.skate.cap = PI; h.skate.vit = 40.0; var loin = 0.0; await att(0.3); var t = 0.0
	while po.alerte == 0 and t < 12.0:
		h.skate.vit = 34.0; await get_tree().physics_frame; t += 1.0 / 60.0
		if h.global_position.distance_to(dep) > 200.0: h.global_position = dep; h.skate.cap = PI
		if im and po.jauge > 0.6 and not has_meta("p1"): set_meta("p1", 1); await photo("police_jauge")
	v("la police arrive en %.1f s" % t, po.alerte == 1 and po.robots.size() == 3); print("   zone ", Cite.zone(e.to_local(h.global_position).x, e.to_local(h.global_position).z), " vit ", h.skate.vit, " jauge ", po.jauge)
	if po.alerte == 0: po.lancer(1)
	var pres = 0; var zones = 0; t = 0.0
	while t < 7.0:
		h.skate.vit = 24.0; loin = maxf(loin, h.velocity.length()); await get_tree().physics_frame; t += 1.0 / 60.0
		if t > 3.0: for r in po.robots: if is_instance_valid(r) and r.global_position.distance_to(h.global_position) < 22.0: pres += 1
		zones = maxi(zones, m.find_children("*", "Zone", true, false).size() + m.get_children().filter(func(x): return x is Danger.Zone).size())
		if im and t > 4.0 and not has_meta("p2"): set_meta("p2", 1); await photo("police_poursuite")
	v("ils tiennent l'allure (%d, à %.0f m/s)" % [pres, loin], pres > 200 and loin > 15.0); v("des herses devant (%d)" % zones, zones > 0)
	if h.skate.sur: h.skate.descendre()
	h.velocity = Vector3.ZERO; await att(2.5); if im: h.yaw_cam = PI; await att(1.0); await photo("police_combat")
	v("à pied, ils viennent se battre", po.robots.any(func(r): return is_instance_valid(r) and r.is_physics_processing())); v("personne sous le sol", po.robots.all(func(r): return not is_instance_valid(r) or r.global_position.y > Danger.sol(r.global_position.x, r.global_position.z) - 1.5))
	for r in po.robots.duplicate(): if is_instance_valid(r): r.subir(1e7, Vector3.ZERO)
	await att(0.4); v("tous battus : libre, et un répit", po.alerte == 0 and po.repit > 60.0 and po.battues == 1); po.lancer(3); await att(0.3); v("la troisième escouade", po.robots.size() == 6); c.pv = 0.0; await get_tree().physics_frame; await get_tree().physics_frame; v("arrêté, l'escouade s'en va", po.alerte == 0 and po.battues == 0); c.pv = c.pv_max
func neuve():                          # la ville qui s'agrandit : on la parcourt à pied d'un bout à l'autre
	var e = m.envers; var t = m.trame; var im = DisplayServer.get_name() != "headless"; c._invuln = 999.0; c.boss_vaincus["soleil"] = 1; t.jour = true; c.olympia = 6; await t.commencer_en_bas(); await att(1.0); e.rondes._vides["dragon"] = 1e9; e.agrandir(); await att(0.3)
	v("la ville neuve est là", e.neuve != null and e.neuve.etape == 5); v("trente lots pour dix étapes (%d)" % VilleNeuve.lots().size(), VilleNeuve.lots().size() >= 30)
	var pts = [Vector2(0, -1505), Vector2(0, -1560), Vector2(0, -1650), Vector2(57, -1656), Vector2(57, -1700), Vector2(57, -1815), Vector2(-57, -1815), Vector2(-57, -1860), Vector2(-57, -1978), Vector2(40, -1974), Vector2(40, -1996)]
	h.global_position = e.to_global(Vector3(0, Cite.sol(0, -1505) + 0.5, -1505)); h.velocity = Vector3.ZERO; await att(0.5); var ok = true; var ecart = 0.0
	for q in pts:
		var u = 0.0
		while u < 25.0:
			var l = e.to_local(h.global_position); var d = q - Vector2(l.x, l.z)
			if d.length() < 1.5: break
			h.yaw_cam = atan2(-d.x, -d.y); h.force_entree = Vector2(0, 1); await get_tree().physics_frame; u += 1.0 / 60.0; if h.au_sol: ecart = maxf(ecart, absf(l.y - Cite.sol_net(l.x, l.z)))
		if u >= 25.0: ok = false; print("   coincé vers ", q, " à ", e.to_local(h.global_position)); break
	h.force_entree = Vector2.ZERO; v("on la traverse à pied", ok); v("le sol calculé est le vrai (%.2f)" % ecart, ecart < 1.0); await att(0.5); v("au bord du Grand Puits", e.neuve.pres_du_puits())
	if im:
		h.yaw_cam = PI; await att(0.8); await photo("neuve_puits"); var ca = Camera3D.new(); m.add_child(ca); ca.far = 3000.0; ca.make_current(); var i = 0
		for x in [[Vector3(170, -130, -1500), Vector3(0, -240, -1800)], [Vector3(0, -196, -1500), Vector3(10, -225, -1700)], [Vector3(-60, -222, -1725), Vector3(40, -222, -1660)]]: ca.global_position = e.to_global(x[0]); ca.look_at(e.to_global(x[1])); await att(0.8); await photo("neuve_%d" % i); i += 1
		ca.queue_free(); h.cam.make_current()
	c.olympia = 5; e.agrandir(); await att(0.2); v("un combattant de plus, trois tours de plus", e.neuve.etape == 6)
func jour():                           # le jour levé : la ville au soleil, dormir chez soi pour remonter, se réveiller pour redescendre
	var t = m.trame; var e = m.envers; c.boss_vaincus["soleil"] = 1; t.jour = true; v("sauvé", t.etat().jour == true)
	await t.commencer_en_bas(); await att(1.0); print("  lit ", t._lit_ou, " héros ", h.global_position, " sol ", h.au_sol); v("on se réveille chez soi", m.en_bas and t._lit != null and h.global_position.distance_to(t._lit_ou) < 3.0 and h.au_sol and not h.fige); v("il fait jour", e.jour == 1.0 and m._soleil.light_energy > 2.0 and e.pluie() == 0.0)
	v("le lit est vide, la maison est là", not t._dormeur.visible and t._maison != null); v("plus une goutte", not e._chutes.pluie.emitting); await att(0.5); print("  ", t.invite()); v("on propose de dormir", t.invite().contains("DORMIR")); v("le fil mène au lit", t.cible() == t._lit_ou)
	v("chacun a un mot pour son premier matin", m.habitants.gens.keys().filter(func(x): return Paroles.GENS[x].has("zone")).all(func(x): return Paroles.MATIN.has(x)))
	h.global_position = e.cab_depart.cabine.to_global(Vector3(0, 0.3, 0.4)); await att(0.6); var pret = e.cab_depart.pret(); print("  ", m.interface.invite); e.agir(); await att(2.5); v("l'ascenseur ne monte plus", pret and m.en_bas and not e.occupe)
	h.global_position = t._lit_ou + Vector3(0, 0.3, 0.2); await att(0.5); t.agir(); await att(0.6)
	for j in 200:
		await att(0.1); e._passer = true
		if not m.en_bas and not h.fige: break
	await att(1.2); v("en rêve, le village", not m.en_bas and h.global_position.y > -50.0 and h.cam.current and t.reves == 1 and h.au_sol); v("sa lumière est revenue", absf(m._soleil.light_energy - e._soleil[2]) < 0.01)
	h.global_position = e.gare.cabine.to_global(Vector3(0, 0.3, 0.4)); await att(0.6); print("  ", m.interface.invite); v("l'ascenseur réveille", m.interface.invite.contains("RÉVEILLER")); e.agir()
	for j in 200:
		await att(0.1)
		if m.en_bas and not h.fige: break
	await att(0.8); print("  ", h.global_position, " ", t._lit_ou, " ", e.occupe, m.en_bas); v("on ouvre les yeux dans son lit", m.en_bas and h.global_position.distance_to(t._lit_ou) < 3.0 and not e.occupe)
	c.pretendants = 3; h.global_position = t._marche.global_position + Vector3(0, 0.6, 2.6); await att(0.8); if DisplayServer.get_name() != "headless": await photo("oly_marche")
	v("la plaque du bas : %s" % m.interface.invite, m.interface.invite.contains("LEVIER") and t._marche.destination() == "olympia" and h.au_sol); Arene.actives = true; t.agir(); await regler(null, func(): return Arene.dedans is Olympia and not e.occupe and not h.fige, 30.0)
	h.global_position = Arene.dedans.depart(); await att(0.4); Arene.dedans.agir(); await regler(null, func(): return Arene.dedans == null and not e.occupe, 30.0); await att(0.6); v("on redescend au même endroit, il fait toujours jour", m.en_bas and h.global_position.distance_to(t._marche.global_position) < 6.0 and e.jour == 1.0 and m._soleil.light_energy > 2.0)
	Reseau.actif = true; v("à plusieurs, les ascenseurs marchent comme avant", not e.chez_soi()); Reseau.actif = false

func jour_vues():
	var t = m.trame; var e = m.envers; c.boss_vaincus["soleil"] = 1; t.jour = true; await t.commencer_en_bas(); await att(4.5); await photo("jour_1"); h.yaw_cam = 0.4; h.pitch_cam = -0.1; await att(0.5); await photo("jour_2")
	h.global_position += t._lit.global_basis.z * 7.0; h.yaw_cam = 0.5; h.pitch_cam = -0.12; await att(0.8); await photo("jour_3")
	var k = 4; var ca = Camera3D.new(); m.add_child(ca); ca.far = 3200.0; ca.fov = 45.0; ca.make_current(); m.interface.visible = false; var i_ = 0
	for x in [[Vector3(10, 170, 9), Vector3(-60, -20, -611)], [Vector3(-380, 130, -251), Vector3(-40, -60, -891)], [Vector3(0, 260, -700), Vector3(0, -100, -1400)], [Vector3(260, 60, -500), Vector3(-200, -60, -900)]]: ca.global_position = e.to_global(x[0]); ca.look_at(e.to_global(x[1])); await att(0.8); await photo("jourv_%d" % i_); i_ += 1
	ca.queue_free(); h.cam.make_current(); m.interface.visible = true
	for p in [[Vector3(0, 0.6, 12), 0.0, 0.0], [Vector3(0, 0.6, -80), 0.3, -0.1], [Cite.BELVEDERE + Vector3(0, 0.5, 30), 0.0, 0.05], [Cite.BELVEDERE + Vector3(0, 0.5, 30), PI, 0.2]]:
		var q = p[0]; q.y = maxf(Cite.sol(q.x, q.z), q.y if k > 5 else -9999.0) + 0.5; h.global_position = e.to_global(q); h.velocity = Vector3.ZERO; h.yaw_cam = p[1]; h.pitch_cam = p[2]; Arene.actives = false; await att(1.6); await photo("jour_%d" % k); k += 1
	for z in [2, 5, 8, 11, 12]:
		var pl = e.cite.places.filter(func(x): return Cite.zone(x[0].x, x[0].z) == z)
		if pl.is_empty(): continue
		h.global_position = e.to_global(pl[0][0]) + Vector3.UP * 0.6; h.velocity = Vector3.ZERO; h.yaw_cam = 0.0; h.pitch_cam = -0.05; await att(1.8); await photo("jour_%d" % k); k += 1
func suivre_photos(nom, secs, pas):
	var t = 0.0; var i = 0
	while t < secs: await photo("%s_%02d" % [nom, i]); i += 1; await att(pas); t += pas
func fete_vues():                      # PLAN=fete (la fausse victoire et la déchirure) | matin (la fin et le lever du jour)
	c.boss_vaincus["lune"] = 1; c.boss_vaincus["soleil"] = 1; var pas = float(env("PAS", "1.5"))
	if env("PLAN", "fete") == "fete": Illusion.jouer(m); await suivre_photos("fete", float(env("SECS", "55")), pas); return
	m.trame.vus["nuit"] = true; var a = await entrer("nuit"); await combattre(a); a.etat = "gagne"; a.boss.queue_free(); a._finir(); await suivre_photos("matin", float(env("SECS", "55")), pas)

func ult_vues():                       # MONDE=fin|futur|… : chaque monde de la Nuit blanche ultime, puis ses coups
	c.boss_vaincus["soleil"] = 1; m.trame.vus["nuit"] = true
	var a = await entrer("nuit"); var b = await combattre(a); c.invincible = true
	for n in OS.get_environment("MONDE").split(","):
		calme(b); a._passage = false; a._montrer(n); a._sous_les_pieds(); await att(0.8); h.global_position = a.centre() + Vector3(1.5, 0.3, 13); a._sous_les_pieds(); h.velocity = Vector3.ZERO; h.yaw_cam = 0.0; h.pitch_cam = 0.02; b.global_position = a.centre() + Vector3(0, 0, 2); await att(0.9); await photo("ult_%s_a" % n)
		h.yaw_cam = 2.2; h.pitch_cam = 0.2; await att(0.4); await photo("ult_%s_b" % n); h.yaw_cam = 0.0; h.pitch_cam = -0.35; await att(0.4); await photo("ult_%s_c" % n)
		for x in OS.get_environment("COUPS").split(",", false):
			var q = x.split(":"); calme(b); await att(0.3); h.global_position = a.centre() + Vector3(1.5, 0.3, 13); a._sous_les_pieds(); h.velocity = Vector3.ZERO; h.yaw_cam = 0.0; h.pitch_cam = -0.14; b.suite = [q[0]]; b._attente = 0.0
			var t0 = 0.0
			for z in q.slice(1): await att(float(z) - t0); t0 = float(z); await photo("ult_%s_%s_%s" % [n, q[0], z.replace(".", "")])

func regler(a, quoi, t := 60.0):       # attend que « quoi » soit vrai
	var x = 0.0
	while x < t and not quoi.call(): await att(0.1); x += 0.1
	return quoi.call()
func theme():                          # BOSS=id[,id] : l'arène d'un boss du monde, de l'entrée à la victoire
	for id in OS.get_environment("BOSS").split(","):
		var a = await entrer(id); var b = a.boss; var ch0 = 0
		v("%s : son arène, il attend" % id, a is ArenaTheme and a.etat == "attente" and b.etat == "dort" and h.cam.current); await att(1.0); v("  il ne se réveille pas tout seul", b.etat == "dort")
		h.global_position = a.centre() + Vector3(0, 0.4, 24); await att(0.4); v("  le combat commence", a.etat == "combat" and b.etat == "combat"); c.invincible = false
		var acts = {}; var sub = 0.0; var ang = 0.0; var loin = 0.0
		for tab in 3:
			if tab > 0: b.pv = b.pv_max * (0.6 if tab == 1 else 0.3); if b.pv < b.pv_max * 0.5: b.fureur = true
			for k in 110:
				await att(0.1); acts[b.action] = 1; sub += maxf(c.pv_max - c.pv, 0.0); c.pv = c.pv_max; ang += 0.02; loin = maxf(loin, (b.global_position - a.centre()).slide(Vector3.UP).length())
				var q = a.centre() + Vector3(sin(ang), 0, cos(ang)) * 17.0; h.global_position = Vector3(q.x, a.sol(q.x, q.z) + 0.2, q.z); h.velocity = Vector3.ZERO
			v("  tableau %d" % tab, a.num == tab)
		v("  attaques variées, et il touche", (acts.size() >= 4 or b is BossHydre) and sub > 20.0); v("  il reste sur le sol", (loin < 45.0 or b.espece == "ver") and (b is BossChaine or b.global_position.y > a.centre().y - 9.0)); print("  ", id, " ", acts.keys(), " dégâts ", int(sub), " éloignement ", int(loin))
		c.invincible = true; b.pv = 1.0; b.subir(b.pv_max, Vector3.ZERO, b.milieu()); if not b.mort: b.succomber()
		for k in 160:
			await att(0.1); m.envers._passer = true
			if Arene.dedans == null and not m.envers.occupe: break
		v("  vaincu, retour au monde", c.boss_vaincus.has(id) and Arene.dedans == null and not h.fige and h.pesanteur == 1.0); await att(0.5)
func theme_vues():
	var id = OS.get_environment("BOSS"); Arene.entrer(m, id); await att(4.6); await photo("th_%s_e1" % id); m.envers._passer = true; await att(2.2); await photo("th_%s_e2" % id); m.envers._passer = true; await att(1.6); m.envers._passer = true; await att(1.5); await photo("th_%s_e3" % id)
	for k in 60:
		if not m.envers.occupe and not h.fige: break
		m.envers._passer = true; await att(0.1)
	var a = Arene.dedans; var b = a.boss; h.global_position = a.centre() + Vector3(0, 0.4, 24); c.invincible = true; await att(2.5); await photo("th_%s_0" % id)
	for i in [1, 2]: b.pv = b.pv_max * (0.6 if i == 1 else 0.3); await att(4.5); h.global_position = a.centre() + Vector3(0, 0.4, 25); h.velocity = Vector3.ZERO; h.yaw_cam = 0.0; h.pitch_cam = 0.02; await att(0.7); await photo("th_%s_%d" % [id, i])
func eveil(vues := false):              # le premier matin : nouvelle partie seulement, une seule fois, et on rend la main
	Partie.nouvelle = false; v("pas d'éveil en reprenant une partie", not Eveil.a_jouer(m)); Partie.nouvelle = true; Partie.dev = true; v("ni en mode développeur", not Eveil.a_jouer(m)); Partie.dev = false; v("mais pour une nouvelle partie", Eveil.a_jouer(m))
	Partie.dev = true; h.global_position = Vector3(0, m.gen.hauteur(0, 32) + 1.0, 32); var so = m._soleil.rotation; var e = Eveil.new(); m.add_child(e); e.jouer(m); await att(0.3)
	v("le héros est figé, tout est noir", h.fige and m.envers.occupe and not m.interface.visible and e._ouvert == 0.0)
	var t = 0.0; var ouvert = 0.0; var k = 0; var debout = false; var couche = false
	while is_instance_valid(e) and t < 60.0:
		await att(0.1); t += 0.1; if not is_instance_valid(e): break
		ouvert = maxf(ouvert, e._ouvert); if h.visible and h._anim == "couche": couche = true
		if vues and k < 26 and t > 8.0 + k * 1.1: await photo("ev_%02d" % k); k += 1
	v("les yeux s'ouvrent seuls si l'on ne touche à rien", ouvert > 1.0); v("il était couché, il se relève", couche and h._anim != "couche"); v("on reprend la main", not h.fige and not m.envers.occupe and m.interface.visible and h.cam.current and h.visible and not m.trame._occupe)
	v("le jour est normal", m._soleil.rotation.is_equal_approx(so)); v("il ne rejoue pas", m.trame.vus.has("eveil") and not Eveil.a_jouer(m)); print("  durée ", int(t), " s"); if vues: await att(0.5); await photo("ev_fin")
var IMAGES = OS.has_environment("IMAGE")
func seuil():                          # du repaire à l'arène, et retour en renonçant (ZONE=haut|bas)
	Arene.actives = true; var bas = env("ZONE", "haut") == "bas"; var r
	if bas: var e = m.envers; e.entrer(); e.arriver(e.cab_depart); await att(0.2); r = e.rondes
	else: r = m.repaires; m.menaces.actif = true
	for id in (["colosse", "dragon"] if bas else ["roi_gobelin", "ryu"]):
		var o = r.repaires[id] if bas else r.lieux[id]; c.pv = c.pv_max; c.invincible = true
		h.global_position = o + (Vector3(0, 0.6, 52.0) if bas else Vector3(-o.x, 0, -o.z).normalized() * 52.0 + Vector3.UP * 3.0); h.velocity = Vector3.ZERO; if not bas: h.global_position.y = m.gen.hauteur(h.global_position.x, h.global_position.z) + 0.5
		await att(1.8); var b = r.boss.get(id) if bas else r.vivants.get(id)
		v("%s dort dans son repaire" % id, b != null and b.etat == "dort" and Arene.dedans == null); if b == null: continue
		v("  à sa vraie taille" if id in ["ryu", "dragon"] else "  comme avant", (b is BossGeant) == (id in ["ryu", "dragon"])); if OS.has_environment("IMAGE"): h.yaw_cam = atan2(h.global_position.x - o.x, h.global_position.z - o.z); h.pitch_cam = 0.1; await att(0.6); await photo("se_" + id)
		h.global_position = o + (Vector3(0, 0.6, 20.0) if bas else Vector3(-o.x, 0, -o.z).normalized() * 20.0 + Vector3.UP * 2.0); if not bas: h.global_position.y = m.gen.hauteur(h.global_position.x, h.global_position.z) + 0.5
		m.missions.faites = {}; await att(0.7); v("  tout près, rien ne commence tout seul", Arene.dedans == null and not h.fige)
		if IMAGES: await photo("se_%s_non" % id)
		b.subir(50.0, Vector3.ZERO); await att(0.3); v("  ni en le frappant", Arene.dedans == null and b.etat == "dort" and b.pv == b.pv_max)
		var av = c.niveaux_spe.duplicate(); c.niveaux_spe = [1, 1]; await att(0.3); v("  trop faible, l'écran conseille un niveau", m.interface.invite.contains("DÉFIER") and m.interface.invite.contains("CONSEILLÉ") and Arene.conseil(m, id).contains("niveau")); print("     ", m.interface.invite)
		Arene.agir_seuil(m); await att(0.1); v("  l'écran du défi s'ouvre quand même", m.defi.visible and m.defi.id == id and Arene.dedans == null); m.defi.fermer(); v("  on peut refuser", not get_tree().paused and Arene.dedans == null)
		c.niveaux_spe = av; await att(0.5)
		if IMAGES: await photo("se_%s_oui" % id)
		v("  on accepte", Arene.agir_seuil(m)); m.defi.combattre()
		for k in 200:
			await att(0.1); m.envers._passer = true
			if Arene.dedans and not m.envers.occupe and not h.fige: break
		v("  nous voilà dans son arène", Arene.dedans != null and Arene.dedans.id == id); if Arene.dedans == null: continue
		await att(1.0); v("  dans le cercle, il attend", Arene.dedans.etat == "attente" and Arene.dedans.boss.etat == "dort"); v("  on peut renoncer", Arene.dedans.agir()); for k in 60: if Arene.dedans or m.envers.occupe: await att(0.1)
		var reel = Time.get_ticks_msec(); while Time.get_ticks_msec() - reel < 8000: await att(0.2)      # en temps réel : la mémoire du seuil se compte en vraies secondes
		v("  revenu chez lui, il ne nous reprend pas aussitôt", Arene.dedans == null and not h.fige and h.global_position.distance_to(o) < 40.0 and m.en_bas == bas)
func menacer(b, duree):                 # [annoncé, touché] pendant « duree »
	var ann = false; var touche = 0; var t = 0.0; c._sans_coup = 5.0
	while t < duree:
		await att(0.1); t += 0.1; ann = ann or not Alerte.menaces(h).is_empty(); touche += int(c._sans_coup < 0.25)
		if touche == 0: c._invuln = 0.0
	return [ann, touche > 0]
func geant():                          # BOSS=ryu|dragon : l'arène, le bouclier, chaque attaque
	var id = OS.get_environment("BOSS"); var a = await entrer(id); var b = a.boss
	v("on entre dans son arène, il attend", a is ArenaDragon and b is BossGeant and a.etat == "attente" and h.cam.current); v("plus d'un kilomètre", b.N * b.ECART > 1200.0)
	if id == "dragon": v("c'est la vraie ville, tout autour", m.envers.visible and m.envers.construit and a.env == m.envers.env and h.global_position.distance_to(m.envers.to_global(Cite.TOUR)) < 40.0)
	h.global_position = a.centre() + Vector3(0, 0.3, 8); await att(0.4); v("le combat commence", a.etat == "combat" and b.etat == "combat"); c.invincible = true
	var p0 = b.pv; b.subir(1000.0, Vector3.ZERO, b.dos(3.0)); v("son bouclier arrête presque tout", b.bouclier and p0 - b.pv < 30.0 * Cible.force)
	for x in (["souffle", "foudre", "croc", "dessous", "pics"] if id == "ryu" else ["rayon", "failles", "croc", "salve"]):
		h.global_position = a.centre() + Vector3(0, 0.3, 8); h.velocity = Vector3.ZERO; b._suite = 0; b._fatigue = 0.0; b._nouvelle(x); var r = await menacer(b, 5.0); print("  ", x, " ", r, " ", h.global_position - a.centre()); v("%s : annoncé, et touche qui ne bouge pas" % x, r[0] and r[1])
	b._eclater(); await att(0.2)
	for x in (["ecaille", "flammes", "pics"] if id == "ryu" else ["ecaille", "orbes", "failles"]):
		h.global_position = a.centre() + Vector3(0, 0.3, 8); h.velocity = Vector3.ZERO; b.nu_t = 20.0; b._nouvelle("duel"); b._ordre = [x, x]; b._duel_t = 0.0; var r = await menacer(b, 4.0); print("  ", x, r, b.action, b.bouclier, b.porte_h, (h.global_position - a.centre()).round()); v("duel, %s : annoncé, et touche" % x, r[0] and r[1])
func change():                         # le terrain qui change, image par image. BOSS=… TAB=1|2
	var id = env("BOSS", "kitsune"); var a = await entrer(id); var b = a.boss; c.invincible = true; h.global_position = a.centre() + Vector3(0, 0.4, 10); await att(0.6); h.pitch_cam = 0.12
	var n = int(env("TAB", "2")); a.tableau(n)
	for k in [0.3, 1.5, 2.0, 3.0, 4.0]: await att(k); await photo("chg_%s_%d_%s" % [id, n, str(k).replace(".", "_")])
func relief_():                        # la carte des toits autour de la Tour Zéro, par rapport au toit (une case : 40 m)
	var a = await entrer("dragon"); var r = Relief.new(); var t0 = Time.get_ticks_msec(); var hors: Array[RID] = []; hors.assign(a.boss._corps.map(func(x): return x.get_rid())); r.sonder(h.get_world_3d(), a.centre(), 51.0, 78.0, 32.0, hors); print("  sondé en %d ms" % (Time.get_ticks_msec() - t0))
	var x0 = int(env("X0", "-560")); var x1 = int(env("X1", "560")); var z0 = int(env("Z0", "-560")); var z1 = int(env("Z1", "560")); var pas = int(env("PAS", "40"))
	for quoi in 2:
		print("  ", ["toits", "plancher"][quoi])
		for z in range(z0, z1 + 1, pas):
			var l = "  %5d |" % z
			for x in range(x0, x1 + 1, pas): l += "%5d" % ((r.toits[(z / 10 + r.MOITIE) * r.N + x / 10 + r.MOITIE] if quoi == 0 else r.plancher(a.centre().x + x, a.centre().z + z, OS.has_environment("SERRE"))) - a.centre().y)
			print(l)
func murs():                           # BOSS=ryu|dragon : son corps entre-t-il dans un bâtiment, et le héros est-il bousculé pour rien ?
	seed(7); var id = env("BOSS", "dragon"); var a = await entrer(id); var b = a.boss; h.global_position = a.centre() + Vector3(0, 0.3, 8); await att(0.4); c.invincible = false
	var hors = b._corps.map(func(x): return x.get_rid()) + [h.get_rid()]; var esp = h.get_world_3d().direct_space_state; var tot = [0, 0, 0]; var pousse = 0; var ou = {}
	for x in OS.get_environment("QUOI").split(",") if OS.has_environment("QUOI") else (["ronde", "souffle", "foudre", "croc", "pics", "dessous", "duel", "duel", "vol", "approche"] if id == "ryu" else ["ronde", "rayon", "failles", "croc", "salve", "duel", "duel", "vol", "bout"]):
		var n = [0, 0, 0]; b._demande = false; b._ordre = []; b._fatigue = 0.0
		if x == "duel": b.bouclier = false; b.nu_t = 99.0; b._duel_pv = b.pv
		else: b.bouclier = true; b.nu_t = 0.0
		if x == "bout": await regler(a, func(): return b._js < 0 and b._passage.is_empty(), 20.0)
		b._nouvelle(x if x != "vol" else "ronde"); h.global_position = a.centre() + Vector3(0, 0.3, 4); h.velocity = Vector3.ZERO
		for k in int(float(env("SECS", "14")) * 10.0):
			for j in 6: await get_tree().physics_frame
			if x == "vol": b.action = "vol"; b.porte_h = true; b._u = 9.0; b._local = Vector3(0, b._rayon_en(9.0) + 0.1, 0); b._dos_t = 9.0
			if x == "duel": b.nu_t = 99.0; b._duel_t = 9.0
			c.pv = c.pv_max; n[0] += 1; var dedans = false
			for i in b._corps.size():
				if b._js >= 0 and absf(i * 0.5 - b._coupe) < 2.0: continue
				var q = PhysicsShapeQueryParameters3D.new(); q.shape = b._corps[i].get_child(0).shape; q.transform = b._corps[i].global_transform; q.collision_mask = 1; q.exclude = hors
				for r in esp.intersect_shape(q, 6):
					if a.is_ancestor_of(r.collider): n[2] += 1
					elif not dedans: dedans = true; n[1] += 1; var cl = "%s, en %s, anneau %d vers %s" % [x, b.action, i / 2, ((b._corps[i].global_position - a.centre()) / 10.0).round() * 10.0] + ("  %s %s touché en %s" % [r.collider.get_parent().get_script().get_global_name() if r.collider.get_parent().get_script() else "", r.collider.name, (esp.collide_shape(q, 1)[1] - a.centre()).round()] if OS.has_environment("BAVARD") else ""); ou[cl] = ou.get(cl, 0) + 1
		if x == "vol": b.porte_h = false
		print("  %-9s dans un bâtiment %3d fois sur %d ; dans l'arène %d ; à la fin %s" % [x, n[1], n[0], n[2], b.action]); for k in 3: tot[k] += n[k]
	print("  en tout %d / %d" % [tot[1], tot[0]]); var l = ou.keys(); l.sort_custom(func(p1, p2): return ou[p1] > ou[p2]); for k in l.slice(0, 12): print("     ", k, "  ", ou[k])
	v("son corps ne traverse aucun bâtiment", tot[1] <= tot[0] * 0.01)
func geant_b():                        # monter, briser les verrous, être projeté, le duel, tomber, les tableaux, la fin
	var id = OS.get_environment("BOSS"); var a = await entrer(id); var b = a.boss; h.global_position = a.centre() + Vector3(0, 0.3, 8); await att(0.4); c.invincible = true
	if id == "ryu":
		b._nouvelle("approche"); v("il vient longer le bord", await regler(a, func(): return b.action == "pose", 25.0)); var q = a.centre() + Vector3(b.bord + 4.0, 0, 0); v("son dos est à hauteur du bord", absf(b.hauteur_dos(q.x, q.z, q.y) - a.centre().y) < 1.6); print("  dos ", b.hauteur_dos(q.x, q.z, q.y) - a.centre().y)
		h.global_position = a.centre() + Vector3(b.bord - 3.0, 0.3, 0); h.yaw_cam = -PI / 2; h.force_entree = Vector2(0, 1); await att(1.1); h.force_entree = Vector2.ZERO; await att(0.4); v("on monte dessus en marchant", b.porte_h)
	else:
		b._nouvelle("ronde"); b._saut_t = 0.0; var loin = 0.0; var der = b._tete_p; var coupe = false
		for k in 900:
			if loin > 60.0 and coupe: break
			await get_tree().physics_frame; loin = maxf(loin, der.distance_to(b._tete_p)); der = b._tete_p; coupe = coupe or b._js >= 0
		v("il passe par une faille, d'un bout du ciel à l'autre", loin > 60.0 and coupe); print("  saut de %.0f m" % loin)
		await regler(a, func(): return b._js < 0, 14.0); b._saut_t = 99.0; b._sauts = 3; b._fatigue = 60.0; b._nouvelle("ronde"); v("au bout d'une minute, il est à bout", await regler(a, func(): return b.action == "pose", 25.0)); await att(0.6)
		h.global_position = a.centre() + b.cote * (b.bord - 2.0) + Vector3.UP * 0.3; await att(0.3); var pr = b.prise(h.global_position); print("  à %.0f m du bord" % h.global_position.distance_to(pr)); v("trop loin pour un saut", h.global_position.distance_to(pr) > 24.0)
		var w = pr - b.cote * 3.0 - Vector3(0, 3, 0) - h.pivot_cam.global_position; h.yaw_cam = atan2(-w.x, -w.z); h.pitch_cam = atan2(w.y, Vector2(w.x, w.z).length()); await att(0.25); print("  a portée ", h.grappin.a_portee, " ", h.grappin._viser().keys()); h.grappin.appuyer()
		if OS.has_environment("BAVARD"):
			for k in 24: await att(0.1); print("  ", h.grappin.etat, " ", (h.global_position - a.centre()).round(), " but ", (h.grappin._but - a.centre()).round(), " sol ", h.is_on_floor(), " cible ", h.grappin._cible, " ", b.action, " ", b._pres(h.global_position))
		v("le grappin nous porte sur son dos", await regler(a, func(): return b.porte_h, 4.0)); print("  porté ", b.porte_h, " ", h.grappin.etat)
	var u0 = b._u; await att(1.0); v("il nous porte sans glisser", b.porte_h and absf(b._u - u0) < 0.3)
	c.invincible = false; c._invuln = 0.0; c.pv = c.pv_max; b._dos_t = 99.0; await att(3.0); v("sa peau boit la vie", c.pv < c.pv_max * 0.985 and c.pv > c.pv_max * 0.8); print("  en 3 s ", 100.0 * (1.0 - c.pv / c.pv_max), " %"); c.invincible = true
	v("il s'envole avec nous", await regler(a, func(): return b.action == "vol", 8.0)); b._dos_t = 99.0; await att(5.0); v("toujours sur son dos, loin de l'île", b.porte_h and h.global_position.distance_to(a.centre()) > 90.0); print("  loin ", h.global_position.distance_to(a.centre()), " vitesse ", b._allure)
	for x in (["jets", "foudre"] if id == "ryu" else ["decharge", "salve"]):
		b._ordre = [x]; b._dos_t = 0.0; c._sans_coup = 5.0; var r = [false, false]
		for k in 45: await att(0.1); b._dos_t = 99.0; r[0] = r[0] or not Alerte.menaces(h).is_empty(); r[1] = r[1] or c._sans_coup < 0.2; c._invuln = 0.0 if not r[1] else c._invuln
		v("%s sur le dos : annoncé et touche" % x, r[0] and r[1])
	c.pv = c.pv_max * 0.5; b.ecailles[0].subir(1e6, Vector3.ZERO); v("un verrou brisé rend un peu de vie, le bouclier tient", b.bouclier and c.pv > c.pv_max * 0.6 and b.porte_h); await att(0.3)
	b.ecailles[1].subir(1e6, Vector3.ZERO); v("au second, le bouclier éclate et il nous projette", not b.bouclier and h.fige and b.en_l_air()); var haut = -9e9
	for k in 40: await att(0.1); haut = maxf(haut, h.global_position.y); if not b.en_l_air(): break
	await att(0.3); v("jusque sur l'île, debout", not h.fige and a.chutes == 0 and h.global_position.distance_to(a.centre()) < 30.0 and h.is_on_floor()); print("  monté à %.0f m" % (haut - a.centre().y))
	var p1 = b.pv; b.subir(100.0, Vector3.ZERO, b.dos(5.0)); v("nos coups portent", p1 - b.pv > 95.0); var ys = [9e9, -9e9]; var l = 0.0; var der2 = b._tete_p; var n = 0
	for k in 480:
		await get_tree().physics_frame; ys = [minf(ys[0], b._tete_p.y), maxf(ys[1], b._tete_p.y)]; if der2.distance_to(b._tete_p) < 20.0: l += der2.distance_to(b._tete_p); n += 1
		der2 = b._tete_p; b._duel_t = 9.0
	v("il file en zigzags de haut en bas", ys[1] - ys[0] > 70.0 and l / n * 60.0 > 140.0); print("  %.0f m de haut en bas, %.0f m/s" % [ys[1] - ys[0], l / n * 60.0])
	h.global_position = a.centre() + Vector3(0, 0.3, 4); h.velocity = Vector3.ZERO; b.nu_t = 20.0; b._duel_t = 99.0; b._ordre = []; c.parade = false; c._parade_repos = 0.0; var lance = false; b._lancer_ecaille(h.global_position, 0.0); var nn = c.parades_nettes; p1 = b.pv
	for k in 240:
		await get_tree().physics_frame; if b.nu_t < 19.0 and not lance: lance = true; b._lancer_ecaille(h.global_position, 0.0)
		var ti = get_tree().get_nodes_in_group("menace").filter(func(x): return x is Danger.Tir and x.part > 0.005)
		if ti.size() and c.parades_nettes == nn and not ti[0].presse(h).is_empty() and ti[0].presse(h)[1] < 0.12: c._invuln = 0.0; c.parer()
		if k % 20 == 0 and OS.has_environment("BAVARD"): print("  ", ti.size(), " ", (ti[0].global_position - h.global_position).round() if ti.size() else 0, " ", c.parade, " ", b.action, " ", (h.global_position - a.centre()).round())
	c.parade = false; await att(2.0); v("une écaille parée lui revient", c.parades_nettes > nn and p1 - b.pv > b.pv_max * 0.01); print("  nettes %d, %.2f %% de sa vie" % [c.parades_nettes - nn, 100.0 * (p1 - b.pv) / b.pv_max])
	b.nu_t = 0.1; v("puis le bouclier se referme", await regler(a, func(): return b.bouclier, 6.0))
	c.invincible = false; c._invuln = 0.0; c.pv = c.pv_max; b._nouvelle("ronde"); h.global_position = a.centre() + Vector3(0, -2, -(b.bord + 12.0)); await regler(a, func(): return a.chutes > 0, 8.0); print("  chute : vie %.2f, chutes %d, à %s, %s" % [c.pv / c.pv_max, a.chutes, (h.global_position - a.centre()).round(), b.action]); await att(0.1); v("tomber coûte la moitié de la vie", c.pv > c.pv_max * 0.45 and c.pv < c.pv_max * 0.56 and h.global_position.distance_to(a.centre()) < 40.0); c.invincible = true
	b.pv = b.pv_max * 0.6; await att(4.0); v("deux tiers : le sol se défait", a.num == 1 and a.sol_.solides().size() < a.sol_.l.size() and a.sol_.solides().size() > 4)
	b.pv = b.pv_max * 0.3; await att(5.0); print("  tableau %d, solides %d, états %s" % [a.num, a.sol_.solides().size(), a.sol_.l.map(func(q): return q.etat)]); v("un tiers : il en reste assez pour se battre", a.num == 2 and a.sol_.solides().size() >= 4)
	b.pv = 1.0; b._perdre(10.0); await att(0.3); v("vaincu", b.mort and c.boss_vaincus.has(id))
	for k in 160:
		await att(0.1); m.envers._passer = true
		if Arene.dedans == null and not m.envers.occupe: break
	v("retour au monde", Arene.dedans == null and not h.fige and h.cam.current and Alerte.etage == 0.0 and h.pesanteur == 1.0 and not m.envers.visible)
func chantier():                       # Kaitaï-09 dans la vraie ville
	var a = await entrer("colosse"); var b = a.boss; v("son chantier, en pleine ville", a is ArenaChantier and m.envers.visible and a.env == m.envers.env and h.global_position.distance_to(m.envers.to_global(Cite.CHANTIER)) < 34.0 and b.etat == "dort"); await att(0.8); v("on tient debout", h.is_on_floor())
	h.global_position = a.centre() + Vector3(0, 1.5, 22); await att(0.6); v("le combat commence", a.etat == "combat" and b.etat == "combat"); c.invincible = true
	b.pv = b.pv_max * 0.6; var x = [0.0, 0.0]; await regler(a, func(): return a._cheminees.any(func(q): return not q[1]), 6.0); v("aux deux tiers, une cheminée s'abat", a.num == 1); var men = false; c._sans_coup = 5.0
	for k in 60:
		var p = a._cheminees.filter(func(q): return not q[1])[0][0]; var z = get_tree().get_nodes_in_group("menace").filter(func(q): return q is Danger.Bande); if z.size() and z[0]._t < 1.6: h.global_position = z[0].global_position + z[0].d * 20.0; h.global_position.y = a.sol(h.global_position.x, h.global_position.z) + 0.3
		if z.size() and z[0]._t > 1.6 and b.etat == "combat": b.global_position = z[0].global_position + z[0].d * 26.0
		men = men or not Alerte.menaces(h).is_empty(); await att(0.05); c._invuln = 0.0 if c._sans_coup > 1.0 else c._invuln
	v("annoncée, et elle touche", men and c._sans_coup < 3.0); v("elle le blesse aussi, et le sonne", a.touche_lui == 1 and b.pv < b.pv_max * 0.57); print("  il lui reste %.1f %%, %s" % [100.0 * b.pv / b.pv_max, b.action])
	b.pv = b.pv_max * 0.3; await att(3.4); v("au dernier tiers, les conteneurs et la police", a.num == 2 and a._gyros.size() == 8 and a._restes.size() >= 2); c.invincible = false
	c.pv = 1.0; c._invuln = 0.0; c.subir(500.0, Vector3.ZERO); await att(4.8); v("tombé : on recommence à l'entrée, tout est relevé", a.essais == 1 and a.num == 0 and a._cheminees.all(func(q): return q[1]) and a.boss.pv > a.boss.pv_max * 0.99); c.invincible = true
	h.global_position = a.centre() + Vector3(0, 1.5, 22); await att(0.5); a.boss.pv = 1.0; a.boss.subir(500.0, Vector3.ZERO)
	for k in 160:
		await att(0.1); m.envers._passer = true
		if Arene.dedans == null and not m.envers.occupe: break
	v("vaincu, retour au monde", Arene.dedans == null and c.boss_vaincus.has("colosse") and not h.fige and h.cam.current and not m.envers.visible)
func chantier_vues():
	Arene.entrer(m, "colosse"); await att(4.5); await photo("ch_e0"); await att(3.2); await photo("ch_e1"); await att(3.0); await photo("ch_e2"); m.envers._passer = true
	for k in 100: await att(0.1); m.envers._passer = true; if Arene.dedans and not m.envers.occupe and not h.fige: break
	var a = Arene.dedans; var b = a.boss; c.invincible = true; await att(0.5); await photo("ch_0"); h.global_position = a.centre() + Vector3(0, 1.0, 20); await att(5.0); await photo("ch_1"); await att(3.0); await photo("ch_2")
	b.pv = b.pv_max * 0.6; await regler(a, func(): return a._cheminees.any(func(q): return not q[1]), 6.0); var p = a._cheminees.filter(func(q): return not q[1])[0][0]
	var w = p.global_position - h.global_position; h.yaw_cam = atan2(-w.x, -w.z); h.pitch_cam = 0.25; await att(1.4); await photo("ch_3"); await att(1.0); await photo("ch_4"); await att(3.0); await photo("ch_5")
	b.pv = b.pv_max * 0.3; h.pitch_cam = 0.12; await att(3.0); await photo("ch_6"); await att(1.8); await photo("ch_7")
func tirs():                           # chaque façon de tirer atteint-elle un dragon en plein duel ?
	var a = await entrer(env("BOSS", "ryu")); var b = a.boss; h.global_position = a.centre() + Vector3(0, 0.3, 8); await att(0.4); c.invincible = true; c.maitrise.tout_debloque = true; b._eclater(); await att(4.0)
	for id in env("QUI", "hors_la_loi-scientifique-pilote-survivaliste-samourai-athlete-magicien").split("-"):
		c.duo = [id, "magicien" if id == "magicien" else "combattant"]; c.niveaux_spe = [26, 26]; c.calculer_stats(true); c.recompiler(); b.nu_t = 24.0; b._ordre = []; var p0 = b.pv; var n = 0; var der = b.pv
		if id == "magicien": c.duo = ["magicien", "combattant"]; c.calculer_stats(true)
		await att(0.6); p0 = b.pv; der = b.pv; b._duel_pv = b.pv; var vu = b.point_proche(h.global_position); var va = Vector3.ZERO
		for k in 840:
			if k >= 420 and n > 1: break
			await get_tree().physics_frame; b.nu_t = 24.0; b._duel_t = 9.0; if h.fige: continue
			if b.pv < der: n += 1
			if k % 70 == 0 and OS.has_environment("BAVARD"): print("  %s bouclier %s, %s, nu %.1f, à %.0f m, héros %s, sort %d, charge %.1f, pv %.0f" % [id, b.bouclier, b.action, b.nu_t, h.global_position.distance_to(b.point_proche(h.global_position)), (h.global_position - a.centre()).round(), n, c.charge, b.pv])
			der = b.pv; var v0 = b.point_proche(h.global_position); va = va.lerp(((v0 - vu) * 60.0).limit_length(200.0), 0.2); vu = v0; v0 += va * h.global_position.distance_to(v0) / 260.0; var w = v0 - h.global_position; h.yaw_cam = atan2(-w.x, -w.z); c.vise_force = v0
			if id == "magicien":
				if c.charge >= 0.0: c.relacher()
				elif k % 40 == 0: c.mana = c.mana_max; c.choisir(0); c.lancer()
			elif c.charge < 0.0: c.frapper()
		await att(0.8); print("  %s (%s) : %d coups, %.0f par seconde" % [id, c.arme().genre, n, (p0 - b.pv) / 7.0]); v("%s atteint le dragon" % id, p0 - b.pv > 50.0)
func verrous():                        # sur son dos, en plein vol : chaque sort atteint-il le verrou visé ? BOSS SUR MOI
	var a = await entrer(env("BOSS", "ryu")); var b = a.boss; h.global_position = a.centre() + Vector3(0, 0.3, 8); await att(0.4); c.invincible = true; c.maitrise.tout_debloque = true; c.mana_illimitee = true; c.sans_repos = true
	c.duo = ["magicien", "combattant"]; c.niveaux_spe = [26, 26]; c.calculer_stats(true); b.bord = b.bord if b.get("bord") else 0.0
	if b.espece == "ryu": b._nouvelle("approche")
	else: b._saut_t = 99.0; b._sauts = 3; b._fatigue = 60.0; b._nouvelle("ronde")
	await regler(a, func(): return b.action == "pose", 25.0); await att(0.5)
	var u = (b.ecailles[0]._u + b.ecailles[1]._u) * 0.5 if b.ecailles[0].get("_u") != null else -1.0
	var pr = b.prise(h.global_position) if b.espece != "ryu" else a.centre() + Vector3(b.bord + 4.0, 0, 0); pr.y = b.hauteur_dos(pr.x, pr.z, pr.y) + 0.3; h.global_position = pr; h.velocity = Vector3.ZERO; await att(0.6)
	v("sur son dos", b.porte_h); v("il s'envole", await regler(a, func(): return b.action == "vol", 12.0)); b._dos_t = 999.0; await att(2.0)
	var l = R.toutes().map(func(x): return x.nom); var pas = int(env("SUR", "1")); var moi = int(env("MOI", "0")); var rates = []
	if env("SEUL", "") != "": l = env("SEUL", "").replace("_", " ").split(","); pas = 1; moi = 0
	for i in l.size():
		if i % pas != moi: continue
		c.grilles[0] = R.grille_de(l[i]); c.recompiler(); c.choisir(0); var r = [0.0, 0.0]
		if not String(R.compiler(c.grilles[0]).nom) == String(l[i]): print("  ? ", l[i])
		for k in 2:
			var e = b.ecailles[k]; e.pv_max = 1e7; e.pv = 1e7; c._interrompre(); c._etourdi = 0.0; c.bloque = 0.0; c.surcharge = 0.0; c.epuise = 0.0; var parti = false; var t = 0.0; var fin = 0.0
			var pres = String(c.recette().forme) == "nova" or String(l[i]) in ["Marée haute", "Cristaux", "Pulsion du vide", "Phénix", "Meute", "Mur de flammes", "Avalanche"]; b.pv = b.pv_max; b._u = e.u - (0.13 if pres else float(env("LOIN", "0.6"))); h.global_position = b.dos(b._u, e.a, 0.25); h.velocity = Vector3.ZERO; b.porte_h = true; b._local = b._repere(b._ligne(b._u), b._u).affine_inverse() * h.global_position; h.sans_lissage(); await att(0.3)
			while t < 9.0 and (not parti or fin < 5.5):
				await get_tree().physics_frame; t += 1.0 / 60.0; b._dos_t = 999.0; b._ordre = []; c.surcharge = 0.0; c.usure.clear()
				if OS.has_environment("BAVARD") and int(t * 60) % 12 == 0: print("    ", snappedf(t, 0.1), " u ", snappedf(b._u, 0.01), " local ", b._local.round(), " verrou ", snappedf(e.milieu().distance_to(h.global_position), 0.1), " v ", h.velocity.round(), " sol ", h.is_on_floor(), " ", c.incante > 0.0, " pv ", 1e7 - e.pv, " js ", b._js)
				if not b.porte_h: rates.append("tombé"); print("  tombé ", b.action, " ", snappedf(t, 0.1), " à ", snappedf(b.point_proche(h.global_position).distance_to(h.global_position), 0.1), " v ", h.velocity.round(), " fin ", snappedf(fin, 0.1)); await regler(a, func(): return b.porte_h, 0.5); break
				var w = e.milieu() - h.global_position; h.yaw_cam = atan2(-w.x, -w.z); c.vise_force = e.milieu(); c.visee()
				if not parti: c.lancer(); parti = c.incante > 0.0
				if parti: fin += 1.0 / 60.0
				if fin > 1.0 and e.pv < 1e7 - 1.0 and fin > 4.0: break
			r[k] = 1e7 - e.pv; e.pv = 1e7
			await att(0.8)
		var bon_ = r[0] > 1.0 and r[1] > 1.0; print("  %-26s %7.0f %7.0f %s" % [l[i], r[0], r[1], "" if bon_ else "   <<<"]); if not bon_ and not String(l[i]) in ["Faille", "Bouclier de givre", "Arrêt du temps"]: rates.append(l[i])
	v("tous les sorts atteignent les deux verrous %s" % str(rates), rates.is_empty())
func ecaille():                        # une écaille lancée : elle suit, lentement, sans marque au sol ; on la pare, on l'esquive
	var a = await entrer(env("BOSS", "ryu")); var b = a.boss; h.global_position = a.centre() + Vector3(0, 0.3, 6); await att(0.4); c.invincible = false; b._eclater(); await att(3.0)
	var lancer = func(): b._attente = 99.0; b._ordre = []; b._duel_t = 0.0; b.nu_t = 60.0; b._balayer_menaces() if b.has_method("_balayer_menaces") else null; c.pv = c.pv_max; c._invuln = 0.0; b._lancer_ecaille(h.global_position, 0.0); return true
	await lancer.call(); await att(0.1); var x = get_tree().get_nodes_in_group("menace").filter(func(n): return n is Danger.Tir and n.lien and not n.is_queued_for_deletion()).back(); v("une écaille part", x != null)
	v("aucune marque au sol", get_tree().get_nodes_in_group("menace").filter(func(n): return n is Danger.Zone and n.global_position.distance_to(h.global_position) < 6.0).is_empty()); var t = 0.0; var vmax = 0.0; var der = x.global_position; var prev = h.global_position
	while is_instance_valid(x) and x.is_in_group("menace") and t < 9.0:
		await get_tree().physics_frame; t += 1.0 / 60.0; c._sans_coup = 0.0
		if not is_instance_valid(x): break
		if c.pv < c.pv_max: print("  autre coup à %.1f s, écaille à %.0f m, il fait %s" % [t, x.global_position.distance_to(h.global_position), b.action]); c.pv = c.pv_max; c._invuln = 0.0
		if OS.has_environment("BAVARD") and int(t * 60.0) % 10 == 0: print("   %.1f s à %.0f m, haut %.0f" % [t, x.global_position.distance_to(h.global_position), x.global_position.y - h.global_position.y])
		if t > 1.1: vmax = maxf(vmax, x.global_position.distance_to(der) * 60.0)
		der = x.global_position; b.nu_t = 60.0; b._saut_t = 99.0; if b.action != "duel": b._nouvelle("duel")
		var w = der - h.global_position; h.yaw_cam = atan2(-w.x, -w.z); h.pitch_cam = 0.12
		if OS.has_environment("IMAGES") and int(t * 60.0) in [40, 90, 130, 160]: await photo("ecaille_%d" % int(t * 60.0))
	print("  touche après %.1f s, au plus %.0f m/s, prend %.0f %% de la vie" % [t, vmax, 100.0 * (1.0 - c.pv / c.pv_max)]); v("on a plus de 2 secondes pour réagir", t > 2.0); v("elle reste lente", vmax < 24.0); v("elle ne tue pas d'un coup", c.pv > c.pv_max * 0.6)
	await att(1.0); var n = c.parades_nettes; await lancer.call(); t = 0.0
	while t < 8.0 and c.parades_nettes == n:
		await get_tree().physics_frame; t += 1.0 / 60.0; var l = Alerte.menaces(h)
		if not c.parade and not l.is_empty() and l[0][2] < Alerte.SIGNAL * 0.7: c.parer()
	v("parée au moment doré", c.parades_nettes > n and c.pv > c.pv_max * 0.98)
func rayon_(p, d, l):
	var q = PhysicsRayQueryParameters3D.create(p, p + d * l, 1); q.exclude = [h.get_rid()]; return h.get_world_3d().direct_space_state.intersect_ray(q)
## Pousse le héros dans la direction a (radians) pendant t secondes : rend la distance faite à plat
func pousser(a, t, saute := false):
	h.yaw_cam = a; h.force_entree = Vector2(0, 1); var p0 = h.global_position; if saute: h.force_saut = true
	await att(t); h.force_entree = Vector2.ZERO; return (h.global_position - p0).slide(Vector3.UP).length()
func sols():                           # il marche partout dans l'arène : où bute-t-il, et où reste-t-il coincé ? BOSS SUR MOI SECS
	var id = env("BOSS", "yeti"); seed(int(env("MOI", "0")) * 77 + 5); var a = await entrer(id); var b = a.boss; await att(0.3); c.invincible = true; h.force_entree = Vector2.ZERO
	var R = a.rayon * 0.92; var butes = {}; var pris = {}; var pas = 0; var t0 = 0.0
	b.set_physics_process(false); for x in b.find_children("*", "CollisionObject3D", true, false): if not x.has_meta("garde"): x.collision_layer = 0
	b.collision_layer = 0
	for k in int(env("N", "60")):
		var an = randf() * TAU; var r = sqrt(randf()) * R; var p = a.centre() + Vector3(cos(an) * r, 0, sin(an) * r); var so = rayon_(p + Vector3.UP * 14.0, Vector3.DOWN, 30.0)
		if so.is_empty(): continue
		h.global_position = so.position + Vector3.UP * 0.15; h.velocity = Vector3.ZERO; h.sans_lissage(); await att(0.15); var cap = randf() * TAU
		for j in 9:
			pas += 1; var d = await pousser(cap, 0.5)
			if not h.is_inside_tree() or h.fige: break
			if d < 1.4 and h.is_on_floor():
				var av = Vector3(-sin(cap), 0, -cos(cap)); var ici = h.global_position; var bas = not rayon_(ici + Vector3.UP * 0.25, av, 0.9).is_empty() or not rayon_(ici + Vector3.UP * 0.5, av, 0.9).is_empty(); var haut = rayon_(ici + Vector3.UP * 1.15, av, 1.0).is_empty() and rayon_(ici + Vector3.UP * 1.6, av, 1.0).is_empty()
				var cle = (ici - a.centre()).snapped(Vector3.ONE * 1.5)
				if haut: butes[cle] = [bas, snappedf((ici - a.centre()).slide(Vector3.UP).length(), 0.1), rayon_(ici + Vector3.UP * 0.4, av, 1.2).get("collider")]
				var libre = false
				for q in 8:
					if await pousser(cap + PI + q * TAU / 8.0 * (1 if q % 2 else -1), 0.3, q > 3) > 0.9: libre = true; break
				if not libre: pris[cle] = ici - a.centre()
			cap += randf_range(-0.9, 0.9) if d > 1.4 else randf_range(1.5, 4.5)
	print("  %s : %d pas, %d butes basses, %d coincé" % [id, pas, butes.size(), pris.size()])
	for x in butes: print("    bute ", x, " bas ", butes[x][0], " rayon ", butes[x][1], " ", butes[x][2])
	for x in pris: print("    COINCÉ ", pris[x])
	v("%s : jamais coincé" % id, pris.is_empty() and pas >= int(env("N", "60")))
func marche_dos():                     # marcher sur le dos du dragon en vol, en long et en travers : on avance partout ?
	var a = await entrer(env("BOSS", "ryu")); var b = a.boss; h.global_position = a.centre() + Vector3(0, 0.3, 8); await att(0.4); c.invincible = true; h.force_entree = Vector2.ZERO
	if b.espece == "ryu": b._nouvelle("approche")
	else: b._saut_t = 99.0; b._sauts = 3; b._fatigue = 60.0; b._nouvelle("ronde")
	await regler(a, func(): return b.action == "pose", 25.0); await att(0.5)
	var pr = b.prise(h.global_position) if b.espece != "ryu" else a.centre() + Vector3(b.bord + 4.0, 0, 0); pr.y = b.hauteur_dos(pr.x, pr.z, pr.y) + 0.3; h.global_position = pr; h.velocity = Vector3.ZERO; await att(0.6); await regler(a, func(): return b.action == "vol", 12.0); await att(1.0)
	var n = 0; var mauvais = []; var tombes = 0; var der = 0.0
	for u in [4.0, 5.5, 7.0, 8.0, 9.0, 9.4, 10.2, 11.0, 11.5, 12.5]:
		for sens in 6:
			b._dos_t = 99.0; b._u = u; h.global_position = b.dos(u, [0.0, 0.15, -0.15][sens % 3], 0.3); h.velocity = Vector3.ZERO; b.porte_h = true; b._local = b._repere(b._ligne(u), u).affine_inverse() * h.global_position; h.sans_lissage(); await att(0.4)
			if not b.porte_h: tombes += 1; continue
			for k in 4:
				var re = b._repere(b._ligne(b._u), b._u); var d = re.basis.z * (1.0 if sens < 3 else -1.0); d = d.rotated(Vector3.UP, [0.0, 0.5, -0.5, 0.0][k]); h.yaw_cam = atan2(-d.x, -d.z); var u0 = b._u; var l0 = b._local; h.force_entree = Vector2(0, 1); await att(0.4); h.force_entree = Vector2.ZERO; n += 1
				if not b.porte_h: tombes += 1; break
				der = Vector2(absf(b._u - u0) * b.ECART + absf(b._local.z - l0.z), b._local.x - l0.x).length()
				if der < 1.6: mauvais.append([snappedf(b._u, 0.1), snappedf(b._local.x, 0.1), snappedf(der, 0.1), h.is_on_wall(), h.is_on_floor(), "v", h.velocity.round(), h.fige, h.mort, "etourdi", snappedf(c._etourdi, 0.1), "n", h.get_floor_normal().snapped(Vector3.ONE * 0.1), h.get_wall_normal().snapped(Vector3.ONE * 0.1), "heurts", range(h.get_slide_collision_count()).map(func(q): return [h.get_slide_collision(q).get_collider().name, h.get_slide_collision(q).get_normal().snapped(Vector3.ONE * 0.1)]), b.action, "fv", c.facteur_vitesse(), "phase", k, sens])
	print("  %d pas, %d bloqués, %d tombés" % [n, mauvais.size(), tombes]); for x in mauvais: print("    ", x)
	v("on marche partout sur son dos", mauvais.size() <= n * 0.02 and tombes <= 3 and n > 100)
func duree():                          # BOSS=ryu|dragon CLASSE AVEC NIV : combien de temps dure le combat, joué par un héros correct
	seed(int(env("N", "5"))); var niv = int(env("NIV", "26")); var id = env("CLASSE", "samourai"); var av = env("AVEC", "archer"); c.maitrise.tout_debloque = true
	for cl in [id, av]: c.maitrise.sorts[Combat.cle_arme(cl)] = {"niv": 8, "xp": 0.0}
	for i in 6: c.grilles[i] = R.grille_de(["Grosse boule de feu", "Cristaux", "Pilier de roche", "Tapis de feu", "Rayon écarlate", "Jugement"][i])
	c.recompiler()
	for rc in c.recettes: c.maitrise.sorts[String(rc.nom)] = {"niv": 8, "xp": 0.0}
	c.duo = [id, av]; c.niveaux_spe = [niv, niv]; c.calculer_stats(true); c.recompiler(); c.pv = c.pv_max; var a = await entrer(env("BOSS", "ryu")); var b = await combattre(a)
	var t = 0.0; var p0 = b.pv; var duels = 0; var d_duel = 0.0; var nu = false; var garde = 0.0; var vies = 0; var bris = 0.0; var pris = 0.0; var st = 0.0; var pose = 0.0; var tirs = [0.0, 0]; var avant = b.pv
	while t < float(env("SECS", "150")) and not b.mort:
		await get_tree().physics_frame; t += 1.0 / 60.0; garde -= 1.0 / 60.0; st -= 1.0 / 60.0
		if c.pv < c.pv_max * 0.3: c.pv = c.pv_max; vies += 1
		if not b.bouclier and not nu: duels += 1; bris = b.pv
		if b.bouclier and nu: d_duel += bris - b.pv
		if nu and avant - b.pv > 0.0 and avant - b.pv < b.pv_max * 0.0035: tirs[0] += avant - b.pv; tirs[1] += 1
		avant = b.pv; nu = not b.bouclier
		if h.fige: continue
		if b.action == "pose" and not b.porte_h and pose < t: pose = t + 1.2; h.global_position = b.dos(8.6, 0.0, 0.6); h.velocity = Vector3.DOWN
		if b.porte_h:
			if c.parade and garde <= 0.0: c.parade = false
			var l = b.ecailles.filter(func(e): return is_instance_valid(e) and not e.mort)
			if l.size() and b.action == "vol":
				pris += 1.0 / 60.0; h.global_position = l[0].global_position + (h.global_position - l[0].global_position).limit_length(1.8); c.vise_force = l[0].milieu(); h.regarder(l[0].milieu()); if c.charge < 0.0 and not c.parade: c.frapper()
			continue
		var m = Alerte.menaces(h)
		if garde < -0.25 and not m.is_empty() and m[0][2] < 0.2 and randf() < 0.6: garde = 0.3; c.parer()
		if c.parade:
			if garde <= 0.0: c.parade = false
			continue
		if nu:
			var v0 = b.point_proche(h.global_position); var w = v0 - h.global_position; h.yaw_cam = atan2(-w.x, -w.z); c.vise_force = v0
			if c.avec_magie() and c.charge >= 0.0: c.relacher(); continue
			if st <= 0.0 and c.avec_magie():
				st = 0.5
				for q in 6:
					if c.attente(String(c.recettes[q].nom)) <= 0.0 and c.mana >= c.cout_sort(c.recettes[q]): c.choisir(q); c.lancer(); break
			elif c.charge < 0.0: c.frapper()
	if nu: d_duel += bris - b.pv
	print("  DUREE %s %s+%s niv %d : %.1f %% en %.0f s, %d duels (%.1f %% chacun), %.0f s par verrou, genou à terre %d fois ; tirs %.1f %% en %d coups, vie du dragon %d" % [env("BOSS", "ryu"), id, av, niv, 100.0 * (p0 - b.pv) / b.pv_max, t, duels, 100.0 * d_duel / b.pv_max / maxi(duels, 1), pris / maxi(duels * 2, 1), vies, 100.0 * tirs[0] / b.pv_max, tirs[1], b.pv_max])
func geant_vues():                     # le dragon BOSS : QUOI=ile (attaques), dos (rangé, sur le dos, projeté, duel), tab (tableaux)
	var id = OS.get_environment("BOSS"); var a = await entrer(id); var b = a.boss; c.invincible = true; await att(1.0); await photo("ge_%s_00" % id)
	h.global_position = a.centre() + Vector3(0, 0.3, 8); await att(1.0); var quoi = OS.get_environment("QUOI")
	var vise = func(): h.yaw_cam = atan2(h.global_position.x - b._tete_p.x, h.global_position.z - b._tete_p.z); h.pitch_cam = 0.14
	if quoi == "ile":
		var l = {"souffle": 2.5, "pics": 1.7, "croc": 2.2} if id == "ryu" else {"rayon": 2.8, "failles": 1.3, "croc": 2.2}
		for x in l: h.global_position = a.centre() + Vector3(0, 0.3, 8); b._nouvelle("ronde"); await att(1.5); b._nouvelle(x); await att(l[x]); vise.call(); await att(0.05); await photo("ge_%s_%s" % [id, x])
		if id == "dragon":
			await regler(a, func(): return b._js < 0, 12.0); b._nouvelle("ronde"); b._saut_t = 0.0; await regler(a, func(): return b._js >= 0, 6.0); await att(0.5); vise.call(); h.pitch_cam = 0.2; await att(0.05); await photo("ge_dragon_faille")
		return
	if quoi == "tab": a.tableau(1); await att(3.0); await photo("ge_%s_t1" % id); a.tableau(2); await att(1.2); await photo("ge_%s_t2a" % id); await att(3.0); h.yaw_cam += 1.6; h.pitch_cam = 0.1; await att(0.3); await photo("ge_%s_t2b" % id); return
	if id == "ryu": b._nouvelle("approche")
	else: b._saut_t = 99.0; b._nouvelle("bout")
	print("  rangé ", await regler(a, func(): return b.action == "pose", 25.0)); h.global_position = a.centre() + b.cote * (b.bord - 5.0) + Vector3(0, 0.4, 2.0); h.yaw_cam = -1.2 * b.cote.x; h.pitch_cam = -0.05; await att(1.0); await photo("ge_%s_pose" % id)
	h.global_position = b.dos(9.0, 0.0, 1.0); await att(0.5); h.yaw_cam = atan2(-b._repere(b._c, 9.0).basis.z.x, -b._repere(b._c, 9.0).basis.z.z) + PI; await att(0.2); print("  porté ", b.porte_h); await photo("ge_%s_dos" % id)
	await regler(a, func(): return b.action == "vol", 8.0); await att(2.5); await photo("ge_%s_vol" % id); for e in b.ecailles: e.subir(1e6, Vector3.ZERO)
	await att(1.0); await photo("ge_%s_projete" % id); await regler(a, func(): return not b.en_l_air(), 5.0); b._ordre = ["ecaille", "ecaille", "flammes" if id == "ryu" else "failles", "orbes" if id == "dragon" else "pics"]
	for k in 5: await att(1.7); vise.call(); await att(0.05); await photo("ge_%s_duel%d" % [id, k])
func entree():
	Arene.entrer(m, OS.get_environment("BOSS")); await att(float(env("T0", "2.0")))
	for k in int(env("N", "8")): await photo("en_%s_%d" % [OS.get_environment("BOSS"), k]); await att(float(env("PAS", "2.6")))
func essayer(a, b, x, duree := 7.0, loin := 12.0):
	calme(b); await att(0.3); b._attente = 0.0; b.suite = [x]; var ann = false; var touche = 0; var t0 = 0.0
	h.global_position = a.centre() + Vector3(0, 0.1, loin); h.velocity = Vector3.ZERO
	while t0 < duree and (t0 < 0.5 or b.action != "" or touche == 0):
		await att(0.1); t0 += 0.1; if touche == 0: c._invuln = 0.0
		if x == "zenith" and a.has_method("colonnes") and a.colonnes().size() and t0 < 1.8: var q = (a.colonnes()[0][0] - a.centre()).rotated(Vector3.UP, PI * 0.25); h.global_position = a.centre() + q.normalized() * 6.0 + Vector3.UP * 0.1; h.velocity = Vector3.ZERO     # entre deux colonnes, devant elles
		if not Alerte.menaces(h).is_empty(): ann = true
		if c._sans_coup < 0.17: touche += 1
		b._attente = 9.0
	return [ann, touche]
func soleil():
	c.boss_vaincus.lune = 1; Qualite.o.difficulte = 1; var a = await entrer("soleil"); v("on entre chez lui", a is ArenaSoleil and h.cam.current and a.boss.etat == "dort")
	var b = await combattre(a); v("le combat commence", a.etat == "combat" and b.heure == 0 and b.acte == 0); c.invincible = true
	b._vitesse = 0.0
	for x in OS.get_environment("COUPS").split("-") if OS.has_environment("COUPS") else ["triple", "rais", "lames", "couronne", "fente", "derriere", "petits", "saut", "pluie", "zenith", "ombres", "riposte", "horloge", "damier", "comete", "astre", "spirale", "mirages", "effondre", "contrejour"]:
		b.global_position = a.centre(); a.sol_.poser(); if x == "riposte": h.global_position = a.centre() + Vector3(0, 0.1, 5)
		var r = await essayer(a, b, x, 7.0, 5.0 if x == "riposte" else 12.0); v("%s : annoncé, et touche qui ne bouge pas" % x, r[0] and r[1] > 0)
func soleil_b():
	c.boss_vaincus.lune = 1; Qualite.o.difficulte = 1; var a = await entrer("soleil"); var b = await combattre(a); c.invincible = true; b._vitesse = 0.0; var debut = b.pv_max
	calme(b); b._dissiper(); b._elan_d = []; b._perche_but = 0.0; await att(0.6); a.sol_.poser()
	b._attente = 0.0; b.suite = ["zenith"]; await att(1.0); var col = a.colonnes(); v("des colonnes se lèvent", col.size() >= 3)
	var u = (col[0][0] - a.centre()).slide(Vector3.UP).normalized(); h.global_position = col[0][0] + u * 3.0 + Vector3.UP * 0.1; h.velocity = Vector3.ZERO; c._sans_coup = 5.0; c._invuln = 0.0; await att(3.2)
	v("à l'ombre, on ne brûle pas", c._sans_coup > 3.0); await att(1.5)
	calme(b); b._riposte_r = 99.0; b._ouvert_t = 0.0; b._garde_t = 1.0; var p0 = b.pv; b.subir(100.0, Vector3.ZERO, b.milieu()); v("il pare", b.pv == p0 and b.pares > 0); b._garde_t = 0.0
	b._esquive_ = 1.0; b.subir(100.0, Vector3.ZERO, b.milieu()); v("il esquive", b.pv == p0); b._esquive_ = 0.0
	h.global_position = a.centre() + u * 2.0 + Vector3.UP * 0.2; h.velocity = Vector3.ZERO      # à découvert : une colonne arrêterait le renvoi
	b.global_position = a.centre() - (h.global_position - a.centre()).slide(Vector3.UP).normalized() * 6.0; b._renvoi_r = 0.0; b._avaler(Color.RED); b.subir(100.0, Vector3.ZERO, b.milieu()); await att(1.4); var t = b.get_tree().get_nodes_in_group("menace").filter(func(x): return x is Danger.Tir and x.has_meta("echanges")); if OS.has_environment("BAVARD"): print("  avalé : pv %s, %d tirs, n %d, %s, contre %.1f absent %s" % [b.pv == p0, t.size(), b._avale_n, b.action, b._contre_t, b._absent])
	v("un sort avalé revient", b.pv == p0 and t.size() == 1 and t[0].degats > b._degats)
	h.global_position = a.centre() + Vector3(0, 0.1, 12); b.global_position = a.centre(); b._attente = 99.0; var nn = c.parades_nettes
	if t.size(): t[0].global_position = h.global_position + Vector3(0, 0.9, -5); t[0].v = Vector3(0, 0, 15); await att(0.12); c._invuln = 0.0; c.parer()
	var t2 = 0
	for k in 40: await att(0.04); t2 += b.get_tree().get_nodes_in_group("menace").filter(func(x): return x is Danger.Tir and x.has_meta("echanges") and x.get_meta("echanges") == 1).size()
	c.parade = false; v("paré, il le reprend au vol", c.parades_nettes > nn and t2 > 0)
	for x in b.get_tree().get_nodes_in_group("menace"): x.queue_free()
	calme(b); b.pv = b.pv_max * 0.9; b._seau = 0.0; b.subir(1e9, Vector3.ZERO, b.milieu()); v("un coup absurde ne prend presque rien", b.pv > b.pv_max * 0.895); print("  un coup absurde enlève %.2f %%" % (100.0 * (0.9 - b.pv / b.pv_max)))
	b._seau = b.pv_max; calme(b); c.invincible = false; c.pv = c.pv_max; await att(0.2); var pvb = b.pv; b.frapper(0.3, Vector3.FORWARD); await att(0.1); v("chaque coup le soigne", b.pv > pvb)
	b.ouvrir(1.0); v("ouvert, mais jamais épuisé", b.action == "ouvert" and b._ouvert_t > 0.0)
	Qualite.o.difficulte = 3; await att(1.2); calme(b); c.pv = c.pv_max; c._invuln = 0.0; c.parade = false; c.dons.erase("reste"); var e0 = a.essais; b.frapper(1.2, Vector3.FORWARD); await att(0.2); v("en Cauchemar, un grand coup tue", is_instance_valid(c.mort) or h._tapis_t > 0.0 or a.essais > e0); await att(4.6); Qualite.o.difficulte = 1; b = a.boss
	b = await combattre(a); c.invincible = true; await att(0.3)
	calme(b); h.global_position = a.centre() + Vector3(45, 0.1, 0); c.invincible = false; c.pv = c.pv_max; await att(2.6); v("tomber coûte, sans tuer, et on revient sur le sol", a.chutes == 1 and c.pv < c.pv_max * 0.6 and c.pv > 1.0 and a.sol_.sous(h.global_position + Vector3.UP) != null); c.invincible = true
	for i in range(1, 15):
		calme(b); b._ouvert_t = 0.0; b._passage_t = 0.0; b._garde_t = 0.0; b._avale_t = 0.0; b._esquive_ = 0.0; b._absent = false; b._seau = -b.pv_max; h.global_position = a.centre() + Vector3(0, 1.5, 5); b.subir(b.pv - b.pv_max * (1.0 - i / 15.0) + b.pv_max * 0.002, Vector3.ZERO, b.milieu()); await att(0.2)
		v("tableau %d, heure %s" % [i, BossSoleil.PHASES[i / 3].nom], b.acte == i and b.heure == i / 3 and a.num == i and b._passage_t > 0.0); b._attente = 99.0; await att(2.2); v("  on y tient debout", a.sol_.solides().size() >= 3)
	b._passage_t = 0.0; c.invincible = false; c.pv = 5.0; b._attente = 99.0; h.subir(500.0, Vector3.ZERO, true); await att(4.6); b = a.boss; v("tombé : on reprend au début de la phase", b.heure == 4 and b.acte == 12 and a.etat == "attente")
	b = await combattre(a); c.invincible = true; calme(b); b._passage_t = 0.0; b._ouvert_t = 0.0; b.pv = 1.0; b._seau = -b.pv_max; b._garde_t = 0.0; b._esquive_ = 0.0; b._avale_t = 0.0; b.subir(b.pv_max, Vector3.ZERO, b.milieu()); await att(0.5); v("il se couche", b.mort and c.boss_vaincus.has("soleil"))
	for k in 200:
		await att(0.1); m.envers._passer = true
		if Arene.dedans == null and not m.envers.occupe: break
	v("retour, et le cœur de Soleil est à l'atelier", Arene.dedans == null and not h.fige and h.cam.current and Alerte.etage == 0.0 and Armes.compiler("combattant", {Vector2i.ZERO: "soleil"}, 5, false).element == "lumiere"); print("  vie du boss ", debut)
func touche_haut(oui): var e = InputEventKey.new(); e.physical_keycode = KEY_W; e.pressed = oui; Input.parse_input_event(e)
func heurte():
	var l = []
	for i in h.get_slide_collision_count():
		var x = h.get_slide_collision(i); var q = x.get_collider(); var g = ""
		for a in [Arene.dedans]:
			for z in a.sol_.l: if z.n == q: g = "%s %d %s" % [z.genre, z.i, z.etat]
		l.append("%s %s n%s" % [q, g, x.get_normal().snapped(Vector3.ONE * 0.1)])
	return l
func aller_tableau(a, b, i): calme(b); b._elan_d = []; b._dissiper(); b.pv = b.pv_max * (1.0 - i / 15.0) - 1.0; b._changer(i); b._passage_t = 0.0; b._attente = 99.0; b._vitesse = 0.0; await att(3.5); calme(b); a._course = 99.0; a._court = false
func avenue():
	c.boss_vaincus.lune = 1; Qualite.o.difficulte = 1; var a = await entrer("soleil"); var b = await combattre(a); c.invincible = true; await aller_tableau(a, b, 3)
	h.global_position = a.centre() + Vector3(0, 0.3, 0); h.velocity = Vector3.ZERO; await att(0.5); var z0 = h.global_position.z; var t0 = a._defile; await att(2.0); v("la rue nous emporte", absf(h.global_position.z - z0 - (a._defile - t0)) < 0.8 and a._defile - t0 > 3.0)
	c.invincible = false; c.pv = c.pv_max; h.global_position.z = a.centre().z + 33.0; await att(3.0); v("rattrapé par la lumière : la moitié de la vie, et on repart devant", a.rattrape == 1 and absf(c.pv / c.pv_max - 0.5) < 0.1 and h.global_position.z - a.centre().z < 10.0)
	c.invincible = true; a._court = true; h.global_position = a.centre() + Vector3(0, 0.3, 0)
	h.yaw_cam = 0.0; touche_haut(true)
	for k in 240: h.yaw_cam = 0.0; await get_tree().physics_frame
	touche_haut(false)
	v("en courant, on la distance", a._allure > 7.0 and h.global_position.z < a.centre().z - 6.0); a._court = false
	var im = a.sol_.solides().filter(func(m): return m.genre == "immeuble" and absf(m.n.global_position.z - a.centre().z) < 40.0); v("des immeubles des deux côtés", im.size() >= 4)
	var i0 = im[0]; var s0 = -signf(i0.n.get_meta("base").x); var haut = float(i0.n.get_meta("base").y)
	h.global_position = i0.n.global_position + Vector3(s0 * 4.0, -haut + 0.3, 3.0); h.velocity = Vector3.ZERO; await att(0.6); v("on entre au rez-de-chaussée", h.is_on_floor() and absf(h.global_position.y - a.centre().y) < 0.4 and a.a_l_ombre(h.global_position))
	# les marches de la ruelle : saut, double saut, jusqu'au toit
	var n = mini(int(haut / 2.4), 4); h.global_position = i0.n.global_position + Vector3(s0 * 9.5, -haut + 0.3, 12.3); h.velocity = Vector3.ZERO; await att(0.3); var but = 0
	for k in 600:
		await get_tree().physics_frame; var o = i0.n.global_position; var cible = o + (Vector3(s0 * (8.5 - 1.6 - but * 2.7), 0, 12.2) if but < n else Vector3(s0 * 1.0, 0, 7.0)); var e = (cible - h.global_position).slide(Vector3.UP)
		h.velocity.x = clampf(e.x * 6.0, -9.0, 9.0); h.velocity.z = clampf(e.z * 6.0, -9.0, 9.0) + (0.0 if h.is_on_floor() else a._allure)
		if h.is_on_floor(): h._tampon = 0.1
		elif h.velocity.y < 0.5 and h._tampon <= 0.0 and h.global_position.y < o.y - haut + (but + 1) * haut / (n + 1.0) + 0.3: h._tampon = 0.1
		if e.length() < 1.2 and h.is_on_floor(): but += 1
		if k % 40 == 0 and OS.has_environment("BAVARD"): print("  marche %d/%d héros %s vit %s sol %s, écart %.1f" % [but, n, (h.global_position - o + Vector3.UP * haut).snapped(Vector3.ONE * 0.1), h.velocity.round(), h.is_on_floor(), e.length()], heurte())
		if but > n: break
	v("par la ruelle, on monte sur le toit", but > n or h.global_position.y > i0.n.global_position.y - 0.3)
	# ses coups
	for x in ["roulent", "rue"]:
		h.global_position = a.centre() + Vector3(0, 0.3, 0); h.velocity = Vector3.ZERO; var r = await essayer(a, b, x, 6.0, 12.0); v("%s : annoncé, et touche qui ne bouge pas" % x, r[0] and r[1] > 0)
	await att(0.6); calme(b); a._allure = 0.0; im = a.sol_.solides().filter(func(m): return m.genre == "immeuble" and absf(m.n.global_position.z - a.centre().z) < 20.0); c._sans_coup = 9.0; c._invuln = 0.0; h.global_position = im[0].n.global_position + Vector3.UP * 0.3; h.velocity = Vector3.ZERO; b.suite = ["rue"]; b._attente = 0.0; await att(2.6); v("sur un toit, la rue ne brûle pas", c._sans_coup > 9.0)
	calme(b); await att(0.3); h.global_position = a.centre() + Vector3(0, 0.3, 0); b.global_position = a.centre() + Vector3(0, 0, -12); b._contre_t = 9.0; var p0 = b.pv; b._ouvert_t = 0.0; b.subir(500.0, Vector3.ZERO, b.milieu()); v("à contre-jour, on le traverse", b.pv == p0); b._attente = 99.0
	b.cercle(h.global_position, 3.0, 1.0, 1.0); await att(1.0 / b.tempo - 0.1); h._dash_t = 0.18; h._dash_vit = Vector3(12, 0, 0); await att(0.4); v("un coup esquivé de justesse le blesse", b.pv < p0 and b.esquives > 0); print("  une esquive : %.3f %% de sa vie" % (100.0 * (p0 - b.pv) / b.pv_max))
	calme(b); b._contre_t = 0.0; await att(0.4); p0 = b.pv; b.suite = ["traque"]; b._attente = 0.0; b._garde_t = 0.0
	for k in 480:
		await get_tree().physics_frame; var w = (h.global_position - b.global_position).slide(Vector3.UP); var an = atan2(w.z, w.x) + 0.028; h.global_position = b.global_position + Vector3(0, 0.1, 9.0 if k % 240 < 120 else -9.0); if k % 60 == 0 and OS.has_environment("BAVARD"): print("  %s noirs %d à %s, boss %s" % [b.action, b._noirs.size(), b._noirs.map(func(q): return snappedf((q[0].global_position - b.milieu()).length(), 0.1) if is_instance_valid(q[0]) else -1.0), b._passage_t])
	v("ses soleils noirs, ramenés sur lui, le blessent", b.pv < p0)
	await aller_tableau(a, b, 5); calme(b); a._allure = 0.0; var ga = a.sol_.solides().filter(func(m): return m.genre == "passage" and absf(m.n.global_position.z - a.centre().z) < 45.0); v("des galeries à traverser", ga.size() >= 1)
	h.global_position = Vector3(a.centre().x, a.centre().y + 0.3, ga[0].n.global_position.z); h.velocity = Vector3.ZERO; c._sans_coup = 9.0; c._invuln = 0.0; b.suite = ["zenith"]; b._attente = 0.0; await att(3.6); v("sous la galerie, midi ne brûle pas", c._sans_coup > 9.0 and a.a_l_ombre(h.global_position))
	calme(b); await att(0.6); h.global_position = a.centre() + Vector3(0, 0.3, 14.0); ga = a.sol_.solides().filter(func(m): return m.genre == "route" and not a.a_l_ombre(m.n.global_position + Vector3.UP) and absf(m.n.global_position.z - a.centre().z) < 30.0); var r2 = await essayer(a, b, "zenith", 7.0, ga[0].n.global_position.z - a.centre().z); v("dans la rue, si", r2[0] and r2[1] > 0)
	await aller_tableau(a, b, 4); var toits = a.sol_.solides(); v("plus de rue : rien que des toits", toits.size() >= 8 and toits.all(func(m): return m.genre == "immeuble"))
func grimpe():                         # un héros qui saute de marche en marche tient-il devant la lumière, à la Tour ?
	seed(int(env("N", "3"))); c.boss_vaincus.lune = 1; var a = await entrer("soleil"); var b = await combattre(a); c.invincible = true; await aller_tableau(a, b, 9)
	var so = a.sol_.solides().filter(func(m): return m.n.global_position.y - a.centre().y > 2.0); so.sort_custom(func(x, y): return x.n.global_position.y < y.n.global_position.y); v("des marches autour de la Tour", so.size() >= 6)
	h.global_position = so[0].n.global_position + Vector3.UP * 0.4; h.velocity = Vector3.ZERO; a._course = 6.0; var mini_y = 99.0; var but = null; var montees = 0; var chutes = a.chutes; var sauts = 0; var t0 = 0
	for k in 1800:
		await get_tree().physics_frame; mini_y = minf(mini_y, h.global_position.y - a.centre().y); var y = h.global_position.y
		if but == null or not but.solide() or (h.is_on_floor() and y > but.n.global_position.y - 0.4 and (but.n.global_position - h.global_position).slide(Vector3.UP).length() < 4.0) or k - t0 > 150:
			if but != null and h.is_on_floor(): montees += 1
			var l = a.sol_.solides().filter(func(m): return m.n.global_position.y > y + 0.9 and m.n.global_position.y < y + 4.2); l.sort_custom(func(p, q): return p.n.global_position.distance_to(h.global_position) < q.n.global_position.distance_to(h.global_position)); but = l[0] if l.size() else null; t0 = k
		if k % 30 == 0 and k < 600 and OS.has_environment("BAVARD"): print("  %d y %.1f sol %s vit %s but %s" % [k, y - a.centre().y, h.is_on_floor(), h.velocity.round(), (but.n.global_position - h.global_position).round() if but else "rien"], h.fige, heurte())
		if but == null: continue
		if y > a.centre().y + 14.0 and h.is_on_floor(): h.velocity = Vector3.ZERO; but = null; continue
		var e = (but.n.global_position - h.global_position).slide(Vector3.UP); var d = e.normalized() * minf(e.length() * 4.0, 11.0); h.velocity.x = d.x; h.velocity.z = d.z
		var ss = a.sol_.sous(h.global_position + d * 0.12 + Vector3.UP * 0.3)
		if h.is_on_floor(): if ss == null or ss.n.global_position.y < y - 1.0: h._tampon = 0.1
		elif h.velocity.y < 2.0 and y < but.n.global_position.y + 0.5: h._tampon = 0.1
	print("  %d montées, %d chutes, %d fois rattrapé, au plus bas %.1f m, la Tour a descendu %.0f m" % [montees, a.chutes - chutes, a.rattrape, mini_y, a._defile]); v("on grimpe plus vite que la lumière", montees >= 8 and a.rattrape + a.chutes - chutes <= 3)
func tableaux():
	c.boss_vaincus.lune = 1; var a = await entrer("soleil"); var b = await combattre(a); c.invincible = true
	for ii in OS.get_environment("TAB").split("-"):
		var i = int(ii); calme(b); b._elan_d = []; b._dissiper(); if i > 0: b.pv = b.pv_max * (1.0 - i / 15.0) - 1.0; b._changer(i)
		await att(5.5); calme(b); var mo = a.sol_.sous(a.centre() + Vector3(0, 9, 11)); mo = mo if mo else a.sol_.proche(a.centre() + Vector3(0, 0, 14)); h.global_position = mo.n.global_position + Vector3.UP * 0.4; h.velocity = Vector3.ZERO
		b.global_position = a.centre(); h.yaw_cam = atan2(h.global_position.x - a.centre().x, h.global_position.z - a.centre().z); h.pitch_cam = -0.1; await att(0.5)
		b.suite = [["fente", "effondre", "horloge", "roulent", "lames", "zenith", "mirages", "astre", "comete", "petits", "ombres", "spirale", "damier", "astre", "contrejour"][i]]; b._attente = 0.0; await att([0.6, 1.0, 1.6, 1.3, 1.0, 2.2, 1.5, 1.9, 1.0, 1.0, 2.2, 2.0, 1.0, 1.9, 1.5][i]); await photo("st_%02d" % i)
func cadran():
	var k = m.trame.cadran; v("le cadran est dans les murs, loin de la place", k.lieu.length() < 78 and Vector2(k.lieu.x, k.lieu.z - 18).length() > 25.0)
	for x in Cadran.HEURES: print("  ", x, " ", k._places[x])
	v("rien ne le montre", not k.appelle() and not k.pret() and m.trame.cible() != k.lieu)
	var nt = m.trame.n; c.boss_vaincus.reveil = 1; m.trame.n = m.trame.CHAPITRES.size(); await att(0.6); v("la Nuit blanche battue : l'aiguille est debout, la balise l'indique, on peut monter", k._debout and k.pret() and m.trame.cible() == k.lieu and m.trame.fil.montrees().get("histoire") == k.lieu)
	c.boss_vaincus.soleil = 1; v("Monsieur Soleil battu : la balise reste, il y a quelqu'un derrière", k.dechire() and m.trame.cible() == k.lieu); m.trame.jour = true; v("le jour levé, plus rien", not k.appelle()); m.trame.jour = false
	c.boss_vaincus.clear(); m.trame.n = nt; await att(0.5)
	v("l'aube est au sommet du pays", k._places.aube.y > 30.0); v("minuit attend", not k._visible("minuit"))
	h.global_position = k.lieu + Vector3(2.2, 0.5, 0); h.velocity = Vector3.ZERO; await att(0.5); v("on peut le lire", m.interface.invite.contains("LIRE LE CADRAN"))
	m.trame.agir(); await att(0.3); v("il se lit", h.fige); for q in 60: if m.trame._occupe: m.envers._passer = true; await att(0.2)
	v("et rend la main", not h.fige and h.cam.current)
	c.boss_vaincus.lune = 1
	for x in Cadran.HEURES: h.global_position = k._places[x] + Vector3(0.5, 0.2, 0); h.velocity = Vector3.ZERO; await att(0.6); v("prise : " + x, k.trouvees.has(x))
	v("gardé avec le héros", c.etat_partie().trame.cadran.heures.size() == 4)
	h.global_position = k.lieu + Vector3(2.2, 0.5, 0); h.velocity = Vector3.ZERO; await att(0.5); v("on redresse l'aiguille", m.interface.invite.contains("TOUCHER L'AIGUILLE")); m.trame.agir(); await att(1.5); v("et on monte", Arene.dedans is ArenaSoleil)
	var tx = JSON.stringify(Progres.calculer(c.etat_partie())).to_lower(); v("rien dans la progression", not "monsieur soleil" in tx and not "cadran" in tx)
func cadran_vues():
	var k = m.trame.cadran; c.boss_vaincus.lune = 1; var f = k.global_basis.z
	h.global_position = k.lieu + f * 3.6 + Vector3.UP * 0.4; h.yaw_cam = k.rotation.y; h.pitch_cam = -0.2; await att(1.4); await photo("cadran_1")
	for x in ["aube", "midi", "soir"]: h.global_position = k._places[x] + Vector3(0, 0.3, 6); h.velocity = Vector3.ZERO; h.yaw_cam = 0.0; h.pitch_cam = -0.1; await att(1.6); await photo("cadran_" + x)
	for x in Cadran.HEURES: k.trouvees[x] = true
	k._mettre_a_jour(); h.global_position = k.lieu + f * 3.6 + Vector3.UP * 0.4; h.yaw_cam = k.rotation.y; h.pitch_cam = -0.2; await att(1.2); await photo("cadran_2")

# un pilote qui avance, frappe, et pare PARE % des coups au bon moment (il n'esquive jamais) : BOSS= CLASSE= AVEC= NIV= PARE= SECS= HEURE=
func env(n, d): return OS.get_environment(n) if OS.has_environment(n) else d
func plonge():                         # son museau planté dans le sol, et ses écailles qu'on renvoie d'un coup de lame. BOSS=ryu|dragon
	var id = env("BOSS", "ryu"); var a = await entrer(id); var b = a.boss; h.global_position = a.centre() + Vector3(0, 0.3, 8); await att(0.4); c.invincible = true
	c.duo = ["samourai", "ingenieur"]; c.calculer_stats(true); c.recompiler(); c.choisir(0); b.bouclier = false; b.nu_t = 99.0; b._duel_pv = b.pv; b._nouvelle("duel"); b._duel_t = 99.0; await att(1.2)
	for pare in [false, true]:
		h.global_position = a.centre() + Vector3(3, 0.3, 6); h.velocity = Vector3.ZERO; b._nouvelle("plonge"); var ann = 0.0; var t = 0.0; c._sans_coup = 9.0; var pn = c.parades_nettes; var touche_ = false; b.nu_t = 99.0
		while t < 4.0 and not is_instance_valid(b.museau):
			await get_tree().physics_frame; t += 1.0 / 60.0; b.nu_t = 99.0; var l = Alerte.menaces(h); if not l.is_empty(): ann += 1.0 / 60.0
			if not pare: c._invuln = 0.0
			elif not l.is_empty() and l[0][2] < 0.1 and not c.parade: c.parer()
			touche_ = touche_ or c._sans_coup < 0.1
		c.parade = false; v("%s : annoncé %.1f s" % ["paré" if pare else "pas paré", ann], ann > 0.8)
		if pare: v("il se pare", c.parades_nettes > pn and b._coince > 6.0)
		else: v("il touche qui ne bouge pas", touche_)
		v("jamais la tête sur le héros (%.1f m)" % h.global_position.distance_to(b._ancre), h.global_position.distance_to(b._ancre) > 4.5)
		v("son museau est dans le sol, à portée", is_instance_valid(b.museau)); if not is_instance_valid(b.museau): return
		await att(0.5); var e = (b.tete.global_transform * b._museau_l).distance_to(b._ancre); v("là où on le voit (%.1f m)" % e, e < 1.5); v("dans l'arène", (b._ancre - a.centre()).slide(Vector3.UP).length() < b.bord)
		if env("IMAGE", "") != "":
			var w0 = b._ancre - h.global_position; h.global_position = b._ancre + b._dir * -11.0 + Vector3.DOWN; h.yaw_cam = atan2(-b._dir.x, -b._dir.z); h.pitch_cam = 0.16; await att(0.7); await photo("pl_%s_%d" % [id, int(pare)]); h.yaw_cam += 0.9; await att(0.4); await photo("pl_%s_%d_b" % [id, int(pare)])
		# deux classes au contact, puis de loin
		for cl in [0, 3]:
			c.choisir(cl); var q = b.museau.global_position - b._dir * 6.4; h.global_position = Vector3(q.x, b._ancre.y - 0.8, q.z); h.velocity = Vector3.ZERO; c.vise_force = b.museau.global_position; var w = c.vise_force - h.global_position; h.yaw_cam = atan2(-w.x, -w.z); await att(0.1); var p0 = b.pv
			for k in 60: await get_tree().physics_frame; c.frapper()
			print("  %s, une seconde au contact : %d" % [c.arme().famille, p0 - b.pv]); v("%s le touche de près" % c.arme().famille, p0 - b.pv > 40.0)
		t = 0.0
		while is_instance_valid(b.museau) and t < 8.0: await att(0.1); t += 0.1; b.nu_t = 99.0
		v("il s'arrache", t < 7.0); await att(1.8); b._duel_t = 99.0; v("et le duel reprend", b.action == "duel" and b._ancre == Vector3.INF)
	# une écaille plantée
	c.choisir(3); h.global_position = a.centre() + Vector3(0, 0.3, 4); h.velocity = Vector3.ZERO; b._planter(a.centre() + Vector3(0, 0.5, -1.0)); await att(0.2); var pl = m.get_tree().get_nodes_in_group("ecailles_plantees"); v("une écaille se plante", pl.size() == 1); if pl.is_empty(): return
	c.vise_force = pl[0].global_position; h.global_position = pl[0].global_position + Vector3(0, -1.2, 3.6); h.yaw_cam = 0.0; await att(0.1); var p1 = b.pv; c.frapper(); await att(0.7); v("un coup de clé la déplante", m.get_tree().get_nodes_in_group("ecailles_plantees").is_empty()); await att(3.0); print("  renvoyée : %.2f %% de sa vie" % (100.0 * (p1 - b.pv) / b.pv_max)); v("elle le frappe en plein vol", p1 - b.pv > b.pv_max * 0.005)
	# le duel qui se termine pendant qu'il est planté : le bouclier revient
	b._nouvelle("plonge"); for k in 60: await att(0.1); if is_instance_valid(b.museau): break
	b.nu_t = 0.0; for k in 90: await att(0.1); if b.bouclier: break
	v("fin du duel pendant l'attaque : son bouclier se referme", b.bouclier and not is_instance_valid(b.museau))
func classes():                        # ce que chaque classe enlève à un dragon pendant le duel, et sur un verrou. BOSS=ryu|dragon QUI=samourai,ingenieur NIV=10 SECS=20
	seed(5); var niv = int(env("NIV", "10")); var secs = float(env("SECS", "20")); c.maitrise.tout_debloque = true; var a = await entrer(env("BOSS", "ryu")); var b = a.boss; h.global_position = a.centre() + Vector3(0, 0.3, 8); await att(0.4); c.invincible = true
	for id in env("QUI", "samourai,ingenieur,batisseur,combattant,medecin,athlete,artiste,scientifique,pilote,hors_la_loi,survivaliste").split(","):
		c.maitrise.sorts[Combat.cle_arme(id)] = {"niv": 5, "xp": 0.0}; c.duo = [id, "entrepreneur"]; c.niveaux_spe = [niv, niv]; c.calculer_stats(true); c.recompiler(); c.choisir(0)
		b.bouclier = false; b.nu_t = 99.0; b.pv = b.pv_max; b._nouvelle("duel"); b._zig_t = 0.0; await att(1.0); var tot = [0.0, 0]; var f = func(_x, d): tot[0] += d; tot[1] += 1
		b.touche.connect(f); var t = 0.0; var st = 0.0; b._duel_t = 1.6; b._duel_n = 0
		while t < secs:
			await get_tree().physics_frame; t += 1.0 / 60.0; st -= 1.0 / 60.0; b.nu_t = 99.0; b.pv = b.pv_max; b._duel_pv = b.pv; c.vise_force = b.point_proche(h.global_position); var w = c.vise_force - h.global_position; h.yaw_cam = atan2(-w.x, -w.z)
			if (h.global_position - a.centre()).length() > 14.0: h.global_position = a.centre() + Vector3(0, 0.4, 6); h.velocity = Vector3.ZERO
			if is_instance_valid(b.museau): c.vise_force = b.museau.global_position; var w3 = c.vise_force - h.global_position; h.yaw_cam = atan2(-w3.x, -w3.z)
			if OS.has_environment("BAVARD") and fmod(t, 1.0) < 0.016: print("    ", snappedf(t, 0.1), " ", b.action, " ", snappedf(b._at, 0.1), " héros ", (h.global_position - a.centre()).round(), " tête ", (b._tete_p - a.centre()).round(), " dégâts ", int(tot[0]), " étourdi ", c._etourdi, " fige ", h.fige, " porté ", b.porte_h)
			if not c.arme().genre in ["lame", "masse", "poings"]: var e3 = (h.global_position - a.centre()).slide(Vector3.UP); var d3 = e3.normalized().cross(Vector3.UP) * 6.0 + e3.normalized() * (8.0 - e3.length()); h.velocity = Vector3(d3.x, h.velocity.y, d3.z)      # un tireur tourne autour du milieu
			if c.arme().genre in ["lame", "masse", "poings"]:      # il court au museau planté, ou à une écaille à renvoyer
				var but = b.museau.global_position if is_instance_valid(b.museau) else null; var pres = 5.5 if but != null else 2.2
				if but == null:
					for e in m.get_tree().get_nodes_in_group("ecailles_plantees"): if but == null or e.global_position.distance_to(h.global_position) < but.distance_to(h.global_position): but = e.global_position
				if but != null:
					var e2 = (but - h.global_position).slide(Vector3.UP); c.vise_force = but; h.yaw_cam = atan2(-e2.x, -e2.z)
					if e2.length() > pres: h.velocity = Vector3(e2.x, 0, e2.z).normalized() * 9.0 + Vector3.UP * h.velocity.y; continue
			if st <= 0.0 and c.attente(c.cle_technique(0)) <= 0.0: st = 1.2; c.technique()
			elif st <= 0.0 or not OS.has_environment("ARTS"): c.frapper()
		b.touche.disconnect(f)
		print("  CLASSE %-13s %-5s %4d dégâts/s, %3d touches ; en un duel de 24 s : %4.1f %% de sa vie" % [id, c.arme().genre, tot[0] / secs, tot[1], 2400.0 * tot[0] / secs / b.pv_max])
func lisible():
	var a = await entrer("soleil"); var b = await combattre(a); await att(1.0); c.invincible = true; h.pitch_cam = -0.12
	for x in [["triple", 0.42], ["lames", 0.45], ["fente", 0.35], ["derriere", 0.7]]:
		calme(b); b._attente = 99.0; await att(0.8); h.global_position = a.centre() + Vector3(0, 0.3, 7); h.velocity = Vector3.ZERO; h.yaw_cam = 0.0; b.global_position = a.centre() + Vector3(0, 0, 0.5); b.lancer(x[0]); await att(x[1]); await photo("lis_" + x[0])
func audit():                            # pour chaque attaque : combien de temps on est prévenu avant d'être touché (BOSS=soleil|nuit, ACTES=0-1-2, SECS par acte)
	seed(int(env("GRAINE", "7"))); var a = await entrer(env("BOSS", "soleil")); var b = await combattre(a); await att(1.0); var R2 = {}; var secs = float(env("SECS", "16")); var tard = 0; var total = 0
	for i in env("ACTES", "0-1-2").split("-"):
		i = int(i); b = a.boss
		if b is BossNuit: b.reprendre_a(i)
		else: b.pv = b.pv_max * (1.0 - (i + 0.1) / 15.0); b._changer(i)
		var t = 0.0; var vu = 0.0; var trou = 0.0; var cap = 0.0; var act = ""; var n0 = c.touches_recues
		while t < secs:
			await get_tree().physics_frame; t += 1.0 / 60.0; b = a.boss
			if not is_instance_valid(b): continue
			if b.action != "" : act = b.action
			if fmod(t, 1.3) < 0.017: cap = randf() * TAU
			var e = (h.global_position - a.centre()).slide(Vector3.UP)
			if e.length() > 12.0: cap = atan2(-e.x, -e.z)
			h.velocity = Vector3(sin(cap) * 5.0, h.velocity.y, cos(cap) * 5.0); h.yaw_cam = atan2(h.global_position.x - b.global_position.x, h.global_position.z - b.global_position.z)
			if c.touches_recues > n0:
				n0 = c.touches_recues; total += 1; var cle = "%s" % act; if not R2.has(cle): R2[cle] = []
				R2[cle].append(vu); if vu < 0.4: tard += 1
			if Alerte.menaces(h).is_empty():
				trou += 1.0 / 60.0
				if trou > 0.12: vu = 0.0
			else: vu += 1.0 / 60.0; trou = 0.0
			c.pv = c.pv_max; c._invuln = minf(c._invuln, 0.25)
			if h.global_position.y < a.centre().y - 4.0: h.global_position = a.centre() + Vector3(0, 0.4, 8); h.velocity = Vector3.ZERO
	for k in R2: var l = R2[k]; l.sort(); print("  AUDIT %-10s %2d coups, prévenu au moins %.2f s, en général %.2f s, trop tard %d" % [k, l.size(), l[0], l[l.size() / 2], l.filter(func(x): return x < 0.4).size()])
	v("audit : %d coups, %d annoncés trop tard" % [total, tard], total > 0 and tard <= total * 0.05)
func mesure():
	seed(5); var niv = int(env("NIV", "26")); var id = env("CLASSE", "samourai"); var av = env("AVEC", "combattant"); var secs = float(env("SECS", "50")); var pare = float(env("PARE", "50")) / 100.0
	c.maitrise.tout_debloque = true; var g = ["Grosse boule de feu", "Cristaux", "Pilier de roche", "Tapis de feu", "Rayon écarlate", "Jugement"]
	for i in 6: c.grilles[i] = R.grille_de(g[i])
	c.recompiler()
	for cl in [id, av]: c.maitrise.sorts[Combat.cle_arme(cl)] = {"niv": 8, "xp": 0.0}
	for rc in c.recettes: c.maitrise.sorts[String(rc.nom)] = {"niv": 8, "xp": 0.0}
	c.duo = [id, av]; c.niveaux_spe = [niv, niv]; c.calculer_stats(true); c.recompiler(); c.pv = c.pv_max
	var a = await entrer(env("BOSS", "soleil")); var b = await combattre(a); await att(1.5); var hh = int(env("HEURE", "0"))
	if hh > 0: b.reprendre_a(hh)
	var p0 = b.pv; var t = 0.0; var recu = 0.0; var vies = 0; var garde = 0.0; var st = 0.0; var pv = c.pv; var dit = false
	Cible.force = float(env("FORCE", "1"))
	var suivi = 0.0
	while t < secs and is_instance_valid(b) and not b.mort and Arene.dedans:
		await get_tree().physics_frame; t += 1.0 / 60.0; suivi += 1.0 / 60.0
		if suivi > 2.0 and OS.has_environment("SUIVI"): suivi = 0.0; print("  t%d %s d%.1f héros %s boss %s abs %s garde %s mana %d pv %.4f" % [t, b.action if is_instance_valid(b) else "", h.global_position.distance_to(b.global_position) if is_instance_valid(b) else 0.0, str((h.global_position - a.centre()).round()), str((b.global_position - a.centre()).round()), b._absent, c.parade, c.mana, b.pv / b.pv_max])
		if not is_instance_valid(b) or b != a.boss: b = a.boss; p0 = b.pv; vies += 1; h.global_position = a.centre() + Vector3(0, 0.4, 12); continue
		if c.pv < pv: recu += pv - c.pv
		if b is BossReveil and (a is ArenaNuit or a.num >= 2) and (h.global_position - a.centre()).slide(Vector3.UP).length() > 6.5: var ec = a.centre() - h.global_position; h.velocity = Vector3(ec.x, 0, ec.z).limit_length(6.0) + Vector3.UP * h.velocity.y      # ce pilote ne sait pas sauter
		if c.pv < c.pv_max * 0.35: c.pv = c.pv_max; vies += 1
		pv = c.pv; var w = (b.global_position - h.global_position).slide(Vector3.UP); var d = w.length(); h.yaw_cam = atan2(-w.x, -w.z); c.vise_force = b.milieu(); garde -= 1.0 / 60.0; st -= 1.0 / 60.0
		var l = Alerte.menaces(h)
		if garde < -0.25 and not l.is_empty() and l[0][2] < 0.2:
			if randf() < pare: garde = 0.3; c.parer()
			else: garde = 0.0
		if c.parade:
			if garde <= 0.0: c.parade = false
			continue
		var loin = {"tir": 40.0, "obus": 40.0, "arc": 40.0}.get(c.arme().genre, c.arme().portee + 0.8)
		if d > loin: h.velocity += w.normalized() * 1.6
		if c.avec_magie() and c.charge >= 0.0: c.relacher(); continue
		if st <= 0.0:
			st = 0.5
			if c.avec_magie():
				for q in 6:
					if c.attente(String(c.recettes[q].nom)) <= 0.0 and c.mana >= c.cout_sort(c.recettes[q]): c.choisir(q); c.lancer(); break
			elif d < maxf(loin, 7.0):
				for q in 6:
					if c.attente(c.cle_technique(q)) <= 0.0 and c.manque_arme(c.fiche_arme(c.emplacement_arme(q)[0], c.emplacement_arme(q)[1])) == "": c.choisir(q); c.technique(); break
		if d < loin and c.charge < 0.0: c.frapper()
	var fait = (p0 - (b.pv if is_instance_valid(b) else 0.0))
	if b is BossSoleil: print("  parés %d, renvois %d, soins %.0f, chutes %d" % [b.pares, b.renvois, b.soins, a.chutes])
	print("  MESURE %s h%d %s+%s pare %d%% : %d dégâts/s, il faudrait %.1f min ; vies perdues par minute %.1f (en %.0f s)" % [env("BOSS", "soleil"), hh, id, av, pare * 100, fait / t, (b.pv_max if is_instance_valid(b) else p0) / maxf(fait / t, 0.1) / 60.0, vies * 60.0 / t, t])
