extends "base.gd"
# Arriver et réapparaître chez chaque boss : assez loin, sans rien prendre, les pieds sur le sol. QUI=a,b,c
var bons := 0; var faux := 0
func v(n: String, x: bool): print("OK   " if x else "FAUX ", n); bons += int(x); faux += int(not x)
func guet(t: float) -> Array:                      # [vie perdue, plus bas atteint, distance au boss au départ]
	var a = Arene.dedans; var y0: float = a.depart().y; var bas := 0.0; var pv: float = c.pv; var perdu := 0.0; var d := 999.0; var quand := -1.0
	if is_instance_valid(a.boss): d = (a.boss.global_position - h.global_position).slide(Vector3.UP).length()
	var u := 0.0
	while u < t:
		await get_tree().physics_frame; u += 1.0 / 60.0; bas = minf(bas, h.global_position.y - y0)
		if c.pv < pv - 0.01: perdu += pv - c.pv; quand = u if quand < 0.0 else quand
		pv = c.pv
	return [snappedf(perdu / c.pv_max, 0.01), snappedf(bas, 0.1), snappedf(d, 0.1), snappedf(quand, 0.1)]
func scenario():
	Arene.actives = true; c.invincible = false
	for id in OS.get_environment("QUI").split(","):
		if not m.trame.vus.has(id): m.trame.vus[id] = true
		Arene.entrer(m, id); var t := 0.0
		while (Arene.dedans == null or m.envers.occupe or h.fige or h.arrivee) and t < 60.0: await att(0.1); t += 0.1
		var a = Arene.dedans; if a == null: v(id + " s'ouvre", false); continue
		var g = await guet(4.0); v("%s, arrivée : boss à %s m, vie perdue %s, chute %s m" % [id, g[2], g[0], g[1]], g[2] >= 14.0 and g[0] == 0.0 and g[1] > -1.5)
		for n in {"nuit": [0, 1, 2, 3, 4, 5], "soleil": [0, 2, 4]}.get(id, [0, 2]):
			a._poser_boss(); a._reprendre(n); a.etat = "combat"; a.boss.attend = false
			if a.boss.etat == "dort": a.boss._reveil()
			h.global_position = a.depart() + Vector3(0, 0, -7); await att(2.5)
			a.recommencer(); g = await guet(6.0)
			v("%s, partie %d : boss à %s m, vie perdue %s (à %s s), chute %s m, %s" % [id, n + 1, g[2], g[0], g[3], g[1], a.etat], g[2] >= 14.0 and g[0] == 0.0 and g[1] > -1.5)
		a.ranger(); await att(0.5)
	print("== %d bons, %d faux" % [bons, faux])
