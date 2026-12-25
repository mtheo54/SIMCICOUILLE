class_name Runes
extends RefCounted
## Les runes et la grille de la Forge de sorts.
## Un sort se fabrique sur une grille hexagonale : la case du haut reçoit le noyau (un élément), puis on étend
## un chemin de runes reliées entre elles : d'autres éléments (fusion), des formes (comment le sort part),
## des modificateurs (multiplier, agrandir, renforcer, répéter…). Chaque rune posée monte le niveau du sort
## d'un cran, donc sa puissance… et sa répartie (incantation, surcharge, prix du sang, épuisement).

const ELEMENTS := {
	"feu": {"nom": "Feu", "couleur": Color(1.0, 0.45, 0.1), "desc": "Explose et embrase."},
	"glace": {"nom": "Glace", "couleur": Color(0.62, 0.88, 1.0), "desc": "Pics de givre, ralentit."},
	"foudre": {"nom": "Foudre", "couleur": Color(0.35, 0.85, 1.0), "desc": "Arcs électriques qui sautent de cible en cible."},
	"vent": {"nom": "Vent", "couleur": Color(0.55, 1.0, 0.7), "desc": "Souffle qui repousse tout."},
	"terre": {"nom": "Terre", "couleur": Color(0.78, 0.58, 0.32), "desc": "Roches, étourdit."},
	"lumiere": {"nom": "Lumière", "couleur": Color(1.0, 0.88, 0.5), "desc": "Éclat aveuglant, colonnes de lumière."},
	"vide": {"nom": "Vide", "couleur": Color(0.58, 0.25, 1.0), "desc": "Gravité : aspire puis relâche."},
	"arcane": {"nom": "Arcane", "couleur": Color(1.0, 0.4, 0.85), "desc": "Éclats de cristal et lames."},
	"sang": {"nom": "Sang", "couleur": Color(1.0, 0.1, 0.16), "desc": "Vole la vie des cibles touchées."},
	"lune": {"nom": "Lune", "couleur": Color(0.72, 0.8, 1.0), "desc": "Endort. Le coup qui réveille fait double."},
}

const FORMES := {
	"projectile": {"nom": "Projectile", "desc": "Part tout droit vers la visée."},
	"rayon": {"nom": "Rayon", "desc": "Faisceau instantané qui traverse."},
	"cercle": {"nom": "Cercle de runes", "desc": "Cercle au sol qui se déclenche."},
	"nova": {"nom": "Nova", "desc": "Éclate tout autour de soi."},
	"pluie": {"nom": "Pluie", "desc": "Tombe du ciel sur la zone visée."},
	"orbes": {"nom": "Orbes chercheurs", "desc": "Orbes qui poursuivent les cibles."},
	"mur": {"nom": "Mur", "desc": "Barrière en travers de la visée."},
	"bouclier": {"nom": "Bouclier", "desc": "Sphère qui absorbe les coups."},
	"faille": {"nom": "Faille", "desc": "Déchire l'espace : traverse-la pour te retrouver à la visée."},
}

const MODIFS := {
	"multi": {"nom": "Multiplication", "desc": "+1 projectile, orbe, frappe ou rayon."},
	"ampleur": {"nom": "Ampleur", "desc": "Zone ×1,3."},
	"puissance": {"nom": "Puissance", "desc": "Dégâts et souffle ×1,35."},
	"vitesse": {"nom": "Célérité", "desc": "Plus rapide, incantation −20 %."},
	"echo": {"nom": "Écho", "desc": "Le sort se relance une fois de plus."},
	"chaine": {"nom": "Chaîne", "desc": "L'impact rebondit sur une cible proche."},
	"gravite": {"nom": "Gravité", "desc": "L'impact aspire tout vers lui."},
	"duree": {"nom": "Durée", "desc": "Effets qui durent ×1,5."},
	"eclats": {"nom": "Éclats", "desc": "L'impact projette des éclats."},
}

const MAX_RUNES := 10
const SOURCE := Vector2i(1, -2)        # case du haut de la grille (coordonnées axiales)
const VOISINS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 1)]

