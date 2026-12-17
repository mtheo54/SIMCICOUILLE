class_name Geo
extends RefCounted
## Petits outils de géométrie (boîtes, dalles, cylindres) et matériaux partagés de la ville.

static var _mats := {}


static func mat(name: String) -> Material:
	if _mats.has(name):
		return _mats[name]
	var m: Material
	match name:
		"road", "road_plain":
			var sm := ShaderMaterial.new()
			sm.shader = load("res://shaders/road.gdshader")
			var g := "res://assets/textures/ground/"
			sm.set_shader_parameter("asph_a", load(g + "asphalt_color.jpg"))
			sm.set_shader_parameter("asph_a_n", load(g + "asphalt_normal.jpg"))
			sm.set_shader_parameter("asph_a_h", load(g + "asphalt_height.jpg"))
			sm.set_shader_parameter("asph_b", load(g + "asphalt_new_color.jpg"))
			sm.set_shader_parameter("asph_b_n", load(g + "asphalt_new_normal.jpg"))
			sm.set_shader_parameter("asph_c", load(g + "asphalt_old_color.jpg"))
			sm.set_shader_parameter("noise_tex", noise_tex())
			sm.set_shader_parameter("crack_tex", crack_tex())
			if name == "road_plain":
				sm.set_shader_parameter("lanes", 0.0)
				sm.set_shader_parameter("crosswalk", 0.0)
				sm.set_shader_parameter("width", 6.0)
				sm.set_shader_parameter("puddles", 0.0)
			else:
				sm.set_shader_parameter("width", City.ROAD_W - 2.0 * City.GUTTER)
			m = sm
		"paving":
			m = _paving("cobble", 0.45, 0.035, 0.0, Color(0.95, 0.93, 0.9), 0.6)
		"bricks":
			m = _paving("bricks", 0.5, 0.03, 0.0, Color(0.9, 0.85, 0.82), 0.5)
		"sidewalk":
			m = _paving("concrete", 0.28, 0.006, 1.5, Color(0.86, 0.85, 0.82), 0.7)
		"curb":
			m = _paving("concrete", 0.5, 0.004, 0.0, Color(0.78, 0.77, 0.74), 0.4)
		"gutter":
			m = _paving("concrete", 0.6, 0.004, 0.0, Color(0.6, 0.59, 0.56), 1.0)
		"stone":
			m = _paving("concrete", 0.35, 0.004, 1.2, Color(0.84, 0.8, 0.74), 0.35)
		"gravel":
			m = _std("res://assets/textures/terrain/gravel_alb_h.webp", "res://assets/textures/terrain/gravel_nrm_r.webp", 0.3, Color(0.95, 0.9, 0.82))
		"lawn":
			m = _std("res://assets/textures/terrain/grass_alb_h.webp", "res://assets/textures/terrain/grass_nrm_r.webp", 0.12, Color(0.9, 1.0, 0.85))
		"concrete":
			m = _plain(Color(0.72, 0.71, 0.68), 0.85)
		"marble":
			m = _plain(Color(0.92, 0.9, 0.86), 0.25)
		"metal_dark":
			var sm2 := _plain(Color(0.16, 0.17, 0.19), 0.45)
			sm2.metallic = 0.7
			m = sm2
		"lamp_glow":
			var e := _plain(Color(1.0, 0.92, 0.75), 0.4)
			e.emission_enabled = true
			e.emission = Color(1.0, 0.85, 0.6)
			e.emission_energy_multiplier = 2.5
			m = e
		"hedge":
			var h := _std("res://assets/textures/terrain/grass_alb_h.webp", "res://assets/textures/terrain/grass_nrm_r.webp", 0.6, Color(0.38, 0.55, 0.3))
			h.roughness = 1.0
			m = h
		"copper":
			m = _plain(Color(0.36, 0.6, 0.52), 0.5)
			(m as StandardMaterial3D).metallic = 0.4
		"gold":
			var g := _plain(Color(0.95, 0.72, 0.3), 0.3)
			g.metallic = 1.0
			m = g
		"plaster":
			m = _plain(Color(0.9, 0.84, 0.74), 0.9)
		"carpet":
			m = _plain(Color(0.42, 0.07, 0.1), 1.0)
		"red_seat":
			m = _plain(Color(0.55, 0.08, 0.1), 0.7)
		"wood":
			m = _plain(Color(0.42, 0.27, 0.16), 0.6)
		"water_basin":
			m = _plain(Color(0.2, 0.42, 0.48), 0.05)
		_:
			m = _plain(Color(1, 0, 1), 0.5)
	_mats[name] = m
	return m


