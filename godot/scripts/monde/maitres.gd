class_name Maitres
extends Node3D
## Le coup de maître : une jauge (la fougue) se remplit en touchant et surtout en parant ; pleine, une touche déchaîne l'enchaînement de
## la première classe, réglé comme une chorégraphie. Cinq classes principales ont le leur, FURRY aussi ; les autres empruntent celui de
## la plus proche. Pendant l'enchaînement on est intouchable. Tout passe par POSES (jouées par Heros._poser_art) et par _plan.

const PRINCIPALES := ["magicien", "combattant", "samourai", "athlete", "scientifique", "hors_la_loi"]
const COMME := {"artiste": "magicien", "medecin": "scientifique", "ingenieur": "scientifique", "pilote": "athlete",
	"policier": "combattant", "batisseur": "combattant", "survivaliste": "combattant", "entrepreneur": "combattant"}
## nom, ce qu'il fait, durée, portée
const LISTE := {
	"magicien": ["Colonne du ciel", "Tu t'élèves ; la lumière tombe sur chaque ennemi, puis un grand rayon traverse tout.", 2.5, 32.0],
	"combattant": ["Trois enclumes", "Un bond, un tour, un salto : trois chocs, le dernier fend le sol.", 2.25, 12.0],
	"samourai": ["Lune en six", "Six passages si vifs qu'on ne voit que les traits. Tout s'ouvre quand la lame rentre au fourreau.", 2.1, 16.0],
	"athlete": ["Record battu", "Coup de genou, dix coups de pied en l'air, puis le talon qui ramène tout le monde au sol.", 2.1, 14.0],
	"scientifique": ["Surtension", "Trois bobines tournent autour de l'ennemi et s'y déchargent ; tu diriges, puis tout saute.", 2.6, 26.0],
	"hors_la_loi": ["Dernière chasse", "Esquive d'ombre, rafale de balles d'argent autour de la cible, puis coup de grâce à bout portant.", 2.15, 24.0],
	"furry": ["Fureur sauvage", "Transformation en énorme bête à quatre pattes pendant 10 s : ×1,5 taille, ×1,5 vitesse, ×1,5 dégâts et parades renvoyées ×1,5.", 1.25, 18.0],
	"conducteur": ["BB-26000 Corail", "Invoque une locomotive BB-26000 Sybic et ses voitures Corail lancées à pleine vitesse dans la face des ennemis.", 2.35, 38.0],
	"floriste": ["Frühlingskühlschrank", "Invoque un frigo géant qui s'ouvre dans un déluge explosif de fleurs ! « Frisch aus dem Kühlschrank ! »", 2.1, 24.0],
}
const NUL := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
const GENOU := [Vector3(-1.45, 0, 0.1), Vector3(1.6, 0, 0), Vector3(0.25, 0, -0.1), Vector3(1.5, 0, 0)]
const GROUPE := [Vector3(-1.7, 0, 0.1), Vector3(2.0, 0, 0), Vector3(-1.5, 0, -0.1), Vector3(2.0, 0, 0)]
const PEND := [Vector3(-0.35, 0, 0.1), Vector3(0.75, 0, 0), Vector3(0.2, 0, -0.1), Vector3(0.45, 0, 0)]
const FENTE := [Vector3(-1.25, 0, 0.1), Vector3(1.0, 0, 0), Vector3(0.75, 0, -0.1), Vector3(0.35, 0, 0)]
const PIED_D := [Vector3(0.35, 0, 0.1), Vector3(1.1, 0, 0), Vector3(-1.75, 0, -0.1), Vector3(0.05, 0, 0)]
const PIED_G := [Vector3(-1.75, 0, 0.1), Vector3(0.05, 0, 0), Vector3(0.35, 0, -0.1), Vector3(1.1, 0, 0)]
const TALON := [Vector3(0.2, 0, 0.1), Vector3(0.5, 0, 0), Vector3(-2.7, 0, -0.1), Vector3(0.0, 0, 0)]
const A_GENOUX := [Vector3(-0.1, 0, 0.12), Vector3(1.65, 0, 0), Vector3(-0.1, 0, -0.12), Vector3(1.65, 0, 0)]
## Comme Heros.POSES_ART, plus les jambes [cuisse g, jambe g, cuisse d, jambe d] et les tours en avant (saltos)
const POSES := {
	"m_magicien": [
		[0.0, Vector3(-0.4, 0, 0.3), Vector3(-0.8, 0, 0), Vector3(-0.4, 0, -0.3), Vector3(-0.8, 0, 0), Vector3(0.7, 0, 0), 0.4, 0.0, 0.0, 0.0, GENOU, 0.0],
		[0.16, Vector3(-2.7, 0, -0.5), Vector3(-0.1, 0, 0), Vector3(-0.4, 0, 0.9), Vector3(-0.2, 0, 0), Vector3(-0.35, 0, 0), 0.0, 0.0, 0.0, 0.0, PEND, 0.0],
		[0.55, Vector3(-2.9, 0, -0.35), Vector3(0, 0, 0), Vector3(-0.5, 0, 1.15), Vector3(-0.1, 0, 0), Vector3(-0.45, 0.2, 0), 0.0, 0.0, 0.15, 0.0, PEND, 0.0],
		[0.62, Vector3(-2.5, 0.5, -0.2), Vector3(-1.2, 0, 0), Vector3(-1.2, 0, 0.3), Vector3(-1.2, 0, 0), Vector3(-0.3, -0.7, 0), -0.3, 0.0, 0.1, 0.0, GENOU, 0.0],
		[0.67, Vector3(-1.55, 0, 0), Vector3(0, 0, 0), Vector3(0.8, 0, 0.8), Vector3(-0.2, 0, 0), Vector3(0.35, 0.5, 0), 1.5, 0.0, 0.0, 0.0, FENTE, 0.0],
		[0.92, Vector3(-1.5, 0, 0), Vector3(0, 0, 0), Vector3(0.9, 0, 0.9), Vector3(-0.2, 0, 0), Vector3(0.25, 0.5, 0), 1.5, 0.0, 0.0, 0.0, FENTE, 0.0],
		[1.0, Vector3(-0.6, 0, 0.1), Vector3(-0.4, 0, 0), Vector3(-0.2, 0, 0.2), Vector3(-0.4, 0, 0), Vector3(0.1, 0, 0), 0.3, 0.0, 0.0, 0.0, PEND, 0.0]],
	"m_combattant": [
		[0.0, Vector3(-0.6, 0.3, 0.2), Vector3(-1.4, 0, 0), Vector3(-0.8, 0, -0.2), Vector3(-1.4, 0, 0), Vector3(0.7, 0.3, 0), 1.6, 1.2, 0.0, 0.0, FENTE, 0.0],
		[0.12, Vector3(-3.0, 0, 0.2), Vector3(-0.6, 0, 0), Vector3(-2.9, 0, -0.3), Vector3(-0.6, 0, 0), Vector3(-0.5, 0, 0), -0.8, 0.0, 0.0, 0.0, GENOU, 0.0],
		[0.2, Vector3(-0.6, 0, 0.2), Vector3(0, 0, 0), Vector3(-0.6, 0, -0.3), Vector3(0, 0, 0), Vector3(0.95, 0, 0), 2.0, 1.4, 0.0, 0.0, FENTE, 0.0],
		[0.3, Vector3(-1.3, 1.1, 0), Vector3(-0.5, 0, 0), Vector3(-0.7, 0.6, -0.3), Vector3(-0.9, 0, 0), Vector3(0.4, 1.1, 0), 1.6, 0.9, 0.0, 0.0, FENTE, 0.0],
		[0.44, Vector3(-1.45, -1.0, 0), Vector3(0, 0, 0), Vector3(-1.2, 1.0, 0), Vector3(0, 0, 0), Vector3(0.2, -0.6, 0), 1.55, 0.5, 0.0, 2.0, FENTE, 0.0],
		[0.52, Vector3(-0.8, 0, 0.2), Vector3(-1.2, 0, 0), Vector3(-0.8, 0, -0.2), Vector3(-1.2, 0, 0), Vector3(0.8, 0, 0), 1.4, 1.6, 0.0, 2.0, GROUPE, 0.0],
		[0.6, Vector3(-2.6, 0, 0.2), Vector3(-1.0, 0, 0), Vector3(-2.6, 0, -0.2), Vector3(-1.0, 0, 0), Vector3(0.5, 0, 0), -0.6, 0.0, 0.0, 2.0, GROUPE, 0.35],
		[0.78, Vector3(-3.1, 0, 0.2), Vector3(-0.5, 0, 0), Vector3(-3.0, 0, -0.3), Vector3(-0.5, 0, 0), Vector3(-0.5, 0, 0), -0.9, 0.0, 0.0, 2.0, GENOU, 1.0],
		[0.84, Vector3(-0.5, 0, 0.2), Vector3(0, 0, 0), Vector3(-0.5, 0, -0.3), Vector3(0, 0, 0), Vector3(1.05, 0, 0), 2.1, 1.7, 0.0, 2.0, GENOU, 1.0],
		[1.0, Vector3(-0.5, 0, 0.2), Vector3(0, 0, 0), Vector3(-0.3, 0, -0.3), Vector3(-0.3, 0, 0), Vector3(0.8, 0, 0), 2.0, 1.5, 0.0, 2.0, GENOU, 1.0]],
	"m_samourai": [
		[0.0, Vector3(-0.5, 0.7, 0.1), Vector3(-1.4, 0, 0), Vector3(-0.3, -0.4, 0), Vector3(-1.3, 0, 0), Vector3(0.6, 0.7, 0), 2.3, 1.2, 0.0, 0.0, FENTE, 0.0],
		[0.2, Vector3(-0.6, 1.0, 0.1), Vector3(-1.6, 0, 0), Vector3(-0.4, -0.5, 0), Vector3(-1.4, 0, 0), Vector3(0.85, 1.0, 0), 2.4, 1.6, 0.0, 0.0, FENTE, 0.0],
		[0.24, Vector3(-1.5, -1.0, -0.2), Vector3(0, 0, 0), Vector3(0.8, 0, -0.3), Vector3(-0.4, 0, 0), Vector3(0.5, -0.8, 0), 1.5, 1.2, 0.0, 0.0, FENTE, 0.0],
		[0.36, Vector3(-1.4, 0.9, 0.1), Vector3(0, 0, 0), Vector3(0.7, 0, -0.4), Vector3(-0.4, 0, 0), Vector3(0.55, 0.9, 0), 1.5, 1.2, 0.0, 0.0, FENTE, 0.0],
		[0.48, Vector3(-1.5, -1.0, -0.2), Vector3(0, 0, 0), Vector3(0.8, 0, -0.3), Vector3(-0.4, 0, 0), Vector3(0.5, -0.9, 0), 1.5, 1.2, 0.0, 0.0, FENTE, 0.0],
		[0.56, Vector3(-1.4, -1.2, -0.3), Vector3(0, 0, 0), Vector3(0.9, 0, -0.4), Vector3(-0.3, 0, 0), Vector3(0.6, -1.0, 0), 1.45, 1.5, 0.0, 0.0, FENTE, 0.0],
		[0.68, Vector3(-1.0, 0.2, 0), Vector3(-1.0, 0, 0), Vector3(-0.5, -0.5, 0), Vector3(-1.3, 0, 0), Vector3(0.1, 0.3, 0), 1.9, 0.6, 0.0, 0.0, NUL, 0.0],
		[0.78, Vector3(-0.5, 0.8, 0.1), Vector3(-1.45, 0, 0), Vector3(-0.4, -0.5, 0), Vector3(-1.4, 0, 0), Vector3(0.15, 0.4, 0), 2.6, 0.3, 0.0, 0.0, NUL, 0.0],
		[1.0, Vector3(-0.4, 0.7, 0.1), Vector3(-1.4, 0, 0), Vector3(-0.3, -0.4, 0), Vector3(-1.3, 0, 0), Vector3(0.05, 0.3, 0), 2.6, 0.2, 0.0, 0.0, NUL, 0.0]],
	"m_athlete": [
		[0.0, Vector3(0.7, 0, 0.2), Vector3(-1.5, 0, 0), Vector3(-1.2, 0, -0.2), Vector3(-1.5, 0, 0), Vector3(0.7, 0, 0), 0.0, 0.8, 0.0, 0.0, FENTE, 0.0],
		[0.13, Vector3(-2.6, 0, 0.1), Vector3(-0.4, 0, 0), Vector3(0.6, 0, 0.3), Vector3(-0.9, 0, 0), Vector3(-0.3, 0, 0), 0.0, 0.0, 0.0, 0.0, GENOU, 0.0],
		[0.24, Vector3(-0.8, 0, 0.6), Vector3(-1.4, 0, 0), Vector3(-0.8, 0, -0.6), Vector3(-1.4, 0, 0), Vector3(-0.5, 0.4, 0), 0.0, 0.0, 0.0, 0.0, PIED_D, 0.0],
		[0.33, Vector3(-0.8, 0, 0.6), Vector3(-1.4, 0, 0), Vector3(-0.8, 0, -0.6), Vector3(-1.4, 0, 0), Vector3(-0.5, -0.4, 0), 0.0, 0.0, 0.0, 0.0, PIED_G, 0.0],
		[0.42, Vector3(-0.8, 0, 0.6), Vector3(-1.4, 0, 0), Vector3(-0.8, 0, -0.6), Vector3(-1.4, 0, 0), Vector3(-0.5, 0.4, 0), 0.0, 0.0, 0.0, 0.0, PIED_D, 0.0],
		[0.51, Vector3(-0.8, 0, 0.6), Vector3(-1.4, 0, 0), Vector3(-0.8, 0, -0.6), Vector3(-1.4, 0, 0), Vector3(-0.5, -0.4, 0), 0.0, 0.0, 0.0, 0.0, PIED_G, 0.0],
		[0.6, Vector3(-1.2, 0, 1.0), Vector3(0, 0, 0), Vector3(-1.2, 0, -1.0), Vector3(0, 0, 0), Vector3(-0.3, 0.6, 0), 0.0, 0.0, 0.0, 1.0, PIED_D, 0.0],
		[0.78, Vector3(-2.4, 0, 0.9), Vector3(0, 0, 0), Vector3(-2.4, 0, -0.9), Vector3(0, 0, 0), Vector3(-0.2, 0, 0), 0.0, 0.0, 0.0, 1.0, TALON, 1.0],
		[0.85, Vector3(0.6, 0, 0.8), Vector3(0, 0, 0), Vector3(0.6, 0, -0.8), Vector3(0, 0, 0), Vector3(0.6, 0, 0), 0.0, 1.5, 0.0, 1.0, GENOU, 1.0],
		[1.0, Vector3(-0.2, 0, 0.3), Vector3(-0.9, 0, 0), Vector3(0.3, 0, -0.4), Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), 0.0, 1.3, 0.0, 1.0, GENOU, 1.0]],
	"m_scientifique": [
		[0.0, Vector3(0.6, 0, -0.4), Vector3(-0.8, 0, 0), Vector3(0.6, 0, 0.4), Vector3(-0.8, 0, 0), Vector3(0.4, 0.5, 0), 0.0, 0.6, 0.0, 0.0, FENTE, 0.0],
		[0.1, Vector3(-1.8, 0, 0.3), Vector3(0, 0, 0), Vector3(-1.8, 0, -0.3), Vector3(0, 0, 0), Vector3(0.1, -0.2, 0), 0.0, 0.3, 0.0, 0.0, FENTE, 0.0],
		[0.25, Vector3(-2.3, 0, -0.7), Vector3(-0.7, 0, 0), Vector3(-1.0, 0, 0.8), Vector3(-1.0, 0, 0), Vector3(-0.2, 0.4, 0), 0.0, 0.1, 0.0, 0.0, NUL, 0.0],
		[0.4, Vector3(-1.0, 0, -0.8), Vector3(-1.0, 0, 0), Vector3(-2.3, 0, 0.7), Vector3(-0.7, 0, 0), Vector3(-0.2, -0.4, 0), 0.0, 0.1, 0.0, 0.0, NUL, 0.0],
		[0.55, Vector3(-2.3, 0, -0.7), Vector3(-0.7, 0, 0), Vector3(-1.0, 0, 0.8), Vector3(-1.0, 0, 0), Vector3(-0.2, 0.4, 0), 0.0, 0.1, 0.0, 0.0, NUL, 0.0],
		[0.7, Vector3(-2.7, 0, -0.6), Vector3(-0.2, 0, 0), Vector3(-2.7, 0, 0.6), Vector3(-0.2, 0, 0), Vector3(-0.4, 0, 0), 0.0, 0.0, 0.1, 0.0, NUL, 0.0],
		[0.76, Vector3(-1.2, 0, 0.5), Vector3(-1.6, 0, 0), Vector3(-1.2, 0, -0.5), Vector3(-1.6, 0, 0), Vector3(0.6, 0, 0), 0.0, 0.8, 0.0, 0.0, FENTE, 0.0],
		[1.0, Vector3(0.4, 0, 0.2), Vector3(-0.2, 0, 0), Vector3(-1.9, 0, -0.5), Vector3(-1.7, 0, 0), Vector3(-0.1, 0.5, 0), 0.0, 0.1, 0.0, 0.0, NUL, 0.0]],
	"m_hors_la_loi": [
		[0.0, Vector3(-0.7, 0.3, 0.2), Vector3(-1.1, 0, 0), Vector3(-0.7, -0.3, -0.2), Vector3(-1.1, 0, 0), Vector3(0.55, 0.3, 0), 0.0, 1.1, 0.0, 0.0, FENTE, 0.0],
		[0.18, Vector3(-1.55, 0.1, 0.1), Vector3(-0.1, 0, 0), Vector3(-1.45, -0.2, -0.4), Vector3(-0.2, 0, 0), Vector3(0.25, -0.45, 0), 0.0, 0.6, 0.0, 0.0, FENTE, 0.0],
		[0.36, Vector3(-1.45, -0.2, 0.4), Vector3(-0.2, 0, 0), Vector3(-1.55, 0.1, -0.1), Vector3(-0.1, 0, 0), Vector3(0.25, 0.45, 0), 0.0, 0.5, 0.0, 1.0, FENTE, 0.0],
		[0.54, Vector3(-1.6, 0.0, 0.15), Vector3(0, 0, 0), Vector3(-1.6, 0.0, -0.15), Vector3(0, 0, 0), Vector3(-0.15, 0.0, 0), 0.0, 0.2, 0.2, 1.0, GENOU, 0.0],
		[0.72, Vector3(-1.45, 0.0, 0.05), Vector3(-0.1, 0, 0), Vector3(-1.45, 0.0, -0.05), Vector3(-0.1, 0, 0), Vector3(0.4, 0.0, 0), 0.0, 1.0, 0.0, 1.0, FENTE, 0.0],
		[0.82, Vector3(-2.15, 0.0, 0.25), Vector3(-0.4, 0, 0), Vector3(-2.15, 0.0, -0.25), Vector3(-0.4, 0, 0), Vector3(-0.35, 0.0, 0), 0.0, 0.8, 0.0, 1.0, FENTE, 0.0],
		[1.0, Vector3(-0.6, 0.1, 0.2), Vector3(-0.8, 0, 0), Vector3(-0.4, -0.1, -0.2), Vector3(-0.6, 0, 0), Vector3(0.15, 0.0, 0), 0.0, 0.3, 0.0, 1.0, NUL, 0.0]],
	"m_furry": [
		[0.0, Vector3(-0.8, 0, 0.6), Vector3(-1.4, 0, 0), Vector3(-0.8, 0, -0.6), Vector3(-1.4, 0, 0), Vector3(0.9, 0, 0), 0.0, 1.5, 0.0, 0.0, GENOU, 0.0],
		[0.14, Vector3(-2.6, 0, 0.4), Vector3(-0.6, 0, 0), Vector3(-0.6, 0, -0.6), Vector3(-1.2, 0, 0), Vector3(0.5, -0.8, 0), 0.0, 0.0, 0.0, 0.0, GROUPE, 0.0],
		[0.3, Vector3(-0.6, 0, 0.6), Vector3(-1.2, 0, 0), Vector3(-2.6, 0, -0.4), Vector3(-0.6, 0, 0), Vector3(0.5, 0.8, 0), 0.0, 0.0, 0.0, 0.0, GROUPE, 0.0],
		[0.46, Vector3(-2.6, 0, 0.4), Vector3(-0.6, 0, 0), Vector3(-0.6, 0, -0.6), Vector3(-1.2, 0, 0), Vector3(0.5, -0.8, 0), 0.0, 0.0, 0.0, 1.0, GROUPE, 0.0],
		[0.62, Vector3(-0.6, 0, 0.6), Vector3(-1.2, 0, 0), Vector3(-2.6, 0, -0.4), Vector3(-0.6, 0, 0), Vector3(0.5, 0.8, 0), 0.0, 0.0, 0.0, 1.0, GROUPE, 0.0],
		[0.76, Vector3(-3.0, 0, 0.5), Vector3(-0.4, 0, 0), Vector3(-3.0, 0, -0.5), Vector3(-0.4, 0, 0), Vector3(-0.4, 0, 0), 0.0, 0.0, 0.0, 1.0, GENOU, 1.0],
		[0.84, Vector3(-0.3, 0, -0.5), Vector3(-0.2, 0, 0), Vector3(-0.3, 0, 0.5), Vector3(-0.2, 0, 0), Vector3(1.0, 0, 0), 0.0, 1.7, 0.0, 1.0, GENOU, 1.0],
		[1.0, Vector3(-0.6, 0, -0.2), Vector3(-0.8, 0, 0), Vector3(-0.3, 0, 0.4), Vector3(-0.4, 0, 0), Vector3(0.7, 0.3, 0), 0.0, 1.5, 0.0, 1.0, GENOU, 1.0]],
	"m_conducteur": [
		[0.0, Vector3(-0.6, 0.25, 0.15), Vector3(-1.3, 0, 0), Vector3(-0.5, -0.2, -0.2), Vector3(-1.1, 0, 0), Vector3(0.4, 0.2, 0), 0.3, 0.6, 0.0, 0.0, GENOU, 0.0],
		[0.14, Vector3(-2.85, 0.1, 0.2), Vector3(-0.15, 0, 0), Vector3(-1.4, -0.3, -0.35), Vector3(-1.5, 0, 0), Vector3(-0.45, -0.25, 0), -0.4, 0.2, 0.0, 0.0, FENTE, 0.0],
		[0.30, Vector3(-2.95, 0.0, 0.05), Vector3(0.0, 0, 0), Vector3(-0.6, 0.1, -0.45), Vector3(-1.2, 0, 0), Vector3(-0.5, 0.15, 0), -0.6, 0.0, 0.12, 0.0, PEND, 0.0],
		[0.44, Vector3(-1.55, 0.0, 0.05), Vector3(0.0, 0, 0), Vector3(0.65, 0.0, -0.6), Vector3(-0.25, 0, 0), Vector3(0.45, 0.55, 0), 1.65, 0.7, 0.0, 0.0, FENTE, 0.0],
		[0.72, Vector3(-1.52, -0.05, 0.05), Vector3(0.0, 0, 0), Vector3(0.75, 0.0, -0.65), Vector3(-0.2, 0, 0), Vector3(0.35, 0.55, 0), 1.75, 0.65, 0.0, 0.0, FENTE, 0.0],
		[0.86, Vector3(-1.85, 0.1, 0.15), Vector3(-0.35, 0, 0), Vector3(0.45, 0.0, -0.45), Vector3(-0.5, 0, 0), Vector3(-0.1, 0.25, 0), 1.2, 0.4, 0.0, 0.0, FENTE, 0.0],
		[1.0, Vector3(-0.4, 0, 0.1), Vector3(-0.6, 0, 0), Vector3(-0.2, 0, -0.2), Vector3(-0.5, 0, 0), Vector3(0.05, 0, 0), 0.3, 0.1, 0.0, 0.0, NUL, 0.0]],
	"m_floriste": [
		[0.0, Vector3(-0.5, 0.3, 0.3), Vector3(-1.1, 0, 0), Vector3(-0.5, -0.3, -0.3), Vector3(-1.1, 0, 0), Vector3(0.45, 0, 0), 0.5, 0.8, 0.0, 0.0, GENOU, 0.0],
		[0.25, Vector3(-2.6, 0.2, -0.3), Vector3(-0.3, 0, 0), Vector3(-2.6, -0.2, 0.3), Vector3(-0.3, 0, 0), Vector3(-0.35, 0, 0), -0.4, 0.0, 0.12, 0.0, PEND, 0.0],
		[0.52, Vector3(-1.4, 0.0, 0.4), Vector3(-0.2, 0, 0), Vector3(-1.4, 0.0, -0.4), Vector3(-0.2, 0, 0), Vector3(0.55, 0, 0), 1.4, 0.6, 0.0, 0.0, FENTE, 0.0],
		[0.82, Vector3(-2.4, 0.0, 0.7), Vector3(-0.1, 0, 0), Vector3(-2.4, 0.0, -0.7), Vector3(-0.1, 0, 0), Vector3(-0.2, 0, 0), 0.6, 0.2, 0.0, 0.0, NUL, 0.0],
		[1.0, Vector3(-0.4, 0, 0.2), Vector3(-0.5, 0, 0), Vector3(-0.4, 0, -0.2), Vector3(-0.5, 0, 0), Vector3(0.05, 0, 0), 0.2, 0.1, 0.0, 0.0, NUL, 0.0]],
	"m_fusion": [
		[0.0, Vector3(-0.6, 0.4, 0.25), Vector3(-1.4, 0, 0), Vector3(-0.6, -0.4, -0.25), Vector3(-1.4, 0, 0), Vector3(0.55, 0, 0), 0.4, 0.9, 0.0, 0.0, GENOU, 0.0],
		[0.24, Vector3(-2.6, 0.2, -0.45), Vector3(-0.5, 0, 0), Vector3(-2.6, -0.2, 0.45), Vector3(-0.5, 0, 0), Vector3(-0.45, 0, 0), -0.5, 0.0, 0.15, 0.0, PEND, 0.0],
		[0.42, Vector3(-1.2, 0.6, -0.2), Vector3(-1.5, 0, 0), Vector3(-1.2, -0.6, 0.2), Vector3(-1.5, 0, 0), Vector3(0.3, 0, 0), 0.2, 0.4, 0.08, 0.0, GROUPE, 0.0],
		[0.58, Vector3(-1.6, 0.0, 0.08), Vector3(0.0, 0, 0), Vector3(-1.6, 0.0, -0.08), Vector3(0.0, 0, 0), Vector3(0.5, 0, 0), 1.8, 0.8, 0.0, 0.0, FENTE, 0.0],
		[0.85, Vector3(-1.55, 0.0, 0.12), Vector3(0.0, 0, 0), Vector3(-1.55, 0.0, -0.12), Vector3(0.0, 0, 0), Vector3(0.35, 0, 0), 1.7, 0.6, 0.0, 0.0, FENTE, 0.0],
		[1.0, Vector3(-0.45, 0, 0.15), Vector3(-0.6, 0, 0), Vector3(-0.45, 0, -0.15), Vector3(-0.6, 0, 0), Vector3(0.1, 0, 0), 0.3, 0.1, 0.0, 0.0, NUL, 0.0]],
	# la mort du héros : le choc, les genoux, un regard vers sa main, puis il part en avant (Heros.mourir)
	"mort": [
		[0.0, Vector3(-0.3, 0, -0.3), Vector3(-0.6, 0, 0), Vector3(-0.3, 0, 0.3), Vector3(-0.6, 0, 0), Vector3(0.0, 0, 0), 1.2, 0.0, 0.0, 0.0, NUL, 0.0],
		[0.14, Vector3(0.9, 0, -0.9), Vector3(-0.1, 0, 0), Vector3(0.9, 0, 0.9), Vector3(-0.1, 0, 0), Vector3(-0.75, 0.25, 0), 1.6, 0.4, 0.0, 0.0, PEND, 0.0],
		[0.38, Vector3(0.1, 0, -0.35), Vector3(-0.3, 0, 0), Vector3(-0.5, -0.3, 0), Vector3(-1.7, 0, 0), Vector3(0.35, 0.1, 0), 2.0, 1.9, 0.0, 0.0, A_GENOUX, 0.0],
		[0.72, Vector3(0.2, 0, -0.4), Vector3(-0.2, 0, 0), Vector3(-1.0, -0.2, 0), Vector3(-1.5, 0, 0), Vector3(0.15, 0.1, 0), 2.1, 1.95, 0.0, 0.0, A_GENOUX, 0.0],
		[1.0, Vector3(0.3, 0, -0.5), Vector3(-0.1, 0, 0), Vector3(0.1, 0, 0.4), Vector3(-0.3, 0, 0), Vector3(1.0, 0.1, 0), 2.2, 2.1, 0.0, 0.0, A_GENOUX, 0.0]],
}

