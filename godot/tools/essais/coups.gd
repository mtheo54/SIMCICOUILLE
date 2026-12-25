extends "base.gd"
# film des mouvements de combat : CLASSE=aventurier|athlete|magicien ; vue de côté, 30 images par seconde ; et contrôles sans image
var bon := 0; var faux := 0; var cam; var n := 0; var cl; var film; var suivi := true
func v(t, x):
	if x: bon += 1; print("OK   ", t)
	else: faux += 1; print("FAUX ", t)
func im(k):
	for i in k:
		await get_tree().physics_frame
		if film and i % 2 == 0:
			if suivi: cam.global_position = h.global_position + Vector3(4.6, 1.7, 0.6); cam.look_at(h.global_position + Vector3(0, 1.0, 0))
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(dos.path_join("coup_%s_%04d.jpg" % [cl, n]), 0.92); n += 1
func scenario():
	cl = OS.get_environment("CLASSE") if OS.has_environment("CLASSE") else "aventurier"; film = OS.has_environment("FILM")
	if cl != h.classe: h.changer_classe(cl) if h.has_method("changer_classe") else m.combat.set("x", 0)
	m.interface.modulate.a = 0.0; m.repaires.process_mode = 4; cam = Camera3D.new(); add_child(cam); cam.fov = 42.0
	if film: cam.make_current()
	await im(30)
	var droit = func(): h.regarder(h.global_position + Vector3(0, 1, 40)); h._cap = 0.0
	var torse0 = h.squelette.get_bone_global_pose(h._idx.torse)
	var ecarts = []; var ang = []
	for k in 3:
		droit.call(); c._coup_t = 0.0; h.coup(k, 0.48 if cl != "athlete" else 0.34); await im(8); ecarts.append(rad_to_deg(torse0.basis.get_rotation_quaternion().angle_to(h.squelette.get_bone_global_pose(h._idx.torse).basis.get_rotation_quaternion()))); ang.append(h._coup_capture); await im(18 if cl != "athlete" else 12)
	print("  buste ", ecarts.map(func(x): return int(x)), " degrés")
	v("trois coups capturés, tous différents du repos", ang.all(func(x): return x) and ecarts.all(func(x): return x > 8.0))
	await im(20); v("reste en garde", h._garde > 0.0); v("revient droit après le tour", absf(h.salto.rotation.y) < 0.01)
	h.touche(30.0); await im(10); v("le coup reçu se voit", h._touche_t < 0.3); await im(26)
	# en courant : les jambes continuent
	Input.action_press("ui_up"); var e = InputEventKey.new(); e.physical_keycode = KEY_W; e.pressed = true; Input.parse_input_event(e); await im(40)
	h.coup(0, 0.48); await im(14); v("frappe en courant sans arrêter les jambes", h._allant > 0.9 and h._coup_poids > 0.5); await im(24)
	# roulade
	h._dash_t = h.DASH_DUREE; h._dash_vit = h._avant() * (h.DASH_DIST / h.DASH_DUREE); h._dash_en_l_air = false; h._anim_en("roulade"); await im(14)
	var bas = h.squelette.get_bone_global_pose(h._idx.hanches).origin.y; v("roulade au ras du sol (bassin à %.2f m)" % bas, h._anim == "roulade" and bas < 0.75); await im(30)
	e = InputEventKey.new(); e.physical_keycode = KEY_W; e.pressed = false; Input.parse_input_event(e); await im(30)
	# vaincu
	var la = h.global_position; suivi = false; c._invuln = 0.0; h._dash_t = 0.0; h.subir(99999.0, Vector3.ZERO); await im(130)
	v("au tapis, sur place", h._anim == "tapis" and h.global_position.distance_to(la) < 1.0 and h.squelette.get_bone_global_pose(h._idx.tete).origin.y < 0.8)
	print("  tête à ", h.squelette.get_bone_global_pose(h._idx.tete).origin.y); await im(180)
	v("reprend au refuge, entier", h._anim != "tapis" and not h.fige and h.global_position.distance_to(la) > 3.0 and c.pv >= c.pv_max)
	print("bilan ", bon, " bons, ", faux, " faux")
