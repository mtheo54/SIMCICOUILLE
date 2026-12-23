class_name LigneReglage
extends Control
## Une ligne de réglage en papier découpé : choix dans une liste (‹ Haut ›), curseur, ou touche à redéfinir.
## Souris, flèches du clavier ou manette. Un choix impossible sur cette machine est sauté.

const BLANC := Decoupe.BLANC
const NOIR := Decoupe.NOIR

var nom := ""
var aide := ""
var cout := -1                   # -1 : ne pas montrer ; 0 à 3 : effet sur les images par seconde
var choix: Array = []            # liste de textes ; vide : curseur
var bloques: Array = []          # numéros des choix impossibles
var valeur := 0.0                # indice du choix, ou valeur du curseur
var mini := 0.0
var maxi := 1.0
var cran := 0.05
var format := "%.2f"
var action := ""                 # touche à redéfinir (Touches.ACTIONS)
var quand: Callable
var relire: Callable             # donne la valeur actuelle (après une remise à zéro)
var _k := 0.0
var _tire := false
var _ecoute := false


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


static func touche(n: String, id: String, q: Callable) -> LigneReglage:
	var l := LigneReglage.new()
	l.nom = n
	l.action = id
	l.quand = q
	return l


func avec(a: String, c := -1) -> LigneReglage:
	aide = a
	cout = c
	return self


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(720, 50)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_filter = Control.MOUSE_FILTER_PASS      # la molette fait défiler la liste
	mouse_entered.connect(func():
		if not _ecoute and not Touches.manette:
			grab_focus())
	focus_entered.connect(func(): ThemeOnirique.son(self, 620.0))


func _changer(v: float, sens := 1.0) -> void:
	if not choix.is_empty():
		v = wrapf(v, 0.0, choix.size())
		for i in choix.size():
			if not bloques.has(int(v)):
				break
			v = wrapf(v + sens, 0.0, choix.size())
	v = clampf(snappedf(v, cran), mini, maxi)
	if is_equal_approx(v, valeur):
		return
	valeur = v
	ThemeOnirique.son(self, 780.0)
	quand.call(valeur)
	queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if action != "":
		if e.is_action_pressed("ui_accept") or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
			_ecoute = true
			queue_redraw()
			accept_event()
		return
	if Touches.cran(e, "ui_left"):
		_changer(valeur - cran, -1.0)
		accept_event()
	elif Touches.cran(e, "ui_right") or (not choix.is_empty() and e.is_action_pressed("ui_accept")):
		_changer(valeur + cran)
		accept_event()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_tire = e.pressed and choix.is_empty()
		if e.pressed and not choix.is_empty():
			var s := -1.0 if e.position.x < size.x * 0.72 and e.position.x > size.x * 0.45 else 1.0
			_changer(valeur + s, s)
		elif _tire:
			_au_curseur(e.position.x)
		accept_event()
	elif e is InputEventMouseMotion and _tire:
		_au_curseur(e.position.x)


## Écoute de la nouvelle touche ou du nouveau bouton (Échap ou le bouton Menu : annuler)
func _input(e: InputEvent) -> void:
	if not _ecoute:
		return
	var code := 0
	if e is InputEventKey and e.pressed and not e.echo:
		code = e.physical_keycode
	elif e is InputEventMouseButton and e.pressed:
		code = -e.button_index
	var b := -1
	if e is InputEventJoypadButton and e.pressed:
		b = e.button_index
	elif e is InputEventJoypadMotion and e.axis >= JOY_AXIS_TRIGGER_LEFT and e.axis_value > 0.6:
		b = 100 + e.axis
	if b >= 0:
		get_viewport().set_input_as_handled()
		_ecoute = false
		if b != JOY_BUTTON_START and not Touches.au_stick(action):
			var autre := Touches.changer_bouton(action, b)
			ThemeOnirique.son(self, 880.0)
			quand.call(autre)
		queue_redraw()
		return
	if code == 0:
		return
	get_viewport().set_input_as_handled()
	_ecoute = false
	if code != KEY_ESCAPE:
		var autre := Touches.changer(action, code)
		ThemeOnirique.son(self, 880.0)
		quand.call(autre)
	queue_redraw()


