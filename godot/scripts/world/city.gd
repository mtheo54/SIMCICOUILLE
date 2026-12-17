class_name City
extends Node3D
## La ville commune : quadrillage de rues (chaussée, trottoirs, bordures, passages piétons),
## lampadaires, arbres d'alignement et Grande Place avec l'Assemblée générale au centre.

const ROAD_W := 10.0
const WALK_W := 3.0
const CURB_H := 0.16
const GUTTER := 0.4        # caniveau en béton entre la chaussée et la bordure
const CORNER_R := 3.0      # rayon des trottoirs arrondis aux carrefours
## Profil d'un bord de rue, depuis le pied de la bordure vers le trottoir : (distance, hauteur, matière)
## 0 = caniveau, 1 = bordure, 2 = trottoir
const PROFILE := [[-GUTTER, 0.035, 0], [0.0, 0.0, 0], [0.0, 0.0, 1], [0.025, 0.125, 1], [0.06, CURB_H, 1], [0.22, CURB_H, 1], [0.22, CURB_H, 2]]

var Y := Game.CITY_H


func build() -> void:
	_streets()
	_plaza()
	var asm := Assembly.new()
	asm.name = "Assemblee"
	asm.position = Vector3(0, Y, 0)
	add_child(asm)
	asm.build()
	var arm := Armory.new()
	arm.name = "SalleDesLegendes"
	arm.position = Vector3(0, Y, -50.0)
	add_child(arm)
	arm.build()
	var dt := Downtown.new()
	dt.name = "QuartierDAffaires"
	add_child(dt)
	dt.build(self)


## Coordonnées des axes des rues (entre deux rangées de quartiers).
func street_lines() -> Array[float]:
	var out: Array[float] = []
	for k in range(-Game.GRID - 1, Game.GRID + 1):
		out.append((k + 0.5) * Game.PITCH)
	return out


func _streets() -> void:
	var lines := street_lines()
	var lo: float = lines[0]
	var hi: float = lines[-1]
	var half := ROAD_W * 0.5 + WALK_W
	street_grid(lines, lines, INF)
	# sol des rues (collision simple)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(hi - lo + half * 2.0, 1.0, hi - lo + half * 2.0)
	shape.shape = bs
	shape.position = Vector3(0, Y - 0.5 + 0.02, 0)
	body.add_child(shape)
	add_child(body)


