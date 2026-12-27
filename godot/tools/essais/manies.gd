extends "base.gd"
# Une planche de gestes : PART=noms | fkc
func scenario():
	m.interface.visible = false; m.herbe.visible = false; m.messages.visible = false; h.global_position += Vector3(0, 0, 60); h.actif = false
	var cam = Camera3D.new(); cam.fov = 30; add_child(cam); var y0: float = 80.0
	var sol = MeshInstance3D.new(); sol.mesh = PlaneMesh.new(); sol.mesh.size = Vector2(80, 80); add_child(sol); sol.global_position = Vector3(0, y0, 0); cam.make_current()
	var l := []; for k in Manies.DE: for g in Manies.DE[k][0] + [Manies.DE[k][1]]: if not l.any(func(x): return x[1] == g): l.append([k, g])
	for g in ["tete", "baille", "telephone_agace"]: l.append(["passant", g])
	var n := []
	for i in l.size():
		var k: String = l[i][0]; var x = Habitant.new().preparer(k, {"nom": "", "modele": k, "couleur": Color.WHITE, "fichier": "res://assets/monde/%s.glb" % k if k in ["gerard", "employe_fkc"] else "res://assets/habitants/%s.glb" % k, "posture": {"gerard": "mefiant", "employe_fkc": "seau_en_main"}.get(k, "droit")}, m.gen)
		add_child(x); x.global_position = Vector3((i % 13 - 6) * 1.5, y0, (i / 13) * 3.0 - 4); n.append(x)
	cam.global_position = Vector3(0, y0 + 9, 26); cam.look_at(Vector3(0, y0 + 0.4, 0.4))
	for q in 2:
		for i in l.size(): n[i]._pose = {}; n[i]._poser(Manies.poser(l[i][1], [0.3, 0.62][q], 1.0, Postures.pose(n[i].posture, 1.0, 0.3)))
		await att(0.2); cam.make_current(); await photo("manies_%d" % q)
