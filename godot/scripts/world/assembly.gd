class_name Assembly
extends Node3D
## L'Assemblée générale, au centre de la Grande Place. Bâtiment néoclassique (soubassement, portique à colonnes,
## fronton, coupole) et, à l'intérieur, un hémicycle où l'on peut entrer à pied : gradins, sièges, tribune, écran.
## Construit en CSG (géométrie pleine), avec collisions. L'entrée regarde le sud (+z).

const R_OUT := 22.0       # rayon extérieur de l'hémicycle
const WALL := 1.0
const H := 14.0           # hauteur des murs
const BASE := 1.5         # hauteur du soubassement
const FRONT := 12.0       # profondeur de la partie avant (hall d'entrée)


func build() -> void:
	var csg := CSGCombiner3D.new()
	csg.use_collision = true
	add_child(csg)
	# soubassement + marches
	_box(csg, Vector3(0, BASE * 0.5, 2.0), Vector3(62.0, BASE, 58.0), "stone")
	for i in 5:
		var d := 2.0 + i * 0.7
		_box(csg, Vector3(0, BASE * (1.0 - (i + 1) / 6.0) * 0.5, 31.0 + d * 0.5), Vector3(36.0, BASE * (1.0 - (i + 1) / 6.0), d), "stone")

	# murs : demi-cercle à l'arrière (z < 0) + hall rectangulaire à l'avant
	var walls := CSGCombiner3D.new()
	walls.material_override = Geo.mat("stone")
	csg.add_child(walls)
	_half_cyl(walls, Vector3(0, BASE + H * 0.5, 0), R_OUT, H, "")
	_box(walls, Vector3(0, BASE + H * 0.5, FRONT * 0.5), Vector3(R_OUT * 2.0, H, FRONT), "")
	var inner := _half_cyl(walls, Vector3(0, BASE + H * 0.5 + 0.2, 0), R_OUT - WALL, H, "plaster", 0.3)
	inner.operation = CSGShape3D.OPERATION_SUBTRACTION
	var inner_f := _box(walls, Vector3(0, BASE + H * 0.5 + 0.2, (FRONT - WALL - 0.5) * 0.5), Vector3((R_OUT - WALL) * 2.0, H, FRONT - WALL + 0.5), "plaster")
	inner_f.operation = CSGShape3D.OPERATION_SUBTRACTION
	# portes (trois) dans la façade
	for x: float in [-8.0, 0.0, 8.0]:
		var door := _box(walls, Vector3(x, BASE + 3.2, FRONT), Vector3(4.2 if x == 0.0 else 3.2, 6.4 if x == 0.0 else 5.2, WALL * 3.0), "plaster")
		door.operation = CSGShape3D.OPERATION_SUBTRACTION
	# hautes fenêtres tout autour de l'hémicycle
	for k in 9:
		var a := PI + PI * (k + 0.5) / 9.0
		var win := _box(walls, Vector3(cos(a) * R_OUT, BASE + 8.0, sin(a) * R_OUT), Vector3(2.0, 6.0, 2.0), "plaster")
		win.rotation.y = -a
		win.operation = CSGShape3D.OPERATION_SUBTRACTION
	# corniche
	_half_cyl(csg, Vector3(0, BASE + H + 0.4, 0), R_OUT + 0.6, 0.8, "stone")
	_box(csg, Vector3(0, BASE + H + 0.4, FRONT * 0.5), Vector3(R_OUT * 2.0 + 1.2, 0.8, FRONT + 1.2), "stone")
	# toit plat du hall et tambour + coupole au-dessus de l'hémicycle
	_box(csg, Vector3(0, BASE + H + 1.0, FRONT * 0.5), Vector3(R_OUT * 2.0, 0.6, FRONT), "stone")
	_half_cyl(csg, Vector3(0, BASE + H + 1.0, 0), R_OUT, 0.6, "stone")
	var hole := _cyl(csg, Vector3(0, BASE + H + 1.0, 0), 12.0, 2.0, 48, "plaster")
	hole.operation = CSGShape3D.OPERATION_SUBTRACTION
	_cyl(csg, Vector3(0, BASE + H + 3.0, 0), 13.0, 4.0, 48, "stone")
	var drum_in := _cyl(csg, Vector3(0, BASE + H + 3.0, 0), 12.0, 4.4, 48, "plaster")
	drum_in.operation = CSGShape3D.OPERATION_SUBTRACTION
	var dome := CSGSphere3D.new()
	dome.radius = 13.0
	dome.radial_segments = 48
	dome.rings = 24
	dome.position = Vector3(0, BASE + H + 5.0, 0)
	dome.material = Geo.mat("copper")
	csg.add_child(dome)
	var cut := _box(csg, Vector3(0, BASE + H + 5.0 - 7.0, 0), Vector3(30, 14, 30), "plaster")
	cut.operation = CSGShape3D.OPERATION_SUBTRACTION
	var dome_in := CSGSphere3D.new()
	dome_in.radius = 12.4
	dome_in.radial_segments = 48
	dome_in.rings = 24
	dome_in.position = dome.position
	dome_in.operation = CSGShape3D.OPERATION_SUBTRACTION
	dome_in.material = Geo.mat("plaster")
	csg.add_child(dome_in)
	# lanterne au sommet
	_cyl(csg, Vector3(0, BASE + H + 18.4, 0), 1.6, 2.6, 16, "stone")
	_cyl(csg, Vector3(0, BASE + H + 21.0, 0), 0.4, 3.0, 8, "gold")

	# portique : 8 colonnes, architrave, fronton triangulaire
	for i in 8:
		var x := -17.5 + i * 5.0
		_cyl(csg, Vector3(x, BASE + 5.5, FRONT + 4.5), 0.8, 11.0, 20, "marble")
		_box(csg, Vector3(x, BASE + 0.3, FRONT + 4.5), Vector3(2.1, 0.6, 2.1), "marble")
		_box(csg, Vector3(x, BASE + 11.2, FRONT + 4.5), Vector3(2.0, 0.5, 2.0), "marble")
	_box(csg, Vector3(0, BASE + 12.3, FRONT + 4.0), Vector3(38.0, 1.8, 7.0), "marble")
	var ped := CSGPolygon3D.new()
	ped.polygon = PackedVector2Array([Vector2(-19.5, 0), Vector2(19.5, 0), Vector2(0, 6.0)])
	ped.depth = 7.0
	ped.position = Vector3(0, BASE + 13.2, FRONT + 7.5)
	ped.material = Geo.mat("marble")
	csg.add_child(ped)

	# intérieur : sol de marbre, gradins en demi-cercle, tribune
	_box(csg, Vector3(0, BASE + 0.05, 2.0), Vector3(R_OUT * 2.0 - 2.0, 0.1, 40.0), "marble")
	_tiers()
	# tribune (estrade + pupitre), face aux gradins
	_box(csg, Vector3(0, BASE + 0.45, 6.5), Vector3(14.0, 0.9, 5.0), "wood")
	_box(csg, Vector3(0, BASE + 1.5, 5.0), Vector3(3.0, 1.3, 1.0), "wood")
	_box(csg, Vector3(0, BASE + 1.6, 8.0), Vector3(1.4, 2.4, 1.2), "red_seat")
	# tapis rouge dans l'hémicycle et allée centrale jusqu'à l'entrée
	_cyl(csg, Vector3(0, BASE + 0.11, 0), 8.4, 0.03, 48, "carpet")
	_box(csg, Vector3(0, BASE + 0.11, 4.0), Vector3(3.0, 0.03, 16.0), "carpet")
	_paint(walls, Geo.mat("stone"))
	_seats()
	_screen()
	_lights()
	_sign()