## Quadrillage de rues : rues verticales x = xs[k] entre les zs, rues horizontales z = zs[k] entre les xs,
## carrefours à chaque croisement. skip_z : rue horizontale déjà construite (raccord avec un autre quadrillage).
func street_grid(xs: Array[float], zs: Array[float], skip_z: float) -> void:
	var road := Geo.new_st()
	var inter := Geo.new_st()
	var sts := [Geo.new_st(), Geo.new_st(), Geo.new_st()]   # caniveau, bordure, trottoir
	var lamps: Array[Transform3D] = []
	var trees := []
	var furniture := []        # poubelles et bornes incendie (Poly Haven)
	var half := ROAD_W * 0.5 + WALK_W
	var e := ROAD_W * 0.5
	for horizontal: bool in [true, false]:
		var across: Array[float] = zs if horizontal else xs
		var along: Array[float] = xs if horizontal else zs
		for c: float in across:
			if horizontal and is_equal_approx(c, skip_z):
				continue
			for i in along.size() - 1:
				var a: float = along[i] + half
				var b: float = along[i + 1] - half
				var pa := Vector3(a, Y, c) if horizontal else Vector3(c, Y, a)
				var pb := Vector3(b, Y, c) if horizontal else Vector3(c, Y, b)
				_crowned_road(road, pa, pb, ROAD_W - 2.0 * GUTTER, 0.07)
				var dir := (pb - pa).normalized()
				var side := Vector3(-dir.z, 0, dir.x)
				for s: float in [-1.0, 1.0]:
					var out := side * s
					_extrude(sts, [pa + out * e, pb + out * e], [out, out], WALK_W, true)
					# lampadaires et arbres d'alignement le long du trottoir
					var L := absf(b - a)
					var n := int(L / 24.0)
					for k in n:
						var t := (k + 0.5) / n
						var p := pa.lerp(pb, t) + out * (e + 0.75)
						if k % 2 == 0:
							var basis := Basis(Vector3.UP, atan2(-out.x, -out.z))
							lamps.append(Transform3D(basis, Vector3(p.x, Y + CURB_H, p.z)))
							if k % 4 == 0:
								# une poubelle au pied d'un lampadaire sur deux
								var tc := p + dir * 1.3
								var nm := "poubelle_rouillee" if (int(absf(p.x + p.z)) % 5) == 0 else "poubelle"
								furniture.append([nm, Transform3D(Basis(Vector3.UP, atan2(out.x, out.z) + 0.15).scaled(Vector3.ONE * 0.85), Vector3(tc.x, Y + CURB_H, tc.z))])
						else:
							var tp := pa.lerp(pb, t) + out * (e + 1.7)
							var sc := 0.62
							trees.append(["jeune", Transform3D(Basis(Vector3.UP, k * 1.7).scaled(Vector3(sc, sc, sc)), Vector3(tp.x, Y + CURB_H, tp.z))])
					# une borne incendie au début de chaque tronçon de trottoir
					var hp := pa + dir * 5.0 + out * (e + 0.55)
					var hn := "borne_incendie_usee" if s > 0.0 else "borne_incendie"
					furniture.append([hn, Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), Vector3(hp.x, Y + CURB_H, hp.z))])
	# carrefours : chaussée + quatre coins de trottoir arrondis
	for x: float in xs:
		for z: float in zs:
			if is_equal_approx(z, skip_z):
				continue
			Geo.road_strip(inter, Vector3(x, 0, z - half), Vector3(x, 0, z + half), half * 2.0, Y + 0.02)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					var cc := Vector3(x + sx * half, Y, z + sz * half)
					var pts: Array[Vector3] = []
					var nrms: Array[Vector3] = []
					var steps := 10
					for k in steps + 1:
						var t := float(k) / steps
						var d := Vector3(-sx * cos(t * PI * 0.5), 0, -sz * sin(t * PI * 0.5))
						pts.append(cc + d * CORNER_R)
						nrms.append(-d)
					_extrude(sts, pts, nrms, CORNER_R - 0.02, false)
	Geo.commit(road, Geo.mat("road"), self, false)
	Geo.commit(inter, Geo.mat("road_plain"), self, false)
	Geo.commit(sts[0], Geo.mat("gutter"), self, false, true)
	Geo.commit(sts[1], Geo.mat("curb"), self, true, true)
	Geo.commit(sts[2], Geo.mat("sidewalk"), self, true, true)
	_lamps(lamps)
	Trees.make_batch(self, trees, 400.0)
	Props.batch(self, furniture, 200.0)


## Chaussée bombée (plus haute au milieu pour que l'eau s'écoule vers les caniveaux).
func _crowned_road(st: SurfaceTool, pa: Vector3, pb: Vector3, w: float, crown: float) -> void:
	var dir := (pb - pa).normalized()
	var side := Vector3(-dir.z, 0, dir.x)
	var L := pa.distance_to(pb)
	var n := 8
	for i in n:
		var u0 := float(i) / n
		var u1 := float(i + 1) / n
		var y0 := 0.035 + crown * (1.0 - pow(u0 * 2.0 - 1.0, 2.0))
		var y1 := 0.035 + crown * (1.0 - pow(u1 * 2.0 - 1.0, 2.0))
		var o0 := side * (u0 - 0.5) * w
		var o1 := side * (u1 - 0.5) * w
		var p := [pa + o0 + Vector3(0, y0, 0), pa + o1 + Vector3(0, y1, 0), pb + o1 + Vector3(0, y1, 0), pb + o0 + Vector3(0, y0, 0)]
		var slope := (y1 - y0) / (w / n)
		var nrm := (Vector3.UP - side * slope).normalized()
		Geo.quad(st, p, nrm, [Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, L), Vector2(u0, L)], Vector2(L, 0.001))


