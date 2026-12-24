extends "arenes.gd"
# film des nouveautés, 30 images par seconde (à lancer avec --image) : PART=fil|armes|reveil|soleil|eveil|entree|dos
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
	part = OS.get_environment("PART") + ("_" + OS.get_environment("BOSS") if OS.has_environment("BOSS") else ""); monter(); c.invincible = true; seed(3)
	match OS.get_environment("PART"):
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
		"eveil":
			Partie.dev = true; h.global_position = Vector3(0, m.gen.hauteur(0, 32) + 1.0, 32); var e = Eveil.new(); m.add_child(e); e.jouer(m); var k = 0
			while is_instance_valid(e) and k < 1500:
				k += 1; await get_tree().process_frame
				if k > 50: m.envers._passer = m.envers._passer or (is_instance_valid(e) and e._touche and k % 40 == 0); await image()
			await film(1.0)
		"entree", "colbac":                    # BOSS : l'entrée filmée en entier, puis le combat
			var id = OS.get_environment("BOSS"); equiper("samourai", "combattant"); Arene.entrer(m, id); var k = 0
			while (Arene.dedans == null or m.envers.occupe or h.fige) and k < 1100:
				k += 1; await get_tree().process_frame
				if Arene.dedans and k > 10: await image()
			var a = Arene.dedans; var b = a.boss
			if b is BossGeant: await film(0.6); get_tree().quit(); return
			h.global_position = a.centre() + Vector3(0, 0.4, 24); await film(4.0, b); b.pv = b.pv_max * 0.6; await film(4.0, b); b.pv = b.pv_max * 0.3; await film(5.0, b)
		"dos":                                 # BOSS=ryu|dragon : le dernier tableau, sur le dos
			var id = OS.get_environment("BOSS"); equiper("samourai", "combattant"); var a = await entrer(id); var b = a.boss
			h.global_position = a.centre() + Vector3(0, 0.3, 8); await att(0.6); b._nouvelle("approche"); await regler(a, func(): return b.action == "pose", 40.0)
			h.global_position = a.centre() + Vector3(b.bord - 9.0, 0.4, 0); h.yaw_cam = -PI / 2; h.pitch_cam = -0.05; h.force_entree = Vector2(0, 1); b._dos_t = 9.0
			for k in 45: await get_tree().process_frame; await image()
			for k in 660:
				await get_tree().process_frame; c.pv = maxf(c.pv, c.pv_max * 0.4)
				if k == 300: b.pv = b.pv_max * 0.31; a.tableau(2)
				var pr = null; var mieux = 1e9
				for x in b.ecailles:
					if is_instance_valid(x) and not x.mort and x.global_position.distance_to(h.global_position) < mieux: mieux = x.global_position.distance_to(h.global_position); pr = x
				if pr: var w = pr.global_position - h.global_position; h.yaw_cam = lerp_angle(h.yaw_cam, atan2(-w.x, -w.z), 0.08); h.force_entree = Vector2(0, 1) if w.length() > 5.0 else Vector2.ZERO; c.vise_force = pr.global_position; if w.length() < 7.0: c.frapper()
				h.pitch_cam = -0.14; await image()
		"soleil":
			c.boss_vaincus.lune = 1; equiper("samourai", "combattant"); Arene.entrer(m, "soleil"); var k = 0
			while (Arene.dedans == null or m.envers.occupe or h.fige) and k < 1100:
				k += 1; await get_tree().process_frame
				if Arene.dedans and k > 10: await image()
			var a = Arene.dedans; var b = a.boss; h.global_position = a.centre() + Vector3(0, 0.4, 12); await film(6.0, b)
			for i in [1, 2, 3]: b.reprendre_a(i); await film(9.0, b)
	get_tree().quit()
