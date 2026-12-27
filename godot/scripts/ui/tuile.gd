class_name Tuile
extends Button
## Grande tuile penchée du menu pause : couleur franche, gros pictogramme, nom. Au survol elle grossit, se borde de
## blanc, des rayures défilent et son pictogramme bondit ; les autres s'assombrissent.

const PENTE := 0.14
const BLANC := Decoupe.BLANC
const NOIR := Decoupe.NOIR

var nom := ""
var picto := ""
var couleur := Color.RED
var aide := ""
var image: Texture2D                    # à la place du pictogramme (le héros sur la grande tuile)
var jauge := -1                         # pourcentage à montrer à la place du pictogramme (−1 : rien)
var entree := 0.0                       # 0 → 1 : la tuile arrive
var venue := Vector2.ZERO               # d'où elle arrive
var terne := 0.0
var _k := 0.0
var _v := 0.0
var _t := 0.0


func _init(n: String, p: String, c: Color, a: String, action: Callable) -> void:
	nom = n
	picto = p
	couleur = c
	aide = a
	flat = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for e in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(e, StyleBoxEmpty.new())
	mouse_entered.connect(func(): if not Touches.manette: grab_focus())
	focus_entered.connect(func(): ThemeOnirique.son(self, 560.0 + 40.0 * get_index()))
	pressed.connect(func():
		ThemeOnirique.son(get_tree().root, 930.0, 0.14, -12.0)
		action.call())


func _forme() -> PackedVector2Array:
	return Decoupe.biais(Vector2.ZERO, size.x - size.y * PENTE, size.y, size.y * PENTE)


func _has_point(p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p, _forme())


func _process(dt: float) -> void:
	_t += dt
	var c := 1.0 if has_focus() else 0.0
	_v += ((c - _k) * 420.0 - _v * 24.0) * minf(dt, 0.03)
	_k = clampf(_k + _v * minf(dt, 0.03), -0.1, 1.3)
	z_index = 1 if has_focus() else 0
	queue_redraw()


## Un éclat trop fin ne se découpe pas en triangles (erreurs à la chaîne dans le journal)
static func _aire(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size():
		s += p[i].cross(p[(i + 1) % p.size()])
	return s * 0.5


func _draw() -> void:
	if entree <= 0.0:
		return
	var e := 1.0 - pow(1.0 - entree, 3.0)
	var ech := 1.0 + 0.045 * _k
	var o := size * 0.5
	draw_set_transform(o * (1.0 - ech) + venue * (1.0 - e), 0.0, Vector2(ech, ech))
	var pas := int(_t * 8.0) if Qualite.o.fremissement else 0
	var f := Decoupe.froisser(_forme(), get_index() + 5, 3.0, pas if _k > 0.5 else 0)
	var col := couleur.darkened(0.2 * terne)
	Decoupe.piece(self, f, col, BLANC if _k > 0.3 else NOIR, 3.0 + 4.0 * maxf(_k, 0.0), Color(NOIR, 0.9), Vector2(8, 9) * (0.6 + _k))
	Decoupe.trame(self, f, col.darkened(0.28))
	# rayures qui défilent
	if _k > 0.02:
		var h := size.y
		for i in range(-2, int(size.x / 70.0) + 3):
			var x := i * 70.0 + fmod(_t * 60.0, 70.0)
			for r in Geometry2D.intersect_polygons(f, PackedVector2Array([Vector2(x + h * 0.5, 0), Vector2(x + 26 + h * 0.5, 0), Vector2(x + 26, h), Vector2(x, h)])):
				if r.size() >= 3 and absf(_aire(r)) > 4.0:
					draw_colored_polygon(r, Color(1, 1, 1, 0.13 * _k))
	var grand := size.y > 400.0
	var saute := absf(sin(_t * 5.0)) * 9.0 * maxf(_k, 0.0)
	var teinte := Color.WHITE.darkened(0.14 * terne)
	if image:
		var w := size.y * 0.82
		draw_texture_rect(image, Rect2(Vector2(size.x * 0.5 - w * 0.5, 4 - saute * 0.4), Vector2(w, w)), false, teinte)
	elif jauge >= 0:
		var t := "%d %%" % jauge
		Decoupe.gros(self, Vector2(size.x * 0.3, 88 - saute * 0.4), t, 84, BLANC.darkened(0.14 * terne), NOIR, 20, HORIZONTAL_ALIGNMENT_RIGHT, size.x * 0.62)
		var lj := size.x - size.y * PENTE - 40.0
		draw_colored_polygon(Decoupe.biais(Vector2(34, 18), lj * 0.42, 14, 4), Color(NOIR, 0.55))
		draw_colored_polygon(Decoupe.biais(Vector2(34, 18), maxf(lj * 0.42 * minf(jauge / 100.0, 1.0), 2.0), 14, 4), BLANC)
	else:
		var dp := size.y * (0.36 if size.y > 180.0 else 0.37)
		Picto.dessiner(self, picto, Vector2(size.x - dp * 1.05 - size.y * PENTE * 0.55, size.y * 0.44 - saute), dp * (1.0 + 0.1 * _k), teinte)
	# nom : sur une bande blanche quand la tuile est choisie
	var taille := 78 if grand else (50 if size.x > 500.0 else (30 if (size.x < 220.0 and nom.length() >= 8) else 36))
	var p := Vector2(20.0, size.y - 16.0)
	draw_set_transform(o * (1.0 - ech) + venue * (1.0 - e) + p * ech, -0.03, Vector2(ech, ech))
	if _k > 0.4:
		Decoupe.etiquette(self, Vector2.ZERO, nom, taille, NOIR, BLANC, 0.0, get_index() + 3, pas, NOIR)
	else:
		Decoupe.gros(self, Vector2(taille * 0.35, -taille * 0.22), nom, taille, BLANC.darkened(0.14 * terne), NOIR, int(taille * 0.3))
	draw_set_transform(Vector2.ZERO)
