extends "base.gd"
# pêcheurs, paysans, voyageurs, bavards, enfants ; et les gens ordinaires du dessous. PART=haut|bas ; IMAGES=1
var im = OS.has_environment("IMAGES")
func v(t, x): print("OK   " if x else "FAUX ", t)
func _ready():
	Partie.dev = true; super()
func voir(x, nom, loin = 4.5, tour = 0.6):
	h.actif = false; h.fige = true; h.modele.visible = false; m.interface.visible = false; var p: Vector3 = x.global_position; var a = x.rotation.y + tour
	h.global_position = p + Vector3(sin(a + 2.0), 0.2, cos(a + 2.0)) * 9.0
	if cam == null: cam = Camera3D.new(); m.add_child(cam); cam.fov = 45; cam.far = 1500
	for k in 30:
		await get_tree().process_frame; p = x.global_position; cam.global_position = p + Vector3(sin(a) * loin, 1.7, cos(a) * loin); cam.look_at(p + Vector3.UP * 0.9); cam.current = true
	await photo("fig_" + nom)
	if x.bulle == "" and nom == "bas0_marche": pass
var cam: Camera3D
func scenario():
	m.menaces.actif = false; var g = m.habitants
	if OS.get_environment("PART") != "bas":
		var par = {}
		for x in g.passants: var k = x.outil if x.outil != "" else ("route" if x.trajet.size() > 2 else ("bavard" if x.duo else "autre")); par[k] = par.get(k, []) + [x]
		for k in par: print("  ", k, " : ", par[k].size())
		v("%d pêcheurs" % par.get("canne", []).size(), par.get("canne", []).size() >= 8); v("%d paysans" % par.get("houe", []).size(), par.get("houe", []).size() >= 3)
		v("%d bavards" % par.get("bavard", []).size(), par.get("bavard", []).size() >= 6)
		var secs = par.get("canne", []).filter(func(x): return x.global_position.y > GenMonde.NIVEAU_EAU + 0.1); v("les pieds au sec", secs.size() == par.get("canne", []).size())
		var x0 = par.route[0]; var p0 = x0.global_position; h.global_position = p0 + Vector3(12, 1, 0); await att(3.0); v("les voyageurs avancent (%.1f m)" % p0.distance_to(x0.global_position), p0.distance_to(x0.global_position) > 1.5)
		if im:
			for k in par: await voir(par[k][0], k, 4.5, 0.7); if k in ["canne", "bavard"]: await voir(par[k][1], k + "2", 5.0, 1.2)
	else:
		for q in 3:
			m.dev.aller_bas(m.dev.lieu_bas.bind([0, 1, 5][q])); for k in 300: if not m.en_bas or m.envers.occupe: await att(0.1)
			h.fige = false; m.envers.rondes.vider(); m.envers.rondes.process_mode = Node.PROCESS_MODE_DISABLED
			# au milieu d'une rue de ce quartier
			var w = Plan.ville(m.envers.to_local(h.global_position).x, m.envers.to_local(h.global_position).z); w = maxi(w, 0); h.global_position = m.envers.to_global(Plan.en(w, Plan.VILLES[w][3][1][0], -72.0, 1.0)); h.velocity = Vector3.ZERO
			await att(6.0); var f = g.foule; var l = f.gens.filter(func(x): return f.la(x[0])); v("quartier %d : %d personnes dans les rues sur %d" % [w, l.size(), f.gens.size()], l.size() >= f.gens.size() / 2)
			var avant = {}; for x in l: avant[x[0]] = x[0].global_position
			await att(4.0); var bouge = l.filter(func(x): return x[1] == "marche" and x[0].global_position.distance_to(avant[x[0]]) > 1.5).size(); var marche = l.filter(func(x): return x[1] == "marche").size(); v("%d marcheurs sur %d avancent" % [bouge, marche], bouge * 3 >= marche)
			var enterres = 0
			for x in l:
				var p = x[0].global_position; var s = f._sol(p); if s.is_empty() or absf(s.position.y - p.y) > 0.3: enterres += 1
			v("%d mal posés" % enterres, enterres <= 1)
			if im and q < 2:
				var vus = {}
				for x in l:
					var k = x[0].posture if x[1] != "marche" else "marche"
					if vus.size() < 4 and not vus.has(k): vus[k] = 1; await voir(x[0], "bas%d_%s" % [q, k], 3.6, 0.5)
				h.actif = true; h.modele.visible = true; h.cam.current = true
