extends Node3D
func _ready():
	var dos = "."
	for a in OS.get_cmdline_user_args(): if a.begins_with("--dos="): dos = a.substr(6)
	var we = WorldEnvironment.new(); var e = Environment.new(); var ciel = Sky.new(); var sm = ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.26, 0.5, 0.92); sm.sky_horizon_color = Color(0.72, 0.84, 0.96); sm.ground_horizon_color = Color(0.72, 0.84, 0.96)
	ciel.sky_material = sm; e.background_mode = Environment.BG_SKY; e.sky = ciel; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_exposure = 0.92; e.tonemap_white = 1.6; we.environment = e; add_child(we)
	var so = DirectionalLight3D.new(); so.rotation = Vector3(-0.72, 0.65, 0); so.light_energy = 1.1; so.light_color = Color(1.0, 0.96, 0.88); so.shadow_enabled = true; so.directional_shadow_max_distance = 120; add_child(so)
	var mi = MeshInstance3D.new(); mi.mesh = PlaneMesh.new(); mi.mesh.size = Vector2(300, 300); var m = StandardMaterial3D.new(); m.albedo_color = Color(0.3, 0.5, 0.2); mi.material_override = m; add_child(mi)
	var cam = Camera3D.new(); add_child(cam); cam.fov = 50; cam.position = Vector3(0, 7.5, 34); cam.look_at(Vector3(0, 4.4, 0)); cam.make_current(); get_viewport().msaa_3d = Viewport.MSAA_4X
	var E = load("res://tools/arbres/especes.gd"); var i = 0; var noms = E.ESPECES.keys() + ["sapin_neige"]
	for n in noms:
		var t0 = Time.get_ticks_msec(); var a = E.arbre(n); add_child(a); if a.get_meshes().is_empty(): a.generate()
		a.position = Vector3((i % 7 - 3) * 6.8, 0, -6 if i < 7 else 7); i += 1
		var nt = 0
		for x in a.get_meshes(): for s in x.mesh.get_surface_count(): nt += x.mesh.surface_get_array_index_len(s) / 3
		print("capture ", n, " ", nt, " triangles ", Time.get_ticks_msec() - t0, " ms")
	for k in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(dos.path_join("a.jpg")); print("capture"); get_tree().quit()