var combat: Combat
var heros: Heros
var sorts: Sorts
var magie: Magie
var fougue := 0.0
var actif := ""                          # l'enchaînement en cours
var titre_t := 0.0                       # le nom à l'écran
var lances := 0
var _frein := 0.0
var _t := 0.0
var _plan: Array = []                    # [instant, ce qui se passe], dans l'ordre
var _but: Cible
var _p0 := Vector3.ZERO
var _vol := Vector3.INF                  # où il tient pendant l'enchaînement
var _force := 1.0
var pres := 0.0                          # la caméra se rapproche (0 à 1)
var _bobines: Array[Node3D] = []
var _trains: Array[Node3D] = []


static func de(id: String) -> String:
	return id if LISTE.has(id) else String(COMME.get(id, "combattant"))


## Les classes dans l'ordre où on les propose : les principales, FURRY, Conducteur, puis les autres
static func ordre() -> Array:
	return PRINCIPALES + ["furry", "conducteur", "floriste"] + Specialites.LISTE.keys().filter(func(x: String) -> bool: return not x in PRINCIPALES and x != "furry" and x != "conducteur" and x != "floriste")


func preparer(c: Combat) -> void:
	combat = c
	heros = c.heros
	sorts = c.sorts
	magie = c.magie


## Toucher nourrit un peu (jamais plus vite que FREIN par seconde), parer net beaucoup
func nourrir(q: float, net := false) -> void:
	if actif != "" or Reseau.duel.dans_la_lice():
		return
	if not net:
		q = minf(q, _frein)
		_frein -= q
	var avant := fougue
	fougue = minf(fougue + q, 1.0)
	if avant < 1.0 and fougue >= 1.0:
		Bruits.jouer(heros, "sonnette", heros.global_position, 1.5, 0.0)
		Vfx.onde(sorts, heros.global_position + Vector3.UP * 0.2, Specialites.LISTE[combat.duo[0]].couleur, 3.5, 0.45)


