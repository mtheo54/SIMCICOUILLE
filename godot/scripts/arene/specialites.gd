class_name Specialites
extends RefCounted
## Les 15 spécialités (docs/SPECIALITES.md) et ce qu'elles donnent en vie (PV) et en mana à chaque niveau.
## Un personnage a deux spécialités (un duo), chacune avec son niveau de 1 à 20 :
##   PV max   = 100 + Σ (gain de PV de la spécialité × son niveau),   puis le passif (Combattant +20 %)
##   mana max = 40  + Σ (gain de mana de la spécialité × son niveau), puis le passif (Magicien +50 %)
## Un sort coûte 8 × niveau^1,25 de mana (8 au niveau 1, 75 au niveau 6, 142 au niveau 10),
## 30 % de moins si son élément principal est une affinité d'une des deux spécialités.

const PV_BASE := 100.0
const MANA_BASE := 40.0
const NIVEAU_MAX := 150
const CACHEES := ["batisseur", "policier", "pilote", "survivaliste", "artiste", "athlete", "entrepreneur"]

static func jouables() -> Array:
	return ["magicien", "combattant", "samourai", "scientifique", "hors_la_loi", "furry", "conducteur", "floriste", "ingenieur", "medecin"]

## pv / mana : gain par niveau ; vitesse : multiplicateur de course ; affinites : éléments des runes
const LISTE := {
	"magicien": {"nom": "Magicien", "pv": 3.0, "mana": 12.0, "couleur": Color(0.62, 0.42, 1.0), "affinites": ["feu", "glace", "terre", "vent", "lumiere", "vide", "arcane", "lune"], "passif": "le seul à lancer des sorts, et à les partager avec l'autre classe ; +50 % de mana, sorts plus puissants"},
	"scientifique": {"nom": "Scientifique", "pv": 4.0, "mana": 9.0, "couleur": Color(0.3, 0.85, 1.0), "affinites": ["foudre", "sang"], "passif": "créateur d'armes : pièces 25 % plus fortes, armes légendaires sans parchemin"},
	"ingenieur": {"nom": "Ingénieur", "pv": 5.0, "mana": 5.0, "couleur": Color(1.0, 0.62, 0.2), "affinites": ["foudre"], "passif": "techniques prêtes 20 % plus vite, incantations 25 % plus courtes"},
	"batisseur": {"nom": "Bâtisseur", "pv": 7.0, "mana": 3.0, "couleur": Color(0.82, 0.62, 0.38), "affinites": ["terre"], "passif": "dégâts reçus −15 %, murs et boucliers 40 % plus longs"},
	"combattant": {"nom": "Combattant", "pv": 10.0, "mana": 2.0, "couleur": Color(0.95, 0.25, 0.2), "affinites": ["feu"], "passif": "+20 % de vie, coups d'arme +25 %"},
	"pilote": {"nom": "Pilote", "pv": 5.0, "mana": 3.0, "couleur": Color(0.5, 0.8, 0.95), "affinites": ["vent"], "passif": "dash rechargé 30 % plus vite, +25 % de dégâts en l'air"},
	"medecin": {"nom": "Médecin", "pv": 6.0, "mana": 7.0, "couleur": Color(0.45, 1.0, 0.55), "affinites": ["sang", "lumiere"], "passif": "rend 1 % de vie par seconde, soins +50 %"},
	"hors_la_loi": {"nom": "Hors-la-loi", "pv": 6.0, "mana": 4.0, "couleur": Color(0.55, 0.5, 0.6), "affinites": ["vide"], "passif": "25 % de critiques (×2), dégâts doublés par surprise"},
	"policier": {"nom": "Policier", "pv": 8.0, "mana": 3.0, "couleur": Color(0.3, 0.5, 1.0), "affinites": ["lumiere", "foudre"], "passif": "recul −60 %, parades nettes trois fois plus fortes"},
	"entrepreneur": {"nom": "Entrepreneur", "pv": 4.0, "mana": 4.0, "couleur": Color(1.0, 0.85, 0.3), "affinites": [], "passif": "+25 % d'expérience, chaque gemme rend de la mana"},
	"survivaliste": {"nom": "Survivaliste", "pv": 9.0, "mana": 3.0, "couleur": Color(0.45, 0.7, 0.3), "affinites": ["terre", "glace"], "passif": "soin après 6 s sans coup, +40 % de dégâts si blessé"},
	"artiste": {"nom": "Artiste", "pv": 4.0, "mana": 8.0, "couleur": Color(1.0, 0.45, 0.8), "affinites": ["lumiere", "arcane", "lune"], "passif": "maîtrise +25 %, varier ses sorts ou ses armes donne +25 % de puissance"},
	"athlete": {"nom": "Athlète", "pv": 8.0, "mana": 2.0, "couleur": Color(0.3, 1.0, 0.85), "affinites": ["vent"], "passif": "+25 % de vitesse, coups enchaînés de plus en plus forts"},
	"samourai": {"nom": "Samouraï", "pv": 7.0, "mana": 3.0, "couleur": Color(0.92, 0.16, 0.3), "affinites": ["feu", "vent"], "passif": "son katana tranche l'air à chaque coup ; une parade nette rend sa technique prête"},
	"furry": {"nom": "FURRY", "pv": 7.0, "mana": 4.0, "couleur": Color(1.0, 0.43, 0.57), "affinites": ["vent", "lune"], "passif": "après un dash, ton prochain coup simple dans les 2 s inflige 50 % de dégâts en plus"},
	"conducteur": {"nom": "Conducteur", "pv": 8.0, "mana": 5.0, "couleur": Color(0.96, 0.5, 0.14), "affinites": ["lumiere", "foudre"], "passif": "dégâts de lumière +25 % ; ses trains BB-26000 écrasent tout sur leur passage"},
	"floriste": {"nom": "Blumenmann", "pv": 14.0, "mana": 4.0, "couleur": Color(0.95, 0.52, 0.72), "affinites": ["terre", "lumiere"], "passif": "très lent (−32 % de vitesse), mais une vie énorme, 25 % de dégâts reçus en moins et des coups 35 % plus lourds"},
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
	"magicien+samourai": "Onmyōji",
	"combattant+samourai": "Shōgun",
	"hors_la_loi+samourai": "Rōnin",
	"athlete+samourai": "Vent d'acier",
	"scientifique+samourai": "Forgelame",
	"athlete+scientifique": "Surhomme",
	"furry+magicien": "Chat de lune",
	"athlete+furry": "Félin de tête",
	"furry+samourai": "Patte de velours",
	"furry+hors_la_loi": "Chat de gouttière",
	"conducteur+magicien": "Express astral",
	"conducteur+scientifique": "TGV quantique",
	"conducteur+furry": "Chat sur les rails",
	"floriste+magicien": "Jardinier d'étoiles",
	"combattant+floriste": "Colosse fleuri",
	"conducteur+floriste": "Express des Alpes",
}


