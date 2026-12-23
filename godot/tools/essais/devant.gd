extends "base.gd"
# un objet entre la caméra et le héros devient une trame de points. LIEU=haut|bas ; TEMPS=1 : durée d'une image à trois endroits
func _ready():
	Partie.dev = true; super()
func scenario():
	h.fige = false; h.actif = true; m.interface.modulate.a = 0.0; Monstre.aveugle = true
	var bas = OS.get_environment("LIEU") == "bas"; var e = m.envers
	if bas: await e.batir(); e.entrer(); await att(1.0)
	if OS.has_environment("TEMPS"): await temps(bas, e); return
	if OS.has_environment("OBJETS"): await objets(e); return
	var es = h.get_world_3d().direct_space_state; var g = RandomNumberGenerator.new(); g.seed = int(OS.get_environment("GRAINE")) if OS.has_environment("GRAINE") else 5; var n = 0; var t0 = Time.get_ticks_msec()
	while n < 4 and Time.get_ticks_msec() - t0 < 50000:
		var o
		if bas: var x = g.randf_range(-160, 160); var z = g.randf_range(-700, -10); o = Vector3(x, Envers.FOND + Cite.sol(x, z), z)
		else: var a = g.randf() * TAU; var r = g.randf_range(15, 170); o = Vector3(cos(a) * r, m.gen.hauteur(cos(a) * r, sin(a) * r), sin(a) * r)
		if es.intersect_ray(PhysicsRayQueryParameters3D.create(o + Vector3.UP * 80, o + Vector3.UP * 1.0, 1)): continue      # à ciel ouvert
		# un objet mince près d'ici ?
		var ok = false; var yaw = 0.0
		for i in 12:
			yaw = i * TAU / 12.0; var d = Vector3(sin(yaw), 0, cos(yaw)); var c0 = o + Vector3.UP * 1.5
			var q = PhysicsRayQueryParameters3D.create(c0, c0 + d * 4.4, 1); var a1 = es.intersect_ray(q)
			q = PhysicsRayQueryParameters3D.create(c0 + d * 4.4, c0, 1); var b1 = es.intersect_ray(q)
			var s = es.intersect_ray(PhysicsRayQueryParameters3D.create(c0, c0 + Vector3.DOWN * 4, 1))
			if a1 and b1 and s and a1.position.distance_to(b1.position) < 2.3 and a1.position.distance_to(c0) > 1.0: ok = true; o = s.position; break
		if not ok: continue
		h.arreter_tout() if h.has_method("arreter_tout") else null
		h.global_position = o + Vector3.UP * 0.1; h.velocity = Vector3.ZERO; h.yaw_cam = yaw; h.pitch_cam = -0.2; h._cap = yaw + PI
		if not bas: m.herbe.suivre(h.global_position, true)
		await att(0.6)
		if h._travers and h.global_position.distance_to(o) < 1.0:
			await photo("devant_%s_%d" % ["bas" if bas else "haut", n]); n += 1
	print("trouvés ", n)
func temps(bas, e):
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	for q in ([[0, -60], [0, -330], [-430, -500]] if bas else [[3.9, 164], [0, 30], [90, 60]]):
		h.arreter_tout() if h.has_method("arreter_tout") else null
		h.global_position = Vector3(q[0], (Envers.FOND + Cite.sol(q[0], q[1]) if bas else m.gen.hauteur(q[0], q[1])) + 1.0, q[1]); h.velocity = Vector3.ZERO; h.yaw_cam = 0.3; await att(3.0)
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true); var s = 0.0; var k = 0; await att(0.3)
		for i in 120: await get_tree().process_frame; s += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()); k += 1
		print("  carte graphique ", q, " : ", snappedf(s / k, 0.01), " ms")
func objets(e):
	var es = h.get_world_3d().direct_space_state
	for nom in OS.get_environment("OBJETS").split(","):
		var me = Matieres.modele(nom)[0]; var fait = false; var vus = 0
		for n in e.cite.find_children("*", "MultiMeshInstance3D", true, false):
			if fait or n.multimesh.mesh != me or n.get_parent() is Circulation: continue
			for i in n.multimesh.instance_count:
				var t = n.global_transform * n.multimesh.get_instance_transform(i); var b = t * me.get_aabb(); vus += 1
				for k in 8:
					var yaw = k * TAU / 8; var d = Vector3(sin(yaw), 0, cos(yaw)); var ce = b.get_center(); ce.y = b.position.y
					var o = ce - d * (absf(d.x) * b.size.x * 0.5 + absf(d.z) * b.size.z * 0.5 + 0.7)
					if absf(o.y - (Envers.FOND + Cite.sol_net(o.x, o.z))) > 0.4: continue
					if es.intersect_ray(PhysicsRayQueryParameters3D.create(o + Vector3.UP * 60, o + Vector3.UP * 1.0, 1)): continue
					h.arreter_tout(); e._remettre(); h.global_position = o + Vector3.UP * 0.2; h.velocity = Vector3.ZERO; h.yaw_cam = yaw; h.pitch_cam = -0.1; h._cap = yaw + PI; await att(0.5)
					if h._travers: await photo("objet_" + nom); fait = true; break
				if fait or vus > 25: break
		print(nom, " ", "vu à travers" if fait else "non", " sur ", vus)
