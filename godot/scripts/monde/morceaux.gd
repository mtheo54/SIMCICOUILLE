class_name Morceaux
extends Node3D
## Un sol en morceaux, pour les arènes de rêve : chaque morceau est un vrai sol qui bouge, tremble, tombe et revient.
## L'arène donne une « forme » : une fonction (morceau, temps) -> [position, lacet, présent] ; les morceaux y vont tout seuls.
## sol(x, z) répond comme le relief du monde : les alertes au sol et les boss s'en servent.

const VIDE := -70.0                      # sous l'arène : là où il n'y a rien

class Morceau extends RefCounted:
	var n: AnimatableBody3D
	var poly := PackedVector2Array()       # contour vu de dessus, autour de son centre
	var r := 1.0                           # rayon du cercle qui le contient
	var genre := ""
	var i := 0
	var pos := Vector3.ZERO
	var lacet := 0.0
	var la := true                         # présent dans la forme en cours
	var etat := "la"                       # la, tremble, chute, loin
	var t := 0.0
	var retour := 6.0
	var chute := 0.0
	var vit := 0.0
	var lueurs: Array[MeshInstance3D] = []
	var forme_col: CollisionShape3D

	func solide() -> bool:
		return etat == "la" or etat == "tremble"

var l: Array[Morceau] = []
var forme := Callable()                  # (Morceau, t) -> [Vector3, float, bool]
var t := 0.0
var vite := 3.0                          # à quelle allure ils rejoignent leur place
var agite := 0.0                         # tremblement de tout le sol
var etale := 0.0                         # les morceaux partent l'un après l'autre : secondes entre deux
var arrive := 30.0                       # d'où ils arrivent : de la brume, dessous (négatif : du ciel)
var garde := Vector3.INF                 # le héros attend là : le morceau qui le porte ne bouge pas et ne tombe pas
var _rouge: StandardMaterial3D


func _init() -> void:
	_rouge = StandardMaterial3D.new()
	_rouge.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_rouge.albedo_color = Color(1.0, 0.16, 0.08)


## Ajoute un morceau : les maillages sont [mesh, matière, transform], le premier porte la collision
func ajouter(genre: String, maillages: Array, poly: PackedVector2Array, boites := []) -> Morceau:
	var m := Morceau.new()
	m.genre = genre
	m.i = l.size()
	m.poly = poly
	for p in poly:
		m.r = maxf(m.r, p.length())
	m.n = AnimatableBody3D.new()
	m.n.sync_to_physics = false
	m.n.collision_layer = 1
	m.n.collision_mask = 0
	add_child(m.n)
	for x in maillages:
		var mi := MeshInstance3D.new()
		mi.mesh = x[0]
		mi.material_override = x[1]
		mi.transform = x[2] if x.size() > 2 else Transform3D.IDENTITY
		m.n.add_child(mi)
	m.forme_col = CollisionShape3D.new()
	m.forme_col.shape = _prisme(poly, 1.6)
	m.n.add_child(m.forme_col)
	for b in boites:                       # [taille, centre] : dossiers, colonnes…
		var cs := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = b[0]
		cs.shape = s
		cs.position = b[1]
		m.n.add_child(cs)
	# un liseré rouge qui s'allume quand il va tomber
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in poly.size():
		var a := poly[k]
		var b := poly[(k + 1) % poly.size()]
		var ia := a * (1.0 - 0.35 / maxf(a.length(), 0.5))
		var ib := b * (1.0 - 0.35 / maxf(b.length(), 0.5))
		for q in [a, b, ib, a, ib, ia]:
			st.add_vertex(Vector3(q.x, 0.05, q.y))
	var mi2 := MeshInstance3D.new()
	mi2.mesh = st.commit()
	_rouge.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi2.material_override = _rouge
	mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi2.visible = false
	m.n.add_child(mi2)
	m.lueurs.append(mi2)
	l.append(m)
	return m


## Un volume plat sous un contour, découpé en triangles : le contour peut être creux
static func _prisme(poly: PackedVector2Array, ep: float) -> Shape3D:
	var f := PackedVector3Array()
	var tri := Geometry2D.triangulate_polygon(poly)
	for k in range(0, tri.size(), 3):
		var a := poly[tri[k]]
		var b := poly[tri[k + 1]]
		var c := poly[tri[k + 2]]
		f.append_array([Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(c.x, 0, c.y), Vector3(a.x, -ep, a.y), Vector3(c.x, -ep, c.y), Vector3(b.x, -ep, b.y)])
	for k in poly.size():
		var a := poly[k]
		var b := poly[(k + 1) % poly.size()]
		f.append_array([Vector3(a.x, 0, a.y), Vector3(a.x, -ep, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, 0, b.y), Vector3(a.x, -ep, a.y), Vector3(b.x, -ep, b.y)])
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(f)
	return s


