extends "perf.gd"
# le coût de l'écran d'accueil, NIV=0..3
func _ready():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dos="): dos = a.substr(6)
	Qualite.charger(); Qualite.detail = {}; Qualite.niveau = int(OS.get_environment("NIV"))
	add_child(load("res://scenes/accueil.tscn").instantiate()); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true); await mes("accueil", 3.0); get_tree().quit()
