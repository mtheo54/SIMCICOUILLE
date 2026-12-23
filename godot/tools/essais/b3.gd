extends "b1.gd"
# boss : réveil, chaque attaque touche un héros immobile, dégâts partout, rage, mort. env ESP
func ok(n, c): print("TEST ", "OK    " if c else "ÉCHEC ", n)
class H extends J:
	func attirer(v): position += v * 0.1
func _ready():
	var sol := StaticBody3D.new(); var cs := CollisionShape3D.new(); cs.shape = WorldBoundaryShape3D.new(); sol.add_child(cs); add_child(sol)
	var cam := Camera3D.new(); add_child(cam); cam.position = Vector3(0, 20, 40); cam.make_current()
	var so := Sorts.new(); add_child(so)
	for esp in OS.get_environment("ESP").split(","):
		j = H.new(); add_child(j); j.position = Vector3(95, 0, 0)
		var b := Boss.creer(esp); add_child(b); b.preparer(esp, 5, j); b.maison = Vector3.ZERO
		for i in 20: await get_tree().physics_frame
		ok(esp + " dort", b.etat == "dort")
		j.position = Vector3(16, 0, 0); for i in 3: await get_tree().physics_frame
		ok(esp + " se réveille", b.etat == "combat")
		var vues := {}; var der := ""; var recu0 := 0.0
		for i in 60 * 40:
			await get_tree().physics_frame
			j.position = j.position.move_toward(Vector3(16, 0, 0), 0.05)
			var a: String = b.action
			if a != der:
				if der != "" and j.recu > recu0: vues[der] = vues.get(der, 0) + 1
				elif der != "": vues[der] = vues.get(der, 0)
				der = a; recu0 = j.recu
			if i >= 60 * 24 and not b.fureur and b._fragilite() > 0.0: b.pv = b.pv_max * 0.51; b.subir(b.pv_max * 0.03, Vector3.ZERO, b.milieu())
		print("   ", esp, " attaques (fois où elles touchent) ", vues, " reçu ", int(j.recu), " dégâts/coup ", int(b._degats))
		ok(esp + " touche", j.recu > 0); ok(esp + " enragé", b.fureur)
		# souffle d'un sort au contact d'un point éloigné du corps
		var pv0: float = b.pv; var p: Vector3 = b.point_proche(b.global_position + Vector3(0, 3, 30))
		for i in 400:
			if b._fragilite() > 0.0: break
			await get_tree().physics_frame
		p = b.point_proche(b.global_position + Vector3(0, 3, 30)); await get_tree().physics_frame
		so.souffle(p, 3.0, 5.0, 100.0); ok("%s : sort au corps %d dégâts" % [esp, pv0 - b.pv], pv0 - b.pv > 30.0)
		j.position = Vector3(300, 0, 0); for i in 3: await get_tree().physics_frame
		ok(esp + " renonce et récupère", b.etat == "dort" and b.pv == b.pv_max)
		j.position = Vector3(16, 0, 0); for i in 60 * 3: await get_tree().physics_frame
		for i in 400:
			if b._fragilite() > 0.0: break
			await get_tree().physics_frame
		b.subir(1e6, Vector3.ZERO); ok(esp + " vaincu", b.mort)
		for i in 60 * 6: await get_tree().physics_frame
		ok(esp + " disparaît", not is_instance_valid(b)); j.queue_free(); await get_tree().process_frame
	get_tree().quit()
