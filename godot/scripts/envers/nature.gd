class_name Nature
extends Node3D
## La nature entre les quartiers : le terrain (par carrés de 100 m, visibles et solides), les routes qui le traversent, et tout ce
## qui y pousse ou y rouille, biome par biome. Les clairières (Cite.places) restent dégagées : les robots y tournent.

const MORCEAU := 20                      # mailles par carré de terrain
const COTE := MORCEAU * Plan.PAS
const DEMI_ROUTE := 4.4
## par biome : [modèle, part des cases, taille min, taille max, pente permise, solide]
## les cases font 8 m ; un tirage par case, dans l'ordre
const SEMIS := {
	7: [["champi_d", 0.012, 0.8, 1.25, 0.9, true], ["champi_a", 0.03, 0.7, 1.3, 0.88, true], ["champi_b", 0.055, 0.7, 1.4, 0.85, true], ["champi_c", 0.16, 0.8, 2.2, 0.8, false], ["arbre_a", 0.07, 0.9, 1.5, 0.88, true], ["arbre_mort", 0.03, 1.0, 1.5, 0.86, true],
		["herbe_b", 0.2, 0.9, 1.7, 0.8, false], ["@fougere_a", 0.1, 1.0, 1.9, 0.8, false], ["@fougere_c", 0.07, 1.0, 1.9, 0.8, false], ["roche_b", 0.03, 0.6, 1.3, 0.0, true], ["roche_c", 0.04, 0.6, 1.6, 0.0, false], ["borne_data", 0.003, 0.9, 1.2, 0.93, true]],
	8: [["arbre_c", 0.17, 0.8, 1.4, 0.86, true], ["bambou", 0.05, 0.8, 1.2, 0.84, true], ["herbe_a", 0.36, 1.0, 1.9, 0.82, false], ["lanterne_p", 0.022, 0.9, 1.2, 0.93, true], ["@buisson_a", 0.07, 0.8, 1.5, 0.85, false], ["roche_b", 0.03, 0.5, 1.2, 0.0, true], ["roche_c", 0.04, 0.6, 1.5, 0.0, false]],
	9: [["ferraille_a", 0.04, 0.7, 1.35, 0.86, true], ["ferraille_b", 0.1, 0.7, 1.4, 0.8, true], ["epave", 0.07, 1.0, 1.1, 0.88, true], ["bras_mort", 0.008, 0.7, 1.4, 0.88, true], ["tuyau_g", 0.022, 0.8, 1.2, 0.93, true], ["pylone", 0.007, 0.9, 1.1, 0.93, true], ["arbre_mort", 0.05, 0.8, 1.3, 0.86, true],
		["conteneur", 0.03, 1.0, 1.0, 0.94, true], ["pneus", 0.05, 1.0, 1.3, 0.9, true], ["gravats", 0.07, 1.0, 1.7, 0.85, false], ["fut", 0.03, 1.0, 1.2, 0.92, true], ["roche_c", 0.05, 0.6, 1.5, 0.0, false], ["borne_data", 0.004, 0.9, 1.2, 0.93, true]],
	10: [["fleche_a", 0.02, 0.6, 1.25, 0.82, true], ["fleche_b", 0.035, 0.6, 1.3, 0.8, true], ["roche_d", 0.016, 0.6, 1.1, 0.0, true], ["roche_a", 0.05, 0.5, 1.2, 0.0, true], ["roche_b", 0.09, 0.5, 1.4, 0.0, true], ["roche_c", 0.16, 0.6, 1.8, 0.0, false], ["arbre_mort", 0.018, 0.8, 1.2, 0.86, true], ["herbe_a", 0.06, 0.8, 1.3, 0.85, false], ["tuyau_g", 0.004, 0.9, 1.2, 0.94, true], ["antenne", 0.002, 0.9, 1.1, 0.95, true]],
	11: [["glace_a", 0.035, 0.6, 1.5, 0.8, true], ["glace_b", 0.08, 0.6, 1.6, 0.7, true], ["sapin", 0.09, 0.8, 1.5, 0.84, true], ["roche_a", 0.03, 0.5, 1.2, 0.0, true], ["roche_b", 0.05, 0.6, 1.4, 0.0, true], ["roche_c", 0.06, 0.6, 1.5, 0.0, false], ["antenne", 0.004, 0.9, 1.2, 0.95, true], ["pylone", 0.004, 0.9, 1.1, 0.94, true], ["module", 0.003, 1.0, 1.0, 0.965, true]],
	12: [["cristal_a", 0.03, 0.6, 1.5, 0.8, true], ["cristal_b", 0.075, 0.6, 1.5, 0.7, true], ["cristal_c", 0.17, 0.8, 2.0, 0.6, false], ["roche_a", 0.03, 0.5, 1.2, 0.0, true], ["roche_b", 0.07, 0.5, 1.4, 0.0, true], ["roche_c", 0.1, 0.6, 1.6, 0.0, false], ["fleche_b", 0.01, 0.6, 1.1, 0.82, true], ["borne_data", 0.006, 0.9, 1.3, 0.93, true]],
}
const HAUTS := ["champi_a", "champi_b", "champi_d", "arbre_a", "arbre_c", "arbre_mort", "sapin", "bambou", "fleche_a", "fleche_b", "roche_d", "roche_a", "pylone", "antenne", "module", "cristal_a", "glace_a", "ferraille_a", "bras_mort", "borne_data", "tuyau_g", "arche", "torii"]
## portée à laquelle on les voit
const VUS := {"champi_a": 480.0, "champi_b": 330.0, "champi_c": 110.0, "champi_d": 560.0, "arbre_a": 330.0, "arbre_c": 330.0, "arbre_mort": 260.0, "sapin": 330.0, "bambou": 240.0, "fleche_a": 900.0, "fleche_b": 650.0, "roche_d": 700.0, "roche_a": 480.0, "roche_b": 260.0, "roche_c": 120.0,
	"pylone": 900.0, "antenne": 600.0, "module": 500.0, "cristal_a": 600.0, "cristal_b": 330.0, "cristal_c": 120.0, "glace_a": 500.0, "glace_b": 260.0, "ferraille_a": 420.0, "ferraille_b": 220.0, "bras_mort": 420.0, "borne_data": 330.0, "tuyau_g": 320.0, "arche": 900.0, "torii": 420.0, "herbe_a": 75.0, "herbe_b": 95.0, "epave": 220.0, "conteneur": 260.0}