## Ce que valent ses coups à ce niveau (la même progression pour toutes les classes)
func puissance() -> float:
	return 1.0 + 0.045 * float(combat.niveau_heros() - 1)


func pret() -> bool:
	return fougue >= 1.0 and actif == ""


func lancer() -> bool:
	if actif != "" or not heros.actif_combat() or not heros.actif or heros.fige or heros.skate.sur or heros.nage or combat._etourdi > 0.0 or combat.pv <= 0.0:
		return false
	if fougue < 1.0:
		if fougue > 0.05:
			combat.arene.message("Coup de maître : %d %%. Touche, et surtout pare" % int(fougue * 100.0), Color(1.0, 0.85, 0.5))
		return false
	var id := de(combat.duo[0])
	var l := _proches(heros.global_position, float(LISTE[id][3]))
	if l.is_empty():
		combat.arene.message("Coup de maître : personne à portée", Color(1.0, 0.85, 0.5))
		return false
	fougue = 0.0
	lances += 1
	combat.relacher()
	combat.parade = false
	actif = id
	titre_t = 1.5
	_t = 0.0
	_force = (1.0 + 0.5 * float(combat.talents.niveau(combat.duo[0]) >= 10)) * puissance()
	_p0 = heros.global_position
	_vol = Vector3.INF
	# celui que l'on regarde, sinon le plus proche
	var av := (-combat.cam.global_basis.z).slide(Vector3.UP).normalized() if combat.cam else heros.avant_monde()
	l.sort_custom(func(a: Cible, b: Cible) -> bool: return _rang(a, av) < _rang(b, av))
	_but = l[0]
	heros.regarder(_point())
	heros.art("m_" + id, float(LISTE[id][2]), "lame")
	combat._invuln = maxf(combat._invuln, float(LISTE[id][2]) + 0.35)
	combat._coup_t = float(LISTE[id][2]) * 0.95
	combat.arene.ralentir(0.35)
	combat.arene.teinte(Color(Specialites.LISTE[id].couleur).lightened(0.72), 0.5)
	Bruits.jouer(heros, "charge", _p0, 1.1, 5.0)
	Reseau.acte("maitre", [id, _point()])
	_plan = call("_" + id)
	return true


