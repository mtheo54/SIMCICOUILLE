extends "base.gd"
# Ce que l'on voit d'un ami en ligne, sans réseau : son familier, son skate, sa bête. Images ami_*. PHOTO=1 pour les images
var bon := 0
func v(t, k): bon += int(k); print("%s : %s" % ["OK  " if k else "FAUX", t])
func scenario():
	Reseau.ma_zone = 0; m.menaces.actif = false; c.invincible = true; p = Vector2(0, 20); place()
	var ph = OS.has_environment("PHOTO"); var cam = Camera3D.new(); cam.fov = 45; add_child(cam)
	if ph: m.interface.visible = false; m.interface.process_mode = 4; m.herbe.visible = false; m.messages.visible = false
	var a = Compagnon.new(); m.add_child(a); var f = {"nom": "Ami", "classe": "samourai", "tenue": "defaut", "niveau": 5, "zone": 0, "teinte": 1, "arme": [], "clan": {}}
	a.installer(7, f, m); a.fiche(f)
	var envoi = func(t):
		while t > 0.0:
			var d = Compagnon.emballer(h, c); d[0] = d[0] + Vector3(2.2, 0, 0); a.recevoir(bytes_to_var(var_to_bytes(d))); await att(0.05); t -= 0.05
	var rates = []; var fam = []
	for k in Specialites.LISTE:
		f = f.duplicate(); f.classe = k; h.changer_classe(k); a.fiche(f); place(); await envoi.call(0.3)
		h.skate.monter(); await envoi.call(0.7); var s = a.skate
		if not (a.visible and s.is_visible_in_tree() and s._veh_classe == k and is_instance_valid(s._vehicule) and not s._planche.visible): rates.append(k)
		var x = a.familier; var y = m.familier; var corps = x._ryu_segs[0] if k == "samourai" else x
		if not (x.is_visible_in_tree() and x._classe == k and (x._ryu_segs.size() == 13 if k == "samourai" else is_instance_valid(x._corps)) and corps.global_position.distance_to(a.global_position) < 6.0): fam.append(k)
		if ph: cam.global_position = h.global_position + Vector3(1.1, 1.7, 5.4); cam.look_at(h.global_position + Vector3(1.1, 1.0, 0)); cam.make_current(); cam.reset_physics_interpolation(); await envoi.call(0.05); await photo("ami_" + k)
		h.skate.descendre(); await envoi.call(0.15)
		if a.skate.is_visible_in_tree(): rates.append(k + " reste")
	v("chaque classe a son skate chez l'ami %s" % [rates], rates.is_empty() and Specialites.LISTE.size() == 17); v("et son familier, près de lui %s" % [fam], fam.is_empty())
	v("les roues tournent", a.skate._roues.size() == 0 or a.skate._roues[0][1] > 0.02)
	var g = Node3D.new(); m.add_child(g); g.add_to_group("gemmes"); g.global_position = a.global_position + Vector3(3, 1, 0); a.familier._ramasser_gemmes(a.global_position); v("il ne prend pas nos gemmes", g.global_position.distance_to(a.global_position + Vector3(3, 1, 0)) < 0.1); g.queue_free()
	f = f.duplicate(); f.classe = "furry"; h.changer_classe("furry"); a.fiche(f); h.activer_loup_garou(2.6); await envoi.call(1.8); v("sa bête aussi", a.bete != null and a.modele.scale.x > 1.3)
	if ph: cam.global_position = h.global_position + Vector3(1.1, 1.7, 6.0); await envoi.call(0.05); await photo("ami_bete")
	await envoi.call(2.4); v("puis elle repart", a.bete == null and a.modele.scale.is_equal_approx(Vector3.ONE))
	f = f.duplicate(); f.zone = 1; a.fiche(f); await att(0.2); v("ailleurs, on ne voit plus ni lui ni son familier", not a.familier.is_visible_in_tree())
	print("== %d bons" % bon)