## Extrude le profil de bord de rue le long d'une ligne (pied de bordure), vers « outward ».
## width = largeur du trottoir ; outer_face = petit flanc côté quartier.
func _extrude(sts: Array, pts: Array, outs: Array, width: float, outer_face: bool) -> void:
	var prof: Array = PROFILE.duplicate(true)
	prof.append([width, CURB_H, 2])
	if outer_face:
		prof.append([width, 0.0, 2])
	for i in pts.size() - 1:
		for k in prof.size() - 1:
			var a: Array = prof[k]
			var b: Array = prof[k + 1]
			if a[2] != b[2] and a[0] == b[0] and a[1] == b[1]:
				continue      # simple changement de matière
			var st: SurfaceTool = sts[b[2]]
			var p0: Vector3 = pts[i] + outs[i] * float(a[0]) + Vector3(0, a[1], 0)
			var p1: Vector3 = pts[i] + outs[i] * float(b[0]) + Vector3(0, b[1], 0)
			var p2: Vector3 = pts[i + 1] + outs[i + 1] * float(b[0]) + Vector3(0, b[1], 0)
			var p3: Vector3 = pts[i + 1] + outs[i + 1] * float(a[0]) + Vector3(0, a[1], 0)
			var dirp := Vector2(float(b[0]) - float(a[0]), float(b[1]) - float(a[1])).normalized()
			var o: Vector3 = (outs[i] + outs[i + 1]).normalized()
			var nrm := (o * -dirp.y + Vector3.UP * dirp.x).normalized()
			if (p1 - p0).length() < 0.0001 and (p2 - p3).length() < 0.0001:
				continue
			Geo.quad(st, [p0, p1, p2, p3], nrm, [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])


func lamp_mesh() -> ArrayMesh:
	var am := ArrayMesh.new()
	var st := Geo.new_st()
	Geo.cylinder(st, Vector3.ZERO, 0.11, 7.4, 10, 0.07)
	Geo.box(st, Vector3(0, 7.35, 0.75), Vector3(0.1, 0.1, 1.5))
	Geo.box(st, Vector3(0, 0.4, 0), Vector3(0.36, 0.8, 0.36))
	st.generate_tangents()
	st.commit(am)
	am.surface_set_material(0, Geo.mat("metal_dark"))
	var g := Geo.new_st()
	Geo.box(g, Vector3(0, 7.22, 1.45), Vector3(0.36, 0.14, 0.7))
	g.commit(am)
	am.surface_set_material(1, Geo.mat("lamp_glow"))
	return am


func _lamps(list: Array[Transform3D]) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = lamp_mesh()
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.visibility_range_end = 520.0
	mmi.visibility_range_end_margin = 40.0
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(mmi)