## Recettes toutes prêtes (aussi dans la Forge, onglet « Recettes »). Chemin = liste de [case, rune].
const RECETTES := [
	# sorts de base (rang 1 : un élément seul, lancé en projectile)
	{"nom": "Boule de feu", "chemin": [[Vector2i(1, -2), "feu"]]},
	{"nom": "Éclat de givre", "chemin": [[Vector2i(1, -2), "glace"]]},
	{"nom": "Étincelle", "chemin": [[Vector2i(1, -2), "foudre"]]},
	{"nom": "Rafale", "chemin": [[Vector2i(1, -2), "vent"]]},
	{"nom": "Caillou", "chemin": [[Vector2i(1, -2), "terre"]]},
	{"nom": "Trait de lumière", "chemin": [[Vector2i(1, -2), "lumiere"]]},
	{"nom": "Pulsion du vide", "chemin": [[Vector2i(1, -2), "vide"]]},
	{"nom": "Missile arcanique", "chemin": [[Vector2i(1, -2), "arcane"]]},
	{"nom": "Saignée", "chemin": [[Vector2i(1, -2), "sang"]]},
	# sorts plus avancés (rang 2 et plus : ils demandent la maîtrise des sorts de base de leurs éléments)
	{"nom": "Grosse boule de feu", "chemin": [[Vector2i(1, -2), "feu"], [Vector2i(1, -1), "projectile"], [Vector2i(0, -1), "ampleur"], [Vector2i(1, 0), "eclats"]]},
	{"nom": "Tornade glacée", "chemin": [[Vector2i(1, -2), "glace"], [Vector2i(1, -1), "vent"], [Vector2i(1, 0), "cercle"], [Vector2i(0, 0), "ampleur"], [Vector2i(2, -1), "duree"]]},
	{"nom": "Tempête", "chemin": [[Vector2i(1, -2), "foudre"], [Vector2i(1, -1), "vent"], [Vector2i(1, 0), "pluie"], [Vector2i(0, 0), "multi"], [Vector2i(2, -1), "multi"], [Vector2i(0, 1), "chaine"]]},
	{"nom": "Faille", "chemin": [[Vector2i(1, -2), "arcane"], [Vector2i(1, -1), "faille"]]},
	{"nom": "Éclipse", "chemin": [[Vector2i(1, -2), "vide"], [Vector2i(1, -1), "lumiere"], [Vector2i(1, 0), "cercle"], [Vector2i(0, 0), "puissance"], [Vector2i(2, -1), "puissance"], [Vector2i(0, 1), "ampleur"], [Vector2i(1, 1), "gravite"]]},
	{"nom": "Singularité", "chemin": [[Vector2i(1, -2), "sang"], [Vector2i(1, -1), "vide"], [Vector2i(1, 0), "rayon"], [Vector2i(0, 0), "multi"], [Vector2i(2, -1), "multi"], [Vector2i(0, 1), "puissance"]]},
	{"nom": "Cercle de lames", "chemin": [[Vector2i(1, -2), "arcane"], [Vector2i(1, -1), "cercle"], [Vector2i(0, -1), "multi"], [Vector2i(2, -2), "multi"], [Vector2i(1, 0), "ampleur"]]},
	{"nom": "Orbes chercheurs", "chemin": [[Vector2i(1, -2), "arcane"], [Vector2i(1, -1), "orbes"], [Vector2i(0, -1), "multi"], [Vector2i(2, -2), "multi"], [Vector2i(0, 0), "multi"], [Vector2i(2, -1), "chaine"]]},
	{"nom": "Tapis de feu", "chemin": [[Vector2i(1, -2), "feu"], [Vector2i(1, -1), "cercle"], [Vector2i(1, 0), "ampleur"], [Vector2i(0, 0), "duree"]]},
	{"nom": "Jugement", "chemin": [[Vector2i(1, -2), "lumiere"], [Vector2i(1, -1), "cercle"], [Vector2i(1, 0), "puissance"], [Vector2i(0, 0), "puissance"], [Vector2i(2, -1), "duree"]]},
	{"nom": "Tornade de feu", "chemin": [[Vector2i(1, -2), "feu"], [Vector2i(1, -1), "vent"], [Vector2i(1, 0), "cercle"], [Vector2i(0, 0), "ampleur"], [Vector2i(2, -1), "puissance"]]},
	{"nom": "Trou noir", "chemin": [[Vector2i(1, -2), "vide"], [Vector2i(1, -1), "cercle"], [Vector2i(1, 0), "gravite"], [Vector2i(0, 0), "puissance"], [Vector2i(2, -1), "duree"]]},
	{"nom": "Soleil ardent", "chemin": [[Vector2i(1, -2), "feu"], [Vector2i(1, -1), "lumiere"], [Vector2i(1, 0), "projectile"], [Vector2i(0, 0), "ampleur"], [Vector2i(2, -1), "puissance"]]},
	{"nom": "Bouclier de givre", "chemin": [[Vector2i(1, -2), "glace"], [Vector2i(1, -1), "bouclier"], [Vector2i(1, 0), "duree"]]},
	{"nom": "Pics de givre", "chemin": [[Vector2i(1, -2), "glace"], [Vector2i(1, -1), "cercle"], [Vector2i(1, 0), "ampleur"], [Vector2i(0, 0), "puissance"]]},
	{"nom": "Cristaux", "chemin": [[Vector2i(1, -2), "glace"], [Vector2i(1, -1), "foudre"], [Vector2i(1, 0), "nova"], [Vector2i(0, 0), "eclats"], [Vector2i(2, -1), "eclats"]]},
	{"nom": "Rayon écarlate", "chemin": [[Vector2i(1, -2), "sang"], [Vector2i(1, -1), "rayon"], [Vector2i(1, 0), "puissance"], [Vector2i(0, 0), "ampleur"]]},
	{"nom": "Pluie de météores", "chemin": [[Vector2i(1, -2), "feu"], [Vector2i(1, -1), "terre"], [Vector2i(1, 0), "pluie"], [Vector2i(0, 0), "multi"], [Vector2i(2, -1), "multi"], [Vector2i(0, 1), "ampleur"]]},
	{"nom": "Pilier de roche", "chemin": [[Vector2i(1, -2), "terre"], [Vector2i(1, -1), "cercle"], [Vector2i(1, 0), "puissance"]]},
	{"nom": "Mur de flammes", "chemin": [[Vector2i(1, -2), "feu"], [Vector2i(1, -1), "mur"], [Vector2i(1, 0), "duree"]]},
	# Légende (rang 9) et Dieu (rang 10) : seulement par les parchemins des sanctuaires
	{"nom": "Éclipse éternelle", "chemin": [[Vector2i(1, -2), "vide"], [Vector2i(1, -1), "lumiere"], [Vector2i(1, 0), "cercle"], [Vector2i(0, 0), "puissance"], [Vector2i(2, -1), "puissance"], [Vector2i(0, 1), "ampleur"], [Vector2i(1, 1), "gravite"], [Vector2i(2, 0), "duree"], [Vector2i(-1, 1), "ampleur"]]},
	{"nom": "Ouragan primordial", "chemin": [[Vector2i(1, -2), "foudre"], [Vector2i(1, -1), "vent"], [Vector2i(1, 0), "pluie"], [Vector2i(0, 0), "multi"], [Vector2i(2, -1), "multi"], [Vector2i(0, 1), "multi"], [Vector2i(1, 1), "chaine"], [Vector2i(2, 0), "ampleur"], [Vector2i(-1, 1), "puissance"]]},
	{"nom": "Cœur de singularité", "chemin": [[Vector2i(1, -2), "sang"], [Vector2i(1, -1), "vide"], [Vector2i(1, 0), "rayon"], [Vector2i(0, 0), "multi"], [Vector2i(2, -1), "multi"], [Vector2i(0, 1), "puissance"], [Vector2i(1, 1), "puissance"], [Vector2i(2, 0), "gravite"], [Vector2i(-1, 1), "ampleur"]]},
	{"nom": "Jugement dernier", "chemin": [[Vector2i(1, -2), "lumiere"], [Vector2i(1, -1), "cercle"], [Vector2i(1, 0), "puissance"], [Vector2i(0, 0), "puissance"], [Vector2i(2, -1), "puissance"], [Vector2i(0, 1), "duree"], [Vector2i(1, 1), "ampleur"], [Vector2i(2, 0), "ampleur"], [Vector2i(-1, 1), "echo"], [Vector2i(-1, 2), "multi"]]},
	{"nom": "Fusion nucléaire", "chemin": [[Vector2i(1, -2), "feu"], [Vector2i(1, -1), "lumiere"], [Vector2i(1, 0), "cercle"], [Vector2i(0, 0), "puissance"], [Vector2i(2, -1), "puissance"], [Vector2i(0, 1), "puissance"], [Vector2i(1, 1), "ampleur"], [Vector2i(2, 0), "ampleur"], [Vector2i(-1, 1), "duree"], [Vector2i(-1, 2), "echo"]]},
	# la rune Lune (premier service de Monsieur Lune), et le parchemin qu'il laisse en s'endormant
	{"nom": "Croissant de lune", "chemin": [[Vector2i(1, -2), "lune"]]},
	{"nom": "Berceuse", "chemin": [[Vector2i(1, -2), "lune"], [Vector2i(1, -1), "cercle"], [Vector2i(1, 0), "duree"], [Vector2i(0, 0), "ampleur"]]},
	{"nom": "Marée haute", "chemin": [[Vector2i(1, -2), "lune"], [Vector2i(1, -1), "glace"], [Vector2i(1, 0), "nova"], [Vector2i(0, 0), "ampleur"], [Vector2i(2, -1), "puissance"]]},
	{"nom": "Clair de lune", "chemin": [[Vector2i(1, -2), "lune"], [Vector2i(1, -1), "lumiere"], [Vector2i(1, 0), "cercle"], [Vector2i(0, 0), "puissance"], [Vector2i(2, -1), "puissance"], [Vector2i(0, 1), "ampleur"], [Vector2i(1, 1), "ampleur"], [Vector2i(2, 0), "duree"], [Vector2i(-1, 1), "echo"]]},
]

