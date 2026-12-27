class_name Armes
extends RefCounted
## Les armes : une famille par classe, qui évolue avec la maîtrise, et l'atelier où on les assemble.
##
## ÉVOLUTION : chaque famille a cinq formes. On passe à la suivante en se servant de l'arme (maîtrise 3, 5, 7 et 10).
## ASSEMBLAGE : même grille que la Forge, mais le noyau est au CENTRE. Il reçoit un cœur (la nature de l'arme), puis on
##   pose autour des pièces et une technique (le coup spécial). Chaque pièce posée = +1 rang, avec les mêmes niveaux de
##   héros que les sorts. Deux pièces identiques face à face, de part et d'autre du noyau, s'équilibrent : +6 % de dégâts.
## LÉGENDES : 9 et 10 pièces. Le scientifique sait les fabriquer dès les niveaux 14 et 18 du héros ; les autres classes
##   ont besoin d'un, puis de trois parchemins. Chaque famille a son plan légendaire.
## Sans magicien dans le duo, il n'y a pas de sorts : les emplacements 1 à 3 sont les armes de la première classe,
##   4 à 6 celles de la seconde.

## formes, dégâts, portée, durée d'un coup, genre (lame, masse, poings, tir, obus, arc), technique d'origine
const FAMILLES := {
	"magicien": {"noms": ["Bâton de noisetier", "Bâton runique", "Bâton d'archimage", "Sceptre des astres", "Bâton du premier rêve"], "degats": 17.0, "portee": 2.6, "duree": 0.48, "genre": "lame", "art": "seisme"},
	"scientifique": {"noms": ["Canon à impulsions", "Fusil à bobines", "Fusil à plasma", "Canon à antimatière", "Équation finale"], "degats": 12.0, "portee": 48.0, "duree": 0.16, "genre": "tir", "art": "vague"},
	"ingenieur": {"noms": ["Clé à molette", "Clé hydraulique", "Marteau-piston", "Clé à fusion", "Clé des mondes"], "degats": 28.0, "portee": 2.4, "duree": 0.5, "genre": "masse", "art": "seisme"},
	"batisseur": {"noms": ["Masse de chantier", "Masse d'acier", "Marteau-pilon", "Brise-montagne", "Main du bâtisseur"], "degats": 37.0, "portee": 2.8, "duree": 0.64, "genre": "masse", "art": "titan"},
	"combattant": {"noms": ["Épée d'écuyer", "Épée longue", "Espadon runique", "Lame des rois", "Lame de l'aube"], "degats": 24.0, "portee": 2.6, "duree": 0.42, "genre": "lame", "art": "tourbillon"},
	"pilote": {"noms": ["Pistolet de détresse", "Lance-fusées", "Lance-roquettes", "Batterie orbitale", "Colère du ciel"], "degats": 34.0, "portee": 46.0, "duree": 0.72, "genre": "obus", "art": "titan"},
	"medecin": {"noms": ["Scalpel", "Grand scalpel", "Faux du soigneur", "Faux de miséricorde", "Faux de la dernière heure"], "degats": 21.5, "portee": 2.4, "duree": 0.31, "genre": "lame", "art": "tourbillon"},
	"hors_la_loi": {"noms": ["Revolvers rouillés", "Revolvers jumeaux", "Revolvers à trombe", "Faucheurs", "Dernier mot"], "degats": 25.0, "portee": 42.0, "duree": 0.36, "genre": "tir", "art": "salve"},
	"policier": {"noms": ["Matraque", "Matraque électrique", "Bâton de justice", "Masse de la loi", "Verdict"], "degats": 21.0, "portee": 2.4, "duree": 0.4, "genre": "masse", "art": "percee"},
	"entrepreneur": {"noms": ["Canne à pommeau", "Canne-épée", "Canne d'or", "Sceptre du marché", "Main de Midas"], "degats": 20.0, "portee": 2.6, "duree": 0.36, "genre": "lame", "art": "percee"},
	"survivaliste": {"noms": ["Arc de fortune", "Arc long", "Arc à poulies", "Arc du chasseur de rêves", "Arc des mille nuits"], "degats": 31.0, "portee": 50.0, "duree": 0.58, "genre": "arc", "art": "salve"},
	"artiste": {"noms": ["Gros pinceau", "Pinceau de maître", "Brosse arc-en-ciel", "Plume des mondes", "Pinceau de la Création"], "degats": 19.0, "portee": 3.0, "duree": 0.4, "genre": "lame", "art": "vague"},
	"athlete": {"noms": ["Gants de boxe", "Gantelets d'acier", "Gantelets de titan", "Poings du tonnerre", "Gantelets divins"], "degats": 16.0, "portee": 2.0, "duree": 0.27, "genre": "poings", "art": "salve"},
	"samourai": {"noms": ["Sabre de bois", "Katana d'acier", "Katana noir", "Lame du crépuscule", "Tranche-monde"], "degats": 22.0, "portee": 2.9, "duree": 0.35, "genre": "lame", "art": "croissant"},
	"furry": {"noms": ["Griffes de rue", "Griffes d’acier", "Serres de lynx", "Griffes lunaires", "Griffes de l’éclipse"], "degats": 15.0, "portee": 2.15, "duree": 0.25, "genre": "poings", "art": "percee"},
	"conducteur": {"noms": ["Clé de rail", "Lanterne de garde", "Bâton de signal", "Sifflet d'acier", "Aiguilleur du destin"], "degats": 26.0, "portee": 2.7, "duree": 0.44, "genre": "masse", "art": "percee"},
	"floriste": {"noms": ["Mini-Frigo", "Glacière fleurie", "Frigo de jardin", "Congélateur printanier", "Grand Frigo des Alpes"], "degats": 34.0, "portee": 3.1, "duree": 0.68, "genre": "masse", "art": "seisme"},
}
## maîtrise demandée pour chaque forme, et ce qu'elle multiplie
const FORMES := [1, 3, 5, 7, 10]
const FORCE_FORME := [1.0, 1.08, 1.18, 1.3, 1.45]

