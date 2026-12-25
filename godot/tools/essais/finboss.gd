extends "arenes.gd"
# La mort d'un boss, jusqu'au retour dans le monde, comme chez un joueur : premier boss, vraie fenêtre, vrais sorts, plusieurs fois.
# BOSS=roi_gobelin,chene TOURS=3. Se lance aussi avec le moteur de la version distribuée (GODOT=…/windows_release_x86_64.exe).
func dit(t): print("[%.1f] %s   mémoire %d Mo, vidéo %d Mo, nœuds %d, orphelins %d" % [Time.get_ticks_msec() / 1000.0, t, OS.get_static_memory_usage() / 1048576, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])
func scenario():
	Arene.actives = true; m.menaces.actif = false; h.fige = false; c.boss_vaincus.clear()
	var sorts = ["Boule de feu", "Tempête", "Fusion nucléaire", "Faille", "Tornade", "Météore"].filter(func(x): return Runes.RECETTES.any(func(r): return r.nom == x))
	for tour in int(env("TOURS", "2")):
		for b0 in env("BOSS", "roi_gobelin").split(","):
			dit("entrée %s, tour %d" % [b0, tour]); c.pv = c.pv_max; var a = await entrer(b0); var b = await combattre(a); c.invincible = true; dit("combat")
			var fin = Time.get_ticks_msec() + int(env("DUREE", "9")) * 1000; var k = 0
			while Time.get_ticks_msec() < fin and is_instance_valid(b) and not b.mort:
				sort(sorts[k % sorts.size()]); k += 1; c.mana = c.mana_max; c.bloque = 0.0; c.surcharge = 0.0; c.epuise = 0.0; c._etourdi = 0.0
				if b.pv < b.pv_max * 0.7: b.pv = b.pv_max * 0.7
				h.yaw_cam = atan2(h.global_position.x - b.global_position.x, h.global_position.z - b.global_position.z); c.force_clic = true; c.lancer(); await att(0.9); c.force_clic = false; await att(0.4)
			if is_instance_valid(b) and not b.mort:
				if env("ACTION", "") != "": b.suite = [env("ACTION", "")]; b._attente = 0.0; await att(1.0)
				b.pv = 1.0; b.subir(b.pv_max * 3.0, Vector3.ZERO, b.milieu())
			for j in 40: if is_instance_valid(b) and not b.mort: b.pv = 1.0; b.subir(b.pv_max * 3.0, Vector3.ZERO, b.milieu()); await att(0.25)
			dit("mort"); for j in 200: if Arene.dedans != null or m.envers.occupe: await att(0.1)
			dit("sorti"); await att(4.0); dit("revenu"); v("%s : revenu dans le monde, tour %d" % [b0, tour], Arene.dedans == null and not h.fige and not get_tree().paused and h.cam.current)