## Les formules oubliées (Delires) : leurs pages se trouvent dans les mines et dans la nature ; en les composant soi-même, on les découvre aussi.
const OUBLIES := [
	{"nom": "Avalanche", "desc": "Une boule de neige roule, grossit et ramasse tout sur son passage.", "chemin": [[Vector2i(1, -2), "glace"], [Vector2i(1, -1), "terre"], [Vector2i(1, 0), "projectile"], [Vector2i(0, 0), "ampleur"], [Vector2i(2, -1), "duree"]]},
	{"nom": "Geysers", "desc": "L'eau bouillante jaillit sous les pieds de tes ennemis et les envoie en l'air.", "chemin": [[Vector2i(1, -2), "feu"], [Vector2i(1, -1), "glace"], [Vector2i(1, 0), "cercle"], [Vector2i(0, 0), "multi"], [Vector2i(2, -1), "ampleur"]]},
	{"nom": "Bulles", "desc": "Elles cherchent les créatures, les enferment, les soulèvent, puis éclatent.", "chemin": [[Vector2i(1, -2), "vent"], [Vector2i(1, -1), "arcane"], [Vector2i(1, 0), "orbes"], [Vector2i(0, 0), "multi"], [Vector2i(2, -1), "duree"]]},
	{"nom": "Poing de géant", "desc": "Un poing de pierre grand comme une charrette frappe deux fois.", "chemin": [[Vector2i(1, -2), "arcane"], [Vector2i(1, -1), "terre"], [Vector2i(1, 0), "cercle"], [Vector2i(0, 0), "puissance"], [Vector2i(2, -1), "ampleur"]]},
	{"nom": "Meute", "desc": "Une meute de loups d'ombre chasse pour toi. Leurs morsures te soignent.", "chemin": [[Vector2i(1, -2), "sang"], [Vector2i(1, -1), "arcane"], [Vector2i(1, 0), "orbes"], [Vector2i(0, 0), "multi"], [Vector2i(2, -1), "duree"]]},
	{"nom": "Aimant géant", "desc": "Il attire tout ce qui traîne, puis la foudre tombe dans le tas.", "chemin": [[Vector2i(1, -2), "foudre"], [Vector2i(1, -1), "terre"], [Vector2i(1, 0), "cercle"], [Vector2i(0, 0), "gravite"], [Vector2i(2, -1), "ampleur"], [Vector2i(0, 1), "puissance"]]},
	{"nom": "Boule à facettes", "desc": "Tout le monde danse. Personne ne se bat.", "chemin": [[Vector2i(1, -2), "lumiere"], [Vector2i(1, -1), "arcane"], [Vector2i(1, 0), "cercle"], [Vector2i(0, 0), "duree"], [Vector2i(2, -1), "ampleur"], [Vector2i(0, 1), "duree"]]},
	{"nom": "Feu d'artifice", "desc": "Des fusées montent, sifflent et éclatent au-dessus de la mêlée.", "chemin": [[Vector2i(1, -2), "feu"], [Vector2i(1, -1), "foudre"], [Vector2i(1, 0), "pluie"], [Vector2i(0, 0), "multi"], [Vector2i(2, -1), "multi"], [Vector2i(0, 1), "puissance"]]},
	{"nom": "Golem", "desc": "Des pierres se lèvent et se battent à tes côtés.", "chemin": [[Vector2i(1, -2), "terre"], [Vector2i(1, -1), "lumiere"], [Vector2i(1, 0), "cercle"], [Vector2i(0, 0), "duree"], [Vector2i(2, -1), "puissance"], [Vector2i(0, 1), "ampleur"]]},
	{"nom": "Phénix", "desc": "Il tourne autour de toi, pique sur tes ennemis, te soigne, et te relève une fois si tu tombes.", "chemin": [[Vector2i(1, -2), "feu"], [Vector2i(1, -1), "arcane"], [Vector2i(1, 0), "orbes"], [Vector2i(0, 0), "duree"], [Vector2i(2, -1), "puissance"], [Vector2i(0, 1), "vitesse"]]},
	{"nom": "Chute vers le ciel", "desc": "La pesanteur se retourne. Puis elle revient d'un coup.", "chemin": [[Vector2i(1, -2), "vide"], [Vector2i(1, -1), "vent"], [Vector2i(1, 0), "cercle"], [Vector2i(0, 0), "ampleur"], [Vector2i(2, -1), "puissance"], [Vector2i(0, 1), "duree"]]},
	{"nom": "Arrêt du temps", "desc": "Une bulle où plus rien ne bouge. Les coups que tu y donnes tombent tous à la fin.", "chemin": [[Vector2i(1, -2), "vide"], [Vector2i(1, -1), "glace"], [Vector2i(1, 0), "cercle"], [Vector2i(0, 0), "duree"], [Vector2i(2, -1), "ampleur"], [Vector2i(0, 1), "puissance"], [Vector2i(1, 1), "duree"]]},
]

