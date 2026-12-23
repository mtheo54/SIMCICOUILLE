class_name Passant
extends Node3D
## Un habitant de la ville qui ne dort pas : long manteau trempé, capuche, mains dans les poches ou parapluie.
## Tout est construit ici ; la marche est lente, tête basse, et tous avancent du même pas.
## phase : où il en est de son pas (radians) ; vif : 0 immobile, 1 en marche ; leve : 0 tête basse, 1 il te regarde.

const PAS := 0.46                        # longueur d'un pas, en mètres

static var _formes := {}
var phase := 0.0
var vif := 1.0
var leve := 0.0
var regard := 1.0                        # éclat des yeux
var _corps := Node3D.new()
var _tete := Node3D.new()
var _pluie: Node3D
var _jambes: Array = []
var _bras: Array = []
var _yeux: StandardMaterial3D
var _t := randf() * 20.0


## Un tube fermé qui suit des anneaux [centre, rayon x, rayon z, plis] ; les plis creusent le tissu
static func _tissu(cle: String, anneaux: Array, cotes := 26, n_plis := 7.0, graine := 0.0) -> ArrayMesh:
	if _formes.has(cle):
		return _formes[cle]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for i in anneaux.size():
		var a: Array = anneaux[i]
		for j in cotes:
			var u := TAU * j / cotes
			var pli: float = 1.0 + float(a[3]) * (0.6 * sin(u * n_plis + graine) + 0.4 * sin(u * (n_plis * 2.0 - 3.0) + graine * 2.3 + i * 0.25))
			st.add_vertex((a[0] as Vector3) + Vector3(cos(u) * float(a[1]) * pli, 0, sin(u) * float(a[2]) * pli))
	for i in anneaux.size() - 1:
		for j in cotes:
			var p := i * cotes + j
			var q := i * cotes + (j + 1) % cotes
			for k in [p, p + cotes, q, q, p + cotes, q + cotes]:
				st.add_index(k)
	st.generate_normals()
	_formes[cle] = st.commit()
	return _formes[cle]


## La capuche : une coque ouverte devant, avec un bord qui tombe sur le front
static func _capuche() -> ArrayMesh:
	if _formes.has("capuche"):
		return _formes.capuche
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var N := 22
	var M := 11
	for i in M + 1:
		# du bord de l'ouverture (i = 0) jusqu'à l'arrière du crâne
		var f := lerpf(0.33, 1.0, float(i) / M) * PI
		for j in N:
			var u := TAU * j / N
			var r := sin(f)
			var p := Vector3(cos(u) * r * 0.132, sin(u) * r * 0.172, cos(f) * 0.158)
			if i == 0:
				p.z += 0.035 * maxf(sin(u), 0.0) - 0.02 * maxf(-sin(u), 0.0)
				p *= Vector3(0.94, 0.95, 1.0)
			p.z -= 0.05 * maxf(sin(u), 0.0) * smoothstep(0.55, 0.95, float(i) / M)      # la pointe qui retombe derrière
			p.y -= 0.02 * float(i) / M
			st.add_vertex(p)
	for i in M:
		for j in N:
			var p := i * N + j
			var q := i * N + (j + 1) % N
			for k in [p, q, p + N, q, q + N, p + N]:
				st.add_index(k)
	st.generate_normals()
	_formes.capuche = st.commit()
	return _formes.capuche


static func _toile() -> ArrayMesh:
	if _formes.has("toile"):
		return _formes.toile
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N := 32
	var M := 7
	var R := 0.56
	for i in M:
		for j in N:
			var c := []
			for x in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var v: float = float(x[0]) / M
				var u: float = TAU * x[1] / N
				# huit baleines ; entre elles la toile se creuse et son bord remonte
				var creux := absf(sin(u * 4.0))
				var r := R * sin(v * 1.18) / sin(1.18) * (1.0 - 0.07 * creux * v)
				c.append(Vector3(cos(u) * r, 0.23 * cos(v * 1.45) - 0.018 * creux * v, sin(u) * r))
			for k in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(c[k])
	st.generate_normals()
	_formes.toile = st.commit()
	return _formes.toile


