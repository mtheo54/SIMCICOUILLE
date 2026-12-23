extends Node3D
func _ready():
	var dos = "."
	for a in OS.get_cmdline_user_args(): if a.begins_with("--dos="): dos = a.substr(6)
	var we = WorldEnvironment.new(); var e = Environment.new(); var ciel = Sky.new(); var sm = ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.26, 0.5, 0.92); sm.sky_horizon_color = Color(0.72, 0.84, 0.96); sm.ground_horizon_color = Color(0.72, 0.84, 0.96)
	ciel.sky_material = sm; e.background_mode = Environment.BG_SKY; e.sky = ciel; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_exposure = 0.92; e.tonemap_white = 1.6; we.environment = e; add_child(we)
	var so = DirectionalLight3D.new(); so.rotation = Vector3(-0.72, 0.65, 0); so.light_energy = 1.1; so.light_color = Color(1.0, 0.96, 0.88); so.shadow_enabled = true; so.directional_shadow_max_distance = 120; add_child(so)
	var t0 = Time.get_ticks_msec(); var g = GenMonde.new(2024); g.generer(); print("capture gen ", Time.get_ticks_msec() - t0)
	var cam = Camera3D.new(); add_child(cam); cam.fov = 65; cam.make_current(); get_viewport().msaa_3d = Viewport.MSAA_4X
	var h = Herbe.new(); add_child(h); h.rayon = 2; h.densite = 1.0; h.preparer(g)
	var st = SurfaceTool.new(); var vus = {}; var rng = RandomNumberGenerator.new(); rng.seed = 5; var k = 0
	for essai in 6000:
		var p = Vector3(rng.randf_range(-700, 700), 0, rng.randf_range(-700, 700)); var b = g.biome[g.idx(p.x, p.z)]
		if vus.has(b) or not b in [GenMonde.B.PRAIRIE, GenMonde.B.ENCHANTEE, GenMonde.B.MARAIS] or g.pente(p.x, p.z) > 0.25 or g.marque[g.idx(p.x, p.z)] != 0 or g.hauteur(p.x, p.z) < GenMonde.NIVEAU_EAU + 1.5 or g.hauteur(p.x,p.z) > 50 or Herbe._bouquet(p.x, p.z) < 0.8: continue
		vus[b] = p
		if vus.size() == 3: break
	for b in vus:
		var p = vus[b]; p.y = g.hauteur(p.x, p.z)
		st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in 50: for i in 50: for q in [[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]]:
			var x = p.x + (i + q[0] - 25) * 2.0; var z = p.z + (j + q[1] - 25) * 2.0; st.set_normal(Vector3.UP); st.set_color(g.couleur[g.idx(x, z)]); st.add_vertex(Vector3(x, g.hauteur(x, z), z))
		var mi = MeshInstance3D.new(); mi.mesh = st.commit(); var m = StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.roughness = 1; mi.material_override = m; add_child(mi)
		h.suivre(p, true)
		cam.position = p + Vector3(0, 1.9, 4.2); cam.look_at(p + Vector3(0, 0.3, -2))
		cam.position = p + Vector3(0, 2.0, 4.6); cam.look_at(p + Vector3(0, 0.3, -1.5)); cam.fov = 60
		if OS.get_environment("FILMB"):
			if b != int(OS.get_environment("FILMB")): mi.queue_free(); continue
			var bo = MeshInstance3D.new(); bo.mesh = SphereMesh.new(); bo.mesh.radius = 0.4; bo.mesh.height = 0.8; var mb = StandardMaterial3D.new(); mb.albedo_color = Color(0.95, 0.45, 0.2); bo.material_override = mb; add_child(bo)
			for f in 96:
				var q2 = p + Vector3(-5.0 + f * 0.11, 0, sin(f * 0.07) * 1.6); q2.y = g.hauteur(q2.x, q2.z); bo.position = q2 + Vector3.UP * 0.4; h.presser(q2, [], 1.0 / 24)
				await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(dos.path_join("f%03d.jpg" % f), 0.92)
				if f % 40 == 0: print("capture ", f)
		else:
			for q in 7: h.presser(p + Vector3(-2.6 + q * 0.9, 0, -1.0), [], 0.05)
			for f in 3: await get_tree().process_frame
			await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(dos.path_join("h%d.jpg" % k)); k += 1; print("capture ", b)
		mi.queue_free()
	get_tree().quit()
