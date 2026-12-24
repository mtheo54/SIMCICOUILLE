extends "arenes.gd"
# film des nouveautés, 30 images par seconde (à lancer avec --image) : PART=fil|armes|reveil|soleil
var n := 0; var part := ""; var garde := 0.0; var st := 0.0; var tour := 0
func image():
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dos.path_join("fd_%s_%04d.jpg" % [part, n]), 0.92); n += 1
func film(s, b = null, coups := true):
	for i in int(s * 30):
		await get_tree().process_frame
		if b and is_instance_valid(b) and not b.mort: piloter(b, coups)
		await image()
func piloter(b, coups):
	var w = (b.global_position - h.global_position).slide(Vector3.UP); var d = w.length(); var but = atan2(-w.x, -w.z); h.yaw_cam = lerp_angle(h.yaw_cam, but, 0.16); h.pitch_cam = -0.1; c.vise_force = b.milieu(); garde -= 1.0 / 30.0; st -= 1.0 / 30.0
	var l = Alerte.menaces(h)
	if garde < -0.2 and not l.is_empty() and l[0][2] < 0.2: garde = 0.3; c.parer()
	if c.parade:
		if garde <= 0.0: c.parade = false
		return
	if d > c.arme().portee + 1.0: h.velocity += w.normalized() * 2.2
	if not coups: return
	if st <= 0.0 and d < 9.0 and c.attente(c.cle_technique()) <= 0.0: st = 1.3; c.technique(); tour += 1; c.choisir(tour % 6); return
	if d < c.arme().portee + 1.0: c.frapper()
func equiper(id, av, niv := 26):
	c.maitrise.tout_debloque = true
	for cl in [id, av]: c.maitrise.sorts[Combat.cle_arme(cl)] = {"niv": 10, "xp": 0.0}
	c.duo = [id, av]; c.niveaux_spe = [niv, niv]; c.calculer_stats(true); c.recompiler(); c.pv = c.pv_max; h.changer_classe(id)
func scenario():
	part = OS.get_environment("PART"); monter(); c.invincible = true; seed(3)
	match part:
		"fil":
			var t = m.trame; t.n = 2; await att(0.4); var a = 0.0
			while a < 25.0 and (t.fil._tache >= 0 or t.fil.chemin.is_empty()): await att(0.1); a += 0.1
			var l = t.fil.chemin; var i = 14; h.global_position = l[i] + Vector3.UP * 0.4; var d = l[i + 6] - l[i]; h.yaw_cam = atan2(-d.x, -d.z); await att(1.0)
			for k in 260:
				await get_tree().process_frame
				while i < l.size() - 8 and Vector2(l[i].x - h.global_position.x, l[i].z - h.global_position.z).length() < 5.0: i += 1
				var w = (l[i] - h.global_position).slide(Vector3.UP); h.yaw_cam = lerp_angle(h.yaw_cam, atan2(-w.x, -w.z), 0.09); h.pitch_cam = -0.16; h.force_entree = Vector2(0, 1); await image()
		"armes":
			m.repaires.process_mode = 4; Monstre.aveugle = true
			for x in [["athlete", "combattant"], ["samourai", "combattant"]]:
				equiper(x[0], x[1]); place(); await att(0.6)
				for k in 5: var q = h.global_position + Vector3((k - 2) * 2.4, 0, -6.0 - (k % 2) * 2.0); m.menaces.apparaitre("sanglier", q, 30)
				await att(0.4); await film(0.4)
				for k in 4 if x[0] == "samourai" else 3:
					c.choisir(k % 6); c.repos.clear(); c.vise_force = h.global_position + Vector3(-sin(h.yaw_cam), 0.12, -cos(h.yaw_cam)) * 8.0
					for q in 10: c.frapper(); await film(0.1)
					c.repos.clear(); c.technique(); await film(1.4)
				for x2 in get_tree().get_nodes_in_group("monstres"): x2.queue_free()
		"reveil":
			equiper("samourai", "combattant", 24); var a = await entrer("reveil"); var b = await combattre(a); await att(0.6); await film(8.0, b)
			b.pv = b.pv_max * 0.51; b.subir(b.pv_max * 0.03, Vector3.ZERO, b.milieu()); await att(5.0); await film(9.0, b)
		"soleil":
			c.boss_vaincus.lune = 1; equiper("samourai", "combattant"); var a = await entrer("soleil"); await film(0.8); var b = await combattre(a); await film(5.5, b)
			for x in [[1, 7.0], [2, 8.5], [3, 7.0], [4, 9.0]]:
				b._passage_t = 0.0; b._pression = 0.0; b.pv = b.pv_max * float(BossSoleil.PHASES[x[0]].sous) + 5.0; b.subir(60.0, Vector3.ZERO, b.milieu())
				if x[0] == 2: b._attente = 1.6; b.suite = ["zenith", "saut"]
				if x[0] == 3: b._attente = 1.6; b.suite = ["ombres", "triple", "fente"]
				await film(x[1], b)
			b.pv = 5.0; b._passage_t = 0.0; b._pression = 0.0; b.subir(500.0, Vector3.ZERO, b.milieu()); await film(13.0)
	get_tree().quit()
