class_name VilleNeuve
extends Node3D
## Le jour levé, les robots se remettent à bâtir : au-delà du belvédère, au-dessus du vide, trois terrasses qui descendent encore.
## Trois tours de plus à chaque combattant de l'Olympia battu ; la suite est en chantier. Au bout, le Grand Puits, encore fermé.

const HAUT := [[-14.0, 14.0, -1543.0, -1518.0, 0.0, 1.9], [-14.0, 14.0, -1604.0, -1543.0, 1.9, -14.0],
	[-110.0, 110.0, -1704.0, -1604.0, -14.0, -14.0], [48.0, 66.0, -1764.0, -1704.0, -14.0, -30.0],
	[-110.0, 110.0, -1864.0, -1764.0, -30.0, -30.0], [-66.0, -48.0, -1924.0, -1864.0, -30.0, -48.0],
	[-110.0, 110.0, -2034.0, -1924.0, -48.0, -48.0]]        # [x0, x1, z bas, z haut, y en haut, y en bas], depuis le belvédère
const LOTS_X := [-90.0, -57.0, -24.0, 24.0, 57.0, 90.0]
const FACES := ["fac_a", "fac_b", "fac_c", "fac_d", "fac_e", "fac_f"]

var envers: Envers
var etape := 0
var _chantiers: Array = []               # [position, attente]
var _vu := false
var _puits := Vector3.ZERO


static func y0() -> float:
	return Cite.BELVEDERE.y


## Hauteur de la ville neuve en ce point, ou INF (repère de la ville)
static func sol(x: float, z: float) -> float:
	for r: Array in HAUT:
		if x >= r[0] and x <= r[1] and z >= r[2] and z <= r[3]:
			return y0() - Plan.BORD + lerpf(r[4], r[5], (float(r[3]) - z) / (float(r[3]) - float(r[2])))
	return INF


static func lots() -> Array:
	var l := []
	for t in [[2, [Vector2i(4, 1)]], [4, [Vector2i(4, 0), Vector2i(1, 1)]], [6, [Vector2i(1, 0)]]]:
		var r: Array = HAUT[t[0]]
		for k in 2:
			for i in 6:
				if not (t[1] as Array).has(Vector2i(i, k)):
					l.append(Vector3(LOTS_X[i], y0() + float(r[4]), float(r[3]) - (23.0 if k == 0 else 77.0)))
	return l


func construire(e: Envers, n: int) -> void:
	envers = e
	etape = n
	Cite.neuve = true
	for i in HAUT.size():
		_sol(HAUT[i], i)
	var l := lots()
	for i in l.size():
		if i < n * 3:
			_tour(l[i], i)
		elif i < n * 3 + 4:
			_chantier(l[i], i)
	_puits = Vector3(40.0, y0() - 48.0, -2010.0)
	var bord := MeshInstance3D.new()
	bord.mesh = Reveil._tore(11.0, 12.6)
	bord.material_override = Matieres.mat("neon_c")
	add_child(bord)
	bord.position = _puits + Vector3.UP * 0.3
	var trou := MeshInstance3D.new()
	trou.mesh = Reveil._tube(11.2, 0.1, 11.2, 32)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.01, 0.01, 0.03)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	trou.material_override = m
	add_child(trou)
	trou.position = _puits + Vector3.UP * 0.06


func _boite(t: Vector3, p: Vector3, mat: Material, rot := Vector3.ZERO, solide := true) -> Node3D:
	var n: Node3D = StaticBody3D.new() if solide else Node3D.new()
	n.position = p
	n.rotation = rot
	var mi := MeshInstance3D.new()
	mi.mesh = Reveil._boite(t.x, t.y, t.z)
	mi.material_override = mat
	n.add_child(mi)
	if solide:
		var c := CollisionShape3D.new()
		var f := BoxShape3D.new()
		f.size = t
		c.shape = f
		n.add_child(c)
	add_child(n)
	return n


func _sol(r: Array, i: int) -> void:
	var l := float(r[1]) - float(r[0])
	var d := float(r[3]) - float(r[2])
	var dy := float(r[4]) - float(r[5])
	var a := atan2(dy, d)
	var c := Vector3((float(r[0]) + float(r[1])) * 0.5, y0() + (float(r[4]) + float(r[5])) * 0.5, (float(r[2]) + float(r[3])) * 0.5)
	var ep := 1.0 if dy != 0.0 else 5.0
	# une avance vers le haut (z croissant) monte : la dalle penche autour de x
	var b := _boite(Vector3(l, ep, sqrt(d * d + dy * dy) + (0.4 if dy != 0.0 else 0.0)), c, Matieres.mat("dalle" if dy == 0.0 else "trottoir"), Vector3(-a, 0, 0))
	b.position -= b.basis.y * ep * 0.5
	if dy == 0.0:                            # garde-corps, ouverts devant les rampes ; on peut y glisser
		for x: float in [float(r[0]) + 0.4, float(r[1]) - 0.4]:
			_barre(Vector3(x, y0() + float(r[4]), float(r[3]) - 1.0), Vector3(x, y0() + float(r[4]), float(r[2]) + 1.0))
		for z: float in [float(r[3]) - 0.4, float(r[2]) + 0.4]:
			var trous := []
			for q: Array in HAUT:
				if q[4] != q[5] and (absf(float(q[3]) - z) < 2.0 or absf(float(q[2]) - z) < 2.0):
					trous.append(Vector2(q[0], q[1]))
			var x := float(r[0]) + 1.0
			for t: Vector2 in trous:
				_barre(Vector3(x, y0() + float(r[4]), z), Vector3(t.x - 1.0, y0() + float(r[4]), z))
				x = t.y + 1.0
			_barre(Vector3(x, y0() + float(r[4]), z), Vector3(float(r[1]) - 1.0, y0() + float(r[4]), z))
		for k in 6:                            # des piles qui plongent dans la brume
			var px := lerpf(float(r[0]) + 14.0, float(r[1]) - 14.0, float(k % 3) / 2.0)
			_boite(Vector3(9, 260, 9), Vector3(px, y0() + float(r[4]) - 135.0, float(r[3]) - (22.0 if k < 3 else 78.0)), Matieres.mat("beton"), Vector3.ZERO, false)
	elif i > 0:
		for x: float in [float(r[0]) + 0.3, float(r[1]) - 0.3]:
			_barre(Vector3(x, y0() + float(r[4]), float(r[3])), Vector3(x, y0() + float(r[5]), float(r[2])))


