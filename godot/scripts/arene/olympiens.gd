class_name Olympiens
extends RefCounted
## Les combattants de l'Olympia (chapitre 2). Le dixième est Monsieur Soleil, déjà battu ; les neuf autres attendent en haut de leur
## escalier. tenue : classe dont ils ont le corps ; corps : couleur ; marque : ce qu'ils portent ; os : partie du corps grossie ;
## coups : enchaînements (BossOlympien) ; avant, apres : ce qu'ils disent.

const FICHES := {
	"olympe_9": {"nom": "Vive", "titre": "9e : elle est arrivée avant toi", "niveau": 36, "geant": 1.5, "pv": 9000.0, "vitesse": 15.0, "couleur": Color(0.35, 0.95, 1.0),
		"tenue": "athlete", "corps": Color(0.75, 0.9, 1.0), "marque": "ailes", "os": {}, "coups": [["relais"], ["triple", "fente"], ["derriere", "fente"]],
		"avant": "« Soleil t'envoie ? Il est lent, Soleil. Une journée entière pour traverser le ciel. »", "apres": "« Je n'avais jamais entendu quelqu'un respirer derrière moi. C'est bien. Ça tient compagnie. »",
		"conseil": "Elle traverse l'arène d'un trait, plusieurs fois de suite. Fais un pas de côté à chaque ligne, et frappe après la dernière."},
	"olympe_8": {"nom": "Brisemont", "titre": "8e : on ne l'a jamais fait reculer", "niveau": 38, "geant": 2.7, "pv": 11000.0, "vitesse": 8.0, "couleur": Color(1.0, 0.55, 0.25),
		"tenue": "combattant", "corps": Color(0.72, 0.5, 0.36), "marque": "cornes", "os": {"bras_d": 1.5, "bras_g": 1.5}, "coups": [["rouleau"], ["saut", "saut"], ["triple", "rouleau"]],
		"avant": "« J'ai soulevé une montagne, une fois. Elle avait l'air triste, après. Je l'ai reposée. »", "apres": "« Alors c'est ça, tomber. On voit mieux le ciel. »",
		"conseil": "Chaque choc fait une vague au sol : saute par-dessus, l'une après l'autre, sans te presser."},
	"olympe_7": {"nom": "Mire", "titre": "7e : elle ne rate pas, elle attend", "niveau": 40, "geant": 1.6, "pv": 11500.0, "vitesse": 11.0, "couleur": Color(0.6, 1.0, 0.45),
		"tenue": "survivaliste", "corps": Color(0.3, 0.5, 0.32), "marque": "oeil", "os": {}, "coups": [["volee"], ["lames", "volee"], ["derriere", "lames"]],
		"avant": "« Je t'ai vu partir de chez toi ce matin. Tu as failli oublier quelque chose. »", "apres": "« Tu as bougé. Personne ne bouge, d'habitude. »",
		"conseil": "Ses tirs passent tous par l'endroit où tu es. Bouge tôt et peu, au lieu de courir au hasard."},
	"olympe_6": {"nom": "Le Veilleur aux cent yeux", "titre": "6e : il a tout vu, sauf la fin", "niveau": 42, "geant": 3.0, "pv": 13000.0, "vitesse": 7.0, "couleur": Color(0.85, 0.4, 1.0),
		"tenue": "medecin", "corps": Color(0.3, 0.2, 0.42), "marque": "yeux", "os": {"tete": 1.7}, "coups": [["regard"], ["pluie"], ["regard", "couronne"]],
		"avant": "« Cent yeux. Quand quatre-vingt-dix-neuf se ferment, il en reste un. C'est toujours le même. »", "apres": "« … Tous à la fois. Oh. C'est noir, et c'est doux. »",
		"conseil": "Ses regards tournent autour de lui. Reste près de son corps, ou tourne dans le même sens."},
	"olympe_5": {"nom": "Filante", "titre": "5e : la funambule sans fil", "niveau": 44, "geant": 1.5, "pv": 13000.0, "vitesse": 14.0, "couleur": Color(1.0, 0.4, 0.7),
		"tenue": "artiste", "corps": Color(0.95, 0.85, 0.95), "marque": "rubans", "os": {}, "coups": [["damier"], ["derriere", "derriere"], ["damier", "relais"]],
		"avant": "« Regarde en bas. Non ? Dommage. C'est tout le plaisir. »", "apres": "« Je suis tombée ! Tu as vu ? Pour de vrai ! »",
		"conseil": "Ses fils tendent des lignes dans un sens, puis dans l'autre. Tiens-toi entre deux, et regarde l'autre sens arriver."},
	"olympe_4": {"nom": "Enclume", "titre": "4e : elle a forgé l'escalier", "niveau": 47, "geant": 2.4, "pv": 16000.0, "vitesse": 8.5, "couleur": Color(1.0, 0.75, 0.2),
		"tenue": "batisseur", "corps": Color(0.3, 0.29, 0.34), "marque": "epaules", "os": {"main_d": 2.2, "main_g": 2.2}, "coups": [["enclumes"], ["saut", "enclumes"], ["triple", "rouleau"]],
		"avant": "« Chaque marche, c'est moi. Tu as essuyé tes pieds ? »", "apres": "« Il y avait un défaut dans mon armure. Je le savais. J'attendais que quelqu'un le trouve. »",
		"conseil": "Ses masses roulent droit devant : glisse-toi entre elles, puis va la voir de près."},
	"olympe_3": {"nom": "Marée", "titre": "3e : elle revient toujours", "niveau": 50, "geant": 2.0, "pv": 17500.0, "vitesse": 11.0, "couleur": Color(0.25, 0.6, 1.0),
		"tenue": "magicien", "corps": Color(0.16, 0.34, 0.6), "marque": "vagues", "os": {}, "coups": [["maree"], ["maree", "pluie"], ["lames", "maree"]],
		"avant": "« J'ai perdu, une fois. Je suis revenue six heures plus tard. »", "apres": "« Je me retire. Pour ce soir. »",
		"conseil": "L'eau part d'elle et s'étend anneau par anneau. Traverse un anneau dès qu'il est tombé."},
	"olympe_2": {"nom": "Presque", "titre": "2e : depuis toujours", "niveau": 54, "geant": 1.35, "pv": 18500.0, "vitesse": 15.0, "couleur": Color(0.85, 0.88, 0.95),
		"tenue": "", "corps": Color(0.55, 0.58, 0.66), "marque": "fendu", "os": {}, "coups": [["triple", "derriere"], ["relais", "volee"], ["fente", "damier"], ["lames", "jugement"]],
		"avant": "« Tu sais ce que ça fait, deuxième ? On connaît par cœur le dos de quelqu'un. »", "apres": "« Va. Et si tu gagnes, retourne-toi. Une fois. Pour voir. »",
		"conseil": "Il se bat comme toi, un peu mieux. Il enchaîne : garde ta parade pour le dernier coup, le plus lent."},
	"olympe_1": {"nom": "Zénith", "titre": "1er : il n'a jamais perdu", "niveau": 60, "geant": 2.2, "pv": 24000.0, "vitesse": 14.0, "couleur": Color(1.0, 0.88, 0.45),
		"tenue": "samourai", "corps": Color(0.98, 0.96, 0.9), "marque": "couronne", "os": {}, "coups": [["jugement"], ["relais", "rouleau"], ["maree", "volee"], ["damier", "derriere"], ["regard"], ["triple", "jugement"]],
		"avant": "« Dix mille victoires. Je ne me souviens d'aucune. Toi, au moins, essaie d'être difficile. »", "apres": "« … C'est donc ça, le lendemain. »",
		"conseil": "Quand il lève la main, toute l'arène va brûler, sauf un cercle doré : cours-y. Le reste, tu l'as déjà appris en montant."},
}


static func existe(id: String) -> bool:
	return FICHES.has(id)


## Une fiche complète, comme celles des autres boss
static func fiche(id: String) -> Dictionary:
	var f: Dictionary = (FICHES[id] as Dictionary).duplicate()
	f.merge({"lourd": 1.0, "degats": 28.0, "taille": [0.55, 2.0], "xp": 5000.0 + 150.0 * float(f.niveau), "decor": "", "attaques": {}})
	return f


static func rang(id: String) -> int:
	return int(id.get_slice("_", 1))