const PETITS_DURS := ["roche_c", "champi_c", "cristal_c", "gravats"]      # semés par trois ou quatre, mais on ne les traverse pas
const TEINTES := ["roche_a", "roche_b", "roche_c", "roche_d", "fleche_a", "fleche_b", "arche", "champi_a", "champi_b", "champi_c", "champi_d", "cristal_a", "cristal_b", "cristal_c", "glace_a", "glace_b"]
const LUEURS_BOIS := [Color(0.1, 1.0, 0.75), Color(0.12, 0.65, 1.0), Color(0.55, 0.3, 1.0), Color(0.3, 1.0, 0.45)]

var cite: Cite
var _cl := []                            # clairières : Vector2 et rayon
var _pris := {}                          # case de 16 m → clairières qui la touchent
var _circuit := {}                       # case de 16 m → altitudes et points des circuits
var _dalles := {}                        # carré → tableaux du maillage


func etapes() -> Array[Callable]:
	var l: Array[Callable] = [_clairieres, _calculer]
	for j in ceili((Plan.NZ - 1) / float(MORCEAU)):
		for i in (Plan.NX - 1) / MORCEAU:
			l.append(_poser_terrain.bind(Vector2i(i, j)))
			l.append(_semer.bind(Vector2i(i, j)))
	for r in Plan.ROUTES.size():
		l.append(_route.bind(r))
	l.append(_monuments)
	return l


# ================================================================ terrain

func _calculer() -> void:
	var nz := ceili((Plan.NZ - 1) / float(MORCEAU))
	var nx := (Plan.NX - 1) / MORCEAU
	var r := Plan._lignes(func(k: int) -> Array: return _maillage(k % nx, k / nx), nx * nz)
	for k in r.size():
		_dalles[Vector2i(k % nx, k / nx)] = r[k]