## Les 6 emplacements de départ (touches 1 à 6)
const PARCHEMINS := ["Éclipse éternelle", "Ouragan primordial", "Cœur de singularité", "Jugement dernier", "Fusion nucléaire"]
## Parchemin de rang Légende laissé par Monsieur Lune : aucun sanctuaire ne le garde
const PARCHEMIN_LUNE := "Clair de lune"
const DEPART := ["Boule de feu", "Éclat de givre", "Étincelle", "Rafale", "Missile arcanique", "Pulsion du vide"]


## Toutes les recettes, formules oubliées comprises
static func toutes() -> Array:
	return RECETTES + OUBLIES


static func est_oubliee(nom: String) -> bool:
	return OUBLIES.any(func(x: Dictionary) -> bool: return x.nom == nom)


static func type_de(id: String) -> String:
	if ELEMENTS.has(id):
		return "element"
	if FORMES.has(id):
		return "forme"
	if MODIFS.has(id):
		return "modif"
	return ""


static func nom_de(id: String) -> String:
	for t in [ELEMENTS, FORMES, MODIFS]:
		if t.has(id):
			return t[id].nom
	return id


static func couleur_de(id: String) -> Color:
	if ELEMENTS.has(id):
		return ELEMENTS[id].couleur
	if FORMES.has(id):
		return Color(0.9, 0.92, 1.0)
	return Color(0.75, 0.8, 0.95)


