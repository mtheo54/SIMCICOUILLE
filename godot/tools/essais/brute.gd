extends "arenes.gd"
# Les morts au mauvais moment : le boss (ou le héros) tombe pendant qu'un sort, une arme ou une technique est en l'air.
# Dans la version distribuée, la moindre erreur « objet déjà libéré » ferme le jeu : ici elles se lisent (SCRIPT ERROR).
# GR = graine, SECS = secondes de jeu, LIEU = arene | place (sur place, comme à plusieurs), BOSS = liste
const CL = ["magicien", "scientifique", "ingenieur", "batisseur", "combattant", "pilote", "medecin", "hors_la_loi", "policier", "entrepreneur", "survivaliste", "artiste", "athlete", "samourai", "furry"]
func scenario():
	var r = RandomNumberGenerator.new(); r.seed = int(env("GR", "1")); seed(r.seed); var secs = float(env("SECS", "240")); var place = env("LIEU", "arene") == "place"
	Arene.actives = not place; m.menaces.actif = place; h.fige = false; c.boss_vaincus.clear(); var l = env("BOSS", "roi_gobelin,chene,hydre,ver,yeti,kitsune,colosse").split(","); var t0 = Engine.get_physics_frames(); var n = 0
	c.maitrise.tout_debloque = true; for x in CL: c.changer_duo(1, x)
	while (Engine.get_physics_frames() - t0) / float(Engine.physics_ticks_per_second) < secs:
		var id = l[r.randi() % l.size()]; if place and not m.repaires.lieux.has(id): id = "roi_gobelin"
		c.changer_duo(0, CL[r.randi() % CL.size()]); c.changer_duo(1, CL[r.randi() % CL.size()] if r.randf() < 0.5 else "magicien"); c.pv = c.pv_max; n += 1
		var a = null; var b = null
		if place:
			h.global_position = sol_a(m.repaires.lieux[id] + Vector3(0, 0, 14)); await att(0.3); b = m.repaires.vivants.get(id); if not is_instance_valid(b): b = m.repaires.appeler(id)
			await att(0.2); if b.etat == "dort": b._reveil()
		else:
			a = await entrer(id); if a == null: print("PAS ENTRÉ ", id); continue
			b = await combattre(a)
		var fin = r.randf_range(0.5, 7.0); var t = 0.0; var fait = []
		while t < fin + 3.0 and is_instance_valid(b):
			if t >= fin and not b.mort: b.pv = 1.0; b.subir(b.pv_max * 3.0, Vector3.ZERO, b.milieu())
			if not is_instance_valid(b): break
			var q = b.global_position + Vector3(sin(t), 0, cos(t)) * r.randf_range(5, 16); if r.randf() < 0.3: h.global_position = Vector3(q.x, h.global_position.y + 0.3, q.z)
			h.yaw_cam = atan2(h.global_position.x - b.global_position.x, h.global_position.z - b.global_position.z); h.pitch_cam = r.randf_range(-0.3, 0.2)
			c.mana = c.mana_max; c.bloque = 0.0; c.surcharge = 0.0; c.epuise = 0.0; c._etourdi = 0.0; c.repos.clear()
			match r.randi() % 10:
				0, 1, 2: if c.avec_magie(): var s = Runes.RECETTES[r.randi() % Runes.RECETTES.size()].nom; fait.append(s); sort(s); c.force_clic = true; c.lancer()
				3, 4: c.frapper()
				5: c.technique(); fait.append("tech " + c.duo[0])
				6: c.parer()
				7: c.talents.lancer(r.randi() % 2)
				9: h._utiliser_grappin()
				8: if r.randf() < 0.25: c._invuln = 0.0; c.invincible = false; h.subir(c.pv_max * 5.0, Vector3.ZERO, true); fait.append("mort du héros")
			var d = r.randf_range(0.05, 0.6); await att(d); t += d; c.force_clic = false
		print("%d %s %s %s" % [n, id, c.duo, fait])
		if not place:
			for j in 160: if Arene.dedans != null or m.envers.occupe: await att(0.1)
			if Arene.dedans: Arene.dedans.sortir(); await att(3.0)
		else: await att(r.randf_range(0.5, 4.0)); m.repaires._morts.clear()
	print("BRUTE FINI : %d combats, nœuds %d, orphelins %d, mémoire %d Mo" % [n, get_tree().get_node_count(), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), OS.get_static_memory_usage() / 1048576])

func sol_a(p: Vector3) -> Vector3: return Vector3(p.x, m.gen.hauteur(p.x, p.z) + 1.0, p.z)
