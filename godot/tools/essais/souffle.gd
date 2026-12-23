extends Node3D
# le souffle du ryū, hors du monde. VUE=0 (de loin) | 1 (à hauteur du héros)
class Cob extends CharacterBody3D:
	var coups := 0
	func subir(_d, _i = Vector3.ZERO, _p = Vector3.ZERO, _x = null): coups += 1
func _ready():
	var dos = ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("--dos="): dos = a.substr(6)
	var vue = int(OS.get_environment("VUE")); var N = int(OS.get_environment("N")) if OS.get_environment("N") else 90
	var we = WorldEnvironment.new(); var e = Environment.new(); we.environment = e
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.10, 0.12, 0.17); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.45, 0.52, 0.7); e.ambient_light_energy = 0.55
	e.glow_enabled = true; e.glow_intensity = 0.7; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.fog_enabled = true; e.fog_light_color = Color(0.1, 0.12, 0.17); e.fog_density = 0.004
	add_child(we)
	var l = DirectionalLight3D.new(); l.rotation = Vector3(-0.6, 2.4, 0); l.light_energy = 0.9; l.light_color = Color(0.7, 0.8, 1.0); add_child(l)
	var sol = MeshInstance3D.new(); var pm = PlaneMesh.new(); pm.size = Vector2(400, 400); sol.mesh = pm; var m = StandardMaterial3D.new(); m.albedo_color = Color(0.17, 0.165, 0.17); m.roughness = 0.95; sol.material_override = m; add_child(sol)
	var j = Cob.new(); add_child(j); var c = MeshInstance3D.new(); c.mesh = CapsuleMesh.new(); c.mesh.height = 1.8; c.mesh.radius = 0.35; c.position.y = 0.9; j.add_child(c)
	var b = Boss.creer("ryu"); b.preparer("ryu", 1, j); b.maison = Vector3(0, 0, -30); b.position = b.maison; add_child(b)
	var cam = Camera3D.new(); cam.fov = 55 if vue == 0 else 62; add_child(cam); cam.current = true; cam.far = 600
	for i in 3: await get_tree().physics_frame
	b._reveil(); b._cri = 0.0; b._nouvelle("ronde")
	for i in 150: await get_tree().physics_frame
	b._nouvelle("souffle"); b._at = 0.7
	var n = 0
	for i in N:
		var t = b.tete.global_position
		if vue == 0:
			var mi = (t + j.global_position) * 0.5; var d = (t - j.global_position); d.y = 0; d = d.normalized()
			cam.global_position = mi + d.cross(Vector3.UP) * -46.0 - d * 8.0; cam.global_position.y = 9.0; cam.look_at(mi + Vector3.DOWN * 2.0)
		else:
			var d = (j.global_position - t); d.y = 0; d = d.normalized()
			cam.global_position = j.global_position + d * 13.0 + d.cross(Vector3.UP) * 7.0 + Vector3.UP * 4.5; cam.look_at(t.lerp(j.global_position, 0.45))
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(dos.path_join("s%04d.jpg" % n), 0.92); n += 1
		await get_tree().process_frame
	print("capture ", n, " images, coups ", j.coups, " g ", b._g, " action ", b.action, " tete ", b.tete.global_position)
	get_tree().quit()
