extends "arenes.gd"
# Les à-coups : tout ce qui fige l'image plus de SEUIL ms, avec le nombre de pipelines (shaders) compilés pendant ce temps.
# À lancer seul, avec --image (vraie fenêtre, dossier de cache vide, comme à la première installation). PART=haut|bas|sorts|arenes, PRECHAUFFE=1 pour passer d'abord par l'écran de chargement (scripts/monde/prechauffe.gd)
var _n0 := 0; var _t0 := 0; var _quoi := "départ"; var _l := []; var _suivi := false; var _tot := {}
const M := [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]
var _av := [0, 0, 0, 0, 0]
func _process(_dt):
	var t = Time.get_ticks_usec(); var ms = (t - _t0) / 1000.0; _t0 = t
	var c2 = M.map(func(x): return int(Performance.get_monitor(x))); var d = []; for i in 5: d.append(c2[i] - _av[i])
	_av = c2
	if not _suivi: return
	var x = _tot.get_or_add(_quoi, [0, 0.0, 0.0, 0]); x[3] += d[1] + d[2] + d[3] + d[0]
	if ms > 45.0: x[0] += 1; x[1] += ms; x[2] = maxf(x[2], ms)
	if ms > 90.0: print("  gel %5d ms  %-26s  pipelines toile %d maillage %d surface %d DESSIN %d spécial %d   (à %.1f s ; script %d ms, physique %d ms)" % [ms, _quoi, d[0], d[1], d[2], d[3], d[4], t / 1e6, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0])
func quoi(s): _quoi = s; _suivi = true
func bilan(): _suivi = false; for k in _tot: print("BILAN %-26s %3d à-coups, %6d ms en tout, pire %5d ms, %4d pipelines" % [k, _tot[k][0], _tot[k][1], _tot[k][2], _tot[k][3]])
func marcher(s, yaw):
	h.yaw_cam = yaw; touche_haut(true); await att(s); touche_haut(false)
func scenario():
	Engine.max_fps = 0; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); monter(); Arene.actives = true
	print("carte : ", RenderingServer.get_video_adapter_name(), " ", RenderingServer.get_current_rendering_driver_name())
	if m.envers.occupe: quoi("PRÉCHAUFFAGE")
	var vues = [0.3, 0.62, 0.8, 0.95]
	while m.envers.occupe:
		if OS.has_environment("IMAGE") and not vues.is_empty() and m.envers.voile.avance >= vues[0]: await photo("chargement_%d" % (vues.pop_front() * 100))
		await get_tree().process_frame
	if OS.has_environment("IMAGE"): await att(1.5); await photo("chargement_fini")
	h.fige = false; await att(1.0)
	print("MÉMOIRE VIDÉO niveau %d : %d Mo (textures %d, tampons %d)" % [Qualite.niveau, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0])
	match OS.get_environment("PART"):
		"natif":      # d'ultra performance à natif, comme sur la GTX 1050 d'un joueur : l'image doit rester entière
			for k in 3:
				Qualite.o.methode = "fsr2"; Qualite.o.taille_rendu = 4; m.appliquer_qualite(); await att(1.0); var a = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
				Qualite.o.methode = "natif"; m.appliquer_qualite(); await get_tree().process_frame; await photo("natif_%d_tout_de_suite" % k); await att(1.0); await photo("natif_%d_apres" % k)
				print("NATIF : %d Mo en ultra performance, %d Mo en natif" % [a, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
		"rien": quoi("sans bouger"); await att(25.0); quoi("en marchant"); for k in 6: await marcher(4.0, k * 1.0)
		"haut":
			quoi("village"); for k in 4: await marcher(2.0, k * 1.57)
			for q in m.repaires.lieux:
				quoi("chez " + q); var l = m.repaires.lieux[q]; h.global_position = l + Vector3(60, 3 + absf(m.gen.hauteur(l.x + 60, l.z) - l.y), 0); h.velocity = Vector3.ZERO; await marcher(3.0, 1.57)
			m.menaces.actif = true
			for e in Monstre.ESPECES: quoi("monstre " + e); m.menaces.apparaitre(e, h.global_position + Vector3(4, 1, 6), 3); await att(1.0)
		"sorts":
			for r in R.RECETTES: quoi("sort " + r.nom); sort(r.nom); c.mana = c.mana_max; c.lancer(); await att(1.2)
		"bas":
			quoi("construction de la ville"); await m.envers.batir(); await att(0.3); quoi("entrée en ville"); m.envers.entrer(); m.envers.arriver(m.envers.cab_depart); await att(3.0)
			quoi("marche en ville"); for k in 4: await marcher(2.5, k * 1.57)
			for z in 13:
				var p2 = null
				for x in m.envers.cite.places: if Cite.zone(x[0].x, x[0].z) == z: p2 = x[0]; break
				if p2 != null: quoi("quartier %d" % z); h.global_position = m.envers.to_global(p2) + Vector3.UP; h.velocity = Vector3.ZERO; await marcher(2.5, z * 1.0)
		"mines":
			quoi("en haut"); await marcher(3.0, 0.0)
			for id in m.mines.lieux:
				quoi("devant " + id); h.global_position = m.mines.seuil(id) + Vector3.UP; h.velocity = Vector3.ZERO; await att(2.5)
				quoi("dans " + id); m.mines.descendre(id); await att(3.0); var a = Arene.dedans
				for s in a.salles.size(): quoi("salle de " + id); h.global_position = a.en_monde(a.salles[s].p) + Vector3.UP; h.velocity = Vector3.ZERO; h.yaw_cam = s; await att(0.8)
				quoi("sortie de " + id); a.sortir(); await att(3.0)
		"arenes":
			for b in OS.get_environment("BOSS").split(","):
				quoi("entrée " + b); var a = await entrer(b); quoi("combat " + b); await combattre(a); await att(12.0); quoi("sortie " + b); a.sortir(); await att(3.0)
	bilan()