static func desc_de(id: String) -> String:
	for t in [ELEMENTS, FORMES, MODIFS]:
		if t.has(id):
			return t[id].desc
	return ""


# ---------------------------------------------------------------- grille

static func cases() -> Array[Vector2i]:
	var r: Array[Vector2i] = []
	for q in range(-2, 3):
		for s in range(-2, 3):
			if absi(q + s) <= 2:
				r.append(Vector2i(q, s))
	return r


## position à l'écran d'une case (hexagones « pointe en haut »)
static func vers_pixel(c: Vector2i, taille: float) -> Vector2:
	return Vector2(sqrt(3.0) * (c.x + c.y * 0.5), 1.5 * c.y) * taille


static func dans_grille(c: Vector2i) -> bool:
	return absi(c.x) <= 2 and absi(c.y) <= 2 and absi(c.x + c.y) <= 2


static func voisins(c: Vector2i) -> Array[Vector2i]:
	var r: Array[Vector2i] = []
	for v in VOISINS:
		var n: Vector2i = c + v
		if dans_grille(n):
			r.append(n)
	return r


## Une case vide peut recevoir une rune si elle touche une case pleine (ou si c'est la source)
static func posable(grille: Dictionary, c: Vector2i) -> bool:
	if grille.is_empty():
		return c == SOURCE
	if grille.has(c) or grille.size() >= MAX_RUNES:
		return false
	for n in voisins(c):
		if grille.has(n):
			return true
	return false


## Après avoir retiré une case : enlève tout ce qui n'est plus relié à la source
static func elaguer(grille: Dictionary) -> void:
	if not grille.has(SOURCE):
		grille.clear()
		return
	var vus := {SOURCE: true}
	var file: Array[Vector2i] = [SOURCE]
	while file.size() > 0:
		var c: Vector2i = file.pop_front()
		for n in voisins(c):
			if grille.has(n) and not vus.has(n):
				vus[n] = true
				file.append(n)
	for c in grille.keys():
		if not vus.has(c):
			grille.erase(c)


## Les runes dans l'ordre du chemin (largeur d'abord depuis la source)
static func ordre(grille: Dictionary) -> Array:
	var r := []
	if not grille.has(SOURCE):
		return r
	var vus := {SOURCE: true}
	var file: Array[Vector2i] = [SOURCE]
	while file.size() > 0:
		var c: Vector2i = file.pop_front()
		r.append(grille[c])
		var vs := voisins(c)
		vs.sort_custom(func(a, b): return vers_pixel(a, 1.0).x < vers_pixel(b, 1.0).x)
		for n in vs:
			if grille.has(n) and not vus.has(n):
				vus[n] = true
				file.append(n)
	return r


