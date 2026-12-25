extends "base.gd"
# les bêtes ajoutées le 25/12 en images : tranquilles, éveillées, puis en plein numéro (QUI=nom,nom)
func _ready():
	Partie.dev = true; super()
func scenario():
	c.invincible = true; h.fige = false; h.actif = true
	var qui = OS.get_environment("QUI").split(",", false)
	if qui.is_empty(): qui = PackedStringArray(["chauve_souris", "araignee", "taupe", "abeille", "crabe", "meduse", "mimique"])
	for esp in qui:
		place(); await att(0.3)
		for q in get_tree().get_nodes_in_group("monstres"): q.queue_free()
		var a = -h.cam.global_basis.z; a.y = 0; var o = h.global_position + a.normalized().rotated(Vector3.UP, 0.3) * (3.2 if esp in ["crabe", "meduse"] else 4.5)
		var b = m.menaces.apparaitre(esp, o, 3, 20.0); b._n_repos = 99.0
		await att(0.5); await photo("bete_%s_0" % esp)
		b.alerte = true; await att(1.2); await photo("bete_%s_1" % esp)
		b._armer = 0.0; b._etourdi = 0.0; b._cri = 0.0; b.commencer_numero()
		for u in [0.3, 0.5, 0.62, 0.8]:
			while is_instance_valid(b) and b._en_numero and b._nt / b._nd < u: await get_tree().physics_frame
			await photo("bete_%s_u%d" % [esp, u * 100])
		await att(0.6); b.subir(9999.0, Vector3.BACK); await att(0.5)
