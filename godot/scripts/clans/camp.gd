class_name Camp
extends Node3D
## Un camp de clan dans le monde : sa grande bannière et ses bâtiments. Seul ce qui a changé est refait.

var _monde: Node
var _pieces := {}                        # « genre x z angle » -> nœud
var _mat: Node3D
var _ou := []
var _vu := ""
var _gens: Array = []                    # Habitant

const MOTS := ["Bonjour, chef.", "Il manque un banc, ici.", "Mon toit ne fuit plus !", "On dit que le moulin tourne la nuit.", "Tu as vu la vue ?", "Ça pousse, ça pousse."]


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
			_pieces[k] = poser(m, self, b, Vector3(p.x, _bas(p, r.size.length() * 0.4) if not Clans.BATIS[b[0]].has("trait") else m.gen.hauteur(p.x, p.y), p.y), c, m.gen.hauteur)
	_peupler(c)


## Les habitants du village : ils vont et viennent sur les chemins, ou entre leur porte et la bannière. Six au plus se voient.
func _peupler(c: Dictionary) -> void:
	var n := mini(int(ceilf(int(Clans.bilan(c).hab) / 3.0)), 6)
	while _gens.size() > n:
		(_gens.pop_back() as Node).queue_free()
	while _gens.size() < n:
		var i := _gens.size()
		var h := Habitant.new().preparer("villageois%d" % i, {"nom": "", "modele": ["passante", "marchande", "paysanne", "odilon", "fillette", "maud"][i], "couleur": Blason.couleur(c.teinte), "voix": 230.0 + i * 40, "mots": MOTS}, _monde.gen)
		add_child(h)
		h.vitesse = 0.9 + 0.12 * i
		_gens.append(h)
	var o := Vector2(_ou[0], _ou[1])
	var routes: Array = (c.batis as Array).filter(func(b: Array) -> bool: return b[0] in ["chemin", "place"])
	var portes: Array = (c.batis as Array).filter(func(b: Array) -> bool: return Clans.BATIS[b[0]].has("hab"))
	for i in _gens.size():
		var h: Habitant = _gens[i]
		var t := _trajet(routes, i, o)
		if t.is_empty():
			var b: Array = portes[i % portes.size()]
			var v := Vector2(b[1], b[2])
			t = [o + v.normalized() * 2.5, o + v.normalized() * maxf(v.length() - 6.0, 4.0)]
		if h.trajet != t:
			h.trajet = t
			h._vers = 1
			h.global_position = Vector3(t[0].x, _monde.gen.hauteur(t[0].x, t[0].y), t[0].y)


## La plus longue ligne droite de chemins qui passe par une dalle, une par habitant
func _trajet(routes: Array, i: int, o: Vector2) -> Array:
	if routes.is_empty():
		return []
	var ou := {}
	for b: Array in routes:
		ou[Vector2i(roundi(b[1]), roundi(b[2]))] = true
	var d := Vector2i(roundi(routes[(i * 7) % routes.size()][1]), roundi(routes[(i * 7) % routes.size()][2]))
	var long := 0
	var r := []
	for axe: Vector2i in [Vector2i(4, 0), Vector2i(0, 4)]:
		var a := d
		var b := d
		while ou.has(a - axe):
			a -= axe
		while ou.has(b + axe):
			b += axe
		if (b - a).length_squared() > long:
			long = (b - a).length_squared()
			var cote := Vector2(axe.y, axe.x) * (0.22 if i % 2 else -0.22)
			r = [o + Vector2(a) + cote, o + Vector2(b) + cote]
	return r


func _process(dt: float) -> void:
	if _gens.is_empty() or not visible:
		return
	var h: Vector3 = _monde.heros.global_position
	for g: Habitant in _gens:
		var d := g.global_position.distance_to(h)
		g.visible = d < 110.0 and not _monde.en_bas
		if g.visible:
			g.vivre(dt, _monde.heros, d)


## Le point le plus bas sous une base : rien ne flotte
func _bas(p: Vector2, r: float) -> float:
	var y: float = _monde.gen.hauteur(p.x, p.y)
	var bas := y
	for i in 6:
		var q := p + Vector2.from_angle(i * TAU / 6.0) * r
		bas = minf(bas, _monde.gen.hauteur(q.x, q.y))
	return maxf(bas, y - 1.2) - 0.05


static func poser(m: Node, parent: Node3D, b: Array, p: Vector3, c: Dictionary, sol := Callable()) -> Node3D:
	var f: Dictionary = Clans.BATIS[b[0]]
	var n: Node3D
	if f.modele == "_etendard":
		n = banniere(c, 4.2)
		m._decor.add_child(n)
		n.position = p
		n.rotation.y = b[3]
	elif f.has("sol"):
		n = Node3D.new()
		m._decor.add_child(n)
		n.position = p
		n.rotation.y = b[3]
		n.add_child(fabrique(m, f.modele, n.transform, sol))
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


