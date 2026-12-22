class_name Specialites
extends RefCounted
## Les 13 spécialités (docs/SPECIALITES.md) et ce qu'elles donnent en vie (PV) et en mana à chaque niveau.
## Un personnage a deux spécialités (un duo), chacune avec son niveau de 1 à 20 :
##   PV max   = 100 + Σ (gain de PV de la spécialité × son niveau),   puis le passif (Combattant +20 %)
##   mana max = 40  + Σ (gain de mana de la spécialité × son niveau), puis le passif (Magicien +50 %)
## Un sort coûte 8 × niveau^1,25 de mana (8 au niveau 1, 75 au niveau 6, 142 au niveau 10),
## 30 % de moins si son élément principal est une affinité d'une des deux spécialités.

const PV_BASE := 100.0
const MANA_BASE := 40.0
const NIVEAU_MAX := 20

## pv / mana : gain par niveau ; vitesse : multiplicateur de course ; affinites : éléments des runes
const LISTE := {
	"magicien": {"nom": "Magicien", "pv": 3.0, "mana": 12.0, "couleur": Color(0.62, 0.42, 1.0), "affinites": ["feu", "glace", "terre", "vent", "lumiere", "vide", "arcane"], "passif": "+50 % de mana"},
	"scientifique": {"nom": "Scientifique", "pv": 4.0, "mana": 9.0, "couleur": Color(0.3, 0.85, 1.0), "affinites": ["foudre", "sang"], "passif": "lit les chiffres de tout"},
	"ingenieur": {"nom": "Ingénieur", "pv": 5.0, "mana": 5.0, "couleur": Color(1.0, 0.62, 0.2), "affinites": ["foudre"], "passif": "répare 2× plus vite"},
	"batisseur": {"nom": "Bâtisseur", "pv": 7.0, "mana": 3.0, "couleur": Color(0.82, 0.62, 0.38), "affinites": ["terre"], "passif": "construit 2× plus vite"},
	"combattant": {"nom": "Combattant", "pv": 10.0, "mana": 2.0, "couleur": Color(0.95, 0.25, 0.2), "affinites": ["feu"], "passif": "+20 % de vie"},
	"pilote": {"nom": "Pilote", "pv": 5.0, "mana": 3.0, "couleur": Color(0.5, 0.8, 0.95), "affinites": ["vent"], "passif": "saute des véhicules sans mal"},
	"medecin": {"nom": "Médecin", "pv": 6.0, "mana": 7.0, "couleur": Color(0.45, 1.0, 0.55), "affinites": ["sang", "lumiere"], "passif": "soigne 2× mieux"},
	"hors_la_loi": {"nom": "Hors-la-loi", "pv": 6.0, "mana": 4.0, "couleur": Color(0.55, 0.5, 0.6), "affinites": ["vide"], "passif": "recherche qui baisse vite"},
	"policier": {"nom": "Policier", "pv": 8.0, "mana": 3.0, "couleur": Color(0.3, 0.5, 1.0), "affinites": ["lumiere", "foudre"], "passif": "accès à l'armurerie"},
	"entrepreneur": {"nom": "Entrepreneur", "pv": 4.0, "mana": 4.0, "couleur": Color(1.0, 0.85, 0.3), "affinites": [], "passif": "+20 % de revenus"},
	"survivaliste": {"nom": "Survivaliste", "pv": 9.0, "mana": 3.0, "couleur": Color(0.45, 0.7, 0.3), "affinites": ["terre", "glace"], "passif": "les animaux n'attaquent pas en premier"},
	"artiste": {"nom": "Artiste", "pv": 4.0, "mana": 8.0, "couleur": Color(1.0, 0.45, 0.8), "affinites": ["lumiere", "arcane"], "passif": "les PNJ donnent des pourboires"},
	"athlete": {"nom": "Athlète", "pv": 8.0, "mana": 2.0, "couleur": Color(0.3, 1.0, 0.85), "affinites": ["vent"], "passif": "+25 % de vitesse"},
}

## Titres de quelques duos (docs/SPECIALITES.md, section 3)
const TITRES := {
	"magicien+scientifique": "Technomancien",
	"combattant+magicien": "Paladin",
	"athlete+magicien": "Moine élémentaire",
	"magicien+medecin": "Druide guérisseur",
	"combattant+medecin": "Médecin de guerre",
	"athlete+combattant": "Gladiateur",
	"hors_la_loi+magicien": "Sorcier noir",
	"ingenieur+scientifique": "Inventeur",
}


static func nom(id: String) -> String:
	return LISTE[id].nom if LISTE.has(id) else id


static func titre(a: String, b: String) -> String:
	var k := [a, b]
	k.sort()
	var cle := "%s+%s" % k
	return TITRES.get(cle, "%s · %s" % [nom(a), nom(b)])


static func pv_max(duo: Array, niveaux: Array) -> float:
	var v := PV_BASE
	for i in duo.size():
		v += float(LISTE[duo[i]].pv) * int(niveaux[i])
	if duo.has("combattant"):
		v *= 1.2
	return round(v)


static func mana_max(duo: Array, niveaux: Array) -> float:
	var v := MANA_BASE
	for i in duo.size():
		v += float(LISTE[duo[i]].mana) * int(niveaux[i])
	if duo.has("magicien"):
		v *= 1.5
	return round(v)


## mana rendue par seconde
static func regen_mana(mana_max_: float) -> float:
	return 4.0 + mana_max_ * 0.025


static func vitesse(duo: Array) -> float:
	return 1.25 if duo.has("athlete") else 1.0


static func affinite(duo: Array, element: String) -> bool:
	for s in duo:
		if (LISTE[s].affinites as Array).has(element):
			return true
	return false


static func cout_sort(niveau_sort: int, duo: Array, element: String) -> float:
	var c := 8.0 * pow(float(niveau_sort), 1.25)
	if affinite(duo, element):
		c *= 0.7
	return round(c)


## expérience pour passer du niveau n au niveau n + 1
static func xp_requise(n: int) -> float:
	return round(60.0 * pow(float(n), 1.4))
