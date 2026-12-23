extends Node3D
# planche : une espèce, un état, plusieurs instants. env ESP (liste), ETAT (repos|cri|marche|num), N images, PAS secondes
class J extends CharacterBody3D:
	var recu := 0.0
	func subir(d, _i, _p := false): recu += d; return true
var j; var vues := []
func _ready():
	var sol := StaticBody3D.new(); var cs := CollisionShape3D.new(); cs.shape = WorldBoundaryShape3D.new(); sol.add_child(cs); add_child(sol)
	var mi := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(80, 80); mi.mesh = pm
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.45, 0.62, 0.36); mi.material_override = mat; add_child(mi)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.9, 0.6, 0); add_child(l)
	var we := WorldEnvironment.new(); we.environment = Environment.new(); we.environment.background_mode = Environment.BG_COLOR; we.environment.background_color = Color(0.62, 0.75, 0.9)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; we.environment.ambient_light_color = Color(0.8, 0.8, 0.95); we.environment.ambient_light_energy = 0.6; add_child(we)
	var cam := Camera3D.new(); cam.fov = 30; add_child(cam); cam.make_current()
	var etat := OS.get_environment("ETAT"); var n := int(OS.get_environment("N")); var pas := float(OS.get_environment("PAS"))
	for esp in OS.get_environment("ESP").split(","):
		j = J.new(); add_child(j)
		var d: float = {"repos": 60.0, "cri": 6.0, "marche": 55.0, "num": 5.0}[etat]
		j.position = Vector3(d, 0, d * 0.35)
		var m := Monstre.new(); m.eveil = 0.0 if etat == "marche" else 20.0; add_child(m); m.preparer(esp, 1, j)
		var gros := 2.1 if esp == "gardien" else 1.0
		if etat == "num":
			m.alerte = true
			m.set("_eveille", 1.0)
			if m.has_method("commencer_numero"): m.commencer_numero()
		var im := Image.create(n * 300, 300, false, Image.FORMAT_RGB8)
		if etat == "repos": await get_tree().create_timer(1.5).timeout
		if etat == "marche": await get_tree().create_timer(0.8).timeout
		for k in n:
			await get_tree().create_timer(pas).timeout
			var c := (m.global_position if is_instance_valid(m) else Vector3.ZERO) + Vector3.UP * 0.8 * gros
			cam.position = c + Vector3(3.2, 1.4, 6.6) * gros; cam.look_at(c)
			await RenderingServer.frame_post_draw
			var g := get_viewport().get_texture().get_image(); g.convert(Image.FORMAT_RGB8); im.blit_rect(g, Rect2i(0, 0, 300, 300), Vector2i(k * 300, 0))
		im.save_png(OS.get_environment("SC") + "/cap_m/%s_%s.png" % [etat, esp]); print("planche ", etat, " ", esp, " reçu ", j.recu)
		if is_instance_valid(m): m.queue_free()
		j.queue_free()
		await get_tree().process_frame
	get_tree().quit()