static var _noise: NoiseTexture2D
static var _crack: NoiseTexture2D


## Bruit doux sans couture (taches, usure, variations).
static func noise_tex() -> NoiseTexture2D:
	if _noise == null:
		_noise = NoiseTexture2D.new()
		_noise.width = 512
		_noise.height = 512
		_noise.seamless = true
		var fn := FastNoiseLite.new()
		fn.frequency = 0.012
		fn.fractal_octaves = 4
		_noise.noise = fn
	return _noise


## Cellules (distance au bord) : les valeurs proches de 0 dessinent un réseau de fissures.
static func crack_tex() -> NoiseTexture2D:
	if _crack == null:
		_crack = NoiseTexture2D.new()
		_crack.width = 512
		_crack.height = 512
		_crack.seamless = true
		var fn := FastNoiseLite.new()
		fn.noise_type = FastNoiseLite.TYPE_CELLULAR
		fn.frequency = 0.03
		fn.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		fn.fractal_type = FastNoiseLite.FRACTAL_NONE
		fn.domain_warp_enabled = true
		fn.domain_warp_amplitude = 18.0
		_crack.noise = fn
	return _crack


static func _paving(set: String, scale: float, depth: float, slab: float, tint: Color, dirt: float) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/paving.gdshader")
	var g := "res://assets/textures/ground/" + set
	sm.set_shader_parameter("tex", load(g + "_color.jpg"))
	sm.set_shader_parameter("tex_n", load(g + "_normal.jpg"))
	sm.set_shader_parameter("tex_h", load(g + "_height.jpg"))
	sm.set_shader_parameter("tex_r", load(g + "_rough.jpg"))
	sm.set_shader_parameter("noise_tex", noise_tex())
	sm.set_shader_parameter("tex_scale", scale)
	sm.set_shader_parameter("depth", depth)
	sm.set_shader_parameter("slab", slab)
	sm.set_shader_parameter("tint", tint)
	sm.set_shader_parameter("dirt", dirt)
	return sm


