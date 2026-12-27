extends "base.gd"
# L'interface, la lanterne gagnée : rien ne la cache
func scenario():
	c.dons["veilleuse"] = true; await att(1.5); await photo("hud_a")
	m.tournee.recharge = Tournee.REPOS_LANTERNE * 0.5; await att(0.4); await photo("hud_b")
	print("ERREURS vues : aucune si rien au-dessus")
