extends "base.gd"
# les sorts suivent leur cible : un gobelin court de côté, on vise 2 m à côté de lui. PART=a|b
var bon := 0; var faux := 0
func v(t, x):
	if x: bon += 1; print("OK   ", t)
	else: faux += 1; print("FAUX ", t)
func _ready():
	Partie.dev = true; super()
func scenario():
	Monstre.aveugle = true; c.mana_illimitee = true; c.maitrise.tout_debloque = true
	var l = ["Boule de feu", "Éclat de givre", "Étincelle", "Caillou", "Rafale", "Missile arcanique", "Trait de lumière", "Grosse boule de feu"] if OS.get_environment("PART") != "b" else ["Tornade de feu", "Pics de givre", "Jugement", "Cercle de lames", "Pluie de météores", "Tempête", "Soleil ardent", "Clair de lune", "Éclipse", "Pilier de roche"]
	var pas = int(OS.get_environment("SUR")) if OS.has_environment("SUR") else 1; var moi = int(OS.get_environment("MOI"))
	for i_ in l.size():
		if i_ % pas != moi: continue
		var nom = l[i_]
		if not Runes.RECETTES.any(func(x): return x.nom == nom): print("  pas de recette ", nom); continue
		place(); await att(0.2); m.dev.vider()
		await att(0.2); m.dev.apparaitre("gobelin", 1); await att(0.4)
		var g = null
		for x in get_tree().get_nodes_in_group("monstres"): if not x.mort and x.global_position.distance_to(h.global_position) < 40: g = x
		if g == null: v(nom + " : pas de gobelin", false); continue
		var av = -h.cam.global_basis.z; av.y = 0; av = av.normalized(); var cote = av.cross(Vector3.UP)
		g.pv_max = 100000.0; g.pv = 100000.0; g._vitesse = 0.0
		var o = h.global_position + av * 14.0 - cote * 4.0; g.global_position = Vector3(o.x, m.gen.hauteur(o.x, o.z) + 0.3, o.z)
		c.pv = c.pv_max; c.bloque = 0; c.surcharge = 0; c.epuise = 0; c._etourdi = 0; c.incante = 0; c.charge = -1.0
		sort(nom); c.vise_force = g.global_position + cote * 2.0 + Vector3.UP; c.lancer()
		var t = 0.0; var touche = -1.0; var dit = false
		while t < 7.0 and touche < 0:
			await get_tree().physics_frame; var dt = 1.0 / 60.0; t += dt
			if is_instance_valid(g):
				var q = g.global_position + cote * 4.5 * dt * (1.0 if fmod(t, 4.0) < 2.0 else -1.0); g.global_position = Vector3(q.x, g.global_position.y, q.z)
				c.vise_force = g.global_position + cote * 2.0 + Vector3.UP if c.incante > 0 else c.vise_force
				if g.pv < 99999.0: touche = t
				if not dit and c.incante <= 0:
					dit = true; print("  ", nom, " héros ", h.global_position, " gobelin ", g.global_position, " mort ", g.mort, " proie ", c.magie.viser(c.main(), c.vise_force, null), " verrou ", c.maitrise.manque(c.recette()), " mana ", c.mana)
		v("%s touche un gobelin qui court (%.1f s)" % [nom, touche], touche > 0)
		await att(3.0)
	print("bilan ", bon, " bons, ", faux, " faux")