func _maillage(ci: int, cj: int) -> Array:
	var i0 := ci * MORCEAU
	var j0 := cj * MORCEAU
	var i1 := i0 + MORCEAU
	var j1 := mini(j0 + MORCEAU, Plan.NZ - 1)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u2 := PackedVector2Array()
	var ix := PackedInt32Array()
	var f := PackedVector3Array()
	var l := i1 - i0 + 1
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			var k := j * Plan.NX + i
			var x := Plan.COIN.x + i * Plan.PAS
			var z := Plan.COIN.y + j * Plan.PAS
			v.append(Vector3(x, Plan.alt[k], z))
			var g := Plan.alt[j * Plan.NX + maxi(i - 1, 0)] - Plan.alt[j * Plan.NX + mini(i + 1, Plan.NX - 1)]
			var h := Plan.alt[maxi(j - 1, 0) * Plan.NX + i] - Plan.alt[mini(j + 1, Plan.NZ - 1) * Plan.NX + i]
			n.append(Vector3(g, Plan.PAS * 2.0, h).normalized())
			c.append(Color(Plan.poids[0][k], Plan.poids[1][k], Plan.poids[2][k], Plan.poids[3][k]))
			u2.append(Vector2(Plan.poids[4][k], Plan.poids[5][k]))
	for j in j1 - j0:
		for i in i1 - i0:
			var a := j * l + i
			# au coeur d'un quartier, rien : la ville a son propre sol
			var k := (j0 + j) * Plan.NX + i0 + i
			if Plan.pres[k] > 0 and Plan.pres[k + 1] > 0 and Plan.pres[k + Plan.NX] > 0 and Plan.pres[k + Plan.NX + 1] > 0:
				var p := v[a]
				var q := int(Plan.pres[k]) - 1
				if Plan._ecart(q, Plan.local(q, p.x + 2.5, p.z + 2.5)) < -12.0:
					continue
			for t in [a, a + 1, a + l, a + 1, a + l + 1, a + l]:
				ix.append(t)
				f.append(v[t])
	if ix.is_empty():
		return []
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = v
	ar[Mesh.ARRAY_NORMAL] = n
	ar[Mesh.ARRAY_COLOR] = c
	ar[Mesh.ARRAY_TEX_UV2] = u2
	ar[Mesh.ARRAY_INDEX] = ix
	var tg := PackedFloat32Array()
	for q in n:
		var t := Vector3(1, 0, 0)
		t = (t - q * t.dot(q)).normalized()
		tg.append_array([t.x, t.y, t.z, -1.0])
	ar[Mesh.ARRAY_TANGENT] = tg
	return [ar, f]


func _poser_terrain(c: Vector2i) -> void:
	var d: Array = _dalles.get(c, [])
	_dalles.erase(c)
	if d.is_empty():
		return
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d[0])
	m.surface_set_material(0, Matieres.mat("terrain"))
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.add_to_group("cite_murs")
	mi.set_meta("large", m.get_aabb().size.length() * 0.5)
	add_child(mi)
	var b := StaticBody3D.new()
	b.set_meta("relief", true)
	add_child(b)
	var f := ConcavePolygonShape3D.new()
	f.set_faces(d[1])
	f.backface_collision = true
	var o := b.create_shape_owner(b)
	b.shape_owner_add_shape(o, f)


# ================================================================ clairières

func _clairieres() -> void:
	var g := RandomNumberGenerator.new()
	g.seed = 19
	for id in Plan.pistes:
		var p: Piste = Plan.pistes[id]
		for i in range(0, p.n, 2):
			for dx in [-14.0, 0.0, 14.0]:
				for dz in [-14.0, 0.0, 14.0]:
					var k := _k(p.pos[i].x + dx, p.pos[i].z + dz)
					if not _circuit.has(k):
						_circuit[k] = []
					_circuit[k].append(p.trace(i))
	var z := Plan.COIN.y + 130.0
	while z < 150.0:
		var x := -880.0
		while x < 880.0:
			var p := Vector2(x + g.randf_range(-22, 22), z + g.randf_range(-22, 22))
			x += 62.0
			var k := Plan._case(p.x, p.y)
			if k < 0 or Plan.pres[k] > 0 or Plan.lieu[k] < 7 or Plan.rd[k] < 16.0 or p.y < Plan.bord(p.x) + 25.0 or Plan.normale(p.x, p.y).y < 0.945:
				continue
			var h0 := Plan.terrain(p.x, p.y)
			var ec := 0.0
			for a in 6:
				ec = maxf(ec, absf(Plan.terrain(p.x + cos(a * TAU / 6) * 9.0, p.y + sin(a * TAU / 6) * 9.0) - h0))
			if ec > 3.2:
				continue
			_degager(p, 9.5)
			cite.places.append([Vector3(p.x, h0, p.y), 8.0])
		z += 62.0
	# le long des routes aussi
	for r in Plan.routes:
		for i in range(14, r.size() - 14, 30):
			cite.places.append([r[i], 5.0])


