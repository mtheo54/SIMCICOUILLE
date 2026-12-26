class_name Note
## La note après un boss : D, C, B, A ou S. Parer et varier ses coups la montent ; être touché et recommencer la baissent.

const LETTRES := ["D", "C", "B", "A", "S"]
const COULEURS := [Color(0.7, 0.7, 0.75), Color(0.6, 0.85, 1.0), Color(0.5, 1.0, 0.6), Color(1.0, 0.7, 0.3), Color(1.0, 0.85, 0.3)]


static func debut(c: Combat) -> void:
	c.touches_recues = 0
	c.gestes_vus.clear()
	c.parades_debut = c.parades_nettes


## De 0 (D) à 4 (S)
static func calcul(parades: int, gestes: int, touches: int, essais: int) -> int:
	var p := 40 + mini(parades * 5, 35) + mini(gestes * 8, 40) - mini(touches * 3, 45) - mini(essais * 10, 30)
	return 4 if p >= 95 else (3 if p >= 75 else (2 if p >= 55 else (1 if p >= 35 else 0)))


static func montrer(m: Monde, id: String, essais: int) -> void:
	var c := m.combat
	var parades := c.parades_nettes - c.parades_debut
	var n := calcul(parades, c.gestes_vus.size(), c.touches_recues, essais)
	var record := not Partie.galerie and n > int(c.notes.get(id, -1))
	if record:
		c.notes[id] = n
		c.sauver()
	m.interface.annoncer("NOTE : %s" % LETTRES[n], COULEURS[n], "%d PARADES   %d COUPS DIFFÉRENTS   %d FOIS TOUCHÉ%s" % [parades, c.gestes_vus.size(), c.touches_recues, "   RECORD" if record else ""])
