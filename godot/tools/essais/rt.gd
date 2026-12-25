extends "base.gd"
# circuits de skate : géométrie, planche collée à la route, course complète au pilote automatique, adversaires, chute, étoiles
var bon := 0; var faux := 0; var r; var e
func v(t, c_):
	if c_: bon += 1; print("OK   ", t)
	else: faux += 1; print("FAUX ", t)
func im(n): for i in n: await get_tree().physics_frame
# vise un point de la route, dans le repère de pesanteur du héros
func guider(u := 0.0):
	var rp = r.piste.repere(r.s); var ici = (e.to_local(h.global_position) - rp[0]).dot(rp[2]) / Piste.LARGE
	u += clampf(u - ici, -0.5, 0.5) * 0.8          # corrige l'écart en virage
	var d_ = r.s + 9.0 + h.skate.vit * 0.35
	var cible = e.to_global(r.piste.point(d_ if r.piste.ferme else minf(d_, r.piste.longueur), u))
	var d = h.grav.transposed() * (cible - h.global_position)
	if h.skate.sur and h.skate.etat == "sol":
		h.skate.cap = lerp_angle(h.skate.cap, atan2(d.x, d.z), 0.25)
		h.skate.vit = maxf(h.skate.vit, 9.0)
## mode : "seul", "jetons" ou "duel" ; relève les envols hors des sauts, l'écart à la surface et les à-coups
func course(mode: String, u0 := 0.0, limite := 150.0) -> Dictionary:
	if mode == "duel": r.defier()
	else: r.recommencer()
	await im(3)
	var t = 0.0; var inv = 0.0; var vm = 0.0; var chutes = 0; var der = ""; var rel = 0; var fs = -1e9; r.avance = 0.0; var parti = false
	var envols = []; var flotte = 0.0; var hmax = 0.0; var deb = 0.0; var retour = []; var places = {}
	while t < limite and not (parti and r.phase != "course"):
		var u = u0
		if mode == "jetons":
			for j in r.liste_jetons:
				if j[0] > r.s and j[0] - r.s < 55.0: u = j[1]; break
		guider(u); await im(1); t += 1.0 / 60.0; parti = parti or r.phase == "course"
		if h.grav.y.y < -0.8: inv += 1.0 / 60.0
		vm = maxf(vm, h.velocity.length())
		var rp = r.piste.repere(r.s); var o = e.to_local(h.global_position) - rp[0]
		var hh = o.dot(rp[3]) - r.piste.profil(clampf(o.dot(rp[2]) / Piste.LARGE, -1.0, 1.0), r.piste.creux_en(r.s)) - r.piste.appel(r.s)
		var et = h.skate.etat
		if et == "air":
			if der != "air":
				deb = r.s; hmax = 0.0
				if not r.piste.sauts.any(func(x): return absf(x[0] - r.s) < 6.0): envols.append(int(r.s))
			hmax = maxf(hmax, hh)
		elif der == "air": retour.append("%d à %d m, %.1f m de haut" % [deb, r.s, hmax])
		elif et == "sol": flotte = maxf(flotte, absf(hh))
		if et == "chute" and der != "chute": chutes += 1; print("  tombe à ", int(r.s))
		if r.duel: places[r.place] = places.get(r.place, 0) + 1
		if r.avance < fs - 25.0: rel += 1; print("  relevé : ", int(fs), " -> ", int(r.avance)); fs = r.avance
		fs = maxf(fs, r.avance); der = et
	print("  %s : %.1f s (tour %.1f), max %d km/h, tête en bas %.1f s, chutes %d, relevé %d, jetons %d, écart à la surface %.3f m, sauts %s, envols %s, places %s" % [r.phase, r.chrono, r.meilleur_tour, vm * 3.6, inv, chutes, rel, r.jetons, flotte, retour, envols, places])
	if mode == "jetons": print("  manqués : ", range(10).filter(func(i): return not r._pris.has(i)))
	return {"fini": r.phase == "fini", "inv": inv, "rel": rel, "chutes": chutes, "envols": envols.size(), "flotte": flotte, "sauts": retour.size()}
