extends "base.gd"
# mourir, passer la mort, changer de difficulté en plein combat, parer en chargeant. PART=mort | regles ; IMAGES=1 pour les photos
var bon := 0; var faux := 0
func v(t, x):
	if x: bon += 1; print("OK   ", t)
	else: faux += 1; print("FAUX ", t)
func touche(a):   # 0,05 s
	var e = InputEventKey.new(); e.physical_keycode = Touches.de(a); e.pressed = true; Input.parse_input_event(e)
	await att(0.05); e = e.duplicate(); e.pressed = false; Input.parse_input_event(e)
func monstre(esp := "slime", d := 6.0):
	var g = Monstre.new(); g.monde = m.gen; g.eveil = 40.0; g.magie = c.magie; m.add_child(g)
	var o = h.global_position - h.cam.global_basis.z.slide(Vector3.UP).normalized() * d
	g.global_position = Vector3(o.x, m.gen.hauteur(o.x, o.z) + 0.3, o.z); g.preparer(esp, 3, h); g.maison = g.global_position; g.alerte = true; return g
func reel(s):
	var t = 0.0
	while t < s: await get_tree().process_frame; t += minf(get_process_delta_time() / maxf(Engine.time_scale, 0.001), 0.05)
func scenario():
	c.invincible = false; h.fige = false; h.actif = true; place(); await att(0.5)
	if OS.get_environment("PART") == "regles": await regles()
	else: await mourir()
	print("bilan ", bon, " bons, ", faux, " faux")
func mourir():
	var g = monstre(); await att(0.3); c._invuln = 0.0; var la = h.global_position
	h.subir(1e6, Vector3(3, 2, 0)); await att(0.05)
	v("mort : vie à zéro, il tombe à genoux sur place", c.pv == 0.0 and h.mort and h._art == "mort" and h.global_position.distance_to(la) < 2.0)
	print("   ", c.pv, " ", h.mort, " ", h._anim, " ", h.global_position.distance_to(la))
	v("ce qui l'a eu est nommé : « %s »" % c.mort.cause, c.mort.cause != "")
	var yaw = h.yaw_cam
	if OS.has_environment("IMAGES"):
		for i in 7: await reel(0.45); await photo("mort_%d" % i)
	else: await reel(2.2)
	v("à terre, la tête au sol, plus rien ne le touche", h.squelette.get_bone_global_pose(h._idx.tete).origin.y < 0.8 and not c.subir(50.0, Vector3.ZERO) and c.mort != null)
	v("la caméra tourne autour", absf(h.yaw_cam - yaw) > 0.1)
	await reel(2.7); v("relevé à l'abri, entier", c.mort == null and not h.mort and not h.fige and c.pv == c.pv_max and h.global_position.distance_to(la) > 3.0)
	await reel(0.8); v("l'écran est rendu", m.get_children().all(func(n): return not n is Mort))
	place(); await att(0.4); c._invuln = 0.0; h.subir(1e6, Vector3.ZERO); await reel(0.1); await touche("saut")
	v("trop tôt pour passer sans le vouloir", c.mort != null)
	await reel(0.3); var t0 = Time.get_ticks_msec(); await touche("saut"); while c.mort != null and Time.get_ticks_msec() - t0 < 3000: await get_tree().process_frame
	v("« sauter » passe tout de suite (%d ms)" % (Time.get_ticks_msec() - t0), Time.get_ticks_msec() - t0 < 400 and c.pv == c.pv_max and not h.fige)
	await att(0.5); v("le temps reprend son cours", absf(Engine.time_scale - 1.0) < 0.01 or await jusqua(func(): return Engine.time_scale > 0.99))
	h.global_position = Vector3(0, m.gen.hauteur(0, 32) + 14.0, 32); h.velocity = Vector3(6, 0, 0); await att(0.1); c._invuln = 0.0; var y = h.global_position.y; h.subir(1e6, Vector3.ZERO); await att(1.2)
	v("tué en l'air, il retombe (%.1f m)" % (y - h.global_position.y), y - h.global_position.y > 6.0); c.mort.passer(); await att(0.5); v("et repart", not h.fige and c.pv == c.pv_max)
	h.skate.monter(); await att(0.3); c._invuln = 0.0; h.subir(1e6, Vector3.ZERO); await att(0.2); v("tué sur son skate", h.mort and not h.skate.sur); c.mort.passer(); await att(0.3)
	c._invuln = 0.0; h.subir(1e6, Vector3.ZERO); h.subir(1e6, Vector3.ZERO); await att(0.1); v("une seule mort à la fois", m.get_children().filter(func(n): return n is Mort).size() == 1); c.mort.passer(); await att(0.3)
	if is_instance_valid(g): g.queue_free()
