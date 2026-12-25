extends "base.gd"
# Monsieur Lune, boss secret. PART=secret|combat
var bon := 0; var faux := 0
func v(t, k):
	if k: bon += 1; print("OK   ", t)
	else: faux += 1; print("FAUX ", t)
func scenario():
	var e = m.envers
	c.boss_vaincus.clear(); e.entrer(); e.arriver(e.cab_depart); await att(0.2)
	var r = e.rondes; r.actif = false
	var ids = Boss.FICHES.keys() + ["colosse", "dragon"]
	if OS.get_environment("PART") == "vues":
		m.tournee.n = 5; m.tournee._donner(4); e.lune.progres = e.progres(); e.entrer_face(); await att(8.6); var b = r.boss.get("lune"); var o = b.maison; c.invincible = true
		for x in [["pose", 4.2, "1"], ["pose", 8.0, "2"], ["maree", 3.2, "3"], ["regard", 3.6, "4"]]:
			b.action = ""; b._attente = 99.0; await att(1.0); var w = (b._pos - o).slide(Vector3.UP).normalized(); h.global_position = Danger.au_sol(o + w * 8.0) + Vector3.UP * 0.2; h.velocity = Vector3.ZERO; h.yaw_cam = atan2(-w.x, -w.z); h.pitch_cam = 0.12
			b._poses = int(x[2]); b._pose_pv = b.pv; b._commencer(x[0], BossLune.DUREE[x[0]]); await att(x[1]); await photo("lune_" + x[2])
		return
	if OS.get_environment("PART") == "secret":
		v("aucun repaire affiché", not r.repaires.has("lune")); await att(0.3)
		v("au ciel, minuscule", e.lune.scale.x < 80.0 and e.lune.global_position.distance_to(h.global_position) > 2400.0)
		v("il dort", e.lune.ferme > 0.95 and e.lune.eveil < 0.05)
		h.global_position = e.to_global(Cite.LUNE + Envers.OEILLETON + Vector3(0, 0.3, 0)); h.velocity = Vector3.ZERO; await att(0.6)
		v("invite à la lunette", m.interface.invite.contains("LUNE")); print("  héros à ", h.global_position - e.to_global(Cite.LUNE))
		for i in ids: c.boss_vaincus[i] = 1
		e.compter(); await att(0.1); v("les neuf boss n'y changent rien", e.progres() == 0); m.tournee.n = 4
		e.compter(); await att(0.1); v("huit disques", e._phases.filter(func(x): return x.emission_energy_multiplier > 1.0).size() == 8)
		v("on regarde", e.agir()); await att(3.0); v("vue de la lunette", e.cam.current and e.occupe and e.cam.fov < 14.0); print("  champ ", e.cam.fov)
		await att(7.0); v("sans la lanterne, il ne se passe rien", not e.chez_lune and not e.occupe and h.cam.current and not h.fige)
		m.tournee.n = 5; m.tournee._donner(4); e.compter(); await att(3.0); v("il s'éveille au ciel", e.lune.eveil > 0.5 and e.lune.scale.x > 110.0)
		e.agir(); var t = 0.0
		while t < 14.0 and not e.chez_lune: await att(0.1); t += 0.1
		v("avec la lanterne, il nous prend", e.chez_lune); print("  après ", t, " s")
		await att(1.0); v("debout dans le cratère", h.au_sol and absf(h.global_position.y - FaceCachee.sol(h.global_position.x, h.global_position.z)) < 1.0); v("pesanteur", h.pesanteur < 0.6); v("ville cachée", not e.cite.visible)
		c._invuln = 0.0; c.subir(c.pv_max * 5.0, Vector3.ZERO, true); await att(0.6); v("à terre dans le cratère", h._anim == "tapis" and e.chez_lune); await att(3.8)
		v("mort : retour à l'observatoire", not e.chez_lune and e.cite.visible and h.pesanteur == 1.0 and h.global_position.distance_to(e.to_global(Cite.LUNE)) < 45.0); v("le boss est rangé", r.boss.is_empty() and e.lune.pilote == null)
		await att(1.0); v("la lune est au ciel", e.lune.global_position.distance_to(h.global_position) > 2400.0); v("debout", h.au_sol)
		e.entrer_face(); await att(0.5); e.sortir(); v("sortie propre", not e.chez_lune and not Danger.face and not Danger.ville)
	else:
		m.tournee.n = 5; m.tournee._donner(4)
		e.lune.progres = e.progres(); e.entrer_face(); await att(1.0)
		var b = r.boss.get("lune"); v("il est là", b != null)
		if b == null: return
		var o = b.maison
		v("intouchable pendant son lever", b._fragilite() == 0.0 and b.etat == "combat"); await att(3.0); v("yeux fermés", e.lune.ferme > 0.9)
		await att(4.2); v("levé, yeux ouverts", b._descente >= 1.0 and e.lune.ferme < 0.1 and e.lune.eveil > 0.9); print("  à ", b._pos - o, " pv ", b.pv, " niveau ", b.niveau)
		b._attente = 99.0; c.pv_max = 9000.0; c.pv = 9000.0; await att(1.5)
		var sq = PhysicsRayQueryParameters3D.create(o + Vector3(0,14,0), b.milieu(), Boss.COUCHE); v("on peut le toucher", not h.get_world_3d().direct_space_state.intersect_ray(sq).is_empty())
		var abri = 0; var nu = 0
		for d in FaceCachee.DENTS:
			var p = o + Vector3(cos(d[0]) * d[1], 0, sin(d[0]) * d[1]); var f = (p - b._pos).slide(Vector3.UP).normalized()
			var q = Danger.au_sol(p + f * 5.0) + Vector3.UP; abri += int(not b.a_vue(q)); nu += int(b.a_vue(Danger.au_sol(p - f * 6.0) + Vector3.UP))
		v("les dents cachent", abri >= 6); v("devant, on est vu", nu >= 5); print("  abris ", abri, "/7, vus ", nu, "/7")
		var acts = {}; var t = 0.0; var sub = {}; var der = c.pv; var ang = 0.0; var t0 = Time.get_ticks_msec(); b._attente = 0.5; var fl = 0; var mains = 0; var mord = 99.0
		var semes = 0
		var frappe = 0.0; var poses = 0; var der_p = 0; while t < 100.0:
			await att(0.1); t += 0.1; acts[b.action] = int(acts.get(b.action, 0)) + 1
			if b._coince: mord = minf(mord, b.lune.to_global(BossLune.BOUCHE).distance_to(b._mord))
			if c.pv < der: sub[b.action] = int(sub.get(b.action, 0) + der - c.pv)
			semes = maxi(semes, b._lueurs.size()); c.pv = c.pv_max; der = c.pv; fl = maxi(fl, b._flaques.size()); mains = maxi(mains, r.get_children().filter(func(x): return x is MainLune).size())
			if b._poses != der_p: der_p = b._poses; poses += 1
			if b._coince and frappe == 0.0: frappe = b._fragilite()
			ang += 0.012; h.global_position = Danger.au_sol(o + Vector3(sin(ang) * 15.0, 0, cos(ang) * 17.0)) + Vector3.UP * 0.2; h.velocity = Vector3.ZERO
			if t > 40.0 and not b.fureur: b._pose_pv = b.pv; b.pv = b.pv_max * 0.501; b._pose_pv = b.pv; b.subir(b.pv_max * 0.01 / b._fragilite(), Vector3.ZERO, b.milieu())
		if not acts.has("larmes"):               # tirage au sort : il ne les a pas choisies, on les lui demande
			b._commencer("larmes", b.DUREE.larmes)
			for k in 50: await att(0.1); fl = maxi(fl, b._flaques.size()); c.pv = c.pv_max
		print("  actions ", acts, " dégâts par attaque ", sub, " flaques ", fl, " mains ", mains, " ; 100 s simulées en ", Time.get_ticks_msec() - t0, " ms")
		v("attaques variées", acts.size() >= 6); v("il touche", sub.size() >= 3); v("rage", b.fureur and e.face.rage > 0.9); v("il vient se poser, et là on le frappe", poses >= 3 and frappe > 1.5); v("flaques", fl > 1); v("une main à la fois", mains <= 4); v("les dents touchent le sol", mord < 4.0); print("  bouche à ", mord, " m de la proie"); v("face_boss", h.face_boss)
		v("il sème des souvenirs", semes >= 1); b.action = ""; b._attente = 99.0; await att(0.3)
		var t9 = m.tournee; for x in b._lueurs: x[0].queue_free()
		b._lueurs.clear(); t9.souvenirs = 0; v("peau dure", absf(b._fragilite() - 0.12) < 0.01); v("lanterne vide", not t9.veilleuse()); b._semer(3); await att(2.2)
		for x in b._lueurs.duplicate():
			if is_instance_valid(x[0]): h.global_position = x[0].global_position - Vector3.UP   # le précédent a pu ramasser aussi celui-ci
			await att(0.1)
		v("ramassés", t9.souvenirs == 3); print("  souvenirs ", t9.souvenirs); h.global_position = Danger.au_sol(o + Vector3(0, 0.3, 14)); await att(0.2); v("lanterne levée", t9.veilleuse()); await att(2.0); v("il s'assoupit", b.berce > 4.0 and b._fragilite() > 1.5 and e.lune.ferme > 0.35 and t9.souvenirs == 0)
		b.action = ""; b._bout = false; b.berce = 5.0; b.pv = b.pv_max * 0.5; b._pose_pv = b.pv; b.subir(b.pv_max * 2.0, Vector3.ZERO, b.milieu()); v("une pose ne peut pas tout lui enlever", absf(b.pv / b.pv_max - 0.5 + BossLune.PART_POSE) < 0.02 and b.berce <= 0.6 and not b._bout); b.berce = 5.0; b.pv = 5.0; b._pose_pv = 5.0; b.subir(b.pv * 5.0, Vector3.ZERO, b.milieu()); await att(0.3); v("rien ne le tue", is_instance_valid(b) and not b.mort and b.pv >= 0.99 and b.pv < 2.0); v("la lanterne est pleine", t9.souvenirs == 3)
		b.subir(9999.0, Vector3.ZERO, b.milieu()); v("toujours là", not b.mort)
		b.berce = 0.01; await att(0.3); v("on l'endort", t9.veilleuse() and b.mort); await att(3.0); v("il se tait", e.lune.eveil < 0.4 and not c.boss_vaincus.is_empty()); await att(4.4); v("il redevient quelqu'un", t9.get_children().any(func(x): return x is Veilleur) and h.fige and e.lune.ferme > 0.95)
		var u9 = 0.0
		while u9 < 25.0 and e.chez_lune: await att(0.2); u9 += 0.2; e._passer = true
		await att(1.0); v("retour en ville", not is_instance_valid(b) and c.boss_vaincus.has("lune") and not e.chez_lune and not h.fige); v("il dort pour de vrai", e.lune.apaise and not r.present("lune")); await att(3.5); v("œil fermé", e.lune.ferme > 0.9); v("parchemin", c.maitrise.parchemins.has("Clair de lune"))
		# pas de lune : la chute flotte quand on tient le saut
		var vy = []
		for k in 2:
			h.global_position = e.to_global(Cite.LUNE + Vector3(8, 14, 0)); h.velocity = Vector3.ZERO
			if k: h.force_saut_tenu = true
			await att(0.7); vy.append(h.velocity.y)
		v("pas de lune", vy[1] > vy[0] * 0.6); print("  chute ", vy)
	print("bilan ", bon, " bons, ", faux, " faux")
