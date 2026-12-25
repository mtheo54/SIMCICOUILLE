extends Node3D
# nos poses en images : villageois et citadins côte à côte. PART=0..2 ; COTE=1 de profil
func _ready():
	DirAccess.make_dir_recursive_absolute("res://tools/essais/captures")
	var e = WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0.55, 0.62, 0.7); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color.WHITE; e.environment.ambient_light_energy = 0.7; add_child(e)
	var l = DirectionalLight3D.new(); l.rotation = Vector3(-0.8, 0.6, 0); l.shadow_enabled = true; add_child(l)
	var s = MeshInstance3D.new(); s.mesh = PlaneMesh.new(); s.mesh.size = Vector2(60, 60); add_child(s)
	var cam = Camera3D.new(); cam.fov = 28; add_child(cam); var z = float(OS.get_environment("PRES")) if OS.has_environment("PRES") else 0.0; cam.position = Vector3(z, 1.3, 5.2) if z else Vector3(0, 1.6, 17); cam.look_at(Vector3(z, 1.0, 0))
	var noms = ["droit", "hanche", "dos", "croises", "poches", "telephone", "parle", "ecoute", "salue", "peche", "peche_assis", "assis", "balaie", "bine", "porte", "adosse", "marche0", "marche1", "marche2", "marche3"]
	var part = int(OS.get_environment("PART")); noms = noms.slice(part * 7, part * 7 + 7); if OS.has_environment("SEULS"): noms = Array(OS.get_environment("SEULS").split(","))
	var tourne = 1.2 if OS.has_environment("COTE") else 0.35
	for i in noms.size():
		var x = (i - 3) * 1.75
		var n: String = noms[i]; var p = Postures.marche(int(n.right(1)) * 0.375, 1.0) if n.begins_with("marche") else Postures.pose(n, 1.7, 0.3)
		var c = Citadin.new(); add_child(c); c.monter(i * 3 + part * 11 + 1); c.position = Vector3(x, 0, 1.2); c.rotation.y = tourne; c._poser(p)
		var h = Habitant.new(); add_child(h); h.preparer("p%d" % i, {"nom": "", "modele": "passante" if i % 2 else "passant", "couleur": Color.WHITE, "voix": 300.0}, null); h.position = Vector3(x, 0, -1.4 - 1.6); h.rotation.y = tourne; h._poser(p.duplicate()); h.position.y = 1.9
		var t = Label3D.new(); t.text = n; t.position = Vector3(x, 0.02, 2.2); t.font_size = 48; t.modulate = Color.BLACK; t.rotation.x = -0.6; add_child(t)
	for i in 20: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://tools/essais/captures/postures_%d%s.png" % [part, "c" if OS.has_environment("COTE") else ""]); get_tree().quit()
