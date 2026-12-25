extends "base.gd"
# images des circuits suspendus : la route entre les tours, les téléporteurs, la vue d'en bas
func im(n): for i in n: await get_tree().physics_frame
func vue(nom, oeil: Vector3, but: Vector3, champ := 75.0):
	var cam = Camera3D.new(); m.add_child(cam); cam.far = 4000.0; cam.fov = champ; cam.global_position = oeil; cam.look_at(but); cam.make_current(); await att(0.6); await photo(nom); cam.queue_free(); h.cam.make_current()
func scenario():
	var e = m.envers; e.entrer(); e.arriver(e.cab_depart); e.rondes.actif = false; h.actif = false; await att(2.0)
	var r = e.circuits[0]; var t = e.circuits[1]
	await vue("hauts_seuil", e.to_global(Vector3(0, 2.6, 26)), e.to_global(Vector3(0, 5, 0)))
	await vue("hauts_d_en_bas", e.to_global(Vector3(0, 2.0, 34)), e.to_global(Vector3(20, 120, -120)), 85.0)
	for x in [[r, 40.0], [r, 350.0], [r, 700.0], [r, 1220.0], [r, 1500.0], [t, 60.0], [t, 400.0]]:
		x[0]._placer(x[1], 22.0, true); await im(50); x[0].phase = "pret"; await photo("hauts_%s_%d" % [x[0].id, x[1]]); h.skate.descendre(); x[0].oublier()
	var q = r.hauteurs.descente[1]; await vue("hauts_quai", e.to_global(q + Vector3(8, 6, 40)), e.to_global(q))
	print("tours ", r.hauteurs.nombre, " ", t.hauteurs.nombre)
