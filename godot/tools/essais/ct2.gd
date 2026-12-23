extends "base.gd"
# trajet complet en ascenseur, sorts et armes dans la ville, mort, sauvegarde, qualités, retour
var bon := 0; var faux := 0
func v(t, c):
	if c: bon += 1; print("OK   ", t)
	else: faux += 1; print("FAUX ", t)
func scenario():
	var e = m.envers
	h.global_position = e.gare.global_position + Vector3(0, 0.3, 0); await att(0.3)
	e.descendre(); var t = 0.0; var env0 = false
	while (e.occupe or t < 1.0) and t < 30.0: await att(0.1); t += 0.1; env0 = env0 or h.grav.y.y < -0.9
	v("trajet terminé en %.1f s" % t, not e.occupe and e.visible and m.en_bas)
	v("la gravité s'est retournée puis remise", env0 and h.grav.y.y > 0.99)
	v("debout en bas, libre", not h.fige and h.au_sol and h.global_position.y < -1490)
	v("caméra du héros", get_viewport().get_camera_3d() == h.cam)
	# sorts : chacun des six blesse un robot
	h.global_position = Vector3(-10, Envers.FOND + 0.4, 10); await att(0.4); e.rondes.actif = false
	var r = e.rondes.apparaitre("tisseuse", Vector3(-10, Envers.FOND + 0.3, 1), 20); r.set_physics_process(false)
	await att(0.3)
	var nb = 0
	for k in 6:
		h.yaw_cam = 0.0; h.pitch_cam = -0.06; c.mana = c.mana_max
		if is_instance_valid(r): r.pv = r.pv_max
		c.choisir(k) if c.has_method("choisir") else c.set("choix", k)
		c.lancer() if c.has_method("lancer") else null
		await att(1.8)
		if not is_instance_valid(r) or r.pv < r.pv_max: nb += 1
	print("  sorts qui touchent : ", nb, "/6")
	# mort
	c.pv = 1.0; h.subir(500.0, Vector3.ZERO); await att(5.0)
	print("  après la mort : ", h.global_position, " pv ", c.pv)
	v("relevé en bas après la mort", h.global_position.y < -1000 and c.pv > 1.0)
	# sauvegarde
	e.pris[3] = true; c.sauver()
	var f = FileAccess.get_file_as_string("user://partie.json")
	v("sauvegarde des éclats", f.contains("eclats_cite_3") and f.contains("descente_11"))
	for n in 4:
		Qualite.niveau = n; m.appliquer_qualite(); await att(0.15)
	v("quatre qualités sans erreur", e.env.volumetric_fog_enabled)
	h.global_position = e.cab_village.global_position + Vector3(0, 0.3, 0); await att(0.6)
	v("invite de l'ascenseur", m.interface.invite.contains("VILLAGE"))
	v("agir remonte", e.agir()); t = 0.0
	while (e.occupe or t < 1.0) and t < 30.0: await att(0.1); t += 0.1
	v("revenu au village", not m.en_bas and h.global_position.y > -50 and h.grav.y.y > 0.99)
	print("bilan ", bon, " bons, ", faux, " faux")