const COEURS := {
	"acier": {"nom": "Acier", "element": "", "couleur": Color(0.82, 0.86, 0.95), "desc": "Aucun élément, mais 20 % de dégâts en plus.", "suite": ""},
	"braise": {"nom": "Braise", "element": "feu", "couleur": Color(1.0, 0.45, 0.1), "desc": "Le coup fort embrase et explose.", "suite": "de braise"},
	"givre": {"nom": "Givre", "element": "glace", "couleur": Color(0.62, 0.88, 1.0), "desc": "Le coup fort gèle.", "suite": "de givre"},
	"dynamo": {"nom": "Dynamo", "element": "foudre", "couleur": Color(0.35, 0.85, 1.0), "desc": "Des arcs sautent d'ennemi en ennemi.", "suite": "de foudre"},
	"turbine": {"nom": "Turbine", "element": "vent", "couleur": Color(0.55, 1.0, 0.7), "desc": "Un souffle qui repousse tout.", "suite": "des vents"},
	"basalte": {"nom": "Basalte", "element": "terre", "couleur": Color(0.78, 0.58, 0.32), "desc": "Lourd : il étourdit.", "suite": "de basalte"},
	"prisme": {"nom": "Prisme", "element": "lumiere", "couleur": Color(1.0, 0.88, 0.5), "desc": "Des colonnes de lumière.", "suite": "de lumière"},
	"pesanteur": {"nom": "Pesanteur", "element": "vide", "couleur": Color(0.58, 0.25, 1.0), "desc": "Le coup fort aspire tout.", "suite": "du vide"},
	"rubis": {"nom": "Rubis", "element": "sang", "couleur": Color(1.0, 0.1, 0.16), "desc": "Le coup fort te rend de la vie.", "suite": "de sang"},
	"soleil": {"nom": "Soleil", "element": "lumiere", "couleur": Color(1.0, 0.78, 0.25), "desc": "La lumière, et 20 % de dégâts en plus.", "suite": "du dernier jour", "secret": true},
	# les cœurs rares : ils viennent avec les armes trouvées (RELIQUES)
	"venin": {"nom": "Venin", "element": "", "couleur": Color(0.5, 0.95, 0.2), "desc": "Le coup fort empoisonne : la blessure continue toute seule.", "suite": "empoisonné", "secret": true},
	"savon": {"nom": "Savon", "element": "", "couleur": Color(0.55, 0.95, 0.92), "desc": "Le coup fort enferme dans une bulle qui monte.", "suite": "à bulles", "secret": true},
	"fete": {"nom": "Fête", "element": "", "couleur": Color(1.0, 0.35, 0.75), "desc": "Ceux que touche le coup fort se mettent à danser.", "suite": "de fête", "secret": true},
	"magnetite": {"nom": "Magnétite", "element": "", "couleur": Color(0.75, 0.3, 0.35), "desc": "Le coup fort rassemble tout le monde au même endroit.", "suite": "aimanté", "secret": true},
	"echo": {"nom": "Écho", "element": "", "couleur": Color(0.7, 0.75, 1.0), "desc": "Le coup fort retentit une deuxième fois, tout seul.", "suite": "à écho", "secret": true},
	"sagesse": {"nom": "Sagesse", "element": "", "couleur": Color(1.0, 0.85, 0.35), "desc": "Chaque coup fort qui porte rapporte un peu d'expérience.", "suite": "du vieux sage", "secret": true},
}
const ARTS := {
	"croissant": {"nom": "Lame d'air", "desc": "Tranche l'air : des croissants filent et traversent tout.", "force": 3.2, "repos": 5.0},
	"tourbillon": {"nom": "Tourbillon", "desc": "Tu tournes sur toi-même, tout ce qui est près est haché.", "force": 3.6, "repos": 6.5},
	"salve": {"nom": "Salve", "desc": "Une pluie de coups ou de tirs sur la même cible.", "force": 4.2, "repos": 6.0},
	"percee": {"nom": "Percée", "desc": "Tu traverses les ennemis d'un trait, intouchable.", "force": 3.2, "repos": 5.5},
	"seisme": {"nom": "Séisme", "desc": "Le sol éclate devant toi et étourdit.", "force": 3.4, "repos": 7.5},
	"titan": {"nom": "Titan", "desc": "Une arme géante tombe du ciel là où tu vises.", "force": 5.4, "repos": 11.0},
	"vague": {"nom": "Grande vague", "desc": "Une déferlante immense, à la couleur du noyau, balaie tout devant.", "force": 4.4, "repos": 9.0},
	# les techniques rares : elles viennent avec les armes trouvées
	"boomerang": {"nom": "Boomerang", "desc": "Tu lances ton arme. Elle fauche tout à l'aller, et encore au retour.", "force": 3.8, "repos": 5.5, "secret": true},
	"harpon": {"nom": "Harpon", "desc": "Des chaînes attrapent les ennemis devant toi et les ramènent à tes pieds.", "force": 3.0, "repos": 6.5, "secret": true},
	"ombres": {"nom": "Ombres", "desc": "Des copies de ton arme apparaissent autour de la cible et frappent seules.", "force": 4.6, "repos": 8.0, "secret": true},
	"averse": {"nom": "Averse", "desc": "Une averse de lames se plante dans le sol, là où tu vises.", "force": 4.8, "repos": 9.0, "secret": true},
	"vortex": {"nom": "Vortex", "desc": "L'arme tourne en l'air, aspire tout, puis éclate.", "force": 4.2, "repos": 9.5, "secret": true},
	"ricochet": {"nom": "Ricochet", "desc": "Un éclat saute d'ennemi en ennemi, sept fois.", "force": 3.9, "repos": 6.0, "secret": true},
	"cage": {"nom": "Cage", "desc": "Des barreaux sortent du sol et enferment tout ce qui s'y trouve.", "force": 3.4, "repos": 10.0, "secret": true},
	"plongeon": {"nom": "Plongeon", "desc": "Tu bondis au ciel et tu retombes sur la cible comme une enclume.", "force": 4.4, "repos": 8.0, "secret": true},
}
const PIECES := {
	"tranchant": {"nom": "Tranchant", "desc": "Dégâts +14 %."},
	"allonge": {"nom": "Allonge", "desc": "Portée et taille des techniques +15 %."},
	"ressort": {"nom": "Ressort", "desc": "Coups 10 % plus rapides."},
	"condensateur": {"nom": "Condensateur", "desc": "Technique prête 14 % plus vite."},
	"viseur": {"nom": "Viseur", "desc": "+9 % de chances de coup critique (×2)."},
	"siphon": {"nom": "Siphon", "desc": "Rend en vie 2,5 % des dégâts."},
	"doublure": {"nom": "Doublure", "desc": "Technique : un croissant, un tour ou un coup de plus."},
	"contrepoids": {"nom": "Contrepoids", "desc": "Repousse plus fort et étourdit un peu."},
}

