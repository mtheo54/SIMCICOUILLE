extends "base.gd"
# les mines : entrées posées, galeries traversées à pied, pages, gardien, coffre, sortie. MINE=0..3 ; IMAGES=1 ; TRACE=n : vérifie seulement le tracé de n mondes
func v(n, b): print(("OK   " if b else "FAUX "), n)
func touche(k, oui):
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = oui; Input.parse_input_event(e)
# marche vers un point ; rend vrai s'il y arrive
func aller(q: Vector2, tmax := 9.0) -> bool:
	touche(KEY_W, true); var t := 0.0; var cale := 0.0; var avant = h.global_position
	while t < tmax:
		var b = q - Vector2(h.global_position.x, h.global_position.z)
		if b.length() < 1.6: break
		h.yaw_cam = atan2(-b.x, -b.y); await get_tree().physics_frame; t += 1.0 / 60.0
		cale = cale + 1.0 / 60.0 if h.global_position.distance_to(avant) < 0.02 else 0.0; avant = h.global_position
		if cale > 0.5: touche(KEY_SPACE, true); await get_tree().physics_frame; touche(KEY_SPACE, false); cale = 0.0
	touche(KEY_W, false); return t < tmax
func scenario():
	Monstre.aveugle = true; c.invincible = true
	if OS.has_environment("TRACE"):
		var rates := 0; var essais := 0
		for g in int(OS.get_environment("TRACE")):
			for i in 4:
				var a := Mine.new(); a.monde = m; a.numero = i; var rng := RandomNumberGenerator.new(); rng.seed = (g * 7919) * 7 + i * 131 + 5; var ok := false
				for k in 200:
					essais += 1
					if a._tracer(rng): ok = true; break
				if not ok or a.salles.size() != 9 or a.salles[-1].genre != "fond" or a.tunnels.size() != 8: rates += 1
				a.free()
		v("tracé toujours complet (%.1f essais en moyenne)" % (float(essais) / (4 * int(OS.get_environment("TRACE")))), rates == 0); return
	var id = "mine" + OS.get_environment("MINE"); var g = m.mines
	v("quatre entrées, huit armes plantées", g.lieux.size() == 4 and g.plantees.size() == 8)
	var l = g.lieux[id][0]; print("  ", id, " en ", l, " biome ", m.gen.biome_en(l.x, l.z)); v("dans son biome", m.gen.biome_en(l.x, l.z) == Mines.fiche_de(id).biome)
	var s0 = g.seuil(id); var dir = (s0 - l).normalized(); h.global_position = s0 + dir * 13.0; h.global_position.y = m.gen.hauteur(h.global_position.x, h.global_position.z) + 0.3; h.yaw_cam = atan2(dir.x, dir.z); h.pitch_cam = -0.05; h.sans_lissage(); m.herbe.suivre(h.global_position, true); await att(0.8)
	if OS.has_environment("IMAGES"): await photo("mine_%s_entree" % id)
	v("on marche jusqu'à l'entrée", await aller(Vector2(s0.x, s0.z))); await att(0.1); v("elle propose de descendre", m.interface.invite.contains("DESCENDRE DANS"))
	m.menaces.actif = true; var t0 = Time.get_ticks_msec(); v("on descend", g.agir()); while h.fige or m.envers.occupe or Arene.dedans == null: await att(0.05)
	var a: Mine = Arene.dedans; await att(0.4); print("  descendu en %d ms, %d faces, %d lampes" % [Time.get_ticks_msec() - t0, a.get_child(0).mesh.surface_get_array_len(0) / 3, a._lampes.size()])
	v("neuf salles, trois pages", a.salles.size() == 9 and a._pages.size() == 3); v("les pages sont celles de cette mine", a._pages.all(func(x): return Mines.ou_page(x[1]) == id))
	# la place libre partout sur les galeries
	var bas := 99.0; for t in a.tunnels:
		for x in t[2]: var w = a.en_monde(x); bas = minf(bas, a.plafond(w.x, w.z) - w.y)
	print("  passage le plus bas %.1f m, descente %.0f m" % [bas, -a.salles[-1].y]); v("on passe partout debout", bas > 3.2)
	if OS.has_environment("IMAGES"): await photo("mine_%s_0" % id)
	Engine.time_scale = 2.0 if DisplayServer.get_name() == "headless" else 1.0
	# à pied, par toutes les galeries : de la salle 1 à la dernière, et dans chaque recoin
	var rate := []; var o = Vector2(a.centre().x, a.centre().z); var n := 0
	for k in a.tunnels.size():
		var t = a.tunnels[k]
		if OS.has_environment("IMAGES"):
			h.global_position = a.en_monde(t[2][5]) + Vector3.UP * 0.3; var b = t[2][8] - t[2][5]; h.yaw_cam = atan2(-b.x, -b.y); h.pitch_cam = -0.05; h.sans_lissage(); await att(0.9); n += 1; await photo("mine_%s_%d" % [id, n]); continue
		h.global_position = a.en_monde(a.salles[t[0]].p) + Vector3.UP * 0.3; h.velocity = Vector3.ZERO
		for x in t[2]:
			if not await aller(o + x, 5.0): rate.append([k, h.global_position - a.centre(), x]); break
		var q = h.global_position; if a.profondeur(q.x, q.z) > 0.6 or absf(q.y - a.sol(q.x, q.z)) > 1.2: rate.append(["hors sol", k])
	Engine.time_scale = 1.0
	if not OS.has_environment("IMAGES"):
		v("toutes les galeries se traversent à pied %s" % [rate], rate.is_empty()); v("les trois pages ramassées en passant", a._pages.is_empty() and c.maitrise.trouvailles.size() == 3)
		# foncer dans les murs, sauter au plafond : on ne sort pas de la roche
		var dehors := 0
		for k in 10:
			var s = a.salles[k % 9]; h.global_position = a.en_monde(s.p) + Vector3.UP; h.velocity = Vector3(cos(k * 1.3) * 45, 18, sin(k * 1.3) * 45); touche(KEY_W, true); h.yaw_cam = k * 1.3; await att(0.7); touche(KEY_W, false)
			var q = h.global_position; if a.profondeur(q.x, q.z) > 1.6 or q.y < a.sol(q.x, q.z) - 1.0: dehors += 1; print("   dehors ", k, " ", a.profondeur(q.x, q.z), " ", q.y - a.sol(q.x, q.z))
		v("on ne traverse pas la roche", dehors == 0)
	# le gardien
	h.global_position = a.en_monde(a.salles[8].p - a._sens(8) * 13.0) + Vector3.UP * 0.4; h.yaw_cam = atan2(-a._sens(8).x, -a._sens(8).y); h.pitch_cam = -0.08; h.sans_lissage(); await att(2.2)
	if OS.has_environment("IMAGES"): await photo("mine_%s_fond" % id)
	var betes = get_tree().get_nodes_in_group("monstres").filter(func(x): return x.horde == a.garde); var gros = betes.filter(func(x): return x.scale.x > 1.6)
	v("des créatures, et un gardien", betes.size() >= 4 and gros.size() >= 1); v("elles sont sur leurs pattes", betes.all(func(x): return x.global_position.y - a.sol(x.global_position.x, x.global_position.z) < 5.0 and x.global_position.y > a.sol(x.global_position.x, x.global_position.z) - 0.6))
	h.global_position = a._coffre.global_position + a._coffre.global_basis.z * 2.2 + Vector3.UP * 0.3; await att(0.4); v("le coffre attend", not a.agir() and m.interface.invite.contains("GARDIEN"))
	Monstre.aveugle = false; await att(3.0); v("elles attaquent", betes.any(func(x): return is_instance_valid(x) and x.alerte)); Monstre.aveugle = true
	for x in get_tree().get_nodes_in_group("monstres"): c.sorts.toucher(x, 9e6, Vector3.ZERO, x.global_position)
	await att(1.4); h.global_position = a._coffre.global_position + a._coffre.global_basis.z * 2.2 + Vector3.UP * 0.3; await att(0.3); v("le coffre s'ouvre", a.agir()); await att(1.0); v("l'arme est à lui", c.maitrise.trouvailles.has("arme:" + String(a.fiche.arme)))
	if OS.has_environment("IMAGES"): await photo("mine_%s_coffre" % id)
	c.invincible = false; c._invuln = 0; c._sans_coup = 0; c.subir(9e9, Vector3.ZERO); await att(4.4); v("tombé : relevé à l'entrée de la mine", Arene.dedans == a and c.pv > 1 and h.global_position.distance_to(a.depart()) < 3.0); c.invincible = true
	h.global_position = a._cages[1] + Vector3.UP * 0.3; await att(0.3); v("la cage du fond remonte aussi", a.agir()); while is_instance_valid(a): await att(0.05)
	await att(0.5); v("retour devant l'entrée", Arene.dedans == null and not m.en_bas and h.global_position.distance_to(s0) < 6.0 and m._soleil.light_energy > 0.2)
	# une arme plantée
	var nom = g.plantees.keys()[int(OS.get_environment("MINE"))]; var x = g.plantees[nom]; h.global_position = x[0] + Vector3(0, 0.4, 7); h.yaw_cam = 0.0; h.pitch_cam = -0.05; h.sans_lissage(); m.herbe.suivre(h.global_position, true); await att(1.6)
	if OS.has_environment("IMAGES"): await photo("mine_%s_arme" % id)
	h.global_position = x[0] + Vector3(0, 0.6, 2.2); await att(0.5); v("elle propose l'arme (%s)" % nom, m.interface.invite.contains("ARRACHER")); g.agir(); await att(0.5); v("arrachée", g.prise(nom) and not is_instance_valid(x[1]) and g._arme_ici() == "")
	await att(1.0); v("des gardiens veillaient", get_tree().get_nodes_in_group("monstres").any(func(y): return is_instance_valid(y) and y.global_position.distance_to(x[0]) < 40.0))
