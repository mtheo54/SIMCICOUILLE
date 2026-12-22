class_name LigneReglage
extends Control
## Une ligne de réglage : choix dans une liste (‹ Haut ›) ou curseur. Souris, flèches du clavier ou manette.

var nom := ""
var choix: Array = []            # liste de textes ; vide : curseur
var valeur := 0.0                # indice du choix, ou valeur du curseur
var mini := 0.0
var maxi := 1.0
var cran := 0.05
var format := "%.2f"
var quand: Callable
var _k := 0.0
var _tire := false


static func liste(n: String, options: Array, i: int, q: Callable) -> LigneReglage:
	var l := LigneReglage.new()
	l.nom = n
	l.choix = options
	l.valeur = i
	l.maxi = options.size() - 1
	l.cran = 1.0
	l.quand = q
	return l


static func curseur(n: String, a: float, b: float, pas: float, v: float, f: String, q: Callable) -> LigneReglage:
	var l := LigneReglage.new()
	l.nom = n
	l.mini = a
	l.maxi = b
	l.cran = pas
	l.valeur = v
	l.format = f
	l.quand = q
	return l


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(720, 54)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(grab_focus)
	focus_entered.connect(func(): ThemeOnirique.son(self, 620.0))


func _changer(v: float) -> void:
	if not choix.is_empty():
		v = wrapf(v, 0.0, choix.size())
	v = clampf(snappedf(v, cran), mini, maxi)
	if is_equal_approx(v, valeur):
		return
	valeur = v
	ThemeOnirique.son(self, 780.0)
	quand.call(valeur)
	queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_left", true):
		_changer(valeur - cran)
		accept_event()
	elif e.is_action_pressed("ui_right", true) or (not choix.is_empty() and e.is_action_pressed("ui_accept")):
		_changer(valeur + cran)
		accept_event()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_tire = e.pressed and choix.is_empty()
		if e.pressed and not choix.is_empty():
			_changer(valeur + (-1.0 if e.position.x < size.x * 0.72 and e.position.x > size.x * 0.45 else 1.0))
		elif _tire:
			_au_curseur(e.position.x)
	elif e is InputEventMouseMotion and _tire:
		_au_curseur(e.position.x)


func _au_curseur(x: float) -> void:
	_changer(lerpf(mini, maxi, clampf(inverse_lerp(size.x * 0.48, size.x * 0.84, x), 0.0, 1.0)))


func _process(dt: float) -> void:
	var c := 1.0 if has_focus() else 0.0
	if not is_equal_approx(_k, c):
		_k = move_toward(_k, c, dt * 7.0)
		queue_redraw()


func _draw() -> void:
	var o := ThemeOnirique.OR
	var f := ThemeOnirique.normal()
	var y := size.y * 0.5 + 9.0
	draw_rect(Rect2(Vector2.ZERO, size - Vector2(0, 4)), Color(1, 1, 1, 0.045 + 0.075 * _k))
	draw_rect(Rect2(0, 0, 4, size.y - 4), Color(o, _k))
	draw_string(f, Vector2(22, y), nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, ThemeOnirique.TEXTE)
	if choix.is_empty():
		var a := size.x * 0.48
		var b := size.x * 0.84
		var m := size.y * 0.5 - 2.0
		var x := lerpf(a, b, inverse_lerp(mini, maxi, valeur))
		draw_line(Vector2(a, m), Vector2(b, m), Color(1, 1, 1, 0.2), 5.0)
		draw_line(Vector2(a, m), Vector2(x, m), o, 5.0)
		draw_circle(Vector2(x, m), 8.0 + 2.0 * _k, Color.WHITE)
		draw_string(f, Vector2(size.x * 0.86, y), format % valeur, HORIZONTAL_ALIGNMENT_RIGHT, size.x * 0.12, 24, ThemeOnirique.TEXTE)
	else:
		var a := size.x * 0.48
		var l := size.x * 0.5
		draw_string(ThemeOnirique.gras(), Vector2(a, y), String(choix[int(valeur)]), HORIZONTAL_ALIGNMENT_CENTER, l, 25, o if _k > 0.5 else ThemeOnirique.TEXTE)
		for s in [-1.0, 1.0]:
			var cx: float = a + 14.0 if s < 0.0 else a + l - 14.0
			var cy := size.y * 0.5 - 2.0
			draw_polyline([Vector2(cx - s * 4, cy - 8), Vector2(cx + s * 4, cy), Vector2(cx - s * 4, cy + 8)], Color(o, 0.45 + 0.55 * _k), 3.0, true)
