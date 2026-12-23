extends "ligne.gd"
# deux joueurs filmés : chaque jeu enregistre ses images datées dans --dos=/hote et /invite (voir ligne_film.py)
var _n := 0; var filme := false
func _process(_d):
	if not filme or Engine.get_process_frames() % 2: return
	var im = get_viewport().get_texture().get_image(); var t = Time.get_unix_time_from_system(); _n += 1
	WorkerThreadPool.add_task(func(): im.save_jpg(dos.path_join("%s/%.3f.jpg" % [OS.get_environment("ROLE"), t]), 0.88))
func demarrer():
	DirAccess.make_dir_recursive_absolute(dos.path_join(OS.get_environment("ROLE"))); Engine.max_fps = 60; filme = true
func scenario():
	m.repaires.set_physics_process(false); m.repaires.set_process(false); Reseau.pseudo = "Hote"
	for x in betes(): x.queue_free()
	c.niveaux_spe = [9, 9]; Reseau.heberger("ip"); var pid = ouvrir_invite()
	await jusque(func(): return Reseau.joueurs.size() == 2, 90.0)
	var a = Reseau.compagnons[Reseau.joueurs.keys().max()]
	if OS.get_environment("PART") == "course": await fil.lire("pret"); await h_film_course(a, Reseau.joueurs.keys().max()); return
	place(0.4); await fil.lire("pret"); fil.dire("ici", h.global_position); await att(1.5); fil.dire("moteur"); demarrer()
	h.force_entree = Vector2(0, 1); await att(2.6); h.force_entree = Vector2.ZERO; await att(0.6)
	fil.dire("groupe", h.global_position)
	var av = h.avant_monde(); var co = av.cross(Vector3.UP)
	for k in 5: m.menaces.apparaitre(["gobelin", "slime", "loup", "champignon", "sanglier"][k], sol_en(h.global_position + av * 9.0 + co * (k - 2) * 3.0), 6)
	await att(0.8)
	for s in [2, 0, 4]:
		var b = betes(); c.mana = c.mana_max; c.pv = c.pv_max; if b.is_empty(): break
		c.choisir(s); c.vise_force = b[0].milieu(); viser(b[0]); c.lancer(); c._clic = true; await att(1.0); c._clic = false; await att(1.1)
	c.vise_force = Vector3.INF; await att(0.5); await photo("groupe_hote")
	for x in betes(): x.queue_free()
	var bo = m.repaires.appeler("roi_gobelin"); bo.global_position = sol_en(h.global_position + av * 17.0); bo.maison = bo.global_position; await att(1.2); fil.dire("boss", bo.get_meta("numero"))
	for s in [0, 2, 4, 0, 1]:
		c.mana = c.mana_max; c.pv = c.pv_max; c.choisir(s); c.vise_force = bo.milieu(); viser(bo); c.lancer(); c._clic = true; await att(1.2); c._clic = false; await att(1.2)
	c.vise_force = Vector3.INF; await photo("boss_hote"); filme = false; await att(1.0)
	m.menu.ouvrir(); m.menu._tuiles[11].grab_focus(); await att(1.0); await photo("pause"); m.menu._tuiles[11].pressed.emit(); await att(0.6); await photo("salon"); m.menu._voir_ligne(); m.menu.fermer()
	m.interface.carte_ouverte = true; await att(0.4); await photo("carte"); fil.dire("fin"); await att(1.5)
	for l in FileAccess.get_file_as_string(dossier.path_join("invite.log")).split("\n", false): if "ERROR" in l or "at:" in l: print(l)
func h_film_course(a, autre):
	await en_bas(); await fil.lire("bas"); await au_depart(); fil.dire("moteur2"); demarrer(); await att(1.2); e.agir()
	await jusque(func(): return r.phase == "decompte", 14.0); await photo("grille_hote"); var fin = Time.get_ticks_msec() + 90000
	while Time.get_ticks_msec() < fin and r.phase != "fini": guider(-0.35); await get_tree().physics_frame
	await jusque(func(): return Reseau.course.etat == "fini", 20.0); await att(3.0); await photo("arrivee_hote"); filme = false; await fil.lire("vu_fin", 20.0); fil.dire("fini2"); await att(1.0)
	for l in FileAccess.get_file_as_string(dossier.path_join("invite.log")).split("\n", false): if "ERROR" in l or "at:" in l: print(l)
func i_film_course():
	await en_bas(); fil.dire("bas"); await fil.lire("moteur2"); demarrer(); await jusque(func(): return Reseau.course.invite() != ""); await att(1.6); await photo("invitation"); e.agir()
	await jusque(func(): return r.phase == "decompte", 14.0); await rouler_film(); filme = false; await fil.lire("fini2")
func rouler_film():
	while r.phase != "fini" and r.phase != "pret":
		guider(0.35); await get_tree().physics_frame
	await att(4.0); await photo("arrivee_invite"); fil.dire("vu_fin")
func sol_en(q): return Vector3(q.x, m.gen.hauteur(q.x, q.z) + 0.6, q.z)
func viser(b): var d = b.global_position - h.global_position; h.yaw_cam = atan2(-d.x, -d.z)
func invite():
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--dos="): dos = x.substr(6)
	Reseau.pseudo = "Ami"; Partie.duo = ["scientifique", "athlete"]
	Partie.ecrire({"duo": ["scientifique", "athlete"], "graine": 777, "niveaux": [8, 8], "xp": [0, 0], "grilles": [], "maitrise": {}, "parchemins": [], "quetes": {"etat": {}, "suivi": -1, "pris": {}}})
	get_tree().change_scene_to_file("res://scenes/accueil.tscn"); await att(1.8); get_tree().current_scene._aller("ligne"); await att(0.8); await photo("accueil_ligne"); get_tree().current_scene._aller("principal"); await att(0.8); await photo("accueil")
	Reseau.rejoindre_ip("127.0.0.1"); await jusque(func(): return Reseau.monde != null and Reseau.joueurs.has(Reseau.moi) and Reseau.compagnons.size() == 1, 90.0)
	m = Reseau.monde; c = m.combat; h = m.heros; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if OS.get_environment("PART") == "course": fil.dire("pret"); await i_film_course(); return
	fil.dire("pret"); var ici = await fil.lire("ici"); h.global_position = sol_en(ici + Vector3(2.5, 0, 1.0)); h.velocity = Vector3.ZERO; h.yaw_cam = 0.4; h._cap = 0.4 + PI; h.pitch_cam = -0.12
	await fil.lire("moteur"); demarrer(); await att(0.4); h.force_entree = Vector2(0, 1); await att(1.0); h.force_saut = true; await att(0.35); h.force_saut = true; await att(1.0); h.force_entree = Vector2.ZERO
	await fil.lire("groupe"); await att(0.7)
	while not fil.recus.has("boss"): await tirer_sur()
	while filme and not fil.recus.has("fin"):
		await tirer_sur()
		if fil.recus.has("fin") : break
	filme = false
func tirer_sur():
	var b = betes(); c.pv = c.pv_max; c.mana = c.mana_max
	if b.is_empty(): await att(0.1); return
	c.vise_force = b[-1].milieu(); viser(b[-1]); c.choisir([1, 2, 0, 4][_n % 4]); c.lancer(); c._clic = true; await att(0.9); c._clic = false; await att(0.9); c.vise_force = Vector3.INF
