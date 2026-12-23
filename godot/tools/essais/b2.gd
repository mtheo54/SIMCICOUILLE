extends "b1.gd"
# comportements : chaque numéro touche, squelette qui se recompose, meute, épouvantail regardé
func ok(n, c): print("TEST ", "OK    " if c else "ÉCHEC ", n)
func att(t): await get_tree().create_timer(t).timeout
func _ready():
	var sol := StaticBody3D.new(); var cs := CollisionShape3D.new(); cs.shape = WorldBoundaryShape3D.new(); sol.add_child(cs); add_child(sol)
	var cam := Camera3D.new(); add_child(cam); cam.make_current(); cam.position = Vector3(-6, 2, 0); cam.look_at(Vector3(0, 1, 0))
	var liste: Array = Monstre.NUMEROS.keys()
	if OS.get_environment("PART") != "": liste = liste.slice(9) if OS.get_environment("PART") == "1" else liste.slice(0, 9)
	for esp in liste:
		var tot := 0; var debuts := 0
		for d in [2.8, 3.6, 4.6]:
			j = J.new(); add_child(j); j.position = Vector3(d, 0, 0)
			var m := Monstre.new(); add_child(m); m.preparer(esp, 1, j); m.alerte = true; m._n_repos = 99.0; m._cri = 0.0
			m.commencer_numero()
			for i in 220:
				await get_tree().physics_frame
				if not m._en_numero: break
			if j.recu > 0.0: tot += 1
			if not m._en_numero: debuts += 1
			m.queue_free(); j.queue_free(); await get_tree().process_frame
		ok("%s : numéro touche %d/3, se termine %d/3" % [esp, tot, debuts], tot >= 1 and debuts == 3)
	if OS.get_environment("PART") == "1":
		get_tree().quit(); return
	j = J.new(); add_child(j); j.position = Vector3(30, 0, 0)
	var s := Monstre.new(); add_child(s); s.preparer("squelette", 1, j); s.subir(s.pv, Vector3.RIGHT)
	ok("squelette en tas", s._tas > 0.0 and not s.mort)
	await att(2.6); ok("squelette relevé, PV %d/%d" % [s.pv, s.pv_max], s._tas <= 0.0 and s.pv > 20)
	s.subir(999.0, Vector3.RIGHT); ok("puis vaincu", s.mort)
	var s2 := Monstre.new(); add_child(s2); s2.preparer("squelette", 1, j); s2.subir(9999.0, Vector3.RIGHT); ok("pulvérisé d'un coup", s2.mort)
	j.position = Vector3(12, 0, 0)
	var l1 := Monstre.new(); l1.eveil = 14.0; add_child(l1); l1.preparer("loup", 1, j)
	var l2 := Monstre.new(); l2.eveil = 8.0; add_child(l2); l2.preparer("loup", 1, j); l2.position = Vector3(0, 0, 8)
	await att(0.3); ok("le hurlement appelle la meute", l1.alerte and l2.alerte and l1._cri > 0.0)
	l1.queue_free(); l2.queue_free()
	j.position = Vector3(16, 0, 0)
	var e := Monstre.new(); e.eveil = 30.0; add_child(e); e.preparer("epouvantail", 1, j); await att(1.0)
	var x := e.global_position.x; ok("épouvantail figé sous le regard (%.2f m)" % x, x < 0.1)
	cam.look_at(Vector3(-20, 1, 0)); await att(0.8); ok("il avance quand on se détourne (%.2f m)" % e.global_position.x, e.global_position.x > x + 2.0)
	get_tree().quit()
