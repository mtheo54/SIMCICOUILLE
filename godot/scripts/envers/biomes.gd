class_name Biomes
extends RefCounted
## Les quartiers de la ville renversée, dans l'ordre de la descente. Tout est là : le tracé de la route, les couleurs, le
## ciel, la hauteur du plafond et le décor. Ajouter un biome = ajouter un bloc.
##
## trace : [longueur, virage en degrés (+ : à gauche), pente, creux (0 plat, 1 demi-tube), vrille en degrés]
## sauts, elans, barres : distances comptées depuis l'entrée du biome
## tours : [modèle, poids, échelle mini, échelle maxi, enfoncement mini, enfoncement maxi dans le plafond]
## coeur : [distance, modèle, échelle, hauteur du modèle à placer au-dessus du bas de la spirale]
## a, b : les deux couleurs de lumière ; c : celle des accents
## poussiere : [couleur, taille, vitesse vers le haut, agitation, allongement, nombre]

const CITE := [["tour_a", 1.0, 0.72, 1.2, 20.0, 150.0], ["tour_b", 1.0, 0.72, 1.2, 20.0, 150.0], ["tour_c", 1.0, 0.72, 1.2, 20.0, 150.0],
	["tour_d", 1.0, 0.72, 1.2, 20.0, 150.0], ["tour_e", 1.0, 0.72, 1.2, 20.0, 150.0], ["tour_f", 1.0, 0.72, 1.2, 20.0, 150.0]]

