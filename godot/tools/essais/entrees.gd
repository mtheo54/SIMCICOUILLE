extends "base.gd"
# L'arrivée de chaque classe dans une arène. QUI=a,b,c ; images entree_<classe>_<n>
func scenario():
	Arene.actives = true; c.invincible = true; c.maitrise.tout_debloque = true; m.trame.vus["kitsune"] = true
	Arene.entrer(m, "kitsune")
	while Arene.dedans == null or m.envers.occupe or h.fige or h.arrivee: await att(0.1)
	var a = Arene.dedans
	if OS.get_environment("QUI") == "": await controle(a); return
	for q in OS.get_environment("QUI").split(","):
		c.changer_duo(0, q); h.changer_classe(q); await att(0.3); h.fige = true
		var d: float = Arrivee.DUREE.get(q, 3.0); var ici = Arrivee.jouer.bind(a); ici.call()
		var s := 0.0; var der := 0.0; var x: Arrivee = null
		for k in 6:
			var but: float = d * [0.1, 0.24, 0.4, 0.55, 0.72, 0.9][k]
			while h.arrivee and h.arrivee.t < but: await get_tree().process_frame
			await photo("entree_%s_%d" % [q, k])
		while h.arrivee: await get_tree().process_frame
		print("FIN ", q, " à ", snappedf(h.global_position.distance_to(a.depart()), 0.1), " m, visible ", h.visible, " echelle ", h.modele.scale); await att(0.6)

func v(n: String, x: bool): print("OK   " if x else "FAUX ", n)
func controle(a):                                  # sans image : chacune finit à sa place, visible, le boss dort encore, rien de perdu, rien ne traîne
	c.invincible = false
	for q in Specialites.LISTE:
		c.changer_duo(0, q); h.changer_classe(q); await att(0.1)
		var pv: float = c.pv; var n0: int = a.get_child_count(); var t := 0.0
		m.envers.occupe = false; h.fige = false; Arrivee.jouer(a); var tenu := true
		while h.arrivee and t < 7.0: await get_tree().process_frame; t += get_process_delta_time(); tenu = tenu and (not h.arrivee or h.fige and m.envers.occupe)
		h.fige = false; m.envers.occupe = false; await att(0.7)
		var d: float = h.global_position.distance_to(a.depart())
		v("%s : %.1f s, à %.1f m du départ, tenu %s" % [q, t, d, tenu], t > 2.0 and t < 5.5 and d < 0.6 and h.visible and tenu and c.pv >= pv and a.etat == "attente" and a.boss.etat == "dort" and h.modele.scale.is_equal_approx(Vector3.ONE) and h.bete == null and a.get_child_count() <= n0 and m.interface.process_mode == Node.PROCESS_MODE_INHERIT)
	Arrivee.jouer(a); await att(0.8); m.envers._passer = true; await att(0.2); v("on peut la passer", h.arrivee == null)
	h.changer_classe("furry"); h.fige = false; h.activer_loup_garou(2.0); await att(1.5); v("la bête est à quatre pattes et grande", h.bete != null and h.bete.a_terre() > 0.9 and h.modele.scale.x > 1.4)
	var mi = h.bete._peau[0][0]; var orig = h.bete._peau.map(func(x): return x[2]); v("toute noire, les yeux allumés", h.bete._peau.size() >= 10 and h.bete._peau.all(func(x): return x[3].get_shader_parameter("couleur").v < 0.05) and h.bete._yeux.visible)
	await att(1.6); v("puis il se relève, sans crinière", h.bete == null and h.modele.scale.is_equal_approx(Vector3.ONE))
	v("il a retrouvé ses couleurs", range(orig.size()).all(func(i): return mi.get_surface_override_material(i) == orig[i]))
	h.activer_loup_garou(5.0); await att(1.0); h.changer_classe("samourai"); await att(0.3); v("changer de classe en pleine transformation ne casse rien", h.bete == null and h.loup_garou_t == 0.0 and h.modele.scale.is_equal_approx(Vector3.ONE))
	for t in ["fkc", "banane", "gigachad"]:
		h._skin_nom = t; h.changer_classe("furry"); h.activer_loup_garou(1.4); await att(3.0); v("avec une tenue aussi (%s)" % t, h.bete == null)
