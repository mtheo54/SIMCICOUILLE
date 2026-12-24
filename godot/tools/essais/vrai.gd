extends Node
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	Partie.dev = OS.has_environment("DEV"); Partie.nouvelle = not Partie.dev; Partie.graine = 1234; Partie.duo = ["samourai", "combattant"]; Partie.classe = "samourai"
	var m = load("res://scenes/monde.tscn").instantiate(); add_child(m)
	var t = 0.0; var ev = false
	while t < 45.0:
		await get_tree().create_timer(0.5).timeout; t += 0.5
		var e = m.find_children("*", "Eveil", true, false)
		if not e.is_empty() and not ev: ev = true; print("premier réveil à %.1f s, voile %.1f" % [t, m.envers.voile.k])
		if not m.envers.occupe and not m.heros.fige and e.is_empty(): break
	await get_tree().create_timer(2.0).timeout
	print("main rendue à %.1f s ; éveil joué %s ; niveau %d ; pv %d/%d ; à %.0f m du marché ; soleil %.2f ; vus %s ; chapitre %d ; en bas %s" % [t, ev, m.combat.niveau_heros(), m.combat.pv, m.combat.pv_max, Vector2(m.heros.global_position.x, m.heros.global_position.z).distance_to(Vector2(0, 32)), m._soleil.light_energy, m.trame.vus.keys(), m.trame.n, m.en_bas])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SP") + "/chg/vrai_%s.png" % ("dev" if Partie.dev else "neuf")); get_tree().quit()