const LISTE := [
	{"cle": "centre", "nom": "SAKASA", "sous": "LE CENTRE-VILLE", "a": Color(0.25, 0.88, 1.0), "b": Color(0.56, 0.2, 1.0), "c": Color(0.85, 0.35, 1.0),
		"trace": [[36, 0, 0.05, 0.0], [130, 0, 0.30, 0.0], [120, 62, 0.17, 0.0, 212], [84, 0, 0.24, 0.0, 148], [132, -100, 0.17, 0.0], [120, 38, 0.27, 0.0], [150, 0, 0.27, 0.0]],
		"sauts": [[712.0, 24.0]], "elans": [[66.0, 0.0], [250.0, 0.45], [668.0, 0.0]], "barres": [[150.0, 172.0, -0.3], [330.0, 356.0, 0.35], [560.0, 590.0, -0.35]],
		"brume": Color(0.13, 0.2, 0.5), "densite": 0.0011, "ambiante": Color(0.42, 0.42, 0.95), "soleil": Color(0.62, 0.66, 1.0),
		"ciel": Color(0.018, 0.04, 0.2), "nuages": Color(0.1, 0.02, 0.3), "lune": 0.34, "aurore": 0.0,
		"plafond": 170.0, "roche": Color(0.07, 0.05, 0.2), "rues": 1.0, "eau": 0.0, "teinte": Color(1, 1, 1),
		"tours": CITE, "arche": "arche", "bord": "", "pendant": "", "poussiere": [Color(0.5, 0.7, 1.0), 0.08, 0.5, 0.6, 1.0, 180]},
	{"cle": "foret", "nom": "LA FORÊT RENVERSÉE", "sous": "LES ARBRES POUSSENT VERS LE BAS", "a": Color(0.12, 1.0, 0.72), "b": Color(0.3, 0.3, 1.0), "c": Color(0.75, 0.4, 1.0),
		"trace": [[110, 48, 0.18, 0.0], [70, -10, 0.2, 0.0], [318, -400, 0.2, 0.0], [90, 20, 0.22, 0.0], [100, -25, 0.26, 0.3]],
		"sauts": [], "elans": [[133.0, 0.0], [530.0, -0.35], [600.0, 0.2]], "barres": [[28.0, 52.0, 0.0], [524.0, 548.0, 0.3]], "coeur": [228.0, "arbre_monde", 1.0, 242.0],
		"brume": Color(0.02, 0.24, 0.33), "densite": 0.0019, "ambiante": Color(0.3, 0.62, 0.8), "soleil": Color(0.5, 0.95, 0.95),
		"ciel": Color(0.006, 0.085, 0.14), "nuages": Color(0.02, 0.12, 0.22), "lune": 0.34, "aurore": 0.0,
		"plafond": 190.0, "roche": Color(0.02, 0.1, 0.13), "rues": 0.0, "eau": 0.0, "teinte": Color(0.5, 1.15, 0.9),
		"tours": [["arbre_a", 3.0, 0.75, 1.15, 0.0, 50.0], ["arbre_b", 3.0, 0.7, 1.1, 0.0, 40.0], ["champignon", 2.0, 0.6, 1.1, 0.0, 60.0], ["tour_f", 0.5, 0.7, 0.9, 60.0, 150.0], ["tour_d", 0.5, 0.7, 0.9, 60.0, 150.0]],
		"arche": "arche_racines", "bord": "bord_foret", "pendant": "liane", "poussiere": [Color(0.3, 1.0, 0.75), 0.176, 0.35, 1.2, 1.0, 660]},
	{"cle": "cristaux", "nom": "LES CRISTAUX", "sous": "LA GROTTE QUI CHANTE", "a": Color(1.0, 0.42, 0.95), "b": Color(0.35, 0.6, 1.0), "c": Color(0.75, 0.9, 1.0),
		"trace": [[230, 42, 0.2, 1.0], [120, -45, 0.22, 0.7], [90, 30, 0.2, 0.2], [130, 0, 0.27, 0.0]],
		"sauts": [], "elans": [[20.0, 0.0], [240.0, -0.3], [450.0, 0.0]], "barres": [[372.0, 396.0, -0.3], [470.0, 500.0, 0.3]],
		"brume": Color(0.3, 0.09, 0.5), "densite": 0.0022, "ambiante": Color(0.7, 0.42, 0.98), "soleil": Color(0.95, 0.7, 1.0),
		"ciel": Color(0.09, 0.02, 0.2), "nuages": Color(0.24, 0.03, 0.3), "lune": 0.36, "aurore": 0.0,
		"plafond": 95.0, "roche": Color(0.17, 0.05, 0.3), "rues": 0.0, "eau": 0.0, "teinte": Color(1.2, 0.7, 1.1),
		"tours": [["cristaux_a", 3.0, 0.7, 1.25, 0.0, 14.0], ["cristaux_b", 3.0, 0.7, 1.3, 0.0, 14.0]],
		"arche": "arche_cristal", "bord": "bord_cristal", "pendant": "pointe", "poussiere": [Color(1.0, 0.7, 1.0), 0.112, 0.15, 0.4, 1.0, 540]},
	{"cle": "port", "nom": "LE PORT DU PLAFOND", "sous": "LA MER EST AU-DESSUS DE TA TÊTE", "a": Color(0.1, 0.75, 1.0), "b": Color(0.2, 0.32, 1.0), "c": Color(1.0, 0.5, 0.55),
		"trace": [[90, 0, 0.24, 0.25, 180], [95, -60, 0.17, 0.0], [95, 62, 0.18, 0.0], [95, -60, 0.18, 0.0], [95, 58, 0.18, 0.0, -180], [120, 30, 0.22, 0.0]],
		"sauts": [], "elans": [[8.0, 0.0], [230.0, 0.0], [490.0, 0.0]], "barres": [[36.0, 62.0, 0.0], [240.0, 262.0, 0.3], [520.0, 550.0, -0.3]],
		"brume": Color(0.03, 0.22, 0.52), "densite": 0.0014, "ambiante": Color(0.36, 0.55, 1.0), "soleil": Color(0.6, 0.85, 1.0),
		"ciel": Color(0.008, 0.06, 0.22), "nuages": Color(0.02, 0.09, 0.34), "lune": 0.38, "aurore": 0.0,
		"plafond": 105.0, "roche": Color(0.01, 0.12, 0.36), "rues": 0.0, "eau": 1.0, "teinte": Color(0.6, 1.0, 1.2),
		"tours": [["cargo", 2.5, 0.75, 1.1, 0.0, 1.0], ["phare", 1.6, 0.8, 1.05, 0.0, 4.0], ["grue", 2.2, 0.8, 1.1, 0.0, 3.0], ["voilier", 2.5, 0.8, 1.4, 0.0, 0.5]],
		"arche": "arche_port", "bord": "bord_port", "pendant": "crochet", "poussiere": [Color(0.6, 0.85, 1.0), 0.056, 16.0, 0.3, 14.0, 960]},
	{"cle": "usine", "nom": "L'USINE", "sous": "ELLE NE S'ARRÊTE JAMAIS", "a": Color(1.0, 0.5, 0.14), "b": Color(0.42, 0.2, 1.0), "c": Color(1.0, 0.25, 0.2),
		"trace": [[170, 0, 0.32, 0.0], [120, -50, 0.18, 0.0], [100, 45, 0.2, 0.0], [130, -20, 0.22, 0.6], [90, 0, 0.26, 0.0]],
		"sauts": [[90.0, 27.0]], "elans": [[40.0, 0.0], [270.0, 0.3], [530.0, 0.0]], "barres": [[190.0, 220.0, -0.3], [560.0, 590.0, 0.3]],
		"brume": Color(0.4, 0.15, 0.17), "densite": 0.0021, "ambiante": Color(0.8, 0.45, 0.6), "soleil": Color(1.0, 0.72, 0.55),
		"ciel": Color(0.16, 0.035, 0.06), "nuages": Color(0.34, 0.09, 0.08), "lune": 0.4, "aurore": 0.0,
		"plafond": 150.0, "roche": Color(0.27, 0.12, 0.15), "rues": 0.35, "eau": 0.0, "teinte": Color(1.35, 0.75, 0.75),
		"tours": [["usine_a", 3.0, 0.75, 1.1, 0.0, 30.0], ["cheminee", 2.5, 0.75, 1.1, 0.0, 30.0], ["reservoir", 2.0, 0.8, 1.1, 0.0, 30.0], ["tour_d", 0.8, 0.7, 0.9, 60.0, 160.0]],
		"arche": "arche_usine", "bord": "bord_usine", "pendant": "crochet", "poussiere": [Color(1.0, 0.5, 0.15), 0.096, 2.4, 1.6, 1.6, 600]},
	{"cle": "lanternes", "nom": "LES LANTERNES", "sous": "LE VIEUX QUARTIER", "a": Color(1.0, 0.42, 0.42), "b": Color(0.6, 0.3, 1.0), "c": Color(1.0, 0.72, 0.4),
		"trace": [[120, 55, 0.18, 0.0], [110, -70, 0.19, 0.0], [240, 330, 0.2, 0.0], [100, -20, 0.24, 0.0]],
		"sauts": [], "elans": [[10.0, 0.0], [225.0, 0.0], [490.0, 0.0]], "barres": [[60.0, 84.0, -0.3], [500.0, 530.0, 0.3]], "coeur": [350.0, "pagode", 0.6, 194.0],
		"brume": Color(0.5, 0.14, 0.4), "densite": 0.0016, "ambiante": Color(0.85, 0.45, 0.8), "soleil": Color(1.0, 0.75, 0.82),
		"ciel": Color(0.17, 0.02, 0.15), "nuages": Color(0.36, 0.06, 0.24), "lune": 0.42, "aurore": 0.0,
		"plafond": 160.0, "roche": Color(0.33, 0.08, 0.28), "rues": 0.6, "eau": 0.0, "teinte": Color(1.35, 0.8, 0.95),
		"tours": [["pagode", 3.0, 0.7, 1.05, 0.0, 40.0], ["cerisier", 3.0, 0.7, 1.1, 0.0, 40.0], ["tour_f", 1.2, 0.7, 1.0, 40.0, 150.0]],
		"arche": "torii", "bord": "bord_lanterne", "pendant": "guirlande", "poussiere": [Color(1.0, 0.6, 0.85), 0.208, 0.5, 1.8, 0.6, 600]},
	{"cle": "froid", "nom": "LE GRAND FROID", "sous": "LA NEIGE TOMBE VERS LE PLAFOND", "a": Color(0.7, 0.93, 1.0), "b": Color(0.35, 0.45, 1.0), "c": Color(0.6, 1.0, 0.9),
		"trace": [[140, -60, 0.18, 0.0, -194], [120, 40, 0.2, 0.0, -166], [160, 0, 0.33, 0.0], [130, -35, 0.2, 1.0], [120, 30, 0.22, 0.0]],
		"sauts": [[345.0, 27.0]], "elans": [[60.0, 0.0], [294.0, 0.0], [430.0, 0.0], [570.0, 0.3]], "barres": [[590.0, 620.0, -0.3]],
		"brume": Color(0.36, 0.5, 0.92), "densite": 0.0027, "ambiante": Color(0.66, 0.76, 1.0), "soleil": Color(0.85, 0.93, 1.0),
		"ciel": Color(0.07, 0.13, 0.36), "nuages": Color(0.12, 0.2, 0.5), "lune": 0.44, "aurore": 1.0,
		"plafond": 130.0, "roche": Color(0.5, 0.62, 0.92), "rues": 0.0, "eau": 0.0, "teinte": Color(0.8, 1.05, 1.2),
		"tours": [["glacon_a", 3.0, 0.75, 1.2, 0.0, 20.0], ["glacon_b", 3.0, 0.75, 1.25, 0.0, 20.0], ["station_froid", 1.4, 0.8, 1.0, 0.0, 20.0]],
		"arche": "arche_glace", "bord": "bord_glace", "pendant": "stalactite", "poussiere": [Color(0.95, 0.98, 1.0), 0.144, 3.2, 1.3, 1.0, 1260]},
	{"cle": "ciel", "nom": "LE BORD DU CIEL", "sous": "PLUS RIEN EN DESSOUS", "a": Color(0.75, 0.75, 1.0), "b": Color(0.6, 0.25, 1.0), "c": Color(0.4, 0.9, 1.0),
		"trace": [[150, 40, 0.2, 0.0], [120, -40, 0.22, 0.3], [160, 0, 0.32, 0.0], [100, 10, 0.24, 0.0], [60, 0, 0.12, 0.0], [40, 0, 0.03, 0.0]],
		"sauts": [], "elans": [[160.0, 0.0], [330.0, 0.0]], "barres": [[60.0, 90.0, 0.3], [380.0, 410.0, -0.3]],
		"brume": Color(0.05, 0.035, 0.2), "densite": 0.0006, "ambiante": Color(0.5, 0.45, 0.92), "soleil": Color(0.85, 0.82, 1.0),
		"ciel": Color(0.012, 0.01, 0.07), "nuages": Color(0.09, 0.02, 0.24), "lune": 0.62, "aurore": 0.35,
		"plafond": 260.0, "roche": Color(0.05, 0.05, 0.13), "rues": 0.15, "eau": 0.0, "teinte": Color(0.85, 0.8, 1.2),
		"tours": [["asteroide", 3.0, 0.6, 1.3, -1.0, -1.0], ["station_orbite", 1.6, 0.7, 1.1, -1.0, -1.0], ["satellite", 2.0, 0.7, 1.2, -1.0, -1.0]],
		"arche": "arche_ciel", "bord": "bord_ciel", "pendant": "", "poussiere": [Color(0.8, 0.8, 1.0), 0.08, 0.1, 0.2, 1.0, 360]},
]


static func couleur(cle: String, i: int, j: int, u: float) -> Color:
	return (LISTE[i][cle] as Color).lerp(LISTE[j][cle], u)


static func nombre(cle: String, i: int, j: int, u: float) -> float:
	return lerpf(float(LISTE[i][cle]), float(LISTE[j][cle]), u)
