extends "base.gd"
# vues à hauteur d'homme en surface : LIEUX = x/z/cap,… ou un nombre tiré au hasard (GR : graine)
func scenario():
	Monstre.aveugle = true; m.interface.visible = false; m.interface.modulate.a = 0.0; h.fige = false; h.actif = true
	var l = []; var r = RandomNumberGenerator.new(); r.seed = int(OS.get_environment("GR")) + 9
	if "/" in OS.get_environment("LIEUX"): for s in OS.get_environment("LIEUX").split(","): l.append(Array(s.split("/")).map(func(x): return float(x)))
	else:
		while l.size() < int(OS.get_environment("LIEUX")):
			var q = Vector2(r.randf_range(-600, 600), r.randf_range(-600, 600))
			if m.gen.hauteur(q.x, q.y) > GenMonde.NIVEAU_EAU + 0.5 and m.gen.pente(q.x, q.y) < 0.6: l.append([q.x, q.y, r.randf() * 360.0])
	for q in l:
		p = Vector2(q[0], q[1]); place(deg_to_rad(q[2])); await att(1.3); print("  lieu ", q, " biome ", m.gen.biome_en(p.x, p.y))
		await photo("bal_%d_%d" % [int(p.x), int(p.y)])
