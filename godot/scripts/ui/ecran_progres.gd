class_name EcranProgres
extends Control
## La page « Progression » (menu pause et écran d'accueil) : le pourcentage en très grand, une bande par domaine à
## gauche, et le détail du domaine choisi sur une feuille à droite. Voir Progres pour le calcul et pour les secrets.

signal retour

const NOIR := Decoupe.NOIR
const BLANC := Decoupe.BLANC

var _d := {}
var _choix := 0
var _t := 0.0
var _montre := 0.0                       # le chiffre grimpe à l'ouverture
var _bandes: Array[Button] = []
var _retour: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _vide() -> Button:
	var b := Button.new()
	b.flat = true
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for e in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(e, StyleBoxEmpty.new())
	return b


func ouvrir(partie: Dictionary) -> void:
	_d = Progres.calculer(partie)
	_t = 0.0
	_montre = 0.0
	_choix = 0
	for b in _bandes:
		b.queue_free()
	_bandes.clear()
	var n: int = _d.groupes.size()
	var pas := 432.0 / n
	for i in n:
		var b := _vide()
		b.position = Vector2(56 + (n - i) * 5, 398 + i * pas)
		b.size = Vector2(600, pas - 8.0)
		b.focus_entered.connect(func():
			_choix = i
			ThemeOnirique.son(self, 520.0 + 45.0 * i))
		b.mouse_entered.connect(func(): if not Touches.manette: b.grab_focus())
		b.draw.connect(_bande.bind(b, i))
		add_child(b)
		_bandes.append(b)
	visible = true
	_bandes[0].grab_focus()


func _input(e: InputEvent) -> void:
	if not visible or _t < 0.1:
		return
	if e.is_action_pressed("ui_cancel") or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_B):
		ThemeOnirique.son(get_tree().root, 480.0)
		get_viewport().set_input_as_handled()
		retour.emit()


func _process(dt: float) -> void:
	if not visible:
		return
	_t += dt
	_montre = float(_d.pour_cent) * (1.0 - pow(1.0 - clampf(_t / 0.9, 0.0, 1.0), 3.0))
	queue_redraw()
	for b in _bandes:
		b.queue_redraw()


func _pas() -> int:
	return int(_t * 8.0) if Qualite.o.fremissement else 0


func _bande(b: Button, i: int) -> void:
	var g: Dictionary = _d.groupes[i]
	var on := _choix == i
	var c: Color = g.couleur
	var h := b.size.y
	var e := 1.0 - pow(1.0 - clampf(_t * 4.0 - i * 0.1, 0.0, 1.0), 3.0)
	b.draw_set_transform(Vector2((1.0 - e) * -760.0 + (18.0 if on else 0.0), 0))
	Decoupe.piece(b, Decoupe.froisser(Decoupe.biais(Vector2.ZERO, 580, h, 12), i + 20, 2.5, _pas() if on else 0), BLANC if on else Color(NOIR, 0.92), NOIR if on else Color(c, 0.9), 3.5 if on else 2.0, c if on else Color.TRANSPARENT, Vector2(9, 8))
	Picto.dessiner(b, g.picto, Vector2(40, h * 0.5), h * 0.36, Color(c, 1.0) if on else Color.WHITE)
	var encre := NOIR if on else BLANC
	var y := h * 0.5 + 10.0
	b.draw_string(ThemeOnirique.gras(), Vector2(74, y), g.nom, HORIZONTAL_ALIGNMENT_LEFT, 230, 28, encre)
	# jauge
	var l := 170.0
	b.draw_colored_polygon(Decoupe.biais(Vector2(310, h * 0.5 - 7), l, 14, 4), Color(encre, 0.18))
	var k: float = minf(g.k, 1.0) * clampf(_t * 1.6 - i * 0.05, 0.0, 1.0)
	if k > 0.005:
		b.draw_colored_polygon(Decoupe.biais(Vector2(310, h * 0.5 - 7), l * k, 14, 4), c)
	b.draw_string(ThemeOnirique.gras(), Vector2(486, y), "%d / %d" % [g.faits, g.sur], HORIZONTAL_ALIGNMENT_RIGHT, 82, 26, Color(encre, 0.9))


