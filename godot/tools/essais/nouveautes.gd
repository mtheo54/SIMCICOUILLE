extends "gens.gd"
# film des nouveautés (nuit du 24/12/2026) : PART = dialogue | combat | escorte | bas ; à lancer avec --write-movie


func _vers(q: Vector3, plonge := -0.15) -> void:
	var v = q - h.global_position
	h.yaw_cam = atan2(-v.x, -v.z)
	h.pitch_cam = plonge


func scenario() -> void:
	d = m.dialogue
	g = m.habitants
	m.trame.n = Trame.CHAPITRES.size()
	mi = m.missions
	await att(0.6)
	c.niveaux_spe = [8, 8]
	c.calculer_stats(true)
	Monstre.aveugle = true
	match OS.get_environment("PART"):
		"dialogue": await _f_dialogue()
		"combat": await _f_combat()
		"escorte": await _f_escorte()
		"bas": await _f_bas()


func _parler(id: String, choix: String) -> void:
	await pres(id, 2.0)
	await att(0.8)
	await touche(KEY_E)
	await att(3.4)
	await lire()
	await att(1.6)
	await repondre(choix)
	for i in 3:
		await att(2.4)
		if d.visible and d._choix.is_empty():
			await touche(KEY_E)


func _f_dialogue() -> void:
	await _parler("maud", "Mission")
	if d.visible:
		d.fermer()
	await _parler("pip", "Tu voles")
	if d.visible:
		d.fermer()


func _f_combat() -> void:
	Monstre.aveugle = false
	c.duo = ["combattant", "policier"]
	c.calculer_stats(true)
	place()
	var t := 0.0
	var k := 0
	for i in 5:
		var q := Vector3(p.x + (i - 2) * 2.6, 0, p.y - 11.0 - absf(i - 2))
		var x = m.menaces.apparaitre(["slime", "gobelin", "sanglier", "loup", "slime"][i], q, 15, 20.0, ["", "vif", "fer", "", "chef"][i])
		x.alerte = true
	while t < 20.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		var pres_ = null
		var dd := 99.0
		for x in get_tree().get_nodes_in_group("monstres"):
			if x.mort:
				continue
			var e: float = x.global_position.distance_to(h.global_position)
			if e < dd:
				dd = e
				pres_ = x
		c.pv = maxf(c.pv, c.pv_max * 0.35)
		if pres_ == null:
			await att(1.5)
			return
		var v: Vector3 = pres_.global_position - h.global_position
		h.yaw_cam = lerp_angle(h.yaw_cam, atan2(-v.x, -v.z), 0.08)
		var l := Alerte.menaces(h)
		if not c.parade and not l.is_empty() and l[0][2] < 0.2:
			c.parer()
		elif c.parade and (l.is_empty() or l[0][2] > 0.45):
			c.parade = false
		elif t > 2.0 and k == 0 or t > 9.0 and k == 1:
			c.talents.lancer(k)
			k += 1
		elif dd < 2.8 and not c.parade:
			c.frapper()


func _f_escorte() -> void:
	mi.accepter(mi._trouver("anselme_3"))
	var ch: Node3D = mi._charrette
	h.global_position = ch.global_position + Vector3(5.0, 1.0, 5.0)
	_vers(ch.global_position)
	var t := 0.0
	while t < 9.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		var but: Vector3 = ch.global_position + Vector3(4.6, 0, 3.4)
		var w: Vector3 = but - h.global_position
		h.velocity.x = w.x * 1.5
		h.velocity.z = w.z * 1.5
		var v: Vector3 = ch.global_position - h.global_position
		h.yaw_cam = lerp_angle(h.yaw_cam, atan2(-v.x, -v.z), 0.05)
	m.journal.ouvrir()
	m.journal._tourner(1)
	await att(4.0)
	m.journal.fermer()


func _f_bas() -> void:
	c.boss_vaincus = {"roi_gobelin": 1}
	m.envers.entrer()
	m.envers.arriver(m.envers.cab_depart)
	m.envers.rondes.actif = false
	await att(2.4)
	await _parler("mira", "Personne")
	if d.visible:
		d.fermer()
	await _parler("noe", "Lui rendre")
	await att(1.0)
