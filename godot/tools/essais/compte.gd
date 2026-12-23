extends "base.gd"
# compte ce que la ville du dessous contient, pour régler Progres
func scenario():
	m.envers.construire(); print("éclats ", m.envers._eclats.size(), " lieux ", m.envers.cite.places.size(), " rampes ", m.envers.cite.rails.size())
	var par = {}
	for p in m.envers.cite.places: var z = Plan.LIEUX[Cite.zone(p[0].x, p[0].z)][1]; par[z] = par.get(z, 0) + 1
	print(par)
