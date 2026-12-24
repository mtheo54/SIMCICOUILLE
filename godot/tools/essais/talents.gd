extends "base.gd"
# le talent de chaque classe : CLASSES=a,b (toutes par défaut) ; IMAGE=1 pour des captures. Mesure ce que chacun inflige en 12 s à quatre monstres.
var bon := 0; var faux := 0; var img := false; var total := 0.0
const PALE = ["scientifique", "ingenieur", "batisseur", "combattant", "pilote", "medecin", "policier", "entrepreneur", "survivaliste", "artiste", "athlete"]
func v(t, x):
	if x: bon += 1; print("OK   ", t)
	else: faux += 1; print("FAUX ", t)
func bande():
	for x in get_tree().get_nodes_in_group("monstres"): x.queue_free()
	await att(0.1)
	var l = []
	for i in 4:
		var q = Vector3(p.x, 0, p.y) + Vector3((i - 1.5) * 1.8, 0, 6.0 + (i % 2))
		var x = m.menaces.apparaitre(["gobelin", "sanglier", "gobelin", "tortue"][i], q, 6)
		x.pv_max = 99999.0; x.pv = 99999.0; x.alerte = true; x.vaincu.disconnect(c.ennemi_vaincu)
		x.touche.connect(func(_c, d): total += d); l.append(x)
	return l
func scenario():
	img = OS.has_environment("IMAGE"); m.repaires.process_mode = 4; m.interface.visible = true
	if OS.get_environment("CLASSES") == "regles": await regles(); print("bilan ", bon, " bons, ", faux, " faux"); return
	if OS.get_environment("CLASSES") == "ecrans":
		c.duo = ["combattant", "artiste"]; c.niveaux_spe = [6, 15]; c.calculer_stats(true); c._invuln = 99.0
		var k = 0
		for s in Elite.SORTES:
			var x = m.menaces.apparaitre(["gobelin", "loup", "sanglier", "squelette", "cactus", "crapaud", "gobelin"][k], Vector3(p.x + (k - 3) * 2.6, 0, p.y + 9.0 + absf(k - 3)), 6, 20.0, s); x.rythme = 0.0; k += 1
		Monstre.aveugle = true; place(); h.yaw_cam = PI; h._cap = 0.0; await att(1.2); h.yaw_cam = PI; await photo("elites")
		m.fiche.ouvrir(); await att(0.3); await photo("fiche"); m.fiche._survol = "pilote"; m.fiche._curseur = Vector2(1, 1); await att(0.1); await photo("fiche2"); m.fiche.fermer(); return
	var ids = Specialites.LISTE.keys() if not OS.has_environment("CLASSES") else OS.get_environment("CLASSES").split(",")
	var t = c.talents; var bilan = []
	for id in ids:
		var i = 0; c.duo = [id, "magicien" if id != "magicien" else "artiste"]; c.niveaux_spe = [6, 6]; c.calculer_stats(true); t.jauges.clear(); c.bouclier_pv = 0.0
		place(); h.yaw_cam = PI; h._cap = 0.0; var l = await bande(); place(); h.yaw_cam = PI; await att(0.4); total = 0.0; c.pv = c.pv_max * (0.5 if id == "medecin" else 1.0); var pv0 = c.pv
		c._invuln = 99.0                                 # immobile au milieu d'une bande, il finirait par tomber
		c.vise_force = l[1].global_position + Vector3.UP * 0.5
		var parti = t.lancer(i); await get_tree().physics_frame
		var etat = {"force": t.force, "conc": t.concentre, "cache": t.cache, "bouclier": c.bouclier_pv, "primes": l.filter(func(x): return x.prime).size()}
		if img: await att(1.05); await photo("talent_" + id)
		else: await att(1.0)
		var sonnes = l.filter(func(x): return x._etourdi > 0.4).size(); var leurres = l.filter(func(x): return x.joueur == t.leurre).size(); var chasse = l.filter(func(x): return x.alerte).size()
		c.vise_force = Vector3.INF
		await att(4.0); var soin = c.pv - pv0
		await att(6.0); c._invuln = 0.0
		bilan.append([id, int(total)])
		var bien = parti
		match id:
			"magicien": bien = bien and etat.conc == 3
			"combattant": bien = bien and etat.force > 7.0 and total > 0.0
			"hors_la_loi": bien = bien and etat.cache > 4.0 and chasse == 0
			"batisseur": bien = bien and etat.bouclier > 10.0 and total > 0.0
			"policier": bien = bien and sonnes >= 2
			"entrepreneur": bien = bien and etat.primes == 3
			"artiste": bien = bien and leurres >= 2 and total > 0.0 and l.all(func(x): return x.joueur == h)
			"medecin": bien = bien and soin > c.pv_max * 0.2
			_: bien = bien and total > 0.0
		v("%s : %s (%d dégâts en 11 s ; sonnés %d, leurrés %d, encore en chasse %d, soin %d)" % [id, Talents.LISTE[id][0], total, sonnes, leurres, chasse, soin], bien)
	print("  dégâts : ", bilan)
	print("bilan ", bon, " bons, ", faux, " faux")
