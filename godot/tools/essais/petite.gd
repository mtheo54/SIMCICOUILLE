extends "base.gd"
# Comme sur une Radeon 860M branchée sur un écran 2560 × 1600 : combien de points calcule-t-on ? et la ligne de suivi
func v(n: String, x: bool): print("OK   " if x else "FAUX ", n)
func scenario():
	var i: Dictionary = Materiel.info(); i.carte = "AMD Radeon(TM) 860M Graphics"
	v("reconnue comme petite", Materiel.puissance(Materiel.info().carte) == 0)
	Qualite.o.echelle_auto = true
	for e in [Vector2(1920, 1080), Vector2(1920, 1200), Vector2(2560, 1440), Vector2(2560, 1600), Vector2(2880, 1800)]:
		var k: float = Qualite.part_1080(e); v("%s : %d %% de la définition, %d x %d points" % [e, k * 100, e.x * k, e.y * k], e.x * k * e.y * k <= 2100000.0)
	await att(17.0)