## Le dessous d'un morceau arraché : le contour rentre et descend en pointe, comme un bout d'île
static func roche(poly: PackedVector2Array, ep: float, graine := 0) -> ArrayMesh:
	var h := RandomNumberGenerator.new()
	h.seed = graine + 77
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var tri := Geometry2D.triangulate_polygon(poly)
	for k in range(0, tri.size(), 3):
		var t3 := [poly[tri[k]], poly[tri[k + 1]], poly[tri[k + 2]]]
		if (t3[1] - t3[0]).cross(t3[2] - t3[0]) < 0.0:
			t3.reverse()
		for q in t3:
			st.add_vertex(Vector3(q.x, 0, q.y))
	var rangs := [poly]
	var ys := [0.0, -ep * 0.35, -ep * 0.7]
	for e in [0.94, 0.6]:
		var p2 := PackedVector2Array()
		for q in poly:
			p2.append(q * e * h.randf_range(0.86, 1.08))
		rangs.append(p2)
	var bas := Vector3(h.randf_range(-1, 1), -ep * h.randf_range(1.0, 1.5), h.randf_range(-1, 1))
	var sens := 1.0
	var aire := 0.0
	for k in poly.size():
		aire += poly[k].cross(poly[(k + 1) % poly.size()])
	sens = signf(aire)
	var face := func(a: Vector3, b: Vector3, c: Vector3) -> void:
		for q in ([a, b, c] if sens > 0.0 else [a, c, b]):
			st.add_vertex(q)
	for k in poly.size():
		var s2 := (k + 1) % poly.size()
		for e in 2:
			var a := Vector3(rangs[e][k].x, ys[e], rangs[e][k].y)
			var b := Vector3(rangs[e][s2].x, ys[e], rangs[e][s2].y)
			var c := Vector3(rangs[e + 1][k].x, ys[e + 1], rangs[e + 1][k].y)
			var d := Vector3(rangs[e + 1][s2].x, ys[e + 1], rangs[e + 1][s2].y)
			face.call(a, c, b)
			face.call(b, c, d)
		face.call(Vector3(rangs[2][k].x, ys[2], rangs[2][k].y), bas, Vector3(rangs[2][s2].x, ys[2], rangs[2][s2].y))
	st.generate_normals()
	return st.commit()


## Contour d'une part de couronne, autour de son centre ; renvoie [contour, centre]
static func part(r0: float, r1: float, a0: float, a1: float, jeu := 0.08) -> Array:
	var pts := PackedVector2Array()
	var n := maxi(int((a1 - a0) * r1 / 1.6), 3)
	if r0 <= 0.01:
		for k in 28:
			var a := k * TAU / 28.0
			pts.append(Vector2(sin(a), -cos(a)) * r1)
		return [pts, Vector2.ZERO]
	for k in n + 1:
		var a := lerpf(a0 + jeu / r1, a1 - jeu / r1, k / float(n))
		pts.append(Vector2(sin(a), -cos(a)) * (r1 - jeu))
	for k in n + 1:
		var a := lerpf(a1 - jeu / r0, a0 + jeu / r0, k / float(n))
		pts.append(Vector2(sin(a), -cos(a)) * (r0 + jeu))
	var am := (a0 + a1) * 0.5
	var c := Vector2(sin(am), -cos(am)) * (r0 + r1) * 0.5
	for k in pts.size():
		pts[k] -= c
	return [pts, c]


static func rectangle(x: float, z: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-x, -z) * 0.5, Vector2(x, -z) * 0.5, Vector2(x, z) * 0.5, Vector2(-x, z) * 0.5])


# ---------------------------------------------------------------- où est le sol

func dedans(m: Morceau, p: Vector3, marge := 0.0) -> bool:
	var e := p - m.n.global_position
	if Vector2(e.x, e.z).length() > m.r + marge:
		return false
	var a := m.n.rotation.y
	var q := Vector2(e.x * cos(a) - e.z * sin(a), e.x * sin(a) + e.z * cos(a))
	if Geometry2D.is_point_in_polygon(q, m.poly):
		return true
	if marge > 0.0:
		for k in m.poly.size():
			if Geometry2D.get_closest_point_to_segment(q, m.poly[k], m.poly[(k + 1) % m.poly.size()]).distance_to(q) < marge:
				return true
	return false


## Le plus haut sol sous (x, z) qui ne soit pas au-dessus de « plafond » ; vide si rien
func sol(x: float, z: float, plafond := INF) -> float:
	var y := -INF
	var haut := -INF
	for m in l:
		if m.solide() and dedans(m, Vector3(x, 0, z)):
			var g := m.n.global_position.y
			haut = maxf(haut, g)
			if g <= plafond:
				y = maxf(y, g)
	if y > -INF:
		return y
	return haut if haut > -INF else global_position.y + VIDE