func _au_curseur(x: float) -> void:
	_changer(lerpf(mini, maxi, clampf(inverse_lerp(size.x * 0.48, size.x * 0.82, x), 0.0, 1.0)))


func _process(dt: float) -> void:
	var c := 1.0 if has_focus() else 0.0
	if not is_equal_approx(_k, c):
		_k = move_toward(_k, c, dt * 9.0)
		queue_redraw()
	if _ecoute:
		if not has_focus():
			_ecoute = false
		queue_redraw()


func _draw() -> void:
	var h := size.y - 8.0
	var dx := 10.0 * _k
	var pts := Decoupe.froisser(Decoupe.biais(Vector2(dx, 0), size.x - 24.0, h, 7.0), get_index() + 11, 2.5)
	Decoupe.piece(self, pts, Color(NOIR, 0.88).lerp(BLANC, _k), Color.TRANSPARENT, 0.0, Color(EcranReglages.BLEU, _k), Vector2(7, 7))
	var encre := BLANC.lerp(NOIR, _k)
	var f := ThemeOnirique.gras()
	var y := h * 0.5 + 9.0
	draw_string(f, Vector2(24 + dx, y), nom, HORIZONTAL_ALIGNMENT_LEFT, size.x * 0.44, 25, encre)
	var a := size.x * 0.48
	if action != "":
		var clignote := fmod(Time.get_ticks_msec() / 300.0, 2.0) < 1.2
		if _ecoute:
			if clignote:
				Decoupe.etiquette(self, Vector2(size.x * 0.72, h - 7), "APPUIE SUR UNE TOUCHE OU UN BOUTON", 20, BLANC, Color(1.0, 0.16, 0.3), 0.5, 3)
		else:
			Decoupe.etiquette(self, Vector2(size.x * 0.56, h - 7), Touches.nom_code(Touches.de(action)), 21, NOIR if _k < 0.5 else BLANC, BLANC if _k < 0.5 else NOIR, 0.5, get_index())
			var b := "STICK GAUCHE" if Touches.au_stick(action) else Touches.nom_bouton(Touches.bouton(action))
			Decoupe.etiquette(self, Vector2(size.x * 0.82, h - 7), b, 21 if b.length() < 13 else 16, BLANC, EcranReglages.BLEU, 0.5, get_index() + 3)
	elif choix.is_empty():
		var b := size.x * 0.82
		var x := lerpf(a, b, inverse_lerp(mini, maxi, valeur))
		draw_colored_polygon(Decoupe.biais(Vector2(a, h * 0.5 - 6), b - a, 12, 4), Color(encre, 0.22))
		if x > a + 1.0:
			draw_colored_polygon(Decoupe.biais(Vector2(a, h * 0.5 - 6), x - a, 12, 4), EcranReglages.BLEU)
		Decoupe.piece(self, Decoupe.biais(Vector2(x - 7, h * 0.5 - 14), 12, 28, 6), encre, NOIR if _k < 0.5 else BLANC, 2.0)
		draw_string(f, Vector2(size.x * 0.84, y), _texte_valeur(), HORIZONTAL_ALIGNMENT_RIGHT, size.x * 0.11, 24, encre)
	else:
		var l := size.x * 0.46
		draw_string(f, Vector2(a, y), String(choix[int(valeur)]), HORIZONTAL_ALIGNMENT_CENTER, l, 25, encre)
		for s in [-1.0, 1.0]:
			var cx: float = a + 14.0 if s < 0.0 else a + l - 14.0
			var cy := h * 0.5
			draw_colored_polygon(PackedVector2Array([Vector2(cx - s * 7, cy - 10), Vector2(cx + s * 8, cy), Vector2(cx - s * 7, cy + 10)]), EcranReglages.BLEU if _k > 0.5 else Color(BLANC, 0.5))


func _texte_valeur() -> String:
	return "%d %%" % roundi(valeur * 100.0) if format == "%" else format % valeur