## Les groupes CSG imbriqués ignorent material_override : on met la matière sur chaque forme qui n'en a pas.
func _paint(n: Node, m: Material) -> void:
	if n is CSGPrimitive3D and (n as CSGPrimitive3D).material == null:
		(n as CSGPrimitive3D).material = m
	for c in n.get_children():
		_paint(c, m)


func _box(parent: Node, c: Vector3, s: Vector3, m: String) -> CSGBox3D:
	var b := CSGBox3D.new()
	b.size = s
	b.position = c
	if m != "":
		b.material = Geo.mat(m)
	parent.add_child(b)
	return b


## Demi-cylindre côté arrière (z < 0) : cylindre coupé par une boîte en intersection.
func _half_cyl(parent: Node, c: Vector3, r: float, h: float, m: String, extra := 0.0) -> CSGCombiner3D:
	var comb := CSGCombiner3D.new()
	parent.add_child(comb)
	_cyl(comb, c, r, h, 64, m)
	var keep := _box(comb, Vector3(c.x, c.y, c.z - (r + 2.0) * 0.5 + extra * 0.5), Vector3(r * 2.0 + 4.0, h + 2.0, r + 2.0 + extra), m)
	keep.operation = CSGShape3D.OPERATION_INTERSECTION
	return comb


func _cyl(parent: Node, c: Vector3, r: float, h: float, sides: int, m: String) -> CSGCylinder3D:
	var b := CSGCylinder3D.new()
	b.radius = r
	b.height = h
	b.sides = sides
	b.position = c
	if m != "":
		b.material = Geo.mat(m)
	parent.add_child(b)
	return b