func _degager(p: Vector2, r: float) -> void:
	for dx in [-r, 0.0, r]:
		for dz in [-r, 0.0, r]:
			var k := _k(p.x + dx, p.y + dz)
			if not _pris.has(k):
				_pris[k] = []
			_pris[k].append([p, r])


static func _k(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x / 16.0), floori(z / 16.0))


func _libre(x: float, z: float, r: float) -> bool:
	for q in _pris.get(_k(x, z), []):
		if (q[0] as Vector2).distance_to(Vector2(x, z)) < float(q[1]) + r:
			return false
	return true


## Hauteur libre au-dessus d'un point : un circuit de skate passe peut-être là
func plafond(x: float, z: float) -> float:
	var h := INF
	for q in _circuit.get(_k(x, z), []):
		if Vector2(q.x - x, q.z - z).length() < 15.0:
			h = minf(h, q.y - 3.0)
	return h


# ================================================================ semis

func _semer(c: Vector2i) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = hash(c) + 3
	var lots := {}
	var x0 := Plan.COIN.x + c.x * COTE
	var z0 := Plan.COIN.y + c.y * COTE
	var pas := 8.0
	var n := int(COTE / pas)
	var corps: StaticBody3D
	var lampes := 0
	for j in n + 1:
		for i in n + 1:
			var x := x0 + (i + g.randf()) * pas
			var z := z0 + (j + g.randf()) * pas
			var t := g.randf()
			var e := g.randf()
			var rot := g.randf() * TAU
			var q0 := g.randf()
			if x >= x0 + COTE or z >= z0 + COTE or absf(x) > 965.0:
				continue
			var k := Plan._case(x, z)
			if k < 0 or Plan.pres[k] > 0 or Plan.lieu[k] < 7 or z < Plan.bord(x) + 5.0:
				continue
			# à la lisière de deux biomes, les deux se mêlent
			var b := int(Plan.lieu[k])
			var w := g.randf()
			for u in 6:
				w -= Plan.poids[u][k]
				if w <= 0.0:
					b = 7 + u
					break
			# bosquets et vides : le bruit serre ou écarte
			var dens := 0.45 + 1.3 * smoothstep(-0.25, 0.35, Plan._b2.get_noise_2d(x * 0.6 + 300.0, z * 0.6))
			for s in SEMIS[b]:
				t -= float(s[1]) * dens
				if t > 0.0:
					continue
				var nom: String = s[0]
				var haut := nom in HAUTS
				var nn := Plan.normale(x, z)
				var ech := lerpf(s[2], s[3], e * e)
				var large := ech * (6.0 if haut else 2.0)
				if nn.y < float(s[4]) or Plan.rd[k] < (6.5 + large * 0.7 if haut else 6.5) or haut and not _libre(x, z, large * 0.35) or not haut and s[5] and not _libre(x, z, 0.0):
					break
				var y := Plan.terrain(x, z)
				var h := plafond(x, z)
				if h < INF and (haut or h < y + 4.0):
					break
				if haut and Plan._dedans(k + 1) or haut and x < -120.0 and x > -420.0 and z < -1440.0:
					break
				# les petits suivent la pente, les grands restent droits
				var up := Vector3.UP if haut and not nom.begins_with("roche") else Vector3.UP.lerp(nn, 0.85).normalized()
				var bz := Vector3(sin(rot), 0, cos(rot))
				var bx := up.cross(bz).normalized()
				var tr := Transform3D(Basis(bx, up, bx.cross(up)).scaled_local(Vector3.ONE * ech), Vector3(x, y - (1.0 - nn.y) * large * 1.2 - 0.04, z))
				if not lots.has(nom):
					lots[nom] = []
				lots[nom].append([tr, _teinte(nom, b, q0)])
				if not s[5]:
					# les petites choses viennent par trois ou quatre
					for u in 3:
						var xx := x + g.randf_range(-3.6, 3.6)
						var zz := z + g.randf_range(-3.6, 3.6)
						if absf(Plan.normale(xx, zz).y - nn.y) < 0.12 and Plan.rd[maxi(Plan._case(xx, zz), 0)] > 7.0 and Plan.pres[maxi(Plan._case(xx, zz), 0)] == 0:
							var tp := Transform3D(tr.basis.rotated(up, g.randf() * TAU).scaled_local(Vector3.ONE * g.randf_range(0.5, 1.05)), Vector3(xx, Plan.terrain(xx, zz) - 0.05, zz))
							lots[nom].append([tp, _teinte(nom, b, g.randf())])
							if nom in PETITS_DURS:
								if corps == null:
									corps = StaticBody3D.new()
									add_child(corps)
								_solide(corps, nom, tp)
				if (s[5] or nom in PETITS_DURS) and not nom.begins_with("@"):
					if corps == null:
						corps = StaticBody3D.new()
						add_child(corps)
					_solide(corps, nom, tr)
				if lampes < 3 and nom in ["champi_a", "champi_d", "cristal_a", "lanterne_p", "module", "ferraille_a"]:
					lampes += 1
					match nom:
						"champi_a", "champi_d":
							cite.lampe(tr * Vector3(3.0, 11.0 if nom == "champi_a" else 17.0, 0), lots[nom][-1][1], 24.0 * ech, 5.0)
						"cristal_a":
							cite.lampe(tr * Vector3(0, 4.0, 4.5), Color(0.6, 0.3, 1.0), 20.0, 4.0)
						"lanterne_p":
							cite.lampe(tr * Vector3(0, 1.9, 0.8), Color(1.0, 0.55, 0.22), 9.0, 1.6)
						"module":
							cite.lampe(tr * Vector3(0, 3.5, 5.0), Color(1.0, 0.75, 0.45), 15.0, 3.0)
						"ferraille_a":
							cite.lampe(tr * Vector3(0, 6.0, 5.0), Color(1.0, 0.5, 0.2), 16.0, 1.6)
				break
	for nom in lots:
		_planter(nom, lots[nom])