static func _plain(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


static func _std(alb: String, nrm: String, uv_scale: float, tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(alb)
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = load(nrm)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * uv_scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


## Triangle orienté : Godot affiche les faces dont les sommets tournent dans le sens horaire vu de face.
## On remet l'ordre d'aplomb d'après la normale voulue, pour ne jamais se tromper.
static func tri(st: SurfaceTool, p: Array, n: Array, uv: Array, uv2 := Vector2.ZERO, col := Color.WHITE, use_col := false) -> void:
	var order := [0, 1, 2]
	var face: Vector3 = (p[1] - p[0]).cross(p[2] - p[0])
	if face.dot(n[0] + n[1] + n[2]) > 0.0:
		order = [0, 2, 1]
	for i in order:
		st.set_normal(n[i])
		st.set_uv(uv[i])
		if uv2 != Vector2.ZERO:
			st.set_uv2(uv2)
		if use_col:
			st.set_color(col)
		st.add_vertex(p[i])


static func quad(st: SurfaceTool, p: Array, n: Vector3, uv: Array, uv2 := Vector2.ZERO) -> void:
	tri(st, [p[0], p[1], p[2]], [n, n, n], [uv[0], uv[1], uv[2]], uv2)
	tri(st, [p[0], p[2], p[3]], [n, n, n], [uv[0], uv[2], uv[3]], uv2)


## Boîte (centre, taille) ajoutée à un SurfaceTool.
static func box(st: SurfaceTool, c: Vector3, s: Vector3, top_only := false) -> void:
	var h := s * 0.5
	var faces := [
		[Vector3.UP, [Vector3(-1, 1, -1), Vector3(1, 1, -1), Vector3(1, 1, 1), Vector3(-1, 1, 1)]],
		[Vector3.DOWN, [Vector3(-1, -1, 1), Vector3(1, -1, 1), Vector3(1, -1, -1), Vector3(-1, -1, -1)]],
		[Vector3.FORWARD, [Vector3(1, -1, -1), Vector3(-1, -1, -1), Vector3(-1, 1, -1), Vector3(1, 1, -1)]],
		[Vector3.BACK, [Vector3(-1, -1, 1), Vector3(1, -1, 1), Vector3(1, 1, 1), Vector3(-1, 1, 1)]],
		[Vector3.LEFT, [Vector3(-1, -1, -1), Vector3(-1, -1, 1), Vector3(-1, 1, 1), Vector3(-1, 1, -1)]],
		[Vector3.RIGHT, [Vector3(1, -1, 1), Vector3(1, -1, -1), Vector3(1, 1, -1), Vector3(1, 1, 1)]],
	]
	for f in faces:
		if top_only and f[0] != Vector3.UP:
			continue
		var p: Array = []
		var uv: Array = []
		for k in f[1]:
			var v: Vector3 = c + k * h
			p.append(v)
			uv.append(Vector2(v.x + v.y, v.z + v.y) * 0.25)
		quad(st, p, f[0], uv)


## Dalle de route : rectangle orienté (centre, direction, largeur, longueur) avec UV de marquage.
static func road_strip(st: SurfaceTool, a: Vector3, b: Vector3, width: float, y: float) -> void:
	var d := (b - a)
	d.y = 0
	var L := d.length()
	var dir := d / L
	var side := Vector3(-dir.z, 0, dir.x) * width * 0.5
	var p := [a - side, a + side, b + side, b - side]
	var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, L), Vector2(0, L)]
	for i in 4:
		p[i].y = y
	quad(st, p, Vector3.UP, uv, Vector2(L, 0.001))


static func cylinder(st: SurfaceTool, base: Vector3, r: float, h: float, sides := 12, r_top := -1.0) -> void:
	var rt := r if r_top < 0.0 else r_top
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var p := [base + d0 * r, base + d1 * r, base + d1 * rt + Vector3(0, h, 0), base + d0 * rt + Vector3(0, h, 0)]
		var uv := [Vector2(float(i) / sides, 0), Vector2(float(i + 1) / sides, 0), Vector2(float(i + 1) / sides, h * 0.25), Vector2(float(i) / sides, h * 0.25)]
		tri(st, [p[0], p[1], p[2]], [d0, d1, d1], [uv[0], uv[1], uv[2]])
		tri(st, [p[0], p[2], p[3]], [d0, d1, d0], [uv[0], uv[2], uv[3]])
		# couvercle
		var top := base + Vector3(0, h, 0)
		tri(st, [top, p[2], p[3]], [Vector3.UP, Vector3.UP, Vector3.UP], [Vector2.ZERO, Vector2(1, 0), Vector2(0, 1)])


static func commit(st: SurfaceTool, m: Material, parent: Node3D, shadows := true, collide := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var arr := st.commit_to_arrays()
	if arr.is_empty() or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array) or (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
		parent.add_child(mi)
		return mi
	st.generate_tangents()
	mi.mesh = st.commit()
	if collide and mi.mesh.get_surface_count() > 0:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		cs.shape = mi.mesh.create_trimesh_shape()
		body.add_child(cs)
		mi.add_child(body)
	mi.material_override = m
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func new_st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st