static func _pate(c: Color, k := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c * k
	m.roughness = 0.9
	return m


## Ce qui n'a pas de modèle : sol(x, z) rend la hauteur du terrain, ou rien si tout est plat
static func fabrique(m: Node, quoi: String, t: Transform3D, sol := Callable()) -> Node3D:
	var n := Node3D.new()
	match quoi:
		"_chemin":
			_nappe(n, 4.0, t, sol, 0.1, func(i: int, j: int) -> Color: return Color(0.86, 0.72, 0.5).darkened(0.07 * float((i * 7 + j * 5) % 4)))
		"_place":
			_nappe(n, 8.0, t, sol, 0.13, func(i: int, j: int) -> Color: return Color(0.8, 0.78, 0.76).darkened(0.08 * float((i * 3 + j * 5) % 4)))
		"_champ":
			_nappe(n, 8.0, t, sol, 0.1, func(i: int, _j: int) -> Color: return Color(0.42, 0.27, 0.16) if i % 2 else Color(0.54, 0.37, 0.2))
			var epi := MultiMesh.new()
			epi.transform_format = MultiMesh.TRANSFORM_3D
			var cy := CylinderMesh.new()
			cy.top_radius = 0.0
			cy.bottom_radius = 0.17
			cy.height = 0.95
			cy.radial_segments = 5
			cy.rings = 0
			epi.mesh = cy
			epi.instance_count = 56
			for k in 56:
				var x := -3.5 + float(k % 4) * 2.0 + 0.5
				var z := -3.4 + float(k / 4) * 0.52
				epi.set_instance_transform(k, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (0.8 + 0.3 * fposmod(k * 0.37, 1.0))), Vector3(x, _haut(t, sol, x, z) + 0.45, z)))
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = epi
			mi.material_override = _pate(Color(0.95, 0.77, 0.28))
			n.add_child(mi)
		"_fontaine":
			var p := _pate(Color(0.72, 0.71, 0.74))
			var eau := _pate(Color(0.25, 0.65, 0.95))
			eau.emission_enabled = true
			eau.emission = Color(0.1, 0.4, 0.7)
			for x: Array in [[2.3, 0.7, 0.35, p], [2.05, 0.1, 0.72, eau], [0.4, 1.6, 0.9, p], [1.0, 0.25, 1.75, p], [0.85, 0.08, 1.9, eau], [0.2, 0.7, 2.2, p]]:
				var cm := _cyl(x[0], x[1])
				cm.radial_segments = 14
				var mi := MeshInstance3D.new()
				mi.mesh = cm
				mi.material_override = x[3]
				mi.position.y = x[2]
				n.add_child(mi)
			_plein(n, 2.2, 1.2)
		"_statue":
			var s := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(2.4, 1.8, 2.4)
			s.mesh = bm
			s.material_override = _pate(Color(0.6, 0.59, 0.62))
			s.position.y = 0.9
			n.add_child(s)
			var a := Acteur.new()
			n.add_child(a)
			a.position.y = 1.8
			a.scale = Vector3.ONE * 1.6
			a.ready.connect(func() -> void:
				a.installer(m.heros.classe)
				a.teindre({"*": Color(0.74, 0.73, 0.76)})
				a.vivre(0.05, Vector3.ZERO, 0.0, true))
			_plein(n, 1.3, 3.0)
	return n


static func _plein(n: Node3D, r: float, h: float) -> void:
	var corps := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = r
	cy.height = h
	cs.shape = cy
	cs.position.y = h * 0.5
	corps.add_child(cs)
	n.add_child(corps)


static func _haut(t: Transform3D, sol: Callable, x: float, z: float) -> float:
	if not sol.is_valid():
		return 0.0
	var q := t * Vector3(x, 0, z)
	return float(sol.call(q.x, q.z)) - t.origin.y


## Une nappe qui épouse le terrain, en carreaux de couleurs voisines
static func _nappe(n: Node3D, cote: float, t: Transform3D, sol: Callable, haut: float, teinte: Callable) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := int(cote)
	for i in k:
		for j in k:
			var c: Color = teinte.call(i, j)
			var q := []
			for d: Array in [[0, 0], [1, 0], [0, 1], [1, 1]]:
				var x := -cote * 0.5 + i + int(d[0])
				var z := -cote * 0.5 + j + int(d[1])
				q.append(Vector3(x, _haut(t, sol, x, z) + haut, z))
			for v: Vector3 in [q[0], q[1], q[2], q[1], q[3], q[2]]:
				st.set_color(c.srgb_to_linear())
				st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/nappe.gdshader")
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)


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
