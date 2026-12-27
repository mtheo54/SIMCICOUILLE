extends "base.gd"
# À-coups et mémoire : durée réelle de chaque image et de chaque pas de physique, en Bas. OU=haut|bas
var pas := []; var tp := 0
func _physics_process(_d): pass
func scenario():
	Qualite.charger(); Qualite.detail = {}; Qualite.niveau = 0; Qualite.o.methode = "auto"; m.appliquer_qualite(); DisplayServer.window_set_vsync_mode(0); Engine.max_fps = 0; m.menaces.actif = true; c._invuln = 9999.0
	print("PIC memoire apres chargement ", OS.get_static_memory_usage() / 1048576, " Mo, pic ", OS.get_static_memory_peak_usage() / 1048576, " Mo, video ", int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / 1048576)
	if OS.get_environment("OU") == "bas":
		var e = m.envers; e.construire(); e.entrer(); e.arriver(e.cab_depart); h.global_position = e.to_global(Vector3(0, Cite.sol(0, -60) + 0.6, -60)); h.velocity = Vector3.ZERO
	await att(3.0)
	var l := []; var t := Time.get_ticks_usec(); var fin := t + 20000000
	while Time.get_ticks_usec() < fin:
		await get_tree().process_frame; var n := Time.get_ticks_usec(); l.append((n - t) / 1000.0); t = n
	var s := l.duplicate(); s.sort(); print("PIC images ", s.size(), " mediane %.1f p99 %.1f max %.1f ms" % [s[s.size() / 2], s[s.size() * 99 / 100], s[-1]])
	var gros := l.filter(func(x): return x > 15.0); print("PIC au-dessus de 15 ms : ", gros.size(), " ", gros.slice(0, 30))
	print("PIC objets ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT), " paires ", Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS), " corps ", Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS), " memoire ", OS.get_static_memory_usage() / 1048576)
