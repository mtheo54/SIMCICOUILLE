class_name Carnet
extends Control
## Le carnet de Monsieur Lune : une page par service. À gauche ce qu'il a écrit, à droite ce qu'il y a à faire et ce que ça apprend.
## S'ouvre à la porte bleue (la page neuve lance le service quand on referme) et depuis le journal.

const NUIT := Color(0.06, 0.08, 0.2)
const PAPIER := Color(0.96, 0.93, 0.83)
const ENCRE := Color(0.1, 0.12, 0.3)
const BLEU := Color(0.2, 0.36, 0.85)

var monde: Node
var page := 0
var _neuve := false
var _t := 0.0
var _tourne := 0.0
var _avant := Input.MOUSE_MODE_CAPTURED


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


## Dernière page qu'on a le droit de lire
func derniere() -> int:
	var t: Tournee = monde.tournee
	if t.finie():
		return 6 if monde.combat.boss_vaincus.has("lune") else 5
	return t.n if t.phase == "fait" or _neuve else maxi(t.n - 1, 0)


func ouvrir(p := -1, neuve := false) -> void:
	_neuve = neuve
	page = p if p >= 0 else derniere()
	visible = true
	_t = 0.0
	_tourne = 0.0
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ThemeOnirique.son(self, 320.0, 0.12)


func fermer() -> void:
	visible = false
	get_tree().paused = false
	Input.mouse_mode = _avant
	if _neuve:
		_neuve = false
		monde.tournee.demarrer()


func _aller(d: int) -> void:
	var q := clampi(page + d, 0, derniere())
	if q != page:
		page = q
		_tourne = 0.0
		ThemeOnirique.son(self, 420.0 + 40.0 * q)


func _input(e: InputEvent) -> void:
	if not visible or _t < 0.25:
		return
	var vp := get_viewport()
	if e.is_action_pressed("ui_left"):
		_aller(-1)
	elif e.is_action_pressed("ui_right"):
		_aller(1)
	elif Touches.appui(e, "agir") or Touches.appui(e, "journal") or e.is_action_pressed("ui_cancel") or e.is_action_pressed("ui_accept") or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and absf(e.position.x - size.x * 0.5) < 640.0):
		fermer()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_aller(1 if e.position.x > size.x * 0.5 else -1)
	else:
		return
	vp.set_input_as_handled()


func _process(dt: float) -> void:
	if not visible:
		return
	_t += dt
	_tourne += dt
	size = get_viewport_rect().size
	queue_redraw()


## Un croissant à k de plein, dessiné à l'encre
func _phase_lune(c: Vector2, r: float, k: float, col: Color) -> void:
	draw_arc(c, r, 0, TAU, 40, Color(col, 0.35), 2.0, true)
	if k <= 0.0:
		return
	var pts := PackedVector2Array()
	for i in 25:
		var a := PI * 0.5 + PI * i / 24.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	for i in range(1, 24):
		var a := -PI * 0.5 + PI * i / 24.0
		pts.append(c + Vector2(-cos(a) * (1.0 - 2.0 * k), sin(a)) * r)
	if k > 0.98:
		draw_circle(c, r, col)
	else:
		draw_colored_polygon(pts, col)