func _rang(c: Cible, av: Vector3) -> float:
	var e := (c.milieu() - _p0).slide(Vector3.UP)
	return e.length() - 9.0 * av.dot(e.normalized()) - (12.0 if c is Boss else 0.0)


func _proches(p: Vector3, r: float) -> Array:
	var l: Array = combat.talents._ennemis(p, r)
	if l.is_empty() and Arene.porte_loin() > 1.0 and Arene.geant() != null:
		l = [Arene.geant()]
	return l


func _point() -> Vector3:
	if not is_instance_valid(_but) or _but.mort:
		var l := _proches(heros.global_position, 16.0)
		if l.is_empty():
			return heros.global_position + heros.avant_monde() * 3.0 + Vector3.UP
		_but = l[0]
	return _but.point_proche(heros.global_position + Vector3.UP * 0.9) if _but is Boss else _but.milieu()


func _frapper(c: Cible, d: float, vers: Vector3, ou := Vector3.INF) -> void:
	if is_instance_valid(c) and not c.mort:
		sorts.toucher(c, d * _force, vers, ou if ou != Vector3.INF else c.milieu())


func _zone(p: Vector3, r: float, d: float, haut := 4.0) -> void:
	for c: Cible in _proches(p, r):
		var q := c.point_proche(p + Vector3.UP) if c is Boss else c.milieu()
		_frapper(c, d, (q - p).slide(Vector3.UP).normalized() * 6.0 + Vector3.UP * haut, q)