static func _teinte(nom: String, b: int, q: float) -> Color:
	if nom.begins_with("champi"):
		return LUEURS_BOIS[int(q * 3.99)]
	if nom.begins_with("cristal"):
		return Color(1, 1, 1).lerp([Color(0.55, 0.8, 1.6), Color(1.5, 0.7, 1.2)][int(q * 1.99)], 0.6)
	if nom.begins_with("glace"):
		return Color(1, 1, 1).lerp(Color(0.7, 1.1, 1.1), q)
	var c: Color = {7: Color(0.75, 0.95, 0.9), 8: Color(1.1, 1.0, 1.05), 9: Color(1.3, 1.05, 0.85), 10: Color(3.0, 1.25, 0.72, 0.0), 11: Color(1.1, 1.35, 1.7), 12: Color(1.0, 0.85, 1.5)}[b]
	return Color(c.r * (0.8 + q * 0.4), c.g * (0.8 + q * 0.4), c.b * (0.8 + q * 0.4), c.a)


func _solide(corps: StaticBody3D, nom: String, t: Transform3D) -> void:
	var f: Shape3D = _forme(nom, t.basis.get_scale().x)
	if f == null:
		return
	var o := corps.create_shape_owner(corps)
	corps.shape_owner_add_shape(o, f)
	corps.shape_owner_set_transform(o, t.orthonormalized())


static var _tailles := {}


