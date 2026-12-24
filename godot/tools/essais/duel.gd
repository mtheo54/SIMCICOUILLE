extends "base.gd"
# équilibre des classes : un pilote automatique toujours pareil joue chaque duo 40 s contre une bande de quatre monstres sans cesse remplacés.
# GRANDS=1 : vrais sorts ; TIR=1 : jamais au corps à corps
# CLASSES=a,b  AVEC=magicien,combattant  NIV=8 (niveau de chaque classe)  SECS=40 ; donne dégâts et vaincus par minute, et vies perdues par minute
var inflige := 0.0; var recu := 0.0; var morts := 0
func scenario():
	m.repaires.process_mode = 4; Qualite.o.difficulte = 1; seed(7)
	var niv = int(OS.get_environment("NIV")) if OS.has_environment("NIV") else 8; var secs = float(OS.get_environment("SECS")) if OS.has_environment("SECS") else 40.0
	if OS.has_environment("GRANDS"):                   # des sorts de rang moyen au lieu de ceux du départ
		c.maitrise.tout_debloque = true; var g = ["Grosse boule de feu", "Cristaux", "Pilier de roche", "Tapis de feu", "Rayon écarlate", "Jugement"]
		for i in 6: c.grilles[i] = R.grille_de(g[i])
	for id in OS.get_environment("CLASSES").split(","):
		for av in OS.get_environment("AVEC").split(","):
			var autre = av if av != id else "medecin"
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
				if d < 2.8 and not OS.has_environment("TIR"): c.frapper()
				elif sort_t <= 0.0 and c.charge < 0.0 and c.incante <= 0.0: sort_t = 0.7; c.choisir((c.choix + 1) % 6 if c.get("choix") != null else 0); c.lancer()
				elif c.charge >= 0.0: c.relacher()
			c.vise_force = Vector3.INF
			print("DUEL %s %s %d %d %.2f %d %d" % [id, autre, inflige * 60.0 / secs, morts * 60.0 / secs, recu / c.pv_max * 60.0 / secs, c.pv_max, tal])