## Se déplacer d'un coup, sans jamais traverser un mur ni finir dans le vide
func _aller(p: Vector3) -> void:
	var de_ := heros.global_position
	var e := get_world_3d().direct_space_state
	var h := e.intersect_ray(PhysicsRayQueryParameters3D.create(de_ + Vector3.UP * 0.5, p + Vector3.UP * 0.5, 1))
	if not h.is_empty():
		p = de_.lerp(h.position - Vector3.UP * 0.5, 0.8)
	var s := e.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.5, p - Vector3.UP * 14.0, 1))
	if s.is_empty():
		return
	p.y = maxf(p.y, (s.position as Vector3).y + 0.05)
	heros.global_position = p
	_vol = p


func _sol(p: Vector3) -> Vector3:
	return magie.sol_pres(p, p.y + 1.0)


func _choc(p: Vector3, r: float, col: Color, force: float) -> void:
	Vfx.onde(sorts, p + Vector3.UP * 0.25, col, r, 0.4)
	Vfx.gerbe(sorts, p + Vector3.UP * 0.3, "etincelles", int(16 * force), 1.2 * force, col)
	magie.eclats_visuels(p, col, int(7 * force), r * 0.7, true)
	Bruits.jouer(heros, "boum", p, 1.25 - 0.25 * force, 2.0 + 3.0 * force)
	heros.secouer(0.35 * force)
	combat.arene.hitstop(0.05 * force)


func _physics_process(dt: float) -> void:
	_frein = minf(_frein + dt * 0.045, 0.09)
	titre_t = maxf(titre_t - dt, 0.0)
	pres = move_toward(pres, 1.0 if actif != "" else 0.0, dt * (3.5 if actif != "" else 1.6))
	if actif == "":
		# recharge passive de la jauge W avec le temps (75 s sans rien faire : c'est en touchant, et surtout en parant, qu'elle monte)
		if combat != null and heros != null and heros.actif and combat.pv > 0.0 and not Reseau.duel.dans_la_lice() and fougue < 1.0:
			var avant := fougue
			fougue = minf(fougue + dt / 75.0, 1.0)
			if avant < 1.0 and fougue >= 1.0:
				Bruits.jouer(heros, "sonnette", heros.global_position, 1.5, 0.0)
				Vfx.onde(sorts, heros.global_position + Vector3.UP * 0.2, Specialites.LISTE[combat.duo[0]].couleur, 3.5, 0.45)
		return
	if combat.pv <= 0.0 or heros.fige or not heros.actif_combat():
		_finir()
		return
	_t += dt
	while not _plan.is_empty() and _t >= float(_plan[0][0]):
		(_plan.pop_front()[1] as Callable).call()
	if _vol != Vector3.INF:
		heros.velocity = (_vol - heros.global_position) * 14.0 + Vector3.UP * 0.2
	for i in _bobines.size():
		var b := _bobines[i]
		var a := _t * 5.0 + i * TAU / 3.0
		var c := _point()
		b.global_position = b.global_position.lerp(c + Vector3(cos(a), 0.35 * sin(_t * 4.0 + i), sin(a)) * 3.4, 1.0 - exp(-dt * 9.0))
		b.rotation.y += dt * 9.0
	if _t >= float(LISTE[actif][2]):
		_finir()


func _finir() -> void:
	actif = ""
	_plan = []
	_vol = Vector3.INF
	for b in _bobines:
		b.queue_free()
	_bobines.clear()
	for tr in _trains:
		if is_instance_valid(tr):
			tr.queue_free()
	_trains.clear()


# ---------------------------------------------------------------- les six enchaînements

func _magicien() -> Array:
	var col := Color(0.72, 0.55, 1.0)
	var l := [[0.02, func() -> void:
		_vol = _p0 + Vector3.UP * 2.4
		magie.cercle_runes(_sol(_p0), 3.4, col, 2.4)
		magie.cercle_runes(_sol(_p0), 1.9, Color.WHITE, 2.4, 0.1)]]
	for i in 9:
		l.append([0.45 + 0.1 * i, func() -> void:
			var e := _proches(_p0, 32.0)
			if e.is_empty():
				return
			var c: Cible = e[i % e.size()]
			var p := c.point_proche(heros.global_position) if c is Boss else c.milieu()
			var q := p + Vector3(randf_range(-0.7, 0.7), 0, randf_range(-0.7, 0.7))
			magie.faisceau(q + Vector3.UP * 26.0, q - Vector3.UP * 0.8, 0.3, col if i % 2 else Color(1.0, 0.95, 0.8), 0.28, 4.0)
			_choc(_sol(q), 2.4, col, 0.5)
			_frapper(c, 20.0, Vector3.UP * 2.0, p)])
	for i in 6:
		l.append([1.66 + 0.1 * i, func() -> void:
			var a := heros.bout_arme()
			var p := _point()
			heros.regarder(p)
			var d := (p - a).normalized()
			if i == 0:
				combat.arene.flash_ecran(0.4)
				magie.faisceau(a, a + d * 40.0, 0.85, col, 0.75, 4.0)
				magie.faisceau(a, a + d * 40.0, 0.4, Color.WHITE, 0.75, 6.0)
				Bruits.jouer(heros, "laser", a, 0.6, 8.0)
			heros.secouer(0.25)
			for x: Cible in magie.le_long(a, a + d * 40.0, 1.6):
				_frapper(x, 34.0, d * 3.0)])
	l.append([2.3, func() -> void: _vol = Vector3.INF])
	return l


func _combattant() -> Array:
	var col := Color(1.0, 0.45, 0.2)
	var saut := func(haut: float) -> void:
		var p := _point()
		var e := (p - heros.global_position).slide(Vector3.UP)
		_aller(heros.global_position + e.limit_length(maxf(e.length() - 1.9, 0.0)) * 0.55 + Vector3.UP * haut)
		Bruits.jouer(heros, "dash", heros.global_position, 0.7, 2.0)
	var chute := func(r: float, d: float, f: float) -> void:
		var p := _point()
		heros.regarder(p)
		var e := (p - heros.global_position).slide(Vector3.UP)
		_aller(_sol(heros.global_position + e.limit_length(maxf(e.length() - 1.7, 0.0))))
		_choc(heros.global_position + heros.avant_monde() * 1.2, r, col, f)
		_zone(heros.global_position + heros.avant_monde() * 1.2, r, d, 5.0 * f)
	return [[0.1, saut.bind(2.6)], [0.42, chute.bind(4.6, 46.0, 0.8)],
		[0.78, func() -> void:
			heros.cercle_arme(4.4, col)
			_zone(heros.global_position, 5.0, 44.0)
			Bruits.jouer(heros, "lame", heros.global_position, 0.6, 7.0)
			heros.secouer(0.4)],
		[0.92, func() -> void:
			heros.cercle_arme(4.8, Color.WHITE)
			_zone(heros.global_position, 5.2, 34.0)
			Bruits.jouer(heros, "lame", heros.global_position, 0.75, 7.0)],
		[1.22, saut.bind(5.4)],
		[1.84, func() -> void:
			chute.call(8.0, 120.0, 1.8)
			combat.arene.flash_ecran(0.35)
			for i in 3:
				Danger.piques(sorts, _sol(heros.global_position + heros.avant_monde() * (2.2 + 2.0 * i)), 1.5, Color(0.55, 0.42, 0.36), 7, 1.4 + 0.5 * i, 0.8)]]


