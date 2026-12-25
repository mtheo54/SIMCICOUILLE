class_name Camp
extends Node3D
## Un camp de clan dans le monde : sa grande bannière et ses bâtiments. Seul ce qui a changé est refait.

var _monde: Node
var _pieces := {}                        # « genre x z angle » -> nœud
var _mat: Node3D
var _ou := []
var _vu := ""


func montrer(m: Node, c: Dictionary, _cl: Node) -> void:
	_monde = m
	if _ou != c.p:
		for n in _pieces.values():
			n.queue_free()
		_pieces.clear()
		_ou = (c.p as Array).duplicate()
	visible = not _ou.is_empty()
	var vu := "%s%d%s" % [c.blason, c.teinte, _ou]
	if vu != _vu:
		_vu = vu
		if _mat:
			_mat.queue_free()
			_mat = null
		if visible:
			_mat = banniere(c, 9.0)
			add_child(_mat)
			var y := _bas(Vector2(_ou[0], _ou[1]), 1.5)
			_mat.position = Vector3(_ou[0], y, _ou[1])
	if not visible:
		return
	var voulus := {}
	for b in c.batis:
		voulus["%s %.2f %.2f %.2f" % b] = b
	for k in _pieces.keys():
		if not voulus.has(k):
			_pieces[k].queue_free()
			_pieces.erase(k)
	for k in voulus:
		if not _pieces.has(k):
			var b: Array = voulus[k]
			var p := Vector2(_ou[0] + b[1], _ou[1] + b[2])
			var r: Rect2 = Reseau.clans.taille(b[0])
			_pieces[k] = poser(m, self, b, Vector3(p.x, _bas(p, r.size.length() * 0.4), p.y), c)


## Le point le plus bas sous une base : rien ne flotte
func _bas(p: Vector2, r: float) -> float:
	var y: float = _monde.gen.hauteur(p.x, p.y)
	var bas := y
	for i in 6:
		var q := p + Vector2.from_angle(i * TAU / 6.0) * r
		bas = minf(bas, _monde.gen.hauteur(q.x, q.y))
	return maxf(bas, y - 1.2) - 0.05


static func poser(m: Node, parent: Node3D, b: Array, p: Vector3, c: Dictionary) -> Node3D:
	var f: Dictionary = Clans.BATIS[b[0]]
	var n: Node3D
	if f.modele == "_etendard":
		n = banniere(c, 4.2)
		m._decor.add_child(n)
		n.position = p
		n.rotation.y = b[3]
	else:
		n = m.poser(f.modele, p, b[3], f.ech)
	if n.get_parent() != parent:
		n.reparent(parent)
	if b[0] == "lanterne":
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.75, 0.4)
		o.light_energy = 1.4
		o.omni_range = 8.0
		o.distance_fade_enabled = true
		o.distance_fade_begin = 50.0
		n.add_child(o)
		o.position = Vector3(0.7, 2.4, 0)
	if b[0] == "tour":                          # la guetteuse porte les couleurs
		var e := banniere(c, 3.4, false)
		n.add_child(e)
		e.scale = Vector3.ONE / float(f.ech)
		e.position = Vector3(0, 17.6, 0)
	return n


## Une hampe, une traverse, un tissu à la couleur du clan et son signe des deux côtés
static func banniere(c: Dictionary, h: float, solide := true) -> Node3D:
	var n := Node3D.new()
	var k := h / 9.0
	var bois := StandardMaterial3D.new()
	bois.albedo_color = Color(0.34, 0.21, 0.12)
	var or_ := StandardMaterial3D.new()
	or_.albedo_color = Color(0.95, 0.72, 0.22)
	for x in [[_cyl(0.13 * k + 0.03, h), bois, Vector3(0, h * 0.5, 0), Vector3.ZERO], [_cyl(0.07 * k + 0.02, 3.3 * k), bois, Vector3(0, h - 0.7 * k, 0.16 * k), Vector3(0, 0, PI * 0.5)], [_boule(0.28 * k), or_, Vector3(0, h + 0.1 * k, 0), Vector3.ZERO]]:
		var mi := MeshInstance3D.new()
		mi.mesh = x[0]
		mi.material_override = Toon._toon(x[1], x[0], 0.02, false, true)
		mi.position = x[2]
		mi.rotation = x[3]
		n.add_child(mi)
	var l := 2.7 * k
	var long := 5.2 * k
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 10:
		for i in 4:
			var q := []
			for d: Array in [[0, 0], [1, 0], [0, 1], [1, 1]]:
				var u := (i + int(d[0])) / 4.0
				var v := (j + int(d[1])) / 10.0
				var bas := long * v
				if j + d[1] == 10:                # le bas est découpé en deux pointes
					bas -= (1.0 - absf(u - 0.5) * 2.0) * 0.9 * k
				q.append(Vector3((u - 0.5) * l, -bas, 0))
			for t in [q[0], q[1], q[2], q[1], q[3], q[2]]:
				st.set_normal(Vector3.BACK)
				st.add_vertex(t)
	var tissu := MeshInstance3D.new()
	tissu.mesh = st.commit()
	tissu.position = Vector3(0, h - 0.75 * k, 0.24 * k)
	tissu.material_override = _drap(Blason.couleur(c.teinte))
	n.add_child(tissu)
	for s in [1.0, -1.0]:
		var g := MeshInstance3D.new()
		g.mesh = Blason.maille(c.blason)
		g.material_override = _drap(Blason.encre(c.teinte))
		g.scale = Vector3(s, 1, 1) * 0.92 * k
		g.position = Vector3(0, h - 2.6 * k, 0.24 * k + s * 0.05)
		(g.material_override as ShaderMaterial).set_shader_parameter("force", 0.0)
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(g)
	(tissu.material_override as ShaderMaterial).set_shader_parameter("force", 0.45 * minf(k, 1.0))
	if solide:
		var corps := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var cy := CylinderShape3D.new()
		cy.radius = 0.22
		cy.height = h
		cs.shape = cy
		cs.position.y = h * 0.5
		corps.add_child(cs)
		n.add_child(corps)
	return n


static func _drap(c: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/drapeau.gdshader")
	m.set_shader_parameter("couleur", c)
	return m


static func _cyl(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r * 0.85
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 8
	c.rings = 0
	return c


static func _boule(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 8
	s.rings = 4
	return s
