class_name Downtown
extends Node3D
## Quartier d'affaires, accolé au sud de la ville dans le prolongement de ses rues : 10 îlots dallés,
## une vingtaine de tours de verre, de bandeaux ou de pierre (retraits successifs, tours rondes, une tour vrillée),
## socles vitrés, toits techniques, héliports, flèche. Plus haut au centre, pour dessiner une ligne d'horizon.
## Toutes les façades tiennent dans un seul maillage (un seul appel de dessin) : le détail vient du shader.

const XS: Array[float] = [-400.0, -240.0, -80.0, 80.0, 240.0, 400.0]
const ZS: Array[float] = [560.0, 720.0, 880.0]
const HEART := Vector2(0.0, 800.0)           # centre de la ligne d'horizon (les tours y sont les plus hautes)
const TINTS := [Color(0.34, 0.55, 0.6), Color(0.24, 0.34, 0.55), Color(0.55, 0.44, 0.3), Color(0.55, 0.58, 0.62),
	Color(0.2, 0.24, 0.27), Color(0.3, 0.48, 0.42)]
const STONES := [Color(0.78, 0.72, 0.62), Color(0.66, 0.6, 0.55), Color(0.82, 0.8, 0.76)]

var Y := Game.CITY_H + City.CURB_H
var rng := RandomNumberGenerator.new()
var facade := Geo.new_st()
var roofs := Geo.new_st()
var metal := Geo.new_st()
var paving := Geo.new_st()
var body := StaticBody3D.new()
var trees := []
var props := []
var count := 0


func build(city: City) -> void:
	rng.seed = 2027
	add_child(body)
	city.street_grid(XS, ZS, ZS[0])
	for i in XS.size() - 1:
		for j in ZS.size() - 1:
			_block(Vector2((XS[i] + XS[i + 1]) * 0.5, (ZS[j] + ZS[j + 1]) * 0.5), i, j)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/tower.gdshader")
	facade.generate_tangents()
	var fm := MeshInstance3D.new()
	fm.name = "Facades"
	fm.mesh = facade.commit()
	fm.material_override = mat
	add_child(fm)
	Geo.commit(roofs, Geo.mat("concrete"), self)
	Geo.commit(metal, Geo.mat("metal_dark"), self)
	Geo.commit(paving, Geo.mat("stone"), self, false)
	Trees.make_batch(self, trees, 400.0)
	Props.batch(self, props, 300.0)
	print("Quartier d'affaires : %d tours" % count)


# ---------------------------------------------------------------- îlots
func _block(c: Vector2, i: int, j: int) -> void:
	var half := Game.PLOT * 0.5          # l'îlot dallé va jusqu'au bord extérieur des trottoirs
	Geo.box(paving, Vector3(c.x, Y, c.y), Vector3(Game.PLOT, 0.0, Game.PLOT), true)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(Game.PLOT, 1.0, Game.PLOT)
	cs.shape = bs
	cs.position = Vector3(c.x, Y - 0.5, c.y)
	body.add_child(cs)
	var f := 1.0 - clampf(c.distance_to(HEART) / 470.0, 0.0, 1.0)
	var hmax := lerpf(95.0, 260.0, f * f * (3.0 - 2.0 * f))
	if j == 0:
		hmax *= 0.62          # la rangée qui touche la ville reste plus basse : la ligne d'horizon monte vers le sud
	var foot: Array[Rect2] = []
	if i == 2 and j == 1:
		# la tour emblème : vrillée, 330 m, flèche comprise
		_podium(c, Vector2(92, 70), 12.0)
		_twist(c, 46.0, 300.0)
		foot.append(Rect2(c - Vector2(46, 35), Vector2(92, 70)))
	else:
		var layout := rng.randi() % 3
		if layout == 0:
			var w := rng.randf_range(40, 54)
			var d := rng.randf_range(36, 50)
			_podium(c, Vector2(w + 30, d + 24), rng.randf_range(8, 14))
			_tower(c, Vector2(w, d), hmax * rng.randf_range(0.8, 1.0))
			foot.append(Rect2(c - Vector2(w + 30, d + 24) * 0.5, Vector2(w + 30, d + 24)))
		else:
			var n := 2 if layout == 1 else 3
			var spots := [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1)]
			for a in range(spots.size() - 1, 0, -1):     # mélange reproductible (même ville à chaque lancement)
				var b := rng.randi() % (a + 1)
				var tmp: Vector2 = spots[a]
				spots[a] = spots[b]
				spots[b] = tmp
			for k in n:
				var w := rng.randf_range(28, 40)
				var d := rng.randf_range(26, 38)
				var p := c + (spots[k] as Vector2) * (half - 12.0 - maxf(w, d) * 0.5) * Vector2(rng.randf_range(0.75, 1.0), rng.randf_range(0.75, 1.0))
				_tower(p, Vector2(w, d), hmax * rng.randf_range(0.45, 0.95) * (1.0 if k == 0 else 0.8))
				foot.append(Rect2(p - Vector2(w, d) * 0.5, Vector2(w, d)))
	_greenery(c, foot)


