class_name Formes
extends RefCounted
## Un boss qui grandit : battu, il revient plus gros, plus détaillé, avec un geste de plus, et la dernière forme est un nouveau boss
## (demande du créateur, 26/12/2026). Une forme ne s'ouvre qu'après la précédente ; dans la galerie et en mode développeur, toutes.
## Pour en donner à un autre boss : une ligne par forme ici, et son _modeler() qui regarde « forme ».

const LISTE := {
	"titan": [
		{"nom": "Basalte", "titre": "La montagne qui s'est levée", "niveau": 17},
		{"nom": "Basalte couronné", "titre": "Il a retrouvé sa cime", "niveau": 23, "geant": 4.5, "pv": 2500.0, "vitesse": 3.6, "xp": 4200.0, "couleur": Color(0.45, 0.95, 1.0),
			"attaques": {"poing": 2.0, "eboulis": 3.2, "failles": 2.6, "orage": 3.6, "avalanche": 3.4},
			"conseil": "Sa couronne appelle des avalanches : des arcs de pierres qui s'éloignent de lui. Passe par les trous."},
		{"nom": "Basalte aux quatre bras", "titre": "Toute une chaîne de montagnes", "niveau": 30, "geant": 5.5, "pv": 2700.0, "vitesse": 3.8, "xp": 6500.0, "couleur": Color(0.75, 0.5, 1.0),
			"attaques": {"poing": 2.0, "eboulis": 3.2, "failles": 2.6, "orage": 3.6, "avalanche": 3.4, "martele": 3.6},
			"conseil": "Quatre bras, quatre coups d'affilée : pare le premier, garde le rythme, et frappe après le dernier."},
		{"nom": "Basalte en feu", "titre": "Le volcan qu'il cachait", "niveau": 38, "geant": 6.5, "pv": 3000.0, "vitesse": 4.0, "xp": 9500.0, "couleur": Color(1.0, 0.42, 0.1),
			"attaques": {"poing": 2.0, "eboulis": 3.2, "failles": 2.6, "orage": 3.6, "avalanche": 3.4, "martele": 3.6, "coulee": 4.0},
			"conseil": "La lave coule en bandes, dans un sens puis dans l'autre. Reste entre deux bandes, et change de place au deuxième passage."},
		{"nom": "Orogène", "titre": "Celle d'où viennent toutes les montagnes", "niveau": 48, "geant": 7.6, "pv": 3500.0, "vitesse": 4.2, "xp": 16000.0, "couleur": Color(1.0, 0.8, 0.35),
			"attaques": {"poing": 2.0, "eboulis": 3.2, "failles": 2.6, "orage": 3.6, "avalanche": 3.4, "martele": 3.6, "coulee": 4.0, "couronnement": 4.4},
			"conseil": "Toute l'arène se fend, sauf un quartier : cherche-le des yeux et cours-y. Et regarde bien dans sa poitrine."},
	],
}


static func nombre(id: String) -> int:
	return (LISTE[id] as Array).size() if LISTE.has(id) else 1


## La fiche du boss, telle qu'elle est à cette forme
static func fiche(id: String, forme := 1) -> Dictionary:
	var f := Boss.fiche_de(id)
	if forme > 1 and LISTE.has(id):
		f = f.duplicate()
		f.merge(LISTE[id][mini(forme, nombre(id)) - 1], true)
	return f


## Jusqu'à quelle forme on peut le défier
static func ouvertes(c: Combat, id: String) -> int:
	if Partie.libre():
		return nombre(id)
	return clampi(maxi(int(c.formes.get(id, 0)), 1 if c.boss_vaincus.has(id) else 0) + 1, 1, nombre(id))


static func noms(id: String, jusqua := 99) -> Array:
	return range(mini(nombre(id), jusqua)).map(func(i: int) -> String: return "%s  %s" % [["I", "II", "III", "IV", "V"][i], LISTE[id][i].nom])


## Il vient de tomber : la forme suivante s'ouvre. Renvoie son nom, ou "" si rien de neuf.
static func battue(c: Combat, id: String, forme: int) -> String:
	if not LISTE.has(id) or int(c.formes.get(id, 0)) >= forme:
		return ""
	c.formes[id] = forme
	return String(LISTE[id][forme].nom) if forme < nombre(id) else ""
