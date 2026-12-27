class_name Ruines
## Morceaux de sanctuaire flottant, taillés à facettes : dalles pavées et cassées sur un rocher, murs de blocs à
## nervures, colonnes, éboulis. Le dessus d'une dalle et les faces d'un mur restent plats : ils suivent leur collision.
## Chaque sorte de pierre est une matière du maillage, pour que le rendu dessin animé s'applique (Toon).

const MARBRE := Color(0.87, 0.83, 0.74)
const MARBRE_2 := Color(0.74, 0.68, 0.62)
const NUIT := Color(0.24, 0.25, 0.42)
const NUIT_2 := Color(0.17, 0.17, 0.31)
const ROCHE := Color(0.46, 0.38, 0.46)
const OR := Color(0.93, 0.66, 0.16)

static var _mats := {}
static var pave := 1.9                    # côté d'un pavé
static var pixels := 0.0                  # taille des pixels de la pierre, tant qu'on bâtit le palais du ciel


static func mat(c: Color, lueur := 0.0) -> StandardMaterial3D:
	var cle := [c, lueur]
	if not _mats.has(cle):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.set_meta("contraste", 0.38)
		if lueur > 0.0:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = lueur
		_mats[cle] = m
	return _mats[cle]


## Un tas de morceaux rangés par matière, rendu en un seul maillage
class Tas:
	var st := {}

	func outil(m: Material) -> SurfaceTool:
		if not st.has(m):
			var s := SurfaceTool.new()
			s.begin(Mesh.PRIMITIVE_TRIANGLES)
			s.set_smooth_group(-1)                   # à facettes
			st[m] = s
		return st[m]

	## triangle tourné vers l'extérieur de « dedans »
	func tri(m: Material, a: Vector3, b: Vector3, c: Vector3, dedans: Vector3) -> void:
		var n := (b - a).cross(c - a)
		if n.length_squared() < 1e-10:
			return
		var s := outil(m)
		for p: Vector3 in ([a, c, b] if n.dot((a + b + c) / 3.0 - dedans) > 0.0 else [a, b, c]):
			s.add_vertex(p)

	## prisme entre deux contours de même longueur
	func prisme(m: Material, bas: PackedVector3Array, haut: PackedVector3Array, dessus: Material = null) -> void:
		var n := bas.size()
		var cb := Vector3.ZERO
		var ch := Vector3.ZERO
		for i in n:
			cb += bas[i] / n
			ch += haut[i] / n
		var ici := (cb + ch) * 0.5
		for i in n:
			var j := (i + 1) % n
			tri(m, bas[i], bas[j], haut[j], ici)
			tri(m, bas[i], haut[j], haut[i], ici)
			tri(m, bas[i], bas[j], cb, ici)
			tri(dessus if dessus else m, haut[i], haut[j], ch, ici)

	## bloc aux arêtes du haut rabattues
	func bloc(m: Material, c: Vector3, s: Vector3, base := Basis.IDENTITY, k := 0.94) -> void:
		var bas := PackedVector3Array()
		var haut := PackedVector3Array()
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			bas.append(c + base * Vector3(q.x * s.x * 0.5, -s.y * 0.5, q.y * s.z * 0.5))
			haut.append(c + base * Vector3(q.x * s.x * 0.5 * k, s.y * 0.5, q.y * s.z * 0.5 * k))
		prisme(m, bas, haut)

	func tour(m: Material, c: Vector3, r1: float, r2: float, h: float, n := 8, base := Basis.IDENTITY) -> void:
		var bas := PackedVector3Array()
		var haut := PackedVector3Array()
		for i in n:
			var a := TAU * i / n
			bas.append(c + base * Vector3(cos(a) * r1, 0, sin(a) * r1))
			haut.append(c + base * Vector3(cos(a) * r2, h, sin(a) * r2))
		prisme(m, bas, haut)

	func rendre() -> MeshInstance3D:
		var am := ArrayMesh.new()
		for m: Material in st:
			var s: SurfaceTool = st[m]
			s.generate_normals()
			s.commit(am)
			am.surface_set_material(am.get_surface_count() - 1, m)
		var mi := MeshInstance3D.new()
		mi.mesh = am
		return mi


