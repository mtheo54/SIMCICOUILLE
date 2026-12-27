extends "base.gd"
# Un objet avant et après Leger.souder, côte à côte : l'image doit être la même (QUOI=noms séparés par des virgules)
func scenario():
	m._soleil.shadow_enabled = true
	var l: Array = OS.get_environment("QUOI").split(",") if OS.has_environment("QUOI") else ["ile_flottante", "pilier_ruine", "arche_ruine", "totem_gobelin", "autel", "cristaux", "champi_geant", "champi_geant_t", "oiseau", "mouton", "renard", "cerf"]
	var o := Vector3(3000, 400, 3000); var k := 0; var cam := Camera3D.new(); m.add_child(cam); cam.fov = 35.0
	for nom in l:
		var deux := []
		for apres in 2:
			var ch := "res://assets/faune/%s.glb" % nom; if not ResourceLoader.exists(ch): ch = m._scene(nom).resource_path
			var n: Node3D = load(ch).instantiate(); m.add_child(n); n.global_position = o + Vector3(0, 0, 300.0 * k); Toon.appliquer(n, 0.02, false)
			var b := AABB(); for mi in n.find_children("*", "MeshInstance3D", true, false): var q: AABB = mi.global_transform * mi.get_aabb(); b = q if b.size == Vector3.ZERO else b.merge(q)
			if apres: Leger.souder(n)
			cam.global_position = b.get_center() + Vector3(0.6, 0.35, 1.0).normalized() * b.size.length() * 1.7; cam.look_at(b.get_center()); cam.make_current()
			m.interface.get_parent().visible = false; RenderingServer.global_shader_parameter_set("contour_portee", 120.0)
			for j in 8: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			deux.append(get_viewport().get_texture().get_image()); n.queue_free(); await get_tree().process_frame
		var a: Image = deux[0]; var c: Image = deux[1]; var pire := 0.0; var som := 0.0; var nb := 0
		for y in range(0, a.get_height(), 2): for x in range(0, a.get_width(), 2):
			var p1 := a.get_pixel(x, y); var p2 := c.get_pixel(x, y); var e: float = maxf(absf(p1.r - p2.r), maxf(absf(p1.g - p2.g), absf(p1.b - p2.b))); som += e; nb += int(e > 0.04)
		var tot := Image.create(a.get_width(), a.get_height() / 2, false, a.get_format()); a.shrink_x2(); c.shrink_x2(); tot.blit_rect(a, Rect2i(Vector2i.ZERO, a.get_size()), Vector2i.ZERO); tot.blit_rect(c, Rect2i(Vector2i.ZERO, c.get_size()), Vector2i(a.get_width(), 0))
		tot.save_png("res://tools/essais/captures/pareil_%s.png" % nom); print("PAREIL %-16s %d points différents" % [nom, nb]); k += 1
	print("capture fini")