func _samourai() -> Array:
	var col := Color(1.0, 0.3, 0.45)
	var traits := []
	var l := [[0.05, func() -> void:
		combat.arene.assombrir(0.55, 0.15, 1.6)
		for i in 10:
			combat.talents._petale(_p0 + Vector3(randf_range(-6, 6), randf_range(2, 5), randf_range(-6, 6)))]]
	for i in 6:
		l.append([0.46 + 0.12 * i, func() -> void:
			var c := _point()
			var a := heros.global_position
			var v := (c - a).slide(Vector3.UP).normalized().rotated(Vector3.UP, 0.0 if i == 0 else 2.2)
			if v == Vector3.ZERO:
				v = heros.avant_monde()
			var b := Vector3(c.x, a.y, c.z) + v * (3.6 if i < 5 else 5.0)
			_aller(_sol(b))
			heros.regarder(heros.global_position + v * 5.0)
			var y := Vector3.UP * randf_range(0.5, 1.7)
			magie.faisceau(a + y, heros.global_position + Vector3.UP * randf_range(0.5, 1.7), 0.05, Color.WHITE, 0.95, 5.0)
			traits.append([a + y, c])
			Bruits.jouer(heros, "dash", heros.global_position, 1.3 + 0.1 * i, 3.0)
			Bruits.jouer(heros, "lame", heros.global_position, 1.4, 1.0)])
	l.append([1.62, func() -> void:                     # la lame claque dans le fourreau : alors seulement, tout s'ouvre
		combat.arene.flash_ecran(0.5)
		combat.arene.hitstop(0.12)
		Bruits.jouer(heros, "metal", heros.global_position, 1.7, 7.0)
		Bruits.jouer(heros, "lame", heros.global_position, 0.45, 10.0)
		heros.secouer(0.7)
		for c: Cible in _proches(_point(), 9.0):
			var m := c.point_proche(heros.global_position + Vector3.UP) if c is Boss else c.milieu()
			for k in 6:
				var d := Vector3(randf_range(-1, 1), randf_range(-0.7, 0.7), randf_range(-1, 1)).normalized() * randf_range(2.0, 4.0)
				magie.faisceau(m - d, m + d, 0.06, col if k % 2 else Color.WHITE, 0.4, 5.0)
				combat.talents._petale(m)
			for k in 6:
				_frapper(c, 42.0, Vector3.UP * 0.8, m)])
	return l


func _athlete() -> Array:
	var col := Color(0.3, 1.0, 0.85)
	var pied := func(d: float, i: int) -> void:
		var p := _point()
		heros.regarder(p)
		var e := (heros.global_position - p).slide(Vector3.UP).normalized()
		_aller(Vector3(p.x, minf(p.y + 0.2, _sol(p).y + 2.6), p.z) + e * 1.35 + Vector3.UP * 0.1 * i)
		magie.etoile(p + Vector3(randf_range(-0.4, 0.4), randf_range(-0.3, 0.5), 0), Color.WHITE if i % 2 else col, 1.5, 0.16)
		_frapper(_but, d, Vector3.UP * 1.4 - e, p)
		combat.arene.hitstop(0.025)
		heros.secouer(0.16)
		Bruits.jouer(heros, "touche", p, 0.95 + 0.06 * i, 3.0)
	var l := [[0.2, func() -> void:
		var a := heros.global_position
		pied.call(34.0, 0)
		magie.faisceau(a + Vector3.UP, heros.global_position + Vector3.UP, 0.16, col, 0.3, 3.0)
		_zone(heros.global_position, 3.0, 12.0, 9.0)]]
	for i in 10:
		l.append([0.46 + 0.082 * i, pied.bind(15.0, i + 1)])
	l.append([1.34, func() -> void:
		_vol += Vector3.UP * 2.6
		Bruits.jouer(heros, "dash", heros.global_position, 0.8, 3.0)])
	l.append([1.72, func() -> void:
		var p := _sol(heros.global_position)
		_aller(p)
		_choc(p, 6.5, col, 1.5)
		_zone(p, 6.5, 96.0, 3.0)
		combat.arene.flash_ecran(0.25)])
	return l


func _scientifique() -> Array:
	var col := Color(0.35, 0.85, 1.0)
	var l := [[0.2, func() -> void:
		for i in 3:
			var n := Node3D.new()
			add_child(n)
			n.top_level = true
			for x: Array in [[SphereMesh.new(), Color(0.75, 0.95, 1.0), 0.42, 0.9], [TorusMesh.new(), Color(1.0, 0.7, 0.3), 0.6, 0.8]]:
				var m := MeshInstance3D.new()
				m.mesh = x[0]
				m.scale = Vector3.ONE * float(x[2])
				m.material_override = Vfx.mat_lumiere(x[1], x[3])
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				n.add_child(m)
			n.global_position = heros.global_position + Vector3.UP * 1.4
			_bobines.append(n)
		Bruits.jouer(heros, "tir", heros.global_position, 0.7, 4.0)]]
	for i in 12:
		l.append([0.6 + 0.11 * i, func() -> void:
			if _bobines.is_empty():
				return
			var c := _point()
			heros.regarder(c)
			var b := _bobines[i % 3]
			_arc(b.global_position, c, col)
			_arc(b.global_position, _bobines[(i + 1) % 3].global_position, Color(0.8, 0.95, 1.0))
			for x: Cible in _proches(c, 5.0):
				_frapper(x, 19.0, Vector3.UP * 0.6)
			Bruits.jouer(heros, "laser", c, 1.4 + 0.05 * i, -2.0)
			heros.secouer(0.08)])
	l.append([1.98, func() -> void:
		var c := _point()
		for b in _bobines:
			_arc(b.global_position, c, Color.WHITE)
			b.queue_free()
		_bobines.clear()
		combat.arene.flash_ecran(0.4)
		Vfx.boule(sorts, c, col, 5.0, 0.45)
		_choc(_sol(c), 7.0, col, 1.6)
		_zone(_sol(c), 7.0, 140.0, 5.0)])
	return l


## Un éclair brisé entre deux points
func _arc(a: Vector3, b: Vector3, col: Color) -> void:
	var p := a
	for i in 5:
		var q := a.lerp(b, (i + 1) / 5.0)
		if i < 4:
			q += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.45
		magie.faisceau(p, q, 0.05, col, 0.14, 5.0)
		p = q


func _hors_la_loi() -> Array:
	var col := Color(0.76, 0.34, 0.96)
	var argent := Color(0.95, 0.96, 1.0)
	var l := [[0.04, func() -> void:
		combat.arene.assombrir(0.48, 0.12, 1.7)
		Vfx.gerbe(sorts, heros.global_position + Vector3.UP * 0.9, "fumee", 18, 1.0)]]
	for i in 8:
		l.append([0.2 + 0.14 * i, func() -> void:
			var c := _point()
			if i % 3 == 0:
				var de_ := heros.global_position
				var a := i * 1.15
				var dist := 5.2 if i < 6 else 4.2
				_aller(_sol(Vector3(c.x + cos(a) * dist, heros.global_position.y, c.z + sin(a) * dist)))
				Vfx.gerbe(sorts, de_ + Vector3.UP * 0.9, "fumee", 10, 0.7)
				Bruits.jouer(heros, "dash", heros.global_position, 1.45, 2.0)
			heros.regarder(c)
			var o := heros.bout_arme(i % 2)
			magie.faisceau(o, c + Vector3(randf_range(-0.25, 0.25), randf_range(-0.2, 0.3), randf_range(-0.25, 0.25)), 0.06, argent if i % 2 else col, 0.16, 6.0)
			Vfx.gerbe(sorts, o, "etincelles", 8, 0.5, argent)
			_frapper(_but, 26.0, (c - o).slide(Vector3.UP).normalized() * 2.5 + Vector3.UP * 0.6, c)
			combat.arene.hitstop(0.02)
			heros.secouer(0.14)
			Bruits.jouer(heros, "tir", o, 1.25 + 0.06 * i, 3.0)])
	l.append([1.56, func() -> void:
		var c := _point()
		var v := (heros.global_position - c).slide(Vector3.UP).normalized()
		if v == Vector3.ZERO:
			v = -heros.avant_monde()
		_aller(_sol(Vector3(c.x, heros.global_position.y, c.z) + v * 2.1))
		heros.regarder(c)
		Bruits.jouer(heros, "dash", heros.global_position, 1.6, 4.0)])
	l.append([1.72, func() -> void:
		var c := _point()
		heros.regarder(c)
		for k in 2:
			var o := heros.bout_arme(k)
			magie.faisceau(o, c, 0.18, argent, 0.35, 8.0)
		combat.arene.flash_ecran(0.45)
		combat.arene.hitstop(0.12)
		_choc(_sol(c), 6.5, col, 1.6)
		_zone(_sol(c), 6.5, 135.0, 5.0)
		Bruits.jouer(heros, "boum", c, 0.85, 8.0)])
	return l