static func grille_de(recette_nom: String) -> Dictionary:
	for r in toutes():
		if r.nom == recette_nom:
			var g := {}
			for p in r.chemin:
				g[p[0]] = p[1]
			return g
	return {}


# ---------------------------------------------------------------- compilation

## Transforme une grille en sort : éléments, forme, modificateurs, niveau, nom, combo « signature ».
static func compiler(grille: Dictionary) -> Dictionary:
	var runes := ordre(grille)
	var elements: Array[String] = []
	var formes: Array[String] = []
	var m := {}
	for k in MODIFS:
		m[k] = 0
	for id in runes:
		match type_de(id):
			"element":
				if not elements.has(id):
					elements.append(id)
			"forme":
				if not formes.has(id):
					formes.append(id)
			"modif":
				m[id] += 1
	if elements.is_empty():
		elements.append("arcane")
	var forme: String = formes[0] if formes.size() > 0 else "projectile"
	var niveau := clampi(runes.size(), 1, MAX_RUNES)
	var r := {
		"elements": elements,
		"element": elements[0],
		"forme": forme,
		"forme2": formes[1] if formes.size() > 1 else "",
		"m": m,
		"niveau": niveau,
		"runes": runes,
	}
	r.combo = _combo(elements, forme, m)
	r.nom = r.combo if r.combo != "" else _nom_simple(elements, forme)
	if runes.size() == 1:
		r.nom = Maitrise.BASES.get(elements[0], r.nom)
	# une grille identique à une recette connue garde le nom de la recette
	for rc in toutes():
		if rc.chemin.size() == grille.size():
			var pareil := true
			for pc in rc.chemin:
				if grille.get(pc[0], "") != pc[1]:
					pareil = false
					break
			if pareil:
				r.nom = rc.nom
				break
	r.couleur = _couleur(elements)
	r.puissance = Sorts.mult(niveau) * pow(1.35, m.puissance)
	r.zone = pow(1.3, m.ampleur)
	r.duree = pow(1.5, m.duree)
	r.vitesse = pow(1.4, m.vitesse)
	r.nombre = 1 + m.multi
	var cp := Sorts.contreparties(niveau)
	cp.incantation *= pow(0.8, m.vitesse)
	r.contreparties = cp
	r.desc = _description(r)
	return r


## Rayon au sol touché par un sort (0 : il part tout droit, pas de cercle à montrer)
static func rayon_apercu(r: Dictionary) -> float:
	var z: float = r.zone
	match String(r.combo):
		"Chute vers le ciel":
			return 5.5 * z
		"Boule à facettes":
			return 7.0 * z
		"Poing de géant":
			return 3.6 * z
		"Aimant géant":
			return 9.0 * z
		"Arrêt du temps":
			return 6.0 * z
		"Golem":
			return 2.6
		"Geysers", "Avalanche", "Phénix", "Meute", "Bulles":
			return 0.0
		"Éclipse":
			return 8.0 * z
		"Tornade glacée", "Tornade de feu", "Tornade":
			return 5.0 * z
		"Tempête", "Colère du ciel":
			return 5.5 * z
		"Trou noir":
			return 7.0 * z
		"Fusion nucléaire":
			return 30.0
		"Faille":
			return 1.4
		"Singularité":
			return 6.0 * z
		"Berceuse":
			return 5.0 * z
		"Marée haute":
			return 0.0
		"Clair de lune":
			return 8.0 * z
	match String(r.forme):
		"cercle":
			return 4.0 * z
		"pluie":
			return 5.0 * z
		"nova", "bouclier":
			return 0.0
	return 2.8 * z


static func _a(el: Array, a: String, b := "") -> bool:
	return el.has(a) and (b == "" or el.has(b))


