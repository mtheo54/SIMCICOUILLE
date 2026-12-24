extends "base.gd"
# Le portrait du héros, en bas à gauche : chaque classe doit y apparaître (avec --image : il faut une vraie carte graphique).
# PERDU=1 : on efface l'image, comme sur la GTX 1050 où le cadre restait vide ; elle doit revenir toute seule.
func plein() -> float:
	await RenderingServer.frame_post_draw
	var im: Image = m.interface._portrait.get_texture().get_image(); im.resize(58, 58); var n = 0
	for y in 58: for x in 58: n += int(im.get_pixel(x, y).a > 0.5)
	return n / 33.64
func scenario():
	var hud = m.interface; var bon = 0; var tot = 0
	print("première photo : %d %% du cadre" % await plein())
	for x in DirAccess.get_files_at("res://assets/heros"):
		if not x.ends_with(".glb"): continue
		h.classe = x.trim_prefix("heros_").trim_suffix(".glb"); var l = []
		for k in 4: await get_tree().process_frame
		l.append(await plein()); await att(0.3); l.append(await plein())
		if OS.has_environment("PERDU"):
			RenderingServer.viewport_set_clear_mode(hud._portrait.get_viewport_rid(), RenderingServer.VIEWPORT_CLEAR_ALWAYS)
			for n in hud._portrait.get_children(): if n is Node3D: n.visible = false
			hud._portrait.render_target_update_mode = SubViewport.UPDATE_ONCE; await att(0.1); l.append(await plein())
			for n in hud._portrait.get_children(): if n is Node3D: n.visible = true
			await att(2.5); l.append(await plein())
		tot += 1; bon += int(l[-1] > 15.0)
		print("%s  %-14s %s" % ["OK  " if l[-1] > 15.0 else "FAUX", h.classe, l.map(func(z): return "%d %%" % z)])
		await photo("portrait_" + h.classe)
	print("portraits visibles : %d sur %d" % [bon, tot])