func sous(p: Vector3) -> Morceau:
	var best: Morceau = null
	for m in l:
		if m.solide() and dedans(m, p) and m.n.global_position.y < p.y + 1.0 and (best == null or m.n.global_position.y > best.n.global_position.y):
			best = m
	return best


## Le morceau solide le plus proche (celui où l'on repêche le héros)
func proche(p: Vector3) -> Morceau:
	var best: Morceau = null
	var d := INF
	for m in l:
		if m.etat == "la" and m.la and m.chute < 1.0:      # pas celui qui remonte encore de la brume
			var e := (m.n.global_position - p).slide(Vector3.UP).length() - m.r * 0.6
			if e < d:
				d = e
				best = m
	return best


func solides() -> Array:
	return l.filter(func(m: Morceau) -> bool: return m.etat == "la" and m.la)


# ---------------------------------------------------------------- vivre

## Il tremble, son bord rougit, puis il tombe ; il revient après « retour » secondes (0 : jamais)
func effondrer(m: Morceau, delai := 1.2, retour := 7.0) -> void:
	if m == null or m.etat != "la":
		return
	m.etat = "tremble"
	m.t = delai
	m.retour = retour
	m.lueurs[0].visible = true
	Bruits.jouer(m.n, "craque", m.n.global_position, 0.6, 5.0)


func changer(f: Callable, allure := 3.0, un_par_un := 0.0) -> void:
	forme = f
	vite = allure
	etale = un_par_un
	t = 0.0
	for m in l:
		if m.etat == "loin":
			m.t = 0.0


## Tout de suite en place (entrée dans l'arène)
func poser() -> void:
	for m in l:
		var f: Array = forme.call(m, t)
		m.pos = f[0]
		m.lacet = f[1]
		m.la = f[2]
		m.etat = "la" if m.la else "loin"
		m.chute = 0.0
		_placer(m, Vector3.ZERO)


func _gardien() -> Morceau:
	for m in l:
		if dedans(m, garde):
			return m
	return null


func _placer(m: Morceau, dec: Vector3) -> void:
	var loin := m.etat == "loin"
	m.n.visible = not loin
	m.forme_col.set_deferred("disabled", not m.solide())
	m.n.collision_layer = 1 if m.solide() else 0      # ses murs aussi : absent, il ne doit rien arrêter
	m.n.transform = Transform3D(Basis(Vector3.UP, m.lacet), m.pos + dec + Vector3.DOWN * m.chute)


func _physics_process(dt: float) -> void:
	if not forme.is_valid():
		return
	t += dt
	var tenu: Morceau = _gardien() if garde.is_finite() else null
	for m in l:
		if m == tenu:
			m.etat = "la"
			m.la = true
			m.chute = 0.0
			m.pos.y = move_toward(m.pos.y, 0.0, dt * 2.0)
			m.lueurs[0].visible = false
			_placer(m, Vector3.ZERO)
			continue
		var f: Array = forme.call(m, t)
		var la: bool = f[2]
		var parti := t - m.i * etale          # son tour n'est pas venu : il ne bouge pas encore
		if parti < 0.0 and m.etat != "chute":
			la = m.la
		var k := (1.0 - exp(-dt * vite)) * (clampf(parti / 1.5, 0.0, 1.0) if etale > 0.0 else 1.0)
		var dec := Vector3.ZERO
		match m.etat:
			"la":
				m.pos = m.pos.lerp(f[0], k)
				m.lacet = lerp_angle(m.lacet, f[1], k)
				m.chute = lerpf(m.chute, 0.0, 1.0 - exp(-dt * 4.0))
				if absf(m.chute) < 0.01:
					m.chute = 0.0
				if not la:
					m.etat = "tremble"
					m.t = 0.9
					m.retour = 0.0
					m.lueurs[0].visible = true
				if agite > 0.0:
					dec = Vector3(sin(t * 31.0 + m.i), sin(t * 27.0 + m.i * 2.0) * 0.6, cos(t * 29.0 + m.i * 3.0)) * 0.05 * agite
			"tremble":
				m.pos = m.pos.lerp(f[0], k) if la else m.pos
				m.t -= dt
				dec = Vector3(sin(t * 60.0 + m.i), 0, cos(t * 53.0 + m.i)) * 0.07
				m.lueurs[0].visible = fmod(m.t, 0.24) < 0.16
				if m.t <= 0.0:
					m.etat = "chute"
					m.vit = 0.0
					m.lueurs[0].visible = false
			"chute":
				m.vit += 26.0 * dt
				m.chute += m.vit * dt
				if m.chute > 80.0:
					m.etat = "loin"
					m.t = m.retour
			"loin":
				m.t -= dt
				if la and m.t <= 0.0:
					# il remonte de la brume
					m.etat = "la"
					m.pos = f[0]
					m.lacet = f[1]
					m.chute = arrive
					Bruits.jouer(self, "roule", m.n.global_position, 0.7, -4.0)
		m.la = la
		_placer(m, dec)