func _barre(a: Vector3, b: Vector3) -> void:
	var l := a.distance_to(b)
	if l < 3.0:
		return
	var n := _boite(Vector3(0.14, 0.14, l), (a + b) * 0.5 + Vector3.UP * 0.95, Matieres.mat("neon_c"))
	n.look_at_from_position(n.position, n.position + (b - a), Vector3.UP)
	for k in int(l / 5.0) + 1:
		_boite(Vector3(0.1, 0.95, 0.1), a.lerp(b, minf(k * 5.0 / l, 1.0)) + Vector3.UP * 0.47, Matieres.mat("beton"), Vector3.ZERO, false)
	envers.heros.skate.rails.append([envers.to_global(a + Vector3.UP * 1.02), envers.to_global(b + Vector3.UP * 1.02)])


func _tour(p: Vector3, i: int) -> void:
	var h := 38.0 + float((i * 37) % 95)
	var t := Vector3(24.0, h, 24.0)
	var parts := [0.62, 0.25, 0.13]
	var b := StaticBody3D.new()
	b.position = p
	var mi := MeshInstance3D.new()
	mi.mesh = envers.cite._bloc(t, FACES[(i * 5) % 6], i, parts)
	b.add_child(mi)
	var y := 0.0
	for e in 3:
		var cs := CollisionShape3D.new()
		var f := BoxShape3D.new()
		f.size = Vector3(t.x * pow(0.76, e), h * float(parts[e]), t.z * pow(0.76, e))
		cs.shape = f
		cs.position.y = y + f.size.y * 0.5
		y += f.size.y
		b.add_child(cs)
	add_child(b)


## Une ossature d'acier, une grue, et deux robots qui soudent
func _chantier(p: Vector3, i: int) -> void:
	var acier := StandardMaterial3D.new()
	acier.albedo_color = Color(0.85, 0.42, 0.12)
	acier.roughness = 0.6
	var e := 2 + i % 3
	var st := SurfaceTool.new()
	for k in e + 1:
		for q in 4:
			var a := q * PI * 0.5
			var c := Vector3(cos(a), 0, sin(a))
			st.append_from(Reveil._boite(0.5 if absf(c.x) > 0.5 else 22.0, 0.5, 22.0 if absf(c.x) > 0.5 else 0.5), 0, Transform3D(Basis.IDENTITY, c * 11.0 + Vector3.UP * (k * 6.0 + 0.3)))
	for x in [-11.0, 0.0, 11.0]:
		for z in [-11.0, 0.0, 11.0]:
			st.append_from(Reveil._boite(0.6, e * 6.0 + 2.5, 0.6), 0, Transform3D(Basis.IDENTITY, Vector3(x, e * 3.0 + 1.2, z)))
	st.append_from(Reveil._boite(1.2, e * 6.0 + 26.0, 1.2), 0, Transform3D(Basis.IDENTITY, Vector3(15.0, e * 3.0 + 13.0, 0)))
	st.append_from(Reveil._boite(40.0, 1.0, 1.0), 0, Transform3D(Basis.IDENTITY, Vector3(3.0, e * 6.0 + 25.0, 0)))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = acier
	add_child(mi)
	mi.position = p
	_boite(Vector3(22, 0.4, 22), p + Vector3.UP * 6.3, Matieres.mat("beton"))
	for k in 2:
		var r: Node3D = (load(Matieres.ROBOT % ["tisseuse", "milicien"][k]) as PackedScene).instantiate()
		add_child(r)
		r.position = p + Vector3(-6.0 + 12.0 * k, 6.5, 6.0 - 9.0 * k)
		r.rotation.y = i + k * 2.0
		_chantiers.append([r.position + Vector3(0, 1.0, 1.4), randf() * 2.0])


func _process(dt: float) -> void:
	if envers == null or not envers.visible or Arene.dedans:
		return
	var h := envers.to_local(envers.heros.global_position)
	if h.z > -1500.0:
		return
	if not _vu and h.z < -1550.0:
		_vu = true
		envers.monde.interface.annoncer("LA VILLE NEUVE", Color(1.0, 0.78, 0.4), "ILS SE SONT REMIS À BÂTIR")
	for c: Array in _chantiers:
		c[1] -= dt
		if c[1] <= 0.0:
			c[1] = randf_range(0.5, 2.6)
			if (c[0] as Vector3).distance_to(h) < 90.0:
				Vfx.gerbe(self, envers.to_global(c[0]), "etincelles", 12, 0.8, Color(0.6, 0.8, 1.0))
				Bruits.jouer(envers.heros, "metal", envers.to_global(c[0]), randf_range(1.0, 1.6), -8.0)


func pres_du_puits() -> bool:
	return envers.heros.global_position.distance_to(envers.to_global(_puits)) < 15.0
