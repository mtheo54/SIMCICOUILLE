extends Node
func _ready():
	var dos = "."
	for a in OS.get_cmdline_user_args(): if a.begins_with("--dos="): dos = a.substr(6)
	add_child(load(ProjectSettings.get_setting("application/run/main_scene")).instantiate())
	for k in 12: await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(dos.path_join("a.jpg")); print("capture"); get_tree().quit()
