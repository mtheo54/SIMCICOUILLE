class_name Decoupe
extends RefCounted
## Le style des interfaces : papier découpé aux ciseaux. Formes penchées aux bords irréguliers, noir, blanc et une
## couleur vive ; elles frémissent par à-coups, comme un dessin animé image par image.

const NOIR := Color(0.035, 0.025, 0.07)
const BLANC := Color(0.98, 0.97, 0.94)


static func hasard(n: int) -> float:
	return fposmod(sin(float(n) * 127.1 + 11.7) * 43758.5453, 1.0) * 2.0 - 1.0


## Découpe irrégulière : chaque coin bouge un peu ; « pas » change la découpe (frémissement)
static func froisser(pts: PackedVector2Array, graine: int, ampleur := 3.0, pas := 0) -> PackedVector2Array:
	var r := PackedVector2Array()
	for i in pts.size():
		var g := graine * 31 + i * 7
		var fixe := Vector2(hasard(g), hasard(g + 3)) * ampleur
		var vif := Vector2(hasard(g + pas * 101), hasard(g + pas * 57 + 5)) * minf(ampleur * 0.25, 1.4)
		r.append(pts[i] + fixe + vif)
	return r


## Rectangle penché (biais = décalage du haut par rapport au bas)
static func biais(p: Vector2, l: float, h: float, b: float) -> PackedVector2Array:
	return PackedVector2Array([p + Vector2(b, 0), p + Vector2(l + b, 0), p + Vector2(l, h), p + Vector2(0, h)])


static func agrandir(pts: PackedVector2Array, d: float) -> PackedVector2Array:
	var r := Geometry2D.offset_polygon(pts, d, Geometry2D.JOIN_MITER)
	return r[0] if r.size() > 0 else pts


## Une pièce de papier : ombre colorée décalée, liseré, fond
static func piece(ci: CanvasItem, pts: PackedVector2Array, fond: Color, lisere := Color.TRANSPARENT, l := 4.0, ombre := Color.TRANSPARENT, dec := Vector2(7, 7)) -> void:
	if ombre.a > 0.0:
		ci.draw_colored_polygon(_decaler(agrandir(pts, l if lisere.a > 0.0 else 0.0), dec), ombre)
	if lisere.a > 0.0:
		ci.draw_colored_polygon(agrandir(pts, l), lisere)
	ci.draw_colored_polygon(pts, fond)


static func _decaler(pts: PackedVector2Array, d: Vector2) -> PackedVector2Array:
	var r := PackedVector2Array()
	for p in pts:
		r.append(p + d)
	return r


## Éclat en étoile aux branches inégales
static func eclat(c: Vector2, n: int, grand: float, petit: float, graine: int, pas := 0) -> PackedVector2Array:
	var r := PackedVector2Array()
	for i in n * 2:
		var a := i * PI / n + hasard(graine + i * 5) * 0.12
		var d := (grand * (0.86 + 0.2 * hasard(graine + i * 3 + pas * 13)) if i % 2 == 0 else petit)
		r.append(c + Vector2.from_angle(a) * d)
	return r


static var _points: ImageTexture


## Trame de points d'imprimerie dans un polygone (points de plus en plus gros vers le bas). Texture faite une fois.
static func trame(ci: CanvasItem, pts: PackedVector2Array, c: Color) -> void:
	if _points == null:
		var im := Image.create(256, 256, true, Image.FORMAT_RGBA8)
		for y in 256:
			for x in 256:
				var ligne := roundi(y / 14.0)
				var cx := (roundf(x / 16.0 - 0.5 * (ligne % 2)) + 0.5 * (ligne % 2)) * 16.0
				var d := Vector2(x - cx, y - ligne * 14.0).length()
				im.set_pixel(x, y, Color(1, 1, 1, clampf(7.5 * y / 256.0 - d + 0.5, 0.0, 1.0)))
		im.generate_mipmaps()
		_points = ImageTexture.create_from_image(im)
	var b := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		b = b.expand(p)
	var uv := PackedVector2Array()
	for p in pts:
		uv.append((p - b.position) / b.size)
	ci.draw_colored_polygon(pts, c, uv, _points)


## Étiquette : texte sur une bande découpée ; renvoie sa largeur. align : 0 à gauche de p, 1 à droite, 0.5 centrée
static func etiquette(ci: CanvasItem, p: Vector2, t: String, taille: int, encre: Color, papier: Color, align := 0.0, graine := 1, pas := 0, ombre := Color.TRANSPARENT, alpha := 1.0) -> float:
	var f := ThemeOnirique.gras()
	var l := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	var marge := taille * 0.42
	var larg := l + marge * 2.0
	var x := p.x - larg * align
	var h := taille * 1.12
	var pts := froisser(biais(Vector2(x, p.y - h), larg, h, taille * 0.16), graine, taille * 0.075, pas)
	piece(ci, pts, Color(papier, papier.a * alpha), Color.TRANSPARENT, 0.0, Color(ombre, ombre.a * alpha), Vector2(taille, taille) * 0.14)
	ci.draw_string(f, Vector2(x + marge + taille * 0.07, p.y - h * 0.5 + (f.get_ascent(taille) - f.get_descent(taille)) * 0.5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, Color(encre, encre.a * alpha))
	return larg


## Gros texte cerné (chiffres de vie…)
static func gros(ci: CanvasItem, p: Vector2, t: String, taille: int, c: Color, bord: Color, e := 12, align := HORIZONTAL_ALIGNMENT_LEFT, l := -1.0) -> void:
	var f := ThemeOnirique.gras()
	ci.draw_string_outline(f, p, t, align, l, taille, e, bord)
	ci.draw_string(f, p, t, align, l, taille, c)