## Arbres en alignements et bancs sur la dalle, hors des emprises des tours.
func _greenery(c: Vector2, foot: Array[Rect2]) -> void:
	var half := Game.PLOT * 0.5 - 7.0
	var x := -half
	while x <= half:
		var z := -half
		while z <= half:
			var p := c + Vector2(x, z)
			var free := true
			for r: Rect2 in foot:
				if r.grow(5.0).has_point(p):
					free = false
					break
			var edge := absf(x) > half - 2.0 or absf(z) > half - 2.0
			if free and (edge or rng.randf() < 0.3):
				var sp := "hetre" if rng.randf() < 0.4 else "jeune"
				var sc := rng.randf_range(0.55, 0.7) if sp == "hetre" else rng.randf_range(0.85, 1.1)
				trees.append([sp, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), Vector3(p.x, Y, p.y))])
				if not edge and rng.randf() < 0.35:
					props.append(["banc", Transform3D(Basis(Vector3.UP, rng.randi() % 4 * PI * 0.5).scaled(Vector3.ONE * 1.3), Vector3(p.x + 2.2, Y, p.y))])
			z += 11.0
		x += 11.0


# ---------------------------------------------------------------- tours
func _style() -> Array:
	var r := rng.randf()
	if r < 0.7:
		return [TINTS[rng.randi() % TINTS.size()], 0.0]
	if r < 0.88:
		return [TINTS[rng.randi() % TINTS.size()], 0.5]
	return [STONES[rng.randi() % STONES.size()], 1.0]


## Socle vitré (commerces, halls) sur lequel se posent les grandes tours.
func _podium(c: Vector2, size: Vector2, h: float) -> void:
	var ring := _rect_ring(size.x, size.y, 3.0)
	var tint: Color = TINTS[rng.randi() % TINTS.size()]
	_prism(Vector3(c.x, Y, c.y), ring, ring, 0.0, h, false, tint, 0.0, rng.randf_range(0.05, 1.0), h)
	_cap(roofs, Vector3(c.x, Y + h, c.y), ring)
	_parapet(Vector3(c.x, Y + h, c.y), ring, 1.1)
	_collide_box(Vector3(c.x, Y + h * 0.5, c.y), Vector3(size.x, h, size.y))


## Tour à retraits successifs (rectangle à pans coupés), ou tour ronde.
func _tower(c: Vector2, size: Vector2, h: float) -> void:
	count += 1
	var st: Array = _style()
	var tint: Color = st[0]
	var style: float = st[1]
	var sd := rng.randf_range(0.05, 1.0)
	var is_round := style < 0.75 and rng.randf() < 0.22
	var tiers := 1 if h < 90.0 else (2 if h < 170.0 else 3)
	var base := Vector3(c.x, Y, c.y)
	var y0 := 0.0
	var w := size.x
	var d := size.y
	var ch := rng.randf_range(0.0, 0.22) * minf(w, d)
	var shares: Array = [1.0] if tiers == 1 else ([0.62, 0.38] if tiers == 2 else [0.5, 0.3, 0.2])
	for t in tiers:
		var th: float = h * float(shares[t])
		var ring := _circle_ring(minf(w, d) * 0.5, 28) if is_round else _rect_ring(w, d, ch)
		_prism(base, ring, ring, y0, y0 + th, is_round, tint, style, sd, 7.6 if t == 0 else 0.0)
		_cap(roofs, base + Vector3(0, y0 + th, 0), ring)
		_parapet(base + Vector3(0, y0 + th, 0), ring, 1.3)
		if is_round:
			var cs := CollisionShape3D.new()
			var cyl := CylinderShape3D.new()
			cyl.radius = minf(w, d) * 0.5
			cyl.height = th
			cs.shape = cyl
			cs.position = base + Vector3(0, y0 + th * 0.5, 0)
			body.add_child(cs)
		else:
			_collide_box(base + Vector3(0, y0 + th * 0.5, 0), Vector3(w, th, d))
		y0 += th
		w *= rng.randf_range(0.7, 0.82)
		d *= rng.randf_range(0.7, 0.82)
	_rooftop(base + Vector3(0, y0, 0), Vector2(w, d) / 0.76, h)


