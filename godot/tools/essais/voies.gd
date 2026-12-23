extends Node3D
# chaque voie balayée au gabarit d'un autobus : rien ne doit la couper ; deux véhicules ne doivent pas se toucher
var bon := 0; var faux := 0
func v(t, c):
	if c: bon += 1; print("OK   ", t)
	else: faux += 1; print("FAUX ", t)
func _ready():
	var c = Cite.new(); add_child(c); c.construire()
	var ci = Circulation.new(); add_child(ci); ci.construire(c.rng)
	var t0 = Time.get_ticks_usec(); var pire = 0; var n0 = 0
	while n0 < 200 and not ci.regle: var t1 = Time.get_ticks_usec(); await get_tree().physics_frame; pire = maxi(pire, Time.get_ticks_usec() - t1); n0 += 1
	print('  détours : ', n0, ' images, ', (Time.get_ticks_usec() - t0) / 1000, ' ms, pire image ', pire / 1000, ' ms')
	var es = get_world_3d().direct_space_state
	var b = BoxShape3D.new(); b.size = Vector3(2.8, 3.2, 12.6)
	var q = PhysicsShapeQueryParameters3D.new(); q.shape = b
	for x in ci.bus: q.exclude = q.exclude + [x[0].get_rid()]
	var tot = 0; var voies = ci._voies.duplicate()
	var nb = voies.size()
	for x in ci.bus: voies.append(x[1])
	for k in voies.size():
		var vo = voies[k]; var L = ci.longueur(vo) if ci.has_method("longueur") else (ci.L if vo[0] == 0 else ci.CX * 2.0)
		var d = 0.0; var l = []
		while d < L:
			var r = ci._repere(vo, d); q.transform = Transform3D(r.basis, r * Vector3(0, 1.76, 0))
			var h = es.intersect_shape(q, 1)
			if not h.is_empty(): l.append(Vector3i(r.origin))
			d += 3.0
		if not l.is_empty(): tot += l.size(); print("  voie ", k, " bus " if k >= nb else " ", vo, " : ", l.size(), " contacts, ", l.slice(0, 3), " … ", l[-1])
	v("aucune voie ne coupe un bâtiment (%d contacts)" % tot, tot == 0)
	var hm = 0.0
	for vo in voies:
		var vm = 0.0; var im = 0
		for ii in vo[5].size():
			if vo[5][ii] > vm: vm = vo[5][ii]; im = ii
		hm = maxf(hm, vm)
		if vm > 8.0: print('  voie ', vo.slice(0,5), ' +', snappedf(vm, 0.1), ' à ', Vector3i(ci._point(vo, im * ci.PAS_D)))
	print('  détour le plus haut : ', hm)
	# tours du fond
	var f = 0
	if "fond" in c:
		for k in voies.size():
			var vo = voies[k]; var d = 0.0
			while d < ci.longueur(vo):
				var p = ci._repere(vo, d).origin
				for a in c.fond:
					if (a as AABB).grow(1.5).has_point(p): f += 1
				d += 6.0
		v("aucune voie ne coupe une tour du fond (%d tours, %d contacts)" % [c.fond.size(), f], f == 0)
	# véhicules entre eux pendant deux minutes
	var ch = 0; var saut = 0.0
	for n in 240:
		ci.rouler(0.5)
		var ps = []
		for z in ci._v: ps.append(ci.place(z) if ci.has_method("place") else ci._repere(ci._voies[z[2]], z[3]))
		var cases = {}
		for i in ps.size():
			var p = ps[i].origin; var cle = Vector3i((p / 14.0).floor())
			for dx in [-1,0,1]: for dy in [-1,0,1]: for dz in [-1,0,1]:
				for j in cases.get(cle + Vector3i(dx,dy,dz), []):
					var e = ps[i].affine_inverse() * ps[j].origin
					if absf(e.x) < 2.4 and absf(e.y) < 2.4 and absf(e.z) < 8.0: ch += 1; if ch < 12: print('  croisement voies ', ci._v[i][2], ci._voies[ci._v[i][2]].slice(0,5), ' ', ci._v[j][2], ci._voies[ci._v[j][2]].slice(0,5), ' ', ps[i].origin)
			if not cases.has(cle): cases[cle] = []
			cases[cle].append(i)
	v("les véhicules ne se traversent pas (%d chevauchements)" % ch, ch == 0)
	# secousse : écart entre la position réelle et la suite régulière du mouvement, image par image
	var A = []; var B = []; var se = 0.0; var ro = 0.0
	for n in 240:
		ci.rouler(1.0 / 24.0); OS.delay_msec(2 if n % 7 else 30)
		var C = []
		for z in ci._v:
			var r = ci._repere(ci._voies[z[2]], z[3]); r.origin.y += sin(ci._t * 0.9 + z[4]) * 0.2; C.append([r, z[3]])
		if B.size():
			for i in C.size():
				if C[i][1] > B[i][1] and B[i][1] > A[i][1]:
					se = maxf(se, (C[i][0].origin - B[i][0].origin * 2.0 + A[i][0].origin).length())
					ro = maxf(ro, (C[i][0].basis.z).angle_to(B[i][0].basis.z))
		A = B if B.size() else C; B = C
	v("aucune secousse (au pire %.3f m et %.2f degrés d'une image à l'autre)" % [se, rad_to_deg(ro)], se < 0.05 and ro < deg_to_rad(1.5))
	print("bilan ", bon, " / ", bon + faux); get_tree().quit()
