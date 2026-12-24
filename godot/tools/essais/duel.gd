extends "base.gd"
# équilibre des classes : un pilote automatique toujours pareil joue chaque duo 40 s contre une bande de quatre monstres sans cesse remplacés.
# GRANDS=1 : vrais sorts ; TIR=1 : jamais au corps à corps
# CLASSES=a,b  AVEC=magicien,combattant  NIV=8 (niveau de chaque classe)  SECS=40 ; donne dégâts et vaincus par minute, et vies perdues par minute
var inflige := 0.0; var recu := 0.0; var morts := 0
var bilan := {"sorts": 0, "techniques": 0, "coups": 0, "sans_mana": 0, "attend": 0}
func scenario():
	m.repaires.process_mode = 4; Qualite.o.difficulte = 1; seed(7)
	var niv = int(OS.get_environment("NIV")) if OS.has_environment("NIV") else 8; var secs = float(OS.get_environment("SECS")) if OS.has_environment("SECS") else 40.0
	if OS.has_environment("GRANDS"):                   # des sorts de rang moyen au lieu de ceux du départ
		c.maitrise.tout_debloque = true; var g = ["Grosse boule de feu", "Cristaux", "Pilier de roche", "Tapis de feu", "Rayon écarlate", "Jugement"]
		for i in 6: c.grilles[i] = R.grille_de(g[i])
		c.recompiler()
	for id in OS.get_environment("CLASSES").split(","):
		for av in OS.get_environment("AVEC").split(","):
			var autre = av if av != id else "medecin"
			for cl in [id, autre]: c.maitrise.sorts[Combat.cle_arme(cl)] = {"niv": clampi(niv / 2 + 1, 1, 10), "xp": 0.0}
			for rc in c.recettes: c.maitrise.sorts[String(rc.nom)] = {"niv": clampi(niv / 2 + 1, 1, 10), "xp": 0.0}      # autant de métier que pour les armes
			c.repos.clear()
			c.duo = [id, autre]; c.niveaux_spe = [niv, niv]; c.talents.jauges.clear(); c.usure.clear(); c.calculer_stats(true); c.recompiler(); c.xp = [0.0, 0.0]
			for x in get_tree().get_nodes_in_group("monstres"): x.queue_free()
			place(); await att(0.3); inflige = 0.0; recu = 0.0; morts = 0; var t = 0.0; var bande = []; var k = 0; var garde = 0.0; var esp = 0; var pv = c.pv; var sort_t = 0.0; var tal = 0
			while t < secs:
				await get_tree().physics_frame; t += 1.0 / 60.0
				bande = bande.filter(func(x): return is_instance_valid(x) and not x.mort)
				while bande.size() < 4:
					var a = esp * 2.4; var q = h.global_position + Vector3(sin(a), 0, cos(a)) * 11.0
					var x = m.menaces.apparaitre(["gobelin", "loup", "sanglier", "squelette", "crapaud"][esp % 5], q, niv); esp += 1; x.alerte = true
					x.touche.connect(func(_c, d): inflige += d); x.vaincu.disconnect(c.ennemi_vaincu); x.vaincu.connect(func(_c): morts += 1); bande.append(x)
				if c.pv < pv: recu += pv - c.pv
				if c.pv < c.pv_max * 0.3: c.pv = c.pv_max * 0.7
				pv = c.pv
				for i in 2: if int(c.niveaux_spe[i]) != niv: c.niveaux_spe[i] = niv
				var pres = null; var d = 99.0
				for x in bande:
					var e = x.global_position.distance_to(h.global_position)
					if e < d: d = e; pres = x
				if pres == null: continue
				var v = pres.milieu() - h.cam.get_camera_transform().origin; c.vise_force = pres.milieu()
				var w = pres.global_position - h.global_position; h.yaw_cam = atan2(-w.x, -w.z)
				# une parade sur deux au bon moment
				garde -= 1.0 / 60.0
				var l = Alerte.menaces(h)
				if garde < -0.6 and not l.is_empty() and l[0][2] < 0.2: k += 1; garde = 0.35 if k % 2 else -0.3; if k % 2: c.parer()
				if c.parade:
					if garde <= 0.0: c.parade = false
					continue
				if c.talents.pret(id) and d < 9.0 and c.talents.lancer(0): tal += 1
				sort_t -= 1.0 / 60.0
				if not c.avec_magie():             # sans magicien : coups, techniques, et il change d'arme quand la sienne se recharge
					var loin = {"tir": 40.0, "obus": 40.0, "arc": 40.0}.get(c.arme().genre, c.arme().portee + 0.6)
					if d > loin and w.length() > 1.5: h.velocity += w.normalized() * 1.6
					if sort_t <= 0.0 and c._coup_t <= 0.0 and d < maxf(loin, 7.0):
						sort_t = 0.6
						for q in 6:
							if c.attente(c.cle_technique(q)) <= 0.0 and c.manque_arme(c.fiche_arme(c.emplacement_arme(q)[0], c.emplacement_arme(q)[1])) == "": c.choisir(q); c.technique(); break
					if d < loin: c.frapper()
				elif c.charge < 0.0 and c.incante <= 0.0 and sort_t <= 0.0:      # avec un magicien : le premier sort prêt, sinon la technique, sinon un coup
					var pret := -1
					for q in 6:
						var n = (c.choix + 1 + q) % 6
						if c.attente(String(c.recettes[n].nom)) <= 0.0 and c.mana >= c.cout_sort(c.recettes[n]): pret = n; break
					if pret < 0: bilan["sans_mana" if range(6).any(func(q): return c.attente(String(c.recettes[q].nom)) <= 0.0) else "attend"] += 1
					if pret >= 0: sort_t = 0.35; c.choisir(pret); c.lancer(); bilan.sorts += 1
					elif d < 7.0 and c.attente(c.cle_technique()) <= 0.0 and c._coup_t <= 0.0: sort_t = 0.6; c.technique(); bilan.techniques += 1
					elif d < c.arme().portee + 0.6: c.frapper()
				elif c.charge >= 0.0: c.relacher()
			c.vise_force = Vector3.INF
			print("BILAN ", id, " ", autre, " ", bilan, " mana ", int(c.mana), "/", int(c.mana_max), " sorts ", c.recettes.map(func(r): return "%s p%.1f n%d" % [r.nom, r.puissance, c.maitrise.niveau(r.nom)])); for q in bilan: bilan[q] = 0
			print("DUEL %s %s %d %d %.2f %d %d" % [id, autre, inflige * 60.0 / secs, morts * 60.0 / secs, recu / c.pv_max * 60.0 / secs, c.pv_max, tal])