## Double classe : chaque classe appartient à une famille, et la rencontre des deux familles donne un avantage
## de plus, propre au duo (en plus des deux passifs).
const FAMILLES := {"magicien": "arcane", "artiste": "arcane", "scientifique": "savoir", "ingenieur": "savoir", "medecin": "savoir",
	"combattant": "corps", "athlete": "corps", "survivaliste": "corps", "policier": "corps", "samourai": "corps", "furry": "corps", "floriste": "corps",
	"batisseur": "metier", "pilote": "metier", "entrepreneur": "metier", "hors_la_loi": "metier", "conducteur": "metier"}
const SYNERGIES := {
	"arcane+arcane": ["Résonance", "Sorts et techniques coûtent 30 % de mana en moins."],
	"arcane+corps": ["Lame enchantée", "Tes coups rendent de la mana et, avec un magicien, portent l'élément du sort choisi."],
	"arcane+metier": ["Pacte", "Après un dash, ton prochain sort ou ta technique fait 60 % de dégâts en plus."],
	"arcane+savoir": ["Catalyse", "La mana revient 40 % plus vite."],
	"corps+corps": ["Force brute", "Coups et écrasements font 50 % de dégâts en plus."],
	"corps+metier": ["Pillard", "Les gemmes viennent de loin et rapportent 30 % en plus."],
	"corps+savoir": ["Adrénaline", "Chaque ennemi vaincu te soigne et t'accélère."],
	"metier+metier": ["Système D", "Un quatrième dash."],
	"metier+savoir": ["Bricolage", "Le double saut est amélioré de 40 %."],
	"savoir+savoir": ["Théorie", "Les sorts se chargent 40 % plus vite."],
}


static func synergie(duo: Array) -> String:
	var f := [FAMILLES[duo[0]], FAMILLES[duo[1]]]
	f.sort()
	return "%s+%s" % f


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
	return round(140.0 * pow(float(n), 1.65))