func _furry() -> Array:
	var col := Color(1.0, 0.35, 0.6)
	return [
		[0.05, func() -> void:
			combat.arene.assombrir(0.5, 0.12, 1.0)
			Vfx.gerbe(sorts, heros.global_position + Vector3.UP * 0.9, "magie", 30, 1.2, col)],
		[0.45, func() -> void:
			heros.activer_loup_garou(10.0)
			magie.etoile(heros.global_position + Vector3.UP * 1.4, col, 3.4, 0.55)
			combat.arene.flash_ecran(0.35)
			combat.arene.message("FUREUR SAUVAGE (10 s) : ×1,5 taille · ×1,5 vitesse · ×1,5 dégâts · parades ×1,5 !", col)
			var p := _sol(heros.global_position)
			_choc(p, 7.5, col, 1.5)
			_zone(p, 7.5, 90.0, 5.0)],
		[0.9, func() -> void:
			var c := _point()
			heros.regarder(c)
			var f_loup := combat.arme().duplicate()
			f_loup.couleur = col
			for a in [-0.35, 0.0, 0.35]:
				combat.maniement._lancer_croissant(f_loup, 55.0 * _force, c, a, 26.0, 1.8)
			Bruits.jouer(heros, "lame", heros.global_position, 0.75, 5.0)],
	]


