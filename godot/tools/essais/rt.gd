extends "base.gd"
# route de skate « La Vrille » : géométrie, course complète au pilote automatique, tête en bas, chute, étoiles, sauvegarde
var bon := 0; var faux := 0; var r; var e
func v(t, c):
	if c: bon += 1; print("OK   ", t)
	else: faux += 1; print("FAUX ", t)
func im(n): for i in n: await get_tree().physics_frame
# vise un point de la route, dans le repère de pesanteur du héros
func guider(u := 0.0):
	var rp = r.piste.repere(r.s); var ici = (e.to_local(h.global_position) - rp[0]).dot(rp[2]) / 8.0
	u += clampf(u - ici, -0.5, 0.5) * 0.8          # corrige l'écart en virage
	var cible = e.to_global(r.piste.point(minf(r.s + 9.0 + h.skate.vit * 0.35, r.piste.longueur), u))
	var d = h.grav.transposed() * (cible - h.global_position)
	if h.skate.sur and h.skate.etat == "sol":
		h.skate.cap = lerp_angle(h.skate.cap, atan2(d.x, d.z), 0.25)
		h.skate.vit = maxf(h.skate.vit, 9.0)
func course(jetons: bool) -> Dictionary:
	r.recommencer(); await im(3)
	var t = 0.0; var inv = 0.0; var vm = 0.0; var chutes = 0; var der = ""; var rel = 0; var fs = 0.0; var parti = false
	while t < 110.0 and not (parti and r.phase != "course"):
		var u = 0.0
		if jetons:
			for j in RouteSkate.JETONS:
				if j[0] > r.s and j[0] - r.s < 55.0: u = j[1]; break
		guider(u); await im(1); t += 1.0 / 60.0; parti = parti or r.phase == "course"
		if h.grav.y.y < -0.8: inv += 1.0 / 60.0
		vm = maxf(vm, h.velocity.length())
		if h.skate.etat == "chute" and der != "chute": chutes += 1; print("  tombe à ", int(r.s))
		if r.s < fs - 25.0: rel += 1; print("  relevé : ", int(fs), " -> ", int(r.s)); fs = r.s
		fs = maxf(fs, r.s); der = h.skate.etat
	print("  %s : %.1f s, max %d km/h, tête en bas %.1f s, chutes %d, relevé %d, jetons %d, s %d/%d" % [r.phase, r.chrono, vm * 3.6, inv, chutes, rel, r.jetons, r.s, r.piste.longueur])
	if jetons: print("  manqués : ", range(10).filter(func(i): return not r._pris.has(i)).map(func(i): return RouteSkate.JETONS[i]))
	return {"fini": r.phase == "fini", "inv": inv, "rel": rel, "chutes": chutes}
func scenario():
	m.repaires.process_mode = 4; h.actif = false
	e = m.envers; e.entrer(); e.arriver(e.cab_depart); e.rondes.actif = false; r = e.route
	var pi_ = r.piste
	print("  longueur ", pi_.longueur, " écart rattrapé ", pi_.ecart, " fin ", pi_.pos[pi_.n - 1], " cap final ", pi_.avant[pi_.n - 1], " centre spirale ", r.centre_spirale())
	v("arrive au ras de la rue, face à elle", pi_.pos[pi_.n - 1].distance_to(RouteSkate.arrivee()) < 0.1 and pi_.avant[pi_.n - 1].x < -0.97)
	v("tracé fidèle : écart réparti %.1f m" % Vector2(pi_.ecart.x, pi_.ecart.z).length(), Vector2(pi_.ecart.x, pi_.ecart.z).length() < 25.0)
	await im(10)
	# rien de la ville ni du décor ne traverse le passage
	var q = PhysicsShapeQueryParameters3D.new(); var b = BoxShape3D.new(); b.size = Vector3(13.0, 2.6, 2.0); q.shape = b; q.exclude = [h.get_rid()]
	var gene = []
	for i in range(3, pi_.n - 3):
		if pi_.dans_vide(i * 3.0, 14.0): continue
		var rp = pi_.repere(i * 3.0)
		q.transform = Transform3D(pi_.orientation(i * 3.0), e.to_global(rp[0] + rp[3] * (1.75 + pi_.creux[i] * 3.0)))
		if not h.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty(): gene.append(i * 3)
	v("passage libre sur toute la longueur " + str(gene), gene.is_empty())
	var tours = 0
	for a in e.cite.fond:
		for i in range(0, pi_.n, 2):
			if a.grow(9.0).has_point(pi_.pos[i]): tours += 1; print("  tour du fond en ", a, " à ", i * 3); break
	v("aucune tour du fond dans la route", tours == 0)
	r.etoiles = {}; r.record = 0.0
	var c1 = await course(false)
	v("course finie", c1.fini)
	v("tête en bas pendant la vrille", c1.inv > 1.5)
	v("ni chute ni relevé", c1.rel == 0 and c1.chutes == 0)
	v("étoile du parcours", r.etoiles.has("vrille_bout") and c.etat_partie().etoiles.has("vrille_bout") and c.etat_partie().route > 0.0)
	v("on peut refaire", r.peut_refaire() and e.agir() and r.en_route and r.s < 10.0)
	var c2 = await course(true)
	v("les dix jetons", r.etoiles.has("vrille_jetons"))
	r.recommencer(); r.phase = "course"; r._avant_s = 20.0; r.score = 0
	h.skate.combo_encaisse.emit(RouteSkate.POINTS, []); r.chrono = 10.0; r._arriver()
	v("étoiles du temps et des figures", r.etoiles.size() == 4 or (r.etoiles.has("vrille_temps") and r.etoiles.has("vrille_figures")))
	# chute dans le vide, à l'endroit puis à l'envers
	for d in [195.0, 462.0]:
		r._placer(d, 0.0, false); await im(20)
		var rp = pi_.repere(d); h.global_position = e.to_global(rp[0] + rp[2] * 13.0 + rp[3] * 1.0); h.velocity = Vector3.ZERO
		await im(200)
		v("relevé sur la route après une chute à %d m" % d, r.en_route and absf(r.s - d) < 60.0 and h.au_sol)
	# retour à la normale en quittant la route
	h.global_position = Vector3(8.0, Envers.FOND + 0.5, 6.0); h.velocity = Vector3.ZERO; h.gravite_nette(Vector3.UP); await im(60)
	v("la pesanteur redevient normale en ville", not r.en_route and h.grav.y.distance_to(Vector3.UP) < 0.001 and not h.skate.colle)
	print("TOTAL %d bons, %d faux" % [bon, faux])
