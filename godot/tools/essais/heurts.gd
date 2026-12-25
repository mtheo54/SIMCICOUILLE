extends "arenes.gd"
# Collisions des boss et de leurs arènes. Pendant un vrai combat : le boss entre-t-il dans un mur, le héros se retrouve-t-il
# coincé, sous le sol, ou dans le corps du boss ? BOSS = liste ; LIEU = arene | place ; SECS = secondes par boss
func corps_de(b) -> Array:
	var l = []
	for x in b.find_children("*", "CollisionShape3D", true, false):
		if x.get_parent() is CollisionObject3D and not x.disabled and x.get_parent().collision_layer != 0: l.append(x)
	return l
func scenario():
	var place = env("LIEU", "arene") == "place"; Arene.actives = not place; m.menaces.actif = false; h.fige = false; c.boss_vaincus.clear(); seed(5); var r = RandomNumberGenerator.new(); r.seed = 5
	for id in env("BOSS", "roi_gobelin,chene,hydre,ver,yeti,kitsune,colosse").split(","):
		var a = null; var b = null
		if place:
			h.global_position = sol_a(m.repaires.lieux[id] + Vector3(0, 0, 14)); await att(0.5); b = m.repaires.vivants.get(id); if not is_instance_valid(b): b = m.repaires.appeler(id)
			await att(0.2); if b.etat == "dort": b._reveil()
		else:
			a = await entrer(id); if a == null: v("%s : entrée" % id, false); continue
			b = await combattre(a)
		var esp = h.get_world_3d().direct_space_state; var n = 0; var bm = 0; var hm = 0; var hb = 0; var sous = 0; var ou = {}; var fini = float(env("SECS", "45")); var t = 0.0; var colle = 0; var pire = 0.0; var der = h.global_position; c.invincible = true
		while t < fini and is_instance_valid(b) and is_inside_tree():
			var v_ = b.global_position - h.global_position; v_.y = 0; var phase = int(t / 5.0) % 3      # fonce dessus, tourne autour, recule
			h.yaw_cam = atan2(-v_.x, -v_.z); h.force_entree = [Vector2(0, 1), Vector2(1, 0.2), Vector2(-0.4, -1)][phase]
			for k in 6: await get_tree().physics_frame
			t += 0.1; n += 1; if not is_instance_valid(b): print("       disparu à %.1f s, héros à %s, son repaire %s, seuil %s" % [t, h.global_position.round(), m.repaires.lieux.get(id), Arene.dedans]); break
			if OS.has_environment("BAVARD") and place: print("       ", h.global_position.distance_to(m.repaires.lieux[id]), " ", b.etat, " ", b.pv, " ", b.global_position.round())
			b.pv = maxf(b.pv, b.pv_max * 0.6) if t < fini * 0.5 else clampf(b.pv, 1.0, b.pv_max * 0.45); c.pv = c.pv_max
			var hors = [h.get_rid()]; var formes = corps_de(b)
			for f in formes: hors.append(f.get_parent().get_rid())
			var q = PhysicsShapeQueryParameters3D.new(); var s = SphereShape3D.new(); s.radius = 0.22; q.shape = s; q.collision_mask = 1; q.exclude = hors; q.transform = Transform3D(Basis.IDENTITY, h.global_position + Vector3.UP * 0.9)
			var x = esp.intersect_shape(q, 1)
			if not x.is_empty(): hm += 1; var cl = "héros dans " + nom_de(x[0].collider); ou[cl] = ou.get(cl, 0) + 1
			if not place and h.global_position.y < a.centre().y - 6.0:        # traversé le sol : il est encore au-dessus de sa tête (tomber du bord est normal)
				var ra = PhysicsRayQueryParameters3D.create(h.global_position + Vector3.UP * 2.0, h.global_position + Vector3.UP * 40.0, 1, hors); ra.hit_back_faces = true; var rr = esp.intersect_ray(ra); if not rr.is_empty() and Vector2(h.global_position.x - a.centre().x, h.global_position.z - a.centre().z).length() < a.R1 - 3.0: sous += 1
			for f in formes:
				var g = f.shape; var ray = g.radius if "radius" in g else 1.0; var haut = g.height if "height" in g else ray * 2.0
				s.radius = ray * 0.6; q.transform = Transform3D(Basis.IDENTITY, f.global_position + Vector3.UP * minf(haut * 0.12, ray)); x = esp.intersect_shape(q, 3)
				x = x.filter(func(y): return not (y.collider is StaticBody3D and y.collider.get_child_count() and y.collider.get_child(0) is CollisionShape3D and y.collider.get_child(0).shape is HeightMapShape3D))
				if not x.is_empty(): bm += 1; var cl = "boss (%s) dans %s" % [b.action if "action" in b else b.etat, nom_de(x[0].collider)]; ou[cl] = ou.get(cl, 0) + 1
				if OS.has_environment("BAVARD") and bm % 6 == 1: print("      ", ((f.global_position - (h.global_position if place else a.centre())) * 1.0).round(), " rayon %.1f, héros porté %s, action %s, morceau %s" % [ray, b.porte_h if "porte_h" in b else "", b.action if "action" in b else "", x[0].collider.position])
				break
				# le héros à l'intérieur du boss
				var ph = h.global_position + Vector3.UP * 0.9; var o = f.global_position; var dy = clampf(ph.y, o.y - haut * 0.5 + ray, o.y + haut * 0.5 - ray) if haut > ray * 2.0 else o.y
				var e = ray - ph.distance_to(Vector3(o.x, dy, o.z)); if e > ray * 0.35 and e > 0.4: hb += 1; pire = maxf(pire, e); break
		h.force_entree = Vector2.ZERO; var k = ou.keys(); k.sort_custom(func(p1, p2): return ou[p1] > ou[p2])
		print("  %-12s %d relevés : boss dans un mur %d, héros dans un mur %d, héros dans le boss %d (%.1f m), héros sous l'arène %d" % [id, n, bm, hm, hb, pire, sous]); for y in k.slice(0, 6): print("       ", y, " : ", ou[y])
		v("%s : ni l'un ni l'autre dans un mur" % id, n > 50 and bm <= n * 0.03 and hm <= n * 0.02 and sous == 0); v("%s : on ne se promène pas dans son corps" % id, hb <= n * 0.12)
		if is_instance_valid(b): b.pv = 1.0; b.subir(b.pv_max * 3.0, Vector3.ZERO, b.milieu())
		if place: await att(3.0)
		else:
			for j in 160: if Arene.dedans != null or m.envers.occupe: await att(0.1)
			if Arene.dedans: Arene.dedans.sortir(); await att(3.0)
func nom_de(o) -> String:
	var p = o.get_parent(); var l = []
	for k in 3:
		if p == null: break
		l.append(p.get_script().get_global_name() if p.get_script() and p.get_script().get_global_name() != &"" else p.name.left(18)); p = p.get_parent()
	var f = o.get_child(0).shape if o.get_child_count() and o.get_child(0) is CollisionShape3D else null
	return "%s [%s %s]" % ["/".join(l), f.get_class() if f else "?", f.size.snapped(Vector3.ONE * 0.1) if f is BoxShape3D else ""]

func sol_a(p: Vector3) -> Vector3: return Vector3(p.x, m.gen.hauteur(p.x, p.z) + 1.0, p.z)
