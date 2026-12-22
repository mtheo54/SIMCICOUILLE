class_name ThemeOnirique
extends RefCounted
## Thème commun des menus : panneaux sombres arrondis, boutons qui s'éclairent au survol, accent doré.

const ACCENT := Color(1.0, 0.78, 0.35)
const FOND := Color(0.07, 0.06, 0.12, 0.88)
const TEXTE := Color(0.96, 0.94, 0.9)


static func _boite(fond: Color, bord: Color, rayon := 12, epaisseur := 2) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = fond
	b.border_color = bord
	b.set_border_width_all(epaisseur)
	b.set_corner_radius_all(rayon)
	b.content_margin_left = 18
	b.content_margin_right = 18
	b.content_margin_top = 10
	b.content_margin_bottom = 10
	return b


static func creer() -> Theme:
	var t := Theme.new()
	t.default_font_size = 19
	t.set_color("font_color", "Label", TEXTE)
	t.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.8))
	t.set_constant("outline_size", "Label", 4)
	t.set_stylebox("panel", "PanelContainer", _boite(FOND, Color(1, 1, 1, 0.12), 18))
	t.set_stylebox("normal", "Button", _boite(Color(0.16, 0.14, 0.26, 0.95), Color(1, 1, 1, 0.12)))
	t.set_stylebox("hover", "Button", _boite(Color(0.3, 0.24, 0.45, 1.0), ACCENT))
	t.set_stylebox("pressed", "Button", _boite(Color(0.45, 0.33, 0.12, 1.0), ACCENT))
	t.set_stylebox("focus", "Button", _boite(Color(0, 0, 0, 0), ACCENT, 12, 2))
	t.set_stylebox("disabled", "Button", _boite(Color(0.12, 0.12, 0.16, 0.8), Color(1, 1, 1, 0.05)))
	t.set_color("font_color", "Button", TEXTE)
	t.set_color("font_hover_color", "Button", Color(1, 1, 1))
	t.set_color("font_pressed_color", "Button", Color(1, 0.95, 0.8))
	t.set_stylebox("normal", "LineEdit", _boite(Color(0.1, 0.09, 0.16, 1.0), Color(1, 1, 1, 0.18), 10))
	t.set_stylebox("focus", "LineEdit", _boite(Color(0.1, 0.09, 0.16, 1.0), ACCENT, 10))
	t.set_color("font_color", "LineEdit", TEXTE)
	t.set_stylebox("slider", "HSlider", _boite(Color(0.2, 0.18, 0.3, 1.0), Color(0, 0, 0, 0), 4, 0))
	t.set_stylebox("grabber_area", "HSlider", _boite(ACCENT.darkened(0.2), Color(0, 0, 0, 0), 4, 0))
	t.set_stylebox("grabber_area_highlight", "HSlider", _boite(ACCENT, Color(0, 0, 0, 0), 4, 0))
	t.set_color("font_color", "CheckBox", TEXTE)
	return t


static func titre(texte: String, taille := 44) -> Label:
	var l := Label.new()
	l.text = texte
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", ACCENT)
	l.add_theme_constant_override("outline_size", 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func texte(t: String, taille := 16, couleur := Color(0.85, 0.83, 0.8)) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func bouton(t: String, action: Callable, largeur := 320) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(largeur, 48)
	b.pressed.connect(action)
	return b


## Ligne de choix de la qualité (Bas, Moyen, Haut, Ultra) + description
static func choix_qualite(quand_change: Callable) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var desc := texte("", 14)
	desc.custom_minimum_size = Vector2(560, 0)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var groupe := ButtonGroup.new()
	for i in 4:
		var b := Button.new()
		b.text = Qualite.NOMS[i]
		b.toggle_mode = true
		b.button_group = groupe
		b.custom_minimum_size = Vector2(130, 44)
		b.button_pressed = i == Qualite.niveau
		b.pressed.connect(func():
			Qualite.niveau = i
			Qualite.sauver()
			desc.text = description(i)
			quand_change.call())
		h.add_child(b)
	desc.text = description(Qualite.niveau)
	v.add_child(h)
	v.add_child(desc)
	return v


static func description(i: int) -> String:
	var V := Qualite.VALEURS
	return "Herbe : %d m autour de toi · arbres jusqu'à %d m (simplifiés au-delà de %d m) · relief du sol : %s · ombres : %s · brouillard %s · %d animaux" % [
		(int(V["herbe_rayon"][i]) * 2 + 1) * 12, int(V["portee_arbres"][i]), int(V["lod_arbres"][i]),
		("non" if V["details_sol"][i] == 0.0 else "%d m" % int(V["details_sol"][i])),
		("non" if V["ombres"][i] == 0.0 else "%d m" % int(V["ombres"][i])),
		["marqué", "léger", "très léger", "à peine"][i], int(V["animaux"][i])]