const CENTRE := Vector2i.ZERO
const MAX := 10
## niveau du héros auquel le scientifique sait poser la 9e et la 10e pièce ; parchemins demandés aux autres
const SAVANT := {9: 14, 10: 18}
const PARCHEMINS := {9: 1, 10: 3}

## Plans prêts à l'emploi. La technique « * » est celle de la famille.
const PLANS := [
	{"nom": "Lame affûtée", "coeur": "acier", "chemin": [[Vector2i(1, 0), "tranchant"], [Vector2i(-1, 0), "tranchant"]]},
	{"nom": "Mains vives", "coeur": "turbine", "chemin": [[Vector2i(1, 0), "ressort"], [Vector2i(-1, 0), "ressort"], [Vector2i(0, 1), "viseur"], [Vector2i(0, -1), "viseur"]]},
	{"nom": "Vampire", "coeur": "rubis", "chemin": [[Vector2i(1, 0), "siphon"], [Vector2i(-1, 0), "siphon"], [Vector2i(0, 1), "tranchant"], [Vector2i(0, -1), "tranchant"]]},
	{"nom": "Paratonnerre", "coeur": "dynamo", "chemin": [[Vector2i(1, 0), "condensateur"], [Vector2i(-1, 0), "condensateur"], [Vector2i(0, 1), "*"], [Vector2i(0, -1), "doublure"], [Vector2i(1, -1), "allonge"]]},
	{"nom": "Brise-tout", "coeur": "basalte", "chemin": [[Vector2i(1, 0), "contrepoids"], [Vector2i(-1, 0), "contrepoids"], [Vector2i(0, 1), "seisme"], [Vector2i(0, -1), "tranchant"], [Vector2i(1, -1), "allonge"], [Vector2i(-1, 1), "allonge"]]},
	{"nom": "Grande flamme", "coeur": "braise", "chemin": [[Vector2i(1, 0), "tranchant"], [Vector2i(-1, 0), "tranchant"], [Vector2i(0, -1), "vague"], [Vector2i(0, 1), "doublure"], [Vector2i(1, -1), "allonge"], [Vector2i(-1, 1), "allonge"], [Vector2i(0, -2), "condensateur"]]},
]
## Le chef-d'œuvre de chaque famille : dix cases, un nom, une aura
const LEGENDES := {
	"magicien": ["Racine du ciel", "prisme", "titan"],
	"scientifique": ["Zéro absolu", "givre", "vague"],
	"ingenieur": ["Cœur de machine", "dynamo", "seisme"],
	"batisseur": ["Pose la première pierre", "basalte", "titan"],
	"combattant": ["Serment du soleil", "prisme", "croissant"],
	"pilote": ["Chute libre", "braise", "titan"],
	"medecin": ["Encore un matin", "rubis", "tourbillon"],
	"hors_la_loi": ["Sans témoin", "pesanteur", "salve"],
	"policier": ["Dernière sommation", "dynamo", "percee"],
	"entrepreneur": ["Tout a un prix", "prisme", "salve"],
	"survivaliste": ["Première neige", "givre", "salve"],
	"artiste": ["Toile du monde", "turbine", "vague"],
	"athlete": ["Poings de l'orage", "dynamo", "salve"],
	"samourai": ["Dix mille soleils", "braise", "vague"],
	"furry": ["La treizième griffe", "rubis", "tourbillon"],
	"conducteur": ["Express de minuit", "prisme", "titan"],
	"floriste": ["Frigo d'Édelweiss", "prisme", "titan"],
}