func regles():
	var t = c.talents
	# lancer deux fois : pas prêt
	c.duo = ["magicien", "combattant"]; c.niveaux_spe = [6, 6]; t.jauges.clear(); t.lancer(0); v("pas deux fois de suite", not t.lancer(0))
	c.niveaux_spe = [15, 6]; t.jauges.clear(); v("deux charges au niveau 15", t.lancer(0) and t.lancer(0) and not t.lancer(0))
	c.niveaux_spe = [6, 6]; t.jauges.clear(); t.jauge("magicien"); t.jauges["magicien"] = [0, 0.3]; await att(0.6); v("se recharge", t.pret("magicien"))
	# lassitude : un grand sort en boucle s'use, puis se repose
	c.usure.clear(); Qualite.o.difficulte = 1
	for k in 6: c.usure["Tempête"] = float(c.usure.get("Tempête", 0.0)) + 0.16 * 6
	var las = c.lassitude("Tempête"); await att(8.0); v("le même grand sort s'use (−%d %%) puis se repose (−%d %%)" % [las * 100, c.lassitude("Tempête") * 100], las > 0.3 and c.lassitude("Tempête") < las - 0.15)
	# élites : chaque sorte naît, se bat et tombe
	c._invuln = 99.0
	for k in Elite.SORTES:
		var x = m.menaces.apparaitre("sanglier", Vector3(p.x + 3.0, 0, p.y + 3.0), 6, 20.0, k); x.alerte = true
		var base = 0.0; await att(1.6); var avant = x.pv; x.subir(40.0, Vector3.ZERO); base = avant - x.pv
		var ok = x.elite != null and x.pv_max > 100.0 and (base < 10.0 if k == "fer" else base > 25.0)
		if k == "fer": x.etre_pare(); x.etre_pare(); ok = ok and x.elite.blindage <= 0.0
		x.subir(99999.0, Vector3.ZERO); ok = ok and x.mort; await att(1.5); v("élite %s (%d PV)" % [k, avant], ok)
	# un rempart arrête un tir
	place(); h.yaw_cam = PI; await att(0.3); c.duo = ["batisseur", "magicien"]; t.jauges.clear(); t.lancer(0); await att(0.6); c.pv = c.pv_max; c._invuln = 0.0; c.bouclier_pv = 0.0; var pv = c.pv
	var tir = Danger.tir(m.menaces, h.global_position + Vector3(0, 0.6, 9), Vector3(0, 0, -14), 20.0, h, Color.RED, {"vie": 2.0}); await att(1.4); v("le rempart arrête un tir", c.pv >= pv - 0.1 and not is_instance_valid(tir))
	# difficulté : quatre réglages, de plus en plus durs
	var pvs = []
	for k in 4: Qualite.o.difficulte = k; var x = m.menaces.apparaitre("gobelin", Vector3(p.x + 9.0, 0, p.y), 5); pvs.append(int(x.pv_max)); x.queue_free()
	Qualite.o.difficulte = 1; v("difficulté : %s PV" % str(pvs), pvs[0] < pvs[1] and pvs[1] < pvs[2] and pvs[2] < pvs[3])
