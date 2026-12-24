extends "base.gd"
# le héros marche tout droit contre chaque genre de plante ou de rocher solide : où s'arrête-t-il, et tient-il debout dessus ?
func scenario():
	Monstre.aveugle = true; var vus = {}
	for t in m._troncs:
		if vus.get(t[4], 0) >= 2 or m.gen.pente(t[0], t[1]) > 0.15 or t[3] < GenMonde.NIVEAU_EAU + 1.0: continue
		if m._troncs.any(func(o): return o != t and Vector2(o[0], o[1]).distance_to(Vector2(t[0], t[1])) < 7.0): continue
		vus[t[4]] = vus.get(t[4], 0) + 1
		h.global_position = Vector3(t[0] + 5.5, m.gen.hauteur(t[0] + 5.5, t[1]) + 0.3, t[1]); h.velocity = Vector3.ZERO; await att(0.15)
		var mini = 99.0
		for i in 70: h.global_position.x -= 0.0; h.velocity.x = -5.0; h.move_and_slide(); await get_tree().physics_frame; mini = minf(mini, h.global_position.x - t[0])
		h.global_position = Vector3(t[0], t[3] + 9.0, t[1]); h.velocity = Vector3.ZERO
		await att(1.6)
		print("  %-14s échelle %.2f  arrêté à %.2f m du centre ; posé dessus à %.2f m du sol" % [t[4], t[5].basis.get_scale().x, mini, h.global_position.y - t[3]])
