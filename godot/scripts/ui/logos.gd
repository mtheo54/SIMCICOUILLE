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
	if Runes.est_oubliee(r.nom):
		_oublie(ci, String(r.nom), c, demi, teinte)
		return
	_dessiner(ci, _case_sort(r), c, demi, teinte)


## Les formules oubliées : dessinées au trait, sur une carte à leur couleur
static func _oublie(ci: CanvasItem, nom: String, c: Vector2, r: float, teinte: Color) -> void:
	var fonds := {"Avalanche": Color(0.3, 0.55, 0.8), "Geysers": Color(0.1, 0.5, 0.6), "Bulles": Color(0.15, 0.6, 0.6), "Poing de géant": Color(0.5, 0.35, 0.25), "Meute": Color(0.45, 0.08, 0.2), "Aimant géant": Color(0.2, 0.3, 0.6),
		"Boule à facettes": Color(0.6, 0.2, 0.6), "Feu d'artifice": Color(0.14, 0.1, 0.4), "Golem": Color(0.35, 0.4, 0.3), "Phénix": Color(0.75, 0.25, 0.08), "Chute vers le ciel": Color(0.3, 0.15, 0.6), "Arrêt du temps": Color(0.2, 0.25, 0.45)}
	var b := Color(1, 1, 1) * teinte
	var o := Color(1.0, 0.8, 0.3) * teinte
	var n := Color(0.05, 0.03, 0.08) * teinte
	var e := maxf(r * 0.12, 1.2)
	var P := func(l: Array) -> PackedVector2Array:
		var t := PackedVector2Array()
		for i in range(0, l.size(), 2):
			t.append(c + Vector2(l[i], l[i + 1]) * r)
		return t
	ci.draw_rect(Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), n)
	ci.draw_rect(Rect2(c - Vector2(r, r) * 0.93, Vector2(r, r) * 1.86), fonds[nom] * teinte)
	match nom:
		"Avalanche":
			ci.draw_colored_polygon(P.call([-0.9, 0.85, -0.9, -0.1, 0.9, 0.85]), n)
			ci.draw_circle(c + Vector2(0.1, -0.1) * r, r * 0.46, b)
			ci.draw_arc(c + Vector2(0.1, -0.1) * r, r * 0.26, 2.6, 5.4, 12, fonds[nom] * teinte, e, true)
			for q in [Vector2(-0.6, -0.55), Vector2(-0.35, -0.75), Vector2(0.72, 0.4)]:
				ci.draw_circle(c + q * r, r * 0.1, b)
		"Geysers":
			for k in [[-0.55, 0.0], [0.0, -0.65], [0.55, 0.15]]:
				ci.draw_colored_polygon(P.call([k[0] - 0.1, 0.75, k[0] - 0.16, k[1], k[0] + 0.16, k[1], k[0] + 0.1, 0.75]), b)
				ci.draw_circle(c + Vector2(k[0], k[1]) * r, r * 0.23, b)
			ci.draw_line(c + Vector2(-0.85, 0.78) * r, c + Vector2(0.85, 0.78) * r, n, e * 1.4)
		"Bulles":
			for q in [[-0.25, 0.15, 0.5], [0.45, -0.4, 0.33], [0.5, 0.55, 0.2]]:
				var p := c + Vector2(q[0], q[1]) * r
				ci.draw_circle(p, r * q[2], Color(b, 0.25 * teinte.a))
				ci.draw_arc(p, r * q[2], 0, TAU, 24, b, e, true)
				ci.draw_arc(p, r * q[2] * 0.62, 3.5, 4.6, 8, b, e, true)
		"Poing de géant":
			ci.draw_colored_polygon(P.call([-0.3, -0.9, 0.3, -0.9, 0.34, -0.2, -0.34, -0.2]), n)
			ci.draw_colored_polygon(P.call([-0.55, -0.35, 0.55, -0.35, 0.62, 0.35, -0.62, 0.35]), b)
			for k in 3:
				ci.draw_line(c + Vector2(-0.3 + 0.3 * k, 0.0) * r, c + Vector2(-0.3 + 0.3 * k, 0.35) * r, n, e * 0.8)
			for k in 5:
				ci.draw_line(c + Vector2(-0.7 + 0.35 * k, 0.5) * r, c + Vector2((-0.7 + 0.35 * k) * 1.2, 0.82) * r, o, e)
		"Meute":
			ci.draw_colored_polygon(P.call([-0.65, -0.75, -0.25, -0.35, 0.25, -0.35, 0.65, -0.75, 0.62, 0.1, 0.0, 0.8, -0.62, 0.1]), n)
			for s in [-1.0, 1.0]:
				ci.draw_colored_polygon(P.call([s * 0.42, -0.12, s * 0.14, 0.08, s * 0.36, 0.1]), o)
			ci.draw_colored_polygon(P.call([-0.12, 0.5, 0.12, 0.5, 0.0, 0.68]), b)
		"Aimant géant":
			ci.draw_arc(c + Vector2(0, -0.1) * r, r * 0.45, PI, TAU, 18, Color(0.95, 0.2, 0.2) * teinte, r * 0.3)
			for s in [-0.45, 0.45]:
				ci.draw_line(c + Vector2(s, -0.12) * r, c + Vector2(s, 0.32) * r, Color(0.95, 0.2, 0.2) * teinte, r * 0.3)
				ci.draw_line(c + Vector2(s, 0.32) * r, c + Vector2(s, 0.55) * r, b, r * 0.3)
			ci.draw_polyline(P.call([0.05, 0.2, -0.1, 0.5, 0.08, 0.5, -0.05, 0.85]), o, e, true)
		"Boule à facettes":
			ci.draw_line(c + Vector2(0, -0.93) * r, c + Vector2(0, -0.4) * r, b, e)
			ci.draw_circle(c + Vector2(0, 0.08) * r, r * 0.52, b)
			for k in 3:
				ci.draw_arc(c + Vector2(0, 0.08) * r, r * 0.52 * (0.3 + 0.35 * k), 0, TAU, 20, fonds[nom] * teinte, e * 0.5, true)
			for k in 4:
				ci.draw_line(c + Vector2(0, 0.08) * r + Vector2.from_angle(k * PI / 4.0) * r * 0.52, c + Vector2(0, 0.08) * r - Vector2.from_angle(k * PI / 4.0) * r * 0.52, fonds[nom] * teinte, e * 0.5)
			for q in [Vector2(-0.72, -0.5), Vector2(0.74, -0.35), Vector2(0.66, 0.72)]:
				ci.draw_line(c + (q - Vector2(0.14, 0)) * r, c + (q + Vector2(0.14, 0)) * r, o, e)
				ci.draw_line(c + (q - Vector2(0, 0.14)) * r, c + (q + Vector2(0, 0.14)) * r, o, e)
		"Feu d'artifice":
			for q in [[0.0, -0.25, 0.55, o], [-0.5, 0.35, 0.3, b], [0.55, 0.4, 0.3, Color(1.0, 0.4, 0.6) * teinte]]:
				for k in 8:
					var d := Vector2.from_angle(k * PI / 4.0 + 0.2) * r * float(q[2])
					ci.draw_line(c + Vector2(q[0], q[1]) * r + d * 0.35, c + Vector2(q[0], q[1]) * r + d, q[3], e)
		"Golem":
			ci.draw_colored_polygon(P.call([-0.45, -0.1, 0.45, -0.1, 0.35, 0.7, -0.35, 0.7]), b)
			ci.draw_colored_polygon(P.call([-0.24, -0.62, 0.24, -0.62, 0.28, -0.16, -0.28, -0.16]), b)
			for s in [-1.0, 1.0]:
				ci.draw_circle(c + Vector2(s * 0.68, 0.0) * r, r * 0.2, b)
				ci.draw_circle(c + Vector2(s * 0.7, 0.42) * r, r * 0.17, b)
				ci.draw_circle(c + Vector2(s * 0.11, -0.4) * r, r * 0.07, n)
			ci.draw_circle(c + Vector2(0, 0.25) * r, r * 0.13, o)
		"Phénix":
			ci.draw_colored_polygon(P.call([0.0, -0.1, -0.9, -0.65, -0.6, 0.0, -0.75, 0.15, -0.25, 0.3, 0.0, 0.25]), o)
			ci.draw_colored_polygon(P.call([0.0, -0.1, 0.9, -0.65, 0.6, 0.0, 0.75, 0.15, 0.25, 0.3, 0.0, 0.25]), o)
			ci.draw_colored_polygon(P.call([-0.14, -0.35, 0.14, -0.35, 0.18, 0.3, 0.0, 0.85, -0.18, 0.3]), b)
			ci.draw_circle(c + Vector2(0, -0.42) * r, r * 0.17, b)
		"Chute vers le ciel":
			for s in [-0.45, 0.45]:
				ci.draw_colored_polygon(P.call([s, -0.8, s + 0.3, -0.35, s + 0.1, -0.35, s + 0.1, 0.15, s - 0.1, 0.15, s - 0.1, -0.35, s - 0.3, -0.35]), b)
			ci.draw_circle(c + Vector2(0, 0.25) * r, r * 0.2, o)
			ci.draw_line(c + Vector2(-0.8, 0.72) * r, c + Vector2(0.8, 0.72) * r, n, e * 1.6)
		"Arrêt du temps":
			ci.draw_circle(c, r * 0.66, b)
			ci.draw_arc(c, r * 0.66, 0, TAU, 28, n, e, true)
			ci.draw_line(c, c + Vector2(0, -0.45) * r, n, e * 1.2)
			ci.draw_line(c, c + Vector2(0.3, 0.15) * r, n, e * 1.2)
			ci.draw_line(c + Vector2(-0.8, 0.8) * r, c + Vector2(0.8, -0.8) * r, Color(0.95, 0.2, 0.25) * teinte, e * 1.3)


static func element(ci: CanvasItem, id: String, c: Vector2, demi: float, teinte := Color.WHITE) -> void:
	_dessiner(ci, Runes.RECETTES.size() + ELEMENTS.size() * FORMES.size() + ELEMENTS.find(id), c, demi, teinte)
