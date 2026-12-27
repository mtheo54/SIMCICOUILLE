class_name Toon
extends RefCounted
## Passe un modèle en rendu « dessin animé » : remplace ses matériaux par le shader toon (aplats de lumière,
## ombres colorées, reflet de bord, grain de peinture) et lui ajoute un contour noir.
## Un matériau par (matériau d'origine, maillage, réglages) : le contour a besoin du centre de chaque pièce.

static var _cache := {}
static var _lisses := {}
## yeux, joues, bouche : un contour les ferait ressembler à des taches
const SANS_CONTOUR := ["lp_blanc", "lp_rose", "lp_noir", "v_joue", "v_cerne", "v_fil", "v_sourcil", "v_sang",
	"f_reflet", "f_blush", "f_noir", "f_iris", "f_miel"]


## « pixels » : taille des pixels de la texture sale (monstres, armes) ; « seulement » : noms des matériaux concernés
static func appliquer(racine: Node, epaisseur := 0.012, radial := true, ombres := true, pixels := 0.0, seulement := []) -> void:
	for n in racine.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		lisser(mi.mesh)
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			mi.set_surface_override_material(i, _toon(m, mi.mesh, epaisseur, radial, ombres, pixels if seulement.is_empty() or (m and m.resource_name in seulement) else 0.0))


## Contour continu : pour chaque sommet, la moyenne des normales de toutes les faces qui s'y touchent, rangée dans la
## tangente (inutilisée ici, et qui suit les os). Les pièces détachées trop petites (nez, boutons…) reçoivent un
## contour plus fin, réglé par l'alpha des sommets. Une seule fois par maillage.
static func lisser(mesh: Mesh) -> void:
	var am := mesh as ArrayMesh
	if am == null or _lisses.has(am.get_instance_id()):
		return
	_lisses[am.get_instance_id()] = true
	var surfaces := []
	var par_point := {}
	var parent := {}                   # pièces d'un seul tenant (ensembles disjoints de sommets)
	for i in am.get_surface_count():
		var a := am.surface_get_arrays(i)
		var pts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nrm: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		if nrm.size() != pts.size() or am.surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES:
			return
		surfaces.append([a, am.surface_get_material(i), am.surface_get_name(i), am.surface_get_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS])
		for k in pts.size():
			var cle := Vector3i((pts[k] * 2000.0).round())
			if not par_point.has(cle):
				par_point[cle] = [nrm[k]]
				continue
			var l: Array = par_point[cle]
			var connue := false
			for n in l:
				connue = connue or (n as Vector3).dot(nrm[k]) > 0.99
			if not connue:
				l.append(nrm[k])
		var ind: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(pts.size()))
		for k in range(0, ind.size(), 3):
			var r0 := _racine(parent, Vector3i((pts[ind[k]] * 2000.0).round()))
			for q in 2:
				var r1 := _racine(parent, Vector3i((pts[ind[k + 1 + q]] * 2000.0).round()))
				if r1 != r0:
					parent[r1] = r0
	var boites := {}
	for cle in par_point:
		var r := _racine(parent, cle)
		var b: AABB = boites.get(r, AABB(Vector3(cle), Vector3.ZERO))
		boites[r] = b.expand(Vector3(cle))
	for s in surfaces:
		var pts: PackedVector3Array = s[0][Mesh.ARRAY_VERTEX]
		var nrm: PackedVector3Array = s[0][Mesh.ARRAY_NORMAL]
		var tan_ := PackedFloat32Array()
		tan_.resize(pts.size() * 4)
		var coul: PackedColorArray = s[0][Mesh.ARRAY_COLOR] if s[0][Mesh.ARRAY_COLOR] != null else PackedColorArray()
		if coul.size() != pts.size():
			coul.resize(pts.size())
			coul.fill(Color.WHITE)
		for k in pts.size():
			var n := Vector3.ZERO
			for x in par_point[Vector3i((pts[k] * 2000.0).round())]:
				n += x
			n = n.normalized() if n.length() > 0.05 else nrm[k]
			tan_[k * 4] = n.x
			tan_[k * 4 + 1] = n.y
			tan_[k * 4 + 2] = n.z
			tan_[k * 4 + 3] = 1.0
			var taille := (boites[_racine(parent, Vector3i((pts[k] * 2000.0).round()))] as AABB).size.length() / 2000.0
			coul[k].a = clampf(taille / 0.3, 0.12, 1.0)
		s[0][Mesh.ARRAY_TANGENT] = tan_
		s[0][Mesh.ARRAY_COLOR] = coul
	am.shadow_mesh = null              # le maillage d'ombre de l'import ne correspond plus
	am.clear_surfaces()
	for i in surfaces.size():
		var s: Array = surfaces[i]
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s[0], [], {}, s[3])
		am.surface_set_material(i, s[1])
		am.surface_set_name(i, s[2])


static func _racine(parent: Dictionary, c: Vector3i) -> Vector3i:
	while parent.has(c):
		c = parent[c]
	return c


static func _toon(m: Material, mesh: Mesh, epaisseur: float, radial: bool, ombres: bool, pixels := 0.0) -> Material:
	if m == null or not (m is StandardMaterial3D):
		return m
	var cle := [m.get_instance_id(), mesh.get_instance_id(), epaisseur, radial, ombres, pixels]
	if _cache.has(cle):
		return _cache[cle]
	var s := m as StandardMaterial3D
	var t := ShaderMaterial.new()
	t.shader = load("res://shaders/toon.gdshader")
	t.set_shader_parameter("couleur", s.albedo_color)
	t.set_shader_parameter("pixels", 0.0 if s.emission_enabled else pixels)
	t.set_shader_parameter("contraste", float(m.get_meta("contraste", 1.0)) if m else 1.0)
	t.set_shader_parameter("perce", 0.0 if pixels > 0.0 else 1.0)
	t.set_shader_parameter("recoit_ombres", 1.0 if ombres else 0.0)
	if s.albedo_texture:
		if s.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST or s.uv1_triplanar:
			t.set_shader_parameter("tex_px", s.albedo_texture)
			t.set_shader_parameter("triplanar_px", true)
			t.set_shader_parameter("echelle_px", s.uv1_scale.x)
		else:
			t.set_shader_parameter("tex", s.albedo_texture)
		t.set_shader_parameter("a_texture", true)
	if s.emission_enabled:
		t.set_shader_parameter("lueur", s.emission)
		t.set_shader_parameter("force_lueur", s.emission_energy_multiplier * 1.5)
	# les ombres prennent une teinte complémentaire, plus profonde
	var h := s.albedo_color
	t.set_shader_parameter("teinte_ombre", Color.from_hsv(fposmod(h.h + 0.08, 1.0), clampf(h.s + 0.15, 0.0, 1.0), clampf(h.v * 0.75, 0.2, 1.0)).lerp(Color(0.4, 0.3, 0.65), 0.4))
	if not s.emission_enabled and not SANS_CONTOUR.has(s.resource_name):
		var c := ShaderMaterial.new()
		c.shader = load("res://shaders/contour.gdshader")
		c.set_shader_parameter("epaisseur", epaisseur)
		c.set_shader_parameter("perce", 0.0 if pixels > 0.0 else 1.0)
		c.set_shader_parameter("radial", 1.0 if radial else 0.0)
		c.set_shader_parameter("centre", mesh.get_aabb().get_center())
		t.next_pass = c
	_cache[cle] = t
	return t
