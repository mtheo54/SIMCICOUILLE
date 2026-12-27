class_name ModeleArme
extends RefCounted
## Les modèles des armes, taillés en code : une famille par classe, cinq formes chacune, et la couleur du noyau qui luit
## dans le métal. Repère d'une arme : la main à l'origine, la lame vers +Z (devant), le haut vers +Y.
## faire(famille, forme, coeur, legende) rend [main droite, main gauche] ; l'une des deux peut être nulle.

const TEINTES := {
	"bois": Color(0.52, 0.34, 0.18), "bois_f": Color(0.3, 0.18, 0.1), "cuir": Color(0.36, 0.2, 0.12), "fer": Color(0.5, 0.52, 0.57), "acier": Color(0.8, 0.84, 0.92),
	"noir": Color(0.1, 0.1, 0.14), "gris": Color(0.27, 0.29, 0.34), "or": Color(1.0, 0.76, 0.22), "ivoire": Color(0.97, 0.94, 0.86), "rouge": Color(0.85, 0.14, 0.13), "nuit": Color(0.16, 0.18, 0.4),
	"crin": Color(0.9, 0.84, 0.7),
}
static var _faites := {}
static var _mats := {}

var _t := {}                             # matière → [points, normales]
var _lueur := Color.WHITE
var _f := 0
var _legende := false


static func faire(famille: String, forme: int, coeur: String, legende := false) -> Array:
	var cle := "%s/%d/%s/%s" % [famille, forme, coeur, legende]
	if not _faites.has(cle):
		var m := ModeleArme.new()
		m._lueur = Armes.COEURS[coeur].couleur
		m._f = forme
		m._legende = legende
		_faites[cle] = m.call("_" + famille)
	return (_faites[cle] as Array).map(func(p: Variant) -> Variant: return (p as PackedScene).instantiate() if p else null)


## Longueur de l'arme devant la main : [pied de la lame, pointe], pour la traînée et les étincelles
static func lame(famille: String, forme: int) -> Array:
	match famille:
		"magicien":
			return [Vector3(0, 0.45, 0), Vector3(0, 0.95 + 0.06 * forme, 0)]
		"athlete":
			return [Vector3(0, 0.05, 0.0), Vector3(0, 0, 0.2 + 0.04 * forme)]
		"furry":
			return [Vector3(0, 0.03, 0.08), Vector3(0, -0.035, 0.27 + 0.045 * forme)]
		"samourai":
			return [Vector3(0, 0, 0.25), Vector3(0, 0.14, [0.85, 1.05, 1.15, 1.25, 1.5][forme])]
		"combattant":
			return [Vector3(0, 0, 0.2), Vector3(0, 0, [0.72, 0.9, 1.05, 1.15, 1.32][forme])]
		"medecin":
			return [Vector3(0, 0, 0.12), Vector3(0, 0, [0.4, 0.55, 1.0, 1.1, 1.2][forme])]
		"scientifique", "pilote", "hors_la_loi":
			return [Vector3(0, 0.07, 0.2), Vector3(0, 0.07, 0.6 + 0.07 * forme)]
	return [Vector3(0, 0, 0.3), Vector3(0, 0, 0.95 + 0.06 * forme)]


# ================================================================ outils de taille

static func _mat(nom: String, lueur: Color) -> StandardMaterial3D:
	var cle := nom if nom != "lueur" else "lueur" + lueur.to_html()
	if not _mats.has(cle):
		var m := StandardMaterial3D.new()
		m.resource_name = "arme_" + nom
		m.albedo_color = lueur if nom == "lueur" else TEINTES[nom]
		if nom == "lueur":
			m.emission_enabled = true
			m.emission = lueur
			m.emission_energy_multiplier = 1.5
		_mats[cle] = m
	return _mats[cle]


