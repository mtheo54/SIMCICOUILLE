extends "base.gd"
# chaque créature s'annonce avant de frapper, et chaque coup annoncé se pare. PART=haut|bas|regles ; SUR/MOI pour partager le travail
var bon := 0; var faux := 0
const ROBOTS = ["guetteur", "limier", "milicien", "tisseuse", "boulet", "echassier"]
func v(t, x):
	if x: bon += 1; print("OK   ", t)
	else: faux += 1; print("FAUX ", t)
func _ready():
	Partie.dev = true; super()
func naitre(esp):
	var g = Robot.new() if esp in ROBOTS else Monstre.new()
	if g is Monstre: g.monde = m.gen; g.eveil = 40.0; g.magie = c.magie
	m.add_child(g); var a = -h.cam.global_basis.z; a.y = 0; var o = h.global_position + a.normalized() * 5.0
	g.global_position = Vector3(o.x, m.gen.hauteur(o.x, o.z) + 0.3, o.z); g.preparer(esp, 1, h); g.maison = g.global_position; g.alerte = true
	g.pv_max = 1e6; g.pv = 1e6; return g
func scenario():
	c.mana_illimitee = true; c.invincible = false
	if OS.get_environment("PART") == "regles": await regles()
	elif OS.get_environment("PART") == "photo": await photos()
	else:
		var l = ROBOTS if OS.get_environment("PART") == "bas" else Monstre.ESPECES.keys()
		var pas = int(OS.get_environment("SUR")) if OS.has_environment("SUR") else 1; var moi = int(OS.get_environment("MOI"))
		if OS.has_environment("SEUL"): l = Array(OS.get_environment("SEUL").split(",")); pas = 1; moi = 0
		for i in l.size(): if i % pas == moi: await essai(l[i])
	print("bilan ", bon, " bons, ", faux, " faux")
func essai(esp):
	place(); await att(0.2); var coups = []; var nettes = 0; var recus = 0; var avis = []; var sonne = 0
	for mode in 2:                                       # 0 : il encaisse ; 1 : il pare au moment doré
		place(); var g = naitre(esp); var t = 0.0; var vu = -1.0; var n0 = c.parades_nettes; var lache = 0.0; var calme = 0.0
		c.pv = c.pv_max; c._invuln = 0.0; c.parade = false; var pv = c.pv
		while t < 9.0:
			await get_tree().physics_frame; t += 1.0 / 60.0; h.velocity.x = 0; h.velocity.z = 0
			if not is_instance_valid(g): break
			if OS.has_environment("BAVARD") and int(t * 60) % 15 == 0: print("   ", mode, " t ", snappedf(t, 0.01), " ", g.get("action"), " at ", g.get("_at"), " dist ", snappedf(g.global_position.distance_to(h.global_position), 0.1), " dy ", snappedf(g.global_position.y - h.global_position.y, 0.1), " vu ", g.get("_vu"), " attente ", g.get("_attente"))
			if mode == 0 and coups.size() >= 3 or mode == 1 and c.parades_nettes - n0 + recus >= 4: break
			var l = Alerte.menaces(h)
			if l.is_empty(): calme += 1.0 / 60.0
			else: vu = t if vu < 0 or calme > 0.7 else vu; calme = 0.0
			if mode == 1:
				if not c.parade and not l.is_empty() and l[0][2] < 0.2: c.parer(); lache = t + 0.35
				elif c.parade and t > lache and (l.is_empty() or l[0][2] > 0.45): c.parade = false
			if c.pv < pv - 0.01:
				if mode == 0: coups.append(snappedf(t - vu, 0.01) if vu >= 0 else -1.0)
				elif c.parade: pass                          # arrêté aux deux tiers par la garde
				else: recus += 1; if OS.has_environment("MANQUES"): print("    reçu : garde levée ", c.parade, " depuis ", snappedf(c._parade_t, 0.01), " fenêtre ", c._parade_fenetre, " alertes ", l.map(func(x): return snappedf(x[2], 0.01)), " numéro ", g.get("_en_numero"), " u ", snappedf(g._nt / maxf(g._nd, 0.01), 0.01) if g is Monstre else 0, " perdu ", snappedf(pv - c.pv, 0.1))
			c.pv = c.pv_max; pv = c.pv; c.reste_t = 99.0
			if mode == 1 and g.get("_etourdi") > 1.0: sonne = 1
		if mode == 1: nettes = c.parades_nettes - n0
		if is_instance_valid(g): g.queue_free()
		for x in get_tree().get_nodes_in_group("menace"): x.queue_free()
		await att(0.3)
	print("  ", esp, " prévenu avant le coup (s) : ", coups, "  parés ", nettes, " reçus malgré la parade ", recus, " étourdi ", sonne)
	v("%s : %d coups, tous annoncés au moins 0,45 s avant" % [esp, coups.size()], coups.size() > 0 and coups.all(func(x): return x >= 0.45))
	v("%s : %d parés sur %d" % [esp, nettes, nettes + recus], nettes > 0 and nettes >= recus * 2)