static func _combo(el: Array, forme: String, m: Dictionary) -> String:
	if forme == "faille":
		return "Faille"
	if forme == "bouclier":
		return "Bouclier de " + ELEMENTS[el[0]].nom.to_lower()
	# les formules oubliées : deux éléments, dans une forme précise
	for x in [["glace", "terre", "projectile", "Avalanche"], ["feu", "glace", "cercle", "Geysers"], ["vent", "arcane", "orbes", "Bulles"], ["arcane", "terre", "cercle", "Poing de géant"],
			["sang", "arcane", "orbes", "Meute"], ["foudre", "terre", "cercle", "Aimant géant"], ["lumiere", "arcane", "cercle", "Boule à facettes"], ["feu", "foudre", "pluie", "Feu d'artifice"],
			["terre", "lumiere", "cercle", "Golem"], ["feu", "arcane", "orbes", "Phénix"], ["vide", "vent", "cercle", "Chute vers le ciel"], ["vide", "glace", "cercle", "Arrêt du temps"]]:
		if forme == x[2] and el.size() == 2 and _a(el, x[0], x[1]):
			return x[3]
	if _a(el, "feu", "lumiere") and forme == "cercle" and m.puissance >= 3:
		return "Fusion nucléaire"
	if _a(el, "lune", "lumiere"):
		return "Clair de lune"
	if _a(el, "lune", "glace"):
		return "Marée haute"
	if _a(el, "vide", "lumiere"):
		return "Éclipse"
	if _a(el, "sang", "vide"):
		return "Singularité"
	if _a(el, "feu", "lumiere"):
		return "Soleil ardent"
	if _a(el, "glace", "vent"):
		return "Tornade glacée"
	if _a(el, "feu", "vent"):
		return "Tornade de feu"
	if _a(el, "foudre", "vent"):
		return "Tempête"
	if _a(el, "glace", "foudre"):
		return "Cristaux"
	if _a(el, "feu", "terre") and forme == "pluie":
		return "Pluie de météores"
	if forme == "cercle":
		match el[0]:
			"vent":
				return "Tornade"
			"vide":
				return "Trou noir"
			"arcane":
				return "Cercle de lames"
			"feu":
				return "Tapis de feu"
			"lumiere":
				return "Jugement"
			"terre":
				return "Pilier de roche"
			"glace":
				return "Pics de givre"
			"foudre":
				return "Colère du ciel"
			"sang":
				return "Singularité"
			"lune":
				return "Berceuse"
	if forme == "rayon" and el[0] == "sang":
		return "Rayon écarlate"
	if forme == "orbes" and el[0] == "arcane":
		return "Orbes chercheurs"
	return ""


static func _nom_simple(el: Array, forme: String) -> String:
	var n: String = FORMES[forme].nom
	var e: String = ELEMENTS[el[0]].nom.to_lower()
	var de := "d'" if e.substr(0, 1) in ["a", "e", "é", "i", "o", "u"] else "de "
	var s := n + " " + de + e
	if el.size() > 1:
		s += " et " + ELEMENTS[el[1]].nom.to_lower()
	return s


static func _couleur(el: Array) -> Color:
	var c: Color = ELEMENTS[el[0]].couleur
	if el.size() > 1:
		c = c.lerp(ELEMENTS[el[1]].couleur, 0.35)
	return c


static func _description(r: Dictionary) -> String:
	var l: Array[String] = []
	if r.combo != "":
		l.append("Combinaison « %s »." % r.combo)
	l.append(FORMES[r.forme].desc)
	for e in r.elements:
		l.append(ELEMENTS[e].nom + " : " + ELEMENTS[e].desc)
	var m: Dictionary = r.m
	for k in m:
		if m[k] > 0:
			l.append("%s ×%d" % [MODIFS[k].nom, m[k]])
	return "\n".join(l)


# ---------------------------------------------------------------- icônes (dessin vectoriel)

