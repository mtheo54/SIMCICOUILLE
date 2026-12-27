extends "base.gd"
# La bête de FURRY : transformation, posture, galop. Images bete_*.
var cam: Camera3D
func vue(n: String, de: Vector3, haut := 0.8) -> void:
	cam.global_position = h.global_position + Basis(Vector3.UP, h._cap) * de; cam.look_at(h.global_position + Vector3.UP * haut); cam.reset_physics_interpolation(); await get_tree().process_frame; await photo("bete_" + n)
func scenario():
	h.changer_classe("furry") if h.has_method("changer_classe") else null
	m.interface.visible = false; m.interface.process_mode = 4; m.herbe.visible = false; m.menaces.actif = false; cam = Camera3D.new(); cam.fov = 42; add_child(cam); cam.make_current(); c.invincible = true
	p = Vector2(0, 20); place(); await att(0.6); cam.make_current()
	if OS.has_environment("TENUE"):
		for t in ["fkc", "gigachat", "banane", "sus"]: h._skin_nom = t; h.changer_classe("furry"); h.activer_loup_garou(9.0); await att(2.4); await vue("t_" + t, Vector3(1.4, 1.2, 3.6))
		return
	await vue("0", Vector3(1.6, 1.2, 2.6)); h.activer_loup_garou(30.0)
	m.messages.visible = false
	for x in [["1", 0.17], ["2", 0.32], ["3", 0.33], ["4", 0.3]]:
		await att(x[1]); print("t ", h.bete.t); await vue(x[0], Vector3(2.2, 1.3, 3.4))
	await att(1.0); await vue("cote", Vector3(4.2, 1.0, 0.2)); await vue("face", Vector3(1.0, 0.9, 3.6)); await vue("dos", Vector3(-1.8, 1.8, -3.4))
	Input.action_press("move_forward") if InputMap.has_action("move_forward") else null
	h.actif = false
	for k in 3:
		h._vitesse_plate = 11.0; h._cap = 0.0
		for j in 9: h.bete._quatre_pattes(11.0, 0.016); h._animer(0.03, Vector3.ZERO)
		await vue("galop%d" % k, Vector3(4.4, 1.0, 0.4))
	h.actif = true; h.fige = true; h._fin_loup_garou()
	for x in [["fin1", 0.1], ["fin2", 0.12], ["fin3", 0.14], ["fin4", 0.25], ["fin5", 0.5]]: await att(x[1]); await vue(x[0], Vector3(2.2, 1.3, 3.4))
