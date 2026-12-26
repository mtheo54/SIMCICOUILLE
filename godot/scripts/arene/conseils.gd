class_name Conseils
## Ce qu'un maître du duel prépare, et quoi faire : [nom du coup, conseil]. Écrit à l'écran quand le coup commence. Le conseil disparaît
## quand on a vu ce coup assez souvent (VUS), le nom reste.

const VUS := 6
const LISTE := {
	"fente": ["FENTE", "PARE QUAND L'ANNEAU SE FERME, OU SORS DE LA LIGNE"],
	"triple": ["TROIS COUPS", "PARE LES TROIS. LE DERNIER SE FAIT ATTENDRE"],
	"saut": ["BOND", "SORS DU ROND, PUIS SAUTE LA VAGUE"],
	"derriere": ["DANS TON DOS", "RETOURNE-TOI ET PARE"],
	"lames": ["LAMES DE LUMIÈRE", "PARE : ELLES REPARTENT VERS LUI"],
	"pluie": ["PLUIE", "NE T'ARRÊTE PAS DE BOUGER"],
	"couronne": ["COURONNE", "LOIN DE LUI, PUIS TOUT PRÈS"],
	"ombre": ["OMBRE", "SURVEILLE LE SOL"],
	"balancier": ["BALANCIER", "ÉCARTE-TOI DE LA LIGNE, TROIS FOIS"],
	"aiguilles": ["LES AIGUILLES", "SAUTE PAR-DESSUS"],
	"heures": ["LES DOUZE COUPS", "RECULE DANS L'ORDRE DU CADRAN"],
	"engrenages": ["ENGRENAGES", "PLACE-TOI ENTRE DEUX ROUES"],
	"sonnerie": ["LA SONNERIE", "SAUTE CHAQUE VAGUE"],
	"failles": ["FAILLES", "ELLE SORT DE CHACUNE : SUIS LES LIGNES"],
	"tranche": ["L'AIGUILLE TOMBE", "SORS DE LA BANDE : LE SOL PART AVEC"],
	"clin": ["NE CLIGNE PAS", "ELLE SE RAPPROCHE : PARE AU BOUT"],
	"piege": ["LE PIÈGE", "ESQUIVE AU DERNIER MOMENT : ELLE Y TOMBE"],
	"minuit": ["MINUIT", "COURS DANS LE ROND"],
	"effondre": ["LE SOL S'EN VA", "CHANGE DE MORCEAU"],
	"horloge": ["DOUZE COUPS", "TOURNE AVEC L'HEURE, PUIS FUIS LE MILIEU"],
	"damier": ["DAMIER", "CHANGE DE CASE ENTRE LES DEUX"],
	"comete": ["COMÈTE", "SORS DE SA LIGNE"],
	"astre": ["UN SOLEIL TOMBE", "COURS LOIN DU ROND"],
	"spirale": ["SPIRALE", "PASSE ENTRE LES BRAS"],
	"mirages": ["MIRAGES", "UN SEUL A UNE OMBRE : FRAPPE-LE"],
	"rais": ["RAYONS", "GLISSE-TOI ENTRE LES LIGNES"],
	"petits": ["PETITS SOLEILS", "PARE-LES UN À UN"],
	"zenith": ["MIDI", "METS-TOI À L'OMBRE D'UNE COLONNE"],
	"contrejour": ["À CONTRE-JOUR", "ESQUIVE DE JUSTESSE : C'EST LUI QUI SE BLESSE"],
	"traque": ["SOLEILS NOIRS", "ILS TE SUIVENT : FAIS-LES PASSER PAR LUI"],
	"roulent": ["ILS ROULENT", "TROUVE LA FILE LIBRE"],
	"rue": ["LA RUE BRÛLE", "MONTE"],
	"toits": ["LES TOITS BRÛLENT", "DESCENDS"],
	"ombres": ["LES OMBRES TOURNENT", "TOURNE AVEC ELLES"],
	"envoi": ["REVERS", "PARE, OU TU CHANGES DE MONDE"],
	"reflets": ["SIX REFLETS", "UNE SEULE POSE UNE BANDE ROUGE"],
	"regard": ["LE REGARD", "SORS DES FAISCEAUX"],
	"debris": ["LES MAISONS TOMBENT", "REGARDE LE SOL, PAS LE CIEL"],
	"grille": ["QUADRILLAGE", "RESTE ENTRE LES LIGNES"],
	"rames": ["LES RAMES", "SORS DES VOIES"],
	"rex": ["LE REX", "SORS DE SA LIGNE. IL REVIENT"],
	"pietine": ["ILS PASSENT", "ÉVITE LES PATTES"],
	"meteores": ["MÉTÉORES", "ÉLOIGNE-TOI DES RONDS"],
	"planeurs": ["ILS PLONGENT", "PARE-LES UN À UN"],
	"gomme": ["LA GOMME", "SORS DE LA BANDE : LE SOL PART AVEC"],
	"crayons": ["CRAYONS", "NE T'ARRÊTE PAS DE BOUGER"],
	"blocs": ["LES BLOCS", "VA SUR UNE CASE LIBRE"],
	"rangees": ["LIGNE PAR LIGNE", "CHANGE DE RANGÉE ENTRE LES DEUX"],
}


static func de(b: BossDuel) -> Array:
	return LISTE.get(b.action, []) if b.etat == "combat" else []
