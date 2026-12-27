extends "base.gd"
# Les méthodes d'agrandissement, à l'arrêt et en tournant la caméra. OU=haut|bas ; NIV ; METHODES=natif,fsr1,fsr2
func scenario():
	Qualite.charger(); Qualite.detail = {}; Qualite.niveau = int(OS.get_environment("NIV")) if OS.has_environment("NIV") else 2; m.menaces.actif = true; c._invuln = 9999.0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0; RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var ou := OS.get_environment("OU")
	if ou == "bas":
		var e = m.envers; e.construire(); e.entrer(); e.arriver(e.cab_depart); h.global_position = e.to_global(Vector3(0, Cite.sol(0, -60) + 0.6, -60))
	else: p = Vector2(3.9, 164.2); place(0.0)
	h.velocity = Vector3.ZERO; await att(1.0)
	for me in (OS.get_environment("METHODES") if OS.has_environment("METHODES") else "natif,fsr1,fsr2").split(","):
		Qualite.o.methode = me; Qualite.o.taille_rendu = 2; Qualite.o.anticrenelage = 0; m.appliquer_qualite(); var y0 := 0.0; h.yaw_cam = y0; await att(1.2)
		var g := []; var t0 := Time.get_ticks_usec()
		for k in 120: await get_tree().process_frame; g.append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
		var ms := (Time.get_ticks_usec() - t0) / 120000.0; g.sort()
		print("FSR ", me, " verdict ", Materiel.verdict(me), " échelle ", get_viewport().scaling_3d_scale, " mode ", get_viewport().scaling_3d_mode, " | %.1f ips, carte %.2f ms" % [1000.0 / ms, g[60]])
		await photo("fsr_%s_%s_fixe" % [ou, me])
		for k in 40: h.yaw_cam += 0.012; h.force_entree = Vector2(0, 1); await get_tree().process_frame
		await photo("fsr_%s_%s_bouge" % [ou, me]); h.force_entree = Vector2.ZERO; await att(0.3)
	print("capture fini")
