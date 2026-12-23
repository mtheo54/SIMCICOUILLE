extends Node3D
const M := [["Idle",.5],["Walk",0.],["Walk",.25],["Walk",.5],["Jog_Fwd",.0],["Jog_Fwd",.2],["Jog_Fwd",.4],["Sprint",0.],["Sprint",.15],["Sprint",.3],["Sprint",.45],["Jump_Start",.3],["Jump",.3],["Jump_Land",.15],["Roll",.3],["Roll",.6],["Sword_Idle",.3],["Sword_Attack",.2],["Sword_Attack",.4],["Sword_Attack",.7],["Punch_Jab",.25],["Punch_Cross",.3],["Spell_Simple_Idle",.3],["Spell_Simple_Shoot",.15],["Spell_Simple_Shoot",.35],["Swim_Fwd",.5],["Hit_Chest",.15],["Hit_Head",.15],["Idle_Torch",.4],["Death01",1.5]]
func _ready():
	var dos = "."
	for a in OS.get_cmdline_user_args(): if a.begins_with("--dos="): dos = a.substr(6)
	var we = WorldEnvironment.new(); var e = Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.5,0.6,0.75); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.7,0.75,0.9); e.ambient_light_energy = 0.7; we.environment = e; add_child(we)
	var so = DirectionalLight3D.new(); so.rotation = Vector3(-0.8, 0.5, 0); so.shadow_enabled = true; add_child(so)
	var cam = Camera3D.new(); add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 13.5; cam.position = Vector3(0, 0, 30); get_viewport().msaa_3d = Viewport.MSAA_4X
	var m = load("res://assets/heros/mouvements.res"); var i = 0
	var liste = M
	# SEQ=Sword_Attack,Punch_Jab,Roll : dix instants de chaque mouvement, HEROS=aventurier,athlete,athlete
	if OS.has_environment("SEQ"):
		liste = []
		for n in OS.get_environment("SEQ").split(","): for k in 10: liste.append([n, float(m.durees[n]) * (k + 0.5) / 10.0])
	for x in liste:
		var c = (OS.get_environment("HEROS").split(",") if OS.has_environment("HEROS") else ["magicien","aventurier","athlete"])[i / 10]
		var n = load("res://assets/heros/heros_%s.glb" % c).instantiate(); add_child(n); Toon.appliquer(n, 0.012, false)
		n.position = Vector3((i % 10 - 4.5) * 2.4, 2.9 - (i / 10) * 4.2, 0); n.rotation.y = 0.95
		var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]; var p = m.pose(x[0], x[1], false)
		for o in p:
			if o == "bassin": continue
			var k = sk.find_bone(o); var g = sk.get_bone_global_rest(k).basis.orthonormalized()
			sk.set_bone_pose_rotation(k, (sk.get_bone_rest(k).basis * (g.inverse() * Basis(p[o]) * g)).get_rotation_quaternion())
		var h = sk.find_bone("hanches"); sk.set_bone_pose_position(h, sk.get_bone_rest(h).origin + p.bassin * Vector3(0, 1, 0))
		var l = Label3D.new(); l.text = "%s %.2f" % [x[0], x[1]]; l.font_size = 40; l.position = n.position + Vector3(0, -0.35, 1); add_child(l); i += 1
	for k in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(dos.path_join("a.jpg")); print("capture"); get_tree().quit()
