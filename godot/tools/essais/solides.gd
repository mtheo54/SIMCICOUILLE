extends Node3D
# collisions des modèles de la ville du dessous : ce qu'on voit (couche 2) contre ce qui bloque (couche 1), par rayons à hauteur d'homme
func corps(f, couche, x):
	var b = StaticBody3D.new(); b.collision_layer = couche; b.collision_mask = 0; var s = CollisionShape3D.new(); s.shape = f; b.add_child(s); add_child(b); b.position.x = x
func _ready():
	var noms = []
	for f in DirAccess.get_files_at("res://assets/cite/modeles"):
		if f.ends_with(".glb") or f.ends_with(".glb.import"): var n = f.get_slice(".", 0); if not n in noms: noms.append(n)
	var i = 0; var infos = []
	for n in noms:
		var a = Matieres.modele(n); var x = i * 400.0; i += 1
		var vu = a[0].create_trimesh_shape(); vu.backface_collision = true; corps(vu, 2, x)
		if a[1]: corps(a[1], 1, x)
		infos.append([n, x, a[0].get_aabb(), a[1] != null])
	await get_tree().physics_frame; await get_tree().physics_frame
	var e = get_world_3d().direct_space_state; var mauvais = 0
	for q in infos:
		var bb: AABB = q[2]; var fant = 0; var inv = 0; var tot = 0; var ex = []; var ei = []
		var y0 = maxf(bb.position.y, 0.0)
		for y in [0.45, 0.9, 1.4]:
			if y > bb.end.y: continue
			for axe in 2:
				for s in [-1.0, 1.0]:
					var l0 = bb.position.x if axe == 0 else bb.position.z; var l1 = bb.end.x if axe == 0 else bb.end.z
					var n = clampi(int((l1 - l0) / 0.4), 3, 90)
					for k in n:
						var u = lerpf(l0, l1, (k + 0.5) / n); var dep; var fin
						if axe == 0: dep = Vector3(u, y, (bb.end.z + 2) if s > 0 else (bb.position.z - 2)); fin = Vector3(u, y, (bb.position.z - 2) if s > 0 else (bb.end.z + 2))
						else: dep = Vector3((bb.end.x + 2) if s > 0 else (bb.position.x - 2), y, u); fin = Vector3((bb.position.x - 2) if s > 0 else (bb.end.x + 2), y, u)
						dep.x += q[1]; fin.x += q[1]
						var hv = e.intersect_ray(PhysicsRayQueryParameters3D.create(dep, fin, 2)); var hc = e.intersect_ray(PhysicsRayQueryParameters3D.create(dep, fin, 1))
						var dv = dep.distance_to(hv.position) if hv else 1e6; var dc = dep.distance_to(hc.position) if hc else 1e6
						if dv > 1e5 and dc > 1e5: continue
						tot += 1
						if dv < dc - 0.35: fant += 1; if ex.size() < 1: ex.append([(hv.position - Vector3(q[1], 0, 0)).snappedf(0.1), snappedf(minf(dc - dv, 99), 0.1)])
						if dc < dv - 0.35: inv += 1; if ei.size() < 1: ei.append([(hc.position - Vector3(q[1], 0, 0)).snappedf(0.1), snappedf(minf(dv - dc, 99), 0.1)])
		var pf = 100.0 * fant / maxf(tot, 1); var pi_ = 100.0 * inv / maxf(tot, 1)
		if pf > 6 or pi_ > 6: mauvais += 1; print("%-16s taille %s  traversé %d %%  invisible %d %%  %s %s %s" % [q[0], bb.size.snappedf(0.1), pf, pi_, "" if q[3] else "SANS FORME", ex, ei])
	print("bilan ", infos.size() - mauvais, " bons, ", mauvais, " faux"); get_tree().quit()
