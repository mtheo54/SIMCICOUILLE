extends "base.gd"
# Tous les skates : une photo de trois quarts par classe, en roulant. Images skate_<classe>. QUI=classe,classe  VUE=dos|cote
var cam: Camera3D
func scenario():
	m.interface.visible = false; m.interface.process_mode = 4; m.messages.visible = false; m.herbe.visible = false; m.menaces.actif = false; c.invincible = true
	cam = Camera3D.new(); cam.fov = 38; add_child(cam)
	if m.familier: m.familier.visible = false
	var qui = OS.get_environment("QUI").split(",") if OS.has_environment("QUI") else Specialites.LISTE.keys()
	var de = {"dos": Vector3(-1.9, 1.5, -2.9), "cote": Vector3(3.6, 0.8, 0.0), "pres": Vector3(1.3, 0.85, 1.7)}.get(OS.get_environment("VUE"), Vector3(2.1, 1.15, 2.7))
	for k in qui:
		p = Vector2(0, 20); place(); h.changer_classe(k); await att(0.3)
		h.skate.monter(); h.skate.cap = 0.0; h.skate.vit = 0.0; await att(0.9)
		cam.global_position = h.global_position + de; cam.look_at(h.global_position + Vector3.UP * (0.25 if OS.get_environment("VUE") == "pres" else 0.75)); cam.make_current(); cam.reset_physics_interpolation(); await get_tree().process_frame
		await photo("skate_" + k); h.skate.descendre(); await att(0.1)
	print("fini")
