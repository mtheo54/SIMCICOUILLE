extends "base.gd"
# mode développeur : vol, voyages, créatures, pouvoirs, panneau, sauvegarde intacte. PART=haut|bas ; IMAGES=1 : captures
var bon := 0; var faux := 0; var im := false
func v(t, x):
	if x: bon += 1; print("OK   ", t)
	else: faux += 1; print("FAUX ", t)
func _ready():
	Partie.dev = true; im = OS.has_environment("IMAGES"); super()
func pas(n):
	for i in n: await get_tree().physics_frame
func touche(k, oui := true):
	var e = InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = oui; Input.parse_input_event(e)
func voyage():
	while m.dev.occupe or m.envers.occupe: await get_tree().process_frame
	await pas(20)
func scenario():
	if OS.get_environment("PART") == "bas": await dessous()
	else: await dessus()
func dessus():
	var d = m.dev
	v("tout est ouvert", c.invincible and c.mana_illimitee and c.maitrise.tout_debloque and h.grappin.debloque())
	var avant = FileAccess.get_file_as_string(Partie.FICHIER); c.tues += 7; c.sauver(); v("rien n'est écrit dans la sauvegarde", FileAccess.get_file_as_string(Partie.FICHIER) == avant)
	var pv = c.pv; c._invuln = 0.0; h.subir(500.0, Vector3.ZERO); v("invincible", c.pv >= pv and h._anim != "tapis")
	# vol, à travers les murs
	touche(KEY_F3); await pas(3); touche(KEY_F3, false); v("F3 fait voler", h.vol)
	h.pitch_cam = 0.5; h.yaw_cam = 0.0; h.force_entree = Vector2(0, 1); var a = h.global_position; await pas(90)
	v("monte où la caméra regarde (%d m)" % (h.global_position.y - a.y), h.global_position.y - a.y > 12.0)
	if im: await photo("dev_vol")
	h.pitch_cam = -1.2; await pas(200); v("ne passe pas sous le sol", h.global_position.y >= m.gen.hauteur(h.global_position.x, h.global_position.z) + 0.3)
	h.force_entree = Vector2.ZERO; d.voler(false); await pas(60); v("atterrit", h.au_sol and not h.vol)
	# voyages du dessus
	var bons = 0
	for b in 7:
		var q = m._trouver(b)
		if q == Vector2.INF: bons += 1; continue
		d.aller_haut(q); await pas(12); bons += int(m.gen.biome_en(h.global_position.x, h.global_position.z) == b and h.global_position.y > m.gen.hauteur(q.x, q.y) - 2.0)
	v("les sept biomes du dessus (%d)" % bons, bons == 7)
	# créatures
	p = Vector2(3.945, 164.228); place(); await pas(10)
	bons = 0
	for e in Monstre.ESPECES:
		d.apparaitre(e, 1); await pas(3)
		var l = get_tree().get_nodes_in_group("monstres").filter(func(x): return x.espece == e); bons += int(l.size() >= 1); d.vider(); await pas(2)
	v("chaque monstre apparaît (%d sur %d)" % [bons, Monstre.ESPECES.size()], bons == Monstre.ESPECES.size())
	Monstre.aveugle = true; d.apparaitre("gobelin", 3); await pas(150)
	var l = get_tree().get_nodes_in_group("monstres"); v("ignoré par les gobelins", l.size() == 3 and not l.any(func(x): return x.alerte))
	Monstre.aveugle = false; await pas(90); v("puis remarqué", l.any(func(x): return is_instance_valid(x) and x.alerte))
	d.figes = true; await pas(5); var ou = l.map(func(x): return x.global_position); await pas(40)
	v("figés", range(l.size()).all(func(i): return l[i].global_position.distance_to(ou[i]) < 0.02))
	d.infos = true
	if im: await pas(5); await photo("dev_creatures")
	d.figes = false; await pas(5); Cible.force = 100.0; l[0].subir(5.0, Vector3.ZERO); v("coups multipliés", l[0].mort or l[0].pv <= 0.0); Cible.force = 1.0; d.vider()
	# panneau
	d.ouvrir(); await get_tree().process_frame; v("le panneau arrête le jeu", get_tree().paused and d.ecran.visible)
	bons = 0
	for i in 5:
		d.ecran.aller(i); d.ecran._viser()
		for k in 12: await get_tree().process_frame
		bons += int(d.ecran._lignes.get_child_count() >= 5)
		if im: await photo("dev_panneau_%d" % i)
	v("cinq onglets remplis", bons == 5)
	# le boss secret n'y figure pas
	var textes = ""
	for i in 5:
		d.ecran.aller(i)
		for n in d.ecran._lignes.get_children(): textes += str(n.get("t")) + str(n.get("nom")) + str(n.get("choix"))
	v("le secret reste secret", not textes.to_lower().contains("lune"))
	if im:
		d.fermer(); m.menu.ouvrir()
		for k in 40: await get_tree().process_frame
		await photo("dev_pause"); m.menu.fermer(); d.ouvrir()
	touche(KEY_ESCAPE); await get_tree().process_frame; await get_tree().process_frame; touche(KEY_ESCAPE, false); v("Échap ferme, sans ouvrir la pause", not d.ecran.visible and not get_tree().paused and not m.menu.visible)
	m.tournee.nuit_forcee = true; await pas(200); v("nuit", m.tournee._nuit > 0.95)
	if im: await photo("dev_nuit")
	m.ecran.regler_rythme(0.25); c.arene.ralentir(0.1); await pas(60); v("ralenti gardé après un effet", is_equal_approx(Engine.time_scale, 0.25)); m.ecran.regler_rythme(1.0)
	print("bilan ", bon, " bons, ", faux, " faux")