func _draw() -> void:
	var vp := size
	var t: Tournee = monde.tournee
	var gras := ThemeOnirique.gras()
	var fin := ThemeOnirique.normal()
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.015, 0.02, 0.08, 0.86))
	var arrive := 1.0 - pow(1.0 - clampf(_t * 3.5, 0.0, 1.0), 3.0)
	var o := Vector2(vp.x * 0.5, vp.y * 0.5 - 14.0 + (1.0 - arrive) * 500.0)
	draw_set_transform(o, -0.012 * arrive)
	# la couverture, puis les deux pages
	Decoupe.piece(self, Decoupe.froisser(PackedVector2Array([Vector2(-672, -378), Vector2(668, -384), Vector2(676, 380), Vector2(-664, 386)]), 3, 5.0), NUIT, Color(0.35, 0.45, 0.9), 4.0, Color(0, 0, 0, 0.5), Vector2(18, 18))
	for s in [-1.0, 1.0]:
		for k in 3:
			draw_colored_polygon(PackedVector2Array([Vector2(0, -354 + k * 2), Vector2(s * (646 - k * 5), -350 + k * 3), Vector2(s * (640 - k * 5), 352 - k * 2), Vector2(0, 358 - k * 2)]), PAPIER.darkened(0.16 - 0.08 * k))
	for k in 14:
		draw_line(Vector2(-k * 3.0, -350), Vector2(-k * 3.0, 354), Color(0.3, 0.24, 0.2, 0.05 * (1.0 - k / 14.0) * 3.0), 3.0)
		draw_line(Vector2(k * 3.0, -350), Vector2(k * 3.0, 354), Color(0.3, 0.24, 0.2, 0.04 * (1.0 - k / 14.0) * 3.0), 3.0)
	var a := clampf(_tourne * 3.0, 0.0, 1.0)
	var e := Color(ENCRE, a)
	# à gauche : sa main
	var x := -594.0
	for k in 13:
		draw_line(Vector2(x, -190 + k * 40), Vector2(-52, -190 + k * 40), Color(BLEU, 0.13), 1.5)
	var s: Dictionary = Tournee.SERVICES[mini(page, 4)]
	var texte: String = s.page if page < 5 else (Tournee.DERNIERE if page == 5 else Tournee.APRES)
	var entete := "NUIT SANS DORMIR N° %d" % s.nuit if page < 5 else ("LA DERNIÈRE PAGE" if page == 5 else "D'UNE AUTRE ÉCRITURE")
	draw_string(gras, Vector2(x, -272), entete, HORIZONTAL_ALIGNMENT_LEFT, 540, 40, Color(BLEU, a))
	draw_string(fin, Vector2(x, -238), "Monsieur Lune, services de nuit. Frappez, je ne dors pas." if page == 0 else "", HORIZONTAL_ALIGNMENT_LEFT, 540, 21, Color(ENCRE, 0.6 * a))
	draw_multiline_string(fin, Vector2(x, -164), texte.substr(0, int(_tourne * 190.0)), HORIZONTAL_ALIGNMENT_LEFT, 540, 29, 13, e)
	# il écrit de plus en plus mal : ratures, taches
	var r := RandomNumberGenerator.new()
	r.seed = page * 7 + 1
	if page < 6:
		for k in page * 3:
			var p := Vector2(r.randf_range(-600, -60), r.randf_range(130, 340))
			draw_circle(p, r.randf_range(2, 6 + page * 2), Color(ENCRE, 0.75 * a))
		for k in maxi(page - 2, 0) * 4:
			var p := Vector2(r.randf_range(-600, -200), r.randf_range(170, 330))
			draw_line(p, p + Vector2(r.randf_range(40, 160), r.randf_range(-30, 30)), Color(ENCRE, 0.5 * a), 3.0)
	# à droite : le service
	x = 56.0
	if page < 5:
		var fait: bool = t.n > page
		draw_string(fin, Vector2(x, -282), "SERVICE", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(ENCRE, 0.55 * a))
		draw_string(gras, Vector2(x, -222), String(s.titre).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, 540, 60, e)
		draw_multiline_string(fin, Vector2(x, -166), String(s.but) + ".", HORIZONTAL_ALIGNMENT_LEFT, 540, 29, 3, e)
		_dessin(Vector2(330, 10), page, a)
		draw_string(fin, Vector2(x, 176), "CE QUE ÇA APPREND", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(ENCRE, 0.55 * a))
		draw_multiline_string(gras, Vector2(x, 212), String(s.court), HORIZONTAL_ALIGNMENT_LEFT, 540, 28, 2, Color(BLEU, a))
		if fait:
			draw_set_transform(o + Vector2(500, -262), 0.2)
			Decoupe.etiquette(self, Vector2.ZERO, "FAIT", 40, PAPIER, BLEU, 0.5, 4)
			draw_set_transform(o, -0.012 * arrive)
	else:
		_dessin(Vector2(330, -20), page, a)
	for k in 5:
		_phase_lune(Vector2(146 + k * 92, 304), 24.0, float(k + 1) / 5.0 if t.n > k else 0.0, BLEU)
	draw_set_transform(Vector2.ZERO)
	# pages et sortie
	var y := vp.y - 26.0
	var bas := "%s : %s" % [Touches.nom("agir"), "PRENDRE LE SERVICE" if _neuve else "REFERMER"]
	Decoupe.etiquette(self, Vector2(vp.x * 0.5, y), bas, 28, Decoupe.NOIR, Decoupe.BLANC, 0.5, 12, 0, BLEU)
	for d in [-1, 1]:
		if page + d >= 0 and page + d <= derniere():
			var p := Vector2(vp.x * 0.5 + d * 716.0, vp.y * 0.5)
			draw_colored_polygon(PackedVector2Array([p + Vector2(d * 26, 0), p + Vector2(-d * 14, -30), p + Vector2(-d * 14, 30)]), Decoupe.BLANC)


