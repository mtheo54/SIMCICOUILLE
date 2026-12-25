class_name Leger
extends RefCounted
## Formes allégées : Godot simplifie seul un objet lointain, mais pas ceux d'un MultiMesh (un seul niveau de détail pour tout le lot,
## celui du plus proche). Ici on ressort de l'import une version simplifiée, à mettre dans un lot à part pour ce qui est loin.

static var _faites := {}


## Le même maillage avec au plus « part » de ses triangles (ou ce que l'import a de plus proche) ; lui-même s'il n'a rien de plus léger
static func maille(m: Mesh, part := 0.12) -> Mesh:
	var am := m as ArrayMesh
	if am == null:
		return m
	var cle := [am.get_rid(), part]
	if _faites.has(cle):
		return _faites[cle]
	var r := ArrayMesh.new()
	var gagne := false
	for i in am.get_surface_count():
		var a := am.surface_get_arrays(i)
		var mat := am.surface_get_material(i)
		var fmt := am.surface_get_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		if am.surface_get_primitive_type(i) == Mesh.PRIMITIVE_TRIANGLES and a[Mesh.ARRAY_INDEX] != null:
			var voulu := int((a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() * part)
			var court := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() <= 65536
			var pris := PackedInt32Array()
			for l in RenderingServer.mesh_get_surface(am.get_rid(), i).get("lods", []):      # du plus fin au plus simple
				pris = _indices(l.index_data, court)
				if pris.size() <= voulu:
					break
			if pris.size() >= 3 and pris.size() < (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size():
				_reduire(a, pris)
				gagne = true
		r.add_surface_from_arrays(am.surface_get_primitive_type(i), a, [], {}, fmt)
		r.surface_set_material(i, mat)
	_faites[cle] = r if gagne else m
	return _faites[cle]


static func _indices(o: PackedByteArray, court: bool) -> PackedInt32Array:
	if not court:
		return o.to_int32_array()
	var r := PackedInt32Array()
	r.resize(o.size() / 2)
	for k in r.size():
		r[k] = o.decode_u16(k * 2)
	return r


## Ne garde que les sommets encore utiles : la carte graphique n'a plus les autres à lire
static func _reduire(a: Array, ind: PackedInt32Array) -> void:
	var n := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var neuf := {}
	var garde := PackedInt32Array()
	for k in ind.size():
		if not neuf.has(ind[k]):
			neuf[ind[k]] = garde.size()
			garde.append(ind[k])
		ind[k] = neuf[ind[k]]
	for t in Mesh.ARRAY_MAX:
		if t == Mesh.ARRAY_INDEX or a[t] == null:
			continue
		var pas: int = a[t].size() / n
		var s = a[t].duplicate()
		s.resize(garde.size() * pas)
		for k in garde.size():
			for q in pas:
				s[k * pas + q] = a[t][garde[k] * pas + q]
		a[t] = s
	a[Mesh.ARRAY_INDEX] = ind


## Fond des objets immobiles en quelques gros maillages, un par case du terrain : la carte reçoit un seul ordre de dessin au lieu de
## dizaines. Les matières « dessin animé » unies deviennent une seule matière : leurs couleurs passent dans les sommets.
## Les objets restent en place, cachés : leurs collisions et leurs repères servent toujours.
class Fonte:
	static var _pretes := {}              # surface d'un maillage → tableaux déjà teintés
	static var _commune: ShaderMaterial
	static var _trait := {}               # épaisseur → contour
	var cote := 40.0
	var _lieux := {}                      # case → son centre
	var _cases := {}                      # case → matière → [sommets, normales, tangentes, couleurs, ombres, uv, indices, trait]

	func ajouter(mi: MeshInstance3D, base: Transform3D) -> void:
		var t := base * mi.global_transform
		var c := Vector2i(floori(t.origin.x / cote), floori(t.origin.z / cote))
		if not _cases.has(c):
			_cases[c] = {}
			_lieux[c] = Vector3((c.x + 0.5) * cote, t.origin.y, (c.y + 0.5) * cote)
		var o: Vector3 = _lieux[c]
		t.origin -= o
		var tourne := Transform3D(t.basis.orthonormalized(), Vector3.ZERO)
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i)
			var p := _preparer(mi.mesh, i, mat)
			var cle: Variant = mat if p[7] else null
			if not _cases[c].has(cle):
				_cases[c][cle] = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedFloat32Array(), PackedVector2Array(), PackedInt32Array(), p[8]]
			var l: Array = _cases[c][cle]
			var n: int = l[0].size()
			l[0].append_array(t * (p[0] as PackedVector3Array))
			l[1].append_array(tourne * (p[1] as PackedVector3Array))
			l[2].append_array(tourne * (p[2] as PackedVector3Array))
			l[3].append_array(p[3])
			l[4].append_array(p[4])
			l[5].append_array(p[5])
			var ind: PackedInt32Array = (p[6] as PackedInt32Array).duplicate()
			for k in ind.size():
				ind[k] += n
			l[6].append_array(ind)
		mi.visible = false

	## [sommets, normales, normales du contour, couleurs, teintes d'ombre, uv, indices, matière à part, épaisseur du contour (0 : aucun)]
	static func _preparer(m: Mesh, i: int, mat: Material) -> Array:
		var cle := [m.get_instance_id(), i, mat.get_instance_id()]
		if _pretes.has(cle):
			return _pretes[cle]
		var a := m.surface_get_arrays(i)
		var n: int = a[Mesh.ARRAY_VERTEX].size()
		var s := mat as ShaderMaterial
		var toon: bool = s != null and s.shader.resource_path.ends_with("/toon.gdshader")
		var a_part: bool = not toon or s.get_shader_parameter("a_texture") == true or float(s.get_shader_parameter("force_lueur") if s.get_shader_parameter("force_lueur") != null else 0.0) > 0.0
		var tr := 0.0
		if s and s.next_pass is ShaderMaterial:
			tr = float((s.next_pass as ShaderMaterial).get_shader_parameter("epaisseur"))
		var ta := PackedVector3Array()
		ta.resize(n)
		var co: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		if co.size() != n:
			co.resize(n)
			co.fill(Color.WHITE)
		var om := PackedFloat32Array()
		om.resize(n * 3)
		var c0 := Color.WHITE
		var c1 := Color.WHITE
		if not a_part:
			c0 = Color(s.get_shader_parameter("couleur")).srgb_to_linear()
			c1 = Color(s.get_shader_parameter("teinte_ombre")).srgb_to_linear()
		for k in n:
			if a[Mesh.ARRAY_TANGENT] != null:
				ta[k] = Vector3(a[Mesh.ARRAY_TANGENT][k * 4], a[Mesh.ARRAY_TANGENT][k * 4 + 1], a[Mesh.ARRAY_TANGENT][k * 4 + 2])
			if not a_part:                # racine carrée : huit bits par couleur, et les sombres gardent leurs nuances
				co[k] = Color(sqrt(co[k].r * c0.r), sqrt(co[k].g * c0.g), sqrt(co[k].b * c0.b), co[k].a)
				om[k * 3] = c1.r
				om[k * 3 + 1] = c1.g
				om[k * 3 + 2] = c1.b
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		uv.resize(n)
		var ind: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(n))
		_pretes[cle] = [a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], ta, co, om, uv, ind, a_part, tr]
		return _pretes[cle]

	## Rend les contours, dont la portée se règle avec la qualité
	func finir(parent: Node3D) -> Array[MeshInstance3D]:
		if _commune == null:
			_commune = ShaderMaterial.new()
			_commune.shader = load("res://shaders/toon.gdshader")
			_commune.set_shader_parameter("fondu", true)
		var traits: Array[MeshInstance3D] = []
		for c in _cases:
			var plein := ArrayMesh.new()
			var bord := ArrayMesh.new()
			for mat in _cases[c]:
				var l: Array = _cases[c][mat]
				var a := []
				a.resize(Mesh.ARRAY_MAX)
				a[Mesh.ARRAY_VERTEX] = l[0]
				a[Mesh.ARRAY_NORMAL] = l[1]
				var ta := PackedFloat32Array()
				ta.resize(l[2].size() * 4)
				for k in l[2].size():
					ta[k * 4] = l[2][k].x
					ta[k * 4 + 1] = l[2][k].y
					ta[k * 4 + 2] = l[2][k].z
					ta[k * 4 + 3] = 1.0
				a[Mesh.ARRAY_TANGENT] = ta
				a[Mesh.ARRAY_COLOR] = l[3]
				a[Mesh.ARRAY_TEX_UV] = l[5]
				a[Mesh.ARRAY_INDEX] = l[6]
				if l[7] > 0.0:
					bord.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
					bord.surface_set_material(bord.get_surface_count() - 1, _contour(l[7]))
				if mat == null:
					a[Mesh.ARRAY_CUSTOM0] = l[4]
				plein.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) if mat == null else 0)
				plein.surface_set_material(plein.get_surface_count() - 1, _commune if mat == null else _sans_trait(mat))
			for m in [plein, bord]:
				if m.get_surface_count() == 0:
					continue
				var mi := MeshInstance3D.new()
				mi.mesh = m
				mi.position = _lieux[c]
				parent.add_child(mi)
				if m == bord:
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					traits.append(mi)
		return traits

	static func _contour(e: float) -> ShaderMaterial:
		if not _trait.has(e):
			var c := ShaderMaterial.new()
			c.shader = load("res://shaders/contour.gdshader")
			c.set_shader_parameter("epaisseur", e)
			c.set_shader_parameter("radial", 0.0)
			_trait[e] = c
		return _trait[e]

	static func _sans_trait(m: Material) -> Material:
		if m.next_pass == null:
			return m
		var cle := ["nu", m.get_instance_id()]
		if not _pretes.has(cle):
			_pretes[cle] = m.duplicate()
			_pretes[cle].next_pass = null
		return _pretes[cle]
