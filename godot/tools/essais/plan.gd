extends Node
# le plan de la ville du dessous, sans la bâtir : durée du calcul, carte, profils des routes et des circuits
func _ready():
	var t = Time.get_ticks_msec(); Plan.calculer(); print("plan calculé en ", Time.get_ticks_msec() - t, " ms")
	var dos = "user://"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--dos="): dos = a.substr(6)
	var im = Plan.image_carte(); im.resize(im.get_width() * 3, im.get_height() * 3, Image.INTERPOLATE_NEAREST); im.save_png(dos + "/plan.png")
	for i in Plan.routes.size():
		var r = Plan.routes[i]; var pm = 0.0
		for k in r.size() - 1: pm = maxf(pm, absf(r[k + 1].y - r[k].y) / 4.0)
		print("route ", i, " : ", r.size() * 4, " m, de ", int(r[0].y), " à ", int(r[-1].y), ", pente max ", snappedf(pm, 0.01))
	for id in Plan.pistes:
		var p = Plan.pistes[id]; print(id, " ", p.longueur, " m")
		var l = ""
		for i in range(0, p.n, 10):
			l += "%d:(%d,%d) y%.0f h%.0f p%.2f c%.3f | " % [i * 3, p.pos[i].x, p.pos[i].z, p.pos[i].y, p.pos[i].y - Plan.terrain(p.pos[i].x, p.pos[i].z), p.pente[i], p.courbe[i]]
		print(l)
	get_tree().quit()
