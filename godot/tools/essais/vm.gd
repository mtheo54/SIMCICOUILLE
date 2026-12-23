extends "base.gd"
func scenario():
	var e = m.envers; e.entrer(); e.arriver(e.cab_depart); await att(2.5)
	var ci = e.circulation; var hm = 0.0; var tot = 0
	for vo in ci._voies + ci.bus.map(func(x): return x[1]):
		for x in vo[5]: hm = maxf(hm, x)
	var es = h.get_world_3d().direct_space_state
	var b = BoxShape3D.new(); b.size = Vector3(2.8, 3.2, 12.6); var q = PhysicsShapeQueryParameters3D.new(); q.shape = b; q.collision_mask = 1
	for x in ci.bus: q.exclude = q.exclude + [x[0].get_rid()]
	var essai = 0
	for vo in ci._voies + ci.bus.map(func(x): return x[1]):
		var d = 0.0
		while d < ci.longueur(vo):
			var r = ci._repere(vo, d); q.transform = ci.global_transform * Transform3D(r.basis, r * Vector3(0, 1.76, 0)); d += 5.0; essai += 1
			if not es.intersect_shape(q, 1).is_empty(): tot += 1
	print("OK   " if ci.regle and hm > 5.0 and tot == 0 else "FAUX ", "dans le jeu : réglé ", ci.regle, ", détour max ", hm, ", contacts ", tot, " / ", essai)