static func _corps(parent: Node3D, p: Vector3, s: Vector3, rot: Vector3, tas: Tas) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.position = p
	sb.rotation = rot
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = s
	cs.shape = sh
	sb.add_child(cs)
	sb.add_child(tas.rendre())
	Toon.appliquer(sb, 0.02, false, true, pixels)
	parent.add_child(sb)
	return sb


## Dalle pavée : bord de blocs, liseré d'or usé, et dessous un rocher qui s'effile. rocher = false : une simple poutre
static func dalle(parent: Node3D, p: Vector3, s: Vector3, sombre := false, rot := Vector3.ZERO, rocher := true) -> StaticBody3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([p, s])
	var clair := mat(NUIT if sombre else MARBRE)
	var fonce := mat(NUIT_2 if sombre else MARBRE_2)
	var or_ := mat(OR)
	var t := Tas.new()
	var h := s.y * 0.5
	# le lit de pierre, à peine plus bas que les pavés : les joints
	t.bloc(fonce, Vector3(0, -0.05, 0), Vector3(s.x * 0.985, s.y - 0.1, s.z * 0.985), Basis.IDENTITY, 1.0)
	var nx := maxi(roundi(s.x / pave), 2)
	var nz := maxi(roundi(s.z / pave), 2)
	var px := s.x / nx
	var pz := s.z / nz
	for i in nx:
		for j in nz:
			var c := Vector3((i + 0.5) * px - s.x * 0.5, h - 0.11, (j + 0.5) * pz - s.z * 0.5)
			var coin := (i == 0 or i == nx - 1) and (j == 0 or j == nz - 1)
			var bord := i == 0 or i == nx - 1 or j == 0 or j == nz - 1
			var m := clair if rng.randf() > 0.24 else fonce
			if bord and not coin and (i + j) % 3 == 0:
				m = or_
			if coin and rng.randf() < 0.6:               # un coin cassé : un pavé plus petit, descellé
				t.bloc(clair, c + Vector3(0, -0.06, 0), Vector3(px * 0.6, 0.2, pz * 0.6), Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)))
				continue
			t.bloc(m, c, Vector3(px - 0.09, 0.22, pz - 0.09))
	# pierres qui débordent du bord
	for k in int((s.x + s.z) * 0.7):
		var cote := k % 4
		var u := rng.randf_range(-0.46, 0.46)
		var q := Vector3(u * s.x, 0, s.z * 0.5) if cote == 0 else (Vector3(u * s.x, 0, -s.z * 0.5) if cote == 1 else (Vector3(s.x * 0.5, 0, u * s.z) if cote == 2 else Vector3(-s.x * 0.5, 0, u * s.z)))
		q.y = rng.randf_range(-h * 0.7, h * 0.1)
		t.bloc(clair if rng.randf() < 0.6 else fonce, q, Vector3(rng.randf_range(0.5, 1.1), s.y * rng.randf_range(0.4, 0.65), rng.randf_range(0.5, 1.1)), Basis(Vector3.UP, rng.randf_range(-0.25, 0.25)), 0.86)
	if rocher:
		_rocher(t, rng, Vector3(0, -h + 0.05, 0), s)
	return _corps(parent, p, s, rot, t)