static func type_de(id: String) -> String:
	return "coeur" if COEURS.has(id) else ("art" if ARTS.has(id) else ("piece" if PIECES.has(id) else ""))


static func _fiche(id: String) -> Dictionary:
	for t in [COEURS, ARTS, PIECES]:
		if t.has(id):
			return t[id]
	return {"nom": id, "desc": ""}


static func nom_de(id: String) -> String:
	return _fiche(id).nom


static func desc_de(id: String) -> String:
	return _fiche(id).desc


static func couleur_de(id: String) -> Color:
	return COEURS[id].couleur if COEURS.has(id) else (Color(1.0, 0.82, 0.4) if ARTS.has(id) else Color(0.75, 0.8, 0.95))


# ---------------------------------------------------------------- grille, noyau au centre

static func posable(g: Dictionary, c: Vector2i) -> bool:
	if g.is_empty():
		return c == CENTRE
	return not g.has(c) and g.size() < MAX and Runes.voisins(c).any(func(n: Vector2i) -> bool: return g.has(n))


## Après avoir retiré une pièce : ce qui ne touche plus le noyau tombe aussi
static func elaguer(g: Dictionary) -> void:
	if not g.has(CENTRE):
		g.clear()
		return
	var vus := {CENTRE: true}
	var file: Array[Vector2i] = [CENTRE]
	while not file.is_empty():
		for n in Runes.voisins(file.pop_front()):
			if g.has(n) and not vus.has(n):
				vus[n] = true
				file.append(n)
	for c in g.keys():
		if not vus.has(c):
			g.erase(c)


static func plans(famille: String) -> Array:
	var l := PLANS.duplicate()
	var x: Array = LEGENDES[famille]
	l.append({"nom": x[0], "legende": true, "coeur": x[1], "chemin": [[Vector2i(0, -1), x[2]], [Vector2i(0, 1), "doublure"], [Vector2i(1, 0), "tranchant"], [Vector2i(-1, 0), "tranchant"],
		[Vector2i(1, -1), "allonge"], [Vector2i(-1, 1), "allonge"], [Vector2i(0, -2), "condensateur"], [Vector2i(0, 2), "condensateur"], [Vector2i(2, 0), "viseur"]]})
	return l


static func grille_de(plan: Dictionary, famille: String) -> Dictionary:
	var g := {CENTRE: plan.coeur}
	for p in plan.chemin:
		g[p[0]] = FAMILLES[famille].art if p[1] == "*" else p[1]
	return g