## Tour vrillée : chaque tronçon de quatre étages tourne un peu, la section s'affine vers le haut.
func _twist(c: Vector2, size: float, h: float) -> void:
	count += 1
	var base := Vector3(c.x, Y, c.y)
	var seg := 15.2
	var n := int(h / seg)
	var turn := deg_to_rad(95.0)
	var tint := Color(0.3, 0.5, 0.58)
	for k in n:
		var a0 := turn * k / n
		var a1 := turn * (k + 1) / n
		var s0 := lerpf(1.0, 0.72, float(k) / n)
		var s1 := lerpf(1.0, 0.72, float(k + 1) / n)
		var r0 := _xform(_rect_ring(size, size, size * 0.22), a0, s0)
		var r1 := _xform(_rect_ring(size, size, size * 0.22), a1, s1)
		_prism(base, r0, r1, k * seg, (k + 1) * seg, false, tint, 0.0, 0.61, 7.6 if k == 0 else 0.0)
		if k == n - 1:
			_cap(roofs, base + Vector3(0, n * seg, 0), r1)
			_parapet(base + Vector3(0, n * seg, 0), r1, 2.0)
	_collide_box(base + Vector3(0, n * seg * 0.5, 0), Vector3(size, n * seg, size))
	# couronne et flèche
	var top := base + Vector3(0, n * seg, 0)
	Geo.cylinder(metal, top, size * 0.22, 6.0, 16, size * 0.18)
	Geo.cylinder(metal, top + Vector3(0, 6.0, 0), 1.4, 34.0, 10, 0.25)


## Équipements de toit : locaux techniques, climatiseurs, antenne ou héliport.
func _rooftop(top: Vector3, size: Vector2, h: float) -> void:
	var k := rng.randi() % 3
	for i in 3 + rng.randi() % 4:
		var p := top + Vector3(rng.randf_range(-0.3, 0.3) * size.x, 0, rng.randf_range(-0.3, 0.3) * size.y)
		var s := Vector3(rng.randf_range(2.5, 7.0), rng.randf_range(1.5, 4.0), rng.randf_range(2.5, 6.0))
		Geo.box(metal if i % 2 == 0 else roofs, p + Vector3(0, s.y * 0.5, 0), s)
	if h > 150.0 and k == 0:
		Geo.cylinder(metal, top, 0.6, h * 0.12, 8, 0.15)
	elif k == 1 and minf(size.x, size.y) > 22.0:
		# héliport : plateforme ronde sur pilotis, marquage clair
		var r := minf(size.x, size.y) * 0.32
		Geo.cylinder(metal, top + Vector3(0, 2.0, 0), r, 0.4, 24)
		Geo.cylinder(roofs, top + Vector3(0, 2.4, 0), r * 0.7, 0.04, 24, r * 0.7)
		Geo.box(roofs, top + Vector3(-r * 0.2, 2.46, 0), Vector3(0.9, 0.04, r * 0.8))
		Geo.box(roofs, top + Vector3(r * 0.2, 2.46, 0), Vector3(0.9, 0.04, r * 0.8))
		Geo.box(roofs, top + Vector3(0, 2.46, 0), Vector3(r * 0.4, 0.04, 0.9))
		for a in 4:
			var q := top + Vector3(cos(a * PI * 0.5 + 0.7), 0, sin(a * PI * 0.5 + 0.7)) * r * 0.6
			Geo.cylinder(metal, q, 0.3, 2.0, 6)


