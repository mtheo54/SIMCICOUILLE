extends Node
# le profil des circuits de skate, pour y placer sauts, élans, barres et jetons
func _ready():
	Plan.calculer()
	for k in Plan.pistes:
		var p: Piste = Plan.pistes[k]; print("== ", k, " ", p.longueur, " m")
		for i in range(0, p.n, 8):
			var q = p.pos[i]; print("%5d  x %5d z %5d  haut %5.1f  pente %6.3f  courbe %6.3f  zone %d" % [i * 3, q.x, q.z, q.y - Plan.terrain(q.x, q.z), p.pente[i], p.courbe[i], Cite.zone(q.x, q.z)])
	get_tree().quit()