## Un croquis à l'encre par page
func _dessin(c: Vector2, p: int, a: float) -> void:
	var e := Color(ENCRE, a)
	var b := Color(BLEU, a)
	var l := func(pts: Array, w := 4.0, col := e) -> void:
		draw_polyline(PackedVector2Array(pts.map(func(q): return c + q)), col, w, true)
	match p:
		0:
			# deux silhouettes qui marchent, une grande, une petite, et une lanterne
			l.call([Vector2(-90, 110), Vector2(-60, -20), Vector2(-20, -20), Vector2(10, 110), Vector2(-90, 110)])
			draw_arc(c + Vector2(-40, -52), 32, 0, TAU, 32, e, 4.0, true)
			l.call([Vector2(-40, -50), Vector2(-34, -40), Vector2(-26, -50)], 3.0)
			l.call([Vector2(-64, 0), Vector2(-110, 20), Vector2(-120, -70)])
			draw_circle(c + Vector2(-120, -50), 15, Color(1.0, 0.75, 0.25, a))
			l.call([Vector2(56, 110), Vector2(66, 52), Vector2(90, 52), Vector2(100, 110), Vector2(56, 110)])
			draw_arc(c + Vector2(78, 34), 18, 0, TAU, 24, e, 4.0, true)
			l.call([Vector2(-8, 34), Vector2(26, 64), Vector2(62, 66)])
			l.call([Vector2(-190, 114), Vector2(190, 110)], 3.0, b)
		1:
			for k in 5:
				var q := Vector2(-180 + k * 90, 0)
				l.call([q + Vector2(0, 110), q + Vector2(0, -40), q + Vector2(10, -66), q + Vector2(34, -70), q + Vector2(40, -48)])
				draw_circle(c + q + Vector2(40, -34), 15, Color(1.0, 0.75, 0.25, a) if k < 3 else Color(ENCRE, 0.2 * a))
				draw_arc(c + q + Vector2(40, -34), 15, 0, TAU, 20, e, 3.0, true)
			l.call([Vector2(-210, 112), Vector2(230, 112)], 3.0, b)
		2:
			l.call([Vector2(-120, -40), Vector2(80, -52), Vector2(90, 74), Vector2(-112, 84), Vector2(-120, -40), Vector2(-12, 32), Vector2(80, -52)])
			draw_circle(c + Vector2(-14, 24), 16, Color(0.8, 0.15, 0.2, a))
			l.call([Vector2(140, 100), Vector2(140, 20), Vector2(166, 20), Vector2(166, 100), Vector2(140, 100)])
			draw_colored_polygon(PackedVector2Array([c + Vector2(153, -34), c + Vector2(166, 0), c + Vector2(153, 14), c + Vector2(141, 0)]), Color(1.0, 0.7, 0.2, a))
		3:
			l.call([Vector2(-150, 90), Vector2(-150, -10), Vector2(-150, 40), Vector2(110, 40), Vector2(110, 90)])
			l.call([Vector2(-140, 34), Vector2(-120, 6), Vector2(-70, 4), Vector2(-60, 34)])
			draw_arc(c + Vector2(-96, 0), 20, 0, TAU, 24, e, 4.0, true)
			l.call([Vector2(-60, 14), Vector2(20, 2), Vector2(108, 34)])
			draw_arc(c + Vector2(0, 40), 175, PI, TAU, 60, b, 3.0, true)
			for k in 6:
				var q := Vector2(cos(PI + (k + 0.5) * PI / 6.0), sin(PI + (k + 0.5) * PI / 6.0)) * 205.0 + Vector2(0, 40)
				draw_circle(c + q + Vector2(-7, 0), 4, Color(0.75, 0.1, 0.15, a))
				draw_circle(c + q + Vector2(7, 0), 4, Color(0.75, 0.1, 0.15, a))
		4:
			# la lanterne, trop pleine
			draw_circle(c + Vector2(0, 14), 72, Color(1.0, 0.75, 0.25, 0.75 * a))
			draw_arc(c + Vector2(0, 14), 72, 0, TAU, 50, e, 5.0, true)
			l.call([Vector2(-34, -52), Vector2(-20, -84), Vector2(20, -84), Vector2(34, -52)])
			draw_arc(c + Vector2(0, -98), 14, 0, TAU, 20, e, 4.0, true)
			for k in 7:
				var q := Vector2(-44 + (k % 4) * 29, -8 + int(k / 4) * 40)
				draw_arc(c + q, 9, 0, TAU, 16, e, 3.0, true)
				draw_circle(c + q + Vector2(2, 1), 3.5, Color(0.7, 0.1, 0.15, a))
				l.call([q + Vector2(-8, 18), q + Vector2(0, 23), q + Vector2(9, 17)], 3.0)
		_:
			# lui, au ciel ; plus tard, endormi
			var dort := p == 6
			var pts := PackedVector2Array()
			for i in 31:
				var g := PI * 0.32 + PI * 1.36 * i / 30.0
				pts.append(c + Vector2(cos(g), sin(g)) * 150.0)
			for i in range(29, 0, -1):
				var g := PI * 0.32 + PI * 1.36 * i / 30.0
				pts.append(c + Vector2(cos(g), sin(g)) * (150.0 - 92.0 * pow(sin(PI * i / 30.0), 0.8)))
			draw_colored_polygon(pts, Color(BLEU, 0.22 * a))
			pts.append(pts[0])
			draw_polyline(pts, e, 5.0, true)
			if dort:
				draw_arc(c + Vector2(-92, -20), 17, 0.2, PI - 0.2, 20, e, 5.0, true)
				draw_arc(c + Vector2(-78, 38), 22, 0.3, PI - 0.6, 20, e, 4.0, true)
				for k in 3:
					draw_string(ThemeOnirique.gras(), c + Vector2(20 + k * 40, -40 - k * 42), "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, 34 + k * 12, Color(BLEU, a))
			else:
				draw_arc(c + Vector2(-92, -20), 20, 0, TAU, 24, e, 4.0, true)
				draw_circle(c + Vector2(-90, -18), 6, Color(0.75, 0.1, 0.15, a))
				l.call([Vector2(-110, 34), Vector2(-84, 50), Vector2(-52, 48)])
				for k in 5:
					l.call([Vector2(-108 + k * 13, 28 + k * 2), Vector2(-104 + k * 13, 60)], 3.0)
				for q in [Vector2(-140, -96), Vector2(-150, 60), Vector2(-60, 134)]:
					l.call([q + Vector2(-60, -20), q], 5.0)
					draw_circle(c + q, 7, e)
