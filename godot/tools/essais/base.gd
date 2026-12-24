extends Node
var m; var c; var h; var p; var dos
const R = preload("res://scripts/arene/runes.gd")
func att(t): await get_tree().create_timer(t).timeout
func photo(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dos.path_join(n + ".png"))
	print("capture ", n)
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dos="): dos = a.substr(6)
	DirAccess.make_dir_recursive_absolute(dos)
	if OS.has_environment("VITE"): Qualite.charger(); Qualite.niveau = 0
	Arene.actives = OS.has_environment("ARENES")      # sinon les boss du monde se battent sur place, comme à plusieurs
	Partie.graine = 1234; Partie.duo = ["magicien", "combattant"]; Partie.classe = "magicien"
	m = load("res://scenes/monde.tscn").instantiate()
	add_child(m)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	c = m.combat; h = m.heros
	m.menaces.actif = false
	p = Vector2(3.945, 164.228)
	place()
	m.herbe.suivre(h.global_position, true)
	await att(0.5)
	if OS.has_environment("VITE"): get_viewport().scaling_3d_scale = 0.4; m.herbe.visible = false
	await scenario()
	get_tree().quit()
func place(yaw := 0.0):
	h.global_position = Vector3(p.x, m.gen.hauteur(p.x, p.y) + 0.2, p.y); h.velocity = Vector3.ZERO
	h.yaw_cam = yaw; h.pitch_cam = -0.12; h._cap = yaw + PI
func scenario(): pass
func sort(nom):
	c.grilles[0] = R.grille_de(nom); c.recompiler(); c.choisir(0)
