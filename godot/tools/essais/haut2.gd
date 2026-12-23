extends "haut.gd"
func prim(): return "%d k tri, %d appels" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]
func mes(t):
	for k in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw; print("capture ", t, " : ", prim())
func scenario():
	m.interface.visible = false; m.nuages.montrer(false)
	var p = Vector3(300, 0, -340); p.y = m.gen.hauteur(p.x, p.z) + 3.0; h.global_position = p - Vector3.UP * 1.5; m.herbe.suivre(p, true); m.arbres.suivre(p); libre(p, Vector3(100, p.y + 20, -100))
	if OS.get_environment("VUE"):
		print("capture pret ", Time.get_ticks_msec()); await mes("tout"); print("capture ", Time.get_ticks_msec()); await photo("h0"); return
	await mes("tout")
	var L = []
	for e in m._vegetaux:
		if String(e[0].multimesh.mesh.resource_path).contains("arbres/"): L.append(e)
	m.arbres.visible = false; await mes("sans complets")
	for e in L: if e[2] == "loin": e[0].visible = false
	await mes("sans loin")
	for e in L: e[0].visible = false
	await mes("sans aucun")
	m.herbe.visible = false; await mes("ni herbe")
