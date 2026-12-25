class_name Blason
extends RefCounted
## Le signe d'un clan : une forme simple, dessinée pareil à l'écran (menus, cartes) et sur les bannières du monde.

const NOMS := ["etoile", "flamme", "goutte", "eclair", "couronne", "montagne", "feuille", "epee", "tour", "oeil"]
const COULEURS := [Color(0.86, 0.16, 0.2), Color(0.95, 0.55, 0.1), Color(0.93, 0.76, 0.14), Color(0.25, 0.68, 0.32), Color(0.1, 0.62, 0.7), Color(0.18, 0.38, 0.86), Color(0.52, 0.26, 0.82), Color(0.9, 0.4, 0.62), Color(0.3, 0.33, 0.4), Color(0.86, 0.84, 0.78)]
const NOMS_COULEURS := ["ROUGE", "ORANGE", "OR", "VERT", "TURQUOISE", "BLEU", "VIOLET", "ROSE", "ARDOISE", "IVOIRE"]
const TITRES := ["ÉTOILE", "FLAMME", "GOUTTE", "ÉCLAIR", "COURONNE", "MONTAGNE", "FEUILLE", "ÉPÉE", "TOUR", "ŒIL"]

static var _mailles := {}


static func couleur(i: int) -> Color:
	return COULEURS[clampi(i, 0, COULEURS.size() - 1)]


## Le trait qui se lit sur cette couleur
static func encre(i: int) -> Color:
	return Decoupe.NOIR if couleur(i).get_luminance() > 0.45 else Decoupe.BLANC


## Les polygones du signe, entre −1 et 1 (y vers le bas)
static func formes(nom: String) -> Array:
	var p := func(l: Array) -> PackedVector2Array:
		var r := PackedVector2Array()
		for i in l.size() / 2:
			r.append(Vector2(l[i * 2], l[i * 2 + 1]))
		return r
	match nom:
		"flamme":
			return [p.call([0.1, -1.0, 0.25, -0.45, 0.62, -0.1, 0.68, 0.38, 0.4, 0.82, 0.0, 0.98, -0.42, 0.82, -0.68, 0.38, -0.55, -0.05, -0.35, 0.18, -0.2, -0.4])]
		"goutte":
			var r := PackedVector2Array([Vector2(0, -1.0)])
			for i in 13:
				r.append(Vector2(0, 0.35) + Vector2.from_angle(-0.5 + i * (PI + 1.0) / 12.0) * 0.62)
			return [r]
		"eclair":
			return [p.call([0.35, -1.0, -0.6, 0.15, -0.05, 0.15, -0.35, 1.0, 0.65, -0.25, 0.08, -0.25])]
		"couronne":
			return [p.call([-0.95, -0.5, -0.48, 0.02, 0.0, -0.8, 0.48, 0.02, 0.95, -0.5, 0.75, 0.42, -0.75, 0.42]), p.call([-0.75, 0.54, 0.75, 0.54, 0.75, 0.78, -0.75, 0.78])]
		"montagne":
			return [p.call([-0.25, -0.85, 0.12, -0.2, 0.42, -0.5, 1.0, 0.75, -1.0, 0.75])]
		"feuille":
			var r := PackedVector2Array()
			for i in 9:
				var t := i / 8.0
				r.append(Vector2(sin(t * PI) * 0.62, -1.0 + t * 1.6))
			for i in 7:
				var t := 1.0 - (i + 1) / 8.0
				r.append(Vector2(-sin(t * PI) * 0.62, -1.0 + t * 1.6))
			return [r, p.call([-0.07, 0.55, 0.07, 0.55, 0.12, 1.0, -0.12, 1.0])]
		"epee":
			return [p.call([0.0, -1.0, 0.17, -0.75, 0.14, 0.38, -0.14, 0.38, -0.17, -0.75]), p.call([-0.55, 0.38, 0.55, 0.38, 0.55, 0.56, -0.55, 0.56]), p.call([-0.09, 0.56, 0.09, 0.56, 0.14, 1.0, -0.14, 1.0])]
		"tour":
			return [p.call([-0.7, -0.9, -0.35, -0.9, -0.35, -0.62, -0.17, -0.62, -0.17, -0.9, 0.17, -0.9, 0.17, -0.62, 0.35, -0.62, 0.35, -0.9, 0.7, -0.9, 0.7, -0.3, 0.5, -0.1, 0.62, 0.9, -0.62, 0.9, -0.5, -0.1, -0.7, -0.3])]
		"oeil":
			var r := PackedVector2Array()
			for i in 11:
				r.append(Vector2(-1.0 + i * 0.2, -sin(i * PI / 10.0) * 0.62))
			for i in 9:
				r.append(Vector2(0.8 - i * 0.2, sin((i + 1) * PI / 10.0) * 0.62))
			return [r]
	var e := PackedVector2Array()
	for i in 10:
		e.append(Vector2.from_angle(-PI * 0.5 + i * PI / 5.0) * (1.0 if i % 2 == 0 else 0.45))
	return [e]


static func dessiner(ci: CanvasItem, nom: String, c: Vector2, r: float, col: Color, fond := Color.TRANSPARENT) -> void:
	for f: PackedVector2Array in formes(nom):
		var q := PackedVector2Array()
		for v in f:
			q.append(c + v * r)
		ci.draw_colored_polygon(q, col)
	if nom == "oeil":
		ci.draw_circle(c, r * 0.3, fond if fond.a > 0.0 else Color(0, 0, 0, 0.6))


## Un petit drapeau de clan, pour les menus et les cartes ; p : le pied de la hampe
static func fanion(ci: CanvasItem, d: Dictionary, p: Vector2, h: float) -> void:
	var c := couleur(int(d.teinte))
	var l := h * 0.62
	ci.draw_line(p + Vector2(0, 2), p - Vector2(0, h + 3), Decoupe.NOIR, h * 0.12)
	var f := PackedVector2Array([p + Vector2(0, -h), p + Vector2(l, -h), p + Vector2(l * 0.8, -h * 0.68), p + Vector2(l, -h * 0.36), p + Vector2(0, -h * 0.36)])
	ci.draw_colored_polygon(Decoupe.agrandir(f, h * 0.06), Decoupe.NOIR)
	ci.draw_colored_polygon(f, c)
	dessiner(ci, d.blason, p + Vector2(l * 0.4, -h * 0.68), h * 0.22, encre(int(d.teinte)), c)


## Le signe à plat, pour les bannières (face vers +Z, un mètre de rayon)
static func maille(nom: String) -> ArrayMesh:
	if _mailles.has(nom):
		return _mailles[nom]
	var v := PackedVector3Array()
	for f: PackedVector2Array in formes(nom):
		for i in Geometry2D.triangulate_polygon(f):
			v.append(Vector3(f[i].x, -f[i].y, 0))
	var n := PackedVector3Array()
	n.resize(v.size())
	n.fill(Vector3.BACK)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_mailles[nom] = m
	return m
