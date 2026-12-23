extends "haut.gd"
func scenario():
	for c in get_tree().root.find_children("*", "CanvasLayer", true, false): c.visible = false
	h.visible = false
	var k = 0
	for v in [[Vector3(270, 2.6, -330), Vector3(420, 20, -480)], [Vector3(-60, 2.4, 330), Vector3(-160, 26, 520)], [Vector3(-420, 2.6, 120), Vector3(-560, 18, 60)]]:
		var p = v[0]; var y = p.y; p.y = maxf(m.gen.hauteur(p.x, p.z), GenMonde.NIVEAU_EAU) + y
		h.global_position = p + Vector3(0, 0.5, 8); m.herbe.suivre(p, true); m.arbres.suivre(p); libre(p, Vector3(v[1].x, p.y + v[1].y * 0.25, v[1].z))
		for c in get_tree().root.find_children("*", "CanvasLayer", true, false): c.visible = false
		for i in 3: await get_tree().process_frame
		await photo("h%d" % k); k += 1