## Formes agrandies par vingtièmes : la physique n'aime pas les formes mises à l'échelle
static func _forme(nom: String, e: float) -> Shape3D:
	var k := [nom, roundi(e * 20.0)]
	if not _tailles.has(k):
		var f: ConcavePolygonShape3D = Matieres.modele(nom)[1]
		if f and k[1] != 20:
			var v := f.get_faces()
			for i in v.size():
				v[i] *= k[1] * 0.05
			f = ConcavePolygonShape3D.new()
			f.set_faces(v)
			f.backface_collision = true
		_tailles[k] = f
	return _tailles[k]


func _planter(nom: String, l: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = nom in TEINTES
	mm.mesh = Secteur._prop(nom.substr(1)) if nom.begins_with("@") else Matieres.modele(nom)[0]
	mm.instance_count = l.size()
	for i in l.size():
		mm.set_instance_transform(i, l[i][0])
		if mm.use_colors:
			mm.set_instance_color(i, l[i][1])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	var fin: float = VUS.get(nom, 130.0) + 55.0
	n.visibility_range_end = fin
	n.set_meta("fin", fin)
	n.add_to_group("cite_details")
	if fin < 190.0:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


## Un modèle seul, posé à la main
func planter(nom: String, x: float, z: float, rot := 0.0, ech := 1.0, enfonce := 0.0) -> Transform3D:
	var t := Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * ech), Vector3(x, Plan.sol(x, z) - enfonce, z))
	var b := StaticBody3D.new()
	add_child(b)
	_solide(b, nom, t)
	_planter(nom, [[t, _teinte(nom, clampi(Cite.zone(x, z), 7, 12), 0.5)]])
	return t


# ================================================================ routes

## Une route : chaussée, bas-côtés, glissières là où le terrain tombe, lampadaires un coup à gauche, un coup à droite
func _route(num: int) -> void:
	var r: PackedVector3Array = Plan.routes[num]
	var n := Secteur.Nappe.new()
	var cotes := PackedVector3Array()
	for i in r.size():
		var d := r[mini(i + 1, r.size() - 1)] - r[maxi(i - 1, 0)]
		cotes.append(Vector3(-d.z, 0, d.x).normalized())
	var w := DEMI_ROUTE
	var tot := (r.size() - 1) * 4.0
	for i in r.size() - 1:
		var a := r[i]
		var b := r[i + 1]
		var u := cotes[i]
		var v := cotes[i + 1]
		var s := i * 4.0
		var k0 := maxf(minf(s, tot - s), 0.0) + 8.0
		var k1 := maxf(minf(s + 4.0, tot - s - 4.0), 0.0) + 8.0
		n.quad(0, [a - u * w, b - v * w, b + v * w, a + u * w], [Vector2(-w, s), Vector2(-w, s + 4.0), Vector2(w, s + 4.0), Vector2(w, s)], [Vector2(w, k0), Vector2(w, k1), Vector2(w, k1), Vector2(w, k0)])
		for c: float in [-1.0, 1.0]:
			var p := [a + u * c * w, b + v * c * w, b + v * c * (w + 1.5) - Vector3(0, 0.95, 0), a + u * c * (w + 1.5) - Vector3(0, 0.95, 0)]
			if c < 0.0:
				p.reverse()
			n.quad(2, p, [Vector2(s, 0), Vector2(s + 4.0, 0), Vector2(s + 4.0, 1.8), Vector2(s, 1.8)] if c > 0.0 else [Vector2(s, 1.8), Vector2(s + 4.0, 1.8), Vector2(s + 4.0, 0), Vector2(s, 0)])
	var m := ArrayMesh.new()
	for k in [0, 2]:
		n.s[k].generate_normals()
		n.s[k].generate_tangents()
		n.s[k].commit(m)
		m.surface_set_material(m.get_surface_count() - 1, Secteur.matiere_rue() if k == 0 else Matieres.mat("beton_banche"))
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var corps := StaticBody3D.new()
	add_child(corps)
	var f := ConcavePolygonShape3D.new()
	f.set_faces(n.f)
	f.backface_collision = true
	corps.shape_owner_add_shape(corps.create_shape_owner(corps), f)
	# lampadaires
	var poses := {"lampadaire": [], "garde": [], "torii": [], "muret": []}
	for i in range(6, r.size() - 5, 11):
		var c := 1.0 if (i / 11) % 2 else -1.0
		var u := cotes[i]
		var p := r[i] + u * c * (w + 0.7) - Vector3(0, 0.25, 0)
		if plafond(p.x, p.z) < p.y + 9.0:
			continue
		var t := Transform3D(Basis(Vector3.UP, atan2(-u.x * c, -u.z * c)), p)
		poses.lampadaire.append([t, Color.WHITE])
		_solide(corps, "lampadaire", t)
		cite.lampe(p - u * c * 2.5 + Vector3(0, 6.9, 0), Plan.LIEUX[Cite.zone(p.x, p.z)][4], 23.0, 60.0)
	# glissières
	for c: float in [-1.0, 1.0]:
		var debut := -1
		for i in r.size():
			var u := cotes[i]
			var p := r[i] + u * c * (w + 6.5)
			var vide := i < r.size() - 1 and i > 1 and Plan.terrain(p.x, p.z) < r[i].y - 2.2
			if vide:
				var a := r[i] + u * c * (w + 0.35)
				var b := r[i + 1] + cotes[i + 1] * c * (w + 0.35)
				var d := (b - a).normalized()
				var x := d.cross(Vector3.UP).normalized()
				var t := Transform3D(Basis(d, x.cross(d), x).orthonormalized(), (a + b) * 0.5 - Vector3(0, 0.12, 0))
				poses.garde.append([t, Color.WHITE])
				_solide(corps, "garde", t)
				if debut < 0:
					debut = i
			elif debut >= 0:
				for k in range(debut, i, 4):
					var e := mini(k + 4, i)
					cite.rails.append([r[k] + cotes[k] * c * (w + 0.35) + Vector3(0, 0.94, 0), r[e] + cotes[e] * c * (w + 0.35) + Vector3(0, 0.94, 0)])
				debut = -1
	# allées de portes rouges dans les collines
	for i in range(16, r.size() - 12, 9):
		if Cite.zone(r[i].x, r[i].z) == Plan.CERISIERS and num in [0, 13] and (i / 9) % 7 < 4 and plafond(r[i].x, r[i].z) == INF:
			var d := r[i + 1] - r[i - 1]
			var t := Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), r[i] - Vector3(0, 0.3, 0))
			poses.torii.append([t, Color.WHITE])
			_solide(corps, "torii", t)
	for k in poses:
		if not poses[k].is_empty():
			_planter(k, poses[k])


