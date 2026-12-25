class_name Mines
extends Node3D

const LISTE := [
	{"id": "mine0", "nom": "La Cuivrée", "pages": ["Poing de géant", "Aimant géant", "Golem"]},
	{"id": "mine1", "nom": "La Blanche", "pages": ["Avalanche", "Bulles", "Arrêt du temps"]},
	{"id": "mine2", "nom": "La Braise", "pages": ["Geysers", "Feu d'artifice", "Phénix"]},
	{"id": "mine3", "nom": "La Violette", "pages": ["Meute", "Boule à facettes", "Chute vers le ciel"]},
]


## La mine qui garde cette page
static func ou_page(nom: String) -> String:
	for x in LISTE:
		if x.pages.has(nom):
			return x.id
	return ""
