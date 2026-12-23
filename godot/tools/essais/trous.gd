extends "base.gd"
# lâche le héros à 40 endroits tirés au hasard (les murs de terrasse exceptés) : il doit rester debout, ni passer au travers ni être éjecté
func scenario():
	var e = m.envers; e.entrer(); await att(0.5); var es = h.get_world_3d().direct_space_state
	var rate = 0; var essais = []; var g = RandomNumberGenerator.new(); g.seed = 3
	while essais.size() < 40:
		var q = Vector2(g.randf_range(-900, 900), g.randf_range(-1380, 20)); var y = Cite.sol(q.x, q.y); var plat = true
		for a in 8: plat = plat and absf(Cite.sol(q.x + cos(a * TAU / 8) * 1.2, q.y + sin(a * TAU / 8) * 1.2) - y) < 1.0
		if plat: essais.append(q)
	for q in essais:
		var p_ = Vector3(q.x, Cite.sol(q.x, q.y) + 0.6, q.y); e._remettre(); e._sur = p_
		h.arreter_tout(); h.global_position = e.to_global(p_)
		var bas = 1e9
		for i in 45: await get_tree().physics_frame; bas = minf(bas, e.to_local(h.global_position).y - Cite.sol(h.global_position.x, h.global_position.z))
		if bas < -1.0:
			rate += 1; var f = PhysicsRayQueryParameters3D.create(e.to_global(p_), e.to_global(p_) + Vector3.DOWN * 40, 1); var r = es.intersect_ray(f)
			print("  tombé ", q, " zone ", Cite.zone(q.x, q.y), " bas ", snappedf(bas, 0.1), " net ", snappedf(Cite.sol_net(q.x, q.y) - Cite.sol(q.x, q.y), 0.01), " rayon ", (r.collider.get_parent().name + " " + str(r.position.y - Envers.FOND - Cite.sol(q.x, q.y))) if r else "rien", " en_vol ", h.en_vol, " masque ", h.collision_mask, " forme ", h.get_children().filter(func(x): return x is CollisionShape3D).map(func(x): return x.disabled))
	print("OK   le sol tient partout" if rate == 0 else "FAUX on passe au travers")
	print("bilan ", essais.size() - rate, " bons, ", rate, " faux")
