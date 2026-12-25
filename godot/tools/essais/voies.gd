extends Node3D
# circulation : chaque voie balayée au gabarit d'un autobus, rien ne la coupe ; deux véhicules ne se touchent pas ; aucune secousse
var bon := 0; var faux := 0
func v(t, c):
	if c: bon += 1; print("OK   ", t)
	else: faux += 1; print("FAUX ", t)
# les véhicules : [_, _, voie, distance] à cet instant
func vs(ci):
	var l = []
	for lot in ci._lots:
		for q in lot[2]: l.append([0, 0, q[0], fposmod(q[1] + ci._voies[q[0]][1] * ci._t, ci._voies[q[0]][3])])
	return l
func _ready():
	var c = Cite.new(); add_child(c); c.construire()
	var ci = Circulation.new(); add_child(ci); ci.construire(c.rng)
	var t0 = Time.get_ticks_msec(); var pire = 0; var n0 = 0
	while n0 < 400 and not ci.regle: var t1 = Time.get_ticks_usec(); await get_tree().physics_frame; pire = maxi(pire, Time.get_ticks_usec() - t1); n0 += 1
	var voies = ci._voies + ci.bus.map(func(x): return x[1]); var km = 0.0
	for vo in voies: km += vo[3] / 1000.0
	print("  %d voies, %.1f km, %d véhicules, %d autobus ; détours : %d images, %d ms, pire image %d ms" % [voies.size(), km, vs(ci).size(), ci.bus.size(), n0, Time.get_ticks_msec() - t0, pire / 1000])
	v("les détours sont calculés", ci.regle)
	if OS.get_environment("PART") == "croise": await croise(ci)
	else: contacts(ci, voies); await secousse(ci)
	print("bilan ", bon, " / ", bon + faux); get_tree().quit()
func contacts(ci, voies):
	var es = get_world_3d().direct_space_state; var b = BoxShape3D.new(); b.size = Vector3(2.8, 3.2, 12.6)
	var q = PhysicsShapeQueryParameters3D.new(); q.shape = b; q.exclude = ci.bus.map(func(x): return x[0].get_rid())
	var tot = 0; var hors = 0; var haut = 0.0
	for k in voies.size():
		var vo = voies[k]; var l = []; var d = 0.0
		while d < vo[3]:
			var r = ci._repere(vo, d); q.transform = Transform3D(r.basis, r * Vector3(0, 1.76, 0))
			if not es.intersect_shape(q, 1).is_empty(): l.append(Vector3i(r.origin))
			if r.origin.y < Cite.sol(r.origin.x, r.origin.z) - 0.3: hors += 1
			haut = maxf(haut, r.origin.y - Cite.sol(r.origin.x, r.origin.z)); d += 4.0
		if not l.is_empty(): tot += l.size(); print("  voie ", k, " : ", l.size(), " contacts, ", l.slice(0, 3), " … ", l[-1])
	v("aucune voie ne coupe un bâtiment, une colline ou un circuit (%d contacts, au plus haut %d m)" % [tot, haut], tot == 0 and hors == 0)
func croise(ci):
	# deux minutes de circulation
	var ch = 0
	for n in 160:
		ci.rouler(0.75); var cases = {}; var ps = vs(ci).map(func(z): return ci._repere(ci._voies[z[2]], z[3])) + ci.bus.map(func(x): return ci._repere(x[1], x[2])); ci.porter(0.75)
		for i in ps.size():
			var p = ps[i].origin; var cle = Vector3i((p / 14.0).floor())
			for dx in [-1, 0, 1]: for dy in [-1, 0, 1]: for dz in [-1, 0, 1]:
				for j in cases.get(cle + Vector3i(dx, dy, dz), []):
					var e = ps[i].affine_inverse() * ps[j].origin
					if absf(e.x) < 2.0 and absf(e.y) < 2.2 and absf(e.z) < 6.0:
						ch += 1
						if ch < 10: print("  croisement ", i, " et ", j, " voies ", vs(ci)[i][2] if i < vs(ci).size() else "bus", " ", vs(ci)[j][2] if j < vs(ci).size() else "bus", " en ", Vector3i(p))
			if not cases.has(cle): cases[cle] = []
			cases[cle].append(i)
	v("les véhicules ne se traversent presque jamais (%d chevauchements en 160 relevés)" % ch, ch <= vs(ci).size() / 4)
func secousse(ci):
	# écart entre la position réelle et la suite régulière du mouvement, image par image
	var A = []; var B = []; var se = 0.0; var ro = 0.0; var pire = []
	for n in 120:
		ci.rouler(1.0 / 24.0); var C = vs(ci).map(func(z): return [ci._repere(ci._voies[z[2]], z[3]), z[3]])
		if B.size() and A.size():
			for i in C.size():
				if C[i][1] > B[i][1] and B[i][1] > A[i][1]:
					var x = (C[i][0].origin - B[i][0].origin * 2.0 + A[i][0].origin).length()
					if x > se: se = x; pire = [vs(ci)[i][2], Vector3i(C[i][0].origin), int(C[i][1]), int(ci._voies[vs(ci)[i][2]][3])]
					; ro = maxf(ro, C[i][0].basis.z.angle_to(B[i][0].basis.z))
		A = B; B = C
	print("  au pire : voie, lieu, distance, longueur ", pire)
	v("aucune secousse (au pire %.3f m et %.2f degrés d'une image à l'autre)" % [se, rad_to_deg(ro)], se < 0.6 and ro < deg_to_rad(5.0))