# ================================================================ lieux marquants

## Dans chaque biome, de quoi se repérer de loin
func _monuments() -> void:
	# bois luisant : un cercle de très grands champignons
	var o := _plat(Vector2(700, -640), 90.0)
	for k in 7:
		var a := k * TAU / 7.0
		planter("champi_d" if k % 2 else "champi_a", o.x + cos(a) * 21.0, o.y + sin(a) * 21.0, a, 1.35 + 0.3 * (k % 3), 0.6)
		cite.lampe(Vector3(o.x + cos(a) * 15.0, Plan.terrain(o.x, o.y) + 7.0, o.y + sin(a) * 15.0), LUEURS_BOIS[k % 4], 26.0, 4.0)
	# collines : le sanctuaire, au bout d'une allée
	o = _plat(Vector2(-700, -330), 110.0)
	for k in 6:
		planter("torii", o.x, o.y + 9.0 + k * 8.0, 0.0, 1.0, 0.4)
	for k in 8:
		planter("lanterne_p", o.x + (6.8 if k % 2 else -6.8), o.y + 13.0 + (k / 2) * 11.0, 0.0, 1.25)
	planter("arbre_c", o.x, o.y - 5.0, 0.4, 2.6, 0.5)
	cite.lampe(Vector3(o.x, Plan.terrain(o.x, o.y) + 6.0, o.y - 1.0), Color(1.0, 0.5, 0.6), 30.0, 5.0)
	# cimetière : un colosse et un dragon tombés
	o = _plat(Vector2(-820, -960), 120.0)
	_carcasse("colosse", Transform3D(Basis.from_euler(Vector3(-1.25, 0.7, 0.18)).scaled(Vector3.ONE * 1.5), Vector3(o.x, Plan.terrain(o.x, o.y) + 1.5, o.y)))
	for k in 5:
		planter("bras_mort", o.x + cos(k * 1.3) * 26.0, o.y + sin(k * 1.3) * 24.0, k * 1.9, 1.0 + 0.2 * k, 0.6)
	cite.lampe(Vector3(o.x + 7.0, Plan.terrain(o.x, o.y) + 9.0, o.y + 6.0), Color(1.0, 0.42, 0.14), 34.0, 6.0)
	# canyon : les arches
	for q in [[-250, -1190, 0.4, 1.3], [-120, -1090, 1.9, 1.0], [-330, -1270, 1.1, 1.6], [70, -1215, 0.2, 1.2]]:
		planter("arche", q[0], q[1], q[2], q[3], 3.0)
	# toundra : la station
	o = _plat(Vector2(830, -1230), 110.0)
	for k in 3:
		planter("module", o.x + cos(k * 2.1) * 15.0, o.y + sin(k * 2.1) * 15.0, -k * 2.1 + PI * 0.5, 1.0, 0.0)
	planter("antenne", o.x, o.y, 0.8, 1.7, 0.3)
	planter("pylone", o.x + 24.0, o.y - 14.0, 0.3, 1.1, 0.3)
	cite.lampe(Vector3(o.x, Plan.terrain(o.x, o.y) + 8.0, o.y + 8.0), Color(1.0, 0.78, 0.5), 34.0, 5.0)
	# cristaux : l'orgue
	o = _plat(Vector2(560, -60), 100.0)
	for k in 9:
		var a := k * 2.4
		var d := 6.0 + k * 1.6
		planter("cristal_a", o.x + cos(a) * d, o.y + sin(a) * d, a, 3.1 - k * 0.22, 1.2)
	cite.lampe(Vector3(o.x + 16.0, Plan.terrain(o.x, o.y) + 10.0, o.y + 12.0), Color(0.6, 0.32, 1.0), 44.0, 7.0)