func regles():
	h.fige = false; h.actif = true; var d = 20.0; c._invuln = 0; c.pv = c.pv_max
	var j = func(): c.pv = c.pv_max; c._invuln = 0.0; c._parade_repos = 0.0; c.parade = false; c.bouclier_pv = 0
	j.call(); h.subir(d, Vector3.ZERO); var plein = c.pv_max - c.pv; v("sans garde : dégâts entiers (%.1f)" % plein, plein > 10)
	j.call(); c.parer(); await att(0.1); var n = c.parades_nettes; h.subir(d, Vector3.ZERO); v("parade nette : aucun dégât", c.pv == c.pv_max and c.parades_nettes == n + 1)
	j.call(); c.parer(); await att(0.6); h.subir(d, Vector3.ZERO); v("garde tenue : deux tiers arrêtés (%.1f)" % (c.pv_max - c.pv), absf((c.pv_max - c.pv) - plein * 0.3) < 0.8)
	j.call(); c.parer(); c.parade = false; await att(0.1); c.parer(); await att(0.15); n = c.parades_nettes; h.subir(d, Vector3.ZERO); v("marteler la touche ne pare pas net", c.parades_nettes == n)
	j.call(); await att(0.3); c.parer(); v("la garde ralentit", c.facteur_vitesse() < 0.5); await att(0.3); v("il prend la pose", h._parade_k > 0.9)
	c.frapper(); v("frapper baisse la garde", not c.parade); await att(1.0)
	for s in [true, false]:
		var e = InputEventKey.new(); e.keycode = KEY_R; e.physical_keycode = KEY_R; e.pressed = s; Input.parse_input_event(e); await att(0.12); v("touche R %s" % ("lève la garde" if s else "relâchée"), c.parade == s)
	await att(1.0)
	for s in [true, false]:
		var e = InputEventJoypadButton.new(); e.button_index = JOY_BUTTON_LEFT_SHOULDER; e.pressed = s; Input.parse_input_event(e); await att(0.12); v("LB %s" % ("lève la garde" if s else "relâchée"), c.parade == s)
	# un tir renvoyé touche celui qui l'a lancé
	j.call(); await att(1.0); var g = naitre("gobelin"); g._vitesse = 0.0; var av = -h.cam.global_basis.z; av.y = 0; var o = h.global_position + av.normalized() * 12.0
	g.global_position = Vector3(o.x, m.gen.hauteur(o.x, o.z) + 0.2, o.z); g.process_mode = 4; var pv = g.pv; var p0 = g.milieu() + (h.global_position - g.global_position).normalized() * 1.2
	Danger.tir(m, p0, (h.global_position + Vector3.UP * 0.9 - p0).normalized() * 14.0, 9.0, h, Color.RED, {"vie": 4.0})
	for i in 200:
		await get_tree().physics_frame; var l = Alerte.menaces(h)
		if not c.parade and not l.is_empty() and l[0][2] < 0.15: c.parer()
		if g.pv < pv: break
	v("un tir paré net repart et touche le tireur (%.0f)" % (pv - g.pv), g.pv < pv and c.pv == c.pv_max)
func photos():
	h.fige = false; h.actif = true
	for q in [["gobelin", 0.75, 3.0], ["sanglier", 0.6, 8.0], ["loup", 0.95, 5.0]]:
		c.parades_nettes = 0; place(); var g = naitre(q[0]); await att(0.5); var a = -h.cam.global_basis.z; a.y = 0; var o = h.global_position + a.normalized().rotated(Vector3.UP, 0.25) * q[2]
		g.global_position = Vector3(o.x, m.gen.hauteur(o.x, o.z) + 0.2, o.z); g._cri = 0; g._n_repos = 0
		if not g._en_numero: g.commencer_numero()
		for i in 90:
			await get_tree().process_frame; var l = Alerte.menaces(h)
			if not l.is_empty() and l[0][1] > 0.4: break
		await photo("alerte_%s_a" % q[0])
		for i in 90:
			await get_tree().physics_frame; var l = Alerte.menaces(h)
			if not l.is_empty() and l[0][2] < 0.25: break
		await photo("alerte_%s_b" % q[0])
		if q[0] != "loup": c.parer(); await att(0.05); await photo("alerte_%s_c" % q[0])
		for i in 40:
			await get_tree().process_frame
			if c.parade_eclat > 0.9: break
		await photo("alerte_%s_d" % q[0]); c.parade = false; g.queue_free(); await att(0.5)
	place(); var z = Danger.zone(m, h.global_position + Vector3(2, 0, -5), 4.0, 2.0, 5.0, h); await att(1.0); await photo("alerte_zone")
	c.parer(); await att(0.5); h.yaw_cam += 2.6; await att(0.3); c.parer(); await photo("garde_devant")