## Les armes que l'on trouve plantées dans le monde ou au fond des mines. Toutes les classes savent s'en servir : elles prennent la
## forme de leur famille. En trouver une donne aussi son cœur et sa technique à l'atelier. « ou » : là où elle attend.
const RELIQUES := [
	{"nom": "Crochet du passeur", "ou": "prairie", "coeur": "magnetite", "art": "harpon", "pieces": ["allonge", "allonge", "contrepoids"], "desc": "Un passeur ramenait les gens d'une rive à l'autre. Certains ne voulaient pas venir."},
	{"nom": "Bois-qui-revient", "ou": "foret", "coeur": "turbine", "art": "boomerang", "pieces": ["ressort", "ressort", "doublure"], "desc": "On l'a jetée cent fois au fond des bois. Cent fois, elle est rentrée."},
	{"nom": "Baiser du marais", "ou": "marais", "coeur": "venin", "art": "ricochet", "pieces": ["viseur", "viseur", "siphon", "siphon"], "desc": "Ne la touche pas du mauvais côté. Il n'y a pas de bon côté."},
	{"nom": "Dard du soleil bas", "ou": "desert", "coeur": "braise", "art": "averse", "pieces": ["tranchant", "tranchant", "doublure", "allonge"], "desc": "À midi, dans le désert, il pleut des lames. Personne n'y est retourné pour vérifier."},
	{"nom": "Dernier flocon", "ou": "toundra", "coeur": "givre", "art": "cage", "pieces": ["allonge", "allonge", "condensateur", "condensateur"], "desc": "Le premier hiver l'a oubliée en partant."},
	{"nom": "Enclume du ciel", "ou": "montagne", "coeur": "basalte", "art": "plongeon", "pieces": ["contrepoids", "contrepoids", "tranchant", "tranchant"], "desc": "Elle est tombée de très haut. Elle a aimé ça."},
	{"nom": "Farandole", "ou": "enchantee", "coeur": "fete", "art": "tourbillon", "pieces": ["ressort", "ressort", "allonge", "allonge"], "desc": "Les champignons dansaient déjà quand tu es arrivé."},
	{"nom": "Vieille maîtresse", "ou": "village", "coeur": "sagesse", "art": "salve", "pieces": ["viseur", "viseur"], "desc": "Elle a appris à lire à la moitié du village. À coups de règle."},
	{"nom": "Le cuivre qui chante", "ou": "mine0", "coeur": "echo", "art": "ricochet", "pieces": ["condensateur", "condensateur", "viseur", "viseur"], "desc": "Les mineurs l'entendaient avant de la voir."},
	{"nom": "Bulle de savon", "ou": "mine1", "coeur": "savon", "art": "vortex", "pieces": ["allonge", "allonge", "doublure", "condensateur"], "desc": "Une idée stupide. Elle marche très bien."},
	{"nom": "Mâchoire du fond", "ou": "mine2", "coeur": "rubis", "art": "ombres", "pieces": ["siphon", "siphon", "tranchant", "tranchant", "doublure"], "desc": "Le Rongeur l'avait avalée. Elle avait faim aussi."},
	{"nom": "Pesante", "ou": "mine3", "coeur": "pesanteur", "art": "vortex", "pieces": ["contrepoids", "contrepoids", "allonge", "allonge", "tranchant", "tranchant"], "desc": "Il a fallu douze mineurs pour la descendre. Aucun n'a voulu la remonter."},
	{"nom": "Néon", "ou": "ville0", "coeur": "dynamo", "art": "ombres", "pieces": ["ressort", "ressort", "viseur", "viseur"], "desc": "OUVERT TOUTE LA NUIT."},
	{"nom": "Coupe-circuit", "ou": "ville1", "coeur": "echo", "art": "boomerang", "pieces": ["tranchant", "tranchant", "condensateur", "condensateur"], "desc": "Un quartier entier s'est éteint quand on l'a posée là."},
	{"nom": "Chute de tension", "ou": "ville2", "coeur": "magnetite", "art": "plongeon", "pieces": ["allonge", "allonge", "doublure", "contrepoids"], "desc": "Le monde du dessous tombe déjà. Autant viser."},
	{"nom": "Bal des machines", "ou": "ville3", "coeur": "fete", "art": "averse", "pieces": ["doublure", "doublure", "condensateur", "condensateur", "viseur"], "desc": "Même les robots savent danser. Il fallait demander gentiment."},
]
const _CASES := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(0, -2), Vector2i(0, 2)]


static func grille_relique(x: Dictionary) -> Dictionary:
	var g := {CENTRE: x.coeur, Vector2i(0, -1): x.art}
	for i in x.pieces.size():
		g[_CASES[i]] = x.pieces[i]
	return g


## La relique que forme cette grille, ou {}
static func relique_de(g: Dictionary) -> Dictionary:
	for x in RELIQUES:
		if x.pieces.size() + 2 == g.size() and g.get(CENTRE, "") == x.coeur and g.get(Vector2i(0, -1), "") == x.art and grille_relique(x) == g:
			return x
	return {}


## Trois armes de départ par classe : la simple, et deux idées pour commencer
static func depart(famille: String) -> Array:
	var a: String = FAMILLES[famille].art
	return [{CENTRE: "acier"}, {CENTRE: "braise", Vector2i(0, -1): "vague" if a != "vague" else "croissant"}, {CENTRE: "dynamo", Vector2i(0, -1): "percee" if a != "percee" else "tourbillon"}]


# ---------------------------------------------------------------- compilation

static func forme_de(maitrise: int) -> int:
	var f := 0
	while f < 4 and maitrise >= int(FORMES[f + 1]):
		f += 1
	return f


