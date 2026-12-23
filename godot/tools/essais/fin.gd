extends "base.gd"
# vues à contrôler d'un coup d'œil : PART=chargement (descente), menu (portrait de la pause), sorts (grands sorts sans déformation qui traîne)
func _ready():
	Partie.dev = true; super()
func scenario():
	h.fige = false; h.actif = true; Monstre.aveugle = true
	match OS.get_environment("PART"):
		"chargement":
			var t0 = Time.get_ticks_msec(); m.dev.aller_bas(func(): pass); var n = 0
			while n < 3 and Time.get_ticks_msec() - t0 < 30000:
				await get_tree().process_frame
				if m.envers.voile and m.envers.voile.avance > 0.2 + 0.3 * n: await photo("chargement_%d" % n); n += 1
			print("prêt en ", Time.get_ticks_msec() - t0, " ms")
		"menu":
			await att(1.0); m.menu.ouvrir(); await att(1.2); await photo("menu_pause")
		"sorts":
			c.mana_illimitee = true; c.maitrise.tout_debloque = true
			for nom in ["Trou noir", "Éclipse", "Pluie de météores"]:
				if not R.RECETTES.any(func(x): return x.nom == nom): print("absent ", nom); continue
				place(); c.incante = 0; c.charge = -1.0; c.bloque = 0; c.surcharge = 0; sort(nom); c.vise_force = h.global_position - h.cam.global_basis.z * 18.0; c.lancer()
				while c.incante > 0: await get_tree().process_frame
				await att(0.05); await photo("sort_%s_a" % nom.replace(" ", "_").replace("É", "E").replace("é", "e")); await att(1.2); await photo("sort_%s_b" % nom.replace(" ", "_").replace("É", "E").replace("é", "e")); await att(5.0)
		"film":
			c.invincible = true; h.yaw_cam = 0.0; Monstre.aveugle = false; var P = load("res://tools/essais/parade.gd")
			for q in [["sanglier", 9.0, false], ["sanglier", 9.0, true], ["gobelin", 3.5, true], ["squelette", 7.0, true], ["feu_follet", 8.0, true]]:
				place(); var g = Monstre.new(); g.monde = m.gen; g.eveil = 40.0; g.magie = c.magie; m.add_child(g)
				var a = (-h.cam.global_basis.z).slide(Vector3.UP).normalized().rotated(Vector3.UP, -0.22); var o = h.global_position + a * q[1]
				g.global_position = Vector3(o.x, m.gen.hauteur(o.x, o.z) + 0.3, o.z); g.preparer(q[0], 1, h); g.maison = g.global_position; g.alerte = true; g._n_repos = 0.0; g.pv_max = 400.0; g.pv = 400.0
				var t = 0.0; var n0 = c.parades_nettes; var apres = -1.0; var lache = 0.0
				while t < 5.0 and (apres < 0 or t < apres + 1.3):
					await get_tree().process_frame; t += get_process_delta_time(); var l = Alerte.menaces(h)
					if q[2] and not c.parade and not l.is_empty() and l[0][2] < 0.17: c.parer(); lache = t + 0.4
					elif c.parade and t > lache: c.parade = false
					if apres < 0 and (c.parades_nettes > n0 or not q[2] and h._touche_t < 0.1 and t > 1.0): apres = t
				c.parade = false; g.queue_free(); await att(0.25)
			# passer derrière une maison
			m.dev.vider(); h.global_position = Vector3(76, m.gen.hauteur(76, -46) + 0.2, -46); h.velocity = Vector3.ZERO; h.yaw_cam = 0.9; h.pitch_cam = -0.2; m.herbe.suivre(h.global_position, true)
			var tt = 0.0
			while tt < 6.0: await get_tree().process_frame; var dt = get_process_delta_time(); tt += dt; h.yaw_cam += dt * 0.95
