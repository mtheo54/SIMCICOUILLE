extends "base.gd"
# film du mode développeur, 30 images par seconde : PART=haut|bas
var n := 0
func _ready():
	Partie.dev = true; super()
func film(k):
	for i in k:
		await get_tree().physics_frame
		if i % 2 == 0:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(dos.path_join("dv_%s_%04d.jpg" % [OS.get_environment("PART"), n]), 0.9); n += 1
func pas(k):
	for i in k: await get_tree().physics_frame
func scenario():
	var d = m.dev; m.repaires.process_mode = 4
	if OS.get_environment("PART") == "haut":
		d.aller_haut(Vector2(0, 90)); h.yaw_cam = 0.0; await pas(60); d.voler(true); h.pitch_cam = 0.25; h.force_entree = Vector2(0, 1); await film(110)
		h.pitch_cam = -0.25; await film(100); h.force_entree = Vector2.ZERO; d.voler(false)
		p = Vector2(3.945, 164.228); place(); d.infos = true; await pas(50); Monstre.aveugle = true; d.apparaitre("gobelin", 3); await film(120)
		Monstre.aveugle = false; await film(110); d.figes = true; await film(60)
	else:
		d.aller_bas(d.lieu_bas.bind(7))
		while d.occupe or m.envers.occupe: await get_tree().process_frame
		await pas(90); d.infos = true; h.yaw_cam = 0.6; await film(40); d.voler(true); h.force_entree = Vector2(0, 1); h.pitch_cam = 0.35; await film(90)
		for i in 24: h.yaw_cam += 0.045; h.pitch_cam = lerpf(h.pitch_cam, -0.12, 0.1); await film(10)
		h.vol_vitesse = 60.0; await film(160)
	get_tree().quit()