## Le rocher sous une dalle : trois étages irréguliers, puis des pointes
static func _rocher(t: Tas, rng: RandomNumberGenerator, haut: Vector3, s: Vector3) -> void:
	var m := mat(ROCHE)
	var n := 9
	var prof := minf(minf(s.x, s.z) * 0.62, 6.0)
	var avant := PackedVector3Array()
	for i in n:
		var a := TAU * i / n
		var u := Vector2(cos(a), sin(a))
		var k := 1.0 / maxf(maxf(absf(u.x), absf(u.y)), 0.75)
		avant.append(haut + Vector3(u.x * s.x * 0.49 * k, 0, u.y * s.z * 0.49 * k).clamp(Vector3(-s.x, 0, -s.z) * 0.495, Vector3(s.x, 0, s.z) * 0.495))
	for e in 3:
		var f: float = [0.8, 0.5, 0.16][e]
		var y: float = [0.3, 0.68, 1.0][e]
		var bas := PackedVector3Array()
		for i in n:
			var a := TAU * i / n + e * 0.12
			bas.append(haut + Vector3(cos(a) * s.x * 0.5 * f * rng.randf_range(0.82, 1.15), -prof * (y + rng.randf_range(-0.07, 0.07)), sin(a) * s.z * 0.5 * f * rng.randf_range(0.82, 1.15)))
		t.prisme(m, bas, avant)
		avant = bas
	for k in 4:
		var a := rng.randf() * TAU
		var c := haut + Vector3(cos(a) * s.x * 0.3, -prof * 0.28, sin(a) * s.z * 0.3)
		t.tour(m, c, 0.75, 0.04, prof * rng.randf_range(0.4, 0.65), 5, Basis(Vector3.RIGHT, PI))


## Mur de blocs à nervures ; ses deux grandes faces restent là où la collision les met
static func mur(parent: Node3D, p: Vector3, s: Vector3, sombre := false) -> StaticBody3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([p, s])
	var clair := mat(NUIT if sombre else MARBRE)
	var fonce := mat(NUIT_2 if sombre else MARBRE_2)
	var or_ := mat(OR)
	var t := Tas.new()
	t.bloc(fonce, Vector3.ZERO, Vector3(s.x - 0.16, s.y - 0.1, s.z - 0.1), Basis.IDENTITY, 1.0)
	var ny := maxi(roundi(s.y / 1.25), 2)
	var py := s.y / ny
	for j in ny:
		var nz := maxi(roundi(s.z / 2.1), 2)
		var pz := s.z / nz
		var dec := pz * 0.5 if j % 2 else 0.0
		for i in nz + (1 if j % 2 else 0):
			var z0 := maxf(i * pz - dec, 0.0)
			var z1 := minf((i + 1) * pz - dec, s.z)
			if j == ny - 1 and rng.randf() < 0.4:        # le sommet est ébréché
				continue
			t.bloc(clair if rng.randf() > 0.2 else fonce, Vector3(0, (j + 0.5) * py - s.y * 0.5, (z0 + z1) * 0.5 - s.z * 0.5), Vector3(s.x, py - 0.07, z1 - z0 - 0.07), Basis.IDENTITY, 0.985)
	# pilastres aux deux bouts, à base et chapiteau dorés
	for b in [-1.0, 1.0]:
		var z: float = b * (s.z * 0.5 + 0.1)
		t.tour(clair, Vector3(0, -s.y * 0.5, z), s.x * 0.72, s.x * 0.62, s.y + 0.5, 8)
		for y in [-s.y * 0.5, s.y * 0.5 + 0.2]:
			t.tour(or_, Vector3(0, y, z), s.x * 0.88, s.x * 0.8, 0.32, 8)
	# un soleil gravé au milieu de chaque face : il montre où rebondir
	for b in [-1.0, 1.0]:
		var base := Basis(Vector3(0, 0, 1), -b * PI * 0.5)
		var c := Vector3(b * (s.x * 0.5 - 0.03), s.y * 0.04, 0)
		t.tour(or_, c, 0.85, 0.78, 0.07, 12, base)
		for k in 8:
			var a := TAU * k / 8
			t.bloc(or_, c + Vector3(b * 0.02, sin(a) * 1.35, cos(a) * 1.35), Vector3(0.08, 0.2, 0.75), Basis(Vector3.RIGHT, -a), 0.7)
	# le pied du mur s'enfonce dans son propre rocher
	_rocher(t, rng, Vector3(0, -s.y * 0.5 + 0.05, 0), Vector3(s.x * 2.0, 1.0, s.z))
	return _corps(parent, p, s, Vector3.ZERO, t)