## Gradins en demi-cercle (bois) : chaque rang est un anneau, plus haut que le précédent.
## Les trois allées sont des rampes recouvertes de tapis, pour monter à pied jusqu'aux derniers rangs.
const ROWS := 7
const ROW_D := 1.55
const R_TOP := 19.8
const AISLES := [-0.55, 0.0, 0.55]


func _row_r(k: int) -> float:
	return R_TOP - k * ROW_D


func _tiers() -> void:
	var wood := Geo.new_st()
	var carpet := Geo.new_st()
	var y0 := BASE + 0.1
	var r_pit := _row_r(ROWS - 1) - ROW_D
	for k in ROWS:
		var r_out := _row_r(k)
		var r_in := r_out - ROW_D
		var h := y0 + 0.5 * (ROWS - k)
		# secteurs entre les allées (angle mesuré depuis l'axe -z, de -PI/2 à PI/2)
		var cuts: Array[float] = [-PI * 0.5]
		for a: float in AISLES:
			var w := 0.75 / r_in
			cuts.append(a - w)
			cuts.append(a + w)
		cuts.append(PI * 0.5)
		for s_i in range(0, cuts.size(), 2):
			_ring_sector(wood, r_in, r_out, cuts[s_i], cuts[s_i + 1], y0, h, k == 0)
	# rampes des allées
	for a: float in AISLES:
		var seg := 12
		for i in seg:
			var t0 := float(i) / seg
			var t1 := float(i + 1) / seg
			var ra := lerpf(r_pit, R_TOP, t0)
			var rb := lerpf(r_pit, R_TOP, t1)
			var ya := y0 + 0.5 * ROWS * t0
			var yb := y0 + 0.5 * ROWS * t1
			var w := 0.75
			var d := Vector3(sin(a), 0, -cos(a))
			var side := Vector3(cos(a), 0, sin(a)) * w
			var p := [d * ra - side + Vector3(0, ya, 0), d * ra + side + Vector3(0, ya, 0), d * rb + side + Vector3(0, yb, 0), d * rb - side + Vector3(0, yb, 0)]
			var n: Vector3 = (p[1] - p[0]).cross(p[3] - p[0]).normalized()
			if n.y < 0.0:
				n = -n
			Geo.quad(carpet, p, n, [Vector2(0, t0), Vector2(1, t0), Vector2(1, t1), Vector2(0, t1)])
	Geo.commit(wood, Geo.mat("wood"), self, true, true)
	Geo.commit(carpet, Geo.mat("carpet"), self, false, true)


