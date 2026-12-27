extends "base.gd"
var sk
func ok(n, x): print("TEST ", "OK    " if x else "ÉCHEC ", n)
func im(n): for i in n: await get_tree().physics_frame
func mettre(q: Vector3, dir: Vector2, v := 0.0):
	if sk.sur: sk.descendre()
	h.force_entree = Vector2.ZERO; h.force_c_tenu = false; h.force_saut_tenu = false
	h.global_position = q; h.velocity = Vector3(dir.x, 0, dir.y) * v; h._cap = atan2(dir.x, dir.y); h.yaw_cam = atan2(-dir.x, -dir.y); h.pique = false; h.au_sol = true
	sk.monter(); sk.cap = atan2(dir.x, dir.y); sk.vit = v; await im(4)
func ollie(ch := 0.4):
	h.force_saut = true; h.force_saut_tenu = true; await im(int(ch * 60) + 1); h.force_saut_tenu = false; await im(2)
func sol(p: Vector2): return Vector3(p.x, m.gen.hauteur(p.x, p.y) + 0.15, p.y)
func scenario():
	sk = h.skate; h.actif = false; c.boss_vaincus = {}
	var fini := [0]; var perdu := [0]; sk.combo_encaisse.connect(func(s, n): fini[0] = s; print("   combo ", s, " ", n)); sk.combo_perdu.connect(func(): perdu[0] += 1)
	# terrain plat du plateau, hors des remparts, loin du skatepark
	var a := PI * 1.5; var c0 := Vector2(sin(a), cos(a)) * 122.0; var tg := Vector2(0, 1)
	await mettre(sol(c0 - tg * 12.0), tg)
	h.force_entree = Vector2(0, 1); await im(150)
	ok("pousse : %.1f m/s, au sol %s" % [sk.vit, sk.etat], sk.vit > 13.0 and sk.etat == "sol")
	h.force_entree = Vector2(0, -1); await im(45); ok("freine : %.1f m/s" % sk.vit, sk.vit < 4.0)
	var hs := []
	for ch in [0.02, 0.4]:
		await mettre(sol(c0 - tg * 10.0), tg, 10.0); var y0: float = h.global_position.y; await ollie(ch); var y := y0
		for i in 90: await im(1); y = maxf(y, h.global_position.y); if sk.etat == "sol": break
		hs.append(y - y0)
	ok("ollie : %.2f m, chargé %.2f m" % hs, hs[0] > 0.7 and hs[1] > hs[0] + 0.8)
	for f in [["neutre", Vector2.ZERO], ["gauche", Vector2(-1, 0)], ["avant", Vector2(0, 1)], ["arriere", Vector2(0, -1)]]:
		await mettre(sol(c0 - tg * 14.0), tg, 12.0); fini[0] = 0; await ollie(); h.force_entree = f[1]; h.force_dash = true; await im(3); h.force_entree = Vector2.ZERO
		await im(150); ok("figure %s encaissée" % f[0], fini[0] > 0 and sk.etat == "sol")
	await mettre(sol(c0 - tg * 14.0), tg, 12.0); fini[0] = 0; await ollie(); h.force_entree = Vector2(1, 0); await im(26); h.force_entree = Vector2.ZERO; await im(140); ok("180 encaissé, switch %s" % sk.switch, fini[0] > 0)
	await mettre(sol(c0 - tg * 14.0), tg, 12.0); fini[0] = 0; await ollie(); h.force_c_tenu = true; await im(30); h.force_c_tenu = false; await im(130); ok("grab encaissé", fini[0] > 0)
	await mettre(sol(c0 - tg * 14.0), tg, 12.0); perdu[0] = 0; await ollie(0.02); h.force_c_tenu = true; await im(4); h.force_c_tenu = false; await im(14); h.force_entree = Vector2(0, 1); h.force_dash = true; await im(2); h.force_entree = Vector2.ZERO
	var vu := false
	for i in 90: await im(1); vu = vu or sk.etat == "chute"
	ok("salto trop bas : chute, combo perdu, remonte seul", vu and sk.etat == "sol")
	# manual
	await mettre(sol(c0 - tg * 14.0), tg, 12.0); fini[0] = 0; await ollie(0.2); h.force_dash = true; await im(6); h.force_entree = Vector2(0, -1); var man := false
	for i in 90: await im(1); man = man or sk._manual > 0.0
	h.force_entree = Vector2.ZERO; await im(80); ok("manual", man and fini[0] > 0)
	# barre droite du skatepark
	var r = m.rails.filter(func(x): return absf(x[0].y - x[1].y) < 0.1 and absf(x[0].distance_to(x[1]) - 8.0) < 0.1 and Vector2(x[0].x, x[0].z).length() > 104.0 and Vector2(x[0].x, x[0].z).length() < 135.0)[0]
	var d3: Vector3 = (r[1] - r[0]).normalized(); var d := Vector2(d3.x, d3.z)
	await mettre(sol(Vector2(r[0].x, r[0].z) - d * 6.5), d, 13.0); fini[0] = 0; await ollie(0.12); var b := 0
	for i in 60: await im(1); b += int(sk.etat == "barre")
	await im(90); ok("barre : %d images de glisse" % b, b > 15 and fini[0] > 0)
	# half-pipe : on entre dans une courbe
	var dl = m.rails[0]; var mi: Vector3 = (dl[0] + dl[1] + m.rails[1][0] + m.rails[1][1]) * 0.25; var v3: Vector3 = (m.rails[1][0] - dl[0]).normalized(); var v := Vector2(v3.x, v3.z)
	await mettre(Vector3(mi.x, mi.y - 2.6, mi.z), v, 15.0); var ym := -99.0; var etats := {}
	for i in 240: await im(1); ym = maxf(ym, h.global_position.y - mi.y); etats[sk.etat] = etats.get(sk.etat, 0) + 1
	ok("half-pipe : %.1f m au-dessus de la barre %s" % [ym, etats], ym > 0.3)
	# descente : du flanc d'une montagne
	var mieux := Vector2.ZERO; var hm := 0.0
	seed(5)
	for i in 4000:
		var q := Vector2(randf_range(-600, 600), randf_range(-600, 600)); var g := Vector2(m.gen.hauteur(q.x + 25, q.y) - m.gen.hauteur(q.x - 25, q.y), m.gen.hauteur(q.x, q.y + 25) - m.gen.hauteur(q.x, q.y - 25)) / 50.0
		var bas := q - g.normalized() * 90.0
		var dd: float = m.gen.hauteur(q.x, q.y) - m.gen.hauteur(bas.x, bas.y)
		if dd > hm and dd < 45.0 and m.gen.hauteur(bas.x, bas.y) > GenMonde.NIVEAU_EAU + 2: hm = dd; mieux = q; v = -g.normalized()
	await mettre(sol(mieux), v, 8.0); var vm := 0.0; h.force_c_tenu = true; etats = {}
	for i in 360:
		h.force_entree = Vector2(0, 1); await im(1); vm = maxf(vm, sk.vit); etats[sk.etat] = etats.get(sk.etat, 0) + 1
	ok("descente de %d m : %.1f m/s %s" % [hm, vm, etats], vm > 22.0)
	# grappin
	await mettre(Vector3(0, m.gen.hauteur(0, 32) + 0.2, 32), Vector2(0, -1)); sk.descendre(); await im(30)
	h.grappin.appuyer() if h.grappin.debloque() else null; ok("grappin verrouillé au départ", not h.grappin.debloque())
	c.boss_vaincus = {"chene": 1}; h.pitch_cam = 0.12; h.yaw_cam = 0.717; await im(40); var p0: Vector3 = h.global_position
	print("visée ", h.grappin._viser(), " ", h.grappin.etat, " ", h.grappin.recharge, " cam ", h.cam.global_position, h.global_position, h.cam.get_parent()); h.force_grappin = true; await im(3); print("etat ", h.grappin.etat, h.grappin._but); var t := 0; for i in 150: await im(1); t += int(h.grappin.etat == "tire")
	ok("grappin : tiré %d images, %.1f m parcourus" % [t, p0.distance_to(h.global_position)], t > 5 and p0.distance_to(h.global_position) > 6.0)
	await im(60); ok("grappin rangé", h.grappin.etat == "")
	print("record ", sk.record, " rails ", m.rails.size())
