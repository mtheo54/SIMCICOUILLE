class_name Picto
extends RefCounted
## Pictogrammes des menus (assets/ui/menus.png, fabriqués par tools/icones/make_menus.js)

const NOMS := ["reprendre", "forge", "fiche", "carte", "reglages", "monde", "banc", "accueil", "quitter", "image", "ecran", "son", "commandes", "jeu", "acces", "puce", "quetes", "amis"]

static var _planche: Texture2D


static func dessiner(ci: CanvasItem, nom: String, c: Vector2, demi: float, teinte := Color.WHITE) -> void:
	if nom == "clan":
		Blason.fanion(ci, {"blason": "epee", "teinte": 0}, c + Vector2(-demi * 0.55, demi * 0.95), demi * 1.8)
		return
	if _planche == null:
		_planche = load("res://assets/ui/menus.png")
	var i := NOMS.find(nom)
	ci.draw_texture_rect_region(_planche, Rect2(c - Vector2(demi, demi), Vector2(demi, demi) * 2.0), Rect2(Vector2(i % 8, i / 8) * 256.0, Vector2(256, 256)), teinte)
