extends "base.gd"
# la tournée. PART=a|b
var bon := 0; var faux := 0
func v(t, k):
	if k: bon += 1; print("OK   ", t)
	else: faux += 1; print("FAUX ", t)
func niv(k): c.niveaux_spe = [k, 1]; c.calculer_stats(true)
func aller(q): h.global_position = q + Vector3(0, 0.4, 0); h.velocity = Vector3.ZERO
func page(t):
	aller(t.seuil()); await att(0.3); t.agir(); await att(0.05)
	var ok = m.carnet.visible; m.carnet.fermer(); await att(0.1); return ok
func fin(t, k):
	var u = 0.0
	while u < 30.0 and t.n == k: await att(0.1); u += 0.1; m.envers._passer = true
	await att(0.2)
func scenario():
	var t = m.tournee; var L = m.lieux_nuit
	if OS.get_environment("PART") == "a":
		v("porte bleue posée", m.porte_bleue != null and m.reverberes.size() == 5); print("  porte ", m.porte_bleue.position, " lieux ", L)
		v("lieux loin et secs", L.tom.length() > 110 and L.rosalie.length() > 220 and L.rosalie.y > GenMonde.NIVEAU_EAU)
		v("lune scellée", not c.maitrise.lune and not c.maitrise.manque(R.compiler(R.grille_de("Croissant de lune"))).is_empty())
		aller(t.seuil()); await att(0.4); v("debout sur le seuil", h.au_sol and t.a_la_porte()); v("invite", m.interface.invite.contains("FRAPPER"))
		v("page 1", await page(t)); v("service lancé", t.phase == "fait" and t.n == 0 and t._tom != null)
		var nuit0 = m._soleil.light_energy; await att(3.4); v("il fait nuit", m._soleil.light_energy < nuit0 * 0.6); print("  soleil ", nuit0, " -> ", m._soleil.light_energy)
		aller(L.tom + Vector3(3, 0, 0)); await att(0.5); v("il suit", t.suivi)
		var gob = get_tree().get_nodes_in_group("monstres").size(); v("gobelins sur la route", gob >= 2)
		for x in get_tree().get_nodes_in_group("monstres"): x.queue_free()
		var o = t._tom.global_position; h.global_position = o + (t.seuil() - o).normalized() * 6.0; h.global_position.y = m.gen.hauteur(h.global_position.x, h.global_position.z) + 0.4; await att(1.2); v("il avance", t._tom.global_position.distance_to(o) > 2.0)
		aller(t.seuil()); t._tom.global_position = t.seuil() + (t._tom.global_position - t.seuil()).normalized() * 12.0; await att(1.6); v("souvenir", t._occupe and m.envers.occupe and h.fige and not m.interface.visible)
		await fin(t, 0); v("rune Lune", c.maitrise.lune and t.n == 1 and not h.fige and h.visible and not m.envers.occupe); v("sort permis", c.maitrise.manque(R.compiler(R.grille_de("Croissant de lune"))).is_empty())
		await att(3.2); v("le jour revient", m._soleil.light_energy > nuit0 * 0.95)
		niv(1); v("niveau exigé", not t.permise()); t.agir(); await att(0.05); v("page collée", m.carnet.visible and m.carnet.page == 0); m.carnet.fermer(); v("rien ne part", t.phase == "porte")
		# le sort : il endort
		niv(12); sort("Croissant de lune"); aller(Vector3(p.x, m.gen.hauteur(p.x, p.y), p.y)); await att(0.3)
		var cib = m.menaces.apparaitre("gobelin", h.global_position + Vector3(0, 0, -9), 9); await att(0.6)
		for k in 6:
			if cib.dodo > 0.0 or not is_instance_valid(cib): break
			c.vise_force = cib.milieu(); c.mana = c.mana_max; c.lancer(); await att(0.8)
		v("endormi", is_instance_valid(cib) and cib.dodo > 0.0)
		if is_instance_valid(cib): cib.pv = 500.0; cib.subir(10.0, Vector3.ZERO); v("le réveil fait double", absf(500.0 - cib.pv - 20.0) < 0.5 and cib.dodo <= 0.0); cib.queue_free()
		for nom in ["Berceuse", "Marée haute", "Clair de lune"]: c.magie.lancer(R.compiler(R.grille_de(nom)), h.global_position + Vector3.UP, h.global_position + Vector3(0, 0, -12), null)
		await att(4.0)
		# réverbères
		v("page 2", await page(t))
		for k in 5:
			var r = m.reverberes[k]; c.magie.impact(r.to_global(Vector3(0.8, 3.1, 0.3)), R.compiler(R.grille_de("Croissant de lune")), 1.0)
			if k == 0: c.magie.impact(m.reverberes[1].global_position, {"elements": ["glace"], "element": "glace", "puissance": 1.0, "zone": 1.0, "couleur": Color.WHITE, "m": {"chaine": 0, "gravite": 0, "eclats": 0, "echo": 0}, "forme": ""}, 0.1); v("la glace n'allume rien", t.lampes.size() == 1)
			await att(0.1)
		await fin(t, 1); v("nuit blanche", c.dons.has("nuit_blanche") and t.n == 2)
		c._invuln = 0.0; c._nb_t = 0.0; h._dash_t = 0.15; c.subir(10.0, Vector3.ZERO); v("esquive parfaite", c._gratuit > 0.0 and Engine.time_scale < 0.5); await att(1.0); v("le temps repart", Engine.time_scale == 1.0)
		# la lettre
		v("page 3", await page(t)); v("bougie", t.bougie > 20.0); print("  bougie ", t.bougie, " s pour ", t.seuil().distance_to(L.rosalie), " m")
		t.bougie = 0.05; await att(0.2); v("bougie morte", t.sans_lettre and t.invite().contains("LETTRE")); t.agir(); v("autre lettre", not t.sans_lettre and t.bougie > 20.0)
		aller(L.rosalie); await fin(t, 2); v("courrier", c.dons.has("courrier") and t.n == 3); h.velocity = Vector3(20, 0, 0); v("à pleine vitesse", c.en_courrier())
	else:
		niv(12); t.commence = true; t.n = 3
		for k in 3: t._donner(k)
		v("page 4", await page(t)); aller(L.baptiste); await att(4.0); v("ça vient", get_tree().get_nodes_in_group("monstres").size() >= 2)
		var tot = 0; var u = 0.0
		while u < 60.0 and t.n == 3 and not t._occupe:
			await att(0.25); u += 0.25; c.pv = c.pv_max
			if t.veille > 20.0 and tot == 0: aller(L.baptiste + Vector3(14, 0, 0)); await att(1.0); tot = 1; v("il recule si on part", t.veille < 20.5)
			if absf(h.global_position.distance_to(L.baptiste)) > 3.0: aller(L.baptiste)
		v("tenu", t._occupe or t.n == 4); await fin(t, 3); v("je reste là", c.dons.has("reste"))
		for x in get_tree().get_nodes_in_group("monstres"): x.queue_free()
		c._invuln = 0.0; c.subir(c.pv_max * 9.0, Vector3.ZERO, true); v("debout", c.pv > 0.0 and c.reste_t > 100.0); c._invuln = 0.0; await att(0.3)
		niv(16); v("page 5", await page(t)); v("cible : l'ascenseur", t.cible().distance_to(m.envers.gare.global_position) < 1.0)
		m.envers.entrer(); m.envers.arriver(m.envers.cab_depart); m.envers.rondes.actif = false; await att(0.4)
		v("cible : le chantier", t.cible().distance_to(m.envers.to_global(Cite.CHANTIER)) < 3.0); v("pas encore là", not t._lieu.visible)
		c.boss_vaincus["colosse"] = 1; aller(m.envers.to_global(Cite.CHANTIER) + Vector3(2.5, 0, 0)); await att(0.5); v("elle brille", t._lieu.visible and m.interface.invite.contains("LANTERNE")); v("prise", t.agir()); await fin(t, 4)
		v("veilleuse", t.finie() and c.dons.has("veilleuse") and t._ceinture != null); v("neuf crans", m.envers.progres() == 9)
		var r = m.envers.rondes.apparaitre("milicien", h.global_position + Vector3(5, 0.3, 0), 5); await att(0.3); c.pv = c.pv_max * 0.4; t.recharge = 0.0
		v("levée", t.veilleuse()); await att(0.1); v("il dort, on respire", r.dodo > 0.0 and c.pv > c.pv_max * 0.5); v("pas deux fois", not t.veilleuse())
		m.envers.sortir(); await att(0.3); var e = c.tournee.etat(); v("sauvegarde", e.n == 5); var t2 = load("res://scripts/monde/tournee.gd").new(); c.dons = {}; c.maitrise.lune = false; add_child(t2); t2.preparer_partie(m, JSON.parse_string(JSON.stringify(e))); v("rechargée", t2.n == 5 and c.dons.size() == 4 and c.maitrise.lune); t2.queue_free(); c.tournee = t
		v("dernière page", await page(t)); m.construire(77); await att(0.5); v("autre monde", m.porte_bleue != null and m.reverberes.size() == 5 and m.lieux_nuit.has("rosalie"))
	print("bilan ", bon, " bons, ", faux, " faux")
