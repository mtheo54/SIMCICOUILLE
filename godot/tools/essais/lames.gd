extends "base.gd"
# planches des techniques d'armes. FAM=samourai ARTS=croissant,vague COEUR=braise FORME=4 ; ECRAN=1 : atelier et affichage
var cam: Camera3D


func scenario() -> void:
	c.maitrise.tout_debloque = true
	c.sans_repos = true
	c.mana_illimitee = true
	Monstre.aveugle = true
	var fam := OS.get_environment("FAM") if OS.has_environment("FAM") else "samourai"
	c.duo = [fam, "combattant" if fam != "combattant" else "policier"]
	c.niveaux_spe = [12, 12]
	var forme := int(OS.get_environment("FORME")) if OS.has_environment("FORME") else 4
	c.maitrise.sorts[Combat.cle_arme(fam)] = {"niv": Armes.FORMES[forme], "xp": 0.0}
	c.calculer_stats(true)
	c.recompiler()
	if OS.has_environment("ECRAN"):
		await _ecrans(fam)
		return
	cam = Camera3D.new()
	add_child(cam)
	m.interface.visible = false
	var cote := OS.has_environment("COTE")
	for a in OS.get_environment("ARTS").split(","):
		var g := {Armes.CENTRE: OS.get_environment("COEUR") if OS.has_environment("COEUR") else "braise", Vector2i(0, -1): a, Vector2i(1, 0): "doublure", Vector2i(-1, 0): "allonge"}
		c.armes_de(fam)[0] = g
		c.recompiler()
		c.choisir(0)
		place()
		var cible = m.menaces.apparaitre("gobelin", Vector3(p.x, 0, p.y - 8.0), 30, 20.0, "")
		await att(0.8)
		c.vise_force = cible.global_position + Vector3.UP * 0.8
		cam.make_current()
		cam.fov = 60
		if cote:
			cam.global_position = h.global_position + Vector3(7.5, 2.6, -2.5)
			cam.look_at(h.global_position + Vector3(0, 1.3, -3.0))
		else:
			cam.global_position = h.global_position + Vector3(3.6, 2.6, 6.0)
			cam.look_at(h.global_position + Vector3(0, 1.4, -4.0))
		if a == "coups":
			for i in 3:
				c.frapper()
				await att(0.12)
				await photo("lame_%s_coup%d" % [fam, i])
				await att(maxf(c._coup_t + 0.02, 0.05))
		else:
			c.technique()
			var t := 0.0
			var k := 0
			for q in [0.2, 0.4, 0.62, 0.8, 1.0, 1.35]:
				await att(q - t)
				t = q
				await photo("lame_%s_%s_%d" % [fam, a, k])
				k += 1
		await att(1.6)
		if is_instance_valid(cible):
			cible.queue_free()
		await att(0.2)


func _ecrans(fam: String) -> void:
	await att(1.0)
	await photo("lame_hud")
	m.forge.ouvrir()
	await att(0.4)
	c.armes_de(fam)[0] = Armes.grille_de(Armes.plans(fam)[-1], fam)
	c.recompiler()
	await att(0.5)
	await photo("lame_atelier")
	m.forge.fermer()
	await att(0.3)
	await photo("lame_hud2")
	c.duo = ["magicien", fam]
	c.calculer_stats(true)
	c.recompiler()
	m.forge.ouvrir()
	await att(0.4)
	await photo("lame_forge")
	m.forge.montrer_atelier()
	await att(0.4)
	await photo("lame_atelier2")
	m.forge.fermer()
	await att(0.3)
	await photo("lame_hud3")