func _piece(parent: Node3D, m: Mesh, mat: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _matiere(c: Color, rugueux: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rugueux
	m.metallic_specular = 0.6
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## ombre : simple silhouette noire, sans capuche ni yeux (derrière une vitre)
func monter(graine: int, parapluie := false, ombre := false) -> Passant:
	var rng := RandomNumberGenerator.new()
	rng.seed = graine * 7919 + 13
	var g := graine % 3
	var teinte: Color = [Color(0.018, 0.02, 0.03), Color(0.03, 0.025, 0.045), Color(0.02, 0.03, 0.045), Color(0.035, 0.03, 0.03)][rng.randi() % 4]
	var tissu := _matiere(teinte * 1.5, 0.68)
	tissu.normal_enabled = true
	tissu.normal_texture = load("res://assets/textures/fabric/canvas_normal.jpg")
	tissu.metallic_specular = 0.35
	tissu.normal_scale = 0.9
	tissu.uv1_triplanar = true
	tissu.uv1_scale = Vector3.ONE * 3.0
	var noir := _matiere(Color(0.002, 0.002, 0.003), 1.0)
	noir.metallic_specular = 0.1
	if ombre:
		tissu = _matiere(Color(0.003, 0.003, 0.006), 1.0)
		noir = tissu
	add_child(_corps)
	var large := rng.randf_range(0.93, 1.06)
	_corps.scale = Vector3(large, 1.0, large)
	scale = Vector3.ONE * rng.randf_range(0.94, 1.07)
	# le manteau, des épaules tombantes au bas évasé
	var A := []
	for a in [[1.50, 0.066, 0.07, 0.0, 0.012], [1.475, 0.095, 0.085, 0.0, 0.006], [1.44, 0.152, 0.105, 0.0, 0.0], [1.395, 0.196, 0.122, 0.005, -0.004], [1.33, 0.212, 0.138, 0.01, 0.0], [1.2, 0.205, 0.146, 0.016, 0.004],
			[1.05, 0.192, 0.143, 0.022, 0.004], [0.95, 0.193, 0.15, 0.03, 0.0], [0.82, 0.208, 0.168, 0.045, -0.004], [0.66, 0.226, 0.186, 0.062, -0.008], [0.5, 0.243, 0.204, 0.08, -0.012], [0.36, 0.258, 0.22, 0.095, -0.016]]:
		A.append([Vector3(0, a[0], a[4]), a[1], a[2], a[3]])
	_piece(_corps, _tissu("manteau%d" % g, A, 40, 7.0 + g, g * 1.7), tissu)
	# col relevé
	_piece(_corps, _tissu("col", [[Vector3(0, 1.45, 0.005), 0.115, 0.1, 0.0], [Vector3(0, 1.5, 0.0), 0.1, 0.1, 0.02], [Vector3(0, 1.545, -0.012), 0.112, 0.112, 0.03]], 24, 3.0), tissu)
	# manches : mains au fond des poches ; ou un bras plié qui tient le parapluie
	for c in [-1.0, 1.0]:
		var ep := Node3D.new()
		ep.position = Vector3(c * 0.178, 1.385, 0.0)
		_corps.add_child(ep)
		_bras.append(ep)
		var pts: Array
		if parapluie and c > 0.0:
			pts = [Vector3(-0.075, 0.035, 0), Vector3(0.0, 0.0, 0), Vector3(0.03, -0.075, 0.0), Vector3(0.05, -0.18, -0.01), Vector3(0.052, -0.265, 0.0), Vector3(0.035, -0.285, 0.06), Vector3(0.0, -0.25, 0.14), Vector3(-0.035, -0.2, 0.215)]
		else:
			pts = [Vector3(-0.075, 0.035, 0), Vector3(0.0, 0.0, 0), Vector3(0.03, -0.075, -0.004), Vector3(0.046, -0.18, -0.014), Vector3(0.056, -0.3, -0.018), Vector3(0.052, -0.39, 0.012), Vector3(0.03, -0.46, 0.045), Vector3(-0.005, -0.515, 0.07)]
		var B := []
		var R := [0.012, 0.05, 0.063, 0.061, 0.057, 0.056, 0.053, 0.05]
		for i in pts.size():
			var p: Vector3 = pts[i]
			B.append([Vector3(p.x * c, p.y, p.z), R[i], R[i] * 1.08, 0.035 if i > 2 else 0.0])
		_piece(ep, _tissu("manche%d%d" % [int(c), int(parapluie and c > 0.0)], B, 16, 4.0, c), tissu)
		if parapluie and c > 0.0:
			var main := SphereMesh.new()
			main.radius = 0.036
			main.height = 0.085
			main.radial_segments = 12
			main.rings = 6
			_piece(ep, main, noir, Vector3(-0.045, -0.175, 0.235))
			_pluie = Node3D.new()
			_pluie.position = Vector3(-0.045, -0.2, 0.235)
			ep.add_child(_pluie)
			var tige := CylinderMesh.new()
			tige.top_radius = 0.006
			tige.bottom_radius = 0.006
			tige.height = 0.86
			tige.radial_segments = 6
			_piece(_pluie, tige, noir, Vector3(0, 0.4, 0))
			var toile := _matiere([Color(0.012, 0.012, 0.018), Color(0.012, 0.012, 0.018), Color(0.02, 0.03, 0.07), Color(0.05, 0.02, 0.08), Color(0.22, 0.012, 0.02)][rng.randi() % 5], 0.25)
			_piece(_pluie, _toile(), toile, Vector3(0, 0.6, 0))
	# jambes et chaussures, qui dépassent à peine du manteau
	for c in [-1.0, 1.0]:
		var hanche := Node3D.new()
		hanche.position = Vector3(c * 0.085, 0.84, 0)
		add_child(hanche)
		_piece(hanche, _tissu("cuisse", [[Vector3.ZERO, 0.08, 0.085, 0.0], [Vector3(0, -0.4, 0), 0.056, 0.062, 0.0]], 12), noir)
		var genou := Node3D.new()
		genou.position.y = -0.4
		hanche.add_child(genou)
		_piece(genou, _tissu("tibia", [[Vector3(0, 0.02, 0), 0.057, 0.062, 0.0], [Vector3(0, -0.2, 0), 0.053, 0.056, 0.02], [Vector3(0, -0.385, 0.0), 0.058, 0.066, 0.03]], 12), noir)
		var pied := SphereMesh.new()
		pied.radius = 0.05
		pied.height = 0.1
		pied.radial_segments = 12
		pied.rings = 6
		var ch := _piece(genou, pied, _matiere(Color(0.012, 0.012, 0.014), 0.3), Vector3(0, -0.395, 0.05))
		ch.scale = Vector3(0.95, 0.8, 2.5)
		_jambes.append([hanche, genou, ch])
	# la tête
	_tete.position = Vector3(0, 1.5, 0.005)
	_corps.add_child(_tete)
	var crane := SphereMesh.new()
	crane.radius = 0.088
	crane.height = 0.235
	crane.radial_segments = 18
	crane.rings = 10
	_piece(_tete, crane, noir, Vector3(0, 0.12, 0.012))
	if not ombre:
		_piece(_tete, _capuche(), tissu, Vector3(0, 0.125, 0.004))
		_yeux = StandardMaterial3D.new()
		_yeux.albedo_color = Color.BLACK
		_yeux.emission_enabled = true
		_yeux.emission = Color(0.78, 0.9, 1.0)
		var o := SphereMesh.new()
		o.radius = 0.0095
		o.height = 0.012
		o.radial_segments = 12
		o.rings = 6
		for c in [-1.0, 1.0]:
			var e := _piece(_tete, o, _yeux, Vector3(c * 0.031, 0.13, 0.099))
			e.scale = Vector3(1.35, 0.8, 0.5)
			e.rotation.z = c * 0.16
			e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	animer(0.0)
	return self


func animer(dt: float) -> void:
	_t += dt
	var s := sin(phase)
	var c := cos(phase)
	var v := vif
	var souffle := sin(_t * 1.3)
	# le poids roule d'une jambe à l'autre ; le bas du manteau traîne
	_corps.position = Vector3(-s * 0.012 * v, -0.018 * v + 0.02 * absf(c) * v, 0)
	_corps.rotation = Vector3(0.05 + 0.03 * v + souffle * 0.006, s * 0.05 * v, s * 0.022 * v)
	_tete.rotation = Vector3(lerpf(0.4, -0.04, leve) + 0.02 * absf(s) * v, -s * 0.04 * v + sin(_t * 0.4) * 0.05, -s * 0.02 * v)
	for i in 2:
		var q := s if i == 0 else -s
		var w := c if i == 0 else -c
		(_jambes[i][0] as Node3D).rotation.x = -q * 0.27 * v
		(_jambes[i][1] as Node3D).rotation.x = (0.1 + maxf(w, 0.0) * 0.5) * v
		(_jambes[i][2] as Node3D).rotation.x = (q * 0.2 - maxf(w, 0.0) * 0.1) * v
		(_bras[i] as Node3D).rotation.x = q * 0.045 * v + souffle * 0.008
	if _pluie:
		_pluie.rotation = Vector3(0.05 + absf(s) * 0.02 * v, 0, -0.06 + s * 0.02 * v)
	if _yeux:
		_yeux.emission_energy_multiplier = 3.2 * regard


## Avance de d mètres, les pieds suivent
func marcher(d: float, dt: float) -> void:
	phase += d / PAS * PI
	animer(dt)
