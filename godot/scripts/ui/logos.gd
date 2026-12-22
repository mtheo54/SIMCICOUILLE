class_name Logos
extends RefCounted
## Logos des sorts : une seule planche (assets/ui/sorts.png) fabriquée par tools/icones/make_icones.js.
## Cases dans l'ordre : une par recette, puis élément × forme (sorts inventés à la Forge), puis les éléments seuls.

const CASE := 192.0
const COLONNES := 12
const ELEMENTS := ["feu", "glace", "foudre", "vent", "terre", "lumiere", "vide", "arcane", "sang", "lune"]
const FORMES := ["projectile", "rayon", "cercle", "nova", "pluie", "orbes", "mur", "bouclier", "faille"]

static var _planche: Texture2D         # gardée : dessiner n'empêche pas la texture d'être libérée
static var _rang := {}                  # nom de recette → numéro de case


static func _case_sort(r: Dictionary) -> int:
	if _rang.is_empty():
		for i in Runes.RECETTES.size():
			_rang[Runes.RECETTES[i].nom] = i
	if _rang.has(r.nom):
		return _rang[r.nom]
	return Runes.RECETTES.size() + ELEMENTS.find(String(r.element)) * FORMES.size() + FORMES.find(String(r.forme))


static func _dessiner(ci: CanvasItem, i: int, c: Vector2, r: float, teinte: Color) -> void:
	if _planche == null:
		_planche = load("res://assets/ui/sorts.png")
	var src := Rect2(Vector2(i % COLONNES, floorf(float(i) / COLONNES)) * CASE, Vector2(CASE, CASE))
	ci.draw_texture_rect_region(_planche, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), src, teinte)


## Le logo d'un sort compilé (Runes.compiler), centré en c, de demi-largeur r
static func sort(ci: CanvasItem, r: Dictionary, c: Vector2, demi: float, teinte := Color.WHITE) -> void:
	_dessiner(ci, _case_sort(r), c, demi, teinte)


static func element(ci: CanvasItem, id: String, c: Vector2, demi: float, teinte := Color.WHITE) -> void:
	_dessiner(ci, Runes.RECETTES.size() + ELEMENTS.size() * FORMES.size() + ELEMENTS.find(id), c, demi, teinte)