func _ring_sector(st: SurfaceTool, r_in: float, r_out: float, a0: float, a1: float, y0: float, h: float, outer: bool) -> void:
	var seg := maxi(2, int((a1 - a0) * r_out / 1.2))
	var dir := func(a: float) -> Vector3: return Vector3(sin(a), 0, -cos(a))
	for i in seg:
		var aa := lerpf(a0, a1, float(i) / seg)
		var ab := lerpf(a0, a1, float(i + 1) / seg)
		var da: Vector3 = dir.call(aa)
		var db: Vector3 = dir.call(ab)
		var top := Vector3(0, h, 0)
		var bot := Vector3(0, y0, 0)
		# dessus
		Geo.quad(st, [da * r_in + top, db * r_in + top, db * r_out + top, da * r_out + top], Vector3.UP, [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		# contremarche (face tournée vers le centre)
		var nin := -(da + db).normalized()
		Geo.quad(st, [da * r_in + bot, db * r_in + bot, db * r_in + top, da * r_in + top], nin, [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		if outer:
			Geo.quad(st, [da * r_out + bot, db * r_out + bot, db * r_out + top, da * r_out + top], -nin, [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	# flancs aux deux extrémités du secteur
	for e in [[a0, -1.0], [a1, 1.0]]:
		var d: Vector3 = dir.call(e[0])
		var tang: Vector3 = Vector3(cos(e[0]), 0, sin(e[0])) * e[1]
		Geo.quad(st, [d * r_in + Vector3(0, y0, 0), d * r_out + Vector3(0, y0, 0), d * r_out + Vector3(0, h, 0), d * r_in + Vector3(0, h, 0)], tang, [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])


## Sièges rouges sur les gradins (un seul lot de géométrie).
func _seats() -> void:
	var st := Geo.new_st()
	for k in ROWS:
		var r := _row_r(k) - ROW_D * 0.5
		var y := BASE + 0.1 + 0.5 * (ROWS - k)
		var count := int(PI * r / 1.1)
		for i in count:
			var a := -PI * 0.5 + PI * (i + 0.5) / count
			var skip := false
			for b: float in AISLES:
				if absf(a - b) < 1.05 / r:
					skip = true
			if skip:
				continue
			var d := Vector3(sin(a), 0, -cos(a))
			var p := d * r + Vector3(0, y, 0)
			var basis := Basis(Vector3.UP, -a)
			var seat := Transform3D(basis, p)
			_box_t(st, seat, Vector3(0, 0.45, 0.05), Vector3(0.62, 0.12, 0.6))
			_box_t(st, seat, Vector3(0, 0.85, -0.3), Vector3(0.62, 0.7, 0.1))
	Geo.commit(st, Geo.mat("red_seat"), self)


func _box_t(st: SurfaceTool, xf: Transform3D, c: Vector3, size: Vector3) -> void:
	var tmp := Geo.new_st()
	Geo.box(tmp, c, size)
	var arr := tmp.commit_to_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in range(0, verts.size(), 3):
		var p := [xf * verts[i], xf * verts[i + 1], xf * verts[i + 2]]
		var n := [xf.basis * norms[i], xf.basis * norms[i + 1], xf.basis * norms[i + 2]]
		Geo.tri(st, p, n, [Vector2.ZERO, Vector2(1, 0), Vector2(0, 1)])


func _screen() -> void:
	var scr := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(14.0, 5.0)
	scr.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.05, 0.04, 0.1)
	m.emission_enabled = true
	m.emission = Color(0.35, 0.22, 0.7)
	m.emission_energy_multiplier = 0.6
	scr.material_override = m
	scr.position = Vector3(0, BASE + 8.5, FRONT - WALL - 0.05)
	scr.rotation.y = PI
	add_child(scr)
	var label := Label3D.new()
	label.text = Game.server.get("name", "FC Onirique") + "\nAssemblée générale"
	label.font_size = 96
	label.pixel_size = 0.01
	label.modulate = Color(1, 0.95, 1)
	label.outline_size = 0
	label.position = scr.position + Vector3(0, 0, -0.06)
	label.rotation.y = PI
	add_child(label)


func _lights() -> void:
	for p: Vector3 in [Vector3(0, BASE + 11.0, -4.0), Vector3(-10, BASE + 9.0, 2.0), Vector3(10, BASE + 9.0, 2.0)]:
		var l := OmniLight3D.new()
		l.position = p
		l.omni_range = 24.0
		l.light_energy = 1.6
		l.light_color = Color(1.0, 0.9, 0.78)
		l.shadow_enabled = false
		add_child(l)


func _sign() -> void:
	var label := Label3D.new()
	label.text = "ASSEMBLÉE GÉNÉRALE"
	label.font_size = 160
	label.pixel_size = 0.01
	label.modulate = Color(0.25, 0.2, 0.15)
	label.outline_size = 0
	label.position = Vector3(0, BASE + 12.3, FRONT + 7.55)
	add_child(label)
