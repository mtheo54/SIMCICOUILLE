extends Node3D
# les quatre héros sur un tapis roulant : repos, marche, course, saut, sort en courant, arrêt. PAS=n : une image sur n
func _ready():
	var dos = "."
	for a in OS.get_cmdline_user_args(): if a.begins_with("--dos="): dos = a.substr(6)
	var pas = maxi(1, int(OS.get_environment("PAS")))
	var we = WorldEnvironment.new(); var e = Environment.new(); var ciel = Sky.new(); var sm = ProceduralSkyMaterial.new(); sm.sky_top_color = Color(0.26, 0.5, 0.92); sm.sky_horizon_color = Color(0.72, 0.84, 0.96); sm.ground_horizon_color = Color(0.72, 0.84, 0.96)
	ciel.sky_material = sm; e.background_mode = Environment.BG_SKY; e.sky = ciel; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = 0.5; we.environment = e; add_child(we)
	var so = DirectionalLight3D.new(); so.rotation = Vector3(-0.8, 0.6, 0); so.shadow_enabled = true; so.directional_shadow_max_distance = 30; add_child(so)
	var bandes = Node3D.new(); add_child(bandes)
	for i in 40:
		var b = MeshInstance3D.new(); b.mesh = BoxMesh.new(); b.mesh.size = Vector3(1.0, 0.1, 30); var m = StandardMaterial3D.new(); m.albedo_color = Color(0.42, 0.66, 0.3) if i % 2 else Color(0.37, 0.6, 0.27); b.material_override = m; b.position = Vector3(i - 20, -0.05, 0); bandes.add_child(b)
	var cam = Camera3D.new(); add_child(cam); get_viewport().msaa_3d = Viewport.MSAA_4X
	var L = []
	for i in 4:
		var h = load("res://scripts/monde/heros.gd").new(); h.classe = h.CLASSES[i]; add_child(h); h.set_physics_process(false); h.set_process(false); h.set_process_unhandled_input(false)
		var cc = Camera3D.new(); h.add_child(cc); h.preparer(null, cc); h.position = Vector3((i - 1.5) * 1.9, 0, -(i % 2) * 0.6); h.rotation.y = PI / 2; L.append(h)
	cam.make_current(); cam.fov = 24; cam.position = Vector3(2.6, 2.1, 10.5); cam.look_at(Vector3(0, 1.0, 0))
	var vy = 0.0; var y = 0.0; var x = 0.0; var img = 0
	for k in 60 * 9:
		var t = k / 60.0; var v = 0.0
		if t > 1.0: v = lerpf(0.0, 2.2, clampf((t - 1.0) * 3, 0, 1))
		if t > 2.8: v = lerpf(2.2, 11.0, clampf((t - 2.8) * 1.6, 0, 1))
		if t > 7.9: v = lerpf(11.0, 0.0, clampf((t - 7.9) * 4, 0, 1))
		if k == 290: vy = 9.6
		if y > 0 or vy > 0:
			vy -= 27.0 / 60; y += vy / 60
			if y <= 0:
				y = 0; vy = 0
				for h in L: h._anim_en("atterrissage"); h._atterri = 0.3
		x = fmod(x + v / 60.0, 2.0); bandes.position.x = -x
		for h in L:
			h._t += 1.0 / 60; h._anim_t += 1.0 / 60; h.au_sol = y <= 0; h.velocity = Vector3(0, vy, 0); h._vitesse_plate = v; h.position.y = y; h._cap = 0.0
			if k == 380: h.incanter("jet", 3)
			if k > 380 and k <= 410: h.geste_progres((k - 380) / 30.0)
			if k == 411: h.lacher_sort()
			h._animer(1.0 / 60, Vector3.ZERO)
		if k % (2 * pas) == 0:
			await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(dos.path_join("c%04d.jpg" % img), 0.92); img += 1
			await get_tree().process_frame
	print("capture ", img); get_tree().quit()