## Une arme prête à servir. « savant » : les pièces posées par un scientifique valent 25 % de plus.
static func compiler(famille: String, g: Dictionary, maitrise := 1, savant := false) -> Dictionary:
	var f: Dictionary = FAMILLES[famille]
	var coeur: String = g.get(CENTRE, "acier")
	var n := {}
	for id in PIECES:
		n[id] = 0
	var art: String = f.art
	for c in g:
		if n.has(g[c]):
			n[g[c]] += 1
	for c in g:                              # la technique la plus proche du noyau l'emporte
		if ARTS.has(g[c]) and (not ARTS.has(g.get(Vector2i(0, -1), "")) or c == Vector2i(0, -1)):
			art = g[c]
	var equilibre := 0
	for c: Vector2i in g:
		if c != CENTRE and (c.x > 0 or (c.x == 0 and c.y > 0)) and PIECES.has(g[c]) and g.get(-c, "") == g[c]:
			equilibre += 1
	var k := 1.25 if savant else 1.0
	var forme := forme_de(maitrise)
	var rang := clampi(g.size(), 1, MAX)
	var nom: String = f.noms[forme]
	if COEURS[coeur].suite != "":
		nom += " " + COEURS[coeur].suite
	var legende := false
	for p in plans(famille):
		var gp := grille_de(p, famille)
		if gp.size() == g.size() and gp.keys().all(func(c: Vector2i) -> bool: return g.get(c, "") == gp[c]):
			nom = p.nom if p.has("legende") else "%s « %s »" % [f.noms[forme], p.nom]
			legende = p.has("legende")
	var rel := relique_de(g)
	if not rel.is_empty():
		nom = rel.nom
	return {
		"famille": famille, "nom": nom, "relique": rel.get("nom", ""), "forme": forme, "genre": f.genre, "coeur": coeur, "element": COEURS[coeur].element, "couleur": COEURS[coeur].couleur,
		"art": art, "rang": rang, "legende": legende, "equilibre": equilibre, "pieces": n, "maitrise": maitrise,
		"degats": float(f.degats) * float(FORCE_FORME[forme]) * (1.2 if coeur in ["acier", "soleil"] else (1.1 if COEURS[coeur].has("secret") else 1.0)) * (1.0 + 0.14 * k * n.tranchant) * (1.0 + 0.06 * equilibre) * (1.12 if legende else 1.0),
		"portee": float(f.portee) * (1.0 + (0.15 if f.genre in ["lame", "masse", "poings"] else 0.0) * k * n.allonge),
		"zone": 1.0 + 0.15 * k * n.allonge + (0.25 if legende else 0.0),
		"duree": float(f.duree) * pow(0.9, k * n.ressort),
		"critique": 0.09 * k * n.viseur,
		"siphon": 0.025 * k * n.siphon,
		"poids": 1.0 + 0.4 * k * n.contrepoids,
		"nombre": int(n.doublure) + (1 if legende else 0),
		"force_art": float(ARTS[art].force) * (1.0 + 0.05 * (rang - 1)),
		"repos": float(ARTS[art].repos) * pow(0.86, k * n.condensateur),
	}


## Ce qu'il manque pour s'en servir (vide : rien)
static func manque(rang: int, niveau_heros: int, savant: bool, parchemins: int) -> String:
	if rang <= 8:
		var v := int(Maitrise.NIVEAU_RANG[rang])
		return "héros niveau %d (%d)" % [v, niveau_heros] if niveau_heros < v else ""
	if savant and niveau_heros >= int(SAVANT[rang]):
		return ""
	if parchemins >= int(PARCHEMINS[rang]):
		return ""
	if savant:
		return "héros niveau %d (%d), ou %d parchemin%s" % [SAVANT[rang], niveau_heros, PARCHEMINS[rang], "s" if rang == 10 else ""]
	return "un scientifique, ou %d parchemin%s (%d)" % [PARCHEMINS[rang], "s" if rang == 10 else "", parchemins]


# ---------------------------------------------------------------- sauvegarde

static func en_liste(g: Dictionary) -> Array:
	return g.keys().map(func(c: Vector2i) -> Array: return [c.x, c.y, g[c]])


static func de_liste(l: Array) -> Dictionary:
	var g := {}
	for x in l:
		if type_de(String(x[2])) != "":
			g[Vector2i(int(x[0]), int(x[1]))] = String(x[2])
	if type_de(String(g.get(CENTRE, ""))) != "coeur":
		return {CENTRE: "acier"}
	return g


# ---------------------------------------------------------------- petits dessins des pièces

