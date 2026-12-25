extends "base.gd"
# les robots en images dans une rue du dessous : tranquilles, en marche, puis en pleine attaque (QUI=nom,nom)
var cam: Camera3D
func _ready():
	Partie.dev = true; super()
func scenario():
	c.invincible = true; m.dev.aller_bas(m.dev.lieu_bas.bind(0))
	for k in 300: if not m.en_bas or m.envers.occupe: await att(0.1)
	h.fige = false; h.actif = true; m.envers.rondes.vider(); m.envers.rondes.set_process(false); m.envers.rondes.set_physics_process(false); m.interface.visible = false
	h.global_position = m.envers.to_global(Plan.en(0, Plan.VILLES[0][3][1][0], -72.0, 1.0)); h.velocity = Vector3.ZERO; await att(1.0)
	cam = Camera3D.new(); m.add_child(cam); cam.fov = 50; cam.far = 1500
	for esp in OS.get_environment("QUI").split(",", false):
		var axe = (m.envers.global_basis * Plan.repere(0).basis * Vector3(0, 0, 1)).normalized(); var cote = axe.cross(Vector3.UP)
		var b = m.envers.rondes.apparaitre(esp, h.global_position + axe * 7.0 + Vector3.UP * 0.4, 3); b._attente = 99.0
		var n = 0; var t = 0.0; var att_ = false
		var vues = [0.6, 1.6, 2.6]; var prises = {}
		while t < 9.0 and is_instance_valid(b):
			await get_tree().process_frame; t += get_process_delta_time()
			var p = b.global_position; cam.global_position = p + cote * 5.0 - axe * 4.5 + Vector3.UP * 2.2; cam.look_at(p + Vector3.UP * (1.7 if esp == "echassier" else 0.7)); cam.current = true
			if not vues.is_empty() and t > vues[0]: vues.pop_front(); await photo("robot_%s_%d" % [esp, n]); n += 1; b.alerte = true
			if vues.is_empty() and not att_: att_ = true; b._attente = 0.0
			if att_ and b.action != "" and not prises.has(b.action) and b._at > 0.45: prises[b.action] = 1; await photo("robot_%s_%s" % [esp, b.action])
			if att_ and b.action == "vise" and b._at > 1.02 and not prises.has("feu"): prises["feu"] = 1; await photo("robot_%s_feu" % esp)
		if is_instance_valid(b): b.subir(99999.0, Vector3.BACK)
		await att(0.2)
