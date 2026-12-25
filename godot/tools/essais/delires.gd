extends "base.gd"
# les formules oubliées : chacune sur trois gobelins et un ours de paille. PART=0..3 (trois sorts chacune) ; SORT=nom pour un seul ; TEMOIN=1 : des sorts connus
var bon := 0; var faux := 0
func v(t, x):
	if x: bon += 1; print("OK   ", t)
	else: faux += 1; print("FAUX ", t)
func _ready():
	Partie.dev = true; super()
func scenario():
	Monstre.aveugle = true; c.mana_illimitee = true; c.maitrise.tout_debloque = true; c.sans_repos = true; m.menaces.actif = false; c.invincible = true
	var l = Runes.OUBLIES.map(func(x): return x.nom); var p = int(OS.get_environment("PART"))
	if OS.has_environment("TEMOIN"): l = ["Tornade de feu", "Tornade glacée", "Soleil ardent", "Pluie de météores", "Tempête", "Cercle de lames", "Trou noir", "Jugement", "Orbes chercheurs", "Rayon écarlate", "Pics de givre", "Éclipse"]
	l = [OS.get_environment("SORT")] if OS.has_environment("SORT") else l.slice(p * 3, p * 3 + 3)
	for nom in l:
		place(); h.global_position += Vector3(0, 0, 130); h.global_position.y = m.gen.hauteur(h.global_position.x, h.global_position.z) + 0.3; h.yaw_cam = 0.0; h.pitch_cam = -0.16; await att(0.3); m.dev.vider(); await att(0.3)
		var av = -h.cam.global_basis.z; av.y = 0; av = av.normalized(); var cote = av.cross(Vector3.UP); var tas = []; var tot = [0.0]
		for i in 4:
			var q = h.global_position + av * (9.0 + 1.5 * (i % 2)) + cote * (i - 1.5) * 1.6
			var g = m.menaces.apparaitre("gobelin" if i < 3 else "sanglier", q, 5); g.pv_max = 100000.0; g.pv = 100000.0; g.touche.connect(func(_c, d): tot[0] += d); g.set_meta("sanctuaire", true); tas.append(g)
		await att(0.6); c.pv = c.pv_max; c.bloque = 0; c.surcharge = 0; c.epuise = 0; c._etourdi = 0
		var y0 = tas[0].global_position.y; var haut = 0.0; var danse = false; var gel = false
		sort(nom); var r = c.recette(); v(nom + " : reconnu", r.nom == nom and (OS.has_environment("TEMOIN") or r.combo == nom)); c.vise_force = tas[1].global_position + Vector3.UP * 0.6; c.lancer()
		var t = 0.0; var ph = 0
		while t < 12.5:
			await get_tree().physics_frame; t += 1.0 / 60.0; c.surcharge = 0
			for g in tas:
				if is_instance_valid(g): haut = maxf(haut, g.global_position.y - y0); danse = danse or g.danse > 0; gel = gel or g._gel > 0
			if OS.has_environment("IMAGES") and t > 0.9 + ph * 0.75 and ph < 6:
				await photo("delire_%s_%d" % [nom.left(4), ph]); ph += 1
		print("  %s : %.0f dégâts, monte à %.1f m%s%s" % [nom, tot[0], haut, ", danse" if danse else "", ", gèle" if gel else ""])
		v(nom + " blesse", tot[0] > 40.0)
		if nom in ["Chute vers le ciel", "Bulles", "Geysers"]: v(nom + " soulève", haut > 1.5)
		if nom == "Boule à facettes": v("ils dansent", danse)
		v(nom + " : tout le monde est retombé debout", tas.all(func(g): return not is_instance_valid(g) or g.envol <= 0 and absf(g.pantin.rotation.z) < 0.05 and g.global_position.y - m.gen.hauteur(g.global_position.x, g.global_position.z) < 1.5))
		if nom == "Phénix":
			v("le phénix est là", is_instance_valid(c.phenix)); c.invincible = false; c._invuln = 0; c._sans_coup = 0; c.subir(99999.0, Vector3.ZERO); v("il relève le héros", c.pv > 1 and c.pv < c.pv_max * 0.6 and h.actif_combat()); c.invincible = true
	print("bilan ", bon, " bons, ", faux, " faux")
