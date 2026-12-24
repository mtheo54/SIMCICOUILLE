extends "base.gd"
# en surface : ce qu'on voit contre ce qui bloque, par rayons à hauteur d'homme, dans la ville, au château et autour. Et ce qui flotte ou s'enfonce.
const VU := 1 << 19
func scenario():
	Monstre.aveugle = true; await att(1.0)
	var noms = {}; var n = 0; var habs = m.habitants
	for mi in m._decor.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.mesh is QuadMesh or mi.mesh is PlaneMesh: continue
		var g = mi.global_transform; var bb = g * mi.mesh.get_aabb()
		if Vector2(bb.get_center().x, bb.get_center().z).length() > 190.0 or bb.size.length() > 400.0: continue
		var f = mi.mesh.create_trimesh_shape()
		if f == null: continue
		f.backface_collision = false
		var b = StaticBody3D.new(); b.collision_layer = VU; b.collision_mask = 0; var s = CollisionShape3D.new(); s.shape = f; b.add_child(s); add_child(b); b.global_transform = g; n += 1
		var x = mi; while x.get_parent() != m._decor and x.get_parent() != null and x.get_parent() != m: x = x.get_parent()
		if x.scene_file_path == "" and "MeshInstance3D" in str(x.name): noms[b.get_instance_id()] = "%s %s %s" % [x.name, bb.position.snappedf(1), bb.size.snappedf(1)]; continue
		noms[b.get_instance_id()] = (x.scene_file_path.get_file() if x.scene_file_path != "" else str(x.name)) + "/" + str(mi.name)
	await get_tree().physics_frame; await get_tree().physics_frame
	var es = h.get_world_3d().direct_space_state; var r = RandomNumberGenerator.new(); r.seed = 5; var fant = {}; var inv = {}; var tot = 0
	for k in 60000:
		var q = Vector2.from_angle(r.randf() * TAU) * 170.0 * sqrt(r.randf()); var y = m.gen.hauteur(q.x, q.y) + [0.45, 0.9, 1.4][k % 3]; var a = r.randf() * TAU
		var de = Vector3(q.x, y, q.y); var vers = de + Vector3(cos(a), 0, sin(a)) * 8.0
		var v = es.intersect_ray(PhysicsRayQueryParameters3D.create(de, vers, VU)); var c = es.intersect_ray(PhysicsRayQueryParameters3D.create(de, vers, 1))
		if v.is_empty() and c.is_empty(): continue
		tot += 1
		var dv = de.distance_to(v.position) if v else 99.0; var dc = de.distance_to(c.position) if c else 99.0
		if dv < dc - 0.35: var i = noms.get(v.collider.get_instance_id(), "?"); if not fant.has(i): fant[i] = [0, v.position.snappedf(0.1)]
		if dv < dc - 0.35: fant[noms.get(v.collider.get_instance_id(), "?")][0] += 1
		if dc < dv - 0.35 and absf(c.normal.y) < 0.5:
			var pa = c.collider.get_parent(); var i = (pa.scene_file_path.get_file() if pa.scene_file_path != "" else str(pa.name)) + "/" + str(c.collider.name); if not inv.has(i): inv[i] = [0, c.position.snappedf(0.1)]
			inv[i][0] += 1
	print("  ", n, " objets, ", tot, " rayons utiles")
	for t in [["traversés", fant], ["invisibles", inv]]:
		var l = t[1].keys(); l.sort_custom(func(a, b): return t[1][a][0] > t[1][b][0])
		for i in l.slice(0, 25): print("  ", t[0], " ", i, " ", t[1][i])
