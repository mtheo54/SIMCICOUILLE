extends "clans.gd"
# la nuit des cauchemars, seul : lancer, vagues, bannière, tours, héros visé, fin, caisse, record. Avec --image : trois images
func scenario():
	var k = Reseau.clans; var im = DisplayServer.get_name() != "headless"; k.fonder("Les Veilleurs", "epee", 5); m.repaires.process_mode = 4; c.niveaux_spe = [15, 15]; c.calculer_stats(true); c.pv = c.pv_max; c.invincible = true
	v("sans village, pas de nuit", k.veiller() != "" and k.nuit == null); var p = ou_planter(); h.global_position = Vector3(p.x + 6, m.gen.hauteur(p.x + 6, p.y) + 0.5, p.y); await att(0.5); k.demander("planter", [p.x, p.y]); k.camp().tresor = 3000
	for x in [["maison", 12.0, 0.0, 0.0], ["rempart", 0.0, 14.0, 0.0], ["porte", 0.0, -14.0, 0.0], ["echoppe", 8.0, 9.0, 0.5]]: k.demander("batir", x)
	m.ecran_clan.ouvrir(); await att(0.3)
	if im: await photo("nuit_ecran")
	m.ecran_clan.fermer(); await att(0.2); v("elle tombe (%s)" % k.veiller(), k.nuit != null and k.nuit.actif); var n = k.nuit; v("deux murs : la bannière tient mieux (%d)" % n.coeur_max, n.coeur_max == 108.0); v("une seule à la fois", k.veiller() != "")
	n._pause = 0.1; await att(0.6); v("première vague : %d bêtes" % n._vivants.size(), n.vague == 1 and n._vivants.size() == 4); v("elles visent la bannière", n._vivants.all(func(x): return x.joueur == n._mat))
	var d0 = n._vivants[0].global_position.distance_to(n.global_position); await att(3.0); v("elles marchent dessus (%.0f m → %.0f m)" % [d0, n._vivants[0].global_position.distance_to(n.global_position)], n._vivants[0].global_position.distance_to(n.global_position) < d0 - 6.0)
	if im: h.global_position = n.global_position + Vector3(0, 1.0, 5.0); h.yaw_cam = atan2(h.global_position.x - n._vivants[0].global_position.x, h.global_position.z - n._vivants[0].global_position.z); await att(0.6); await photo("nuit_vague")
	h.global_position = n.global_position + Vector3(0, 1.0, 26.0); h.velocity = Vector3.ZERO; await att(0.4)
	for x in n._vivants: x.global_position = n.global_position + Vector3(randf_range(-1.5, 1.5), 0.6, randf_range(-2.5, -1.5))
	var c0 = n.coeur; await att(2.0); v("à son pied, elles la rongent (%.0f → %.0f)" % [c0, n.coeur], n.coeur < c0 - 3.0)
	h.global_position = n._vivants[0].global_position + Vector3(2.0, 0.5, 0); await att(0.6); v("qui s'approche devient la proie", n._vivants.any(func(x): return x.joueur == h))
	n._tours.append([n.global_position + Vector3.UP * 7.0, 0.0]); var pv0 = n._vivants.reduce(func(s, x): return s + x.pv, 0.0); await att(0.2); v("une tour tire", n._vivants.reduce(func(s, x): return s + x.pv, 0.0) < pv0); n._tours.clear()
	var tuer = func(): for x in n._vivants.duplicate(): if is_instance_valid(x): x.subir(1e7, Vector3.UP)
	for i in 4: tuer.call(); n._pause = 0.05; await att(0.35)
	v("cinquième vague : un gardien", n.vague == 5 and n._vivants.any(func(x): return x.espece == "gardien")); v("elles sont plus nombreuses et plus fortes (%d, niveau %d)" % [n._vivants.size(), n._vivants[0].niveau], n._vivants.size() == 9)
	if im: h.global_position = n.global_position + Vector3(0, 1.0, 4.0); var g = n._vivants[-1]; h.yaw_cam = atan2(h.global_position.x - g.global_position.x, h.global_position.z - g.global_position.z); await att(5.0); await photo("nuit_gardien")
	var t0 = k.camp().tresor; var reste = n._vivants.duplicate(); n.coeur = 0.0; await att(0.3); v("la bannière tombe : le jour revient", k.nuit == null and reste.all(func(x): return not is_instance_valid(x) or x.is_queued_for_deletion()))
	v("quatre vagues tenues : +%d pièces, record gardé" % (k.camp().tresor - t0), k.camp().tresor - t0 >= Cauchemars.butin(4) and Cauchemars.record(k.camp()) == 4 and Clans._camp_sur(JSON.parse_string(JSON.stringify(k.camp()))).nuit == 4); v("rien n'est cassé au village", k.camp().batis.size() == 4)
	if im: await photo("nuit_fin")
	k.veiller(); await att(0.2); k.demander("jour", []); await att(0.2); v("on peut sonner le jour, le record reste", k.nuit == null and Cauchemars.record(k.camp()) == 4)
	print("bilan ", bon, " bons, ", faux, " faux")