## Un triangle, tourné pour que sa face regarde à l'opposé de « dedans »
func _tri(mat: String, a: Vector3, b: Vector3, c: Vector3, dedans: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-12:
		return
	if n.dot((a + b + c) / 3.0 - dedans) < 0.0:
		n = -n
		var x := b
		b = c
		c = x
	if not _t.has(mat):
		_t[mat] = [[], []]
	n = n.normalized()
	(_t[mat][0] as Array).append_array([a, c, b])
	(_t[mat][1] as Array).append_array([n, n, n])


func _quad(mat: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, dedans: Vector3) -> void:
	_tri(mat, a, b, c, dedans)
	_tri(mat, a, c, d, dedans)


func _tube(mat: String, a: Vector3, b: Vector3, ra: float, rb := -1.0, n := 6) -> void:
	rb = ra if rb < 0.0 else rb
	var ax := (b - a).normalized()
	var u := ax.cross(Vector3.UP if absf(ax.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := ax.cross(u)
	var mi := (a + b) * 0.5
	for i in n:
		var d0 := u * cos(TAU * i / n) + v * sin(TAU * i / n)
		var d1 := u * cos(TAU * (i + 1) / n) + v * sin(TAU * (i + 1) / n)
		_quad(mat, a + d0 * ra, a + d1 * ra, b + d1 * rb, b + d0 * rb, mi)
		_tri(mat, a, a + d0 * ra, a + d1 * ra, mi)
		_tri(mat, b, b + d0 * rb, b + d1 * rb, mi)


func _bloc(mat: String, c: Vector3, t: Vector3, rot := Vector3.ZERO, effile := 1.0) -> void:
	var b := Basis.from_euler(rot)
	var p := []
	for z in [-0.5, 0.5]:
		var k := effile if z > 0.0 else 1.0
		for q in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
			p.append(c + b * Vector3(q.x * t.x * k, q.y * t.y * k, z * t.z))
	for f in [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]:
		_quad(mat, p[f[0]], p[f[1]], p[f[2]], p[f[3]], c)


func _boule(mat: String, c: Vector3, r: float, etire := Vector3.ONE, n := 7) -> void:
	var p := func(i: int, j: int) -> Vector3:
		var th := PI * j / 5.0
		return c + Vector3(sin(th) * cos(TAU * i / n), cos(th), sin(th) * sin(TAU * i / n)) * etire * r
	for j in 5:
		for i in n:
			_quad(mat, p.call(i, j), p.call(i + 1, j), p.call(i + 1, j + 1), p.call(i, j + 1), c)


func _anneau(mat: String, c: Vector3, axe: Vector3, R: float, r: float, n := 12) -> void:
	var u := axe.cross(Vector3.UP if absf(axe.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := axe.cross(u).normalized()
	for i in n:
		var d0 := u * cos(TAU * i / n) + v * sin(TAU * i / n)
		var d1 := u * cos(TAU * (i + 1) / n) + v * sin(TAU * (i + 1) / n)
		var mi := c + (d0 + d1) * 0.5 * R
		for k in 4:
			var a0 := TAU * k / 4.0
			var a1 := TAU * (k + 1) / 4.0
			_quad(mat, c + d0 * (R + cos(a0) * r) + axe * sin(a0) * r, c + d1 * (R + cos(a0) * r) + axe * sin(a0) * r, c + d1 * (R + cos(a1) * r) + axe * sin(a1) * r, c + d0 * (R + cos(a1) * r) + axe * sin(a1) * r, mi)


## Une lame à section en losange : le dos et le fil, deux lignes de points (z, y) de même longueur
func _lame(mat: String, dos: Array, fil: Array, ep: float, ou := Transform3D.IDENTITY, fil_mat := "") -> void:
	for i in dos.size() - 1:
		var d0 := Vector3(0, dos[i].y, dos[i].x)
		var d1 := Vector3(0, dos[i + 1].y, dos[i + 1].x)
		var f0 := Vector3(0, fil[i].y, fil[i].x)
		var f1 := Vector3(0, fil[i + 1].y, fil[i + 1].x)
		var m0 := d0.lerp(f0, 0.42)
		var m1 := d1.lerp(f1, 0.42)
		var e0 := ep if d0.distance_to(f0) > 0.004 else 0.0
		var e1 := ep if d1.distance_to(f1) > 0.004 else 0.0
		var c := ou * ((m0 + m1) * 0.5)
		for s in [-1.0, 1.0]:
			var x0 := Vector3(s * e0, 0, 0)
			var x1 := Vector3(s * e1, 0, 0)
			_quad(mat, ou * d0, ou * d1, ou * (m1 + x1), ou * (m0 + x0), c)
			_quad(fil_mat if fil_mat != "" else mat, ou * (m0 + x0), ou * (m1 + x1), ou * f1, ou * f0, c)
	# le talon de la lame
	var d := ou * Vector3(0, dos[0].y, dos[0].x)
	var f := ou * Vector3(0, fil[0].y, fil[0].x)
	var m := d.lerp(f, 0.42)
	var av := ou * Vector3(0, dos[1].y, dos[1].x)
	_tri(mat, d, m + ou.basis.x * ep, f, av)
	_tri(mat, d, m - ou.basis.x * ep, f, av)


## Lame droite ou courbe : longueur, largeur, courbure ; se termine en pointe
func _lame_simple(mat: String, z0: float, l: float, large: float, courbe: float, ep: float, fil_mat := "", ventre := 0.0) -> void:
	var dos := []
	var fil := []
	for i in 9:
		var u := i / 8.0
		var y := courbe * u * u
		var w := large * (1.0 + ventre * sin(u * PI)) * (1.0 if u < 0.82 else (1.0 - u) / 0.18)
		dos.append(Vector2(z0 + l * u, y + w * (0.5 if courbe == 0.0 else 0.35)))
		fil.append(Vector2(z0 + l * u, y - w * (0.5 if courbe == 0.0 else 0.65)))
	_lame(mat, dos, fil, ep, Transform3D.IDENTITY, fil_mat)


func _finir() -> PackedScene:
	var am := ArrayMesh.new()
	for mat in _t:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = PackedVector3Array(_t[mat][0])
		a[Mesh.ARRAY_NORMAL] = PackedVector3Array(_t[mat][1])
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		am.surface_set_material(am.get_surface_count() - 1, _mat(mat, _lueur))
	_t = {}
	var n := Node3D.new()
	n.name = "arme"
	var mi := MeshInstance3D.new()
	mi.name = "modele"
	mi.mesh = am
	n.add_child(mi)
	mi.owner = n
	Toon.appliquer(n, 0.011, false)
	var p := PackedScene.new()
	p.pack(n)
	n.free()
	return p


func _choix(l: Array) -> Variant:
	return l[_f]


# ================================================================ les familles

func _poignee(l := 0.22, mat := "cuir", r := 0.024) -> void:
	_tube(mat, Vector3(0, 0, -l * 0.55), Vector3(0, 0, l * 0.45), r, r * 0.92)


func _combattant() -> Array:
	var l: float = _choix([0.6, 0.78, 0.94, 1.04, 1.2])
	var w: float = _choix([0.07, 0.085, 0.13, 0.15, 0.17])
	_poignee(0.24)
	_boule(_choix(["fer", "fer", "or", "or", "or"]), Vector3(0, 0, -0.16), 0.035 + 0.005 * _f)
	var g: float = 0.11 + 0.03 * _f
	_bloc(_choix(["fer", "or", "gris", "or", "or"]), Vector3(0, 0, 0.11), Vector3(0.045, g * 2.0, 0.045))
	if _f >= 3:                              # la garde s'ouvre en ailes
		for s in [-1.0, 1.0]:
			_lame("or", [Vector2(0.1, s * g), Vector2(0.2, s * (g + 0.09)), Vector2(0.34, s * (g + 0.12))], [Vector2(0.1, s * (g - 0.07)), Vector2(0.18, s * (g - 0.01)), Vector2(0.34, s * (g + 0.12))], 0.018)
	_lame_simple(_choix(["fer", "acier", "gris", "acier", "ivoire"]), 0.12, l, w, 0.0, 0.02 + 0.004 * _f, "lueur" if _f == 4 else ("acier" if _f == 2 else ""))
	if _f >= 2:                              # la gouttière gravée luit
		for k in 3 + _f:
			_bloc("lueur", Vector3(0, 0.004, 0.22 + k * (l - 0.26) / (3.0 + _f)), Vector3(0.05 + 0.008 * _f, 0.018, 0.055))
	if _f >= 1:
		_boule("lueur", Vector3(0, 0, 0.11), 0.034 + 0.004 * _f)
	return [_finir(), null]


func _samourai() -> Array:
	var l: float = _choix([0.7, 0.9, 1.0, 1.1, 1.34])
	var w: float = _choix([0.05, 0.05, 0.056, 0.062, 0.085])
	_poignee(0.32, _choix(["bois", "noir", "noir", "nuit", "ivoire"]), 0.023)
	if _f >= 1:
		for k in 5:                          # la tresse
			_bloc(_choix(["", "rouge", "rouge", "or", "or"]), Vector3(0, 0, -0.14 + k * 0.05), Vector3(0.05, 0.05, 0.014), Vector3(0, 0, PI * 0.25))
		_tube(_choix(["", "or", "gris", "or", "or"]), Vector3(0, 0, 0.135), Vector3(0, 0, 0.155), 0.06 + 0.008 * _f, -1.0, 8)
	_lame_simple(_choix(["bois", "acier", "noir", "nuit", "ivoire"]), 0.155, l, w, _choix([0.05, 0.09, 0.11, 0.13, 0.17]), 0.013 + 0.003 * _f, _choix(["", "acier", "lueur", "lueur", "lueur"]))
	if _f >= 3:                              # éclats qui suivent le dos de la lame
		for k in _f:
			var u := 0.3 + 0.18 * k
			_bloc("lueur", Vector3(0, 0.05 + 0.15 * u * u, 0.155 + l * u), Vector3(0.012, 0.035, 0.1), Vector3(-0.25 * u, 0, 0), 0.2)
	if _legende:
		_anneau("or", Vector3(0, 0, 0.15), Vector3(0, 0, 1), 0.13, 0.012, 14)
	return [_finir(), null]


func _medecin() -> Array:
	if _f < 2:                               # le scalpel
		_poignee(0.3, _choix(["fer", "acier", "", "", ""]), 0.017)
		_lame_simple("acier", 0.13, _choix([0.26, 0.42, 0, 0, 0]), _choix([0.06, 0.08, 0, 0, 0]), 0.03, 0.009, "lueur" if _f == 1 else "", 0.35)
		_bloc("lueur", Vector3(0, 0, 0.12), Vector3(0.04, 0.05, 0.025))
		return [_finir(), null]
	var l: float = _choix([0, 0, 0.95, 1.05, 1.15])      # la faux
	_tube(_choix(["", "", "bois_f", "gris", "ivoire"]), Vector3(0, 0, -0.45), Vector3(0, 0, l), 0.022, 0.026)
	_bloc("or", Vector3(0, 0, l), Vector3(0.07, 0.09, 0.08))
	var g := 0.55 + 0.08 * _f
	var dos := []
	var fil := []
	for i in 9:
		var u := i / 8.0
		var w := (0.15 + 0.02 * _f) * (1.0 - u * u)
		dos.append(Vector2(l + 0.05 - 0.4 * u * u, -g * u + 0.02))
		fil.append(Vector2(l + 0.05 - 0.4 * u * u - w, -g * u + 0.02 + w * 0.12))
	_lame(_choix(["", "", "acier", "acier", "ivoire"]), dos, fil, 0.018, Transform3D.IDENTITY, "lueur")
	_bloc("lueur", Vector3(0, 0.1, l), Vector3(0.03, 0.14, 0.03))
	_bloc("lueur", Vector3(0, 0.1, l), Vector3(0.03, 0.03, 0.12))
	return [_finir(), null]


func _entrepreneur() -> Array:
	var m: String = _choix(["bois_f", "noir", "or", "nuit", "or"])
	_poignee(0.22, "noir", 0.02)
	_boule("or", Vector3(0, 0, -0.15), 0.045 + 0.006 * _f)
	if _f >= 3:
		_boule("lueur", Vector3(0, 0, -0.15), 0.05 + 0.006 * _f, Vector3(0.75, 1.15, 0.75), 5)
	if _f == 0:
		_tube(m, Vector3(0, 0, 0.1), Vector3(0, 0, 0.85), 0.02, 0.014)
		_tube("fer", Vector3(0, 0, 0.83), Vector3(0, 0, 0.88), 0.018, 0.016)
	else:
		_tube("or", Vector3(0, 0, 0.1), Vector3(0, 0, 0.13), 0.04, 0.03, 8)
		_lame_simple("acier" if _f < 4 else "or", 0.13, 0.7 + 0.07 * _f, 0.035 + 0.008 * _f, 0.0, 0.014, "lueur" if _f >= 2 else "")
	if _f >= 2:                              # des pièces enfilées sur la garde
		for k in _f:
			_tube("or", Vector3(0, 0, 0.15 + k * 0.045), Vector3(0, 0, 0.162 + k * 0.045), 0.07 - k * 0.008, -1.0, 10)
	return [_finir(), null]


func _artiste() -> Array:
	var l: float = 0.72 + 0.07 * _f
	_tube(_choix(["bois", "rouge", "nuit", "ivoire", "ivoire"]), Vector3(0, 0, -0.35), Vector3(0, 0, l - 0.12), 0.017, 0.024 + 0.003 * _f)
	_tube(_choix(["fer", "or", "or", "or", "or"]), Vector3(0, 0, l - 0.13), Vector3(0, 0, l), 0.034 + 0.005 * _f, 0.045 + 0.007 * _f, 8)
	if _f == 3:                              # la plume
		for s in [-1.0, 1.0]:
			_lame("ivoire", [Vector2(l - 0.05, 0.0), Vector2(l + 0.2, s * 0.02), Vector2(l + 0.5, s * 0.03)], [Vector2(l - 0.05, s * 0.06), Vector2(l + 0.15, s * 0.17), Vector2(l + 0.5, s * 0.03)], 0.014, Transform3D.IDENTITY, "lueur")
	else:
		_tube("crin", Vector3(0, 0, l), Vector3(0, 0, l + 0.1), 0.05 + 0.008 * _f, 0.075 + 0.012 * _f, 8)
		_tube("lueur", Vector3(0, 0, l + 0.1), Vector3(0, 0, l + 0.3 + 0.03 * _f), 0.075 + 0.012 * _f, 0.004, 8)
	if _f == 4:
		var c := ["rouge", "or", "nuit", "acier"]
		for k in 4:
			_boule(c[k], Vector3(cos(k * TAU / 4.0) * 0.1, sin(k * TAU / 4.0) * 0.1, l - 0.05), 0.035)
	return [_finir(), null]


func _magicien() -> Array:
	var h: float = 0.72 + 0.05 * _f
	_tube(_choix(["bois", "bois_f", "nuit", "gris", "ivoire"]), Vector3(0, -0.45, 0), Vector3(0, h, 0), 0.02, 0.027)
	if _f == 0:
		_boule("bois", Vector3(0, h, 0), 0.05)
	else:
		_anneau("or", Vector3(0, h - 0.04, 0), Vector3.UP, 0.04 + 0.006 * _f, 0.012, 8)
		for k in 3 + int(_f > 2):            # les griffes qui tiennent le cristal
			var a := TAU * k / (3.0 + int(_f > 2))
			var d := Vector3(cos(a), 0, sin(a))
			_tube(_choix(["", "bois_f", "or", "or", "or"]), Vector3(0, h - 0.02, 0) + d * 0.03, Vector3(0, h + 0.1, 0) + d * (0.085 + 0.01 * _f), 0.014, 0.012, 5)
			_tube(_choix(["", "bois_f", "or", "or", "or"]), Vector3(0, h + 0.1, 0) + d * (0.085 + 0.01 * _f), Vector3(0, h + 0.24 + 0.02 * _f, 0) + d * 0.05, 0.012, 0.004, 5)
	var r := 0.05 + 0.009 * _f
	_tube("lueur", Vector3(0, h + 0.02, 0), Vector3(0, h + 0.1, 0), 0.02, r, 5)
	_tube("lueur", Vector3(0, h + 0.1, 0), Vector3(0, h + 0.22 + 0.025 * _f, 0), r, 0.003, 5)
	if _f >= 3:
		_anneau("or", Vector3(0, h + 0.13, 0), Vector3(0.3, 1, 0).normalized(), 0.17 + 0.02 * _f, 0.01, 16)
		_anneau("lueur", Vector3(0, h + 0.13, 0), Vector3(-0.5, 1, 0.3).normalized(), 0.13 + 0.02 * _f, 0.007, 16)
	return [_finir(), null]


func _ingenieur() -> Array:
	var l: float = 0.6 + 0.06 * _f
	var m: String = _choix(["fer", "rouge", "gris", "noir", "ivoire"])
	_poignee(0.26, "cuir", 0.028)
	_bloc(m, Vector3(0, 0, l * 0.5 + 0.05), Vector3(0.04, 0.065, l - 0.05))
	var e: float = 1.0 + 0.16 * _f
	_bloc(m, Vector3(0, 0, l + 0.03), Vector3(0.07, 0.16, 0.14) * e)
	for s in [-1.0, 1.0]:                    # les deux mâchoires
		_bloc(_choix(["fer", "acier", "acier", "or", "or"]), Vector3(0, s * 0.075 * e, l + 0.15 * e), Vector3(0.06, 0.055, 0.15) * e, Vector3(-s * 0.18, 0, 0), 0.8)
	_boule("lueur", Vector3(0, 0, l + 0.08 * e), 0.05 * e)
	if _f >= 1:
		_tube("acier", Vector3(0, 0.055, 0.18), Vector3(0, 0.055, l), 0.016)
	if _f >= 2:                              # les pistons
		for s in [-1.0, 1.0]:
			_tube("acier", Vector3(s * 0.05, 0, l - 0.24), Vector3(s * 0.05, 0, l - 0.02), 0.02)
			_tube("lueur", Vector3(s * 0.05, 0, l - 0.3), Vector3(s * 0.05, 0, l - 0.24), 0.03)
	if _f >= 3:                              # un engrenage autour de la tête
		_anneau("or", Vector3(0, 0, l + 0.02), Vector3(1, 0, 0), 0.2 + 0.02 * _f, 0.018, 12)
		for k in 8:
			var a := TAU * k / 8.0
			_bloc("or", Vector3(0, cos(a) * (0.23 + 0.02 * _f), l + 0.02 + sin(a) * (0.23 + 0.02 * _f)), Vector3(0.035, 0.045, 0.045), Vector3(-a, 0, 0))
	return [_finir(), null]


func _batisseur() -> Array:
	var l: float = 0.66 + 0.06 * _f
	var e: float = 1.0 + 0.2 * _f
	_tube(_choix(["bois", "bois_f", "gris", "bois_f", "ivoire"]), Vector3(0, 0, -0.3), Vector3(0, 0, l + 0.1), 0.026 + 0.003 * _f)
	var t: String = _choix(["fer", "acier", "gris", "gris", "or"])
	_bloc(t, Vector3(0, 0, l), Vector3(0.13, 0.3, 0.14) * e)
	for s in [-1.0, 1.0]:
		_bloc(_choix(["fer", "gris", "acier", "acier", "ivoire"]), Vector3(0, s * 0.165 * e, l), Vector3(0.16, 0.05, 0.17) * e)
	if _f >= 1:
		_bloc("lueur", Vector3(0, 0, l), Vector3(0.14, 0.05, 0.05) * e)
	if _f >= 2:
		for s in [-1.0, 1.0]:
			_bloc("lueur", Vector3(0, s * 0.1 * e, l), Vector3(0.135, 0.02, 0.145) * e)
	if _f >= 3:                              # des blocs de roche qui tiennent en l'air autour de la tête
		for k in 5:
			var a := TAU * k / 5.0
			_bloc("ivoire" if _f == 4 else "fer", Vector3(cos(a) * 0.17 * e, sin(a) * 0.24 * e, l + 0.12 * e * sin(a * 2.0)), Vector3(0.05, 0.06, 0.05) * e, Vector3(a, a * 2.0, 0))
	return [_finir(), null]


func _policier() -> Array:
	var l: float = 0.55 + 0.07 * _f
	_poignee(0.24, "noir", 0.026)
	_tube("noir", Vector3(0, 0, 0.06), Vector3(0, 0.11, 0.06), 0.02)      # la poignée latérale
	_tube(_choix(["noir", "noir", "nuit", "nuit", "ivoire"]), Vector3(0, 0, 0.1), Vector3(0, 0, l), 0.028 + 0.003 * _f)
	_boule(_choix(["noir", "acier", "or", "or", "or"]), Vector3(0, 0, l), 0.034 + 0.004 * _f)
	if _f >= 1:
		for k in 2 + _f:
			_tube("lueur", Vector3(0, 0, 0.24 + k * (l - 0.28) / (2.0 + _f)), Vector3(0, 0, 0.27 + k * (l - 0.28) / (2.0 + _f)), 0.036 + 0.004 * _f, -1.0, 8)
	if _f >= 2:                              # la masse : six ailettes
		for k in 6:
			var a := TAU * k / 6.0
			var d := Vector3(cos(a), sin(a), 0)
			_bloc("acier" if _f < 4 else "or", Vector3(0, 0, l) + d * (0.055 + 0.01 * _f), Vector3(0.022, 0.06 + 0.016 * _f, 0.17 + 0.01 * _f), Vector3(0, 0, a - PI * 0.5))
	if _f >= 3:
		_anneau("or", Vector3(0, 0, l), Vector3(0, 0, 1), 0.15 + 0.02 * _f, 0.012, 14)
	return [_finir(), null]


func _un_gant(s: float) -> PackedScene:
	if _f == 0:                              # gants de boxe
		_boule("rouge", Vector3(0, 0, 0.05), 0.115, Vector3(0.95, 0.95, 1.15), 9)
		_boule("rouge", Vector3(s * 0.08, 0.02, 0.06), 0.05)
		_tube("ivoire", Vector3(0, 0.02, -0.04), Vector3(0, 0.12, -0.05), 0.07, 0.075, 8)
		return _finir()
	var e: float = 0.9 + 0.13 * _f
	var m: String = _choix(["", "fer", "gris", "nuit", "or"])
	_bloc(m, Vector3(0, 0, 0.04), Vector3(0.17, 0.15, 0.19) * e)
	for k in 4:                              # les phalanges
		_bloc(_choix(["", "acier", "acier", "or", "ivoire"]), Vector3((-0.06 + k * 0.04) * e, 0.035 * e, 0.14 * e), Vector3(0.035, 0.05, 0.05) * e)
		if _f >= 2:
			_tube(_choix(["", "", "acier", "lueur", "lueur"]), Vector3((-0.06 + k * 0.04) * e, 0.035 * e, 0.16 * e), Vector3((-0.06 + k * 0.04) * e, 0.04 * e, (0.21 + 0.015 * _f) * e), 0.016 * e, 0.002, 5)
	_bloc("lueur", Vector3(0, 0.08 * e, 0.03), Vector3(0.07, 0.025, 0.09) * e)
	# la manchette, qui remonte sur l'avant-bras
	_tube(m, Vector3(0, 0.05, -0.02), Vector3(-s * 0.03, 0.2 + 0.03 * _f, -0.04), 0.085 * e, 0.1 * e, 7)
	_tube(_choix(["", "acier", "acier", "or", "ivoire"]), Vector3(-s * 0.03, 0.2 + 0.03 * _f, -0.04), Vector3(-s * 0.032, 0.225 + 0.03 * _f, -0.042), 0.112 * e, -1.0, 7)
	if _f >= 3:                              # les ailettes du tonnerre
		for k in 3:
			_lame("or" if _f == 3 else "ivoire", [Vector2(-0.05, 0.1 + 0.07 * k), Vector2(-0.16, 0.16 + 0.07 * k), Vector2(-0.3 - 0.03 * _f, 0.25 + 0.08 * k)], [Vector2(-0.05, 0.05 + 0.07 * k), Vector2(-0.16, 0.1 + 0.07 * k), Vector2(-0.3 - 0.03 * _f, 0.25 + 0.08 * k)], 0.012, Transform3D(Basis.IDENTITY, Vector3(s * 0.02, 0, 0)), "lueur")
	return _finir()


func _athlete() -> Array:
	return [_un_gant(1.0), _un_gant(-1.0)]


func _furry() -> Array:
	return [_griffes(1.0), _griffes(-1.0)]


func _griffes(s: float) -> PackedScene:
	var metal: String = _choix(["fer", "acier", "gris", "nuit", "or"])
	var bout := 0.27 + 0.045 * _f
	_tube("noir", Vector3(0, 0.025, 0), Vector3(0, 0.115, 0), 0.085, 0.078, 8)
	_tube(metal, Vector3(0, 0.09, 0), Vector3(0, 0.116, 0), 0.084, -1.0, 8)
	_bloc(metal, Vector3(0, 0.014, 0.069), Vector3(0.165, 0.064, 0.074))
	_boule("lueur", Vector3(-s * 0.078, 0.067, 0.012), 0.028)
	for i in range(-1, 2):
		var fin := Vector2(bout - absf(i) * 0.036, -0.035)
		var t := Transform3D(Basis(Vector3.UP, i * 0.12), Vector3(i * 0.047, 0, 0))
		_lame(metal, [Vector2(0.074, 0.045), Vector2(bout * 0.65, 0.062), fin],
			[Vector2(0.074, -0.011), Vector2(bout * 0.65, 0.017), fin], 0.014, t, "lueur")
	if _f >= 2:
		for i in _f - 1:
			_tube("lueur", Vector3(0, 0.138 + i * 0.03, 0), Vector3(0, 0.148 + i * 0.03, 0), 0.078, -1.0, 8)
	return _finir()


func _scientifique() -> Array:
	var e: float = 1.0 + 0.12 * _f
	_tube("noir", Vector3(0, 0.0, 0.02), Vector3(0, -0.12, -0.03), 0.026, 0.03)
	_bloc(_choix(["ivoire", "gris", "ivoire", "noir", "ivoire"]), Vector3(0, 0.07, 0.08), Vector3(0.09, 0.11, 0.34) * e)
	_bloc("gris", Vector3(0, 0.06, -0.15 * e), Vector3(0.07, 0.09, 0.14) * e)
	var l := 0.45 + 0.07 * _f
	_tube("gris", Vector3(0, 0.07, 0.2), Vector3(0, 0.07, l), 0.028 * e, 0.024 * e, 8)
	_tube("lueur", Vector3(0, 0.15 * e, -0.02), Vector3(0, 0.15 * e, 0.16), 0.035 * e, -1.0, 8)      # la cuve
	for k in 2 + _f:                         # les bobines
		_anneau("lueur" if k % 2 == 0 or _f > 2 else "or", Vector3(0, 0.07, 0.28 + k * (l - 0.28) / (2.0 + _f)), Vector3(0, 0, 1), 0.048 * e, 0.012, 10)
	if _f >= 3:                              # le canon s'ouvre en trois fourches
		for k in 3:
			var a := TAU * k / 3.0 + 0.5
			var d := Vector3(cos(a), sin(a), 0)
			_lame("gris" if _f == 3 else "or", [Vector2(l - 0.1, 0.04), Vector2(l + 0.05, 0.1), Vector2(l + 0.24, 0.045)], [Vector2(l - 0.1, 0.02), Vector2(l + 0.05, 0.055), Vector2(l + 0.24, 0.045)], 0.014, Transform3D(Basis(Vector3(0, 0, 1), a - PI * 0.5), Vector3(0, 0.07, 0) + d * 0.02))
		_boule("lueur", Vector3(0, 0.07, l + 0.09), 0.04 + 0.01 * (_f - 3))
	return [_finir(), null]


func _un_revolver() -> PackedScene:
	var e: float = 1.0 + 0.13 * _f
	var m: String = _choix(["fer", "acier", "gris", "noir", "ivoire"])
	_bloc(_choix(["bois", "bois_f", "bois_f", "rouge", "or"]), Vector3(0, -0.03, -0.03), Vector3(0.045, 0.15, 0.06) * e, Vector3(0.35, 0, 0))
	_bloc(m, Vector3(0, 0.055, 0.06), Vector3(0.05, 0.07, 0.17) * e)
	_tube(_choix(["fer", "acier", "acier", "or", "or"]), Vector3(0, 0.06, 0.04), Vector3(0, 0.06, 0.14 * e), 0.047 * e, -1.0, 6)
	_tube(m, Vector3(0, 0.07, 0.12), Vector3(0, 0.07, (0.36 + 0.05 * _f) * e), 0.022 * e, 0.024 * e, 6)
	if _f >= 1:
		_bloc("lueur", Vector3(0, 0.1 * e, 0.24 * e), Vector3(0.012, 0.018, 0.2) * e)
	if _f >= 2:
		_tube(m, Vector3(0, 0.025, 0.14), Vector3(0, 0.025, (0.3 + 0.05 * _f) * e), 0.016 * e)
	if _f >= 3:
		_lame("acier" if _f == 3 else "or", [Vector2(0.2, 0.0), Vector2(0.4, -0.02), Vector2(0.62, 0.05)], [Vector2(0.2, -0.05), Vector2(0.38, -0.12), Vector2(0.62, 0.05)], 0.01, Transform3D.IDENTITY, "lueur")
	return _finir()


func _hors_la_loi() -> Array:
	return [_un_revolver(), _un_revolver()]


func _pilote() -> Array:
	var e: float = 1.0 + 0.14 * _f
	_tube("noir", Vector3(0, 0.0, 0.0), Vector3(0, -0.12, -0.03), 0.026, 0.03)
	if _f == 0:
		_tube("rouge", Vector3(0, 0.07, -0.05), Vector3(0, 0.07, 0.34), 0.055, 0.06, 8)
		_tube("fer", Vector3(0, 0.07, 0.34), Vector3(0, 0.07, 0.38), 0.07, -1.0, 8)
		_tube("lueur", Vector3(0, 0.07, 0.36), Vector3(0, 0.07, 0.4), 0.045, 0.02, 8)
		return [_finir(), null]
	var l: float = 0.55 + 0.06 * _f
	for k in (1 if _f < 3 else 3):           # un tube, puis trois
		var d := Vector3.ZERO if _f < 3 else Vector3(cos(TAU * k / 3.0 + PI * 0.5), sin(TAU * k / 3.0 + PI * 0.5), 0) * 0.075
		var r := 0.07 * e if _f < 3 else 0.06
		var c := Vector3(0, 0.12, 0) + d
		_tube(_choix(["", "nuit", "gris", "nuit", "ivoire"]), c + Vector3(0, 0, -0.25), c + Vector3(0, 0, l), r, -1.0, 8)
		_tube(_choix(["", "or", "rouge", "or", "or"]), c + Vector3(0, 0, l), c + Vector3(0, 0, l + 0.05), r * 1.2, -1.0, 8)
		_tube("lueur", c + Vector3(0, 0, l + 0.04), c + Vector3(0, 0, l + 0.14), r * 0.75, 0.01, 8)
	for s in [-1.0, 1.0]:
		_bloc("rouge" if _f < 4 else "or", Vector3(s * 0.11 * e, 0.12, -0.18), Vector3(0.1, 0.015, 0.14) * e, Vector3(0, s * 0.4, 0))
	_bloc("gris", Vector3(0, 0.12 + 0.1 * e, 0.12), Vector3(0.03, 0.05, 0.14))
	return [_finir(), null]


func _survivaliste() -> Array:
	var h: float = 0.52 + 0.06 * _f
	var m: String = _choix(["bois", "bois_f", "gris", "nuit", "ivoire"])
	_bloc("cuir", Vector3(0, 0, 0.02), Vector3(0.045, 0.16, 0.05))
	for s in [-1.0, 1.0]:
		var avant := Vector3(0, s * 0.08, 0.03)
		for i in 5:
			var u := (i + 1) / 5.0
			var p := Vector3(0, s * (0.08 + (h - 0.08) * u), 0.03 + 0.06 * sin(u * PI) - 0.2 * u * u)
			_tube(m, avant, p, 0.026 - 0.016 * (u - 0.2), 0.026 - 0.016 * u, 5)
			if _f >= 1 and i == 2:
				_boule("lueur", p, 0.03 + 0.005 * _f)
			avant = p
		_tube("acier", avant, Vector3(0, 0, -0.17), 0.004, -1.0, 3)      # la corde
		if _f == 2:
			_tube("fer", avant - Vector3(0.02, 0, 0), avant + Vector3(0.02, 0, 0), 0.055, -1.0, 8)
		if _f >= 3:                          # des plumes au bout des branches
			for k in 3:
				_lame("or" if _f == 4 else "acier", [Vector2(avant.z, avant.y - s * 0.04 * k), Vector2(avant.z - 0.12, avant.y + s * (0.08 - 0.03 * k)), Vector2(avant.z - 0.26, avant.y + s * (0.12 - 0.07 * k))],
					[Vector2(avant.z, avant.y - s * (0.04 * k + 0.03)), Vector2(avant.z - 0.12, avant.y + s * (0.03 - 0.03 * k)), Vector2(avant.z - 0.26, avant.y + s * (0.12 - 0.07 * k))], 0.008, Transform3D.IDENTITY, "lueur")
	return [null, _finir()]


func _conducteur() -> Array:
	# Bâton / lanterne de signal ferroviaire qui évolue vers l'Aiguilleur du destin
	var l: float = 0.85 + 0.08 * _f
	_tube("cuir", Vector3(0, 0, -0.15), Vector3(0, 0, 0.12), 0.028, 0.03, 6)
	_tube(_choix(["fer", "acier", "gris", "nuit", "or"]), Vector3(0, 0, 0.12), Vector3(0, 0, l), 0.024, 0.03, 8)
	# phare / lanterne au sommet
	_bloc(_choix(["gris", "rouge", "nuit", "or", "or"]), Vector3(0, 0, l + 0.08), Vector3(0.16, 0.16, 0.18) * (1.0 + 0.08 * _f))
	_boule("lueur", Vector3(0, 0, l + 0.16), 0.085 + 0.014 * _f)
	if _f >= 2:
		for s in [-1.0, 1.0]:
			_bloc("rouge" if _f < 4 else "or", Vector3(s * 0.14, 0, l + 0.04), Vector3(0.08, 0.04, 0.22))
	return [_finir(), null]


func _floriste() -> Array:
	# Mini-frigo rétro lourd fleuri (double porte, poignée chromée, joint, petites fleurs pastel — sans nourriture)
	var e: float = 1.0 + 0.08 * _f
	_poignee(0.24, "cuir", 0.026)
	_tube("acier", Vector3(0, 0, 0.10), Vector3(0, 0, 0.26), 0.028, 0.032, 6)
	var c := Vector3(0, 0.02, 0.49)
	# caisse principale
	_bloc(_choix(["ivoire", "ivoire", "acier", "ivoire", "or"]), c, Vector3(0.32, 0.24, 0.44) * e)
	# porte congélateur + grande porte avec joint sombre et poignées chromées
	_bloc("noir", c + Vector3(0, 0.115 * e, 0.04 * e), Vector3(0.325 * e, 0.018, 0.022))
	_bloc("acier", c + Vector3(0, 0.130 * e, 0.13 * e), Vector3(0.30 * e, 0.022, 0.15 * e))
	_bloc("acier", c + Vector3(0, 0.130 * e, -0.07 * e), Vector3(0.30 * e, 0.022, 0.23 * e))
	_bloc("or", c + Vector3(0.11 * e, 0.152 * e, -0.05 * e), Vector3(0.026, 0.022, 0.12 * e))
	_bloc("or", c + Vector3(0.11 * e, 0.152 * e, 0.13 * e), Vector3(0.026, 0.022, 0.07 * e))
	# petites fleurs pastel 3D écloses au sommet
	var top := c + Vector3(0, 0.02, 0.24 * e)
	_boule("lueur", top, 0.048 + 0.007 * _f)
	for k in 5 + _f:
		var a := TAU * float(k) / float(5 + _f)
		var fp := top + Vector3(cos(a) * 0.115 * e, sin(a) * 0.095 * e, 0.04 + 0.018 * (k % 2))
		_boule("lueur" if k % 2 == 0 else "or", fp, 0.036 + 0.003 * _f)
	return [_finir(), null]
