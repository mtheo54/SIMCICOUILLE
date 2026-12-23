extends "base.gd"
# robots : chacun remarque le héros, l'attaque, touche, encaisse, meurt ; ESP pour n'en faire qu'un
var bon := 0; var faux := 0
func v(t, c):
	if c: bon += 1; print("OK   ", t)
	else: faux += 1; print("FAUX ", t)
func scenario():
	var e = m.envers; e.entrer(); e.arriver(e.cab_depart); e.rondes.actif = false
	var r = e.rondes
	for esp in ["guetteur", "limier", "milicien", "tisseuse"]:
		h.global_position = Vector3(-8, Envers.FOND + 0.4, 8); h.velocity = Vector3.ZERO
		c.pv = c.pv_max
		await att(0.3)
		var b = r.apparaitre(esp, Vector3(-8, Envers.FOND + (3.6 if esp == "guetteur" else 0.4), -4), 5)
		var pv = c.pv; var acts = {}; var pmin = 99.0; var ymin = 99.0; var ymax = -99.0; var t = 0.0; var sub = 0.0; var der = pv
		while t < 11.0:
			await att(0.1); t += 0.1; acts[b.action] = true
			pmin = minf(pmin, b.global_position.distance_to(h.global_position)); ymin = minf(ymin, b.global_position.y - Envers.FOND); ymax = maxf(ymax, b.global_position.y - Envers.FOND)
			if c.pv < der: sub += der - c.pv
			c.pv = c.pv_max; der = c.pv
		print("  ", esp, " actions ", acts.keys(), " dégâts ", snappedf(sub, 0.1), " dist min ", snappedf(pmin, 0.1), " y ", snappedf(ymin, 0.1), "..", snappedf(ymax, 0.1))
		v(esp + " attaque et touche", acts.size() >= 3 and sub > 0.0)
		v(esp + " tient sur le sol", ymin > -0.5 and ymax < 9.0)
		var x0 = c.maitrise if false else 0
		b.subir(b.pv * 3.0, Vector3(0, 0, -6), b.milieu())
		await att(0.4)
		v(esp + " détruit", not is_instance_valid(b))
	# patrouilles
	r.actif = true; c.pv = c.pv_max
	var n = 0; var noms = {}
	for l in [[0, -150], [-620, -300], [560, -420], [40, -760], [-700, -900], [330, -640], [-190, -1180]]:
		var z = l[1]
		h.global_position = Vector3(l[0], Envers.FOND + Cite.sol(l[0], z) + 0.4, z); h.velocity = Vector3.ZERO
		for k in 8: await att(0.5); c.pv = c.pv_max
		var q = 0
		for x in get_tree().get_nodes_in_group("monstres"):
			if x is Robot: q += 1; noms[x.espece] = int(noms.get(x.espece, 0)) + 1
		print("  ", l, " robots ", q, " ", Plan.LIEUX[Cite.zone(l[0], z)][1]); n += q
	v("patrouilles présentes", n >= 8 and noms.size() >= 3)
	v("pas trop de robots", get_tree().get_nodes_in_group("monstres").size() < 30)
	e.sortir(); await att(0.3)
	v("plus rien en remontant", get_tree().get_nodes_in_group("monstres").filter(func(x): return x is Robot).is_empty() and not Danger.ville)
	print("bilan ", bon, " bons, ", faux, " faux")
