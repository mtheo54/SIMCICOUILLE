extends Node3D
func _ready():
	var dos = "."
	for a in OS.get_cmdline_user_args(): if a.begins_with("--dos="): dos = a.substr(6)
	var we = WorldEnvironment.new(); var e = Environment.new(); var ciel = Sky.new(); var sm = ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.26, 0.5, 0.92); sm.sky_horizon_color = Color(0.72, 0.84, 0.96); sm.ground_horizon_color = Color(0.72, 0.84, 0.96); sm.sun_angle_max = 8.0
	ciel.sky_material = sm; e.background_mode = Environment.BG_SKY; e.sky = ciel; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_exposure = 0.92; e.tonemap_white = 1.6; we.environment = e; add_child(we)
	var so = DirectionalLight3D.new(); so.rotation = Vector3(-0.72, 0.65, 0); so.light_energy = 1.1; so.light_color = Color(1.0, 0.96, 0.88); add_child(so)
	var mi = MeshInstance3D.new(); mi.mesh = PlaneMesh.new(); mi.mesh.size = Vector2(3000, 3000); var m = StandardMaterial3D.new(); m.albedo_color = Color(0.3, 0.5, 0.2); mi.material_override = m; add_child(mi)
	var cam = Camera3D.new(); add_child(cam); cam.far = 3000; cam.fov = 72; cam.position = Vector3(0, 40, 0); cam.make_current()
	get_viewport().use_taa = OS.get_environment("TAA") == "1"
	var n = load("res://scripts/monde/nuages.gd").new(); add_child(n); n.preparer(we, so); n.regler(int(OS.get_environment("NV")) if OS.get_environment("NV") else 2)
	for c in OS.get_environment("REGL").split(";", false): var kv = c.split("="); n.effet.set(kv[0], float(kv[1]))
	cam.rotation = Vector3(0.3, 2.6, 0)
	for k in 26:
		if k > 9: cam.rotation.y -= deg_to_rad(5.0)
		await get_tree().process_frame
		if k in [9, 14, 20, 25]:
			await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(dos.path_join("n%02d.jpg" % k)); print("capture")
	get_tree().quit()