func _draw() -> void:
	if _d.is_empty():
		return
	var vp := get_viewport_rect().size
	var g: Dictionary = _d.groupes[_choix]
	var c: Color = g.couleur
	var p := int(_d.pour_cent)
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.03, 0.025, 0.08, 0.72))
	draw_colored_polygon(PackedVector2Array([Vector2(560, -10), Vector2(940, -10), Vector2(700, vp.y + 10), Vector2(320, vp.y + 10)]), Color(c, 0.4))
	draw_set_transform(Vector2(50, 116), -0.045)
	Decoupe.etiquette(self, Vector2.ZERO, "PROGRESSION", 62, NOIR, BLANC, 0.0, 7, _pas(), ThemeOnirique.OR)
	draw_set_transform(Vector2.ZERO)
	# le chiffre, puis la grande jauge ; au-delà de 100 %, elle passe au bleu de la nuit
	var bonus := p > 100
	var t := "%d %%" % int(_montre + 0.5)
	Decoupe.gros(self, Vector2(64, 318), t, 200, Color(0.72, 0.84, 1.0) if bonus else (ThemeOnirique.OR if p >= 100 else BLANC), NOIR, 30)
	draw_colored_polygon(Decoupe.froisser(Decoupe.biais(Vector2(60, 342), 610, 26, 8), 3, 2.0), Color(NOIR, 0.95))
	var k := clampf(_montre / 100.0, 0.0, 1.0)
	if k > 0.004:
		draw_colored_polygon(Decoupe.biais(Vector2(66, 347), 598.0 * k, 16, 5), Color(0.45, 0.6, 1.0) if bonus else ThemeOnirique.OR)
	for i in range(1, 4):
		draw_line(Vector2(66 + 598 * i * 0.25 + 5, 347), Vector2(66 + 598 * i * 0.25, 363), Color(NOIR, 0.8), 3.0)
	_feuille(g, c, vp)
	draw_string(ThemeOnirique.normal(), Vector2(56, vp.y - 24), "%s : RETOUR" % Touches.retour(), HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(BLANC, 0.6))


func _feuille(g: Dictionary, c: Color, vp: Vector2) -> void:
	var x := 760.0
	var l := minf(vp.x - x - 60.0, 860.0)
	var gras := ThemeOnirique.gras()
	var normal := ThemeOnirique.normal()
	var f := Decoupe.froisser(PackedVector2Array([Vector2(x + 14, 72), Vector2(x + l + 10, 60), Vector2(x + l - 6, 842), Vector2(x - 8, 832)]), _choix + 60, 6.0)
	Decoupe.piece(self, f, BLANC, NOIR, 5.0, c, Vector2(16, 16))
	draw_string(gras, Vector2(x + 44, 146), g.nom, HORIZONTAL_ALIGNMENT_LEFT, l - 220, 58, NOIR)
	Decoupe.etiquette(self, Vector2(x + l - 40, 146), "%d %%" % int(minf(g.k, 1.0) * 100.0 + 0.001), 46, BLANC, NOIR, 1.0, _choix + 5)
	draw_string(normal, Vector2(x + 46, 184), g.aide, HORIZONTAL_ALIGNMENT_LEFT, l - 90, 24, Color(NOIR, 0.7))
	var n: int = g.lignes.size()
	var deux := n > 10
	var par := ceili(n / 2.0) if deux else n
	var h := minf(610.0 / par, 84.0)
	for i in n:
		var li: Dictionary = g.lignes[i]
		var col := i / par
		var larg := (l - 100.0) / (2.0 if deux else 1.0) - (10.0 if deux else 0.0)
		var o := Vector2(x + 44 + col * (larg + 20.0), 212 + (i % par) * h)
		_ligne(li, o, larg, h, i, c)


