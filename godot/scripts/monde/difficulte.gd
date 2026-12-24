class_name Difficulte
extends RefCounted
## Les quatre difficultés (paramètres, « Jeu »). « Normale » est l'équilibre visé ; « Paisible » est l'ancien jeu.
## vie, vie de plus par niveau, dégâts, rythme des attaques, chance d'une élite, groupes, expérience

const NOMS := ["Paisible", "Normale", "Corsée", "Cauchemar"]
const TABLE := [
	{"vie": 1.0, "pente": 0.25, "degats": 1.0, "rythme": 1.0, "elite": 0.0, "groupe": 0, "xp": 1.0, "esquive": 0.0},
	{"vie": 1.35, "pente": 0.34, "degats": 1.25, "rythme": 1.2, "elite": 0.2, "groupe": 0, "xp": 1.15, "esquive": 0.2},
	{"vie": 1.75, "pente": 0.4, "degats": 1.6, "rythme": 1.4, "elite": 0.32, "groupe": 1, "xp": 1.35, "esquive": 0.35},
	{"vie": 2.3, "pente": 0.48, "degats": 2.2, "rythme": 1.7, "elite": 0.48, "groupe": 2, "xp": 1.7, "esquive": 0.5},
]


static func d() -> Dictionary:
	return TABLE[clampi(int(Qualite.o.difficulte), 0, 3)]


static func vie(niv: int) -> float:
	return float(d().vie) * (1.0 + float(d().pente) * (niv - 1))


static func degats(niv: int) -> float:
	return float(d().degats) * (1.0 + 0.1 * (niv - 1))


static func xp(niv: int) -> float:
	return float(d().xp) * (1.0 + 0.2 * (niv - 1))
