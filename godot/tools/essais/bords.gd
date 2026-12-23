extends Node
# le terrain ne doit jamais percer la chaussée ni les trottoirs au bord des quartiers
func _ready():
	Plan.calculer(); var n = 0; var perce = 0; var pire = -9.0; var ou = []
	for v in Plan.VILLES.size():
		var x = -Plan.demi(v) + 0.3
		while x < Plan.demi(v):
			var z = -0.3
			while z > -Plan.fond(v):
				if absf(x) > Plan.demi(v) - 14.0 or z > -14.0 or z < -Plan.fond(v) + 14.0:
					var p = Plan.en(v, x, z, 0.0); var d = Plan.terrain(p.x, p.z) - Plan.repere(v).origin.y - Plan.pente(v, z); n += 1
					if d > pire: pire = d
					if d > 0.0: perce += 1; if perce % 40 == 1: ou.append([v, int(x), int(z), snappedf(d, 0.01)])
				z -= 1.1
			x += 1.3
	print("bords : ", perce, " percées sur ", n, ", pire ", snappedf(pire, 0.01), " m ", ou); get_tree().quit()
