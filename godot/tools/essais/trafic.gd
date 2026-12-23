extends Node3D
# la circulation filmée dans la ville, sans le reste du monde
func _ready():
	var dos = ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("--dos="): dos = a.substr(6)
	var we = WorldEnvironment.new(); var e = Environment.new(); we.environment = e
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.05, 0.06, 0.13); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.4, 0.45, 0.75); e.ambient_light_energy = 0.8
	e.glow_enabled = true; e.glow_intensity = 0.6; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.fog_enabled = true; e.fog_light_color = Color(0.07, 0.08, 0.17); e.fog_density = 0.0035; add_child(we)
	var l = DirectionalLight3D.new(); l.rotation = Vector3(-0.9, 0.7, 0); l.light_energy = 0.5; l.light_color = Color(0.6, 0.7, 1.0); add_child(l)
	var c = Cite.new(); add_child(c); c.construire()
	var ci = Circulation.new(); add_child(ci); ci.construire(c.rng)
	get_viewport().disable_3d = true
	while not ci.regle: await get_tree().physics_frame
	get_viewport().disable_3d = false; print("capture : prêt ", Time.get_ticks_msec())
	var cam = Camera3D.new(); cam.fov = 60; cam.far = 1500; add_child(cam); cam.current = true
	for i in 100: ci.rouler(0.2)
	for i in int(OS.get_environment("N")):
		var u = i / 96.0
		ci.rouler(1.0 / 24.0); ci.porter(1.0 / 24.0)
		cam.position = Vector3(20.0 - 4.0 * u, Cite.pente(-300.0) + 34.0, -262.0 - 22.0 * u); cam.look_at(Vector3(-4.0, Cite.pente(-300.0) + 13.0, -390.0))
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(dos.path_join("t%04d.jpg" % i), 0.92); if i < 3: print("capture ", i, " ", Time.get_ticks_msec())
		await get_tree().process_frame
	print("capture trafic"); get_tree().quit()
