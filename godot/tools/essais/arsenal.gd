extends Node3D
# les armes : une planche par famille (cinq formes) et une vue tenue en main. FAM=a,b ; TAILLE conseillée 1040x585
func _ready():
	var dos = "."
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dos="): dos = a.substr(6)
	var env = WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0.32, 0.36, 0.5)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color(0.8, 0.8, 0.95); env.environment.ambient_light_energy = 0.7; add_child(env)
	var s = DirectionalLight3D.new(); s.rotation = Vector3(-0.8, 0.6, 0); add_child(s)
	var cam = Camera3D.new(); add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 7.4; cam.position = Vector3(0, 0, 8)
	var fams = Armes.FAMILLES.keys(); var coeurs = Armes.COEURS.keys()
	for i in fams.size():
		for f in 5:
			var p = ModeleArme.faire(fams[i], f, coeurs[(i + f) % coeurs.size()], f == 4)
			for k in 2:
				if p[k] == null: continue
				add_child(p[k])
				var q = Node3D.new(); var cx = -5.7 + (i % 7) * 1.9; var cy = 3.1 - (i / 7) * 3.6 - f * 0.66
				p[k].rotation = Vector3(0, PI * 0.5 - 0.25, 0) if fams[i] not in ["magicien"] else Vector3(0, 0, -PI * 0.5)
				p[k].position = Vector3(cx - 0.45 + 0.35 * k * int(p[0] != null), cy, 0)
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dos.path_join("arsenal.png")); print("OK capture"); get_tree().quit()