# ---------------------------------------------------------------- géométrie
func _rect_ring(w: float, d: float, ch: float) -> PackedVector2Array:
	var hw := w * 0.5
	var hd := d * 0.5
	var c := clampf(ch, 0.0, minf(hw, hd) * 0.9)
	if c < 0.5:
		return PackedVector2Array([Vector2(-hw, -hd), Vector2(hw, -hd), Vector2(hw, hd), Vector2(-hw, hd)])
	return PackedVector2Array([Vector2(-hw + c, -hd), Vector2(hw - c, -hd), Vector2(hw, -hd + c), Vector2(hw, hd - c),
		Vector2(hw - c, hd), Vector2(-hw + c, hd), Vector2(-hw, hd - c), Vector2(-hw, -hd + c)])


func _circle_ring(r: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		out.append(Vector2(cos(a), sin(a)) * r)
	return out


func _xform(ring: PackedVector2Array, ang: float, sc: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in ring:
		out.append(p.rotated(ang) * sc)
	return out


## Murs d'un prisme entre deux sections (même nombre de sommets) : UV en mètres pour le shader de façade.
func _prism(base: Vector3, bot: PackedVector2Array, top: PackedVector2Array, y0: float, y1: float, smooth: bool,
		tint: Color, style: float, sd: float, lobby: float) -> void:
	var col := Color(tint.r, tint.g, tint.b, style)
	var uv2 := Vector2(sd, lobby)
	var n := bot.size()
	var u := 0.0
	for k in n:
		var a := bot[k]
		var b := bot[(k + 1) % n]
		var ta := top[k]
		var tb := top[(k + 1) % n]
		var p0 := base + Vector3(a.x, y0, a.y)
		var p1 := base + Vector3(b.x, y0, b.y)
		var p2 := base + Vector3(tb.x, y1, tb.y)
		var p3 := base + Vector3(ta.x, y1, ta.y)
		var L := a.distance_to(b)
		var fn := (p1 - p0).cross(p3 - p0).normalized()
		if fn.dot(Vector3(a.x + b.x, 0, a.y + b.y)) < 0.0:
			fn = -fn
		var n0 := Vector3(a.x, 0, a.y).normalized() if smooth else fn
		var n1 := Vector3(b.x, 0, b.y).normalized() if smooth else fn
		var uvs := [Vector2(u, y0), Vector2(u + L, y0), Vector2(u + L, y1), Vector2(u, y1)]
		Geo.tri(facade, [p0, p1, p2], [n0, n1, n1], [uvs[0], uvs[1], uvs[2]], uv2, col, true)
		Geo.tri(facade, [p0, p2, p3], [n0, n1, n0], [uvs[0], uvs[2], uvs[3]], uv2, col, true)
		u += L


func _cap(st: SurfaceTool, c: Vector3, ring: PackedVector2Array) -> void:
	var n := ring.size()
	for k in n:
		var a := ring[k]
		var b := ring[(k + 1) % n]
		var up := Vector3.UP
		Geo.tri(st, [c, c + Vector3(a.x, 0, a.y), c + Vector3(b.x, 0, b.y)], [up, up, up],
			[Vector2(c.x, c.z) * 0.25, Vector2(c.x + a.x, c.z + a.y) * 0.25, Vector2(c.x + b.x, c.z + b.y) * 0.25])


## Acrotère : petit muret métallique au bord du toit.
func _parapet(c: Vector3, ring: PackedVector2Array, h: float) -> void:
	var n := ring.size()
	for k in n:
		var a := ring[k]
		var b := ring[(k + 1) % n]
		var p0 := c + Vector3(a.x, 0, a.y)
		var p1 := c + Vector3(b.x, 0, b.y)
		var out := Vector3(a.x + b.x, 0, a.y + b.y).normalized()
		Geo.quad(metal, [p0, p1, p1 + Vector3(0, h, 0), p0 + Vector3(0, h, 0)], out, [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		Geo.quad(metal, [p0 + Vector3(0, h, 0), p1 + Vector3(0, h, 0), p1 + Vector3(0, h, 0) - out * 0.35, p0 + Vector3(0, h, 0) - out * 0.35],
			Vector3.UP, [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])


func _collide_box(c: Vector3, s: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = s
	cs.shape = bs
	cs.position = c
	body.add_child(cs)