# ---------------------------------------------------------------- Grande Place
func _plaza() -> void:
	var P := Game.PLOT
	var half := P * 0.5
	# pavés de la place, découpés autour des quatre pelouses (le gazon est celui du terrain, avec l'herbe 3D)
	var pav := Geo.new_st()
	var lw := half * 0.56
	var ld := half * 0.5
	var xs: Array[float] = [-half, -half * 0.62 - lw * 0.5, -half * 0.62 + lw * 0.5, half * 0.62 - lw * 0.5, half * 0.62 + lw * 0.5, half]
	var zs: Array[float] = [-half, -half * 0.66 - ld * 0.5, -half * 0.66 + ld * 0.5, half * 0.66 - ld * 0.5, half * 0.66 + ld * 0.5, half]
	for i in 5:
		for j in 5:
			if i % 2 == 1 and j % 2 == 1:
				continue          # une pelouse
			var c := Vector3((xs[i] + xs[i + 1]) * 0.5, Y + 0.1, (zs[j] + zs[j + 1]) * 0.5)
			Geo.box(pav, c, Vector3(xs[i + 1] - xs[i], 0.2, zs[j + 1] - zs[j]))
	Geo.commit(pav, Geo.mat("paving"), self, true, true)
	# bordures de pierre autour des pelouses
	var border := Geo.new_st()
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var c := Vector3(sx * half * 0.62, Y + 0.25, sz * half * 0.66)
			for k: float in [-1.0, 1.0]:
				Geo.box(border, c + Vector3(k * (lw * 0.5 + 0.15), 0, 0), Vector3(0.3, 0.1, ld + 0.6))
				Geo.box(border, c + Vector3(0, 0, k * (ld * 0.5 + 0.15)), Vector3(lw, 0.1, 0.3))
	Geo.commit(border, Geo.mat("stone"), self, true, true)
	# fontaines
	for sx: float in [-1.0, 1.0]:
		_fountain(Vector3(sx * half * 0.62, Y + 0.2, half * 0.08))
	# un musicien de rue joue des percussions près de la fontaine ouest
	Sfx.busker(self, Vector3(-half * 0.62, Y + 1.2, half * 0.08 + 9.0))
	# arbres en alignement autour de la place
	var trees := []
	var n := 10
	for k in n:
		var t := -half + 6.0 + (P - 12.0) * k / (n - 1)
		for p: Vector3 in [Vector3(t, 0, -half + 5.0), Vector3(t, 0, half - 5.0), Vector3(-half + 5.0, 0, t), Vector3(half - 5.0, 0, t)]:
			if absf(p.x) < 9.0 or absf(p.z) < 9.0:
				continue
			trees.append(["hetre", Transform3D(Basis(Vector3.UP, k * 2.1).scaled(Vector3.ONE * 0.72), Vector3(p.x, Y + 0.2, p.z))])
	Trees.make_batch(self, trees, 400.0)
	# bancs (Poly Haven) le long de l'allée qui mène à l'Assemblée, poubelles, lampadaires anciens autour des pelouses
	var items := []
	var body := StaticBody3D.new()
	add_child(body)
	for sx: float in [-1.0, 1.0]:
		for k in 5:
			var z := 40.0 + k * 7.5
			# le dossier du banc est du côté -z du modèle : on le tourne vers l'allée
			items.append(["banc", Transform3D(Basis(Vector3.UP, -sx * PI * 0.5).scaled(Vector3.ONE * 1.35), Vector3(sx * 11.0, Y + 0.2, z))])
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(0.7, 1.1, 1.6)
			cs.shape = bs
			cs.position = Vector3(sx * 11.0, Y + 0.75, z)
			body.add_child(cs)
			if k % 2 == 1:
				items.append(["poubelle", Transform3D(Basis(Vector3.UP, sx).scaled(Vector3.ONE * 0.85), Vector3(sx * 11.2, Y + 0.2, z + 3.6))])
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var c := Vector3(sx * half * 0.62, Y + 0.2, sz * half * 0.66)
			for cx: float in [-1.0, 1.0]:
				for cz: float in [-1.0, 1.0]:
					var lp := c + Vector3(cx * (lw * 0.5 + 1.2), 0, cz * (ld * 0.5 + 1.2))
					if absf(lp.x) < 32.0 and absf(lp.z) < 36.0:
						continue          # contre le soubassement de l'Assemblée
					items.append(["lampadaire_ancien", Transform3D(Basis(Vector3.UP, atan2(-cx, -cz)).scaled(Vector3.ONE * 1.15), lp)])
					var lc := CollisionShape3D.new()
					var cyl := CylinderShape3D.new()
					cyl.radius = 0.2
					cyl.height = 4.4
					lc.shape = cyl
					lc.position = lp + Vector3(0, 2.2, 0)
					body.add_child(lc)
	Props.batch(self, items, 400.0)


func _fountain(c: Vector3) -> void:
	var st := Geo.new_st()
	Geo.cylinder(st, c, 6.0, 0.7, 40)
	Geo.commit(st, Geo.mat("stone"), self)
	var w := Geo.new_st()
	Geo.cylinder(w, c + Vector3(0, 0.05, 0), 5.6, 0.55, 40)
	var wm := Geo.commit(w, Geo.mat("water_basin"), self, false)
	var world := get_parent()
	if world.has_method("water_material"):
		wm.material_override = world.water_material(Vector2.ZERO)
	var col := Geo.new_st()
	Geo.cylinder(col, c, 1.0, 2.4, 16, 0.6)
	Geo.cylinder(col, c + Vector3(0, 2.4, 0), 2.2, 0.3, 24)
	Geo.commit(col, Geo.mat("stone"), self)
	var jet := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 8.0
	pm.initial_velocity_min = 6.0
	pm.initial_velocity_max = 7.0
	pm.gravity = Vector3(0, -9.8, 0)
	pm.scale_min = 0.15
	pm.scale_max = 0.3
	pm.color = Color(0.85, 0.93, 1.0, 0.7)
	jet.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(0.5, 0.5)
	var qmat := StandardMaterial3D.new()
	qmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qmat.vertex_color_use_as_albedo = true
	qmat.albedo_texture = _dot()
	qm.material = qmat
	jet.draw_pass_1 = qm
	jet.amount = 240
	jet.lifetime = 1.6
	jet.position = c + Vector3(0, 2.7, 0)
	add_child(jet)


func _dot() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 32
	t.height = 32
	return t
