extends "base.gd"
# en surface : écart de hauteur entre le sol qu'on voit et celui où l'on marche ; rayon réel des plantes et rochers solides contre leur cylindre
const VU := 1 << 19
func scenario():
	Monstre.aveugle = true
	for mi in m._decor.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh is ArrayMesh and mi.get_parent() == m._decor and mi.is_visible_in_tree() and mi.mesh.get_aabb().size.x > 60.0:
			var b = StaticBody3D.new(); b.collision_layer = VU; b.collision_mask = 0; var s = CollisionShape3D.new(); s.shape = mi.mesh.create_trimesh_shape(); b.add_child(s); add_child(b); b.global_transform = mi.global_transform
	await get_tree().physics_frame; await get_tree().physics_frame
	var es = h.get_world_3d().direct_space_state; var r = RandomNumberGenerator.new(); r.seed = 5; var h0 = [0, 0, 0, 0]; var pire = 0.0; var ou = Vector3.ZERO; var n = 0
	for k in 30000:
		var q = Vector2(r.randf_range(-600, 600), r.randf_range(-600, 600)); var y = m.gen.hauteur(q.x, q.y)
		var v = es.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x, y + 6, q.y), Vector3(q.x, y - 6, q.y), VU)); if v.is_empty(): continue
		var e = v.position.y - y; n += 1
		h0[0 if absf(e) < 0.05 else 1 if absf(e) < 0.15 else 2 if absf(e) < 0.4 else 3] += 1
		if absf(e) > pire: pire = absf(e); ou = v.position
	print("  sol vu contre sol marché : ", n, " points, moins de 5 cm / 15 / 40 / plus : ", h0, " pire ", snappedf(pire, 0.01), " en ", ou)
	for nom in m.SOLIDES:
		var a = Arbres.seul(nom) if Arbres.existe(nom) else m._scene(nom).instantiate(); add_child(a); var rs = []; var haut = 0.0
		for mi in a.find_children("*", "MeshInstance3D", true, false) + ([a] if a is MeshInstance3D else []):
			var g = mi.transform if mi != a else Transform3D.IDENTITY; haut = maxf(haut, (g * mi.mesh.get_aabb()).end.y)
			for f in mi.mesh.get_faces():
				var p = g * f
				if p.y > 0.3 and p.y < 1.7: rs.append(Vector2(p.x, p.z).length())
		rs.sort(); print("  %-16s cylindre %.2f  forme entre 0,3 et 1,7 m : médiane %.2f, max %.2f, haut %.1f" % [nom, m.SOLIDES[nom], rs[rs.size() / 2] if rs else 0.0, rs[-1] if rs else 0.0, haut]); a.queue_free()