func _conducteur() -> Array:
	var col := Color(1.0, 0.56, 0.14)
	var phare := Color(1.0, 0.96, 0.72)
	var cible0 := _point()
	var dir := (cible0 - _p0).slide(Vector3.UP).normalized()
	if dir == Vector3.ZERO:
		dir = heros.avant_monde()
	var sol_cible := _sol(cible0)
	var depart := sol_cible - dir * 34.0 + Vector3.UP * 5.2
	var arrivee := sol_cible + dir * 26.0 + Vector3.UP * 0.4
	var recules := {}
	var l := [[0.04, func() -> void:
		combat.arene.assombrir(0.45, 0.12, 1.7)
		combat.arene.message("BB-26000 CORAIL EN APPROCHE — DÉGAGEZ LA VOIE !", col)
		Bruits.jouer(heros, "sonnette", _p0, 0.75, 8.0)
		Bruits.jouer(heros, "charge", _p0, 0.65, 6.0)
		_rails_ciel(depart, arrivee)
		Vfx.flash(sorts, depart + Vector3.UP * 1.5, phare, 16.0, 28.0, 0.8)]]
	l.append([0.28, func() -> void:
		var pack := _bb26000(depart, arrivee)
		var tr: Node3D = pack[0]
		var entries: Array = pack[1]
		_trains.append(tr)
		var maj_opacite := func(a: float) -> void:
			var fantome := clampf(1.0 - a, 0.0, 1.0)
			for ent: Array in entries:
				var m: StandardMaterial3D = ent[0]
				var bc: Color = ent[1]
				var be: Color = ent[2]
				var be_s: float = ent[3]
				var c_mix := bc.lerp(Color(0.62, 0.88, 1.0, bc.a), fantome * 0.65)
				m.albedo_color = Color(c_mix.r, c_mix.g, c_mix.b, a)
				m.emission_enabled = be_s > 0.01 or fantome > 0.04
				m.emission = be.lerp(Color(0.55, 0.85, 1.0), fantome * (0.35 if be_s > 0.5 else 0.9))
				m.emission_energy_multiplier = be_s * a + fantome * 1.6
		maj_opacite.call(0.14)
		var tw_op := tr.create_tween()
		tw_op.tween_method(maj_opacite, 0.14, 1.0, 0.48).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw_op.tween_interval(0.52)
		tw_op.tween_method(maj_opacite, 1.0, 0.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		var tw := tr.create_tween()
		tw.tween_property(tr, "global_position", arrivee, 1.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void:
			if is_instance_valid(tr):
				tr.queue_free())
		Bruits.jouer(heros, "metal", depart, 0.55, 10.0)
		heros.secouer(0.35)])
	# trois chocs successifs : locomotive BB-26000 puis les 2 voitures Corail qui percutent et repoussent tout
	for k in 3:
		l.append([0.76 + 0.24 * k, func() -> void:
			var p := _point()
			heros.regarder(p)
			var prev := Sorts.element_courant
			Sorts.element_courant = "lumiere"
			_choc(_sol(p), 6.2 + 1.0 * k, col if k % 2 == 0 else phare, 1.2 + 0.2 * k)
			for c: Cible in _proches(p, 8.5):
				var q := c.point_proche(p + Vector3.UP) if c is Boss else c.milieu()
				var deg_base := 36.0 + 12.0 * k
				if not c is Boss:
					deg_base *= 1.6                  # ce qui n'est pas un boss vole ; une élite tient quand même debout
				_frapper(c, deg_base, dir * (26.0 if not c is Boss else 14.0) + Vector3.UP * (8.5 if not c is Boss else 5.0), q)
				var cid := c.get_instance_id()
				if k == 0 and not recules.has(cid):
					recules[cid] = true
					_reculer_train(c, dir)
			Sorts.element_courant = prev
			Bruits.jouer(heros, "metal", p, 0.85 - 0.1 * k, 8.0)
			if k == 0:
				combat.arene.flash_ecran(0.45)])
	l.append([1.56, func() -> void:
		var p := _sol(_point())
		var prev := Sorts.element_courant
		Sorts.element_courant = "lumiere"
		combat.arene.flash_ecran(0.55)
		combat.arene.hitstop(0.14)
		Vfx.boule(sorts, p + Vector3.UP * 1.5, phare, 6.5, 0.45)
		_choc(p, 10.0, col, 1.95)
		for c: Cible in _proches(p, 10.0):
			var q := c.point_proche(p + Vector3.UP) if c is Boss else c.milieu()
			var deg_fin := 100.0
			if not c is Boss:
				deg_fin *= 1.6
			_frapper(c, deg_fin, dir * 24.0 + Vector3.UP * 7.5, q)
			var cid := c.get_instance_id()
			if not recules.has(cid):
				recules[cid] = true
				_reculer_train(c, dir)
		Sorts.element_courant = prev
		Bruits.jouer(heros, "boum", p, 0.65, 10.0)])
	return l


## Fait reculer n'importe quel mob ou boss selon sa taille (Grosh ~6,5 m, Monsieur Soleil ~10,4 m, petits mobs ~16 m)
func _reculer_train(c: Cible, dir: Vector3) -> void:
	if not is_instance_valid(c) or c.mort:
		return
	var d_horiz := dir.slide(Vector3.UP).normalized()
	if d_horiz == Vector3.ZERO:
		d_horiz = heros.avant_monde()
	if not c is Boss:
		c.projeter(d_horiz * 26.0 + Vector3.UP * 8.5)
		return
	var b := c as Boss
	if b is BossGeant or b is BossChaine or b is BossHydre:
		return                               # un dragon, une hydre ou un ver ne se poussent pas
	var g: float = maxf(float(b.fiche.get("geant", 3.0)), 1.5)
	var dist := clampf(26.0 / g, 5.5, 14.0)
	var p0 := b.global_position
	var dest := p0 + d_horiz * dist
	var esp := get_world_3d().direct_space_state
	var mur := esp.intersect_ray(PhysicsRayQueryParameters3D.create(p0 + Vector3.UP * 1.6, dest + Vector3.UP * 1.6, 1))
	if not mur.is_empty():
		dest = p0.lerp((mur.position as Vector3) - Vector3.UP * 1.6, 0.82)
	var sol := esp.intersect_ray(PhysicsRayQueryParameters3D.create(dest + Vector3.UP * 4.5, dest - Vector3.UP * 16.0, 1))
	if sol.is_empty():
		# évite de pousser le boss dans le vide hors de l'arène : on teste à mi-distance
		var mi := p0.lerp(dest, 0.5)
		var sol_mi := esp.intersect_ray(PhysicsRayQueryParameters3D.create(mi + Vector3.UP * 4.5, mi - Vector3.UP * 16.0, 1))
		if sol_mi.is_empty():
			return
		dest = Vector3(mi.x, maxf((sol_mi.position as Vector3).y, p0.y), mi.z)
	else:
		dest.y = maxf((sol.position as Vector3).y, p0.y)
	Vfx.gerbe(sorts, p0 + Vector3.UP * 0.4, "poussiere", 28, 1.8)
	var tw := b.create_tween()
	tw.tween_property(b, "global_position", dest, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Rails fantômes dans le ciel qui apparaissent petit à petit en avance et disparaissent derrière le train
func _rails_ciel(depart: Vector3, arrivee: Vector3) -> void:
	var n := 14
	var long_seg := depart.distance_to(arrivee) / float(n)
	for i in n:
		var t0 := float(i) / float(n)
		var t1 := float(i + 1) / float(n)
		var p_mil := depart.lerp(arrivee, (t0 + t1) * 0.5)
		var seg := Node3D.new()
		sorts.add_child(seg)
		seg.top_level = true
		seg.global_position = p_mil
		seg.look_at(arrivee, Vector3.UP)
		_trains.append(seg)
		var m_rail := StandardMaterial3D.new()
		m_rail.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m_rail.albedo_color = Color(0.85, 0.92, 1.0, 0.0)
		m_rail.emission_enabled = true
		m_rail.emission = Color(1.0, 0.65, 0.25)
		m_rail.emission_energy_multiplier = 2.0
		var m_trav := StandardMaterial3D.new()
		m_trav.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m_trav.albedo_color = Color(0.42, 0.3, 0.22, 0.0)
		m_trav.emission_enabled = true
		m_trav.emission = Color(0.7, 0.85, 1.0)
		m_trav.emission_energy_multiplier = 0.65
		for sx in [-0.95, 0.95]:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.14, 0.14, long_seg * 1.06)
			mi.mesh = bm
			mi.material_override = m_rail
			mi.position = Vector3(sx, 0.0, 0.0)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			seg.add_child(mi)
		for k in 3:
			var tr := MeshInstance3D.new()
			var bmt := BoxMesh.new()
			bmt.size = Vector3(2.55, 0.1, 0.28)
			tr.mesh = bmt
			tr.material_override = m_trav
			tr.position = Vector3(0.0, -0.1, (float(k) - 1.0) * long_seg * 0.32)
			tr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			seg.add_child(tr)
		seg.scale = Vector3(0.3, 0.3, 0.3)
		var maj_rail := func(a: float) -> void:
			m_rail.albedo_color.a = a
			m_trav.albedo_color.a = a * 0.85
			m_rail.emission_energy_multiplier = 2.2 * a
			m_trav.emission_energy_multiplier = 0.7 * a
		var delai_app := 0.04 * float(i)
		var maintien := 0.55 + 0.055 * float(i)
		var tw := seg.create_tween()
		tw.tween_interval(delai_app)
		tw.tween_property(seg, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_method(maj_rail, 0.0, 0.92, 0.18)
		tw.tween_interval(maintien)
		tw.tween_method(maj_rail, 0.92, 0.0, 0.32)
		tw.parallel().tween_property(seg, "scale", Vector3(0.6, 0.1, 0.6), 0.32)
		tw.tween_callback(func() -> void:
			if is_instance_valid(seg):
				seg.queue_free())


## Modèle 3D Blender de la locomotive SNCF BB-26000 Sybic + 2 voitures Corail
func _bb26000(pos: Vector3, vers: Vector3) -> Array:
	var racine := Node3D.new()
	sorts.add_child(racine)
	racine.top_level = true
	racine.global_position = pos
	racine.look_at(vers, Vector3.UP)
	var modele: Node3D = (load("res://assets/monde/bb26000_corail.glb") as PackedScene).instantiate()
	modele.rotation.y = PI
	racine.add_child(modele)
	var entries: Array = []
	for mi in modele.find_children("*", "MeshInstance3D", true, false):
		var m_inst := mi as MeshInstance3D
		m_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if m_inst.mesh == null:
			continue
		for s in m_inst.mesh.get_surface_count():
			var src := m_inst.get_active_material(s)
			var mat := StandardMaterial3D.new()
			if src is StandardMaterial3D:
				mat = (src as StandardMaterial3D).duplicate() as StandardMaterial3D
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m_inst.set_surface_override_material(s, mat)
			entries.append([mat, mat.albedo_color, mat.emission, mat.emission_energy_multiplier if mat.emission_enabled else 0.0])
	return [racine, entries]


func _floriste() -> Array:
	# Frühlingskühlschrank : le gros frigo vintage (sans roues !) s'écrase avec une gerbe d'étincelles,
	# libère un cyclone de vraies fleurs 3D et fait pousser un champ fleuri (soin + dégâts).
	var cible := _sol(_point())
	var rose := Color(1.0, 0.54, 0.76)
	var or_c := Color(1.0, 0.85, 0.25)
	var frigo_ref: Array = [null]
	return [
		[0.05, func() -> void:
			combat.arene.message("« Frisch aus dem Kühlschrank ! »", Color(1.0, 0.68, 0.84))
			magie.cercle_runes(cible, 7.0, rose, 1.9)
			Bruits.jouer(heros, "incante", _p0, 1.15, 3.0)
			var fr: Node3D = (load("res://assets/monde/vehicule_frigo.glb") as PackedScene).instantiate()
			sorts.add_child(fr)
			fr.top_level = true
			fr.global_position = cible + Vector3.UP * 15.0
			fr.rotation = Vector3(0.24, randf_range(0.0, TAU), 0.14)
			fr.scale = Vector3.ONE * 3.1
			Toon.appliquer(fr, 0.014, false)
			_trains.append(fr)
			frigo_ref[0] = fr
			var tw := fr.create_tween()
			tw.tween_property(fr, "global_position", cible + Vector3.UP * 0.12, 0.56).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(fr, "rotation:x", 0.0, 0.56).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(fr, "rotation:z", 0.0, 0.56).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)],
		[0.64, func() -> void:
			_choc(cible, 10.5, rose, 1.25)
			_zone(cible, 10.8, 95.0, 5.5)
			# Énorme gerbe d'étincelles métalliques sous le frigo lourd !
			Bruits.jouer(heros, "crisse", cible, 0.8, 4.0)
			Vfx.gerbe(sorts, cible + Vector3.UP * 0.35, "etincelles", 48, 1.65, Color(1.0, 0.74, 0.22))
			Vfx.gerbe(sorts, cible + Vector3.UP * 1.2, "magie", 28, 1.2, Color(0.75, 0.90, 1.0))
			combat.soigner(combat.pv_max * 0.12)],
		[1.12, func() -> void:
			# Éclosion d'un immense champ de vraies fleurs 3D + pluie de fleurs dans les airs (soin + dégâts continus) !
			var champ := Talents.ChampFleurs.new()
			champ.talents = combat.talents
			champ.rayon = 11.5
			champ.duree = 8.0
			champ.degats = 9.0 * _force
			champ.soin_pct = 0.014
			champ.nb_touffes = 16
			champ.nb_air = 18
			sorts.add_child(champ)
			champ.global_position = cible
			_choc(cible, 13.5, or_c, 1.4)
			_zone(cible, 13.5, 160.0, 7.5)
			combat.arene.message("« Wunderschön ! »", or_c)],
		[1.82, func() -> void:
			var fr: Node3D = frigo_ref[0] as Node3D
			if is_instance_valid(fr):
				var tw := fr.create_tween()
				tw.tween_property(fr, "scale", Vector3.ONE * 0.05, 0.26)
				tw.tween_callback(func() -> void:
					if is_instance_valid(fr):
						fr.queue_free())],
	]