func jusqua(f):
	for i in 120:
		if f.call(): return true
		await get_tree().process_frame
	return false
func regles():
	Difficulte.changer(1, get_tree()); var g = monstre("slime", 30.0); await att(0.2); var x = g._xp; var p = g.pv_max; g.pv = p
	Difficulte.changer(3, get_tree()); v("cauchemar : plus de vie, plus d'expérience", g.pv_max > p * 1.5 and g._xp > x * 1.5 and is_equal_approx(g.pv, g.pv_max))
	g.pv *= 0.5; var haut = g._xp; Difficulte.changer(0, get_tree()); var bas = g._xp; v("paisible en plein combat : même part de vie, moins d'expérience", absf(g.pv / g.pv_max - 0.5) < 0.02 and bas < haut * 0.4)
	Difficulte.changer(3, get_tree()); v("remonter ne rend pas l'expérience", is_equal_approx(g._xp, bas) and absf(g.pv / g.pv_max - 0.5) < 0.02); g.queue_free()
	v("les quêtes suivent : ×%.1f" % Difficulte.part_xp(), Difficulte.part_xp() > 1.5); Difficulte.changer(1, get_tree())
	v("doré quand la parade marche", Alerte.SIGNAL < Combat.fenetre_parade() and Alerte.SIGNAL > Combat.fenetre_parade() - 0.1)
	m.menu.ouvrir(); await att(0.3); var d0 = int(Qualite.o.difficulte); await touche("agir"); await att(0.1); v("se change depuis la pause", int(Qualite.o.difficulte) == (d0 + 1) % 4); Difficulte.changer(1, get_tree())
	if OS.has_environment("IMAGES"): await photo("pause_difficulte")
	m.menu.fermer(); await att(0.2)
	c.invincible = false; var net = func(): c._invuln = 0.0; c._parade_repos = 0.0; c.parade = false; c._parade_ouverte = false; c._coup_age = 9.0; c.pv = c.pv_max; c._etourdi = 0.0
	var charger = func(): net.call(); c.repos.clear(); c.mana = c.mana_max; c._interrompre(); c.force_clic = true; c.lancer(); await jusqua(func(): return c.charge > 0.25)
	c.mana_illimitee = true; c.choisir(0); c.maitrise.sorts[String(c.recette().nom)] = {"niv": 6, "xp": 0.0}; await charger.call(); v("il charge un sort", c.charge > 0.25)
	var n = c.parades_nettes; var ch = c.charge; c.parer(); await att(0.1); v("il pare en chargeant, la charge continue", c.charge >= ch); h.subir(20.0, Vector3.ZERO)
	await att(0.1); v("parade réussie : charge gardée", c.parades_nettes == n + 1 and c.charge > ch and c.pv == c.pv_max)
	await att(0.7); v("et rien n'est perdu ensuite", c.charge > ch)
	c.parade = false; await charger.call(); c.parer(); await att(0.75); v("parade dans le vide : charge perdue", c.charge < 0.0 and c.incante <= 0.0)
	c.force_clic = false; c._interrompre(); net.call(); c.frapper(); v("un coup est parti", c._coup_t > 0.0); n = c.parades_nettes; c.parer(); h.subir(20.0, Vector3.ZERO); v("il pare en frappant", c.parades_nettes == n + 1 and c.pv == c.pv_max)
	net.call(); n = c.parades_nettes; h.subir(20.0, Vector3.ZERO); await att(0.05); c.parer(); v("un rien trop tard : parée quand même", c.parades_nettes == n + 1 and c.pv == c.pv_max)
	net.call(); n = c.parades_nettes; h.subir(20.0, Vector3.ZERO); await att(0.25); c.parer(); v("bien trop tard : le coup est pris", c.parades_nettes == n and c.pv < c.pv_max)
	net.call(); n = c.parades_nettes; c.parer(); await att(0.45); h.subir(20.0, Vector3.ZERO); v("0,45 s avant : encore bon en Normale", c.parades_nettes == n + 1)