## Autour d'un point, l'endroit le plus plat, loin des routes et des circuits
func _plat(c: Vector2, r: float) -> Vector2:
	var m := c
	var mieux := -1e9
	for i in range(-6, 7):
		for j in range(-6, 7):
			var p := c + Vector2(i, j) * r / 6.0
			var k := Plan._case(p.x, p.y)
			if k < 0 or Plan.pres[k] > 0 or Plan.rd[k] < 30.0 or plafond(p.x, p.y) < INF:
				continue
			var s := 0.0
			for a in 8:
				s -= absf(Plan.terrain(p.x + cos(a * TAU / 8) * 14.0, p.y + sin(a * TAU / 8) * 14.0) - Plan.terrain(p.x, p.y))
			if s > mieux:
				mieux = s
				m = p
	return m


## Un grand robot mort, à moitié enterré : le modèle du boss, éteint
func _carcasse(nom: String, t: Transform3D) -> void:
	var n: Node3D = (load(Matieres.ROBOT % nom) as PackedScene).instantiate()
	Matieres.habiller(n)
	n.transform = t
	add_child(n)
	for x in n.find_children("*", "MeshInstance3D", true, false):
		var mi := x as MeshInstance3D
		if (mi.name as String).begins_with("col"):
			mi.visible = false
			continue
		for i in mi.mesh.get_surface_count():
			var s := mi.mesh.surface_get_material(i)
			if Matieres.luit(s):
				mi.set_surface_override_material(i, Matieres.mat("verre_noir"))
			elif s == Matieres.mat("blindage_o") or s == Matieres.mat("chantier"):
				mi.set_surface_override_material(i, Matieres.mat("rouille"))
		var b := StaticBody3D.new()
		var f := CollisionShape3D.new()
		var g := mi.mesh.create_convex_shape(true, true)
		if g == null:
			continue
		var gt := mi.global_transform if mi.is_inside_tree() else mi.transform
		var e := gt.basis.get_scale().x
		if e != 1.0:
			var pts := (g as ConvexPolygonShape3D).points
			for i in pts.size():
				pts[i] *= e
			(g as ConvexPolygonShape3D).points = pts
		f.shape = g
		b.add_child(f)
		add_child(b)
		b.global_transform = gt.orthonormalized()