func dessous():
	var d = m.dev; var bons = 0
	for i in Plan.LIEUX.size():
		d.aller_bas(d.lieu_bas.bind(i)); await voyage()
		var q = m.envers.to_local(h.global_position); var ok = m.en_bas and Cite.zone(q.x, q.z) == i and absf(q.y - Cite.sol(q.x, q.z)) < 6.0; bons += int(ok)
		if not ok: print("  raté : ", Plan.LIEUX[i][1], " ", q)
		if im and i in [1, 7, 12]: await pas(40); await photo("dev_bas_%d" % i)
	v("les treize lieux du dessous (%d)" % bons, bons == Plan.LIEUX.size())
	bons = 0
	for e in Robot.MODELES:
		d.apparaitre(e, 1); await pas(3); bons += int(get_tree().get_nodes_in_group("monstres").any(func(x): return x.espece == e))
	v("chaque robot apparaît (%d)" % bons, bons == Robot.MODELES.size())
	d.vider()
	for r in m.envers.circuits:
		d.aller_bas(func(): return r.depart() + Vector3.UP * 0.5); await voyage(); print("  ", r.phase, " ", m.envers.to_local(h.global_position).distance_to(r.depart()), " ", r.depart(), m.envers.to_local(h.global_position)); v("au départ de « %s »" % r.nom, r.au_depart(m.envers.to_local(h.global_position)))
	d.aller_bas(d.pres_du_boss.bind("colosse")); await voyage(); await pas(60); print("  ", h.global_position.distance_to(m.envers.rondes.repaires.colosse), " ", m.envers.rondes.boss, m.envers.rondes._vides, m.envers.rondes.actif, m.envers.occupe); v("le colosse est là", m.envers.rondes.boss.has("colosse") or not m.envers.rondes.actif)
	d.voler(true); h.force_entree = Vector2(0, 1); h.pitch_cam = 0.4; await pas(120); h.force_entree = Vector2.ZERO
	v("vole aussi en bas", h.vol and m.envers.to_local(h.global_position).y > Cite.sol(m.envers.to_local(h.global_position).x, m.envers.to_local(h.global_position).z) + 8.0)
	if im: await photo("dev_vol_bas")
	d.voler(false); d.aller_haut(Vector2(0, 32)); await pas(30); v("retour en haut", not m.en_bas and h.au_sol)
	print("bilan ", bon, " bons, ", faux, " faux")
