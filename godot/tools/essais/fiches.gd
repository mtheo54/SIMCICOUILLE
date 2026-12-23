extends Node3D
# planches de référence : fond neutre, bien éclairé. PART = liste d'identifiants
class Cob extends CharacterBody3D:
	func subir(_d, _i = Vector3.ZERO, _p = Vector3.ZERO, _x = null): pass
var cam := Camera3D.new(); var dos = ""; var sol; var lum = []
func boite(n: Node) -> AABB:
	var a = AABB(); var un = true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		if not m.is_visible_in_tree() or m.mesh == null: continue
		var b = m.global_transform * m.mesh.get_aabb()
		if b.size.length() > 900.0: continue
		if un: a = b; un = false
		else: a = a.merge(b)
	return a
func photo(nom):
	for g in get_tree().root.find_children("*", "GPUParticles3D", true, false): g.visible = false
	for g in get_tree().root.find_children("*", "CPUParticles3D", true, false): g.visible = false
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dos.path_join(nom + ".jpg"), 0.94)
func cadrer(c: Vector3, r: float, az: float, haut: float, k := 1.0):
	cam.fov = 32; var d = r / sin(deg_to_rad(16.0)) * k
	cam.position = c + Vector3(sin(az) * cos(haut), sin(haut), cos(az) * cos(haut)) * d; cam.look_at(c); cam.far = d * 6.0; cam.near = maxf(d * 0.01, 0.02)
func tour(n, nom, tete := Vector3.INF, rt := 1.0):
	var a = boite(n); var c = a.get_center(); var r = maxf(a.size.y * 0.5, maxf(a.size.x, a.size.z) * 0.5 * 0.62) * 1.02
	sol.visible = false
	cadrer(c, r, 0.0, 0.06); await photo(nom + "_1face")
	cadrer(c, r, 0.72, 0.12); await photo(nom + "_2trois")
	cadrer(c, r, PI * 0.5, 0.06); await photo(nom + "_3profil")
	if tete != Vector3.INF:
		cadrer(tete, rt, 0.42, 0.02); await photo(nom + "_4tete")
	print("capture ", nom, " ", a.size)
func _ready():
	for a in OS.get_cmdline_user_args(): if a.begins_with("--dos="): dos = a.substr(6)
	var we = WorldEnvironment.new(); var e = Environment.new(); we.environment = e; add_child(we)
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.36, 0.37, 0.39); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.9, 0.93, 1.0); e.ambient_light_energy = 0.75; e.tonemap_mode = Environment.TONE_MAPPER_ACES
	for q in [[Vector3(-0.65, 0.65, 0), 1.5, Color(1, 0.96, 0.9)], [Vector3(-0.3, -1.0, 0), 0.55, Color(0.8, 0.88, 1)], [Vector3(-0.4, 2.8, 0), 0.9, Color(0.85, 0.9, 1)]]:
		var l = DirectionalLight3D.new(); l.rotation = q[0]; l.light_energy = q[1]; l.light_color = q[2]; add_child(l); l.set_meta("e", q[1]); lum.append(l)
	sol = MeshInstance3D.new(); sol.mesh = PlaneMesh.new(); sol.mesh.size = Vector2(3000, 3000); var m = StandardMaterial3D.new(); m.albedo_color = Color(0.3, 0.31, 0.33); m.roughness = 1.0; sol.material_override = m; add_child(sol)
	add_child(cam); cam.current = true
	for id in OS.get_environment("PART").split(","):
		var n; var f = {"yeti": 0.34, "roi_gobelin": 0.5, "chene": 0.5, "kitsune": 0.42, "hydre": 0.5, "colosse": 0.75, "ryu": 0.8, "passant": 1.6, "aventurier": 0.3, "magicien": 0.3}.get(id, 1.0)
		for l in lum: l.light_energy = l.get_meta("e") * f
		e.ambient_light_energy = 0.75 * minf(f, 1.2)
		if id in ["aventurier", "magicien"]:
			n = load("res://scripts/monde/heros.gd").new(); n.classe = id; add_child(n); n.set_physics_process(false); n.set_process(false); n.set_process_unhandled_input(false)
			var cc = Camera3D.new(); n.add_child(cc); n.preparer(null, cc); cam.make_current(); n.rotation.y = 0.0
			for k in 60:
				n._t = 3.0 + k / 60.0; n.au_sol = true; n._animer(1.0 / 60.0, Vector3.ZERO)
			await get_tree().process_frame
			var a = boite(n); await tour(n, id, Vector3(0, a.end.y - a.size.y * 0.2, 0), a.size.y * 0.27)
		elif id == "reveil":
			n = Reveil.new(); add_child(n); n.heure = -0.05; await get_tree().process_frame; await tour(n, id, n.position, boite(n).size.y * 0.16)
		elif id == "passant":
			n = Node3D.new(); add_child(n)
			for i in 3:
				var p = Passant.new(); n.add_child(p); p.monter(i, i == 1, false); p.position.x = (i - 1) * 1.2; p.phase = i * 0.8; p.vif = 0.0; p.leve = 1.0 if i != 0 else 0.0; p.animer(0.1)
			await tour(n, id, Vector3(1.2, 1.6, 0), 0.4)
		else:
			var j = Cob.new(); add_child(j); n = Boss.creer(id); n.preparer(id, 1, j); n.maison = Vector3.ZERO; add_child(n); j.position = Vector3(0, 0, 60 if id != "ryu" else 0)
			for i in 3: await get_tree().physics_frame
			n._reveil(); n._cri = 0.0
			if id == "ryu":
				j.position = Vector3(0, 0, 40); n._nouvelle("ronde")
				for i in 200: await get_tree().physics_frame
				n.set_physics_process(false); n._gueule = 0.0; n._enfiler()
				sol.visible = false
				var a = boite(n); var c = a.get_center(); cadrer(c, a.size.length() * 0.27, 0.5, 0.35); await photo("ryu_1corps"); cadrer(c, a.size.length() * 0.27, 2.4, 0.2); await photo("ryu_2corps")
				var z = n.tete.global_basis.z; var az = atan2(z.x, z.z)
				n._gueule = 0.9
				for i in 5: n._enfiler()
				cadrer(n.tete.global_position, 9.0, az + 0.75, 0.05); await photo("ryu_3tete"); cadrer(n.tete.global_position, 9.0, az + 1.5, 0.05); await photo("ryu_4profil"); print("capture ryu ", a.size)
				sol.visible = true
			else:
				n._attente = 99.0
				for i in (110 if id == "hydre" else 25): await get_tree().physics_frame
				n.set_physics_process(false); n.action = ""; n.etat = "combat"
				if n.pantin and id != "colosse":
					for k in 60:
						n._t = 3.0 + k / 60.0; PosesBoss.animer(n, 0.0); n.pantin._physics_process(1.0 / 60.0)
				var a = boite(n); await tour(n, id, Vector3(a.get_center().x, a.end.y - a.size.y * 0.2, a.get_center().z), a.size.y * 0.24)
			j.queue_free()
		n.queue_free(); await get_tree().process_frame
	get_tree().quit()