## Colonne cannelée ; cassée, elle finit en biseau et son tambour gît à côté. Solide.
static func colonne(parent: Node3D, p: Vector3, h: float, r := 0.55, cassee := false, sombre := false) -> void:
	var t := Tas.new()
	var clair := mat(NUIT if sombre else MARBRE)
	var or_ := mat(OR)
	t.bloc(mat(MARBRE_2), Vector3(0, 0.15, 0), Vector3(r * 2.9, 0.3, r * 2.9))
	t.tour(or_, Vector3(0, 0.3, 0), r * 1.25, r * 1.08, 0.2, 10)
	var etages := maxi(roundi(h / 1.5), 2)
	for k in etages:
		var y := 0.5 + (h - 0.5) * k / etages
		var pas := (h - 0.5) / etages
		var rr := r * (1.0 - 0.14 * float(k) / etages)
		if cassee and k == etages - 1:
			var bas := PackedVector3Array()
			var haut := PackedVector3Array()
			for i in 10:
				var a := TAU * i / 10
				bas.append(Vector3(cos(a) * rr, y, sin(a) * rr))
				haut.append(Vector3(cos(a) * rr * 0.96, y + pas * (0.45 + 0.4 * cos(a + 0.6) + 0.1 * (i % 2)), sin(a) * rr * 0.96))
			t.prisme(clair, bas, haut)
		else:
			t.tour(clair, Vector3(0, y, 0), rr, rr * 0.985, pas - 0.05, 10)
	if cassee:
		t.tour(clair, Vector3(r * 1.9, r * 0.8, r * 1.2), r * 0.85, r * 0.8, 1.1, 10, Basis(Vector3.RIGHT, PI * 0.5).rotated(Vector3.UP, 0.7))
	else:
		t.tour(or_, Vector3(0, h, 0), r * 0.95, r * 1.35, 0.35, 10)
		t.bloc(mat(MARBRE_2), Vector3(0, h + 0.5, 0), Vector3(r * 3.0, 0.32, r * 3.0), Basis.IDENTITY, 1.04)
	var sb := _corps(parent, p, Vector3(r * 1.9, h, r * 1.9), Vector3.ZERO, t)
	(sb.get_child(0) as CollisionShape3D).position.y = h * 0.5


## Pierres qui flottent autour du parcours : jamais à moins de « creux » mètres de l'axe
static func eboulis(parent: Node3D, z0: float, z1: float, nombre: int, creux := 13.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([z0, z1, nombre])
	var t := Tas.new()
	for k in nombre:
		var c := Vector3((1.0 if k % 2 else -1.0) * rng.randf_range(creux, creux + 16.0), rng.randf_range(-9.0, 13.0), rng.randf_range(z0, z1))
		var g := rng.randf_range(0.6, 2.2)
		var b := Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5)))
		if k % 4 == 0:
			t.tour(mat(MARBRE), c, g * 0.5, g * 0.47, g * 2.4, 10, b)
		elif k % 4 == 1:
			t.bloc(mat(MARBRE_2), c, Vector3(g * 1.7, g * 0.5, g * 1.2), b, 0.9)
		else:
			t.tour(mat(ROCHE), c, g * 0.9, g * 0.55, g * 0.6, 7, b)
			t.tour(mat(ROCHE), c, g * 0.9, 0.05, g * 1.5, 7, b * Basis(Vector3.RIGHT, PI))
	var mi := t.rendre()
	var n := Node3D.new()
	n.add_child(mi)
	Toon.appliquer(n, 0.02, false, true, pixels)
	parent.add_child(n)
