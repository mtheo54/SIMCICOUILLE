extends "base.gd"
# film de la ville du dessous : PART=centre, ouest, est (caméra qui vole) ou skate (le héros descend La Vrille) ; DUREE en secondes, 30 images par seconde
# points : [quartier ou -1, x, z, hauteur au-dessus du sol]
const VOLS := {
	"centre": [[-1, 0, 60, 5], [0, 0, -30, 7], [0, 0, -110, 11], [0, 0, -215, 13], [0, 0, -330, 16], [-1, 0, -450, 24], [-1, 70, -540, 16], [-1, 30, -640, 16], [3, 0, -60, 16], [3, 0, -200, 14]],
	"ouest": [[-1, -300, 60, 14], [-1, -420, -60, 12], [1, 0, 40, 10], [1, 0, -60, 9], [1, 0, -200, 14], [-1, -640, -520, 26], [-1, -600, -650, 14], [4, 0, 40, 12], [4, 0, -100, 10], [4, 0, -230, 20]],
	"est": [[-1, 300, -40, 16], [-1, 440, -120, 22], [2, 0, 40, 12], [2, 0, -80, 10], [2, 0, -210, 14], [-1, 560, -680, 12], [-1, 590, -800, 16], [5, 0, 60, 14], [5, 0, -60, 11], [5, 0, -200, 16]],
}
func scenario():
	var e = m.envers; e.entrer(); e.arriver(e.cab_depart); var part = OS.get_environment("PART"); var n = int(float(OS.get_environment("DUREE") if OS.has_environment("DUREE") else "14") * 30.0)
	for k in 13: e.visites[k] = true
	while not e.circulation.regle: await get_tree().physics_frame
	if part == "skate": await skate(e, n); return
	m.interface.visible = false; m.interface.modulate.a = 0.0; h.visible = false; h.fige = true
	var c3 = Curve3D.new(); var pts = []
	for q in VOLS[part]:
		var p = Plan.en(q[0], q[1], q[2], 0.0) if q[0] >= 0 else Vector3(q[1], 0, q[2]); p.y = Cite.sol(p.x, p.z) + q[3]; pts.append(p)
	for i in pts.size():
		var t = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]) / 6.0; c3.add_point(pts[i], -t, t)
	var L = c3.get_baked_length(); var cam = Camera3D.new(); cam.fov = 68.0; cam.far = e.cam.far; e.add_child(cam); cam.make_current(); var hy = 0.0; var vise = Vector3.ZERO
	for i in range(-20, n):
		var u = maxf(i, 0.0) / n; var d = u * (L - 40.0); var p = c3.sample_baked(d, true); var bas = 0.0
		for k in 6: bas = maxf(bas, Cite.sol(c3.sample_baked(d + k * 6.0).x, c3.sample_baked(d + k * 6.0).z) + 4.5 - p.y)
		hy = lerpf(hy, bas, 0.12); p.y += hy
		var but = c3.sample_baked(d + 34.0, true) + Vector3(0, hy - 2.0, 0); vise = but if i < -15 else vise.lerp(but, 0.14)
		h.global_position = e.to_global(Vector3(p.x, Cite.sol(p.x, p.z) + 0.3, p.z)); h.velocity = Vector3.ZERO
		cam.position = p; cam.look_at(e.to_global(vise)); e._ambiance(p) 
		await RenderingServer.frame_post_draw
		if i >= 0: get_viewport().get_texture().get_image().save_jpg(dos.path_join("vol_%s_%04d.jpg" % [part, i]), 0.92)
	print("film ", part, " ", n, " images")
func skate(e, n):
	var r = e.circuits[0]; h.actif = false
	for k in 5: await get_tree().physics_frame
	r.recommencer(); var i = 0; var saute = int(OS.get_environment("SAUTE")) if OS.has_environment("SAUTE") else 0
	if saute: await get_tree().physics_frame; r._placer(float(saute), 0.0, true); r.phase = "course"
	while i < n:
		var rp = r.piste.repere(r.s); var ici = (e.to_local(h.global_position) - rp[0]).dot(rp[2]) / Piste.LARGE
		var cible = e.to_global(r.piste.point(minf(r.s + 9.0 + h.skate.vit * 0.35, r.piste.longueur), clampf(-ici, -0.5, 0.5) * 0.8)); var d = h.grav.transposed() * (cible - h.global_position)
		if h.skate.sur and h.skate.etat == "sol": h.skate.cap = lerp_angle(h.skate.cap, atan2(d.x, d.z), 0.25); h.skate.vit = maxf(h.skate.vit, 9.0)
		await get_tree().process_frame; await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(dos.path_join("vol_skate_%04d.jpg" % i), 0.92); i += 1
	print("film skate ", n, " images")
