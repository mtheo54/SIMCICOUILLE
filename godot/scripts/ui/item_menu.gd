class_name ItemMenu
extends Button
## Ligne de menu sans cadre : au survol (souris, clavier ou manette) le texte glisse, passe à l'or, et un trait
## de lumière incliné s'ouvre derrière lui.

var libelle := ""
var taille := 44
var k := 0.0


func _init(t := "", action := Callable(), t_police := 44) -> void:
	libelle = t
	taille = t_police
	flat = true
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(430, t_police * 1.28)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for e in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(e, StyleBoxEmpty.new())
	mouse_entered.connect(func(): if not Touches.manette: grab_focus())
	focus_entered.connect(func(): ThemeOnirique.son(self, 620.0))
	pressed.connect(func():
		ThemeOnirique.son(get_tree().root, 930.0, 0.14, -12.0)
		if action.is_valid():
			action.call())


func _process(dt: float) -> void:
	var c := 1.0 if has_focus() else 0.0
	if not is_equal_approx(k, c):
		k = move_toward(lerpf(k, c, 1.0 - exp(-dt * 16.0)), c, dt * 0.4)
		queue_redraw()


func _draw() -> void:
	var h := size.y
	if k > 0.01:
		var l := size.x * k
		var o := ThemeOnirique.OR
		draw_polygon([Vector2(0, h), Vector2(h * 0.25, 0), Vector2(l, 0), Vector2(l - h * 0.25, h)],
			[Color(o, 0.42 * k), Color(o, 0.42 * k), Color(o, 0.0), Color(o, 0.0)])
		draw_polygon([Vector2(-6, h), Vector2(-6 + h * 0.25, 0), Vector2(h * 0.25, 0), Vector2(0, h)], [o, o, o, o])
	var f := ThemeOnirique.gras()
	var p := Vector2(16.0 + 16.0 * k, h * 0.5 + (f.get_ascent(taille) - f.get_descent(taille)) * 0.5)
	draw_string(f, p + Vector2(0, 3), libelle, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, Color(0, 0, 0, 0.5))
	draw_string(f, p, libelle, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, ThemeOnirique.TEXTE.lerp(Color(1.0, 0.93, 0.72), k))