static func icone(ci: CanvasItem, id: String, c: Vector2, r: float, a := 1.0) -> void:
	var col := Color(couleur_de(id), a)
	var e := maxf(r * 0.16, 1.5)
	var P := func(l: Array) -> PackedVector2Array:
		var o := PackedVector2Array()
		for i in range(0, l.size(), 2):
			o.append(c + Vector2(l[i], l[i + 1]) * r)
		return o
	if COEURS.has(id):
		var h := PackedVector2Array()
		for i in 6:
			h.append(c + Vector2.from_angle(PI / 6.0 + i * PI / 3.0) * r * 0.95)
		ci.draw_colored_polygon(h, Color(col, 0.28 * a))
		h.append(h[0])
		ci.draw_polyline(h, col, e, true)
		if COEURS[id].element != "":
			Runes.icone(ci, COEURS[id].element, c, r * 0.62, a)
		else:
			match id:
				"venin":
					ci.draw_circle(c + Vector2(0, 0.14) * r, r * 0.34, col)
					ci.draw_colored_polygon(P.call([-0.3, 0.02, 0.0, -0.58, 0.3, 0.02]), col)
				"savon":
					ci.draw_arc(c + Vector2(-0.1, 0.08) * r, r * 0.38, 0, TAU, 20, col, e, true)
					ci.draw_arc(c + Vector2(0.36, -0.36) * r, r * 0.17, 0, TAU, 14, col, e * 0.8, true)
				"fete":
					ci.draw_circle(c + Vector2(-0.24, 0.32) * r, r * 0.2, col)
					ci.draw_circle(c + Vector2(0.3, 0.2) * r, r * 0.2, col)
					ci.draw_polyline(P.call([-0.08, 0.32, -0.08, -0.42, 0.46, -0.54, 0.46, 0.2]), col, e, true)
				"magnetite":
					ci.draw_arc(c + Vector2(0, -0.08) * r, r * 0.34, PI, TAU, 14, col, e * 1.8, true)
					for s in [-0.34, 0.34]:
						ci.draw_line(c + Vector2(s, -0.1) * r, c + Vector2(s, 0.42) * r, col, e * 1.8)
				"echo":
					for k in 3:
						ci.draw_arc(c + Vector2(-0.4, 0) * r, r * (0.2 + 0.26 * k), -0.9, 0.9, 12, col, e, true)
				"sagesse":
					ci.draw_colored_polygon(P.call([-0.5, -0.3, 0.0, -0.16, 0.5, -0.3, 0.5, 0.3, 0.0, 0.44, -0.5, 0.3]), col)
				_:
					ci.draw_colored_polygon(P.call([-0.4, 0.3, -0.25, -0.3, 0.25, -0.3, 0.4, 0.3]), col)
		return
	match id:
		"croissant":
			ci.draw_colored_polygon(P.call([-0.3, -0.9, 0.45, -0.55, 0.75, 0.0, 0.45, 0.55, -0.3, 0.9, 0.2, 0.4, 0.32, 0.0, 0.2, -0.4]), col)
			ci.draw_line(c + Vector2(-0.8, -0.3) * r, c + Vector2(-0.2, -0.3) * r, col, e)
			ci.draw_line(c + Vector2(-0.9, 0.25) * r, c + Vector2(-0.1, 0.25) * r, col, e)
		"tourbillon":
			for k in 3:
				ci.draw_arc(c, r * (0.32 + 0.27 * k), k * 1.6, k * 1.6 + 4.4, 20, col, e, true)
		"salve":
			for k in 3:
				ci.draw_colored_polygon(P.call([-0.8, -0.62 + k * 0.5, 0.35, -0.62 + k * 0.5, 0.35, -0.8 + k * 0.5, 0.85, -0.5 + k * 0.5, 0.35, -0.2 + k * 0.5, 0.35, -0.38 + k * 0.5, -0.8, -0.38 + k * 0.5]), Color(col, a * (0.5 + 0.25 * k)))
		"percee":
			ci.draw_colored_polygon(P.call([-0.9, 0.18, 0.2, 0.18, 0.2, 0.55, 0.95, 0.0, 0.2, -0.55, 0.2, -0.18, -0.9, -0.18]), col)
			ci.draw_line(c + Vector2(-0.3, -0.85) * r, c + Vector2(-0.3, 0.85) * r, col, e)
		"seisme":
			ci.draw_polyline(P.call([-0.95, 0.5, -0.55, -0.1, -0.3, 0.45, 0.05, -0.75, 0.35, 0.4, 0.6, -0.2, 0.95, 0.5]), col, e * 1.4, true)
			ci.draw_line(c + Vector2(-0.95, 0.75) * r, c + Vector2(0.95, 0.75) * r, col, e)
		"titan":
			ci.draw_colored_polygon(P.call([-0.22, -0.95, 0.22, -0.95, 0.22, 0.2, 0.0, 0.7, -0.22, 0.2]), col)
			ci.draw_line(c + Vector2(-0.5, -0.5) * r, c + Vector2(0.5, -0.5) * r, col, e)
			ci.draw_arc(c + Vector2(0, 0.75) * r, r * 0.6, PI, TAU, 12, col, e, true)
		"vague":
			for k in 3:
				ci.draw_arc(c + Vector2(-0.55 + k * 0.55, 0.25) * r, r * (0.3 + 0.12 * k), PI * 0.95, TAU * 0.98, 12, col, e, true)
			ci.draw_line(c + Vector2(-0.95, 0.6) * r, c + Vector2(0.95, 0.6) * r, col, e)
		"boomerang":
			ci.draw_colored_polygon(P.call([-0.75, 0.6, 0.0, -0.8, 0.75, 0.6, 0.45, 0.62, 0.0, -0.2, -0.45, 0.62]), col)
		"harpon":
			ci.draw_line(c + Vector2(-0.8, 0.8) * r, c + Vector2(0.4, -0.4) * r, col, e)
			ci.draw_colored_polygon(P.call([0.9, -0.9, 0.1, -0.6, 0.42, -0.42, 0.6, -0.1]), col)
		"ombres":
			for k in 3:
				ci.draw_line(c + Vector2(-0.6 + k * 0.5, 0.75) * r, c + Vector2(-0.2 + k * 0.5, -0.75) * r, Color(col, a * (0.35 + 0.32 * k)), e * 1.5)
		"averse":
			for k in 5:
				var x := -0.7 + k * 0.35
				ci.draw_colored_polygon(P.call([x - 0.09, -0.8 + (k % 2) * 0.35, x + 0.09, -0.8 + (k % 2) * 0.35, x, 0.4 + (k % 2) * 0.35]), col)
		"vortex":
			var sp := PackedVector2Array()
			for k in 40:
				sp.append(c + Vector2.from_angle(k * 0.36) * r * (0.08 + 0.021 * k))
			ci.draw_polyline(sp, col, e, true)
		"ricochet":
			ci.draw_polyline(P.call([-0.9, 0.6, -0.4, -0.5, 0.05, 0.5, 0.45, -0.4, 0.85, 0.35]), col, e * 1.2, true)
			for q in [Vector2(-0.4, -0.5), Vector2(0.05, 0.5), Vector2(0.45, -0.4)]:
				ci.draw_circle(c + q * r, r * 0.14, col)
		"cage":
			for k in 4:
				ci.draw_line(c + Vector2(-0.6 + k * 0.4, -0.6) * r, c + Vector2(-0.6 + k * 0.4, 0.75) * r, col, e)
			ci.draw_arc(c + Vector2(0, -0.45) * r, r * 0.62, PI, TAU, 14, col, e, true)
			ci.draw_line(c + Vector2(-0.8, 0.75) * r, c + Vector2(0.8, 0.75) * r, col, e)
		"plongeon":
			ci.draw_colored_polygon(P.call([-0.25, -0.9, 0.25, -0.9, 0.25, 0.0, 0.6, 0.0, 0.0, 0.62, -0.6, 0.0, -0.25, 0.0]), col)
			ci.draw_line(c + Vector2(-0.85, 0.82) * r, c + Vector2(0.85, 0.82) * r, col, e)
		"tranchant":
			ci.draw_colored_polygon(P.call([-0.75, 0.75, -0.5, 0.35, 0.7, -0.85, 0.85, -0.7, -0.35, 0.5]), col)
		"allonge":
			ci.draw_line(c + Vector2(-0.65, 0.65) * r, c + Vector2(0.65, -0.65) * r, col, e)
			ci.draw_colored_polygon(P.call([0.9, -0.9, 0.25, -0.75, 0.75, -0.25]), col)
			ci.draw_colored_polygon(P.call([-0.9, 0.9, -0.25, 0.75, -0.75, 0.25]), col)
		"ressort":
			ci.draw_polyline(P.call([-0.5, 0.85, 0.5, 0.6, -0.5, 0.25, 0.5, -0.05, -0.5, -0.35, 0.5, -0.65, -0.1, -0.9]), col, e, true)
		"condensateur":
			for s in [-1.0, 1.0]:
				ci.draw_line(c + Vector2(s * 0.18, -0.6) * r, c + Vector2(s * 0.18, 0.6) * r, col, e * 1.3)
				ci.draw_line(c + Vector2(s * 0.18, 0) * r, c + Vector2(s * 0.9, 0) * r, col, e)
		"viseur":
			ci.draw_arc(c, r * 0.6, 0, TAU, 24, col, e, true)
			for k in 4:
				var d := Vector2.from_angle(k * PI * 0.5)
				ci.draw_line(c + d * r * 0.35, c + d * r * 0.95, col, e)
		"siphon":
			ci.draw_circle(c + Vector2(0, 0.25) * r, r * 0.5, col)
			ci.draw_colored_polygon(P.call([-0.45, 0.05, 0.0, -0.9, 0.45, 0.05]), col)
		"doublure":
			ci.draw_rect(Rect2(c + Vector2(-0.75, -0.75) * r, Vector2(1.0, 1.0) * r), Color(col, 0.5 * a))
			ci.draw_rect(Rect2(c + Vector2(-0.25, -0.25) * r, Vector2(1.0, 1.0) * r), col)
		"contrepoids":
			ci.draw_colored_polygon(P.call([-0.45, -0.3, 0.45, -0.3, 0.75, 0.75, -0.75, 0.75]), col)
			ci.draw_arc(c + Vector2(0, -0.5) * r, r * 0.25, 0, TAU, 14, col, e, true)