func geometrie():
	var pi_ = r.piste; var q = PhysicsShapeQueryParameters3D.new(); var b = BoxShape3D.new(); b.size = Vector3(11.0, 2.6, 2.0); q.shape = b; q.exclude = [h.get_rid()]
	print("  ", r.nom, " : longueur ", pi_.longueur, " fin ", pi_.pos[pi_.n - 1])
	# rien de la ville ni du décor ne traverse le passage
	var gene = []
	for i in range(6, pi_.n - 6):
		if pi_.dans_vide(i * 3.0, 14.0): continue
		var rp = pi_.repere(i * 3.0)
		q.transform = Transform3D(pi_.orientation(i * 3.0), e.to_global(rp[0] + rp[3] * (1.75 + pi_.creux[i] * 3.0)))
		var t = h.get_world_3d().direct_space_state.intersect_shape(q, 1)
		if not t.is_empty():
			gene.append(i * 3)
			if OS.get_environment("PART") == "geo": var o = t[0].collider; print("  ", i * 3, " ", Vector3i(rp[0]), " sol ", snappedf(Cite.sol(rp[0].x, rp[0].z), 0.1), " terrain ", snappedf(Plan.terrain(rp[0].x, rp[0].z), 0.1), " route ", snappedf(rp[0].y, 0.1), " : ", o.get_parent().get_parent().name, "/", o.get_parent().name, "/", o.name, " : ", forme(o, t[0].shape))
	v("passage libre sur toute la longueur " + str(gene), gene.is_empty())
func propre(c1, sauts): v("roule proprement : aucun envol hors des sauts, planche sur la surface, ni chute ni relevé", c1.fini and c1.rel == 0 and c1.chutes == 0 and c1.envols == 0 and c1.flotte < 0.12 and c1.sauts == sauts)
func scenario():
	m.repaires.process_mode = 4; h.actif = false
	e = m.envers; e.entrer(); e.arriver(e.cab_depart); e.rondes.actif = false; r = e.circuits[0 if OS.get_environment("PART") != "tour" else 1]
	await im(10)
	if OS.get_environment("PART") == "geo": geometrie(); r = e.circuits[1]; geometrie()
	elif OS.get_environment("PART") == "tour": await tour_du_vide()
	elif OS.get_environment("PART") == "chutes": await chutes()
	elif OS.get_environment("PART") == "jetons": await jetons()
	else: await vrille()
	print("TOTAL %d bons, %d faux" % [bon, faux])
func vrille():
	var pi_ = r.piste; geometrie()
	var bout = pi_.pos[pi_.n - 1]
	v("arrive à plat, %d m au-dessus de la rue" % (bout.y - Cite.sol(bout.x, bout.z)), absf(bout.y - Cite.sol(bout.x, bout.z) - RouteSkate.HAUT) < 0.6 and pi_.haut[pi_.n - 1].y > 0.999)
	print("  bout ", bout, " sol ", Cite.sol(bout.x, bout.z), " haut ", pi_.haut[pi_.n - 1])
	# depuis la rue : le téléporteur, puis la planche
	await a_pied(r.hauteurs.montee[0]); v("on rejoint à pied le téléporteur, qui se propose (%s)" % m.interface.invite, r.hauteurs.ici(e.to_local(h.global_position)) == "monter" and "MONTER" in m.interface.invite)
	v("il emmène au départ", e.agir() and r.en_route and r.phase == "pret"); await im(30)
	h.skate.monter(); h.skate.vit = 9.0; var pire = ""
	for k in 260: guider(0.0); await im(1); pire = "chute" if h.skate.etat == "chute" else pire
	v("part sans trébucher (%d m)" % r.s, pire == "" and r.en_route and r.phase == "course" and r.s > 20.0)
	r.etoiles.clear(); r.records.clear()
	var c1 = await course("seul"); propre(c1, 3)
	v("tête en bas pendant la vrille", c1.inv > 1.5)
	v("étoile du parcours", r.etoiles.has("vrille_bout") and c.etat_partie().etoiles.has("vrille_bout") and c.etat_partie().circuits_2.vrille > 0.0)
	v("on peut refaire", r.peut_refaire() and e.agir() and r.en_route and r.s < 10.0)
	# on peut descendre quand on veut : hors course en sautant, en course avec la touche, au bout par l'anneau
	r._placer(300.0, 0.0, true); await im(10); r.phase = "pret"; var rp = pi_.repere(300.0); h.global_position = e.to_global(rp[0] + rp[2] * 13.0 + rp[3]); h.velocity = Vector3.ZERO
	for k in 600:
		await im(1)
		if h.au_sol: break
	v("hors course, on saute et rien ne nous ramène", h.au_sol and not r.en_route and e.to_local(h.global_position).y < rp[0].y - 60.0)
	r.recommencer(); r._placer(500.0, 0.0, false); r.avance = 500.0; r._avant_s = 500.0; r.phase = "course"; await im(20); v("à pied en course, on peut arrêter", "ARRÊTER" in r.invite(e.to_local(h.global_position)) and e.agir() and not r.en_route); await im(60)
	v("et l'on se retrouve dans la rue", h.au_sol and absf(e.to_local(h.global_position).y - Cite.sol(e.to_local(h.global_position).x, e.to_local(h.global_position).z)) < 1.0)
	h.global_position = e.to_global(r.hauteurs.descente[1] + Vector3(0, 0.3, 2.0)); h.velocity = Vector3.ZERO; await im(40); await a_pied(r.hauteurs.descente[1]); v("l'anneau d'arrivée redescend", e.agir() and e.to_local(h.global_position).y < bout.y - 100.0)