static func icone(ci: CanvasItem, id: String, c: Vector2, r: float, alpha := 1.0) -> void:
	if ELEMENTS.has(id):
		Logos.element(ci, id, c, r * 1.25, Color(1, 1, 1, alpha))
		return
	var col := couleur_de(id)
	col.a = alpha
	var b := Color(1, 1, 1, 0.95 * alpha)
	var w := maxf(r * 0.12, 1.5)
	match id:
		"projectile":
			ci.draw_circle(c + Vector2(r * 0.3, 0), r * 0.3, b)
			ci.draw_line(c + Vector2(-r * 0.7, 0), c + Vector2(r * 0.1, 0), b, w)
			ci.draw_line(c + Vector2(-r * 0.6, -r * 0.3), c + Vector2(0, -r * 0.12), b, w * 0.7)
			ci.draw_line(c + Vector2(-r * 0.6, r * 0.3), c + Vector2(0, r * 0.12), b, w * 0.7)
		"rayon":
			ci.draw_line(c + Vector2(-r * 0.8, r * 0.3), c + Vector2(r * 0.8, -r * 0.3), b, w * 2.2)
			ci.draw_circle(c + Vector2(-r * 0.8, r * 0.3), r * 0.2, b)
		"cercle":
			ci.draw_arc(c, r * 0.75, 0, TAU, 32, b, w)
			ci.draw_arc(c, r * 0.45, 0, TAU, 24, b, w * 0.7)
			for i in 6:
				var a := i * TAU / 6.0
				ci.draw_line(c + Vector2(cos(a), sin(a)) * r * 0.45, c + Vector2(cos(a + 2.1), sin(a + 2.1)) * r * 0.45, b, w * 0.5)
		"nova":
			for i in 8:
				var a := i * TAU / 8.0
				ci.draw_line(c + Vector2(cos(a), sin(a)) * r * 0.2, c + Vector2(cos(a), sin(a)) * r * 0.8, b, w)
		"pluie":
			for i in 3:
				var x := (i - 1) * r * 0.45
				ci.draw_line(c + Vector2(x + r * 0.15, -r * 0.7), c + Vector2(x - r * 0.15, r * 0.5), b, w)
		"orbes":
			for i in 3:
				var a := i * TAU / 3.0 - PI / 2
				ci.draw_circle(c + Vector2(cos(a), sin(a)) * r * 0.45, r * 0.22, b)
		"mur":
			for i in 3:
				ci.draw_rect(Rect2(c + Vector2(-r * 0.7 + i * r * 0.48, -r * 0.5), Vector2(r * 0.4, r)), b)
		"bouclier":
			ci.draw_arc(c, r * 0.75, PI, TAU, 20, b, w)
			ci.draw_line(c + Vector2(-r * 0.75, 0), c + Vector2(0, r * 0.8), b, w)
			ci.draw_line(c + Vector2(r * 0.75, 0), c + Vector2(0, r * 0.8), b, w)
		"faille":
			ci.draw_polyline(PackedVector2Array([c + Vector2(0, -r * 0.85), c + Vector2(r * 0.25, -r * 0.3), c + Vector2(-r * 0.1, 0), c + Vector2(r * 0.2, r * 0.35), c + Vector2(0, r * 0.85)]), b, w * 1.2)
			ci.draw_polyline(PackedVector2Array([c + Vector2(0, -r * 0.85), c + Vector2(-r * 0.3, -r * 0.2), c + Vector2(0, r * 0.1), c + Vector2(-r * 0.2, r * 0.45), c + Vector2(0, r * 0.85)]), b, w * 1.2)
		_:
			# modificateurs : symbole simple
			match id:
				"multi":
					ci.draw_line(c + Vector2(-r * 0.5, 0), c + Vector2(r * 0.5, 0), b, w * 1.3)
					ci.draw_line(c + Vector2(0, -r * 0.5), c + Vector2(0, r * 0.5), b, w * 1.3)
				"ampleur":
					ci.draw_arc(c, r * 0.3, 0, TAU, 16, b, w * 0.7)
					ci.draw_arc(c, r * 0.65, 0, TAU, 24, b, w * 0.7)
				"puissance":
					ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 0.7), c + Vector2(r * 0.55, r * 0.1), c + Vector2(r * 0.2, r * 0.1), c + Vector2(r * 0.2, r * 0.65), c + Vector2(-r * 0.2, r * 0.65), c + Vector2(-r * 0.2, r * 0.1), c + Vector2(-r * 0.55, r * 0.1)]), b)
				"vitesse":
					for i in 2:
						var x := (i - 0.5) * r * 0.5
						ci.draw_polyline(PackedVector2Array([c + Vector2(x - r * 0.2, -r * 0.5), c + Vector2(x + r * 0.2, 0), c + Vector2(x - r * 0.2, r * 0.5)]), b, w)
				"echo":
					for i in 3:
						ci.draw_arc(c + Vector2(-r * 0.4, 0), r * (0.3 + i * 0.25), -0.8, 0.8, 10, b, w * 0.8)
				"chaine":
					ci.draw_arc(c + Vector2(-r * 0.25, 0), r * 0.3, 0, TAU, 14, b, w * 0.8)
					ci.draw_arc(c + Vector2(r * 0.25, 0), r * 0.3, 0, TAU, 14, b, w * 0.8)
				"gravite":
					for i in 3:
						ci.draw_arc(c, r * (0.2 + i * 0.22), i * 1.2, i * 1.2 + 4.2, 16, b, w * 0.8)
				"duree":
					ci.draw_arc(c, r * 0.65, 0, TAU, 24, b, w * 0.8)
					ci.draw_line(c, c + Vector2(0, -r * 0.45), b, w)
					ci.draw_line(c, c + Vector2(r * 0.35, 0), b, w)
				"eclats":
					for i in 5:
						var a := i * TAU / 5.0 - PI / 2
						ci.draw_colored_polygon(PackedVector2Array([c + Vector2(cos(a), sin(a)) * r * 0.8, c + Vector2(cos(a + 0.25), sin(a + 0.25)) * r * 0.3, c + Vector2(cos(a - 0.25), sin(a - 0.25)) * r * 0.3]), b)
