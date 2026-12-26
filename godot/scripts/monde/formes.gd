class_name Formes
extends RefCounted
## Un boss qui grandit : battu, il revient plus gros, bien plus rapide, bien plus dangereux, avec des attaques inédites à chaque forme
## (jusqu'à 5 formes I -> V pour tous les boss du monde). Une forme ne s'ouvre qu'après la précédente ; dans la galerie et en mode dev, toutes.

const LISTE := {
	"roi_gobelin": [
		{"nom": "Grosh", "titre": "Roi des gobelins", "niveau": 4},
		{"nom": "Grosh cuirassé", "titre": "Il porte tout ce qu'il a volé", "niveau": 12, "geant": 4.5, "lourd": 1.12, "pv": 1650.0, "vitesse": 5.6, "degats": 24.0, "xp": 1100.0, "couleur": Color(0.6, 0.78, 0.95),
			"attaques": {"massue": 1.6, "saut": 1.7, "horde": 1.5, "toupie": 2.75, "onde_croix": 2.4, "pillage": 2.65},
			"conseil": "Beaucoup plus vif : son butin tombe en spirale et ses ondes en croix forcent l'esquive en diagonale."},
		{"nom": "Grosh et sa bande", "titre": "Cette fois, ils sont venus", "niveau": 22, "geant": 5.1, "lourd": 0.94, "pv": 2700.0, "vitesse": 6.4, "degats": 33.0, "xp": 2800.0, "couleur": Color(1.0, 0.36, 0.3),
			"attaques": {"massue": 1.45, "saut": 1.55, "toupie": 2.45, "assaut_triple": 2.35, "pillage": 2.4, "cavalcade": 3.3},
			"conseil": "Triple assaut enchaîné et cavalcade de sa bande : change de couloir dès qu'ils passent."},
		{"nom": "Grosh le doré", "titre": "Son trésor a fondu sur lui", "niveau": 34, "geant": 5.8, "lourd": 0.78, "pv": 4200.0, "vitesse": 7.2, "degats": 45.0, "xp": 6500.0, "couleur": Color(1.0, 0.62, 0.12),
			"attaques": {"massue": 1.35, "saut": 1.45, "assaut_triple": 2.15, "pluie_etoilee": 2.7, "cavalcade": 3.1, "croix": 3.1},
			"conseil": "Deux massues ultra-rapides, pluie étoilée et coups en croix rotatifs : anticipe chaque branche."},
		{"nom": "Le Tas", "titre": "Tout ce qu'on t'a volé s'est levé", "niveau": 46, "geant": 6.6, "lourd": 0.64, "pv": 6600.0, "vitesse": 8.0, "degats": 60.0, "xp": 14000.0, "couleur": Color(1.0, 0.84, 0.45),
			"attaques": {"massue": 1.25, "assaut_triple": 2.0, "pluie_etoilee": 2.5, "cataclysme": 3.2, "cavalcade": 3.4, "croix": 2.9, "partage": 3.8},
			"conseil": "Impacable : cataclysme en anneaux et damier mortel. Sans niveau adapté ou parades parfaites, il écrase tout."},
	],
	"titan": [
		{"nom": "Basalte", "titre": "La montagne qui s'est levée", "niveau": 17},
		{"nom": "Basalte couronné", "titre": "Il a retrouvé sa cime", "niveau": 24, "geant": 4.5, "lourd": 1.14, "pv": 3600.0, "vitesse": 4.1, "degats": 35.0, "xp": 4800.0, "couleur": Color(0.45, 0.95, 1.0),
			"attaques": {"poing": 1.75, "eboulis": 2.8, "failles": 2.3, "orage": 3.1, "onde_croix": 2.4, "avalanche": 3.0},
			"conseil": "Sa couronne appelle des avalanches et des croix sismiques plus rapides : passe par les brèches."},
		{"nom": "Basalte aux quatre bras", "titre": "Toute une chaîne de montagnes", "niveau": 32, "geant": 5.5, "lourd": 0.96, "pv": 5400.0, "vitesse": 4.7, "degats": 47.0, "xp": 7800.0, "couleur": Color(0.75, 0.5, 1.0),
			"attaques": {"poing": 1.55, "failles": 2.1, "assaut_triple": 2.35, "avalanche": 2.8, "martele": 3.1},
			"conseil": "Quatre bras, quatre frappes et triple assaut : garde le rythme de parade."},
		{"nom": "Basalte en feu", "titre": "Le volcan qu'il cachait", "niveau": 41, "geant": 6.5, "lourd": 0.80, "pv": 7800.0, "vitesse": 5.3, "degats": 62.0, "xp": 12000.0, "couleur": Color(1.0, 0.42, 0.1),
			"attaques": {"poing": 1.45, "assaut_triple": 2.15, "pluie_etoilee": 2.65, "martele": 2.9, "coulee": 3.4},
			"conseil": "Lave en bandes rapides et pluie volcanique : ne reste jamais immobile."},
		{"nom": "Orogène", "titre": "Celle d'où viennent toutes les montagnes", "niveau": 50, "geant": 7.6, "lourd": 0.66, "pv": 11200.0, "vitesse": 5.9, "degats": 80.0, "xp": 20000.0, "couleur": Color(1.0, 0.8, 0.35),
			"attaques": {"assaut_triple": 2.0, "pluie_etoilee": 2.45, "cataclysme": 3.2, "martele": 2.75, "coulee": 3.2, "couronnement": 3.8},
			"conseil": "Toute l'arène se fend : cours dans le seul quartier sûr entre deux cataclysmes."},
	],
	"chene": [
		{"nom": "Vieux Chêne", "titre": "Colère de la forêt", "niveau": 6},
		{"nom": "Chêne épineux", "titre": "Ses ronces ont faim", "niveau": 14, "geant": 4.2, "lourd": 1.18, "pv": 2100.0, "vitesse": 3.3, "degats": 27.0, "xp": 1400.0, "couleur": Color(0.72, 0.88, 0.2),
			"attaques": {"poing": 1.7, "racines": 2.2, "glands": 2.0, "ronces": 2.4, "onde_croix": 2.4},
			"conseil": "Racines en croix et volées de glands rapides."},
		{"nom": "Chêne des tempêtes", "titre": "Le vent l'a réveillé", "niveau": 24, "geant": 4.7, "lourd": 0.98, "pv": 3400.0, "vitesse": 4.0, "degats": 37.0, "xp": 3400.0, "couleur": Color(0.35, 0.85, 0.72),
			"attaques": {"poing": 1.5, "racines": 2.0, "ronces": 2.15, "assaut_triple": 2.35, "onde_croix": 2.2},
			"conseil": "Il bondit trois fois de suite malgré sa taille."},
		{"nom": "Chêne de braise", "titre": "La forêt brûle avec lui", "niveau": 35, "geant": 5.3, "lourd": 0.82, "pv": 5200.0, "vitesse": 4.7, "degats": 50.0, "xp": 7200.0, "couleur": Color(1.0, 0.38, 0.12),
			"attaques": {"racines": 1.85, "glands": 1.75, "assaut_triple": 2.15, "pluie_etoilee": 2.6},
			"conseil": "Pluie de braises et racines rapides : privilégie le feu ou le vent."},
		{"nom": "Yggdrasil en colère", "titre": "Les racines du monde entier", "niveau": 46, "geant": 6.0, "lourd": 0.68, "pv": 7800.0, "vitesse": 5.4, "degats": 66.0, "xp": 15000.0, "couleur": Color(1.0, 0.86, 0.32),
			"attaques": {"assaut_triple": 2.0, "pluie_etoilee": 2.4, "onde_croix": 2.0, "cataclysme": 3.15},
			"conseil": "Cataclysme végétal sur toute l'arène : enchaîne parades et déplacements."},
	],
	"yeti": [
		{"nom": "Yéti", "titre": "Le blizzard qui marche", "niveau": 12},
		{"nom": "Yéti givré", "titre": "Sa fourrure est de glace", "niveau": 20, "geant": 4.8, "lourd": 1.15, "pv": 2700.0, "vitesse": 5.6, "degats": 32.0, "xp": 2800.0, "couleur": Color(0.55, 0.92, 1.0),
			"attaques": {"poings": 1.65, "saut": 1.8, "rocher": 1.75, "souffle": 2.9, "pics": 1.9, "onde_croix": 2.35},
			"conseil": "Blizzard plus rapide et croix de pics glacés."},
		{"nom": "Yéti avalanche", "titre": "La montagne dévale", "niveau": 30, "geant": 5.3, "lourd": 0.95, "pv": 4300.0, "vitesse": 6.4, "degats": 44.0, "xp": 5600.0, "couleur": Color(0.32, 0.72, 1.0),
			"attaques": {"poings": 1.45, "saut": 1.6, "pics": 1.75, "assaut_triple": 2.3, "onde_croix": 2.15},
			"conseil": "Trois bonds glacés d'affilée : esquive sur les côtés."},
		{"nom": "Yéti polaire", "titre": "Zéro absolu", "niveau": 40, "geant": 5.9, "lourd": 0.78, "pv": 6500.0, "vitesse": 7.2, "degats": 58.0, "xp": 10500.0, "couleur": Color(0.75, 0.95, 1.0),
			"attaques": {"saut": 1.5, "souffle": 2.5, "assaut_triple": 2.1, "pluie_etoilee": 2.55},
			"conseil": "Pluie de blocs de glace : le feu et la lumière le font fondre."},
		{"nom": "Blizzard absolu", "titre": "L'hiver sans fin", "niveau": 50, "geant": 6.6, "lourd": 0.64, "pv": 9800.0, "vitesse": 8.0, "degats": 76.0, "xp": 19000.0, "couleur": Color(0.92, 0.98, 1.0),
			"attaques": {"assaut_triple": 1.95, "pluie_etoilee": 2.35, "onde_croix": 1.95, "cataclysme": 3.1},
			"conseil": "Tempête incessante et cataclysme polaire : aucune erreur pardonnée."},
	],
	"kitsune": [
		{"nom": "Kitsune", "titre": "Les neuf feux", "niveau": 14},
		{"nom": "Kitsune écarlate", "titre": "Ses flammes dansent plus vite", "niveau": 22, "geant": 4.0, "lourd": 0.98, "pv": 2500.0, "vitesse": 8.4, "degats": 31.0, "xp": 3200.0, "couleur": Color(1.0, 0.34, 0.25),
			"attaques": {"ruee": 2.2, "feux": 3.0, "mirage": 1.9, "pluie": 2.7, "onde_croix": 2.2},
			"conseil": "Ruées ultra-rapides et croix de flammes."},
		{"nom": "Kitsune d'ombre", "titre": "Neuf reflets dans la nuit", "niveau": 32, "geant": 4.4, "lourd": 0.82, "pv": 4000.0, "vitesse": 9.4, "degats": 43.0, "xp": 6400.0, "couleur": Color(0.68, 0.32, 1.0),
			"attaques": {"ruee": 1.95, "mirage": 1.7, "assaut_triple": 2.15, "onde_croix": 2.0},
			"conseil": "Triple ruée fantôme : pare le premier coup pour casser son élan."},
		{"nom": "Kitsune astral", "titre": "Les étoiles s'inclinent", "niveau": 42, "geant": 4.8, "lourd": 0.70, "pv": 6200.0, "vitesse": 10.4, "degats": 57.0, "xp": 12000.0, "couleur": Color(0.35, 0.95, 1.0),
			"attaques": {"feux": 2.5, "pluie": 2.35, "assaut_triple": 1.95, "pluie_etoilee": 2.4},
			"conseil": "Pluie astrale continue : la glace et le vide percent ses illusions."},
		{"nom": "Impératrice aux Neuf Feux", "titre": "Celle qui alluma le ciel", "niveau": 52, "geant": 5.3, "lourd": 0.58, "pv": 9200.0, "vitesse": 11.4, "degats": 74.0, "xp": 21000.0, "couleur": Color(1.0, 0.85, 0.38),
			"attaques": {"ruee": 1.75, "assaut_triple": 1.85, "pluie_etoilee": 2.25, "cataclysme": 3.0},
			"conseil": "Le boss le plus véloce : anticipe ses téléportations et son cataclysme."},
	],
	"colosse": [
		{"nom": "Kaitaï-09", "titre": "Le démolisseur", "niveau": 13},
		{"nom": "Kaitaï-19 Blindé", "titre": "Blindage renforcé", "niveau": 21, "geant": 3.6, "lourd": 1.05, "pv": 3100.0, "vitesse": 3.4, "degats": 33.0, "xp": 3400.0, "couleur": Color(1.0, 0.65, 0.18),
			"attaques": {"poing": 2.2, "foreuse": 2.75, "fournaise": 3.8, "missiles": 2.75, "pietine": 1.75, "onde_croix": 2.35},
			"conseil": "Missiles rapides et croix laser."},
		{"nom": "Kaitaï-29 Surchargé", "titre": "Réacteur en surrégime", "niveau": 31, "geant": 4.0, "lourd": 0.88, "pv": 4900.0, "vitesse": 4.1, "degats": 45.0, "xp": 6800.0, "couleur": Color(0.35, 0.88, 1.0),
			"attaques": {"foreuse": 2.45, "missiles": 2.45, "pietine": 1.55, "assaut_triple": 2.25, "onde_croix": 2.15},
			"conseil": "Triple charge de foreuse : la foudre court-circuite son armure."},
		{"nom": "Kaitaï-39 Nucléaire", "titre": "Cœur critique", "niveau": 41, "geant": 4.5, "lourd": 0.74, "pv": 7400.0, "vitesse": 4.8, "degats": 60.0, "xp": 12500.0, "couleur": Color(0.55, 1.0, 0.25),
			"attaques": {"fournaise": 3.2, "missiles": 2.2, "assaut_triple": 2.05, "pluie_etoilee": 2.5},
			"conseil": "Barrage de missiles et pluie radioactive."},
		{"nom": "Oméga-99", "titre": "Dernier protocole de démolition", "niveau": 51, "geant": 5.1, "lourd": 0.62, "pv": 11000.0, "vitesse": 5.5, "degats": 78.0, "xp": 22000.0, "couleur": Color(1.0, 0.22, 0.22),
			"attaques": {"foreuse": 2.2, "assaut_triple": 1.9, "pluie_etoilee": 2.3, "cataclysme": 3.1},
			"conseil": "Protocole final : enchaînements mécaniques impitoyables."},
	],
	"meduse": [
		{"nom": "La Dérivante", "titre": "La mer lui manque", "niveau": 15},
		{"nom": "Méduse abyssale", "titre": "Venue des fosses", "niveau": 23, "geant": 3.0, "lourd": 1.0, "pv": 2800.0, "vitesse": 6.4, "degats": 32.0, "xp": 3800.0, "couleur": Color(0.4, 0.35, 1.0),
			"attaques": {"fouet": 2.4, "bulles": 2.7, "maree": 2.45, "pluie": 2.8, "onde_croix": 2.3},
			"conseil": "Marées plus rapides et croix abyssales."},
		{"nom": "Méduse électrique", "titre": "Courant haute tension", "niveau": 33, "geant": 3.4, "lourd": 0.84, "pv": 4500.0, "vitesse": 7.3, "degats": 44.0, "xp": 7400.0, "couleur": Color(0.32, 0.92, 1.0),
			"attaques": {"fouet": 2.15, "maree": 2.2, "assaut_triple": 2.2, "onde_croix": 2.05},
			"conseil": "Fouets enchaînés et triple charge."},
		{"nom": "Méduse impériale", "titre": "Couronne des courants", "niveau": 43, "geant": 3.9, "lourd": 0.72, "pv": 6800.0, "vitesse": 8.2, "degats": 59.0, "xp": 13500.0, "couleur": Color(0.95, 0.42, 0.95),
			"attaques": {"bulles": 2.3, "pluie": 2.4, "assaut_triple": 2.0, "pluie_etoilee": 2.45},
			"conseil": "Déluge de bulles et pluie marine : la foudre reste sa faiblesse."},
		{"nom": "Léviathan translucide", "titre": "L'océan tout entier", "niveau": 53, "geant": 4.5, "lourd": 0.60, "pv": 10200.0, "vitesse": 9.1, "degats": 77.0, "xp": 23000.0, "couleur": Color(0.85, 0.95, 1.0),
			"attaques": {"maree": 2.0, "assaut_triple": 1.85, "pluie_etoilee": 2.25, "cataclysme": 3.05},
			"conseil": "Raz-de-marée total : ne relâche jamais la garde."},
	],
	"hydre": [
		{"nom": "Hydre", "titre": "Celle qui repousse", "niveau": 8},
		{"nom": "Hydre venimeuse", "titre": "Ses crocs suintent", "niveau": 16, "geant": 3.8, "lourd": 1.15, "pv": 2500.0, "vitesse": 2.1, "degats": 26.0, "xp": 1800.0, "couleur": Color(0.5, 1.0, 0.2)},
		{"nom": "Hydre des abysses", "titre": "Mille têtes dans la vase", "niveau": 26, "geant": 4.2, "lourd": 0.95, "pv": 4100.0, "vitesse": 2.7, "degats": 37.0, "xp": 4400.0, "couleur": Color(0.25, 0.85, 0.72)},
		{"nom": "Hydre volcanique", "titre": "Sang de magma", "niveau": 36, "geant": 4.7, "lourd": 0.78, "pv": 6400.0, "vitesse": 3.3, "degats": 51.0, "xp": 9200.0, "couleur": Color(1.0, 0.42, 0.14)},
		{"nom": "Hydre primordiale", "titre": "Elle ne meurt jamais vraiment", "niveau": 46, "geant": 5.3, "lourd": 0.64, "pv": 9600.0, "vitesse": 3.9, "degats": 68.0, "xp": 17000.0, "couleur": Color(0.92, 0.35, 1.0)},
	],
	"ver": [
		{"nom": "Gueule-des-sables", "titre": "L'appétit du désert", "niveau": 10},
		{"nom": "Ver cuirassé", "titre": "Carapace de grès", "niveau": 18, "geant": 3.3, "lourd": 1.15, "pv": 2700.0, "vitesse": 12.8, "degats": 30.0, "xp": 2400.0, "couleur": Color(0.95, 0.72, 0.32)},
		{"nom": "Ver de verre", "titre": "Le sable a fondu", "niveau": 28, "geant": 3.7, "lourd": 0.95, "pv": 4400.0, "vitesse": 14.6, "degats": 42.0, "xp": 5400.0, "couleur": Color(0.72, 0.92, 1.0)},
		{"nom": "Ver solaire", "titre": "Tempête de midi", "niveau": 38, "geant": 4.1, "lourd": 0.78, "pv": 6800.0, "vitesse": 16.5, "degats": 56.0, "xp": 10800.0, "couleur": Color(1.0, 0.65, 0.18)},
		{"nom": "Dévoreur de dunes", "titre": "Le désert entier bouge", "niveau": 48, "geant": 4.6, "lourd": 0.64, "pv": 10200.0, "vitesse": 18.5, "degats": 74.0, "xp": 19500.0, "couleur": Color(1.0, 0.32, 0.15)},
	],
	"ryu": [
		{"nom": "Kokuryū", "titre": "Le dragon noir", "niveau": 18},
		{"nom": "Kokuryū cramoisi", "titre": "Écailles de braise", "niveau": 26, "geant": 3.3, "lourd": 1.18, "pv": 3900.0, "vitesse": 17.0, "degats": 36.0, "xp": 5500.0, "couleur": Color(1.0, 0.2, 0.15)},
		{"nom": "Kokuryū d'orage", "titre": "Foudre dans les nuages", "niveau": 36, "geant": 3.6, "lourd": 0.98, "pv": 6200.0, "vitesse": 19.2, "degats": 49.0, "xp": 10500.0, "couleur": Color(0.4, 0.85, 1.0)},
		{"nom": "Kokuryū céleste", "titre": "Roi des sommets", "niveau": 46, "geant": 4.0, "lourd": 0.80, "pv": 9400.0, "vitesse": 21.5, "degats": 65.0, "xp": 18500.0, "couleur": Color(1.0, 0.82, 0.32)},
		{"nom": "Empereur Dragon Noir", "titre": "Le ciel lui appartient", "niveau": 56, "geant": 4.5, "lourd": 0.66, "pv": 14000.0, "vitesse": 24.0, "degats": 85.0, "xp": 30000.0, "couleur": Color(0.95, 0.25, 0.95)},
	],
	"dragon": [
		{"nom": "Tetsuryū", "titre": "Le dragon d'acier", "niveau": 20},
		{"nom": "Tetsuryū Mk.II", "titre": "Alliage renforcé", "niveau": 28, "geant": 3.5, "lourd": 1.12, "pv": 4400.0, "vitesse": 18.0, "degats": 38.0, "xp": 6500.0, "couleur": Color(0.55, 0.45, 1.0)},
		{"nom": "Tetsuryū Plasma", "titre": "Turbines en surchauffe", "niveau": 38, "geant": 3.8, "lourd": 0.92, "pv": 7000.0, "vitesse": 20.5, "degats": 52.0, "xp": 12500.0, "couleur": Color(0.32, 0.92, 1.0)},
		{"nom": "Tetsuryū Orbital", "titre": "Chute de la stratosphère", "niveau": 48, "geant": 4.2, "lourd": 0.76, "pv": 10600.0, "vitesse": 23.0, "degats": 69.0, "xp": 21500.0, "couleur": Color(1.0, 0.58, 0.16)},
		{"nom": "Tetsuryū Apothéose", "titre": "Acier éternel", "niveau": 58, "geant": 4.7, "lourd": 0.62, "pv": 15800.0, "vitesse": 25.5, "degats": 90.0, "xp": 35000.0, "couleur": Color(1.0, 0.88, 0.45)},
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