func a_pied(but: Vector3):
	if h.skate.sur: h.skate.descendre()
	if e.to_local(h.global_position).distance_to(but) > 20.0: h.global_position = e.to_global(but + Vector3(3.0, 0.5, 9.0)); h.velocity = Vector3.ZERO; await im(30)
	for k in 200:
		var d = e.to_global(but) - h.global_position; h.yaw_cam = atan2(-d.x, -d.z); h.force_entree = Vector2(0, 1); await im(1)
		if Vector2(d.x, d.z).length() < 1.0: break
	h.force_entree = Vector2.ZERO; await im(10)
func jetons():
	var pi_ = r.piste; r.etoiles.clear(); r.records.clear()
	r._placer(r.depart_s() if r.has_method("depart_s") else 2.0, 0.0, false); await im(10)
	await course("jetons")
	v("les dix jetons", r.etoiles.has("vrille_jetons"))
	r.recommencer(); r.phase = "course"; r._avant_s = 20.0; r.score = 0
	h.skate.combo_encaisse.emit(5000, []); r.chrono = 10.0; r._arriver()
	v("étoiles du temps et des figures", r.etoiles.has("vrille_temps") and r.etoiles.has("vrille_figures"))
	await chutes()
func chutes():
	var pi_ = r.piste
	# chute dans le vide, à l'endroit puis à l'envers
	for d in [200.0, 1230.0]:
		r.recommencer(); r._placer(d, 0.0, true); await im(20); r.phase = "course"; r.chrono = 5.0; r._avant_s = d; r.avance = d
		var rp = pi_.repere(d); h.global_position = e.to_global(rp[0] + rp[2] * 13.0 + rp[3] * 1.0); h.velocity = Vector3.ZERO
		for k in 10: await im(20); print("  chute ", e.to_local(h.global_position).snapped(Vector3.ONE * 0.1), " ", h.skate.sur, " sol ", h.au_sol, " route ", r.en_route, " s ", int(r.s), " ", r.phase)
		v("relevé sur la route après une chute à %d m" % d, r.phase == "course" and r.en_route and absf(r.s - d) < 60.0 and h.au_sol)
	r.phase = "pret"      # retour à la normale en quittant la route
	h.global_position = Vector3(8.0, Envers.FOND + 0.5, 6.0); h.velocity = Vector3.ZERO; h.gravite_nette(Vector3.UP); await im(60)
	v("la pesanteur redevient normale en ville", not r.en_route and h.grav.y.distance_to(Vector3.UP) < 0.001 and not h.skate.colle)
func tour_du_vide():
	geometrie()
	v("la boucle se referme", r.piste.pos[r.piste.n - 1].distance_to(r.piste.pos[0]) < 0.05 and absf(r.piste.pos[7].y - r.piste.pos[0].y) < 0.1)
	await a_pied(r.hauteurs.montee[0]); v("le téléporteur du sol emmène au départ", e.agir() and r.en_route); await im(20)
	h.skate.monter(); h.skate.vit = 8.0
	for k in 300:
		if r.en_route: guider(0.0)
		else: h.skate.vit = maxf(h.skate.vit, 7.0)
		await im(1)
	v("le chrono part (%d m)" % r.s, r.en_route and r.phase == "course")
	r.etoiles.clear(); r.records.clear()
	var c1 = await course("seul"); propre(c1, 3)
	v("trois tours, étoile et meilleur tour gardé", r.etoiles.has("tour_bout") and r.records.tour > 0.0 and r.records.tour < r.chrono)
	v("la revanche se propose", r.peut_refaire())
	# une course contre les adversaires
	h.global_position = e.to_global(r.depart()); await im(5); r.bilan_t = 0.0; r.phase = "pret"
	v("agir au départ lance la course", e.agir() and r.phase == "decompte" and r.rivaux.size() == 3)
	r.oublier()
	var c2 = await course("duel", 0.3)
	v("course contre trois adversaires finie, place %d" % r.place, c2.fini and r.place >= 1 and r.place <= 4 and r.rivaux.all(func(x): return x.avance > 500.0))
func forme(o, k):
	var u = o.shape_find_owner(k); var f = o.shape_owner_get_shape(u, 0)
	return "%s %s en %s" % [f.get_class(), f.size if f is BoxShape3D else f.get_debug_mesh().get_aabb().size, e.to_local(o.global_transform * o.shape_owner_get_transform(u).origin)]