func _ligne(li: Dictionary, o: Vector2, l: float, h: float, i: int, c: Color) -> void:
	var gras := ThemeOnirique.gras()
	var fait: bool = li.k >= 1.0
	var a := 1.0 if li.k > 0.0 else 0.42
	var m := o.y + h * 0.5
	var r := minf(h * 0.36, 26.0)
	var centre := Vector2(o.x + r + 4.0, m)
	# vignette : le logo du sort, un crâne de boss, ou une case à cocher
	if li.get("logo", "") != "":
		draw_colored_polygon(Decoupe.froisser(Decoupe.biais(centre - Vector2(r + 4, r), r * 2.0, r * 2.0, 8), i + 9, 2.0), Color(NOIR, 1.0 if li.k > 0.0 else 0.3))
		Logos.sort(self, {"nom": li.logo, "elements": [], "forme": ""}, centre, r * 0.95, Color(1, 1, 1, 1.0 if li.k > 0.0 else 0.35))
	else:
		draw_colored_polygon(Decoupe.froisser(Decoupe.biais(centre - Vector2(r + 4, r), r * 2.0, r * 2.0, 8), i + 9, 2.0), li.couleur if li.k > 0.0 else Color(NOIR, 0.16))
		if li.get("crane", false):
			_crane(centre - Vector2(0, r * 0.1), r * 0.62, NOIR if fait else Color(NOIR, 0.35), li.couleur if fait else BLANC.darkened(0.12))
		elif fait:
			draw_polyline(PackedVector2Array([centre + Vector2(-r * 0.5, 0), centre + Vector2(-r * 0.1, r * 0.4), centre + Vector2(r * 0.6, -r * 0.45)]), NOIR, 6.0, true)
	var tx := o.x + r * 2.0 + 24.0
	var reste := l - (tx - o.x)
	var serre := l < 500.0
	var taille := 24 if serre else 30
	if serre:
		draw_string(gras, Vector2(tx, m + 2), li.nom, HORIZONTAL_ALIGNMENT_LEFT, reste, taille, Color(NOIR, a))
		draw_string(ThemeOnirique.normal(), Vector2(tx, m + 22), li.detail, HORIZONTAL_ALIGNMENT_LEFT, reste, 18, Color(NOIR, a * 0.75))
		return
	draw_string(gras, Vector2(tx, m + 4), li.nom, HORIZONTAL_ALIGNMENT_LEFT, reste * 0.6, taille, Color(NOIR, a))
	draw_string(ThemeOnirique.normal(), Vector2(tx + reste * 0.55, m + 3), li.detail, HORIZONTAL_ALIGNMENT_RIGHT, reste * 0.45, 24, Color(NOIR, maxf(a, 0.55)))
	draw_colored_polygon(Decoupe.biais(Vector2(tx, m + 13), reste, 6, 2), Color(NOIR, 0.12))
	if li.k > 0.0:
		draw_colored_polygon(Decoupe.biais(Vector2(tx, m + 13), reste * minf(li.k, 1.0), 6, 2), c)


func _crane(p: Vector2, r: float, col: Color, fond: Color) -> void:
	draw_circle(p + Vector2(0, -r * 0.15), r, col)
	draw_rect(Rect2(p + Vector2(-r * 0.55, r * 0.4), Vector2(r * 1.1, r * 0.75)), col)
	draw_circle(p + Vector2(-r * 0.4, -r * 0.05), r * 0.28, fond)
	draw_circle(p + Vector2(r * 0.4, -r * 0.05), r * 0.28, fond)
	for k in 2:
		draw_line(p + Vector2(r * (-0.2 + 0.4 * k), r * 0.7), p + Vector2(r * (-0.2 + 0.4 * k), r * 1.12), fond, 2.0)
