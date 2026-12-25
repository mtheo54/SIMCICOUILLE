extends "arenes.gd"
# Rouler et marcher dans les rues : le skate ne sautille pas tout seul, et l'on entre dans les ascenseurs sans sauter.
# PART=skate_bas|skate_haut|cabines
func _ready():
	if OS.get_environment("PART") != "skate_haut": Partie.dev = true
	super()
func im(n): for i in n: await get_tree().physics_frame
func rouler(p: Vector3, d: Vector2, v: float) -> Array:      # [petits sauts, images au sol, chutes, vitesse perdue]
	var sk = h.skate; if sk.sur: sk.descendre()
	h.global_position = p; h.velocity = Vector3(d.x, 0, d.y) * v; h._cap = atan2(d.x, d.y); h.yaw_cam = atan2(-d.x, -d.y); h.au_sol = true
	sk.monter(); sk.cap = atan2(d.x, d.y); sk.vit = v; await im(20)
	h.force_entree = Vector2(0, 1); var petits = 0; var sol = 0; var air = 0; var haut = 0.0; var chutes = 0
	for i in 220:
		await im(1)
		if sk.etat == "air": air += 1; haut = maxf(haut, h._haut_du_sol())
		else:
			if air > 1 and (air < 42 and haut < 0.9):
				petits += 1; var q = PhysicsRayQueryParameters3D.create(h.global_position + Vector3.UP, h.global_position - Vector3.UP * 2, 1); var c = h.get_world_3d().direct_space_state.intersect_ray(q)
				print("    saut %d images, %.2f m, vit %.0f, n %.2f, %s %s" % [air, haut, sk.vit, sk._n.y, Vector3i(h.global_position), c.collider.get_path().get_concatenated_names().right(60) if c else "?"])
			if sk.etat == "chute": chutes += 1
			air = 0; haut = 0.0; sol += 1
	h.force_entree = Vector2.ZERO; return [petits, sol, int(chutes > 0), sk.vit]
func scenario():
	h.actif = false; m.menaces.actif = false; var r = RandomNumberGenerator.new(); r.seed = 7; var part = env("PART", "skate_bas"); var t = [0, 0, 0]; var n = 0
	if part != "skate_haut":
		m.dev.aller_bas(m.dev.lieu_bas.bind(0)); for k in 300: if not m.en_bas or m.envers.occupe: await att(0.1)
		h.fige = false; m.envers.rondes.vider(); m.envers.rondes.process_mode = Node.PROCESS_MODE_DISABLED
	if part == "cabines":
		for a in [m.envers.cab_depart, m.envers.cab_village, m.envers.cab_retour]:
			for x in [-0.4, 0.0, 0.4]:
				var c0 = a.cabine.global_transform; var o = c0 * Vector3(x, 0.6, 5.0); var d = (c0 * Vector3(x * 0.5, 0, 0) - o).slide(Vector3.UP).normalized()
				if h.skate.sur: h.skate.descendre()
				h.global_position = o + Vector3.UP * 0.6; h.velocity = Vector3.ZERO; h.yaw_cam = atan2(-d.x, -d.z); await im(30); var y0 = h.global_position.y; h.force_entree = Vector2(0, 1); var ok = false
				for i in 150: await im(1); ok = ok or a.dedans(); if ok: break
				h.force_entree = Vector2.ZERO; print("   dehors %.2f, plancher %.2f" % [y0 - c0.origin.y, h.global_position.y - c0.origin.y]); v("on entre à pied dans « %s » (%.1f)" % [a.vers, x], ok)
		return
	var fautes = []
	for k in 60:
		var p: Vector3; var d = Vector2.from_angle(r.randf() * TAU)
		if part == "skate_haut": var q = Vector2.from_angle(r.randf() * TAU) * r.randf_range(10, 300); p = Vector3(q.x, m.gen.hauteur(q.x, q.y) + 0.3, q.y)
		else:
			var l = m.envers.cite.places; var q = l[r.randi() % l.size()][0]; p = m.envers.to_global(q) + Vector3.UP * 0.5
			var g = Vector2(Cite.sol(q.x + 4, q.z) - Cite.sol(q.x - 4, q.z), Cite.sol(q.x, q.z + 4) - Cite.sol(q.x, q.z - 4)); if g.length() > 0.1 and k % 2: d = -g.normalized()
		var x = await rouler(p, d, [9.0, 17.0, 26.0][k % 3]); n += 1; for j in 3: t[j] += x[j]
		if x[0] > 0: fautes.append([x[0], Vector3i(p)])
	print("  %d trajets : %d petits sauts tout seuls, %d s au sol, %d chutes" % [n, t[0], t[1] / 60, t[2]]); fautes.sort_custom(func(a, b): return a[0] > b[0]); print("  pires ", fautes.slice(0, 6))
	v("le skate ne sautille pas (%.1f par minute)" % (t[0] * 3600.0 / maxf(t[1], 1)), t[0] * 3600.0 / maxf(t[1], 1) < 3.0)
