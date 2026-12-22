class_name Envers
extends Node3D
## LE MONDE À L'ENVERS (SAKASA, 逆街) : sous la terre des hommes, une ville futuriste pend du plafond, tête en bas.
## Le ciel, les étoiles et la lune sont EN BAS. Une seule route, qui ne fait que descendre entre les tours.
## La pesanteur n'y est pas la même partout : elle suit la route quand celle-ci se vrille, et de petites planètes ont la leur.
## Tout est construit à la première descente, puis gardé (invisible) quand on remonte.

const FOND := -1500.0                    # altitude du quai de départ
const PLAFOND := 170.0                   # hauteur de roche au-dessus de la route
const KIT := "res://assets/envers/%s.glb"
const CYAN := Color(0.25, 0.88, 1.0)
const BLEU := Color(0.16, 0.36, 1.0)
const VIOLET := Color(0.56, 0.2, 1.0)
const MAUVE := Color(0.85, 0.35, 1.0)
const TOURS := ["tour_a", "tour_b", "tour_c", "tour_d", "tour_e", "tour_f"]
const RAYONS := [37.0, 33.0, 39.0, 26.0, 32.0, 36.0]       # rayon au sol de chaque tour
const FACES := [29.0, 28.0, 34.0, 25.0, 27.0, 25.0]        # distance de l'axe à la façade
## voies aériennes : [écart latéral, hauteur, sens, vitesse, nombre]
const VOIES := [[27.0, 13.0, 1.0, 34.0, 13], [32.0, 22.0, -1.0, 27.0, 13], [-29.0, -7.0, 1.0, 38.0, 12], [-31.0, 30.0, -1.0, 30.0, 12],
	[24.0, -14.0, -1.0, 24.0, 10], [6.0, 44.0, 1.0, 46.0, 10], [-11.0, 58.0, -1.0, 40.0, 10]]
const MODELES := ["aero_auto", "aero_auto", "aero_auto", "aero_moto", "aero_camion", "aero_bus"]
const ELANS := [[66.0, 0.0], [250.0, 0.45], [668.0, 0.0], [905.0, 0.0], [1300.0, -0.35], [1590.0, 0.0], [2098.0, 0.0], [2420.0, 0.0]]
const BARRES := [[150.0, 172.0, -0.3], [330.0, 356.0, 0.35], [560.0, 590.0, -0.35], [800.0, 824.0, 0.0], [1296.0, 1320.0, 0.3], [1625.0, 1652.0, 0.0],
	[1830.0, 1852.0, 0.3], [2250.0, 2280.0, -0.3], [2470.0, 2500.0, 0.3]]
const DEHORS := 4.75                     # moment du trajet où l'on voit la cabine de l'extérieur
const PASSAGES := [30.0, 420.0, 690.0, 930.0, 1290.0, 1530.0, 1690.0, 2060.0, 2240.0, 2560.0]

var monde: Monde
var heros: Heros
var piste: Piste
var env: Environment
var construit := false
var occupe := false                      # trajet ou transition en cours
var rails: Array = []
var cab_depart: Ascenseur
var cab_village: Ascenseur
var cab_retour: Ascenseur
var gare: Ascenseur                      # celui du village
var voile: Ascenseur.Voile
var cam: Camera3D
var planetes: Planetes
var mesh_eclat: Mesh

# descente
var s := 0.0
var phase := "pret"                      # pret, course, fini
var chrono := 0.0
var record := 0.0
var nouveau := false
var eclats := 0
var passage_t := 0.0                     # bannière de passage
var profondeur := 0.0
var _sol_s := 0.0
var _vus := 0
var _elan_libre := 0.0
var _eclats: Array = []                  # [distance, position]
var _mm_eclats: MultiMesh
var _vehicules: Array = []               # [multimesh, rang, voie, distance, vitesse, décalage, phase]
var _wagons: MultiMesh
var _kois: Array[Node3D] = []
var _t := 0.0
var _z0 := 0.0
var _toits := PackedFloat32Array()       # altitude du plafond, tous les 50 m en z
var _meshes := {}
var _passer := false
var _soleil := []


func preparer(m: Monde) -> void:
	monde = m
	heros = m.heros
	position = Vector3(0, FOND, 0)
	visible = false
	var cl := CanvasLayer.new()
	cl.layer = 9
	add_child(cl)
	voile = Ascenseur.Voile.new()
	cl.add_child(voile)
	cam = Camera3D.new()
	cam.far = 2600.0
	add_child(cam)
	env = _environnement()


static func _environnement() -> Environment:
	var e := Environment.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/ciel_envers.gdshader")
	var ciel := Sky.new()
	ciel.sky_material = sm
	ciel.radiance_size = Sky.RADIANCE_SIZE_32
	ciel.process_mode = Sky.PROCESS_MODE_QUALITY
	e.background_mode = Environment.BG_SKY
	e.sky = ciel
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.42, 0.42, 0.95)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 1.8
	e.fog_enabled = true
	e.fog_light_color = Color(0.13, 0.2, 0.5)
	e.fog_density = 0.0011
	e.fog_sky_affect = 0.0
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_bloom = 0.06
	e.glow_hdr_threshold = 0.95
	return e


## Brouillard et portée propres à ce monde (après les réglages de qualité)
func regler() -> void:
	env.fog_density = 0.0011
	env.fog_aerial_perspective = 0.0
	if monde.cam:
		monde.cam.far = 2400.0
	monde._soleil.directional_shadow_max_distance = minf(monde._soleil.directional_shadow_max_distance, 160.0)


# ================================================================ construction

func construire() -> void:
	if construit:
		return
	construit = true
	var t0 := Time.get_ticks_msec()
	piste = Piste.new()
	_table_plafond()
	_route()
	_quais()
	_plafond()
	_puits()
	_tours()
	_mobilier()
	_circulation()
	_poser_eclats()
	planetes = Planetes.new()
	add_child(planetes)
	planetes.preparer(self)
	for i in rails.size():
		rails[i] = [rails[i][0] + position, rails[i][1] + position]
	print("monde à l'envers construit en %d ms (%d m de descente)" % [Time.get_ticks_msec() - t0, int(-piste.pos[piste.n - 1].y)])


## Maillage d'un objet du kit, prêt pour un MultiMesh
func maillage(nom: String, contour := 0.0) -> Mesh:
	var cle := nom + str(contour)
	if _meshes.has(cle):
		return _meshes[cle]
	var n: Node3D = (load(KIT % nom) as PackedScene).instantiate()
	var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	if contour > 0.0:
		Toon.lisser(mi.mesh)
	var m: Mesh = mi.mesh.duplicate()
	for i in m.get_surface_count():
		var src := mi.get_active_material(i) as StandardMaterial3D
		var t: Material
		if src.resource_name.begins_with("ev_facade"):
			t = ShaderMaterial.new()
			t.shader = load("res://shaders/facade.gdshader")
			t.set_shader_parameter("couleur", src.albedo_color)
			t.set_shader_parameter("graine", float(i * 31))
		elif src.resource_name == "ev_holo":
			t = ShaderMaterial.new()
			t.shader = load("res://shaders/holo.gdshader")
		elif src.resource_name == "ev_vitre":
			t = Ascenseur._verre
		else:
			t = Toon._toon(src, mi.mesh, maxf(contour, 0.01), false, true)
			if contour <= 0.0 and t is ShaderMaterial:
				t = t.duplicate()
				t.next_pass = null
		m.surface_set_material(i, t)
	n.free()
	_meshes[cle] = m
	return m


func _multi(m: Mesh, ts: Array, couleurs := [], infos := [], fin := 0.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not couleurs.is_empty()
	mm.use_custom_data = not infos.is_empty()
	mm.mesh = m
	mm.instance_count = ts.size()
	for i in ts.size():
		mm.set_instance_transform(i, ts[i])
		if mm.use_colors:
			mm.set_instance_color(i, couleurs[i])
		if mm.use_custom_data:
			mm.set_instance_custom_data(i, infos[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end = fin
	add_child(n)
	return n


static func aplat(c: Color, lueur := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	if lueur > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = lueur
	return m


func _toon(c: Color, lueur := 0.0) -> Material:
	var cle := "mat" + str(c) + str(lueur)
	if not _meshes.has(cle):
		var t := ShaderMaterial.new()
		t.shader = load("res://shaders/toon.gdshader")
		t.set_shader_parameter("couleur", c)
		t.set_shader_parameter("teinte_ombre", Color(0.35, 0.3, 0.8))
		if lueur > 0.0:
			t.set_shader_parameter("lueur", c)
			t.set_shader_parameter("force_lueur", lueur)
		_meshes[cle] = t
	return _meshes[cle]


func _boite(p: Node3D, centre: Vector3, taille: Vector3, mat: Material, dur := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = taille
	mi.mesh = b
	mi.material_override = mat
	mi.position = centre
	p.add_child(mi)
	if dur:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var f := BoxShape3D.new()
		f.size = taille
		cs.shape = f
		sb.add_child(cs)
		mi.add_child(sb)
	return mi


func _table_plafond() -> void:
	var zmin := INF
	var zmax := -INF
	for p in piste.pos:
		zmin = minf(zmin, p.z)
		zmax = maxf(zmax, p.z)
	_z0 = zmin - 900.0
	var k := int((zmax + 900.0 - _z0) / 50.0) + 2
	_toits.resize(k)
	for i in k:
		var z := _z0 + i * 50.0
		var zz := clampf(z, zmin, zmax)
		var y := -INF
		for p in piste.pos:
			if absf(p.z - zz) < 90.0:
				y = maxf(y, p.y)
		_toits[i] = y + (z - zz) * 0.2
	_toits = Piste._lisser(_toits, 3)


func plafond(z: float) -> float:
	var f := clampf((z - _z0) / 50.0, 0.0, _toits.size() - 1.001)
	return lerpf(_toits[int(f)], _toits[int(f) + 1], f - int(f)) + PLAFOND


# ---------------------------------------------------------------- la route

func _route() -> void:
	var m_route := ShaderMaterial.new()
	m_route.shader = load("res://shaders/route_envers.gdshader")
	var neons := [_toon(CYAN, 1.5), _toon(VIOLET, 1.9), _toon(BLEU, 1.9)]
	var i := 0
	var k := 0
	while i < piste.n - 1:
		var j := mini(i + Piste.LIEN, piste.n - 1)
		var t := piste.troncon(i, j)
		var mi := MeshInstance3D.new()
		mi.mesh = t[0]
		mi.set_surface_override_material(0, m_route)
		mi.set_surface_override_material(1, _toon(Color(0.1, 0.09, 0.3)))
		mi.set_surface_override_material(2, neons[k % 3])
		add_child(mi)
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		cs.shape = t[1]
		sb.add_child(cs)
		mi.add_child(sb)
		i = j
		k += 1
	rails.append_array(piste.barres_parapets())
	# peintures au sol
	var fr := StandardMaterial3D.new()
	fr.albedo_texture = load("res://assets/envers/fresques.png")
	fr.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fr.cull_mode = BaseMaterial3D.CULL_DISABLED
	fr.emission_enabled = true
	fr.emission_texture = fr.albedo_texture
	fr.emission_energy_multiplier = 0.35
	fr.roughness = 0.8
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var s0 := 44.0
	var c := 0
	while s0 < piste.longueur - 30.0:
		var case_ := [12, 0, 7, 13, 4, 2, 5, 11, 12, 8, 1, 6, 13, 9, 10, 3, 15][c % 17] as int
		if not piste.dans_vide(s0 + 6.0, 24.0):
			var u := rng.randf_range(-0.3, 0.3)
			piste.ruban(st, s0, s0 + 11.5, u - 0.62, u + 0.62, 0.035, Rect2((case_ % 4) * 0.25, (case_ / 4) * 0.25, 0.25, 0.25))
		s0 += rng.randf_range(46.0, 74.0)
		c += 1
	st.generate_normals()
	_poser_mesh(st.commit(), fr)
	# plaques d'élan
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e in ELANS:
		piste.ruban(st, e[0] - 5.0, e[0] + 5.0, e[1] - 0.24, e[1] + 0.24, 0.05)
	var me := ShaderMaterial.new()
	me.shader = load("res://shaders/elan.gdshader")
	_poser_mesh(st.commit(), me)
	# tremplins au bord des sauts
	for v in Piste.SAUTS:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		piste.ruban(st, v[0] - 10.0, v[0], -0.62, 0.62, 0.02, Rect2(0, 0, 1, 1), 2.1)
		var mk := st.commit()
		var n := _poser_mesh(mk, me)
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var f := mk.create_trimesh_shape()
		f.backface_collision = true
		cs.shape = f
		sb.add_child(cs)
		n.add_child(sb)
		# joues du tremplin
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for cote in [-0.62, 0.62]:
			for q in 8:
				var a: float = q / 8.0
				var b: float = (q + 1) / 8.0
				var pa := [piste.point(v[0] - 10.0 + a * 10.0, cote), piste.point(v[0] - 10.0 + a * 10.0, cote, 2.1 * pow(a, 1.5)),
					piste.point(v[0] - 10.0 + b * 10.0, cote, 2.1 * pow(b, 1.5)), piste.point(v[0] - 10.0 + b * 10.0, cote)]
				for w in [0, 1, 2, 0, 2, 3]:
					st.add_vertex(pa[w])
		var fond := [piste.point(v[0], -0.62), piste.point(v[0], -0.62, 2.1), piste.point(v[0], 0.62, 2.1), piste.point(v[0], 0.62)]
		for w in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(fond[w])
		st.generate_normals()
		var mj := StandardMaterial3D.new()
		mj.albedo_color = Color(0.13, 0.08, 0.42)
		mj.cull_mode = BaseMaterial3D.CULL_DISABLED
		_poser_mesh(st.commit(), mj)
	# barres au milieu de la route
	for b in BARRES:
		var a0: float = b[0]
		while a0 < b[1] - 0.1:
			var a1 := minf(a0 + 6.0, b[1])
			var p0 := piste.point(a0, b[2], 0.66)
			var p1 := piste.point(a1, b[2], 0.66)
			rails.append([p0, p1])
			var d := p1 - p0
			var n := _boite(self, (p0 + p1) * 0.5, Vector3(0.12, 0.12, d.length() + 0.05), _toon(MAUVE, 1.3), false)     # sans choc : à cette vitesse, ce serait trop punitif
			var h: Vector3 = piste.repere(a0)[3]
			n.basis = Basis.looking_at(d.normalized(), h)
			for p in [p0, p1]:
				_boite(self, p - h * 0.36, Vector3(0.09, 0.66, 0.09), _toon(Color(0.35, 0.4, 0.65)), false).basis = n.basis
			a0 = a1


func _poser_mesh(m: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


# ---------------------------------------------------------------- les deux quais

func _objet(p: Node3D, nom: String, pos: Vector3, rot := 0.0, dur := true) -> Node3D:
	var n: Node3D = (load(KIT % nom) as PackedScene).instantiate()
	p.add_child(n)
	n.position = pos
	n.rotation.y = rot
	Ascenseur.habiller(n)
	if dur:
		Ascenseur._solide(n, [nom])
	return n


## Quai : dalle de 44 × 38 m ; la route s'y raccorde côté -Z
func _quai(t: Transform3D, fin: bool) -> Node3D:
	var q := Node3D.new()
	q.transform = t
	add_child(q)
	var sol := _boite(q, Vector3(0, -0.75, 19), Vector3(44, 1.5, 38), _toon(Color(0.085, 0.08, 0.27)))
	sol.name = "dalle"
	_boite(q, Vector3(0, -2.2, 19), Vector3(30, 1.6, 26), _toon(Color(0.05, 0.045, 0.16)), false)
	var bord := _toon(Color(0.1, 0.09, 0.3))
	for x in [-21.7, 21.7]:
		_boite(q, Vector3(x, 0.35, 19), Vector3(0.6, 0.7, 38), bord)
		_boite(q, Vector3(x, 0.76, 19), Vector3(0.16, 0.12, 38), _toon(CYAN if x < 0 else VIOLET, 1.6), false)
		rails.append([t * Vector3(x, 0.84, 0.5), t * Vector3(x, 0.84, 37.5)])
	_boite(q, Vector3(0, 0.35, 37.7), Vector3(44, 0.7, 0.6), bord)
	_boite(q, Vector3(0, 0.76, 37.7), Vector3(44, 0.12, 0.16), _toon(BLEU, 1.8), false)
	for c in [-1.0, 1.0]:
		_boite(q, Vector3(c * 15.3, 0.35, 0.3), Vector3(13.4, 0.7, 0.6), bord)
		_boite(q, Vector3(c * 15.3, 0.76, 0.3), Vector3(13.4, 0.12, 0.16), _toon(BLEU, 1.8), false)
	# dallage : grandes bandes et peintures
	for k in 5:
		_boite(q, Vector3(0, 0.012, 5.0 + k * 7.0), Vector3(42.4, 0.02, 0.14), _toon(BLEU if k % 2 else VIOLET, 1.2), false)
	var fr := StandardMaterial3D.new()
	fr.albedo_texture = load("res://assets/envers/fresques.png")
	fr.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fr.emission_enabled = true
	fr.emission_texture = fr.albedo_texture
	fr.emission_energy_multiplier = 0.3
	for d in ([[0, Vector3(0, 0.03, 13), 13.0], [4, Vector3(-14, 0.03, 22), 8.0], [14, Vector3(14.5, 0.03, 9), 8.0]] if not fin else [[14, Vector3(0, 0.03, 13), 13.0], [2, Vector3(-14, 0.03, 9), 8.0], [10, Vector3(14, 0.03, 9), 8.0]]):
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(d[2], d[2])
		mi.mesh = pm
		var mf := fr.duplicate() as StandardMaterial3D
		mf.uv1_scale = Vector3(0.25, 0.25, 1)
		mf.uv1_offset = Vector3((int(d[0]) % 4) * 0.25, (int(d[0]) / 4) * 0.25, 0)
		mi.material_override = mf
		mi.position = d[1]
		mi.rotation.y = 0.0 if fin else PI
		q.add_child(mi)
	for x in [-19.0, 19.0]:
		for z in [6.0, 20.0, 34.0]:
			_objet(q, "lampadaire", Vector3(x, 0, z), -PI * 0.5 if x < 0 else PI * 0.5)
	return q


func _cabine(q: Node3D, x: float, dest: String) -> Ascenseur:
	var a := Ascenseur.new()
	q.add_child(a)
	a.position = Vector3(x, 0, 31)
	a.rotation.y = PI
	a.preparer(heros, dest, false)
	# les deux rails de guidage
	var m := _toon(Color(0.3, 0.31, 0.38))
	for c in [-1.0, 1.0]:
		_boite(q, Vector3(x + c * 1.8, 3.0, 32.0), Vector3(0.3, 6.0, 0.4), m)
		_boite(q, Vector3(x + c * 1.8, 90.0, 32.0), Vector3(0.12, 170.0, 0.12), m, false)
	return a


func _quais() -> void:
	var dep := _quai(Transform3D(Basis.IDENTITY, Vector3.ZERO), false)
	cab_depart = _cabine(dep, 0.0, "village")
	_objet(dep, "yatai", Vector3(-14.5, 0, 31), PI)
	_objet(dep, "distributeur", Vector3(6.2, 0, 34.5), PI)
	_objet(dep, "distributeur", Vector3(7.6, 0, 34.5), PI)
	_objet(dep, "distributeur", Vector3(9.0, 0, 34.5), PI)
	var fin_dir := piste.avant[piste.n - 1]
	var cap := atan2(fin_dir.x, fin_dir.z)
	var fin := _quai(Transform3D(Basis(Vector3.UP, cap), piste.pos[piste.n - 1]), true)
	cab_retour = _cabine(fin, -6.0, "depart")
	cab_village = _cabine(fin, 6.0, "village")
	_objet(fin, "yatai", Vector3(-15.5, 0, 28), PI * 0.75)
	_objet(fin, "distributeur", Vector3(13.5, 0, 34.5), PI)
	_objet(fin, "distributeur", Vector3(14.9, 0, 34.5), PI)
	# grands panneaux de part et d'autre
	var ts := []
	var infos := []
	for q in [dep, fin]:
		for k in 6:
			if q == dep and k % 3 == 1:
				continue                     # passage libre pour s'envoler vers les planètes
			var x := (-1.0 if k < 3 else 1.0) * 24.5
			ts.append((q as Node3D).transform * Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(6.0, 12.0, 1.0)), Vector3(x, 9.0, (5.0 if q == dep else 8.0) + (k % 3) * (13.0 if q == dep else 11.0))))
			infos.append(Color(float([1, 7, 28, 4, 12, 23][k]), 0.1 * k, 0, 0))
	_enseignes(ts, infos)


func _enseignes(ts: Array, infos: Array) -> void:
	var q := QuadMesh.new()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/enseigne.gdshader")
	m.set_shader_parameter("planche", load("res://assets/envers/enseignes.png"))
	q.material = m
	_multi(q, ts, [], infos)


# ---------------------------------------------------------------- roche, puits, tours

func _plafond() -> void:
	var br := FastNoiseLite.new()
	br.seed = 8
	br.frequency = 0.011
	var pas := 50.0
	var x0 := INF
	var x1 := -INF
	for p in piste.pos:
		x0 = minf(x0, p.x)
		x1 = maxf(x1, p.x)
	x0 -= 800.0
	x1 += 800.0
	var nx := int((x1 - x0) / pas)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := func(x: float, z: float) -> Vector3:
		return Vector3(x, plafond(z) + 10.0 + br.get_noise_2d(x, z) * 26.0, z)
	for i in nx:
		for j in _toits.size() - 1:
			var x := x0 + i * pas
			var z := _z0 + j * pas
			var a: Vector3 = h.call(x, z)
			var b: Vector3 = h.call(x + pas, z)
			var c: Vector3 = h.call(x + pas, z + pas)
			var d: Vector3 = h.call(x, z + pas)
			for v in [a, c, b, a, d, c]:
				st.add_vertex(v)
	st.generate_normals()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/plafond.gdshader")
	_poser_mesh(st.commit(), m)


## Le puits de l'ascenseur, à travers la terre : racines et terre, roche, cristaux, puis tôle et néons
func _puits() -> void:
	var haut := plafond(31.0) + 6.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var n := 12
	var H := 150.0
	var k := 38
	var an := []
	for i in k + 1:
		var u := i / float(k)                  # 0 en bas
		var l := []
		for a in n:
			var r := 8.4 + (rng.randf_range(-0.9, 0.9) if u > 0.3 else 0.0)
			l.append(Vector3(cos(a * TAU / n) * r, haut + u * H + (rng.randf_range(-1.2, 1.2) if u > 0.3 else 0.0), 31.0 + sin(a * TAU / n) * r))
		an.append(l)
	for i in k:
		var u := i / float(k)
		var c: Color = Color(0.11, 0.1, 0.33) if u < 0.3 else (Color(0.36, 0.22, 0.75) if u < 0.55 else (Color(0.6, 0.56, 0.6) if u < 0.8 else Color(0.85, 0.42, 0.18)))
		for a in n:
			var b := (a + 1) % n
			var co := c.darkened(rng.randf_range(0.0, 0.3))
			for v in [an[i][a], an[i + 1][b], an[i + 1][a], an[i][a], an[i][b], an[i + 1][b]]:
				st.set_color(co)
				st.add_vertex(v)
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	_poser_mesh(st.commit(), m)
	# anneaux de néon dans la partie basse, cristaux au milieu, racines en haut
	for i in 9:
		var y := haut + 3.0 + i * 5.0
		var t := TorusMesh.new()
		t.inner_radius = 7.75
		t.outer_radius = 8.05
		t.rings = 12
		t.ring_segments = 5
		_poser_mesh(t, _toon([CYAN, BLEU, VIOLET][i % 3], 2.2)).position = Vector3(0, y, 31)
	for i in 46:
		var a := rng.randf() * TAU
		var u := rng.randf_range(0.34, 0.97)
		var p := Vector3(cos(a) * 7.9, haut + u * H, 31.0 + sin(a) * 7.9)
		var cyl := CylinderMesh.new()
		cyl.radial_segments = 5
		cyl.rings = 1
		var racine := u > 0.78
		cyl.top_radius = 0.0
		cyl.bottom_radius = rng.randf_range(0.18, 0.34) if racine else rng.randf_range(0.3, 0.75)
		cyl.height = rng.randf_range(3.0, 5.0) if racine else rng.randf_range(1.6, 3.4)
		var n3 := _poser_mesh(cyl, _toon(Color(0.33, 0.2, 0.12)) if racine else _toon([CYAN, VIOLET, MAUVE][i % 3], 0.8))
		var dedans := Vector3(-cos(a), -0.9 if racine else rng.randf_range(-0.4, 0.6), -sin(a)).normalized()
		n3.position = p
		n3.quaternion = Quaternion(Vector3.UP, dedans)


func _tours() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var places: Array = []                 # [x, z, rayon, type, échelle, angle, dist à la route, distance s]
	var par2 := PackedVector2Array()
	for i in range(0, piste.n, 5):
		par2.append(Vector2(piste.pos[i].x, piste.pos[i].z))
	# la tour au cœur de la vrille
	var sv := 1000.0
	var r0 := piste.repere(sv)
	var rayon := 1.0 / maxf(absf(piste.courbe[int(sv / Piste.PAS)]), 0.001)
	var cv: Vector3 = r0[0] + Vector3(r0[2].x, 0, r0[2].z).normalized() * rayon * -signf(piste.courbe[int(sv / Piste.PAS)])
	places.append([cv.x, cv.z, 20.0, 1, 0.62, 0.4, rayon, sv + 100.0])
	for essai in 3600:
		var i := rng.randi() % piste.n
		var p := piste.pos[i]
		var d := piste.droite[i]
		var pres := essai < 1500
		var e := rng.randf_range(58.0, 105.0) if pres else rng.randf_range(120.0, 520.0)
		var q := Vector2(p.x, p.z) + Vector2(d.x, d.z).normalized() * e * (1.0 if rng.randf() < 0.5 else -1.0)
		if essai % 18 == 0:
			q = Vector2(p.x + rng.randf_range(-450, 450), p.z + rng.randf_range(-600, 500))       # aussi devant et derrière
		var ty := rng.randi() % 6
		var ech := rng.randf_range(0.72, 1.0) if pres else rng.randf_range(0.8, 1.35)
		var r: float = RAYONS[ty] * ech
		var ok := q.distance_to(Vector2(0, 31)) > r + 30.0
		for l in Planetes.LISTE:
			ok = ok and q.distance_to(Vector2(l.c.x, l.c.z)) > r + 24.0
		if ok:
			for t in places:
				if Vector2(t[0], t[1]).distance_squared_to(q) < pow(r + float(t[2]) + (16.0 if pres else 52.0), 2.0):
					ok = false
					break
		if not ok:
			continue
		var dm := INF
		var js := 0
		for j in par2.size():
			var dd := par2[j].distance_squared_to(q)
			if dd < dm:
				dm = dd
				js = j
		dm = sqrt(dm)
		# large trouée devant l'ascenseur : c'est de là qu'on découvre la ville et la lune
		if dm < r + (36.0 if js * 5 * Piste.PAS > 260.0 else 68.0):
			continue
		places.append([q.x, q.y, r, ty, ech, rng.randf() * TAU, dm, js * 5 * Piste.PAS])
	var lots := {}
	var ts := []
	var infos := []
	var corps := StaticBody3D.new()
	add_child(corps)
	var formes := {}
	for t in places:
		# plus ou moins enfoncée dans la roche : les pointes s'arrêtent à toutes les hauteurs, on voit le ciel dessous
		var y := plafond(t[1]) + 14.0 + (rng.randf_range(20.0, 150.0) if t[6] > 50.0 or t[6] < 40.0 else 0.0)
		var base := Transform3D(Basis(Vector3.UP, t[5]) * Basis.from_scale(Vector3.ONE * float(t[4])), Vector3(t[0], y, t[1]))
		# la tour descend toujours nettement sous la route voisine
		var cle := [t[3], int(floorf(float(t[1]) / 700.0))]
		if not lots.has(cle):
			lots[cle] = [[], []]
		lots[cle][0].append(base)
		lots[cle][1].append(Color.WHITE)
		if t[6] < 150.0:
			if not formes.has(t[3]):
				formes[t[3]] = maillage(TOURS[t[3]]).create_trimesh_shape()
			var cs := CollisionShape3D.new()
			cs.shape = formes[t[3]]
			cs.transform = base
			corps.add_child(cs)
		# enseignes en drapeau, tournées vers ceux qui descendent
		if t[6] < 230.0:
			var rp := piste.repere(t[7])
			var vers := Vector3(rp[0].x - t[0], 0, rp[0].z - t[1]).normalized()
			var cap := atan2(-rp[1].x, -rp[1].z)
			for k in rng.randi_range(2, 4):
				var h := rng.randf_range(11.0, 21.0) * (1.0 if t[6] < 110.0 else 1.6)
				var w := h * 0.5
				var pt := Vector3(t[0], rp[0].y + rng.randf_range(-12.0, 58.0), t[1]) + vers * (float(FACES[t[3]]) * float(t[4]) * 0.86 + w * 0.5) + Vector3(cos(cap), 0, -sin(cap)) * rng.randf_range(-6, 6)
				ts.append(Transform3D(Basis(Vector3.UP, cap + rng.randf_range(-0.25, 0.25)) * Basis.from_scale(Vector3(w, h, 1.0)), pt))
				infos.append(Color(float(rng.randi() % 32), rng.randf(), 1.0 if rng.randf() < 0.22 else 0.0, 0))
	for cle in lots:
		_multi(maillage(TOURS[cle[0]]), lots[cle][0])
	_enseignes(ts, infos)
	print("tours suspendues : %d, enseignes : %d" % [places.size(), ts.size()])


# ---------------------------------------------------------------- câbles, portiques, monorail, panneaux de virage

func _mobilier() -> void:
	var cable := CylinderMesh.new()
	cable.top_radius = 0.13
	cable.bottom_radius = 0.13
	cable.height = 1.0
	cable.radial_segments = 5
	cable.rings = 0
	cable.material = _toon(Color(0.2, 0.22, 0.45))
	var ts := []
	for i in range(4, piste.n - 2, 15):
		if piste.dans_vide(i * Piste.PAS, 4.0):
			continue
		for c in [-1.0, 1.0]:
			# en vrille, le câble du bord bas traverserait la chaussée
			if absf(sin(piste.vrille[i])) > 0.3 and piste.droite[i].y * c < 0.0:
				continue
			var p: Vector3 = piste.pos[i] + piste.droite[i] * c * (Piste.LARGE + 0.6) + piste.haut[i] * piste.profil(1.0, piste.creux[i])
			var h: float = plafond(p.z) + 10.0 - p.y
			ts.append(Transform3D(Basis.from_scale(Vector3(1, h, 1)), p + Vector3.UP * h * 0.5))
	_multi(cable, ts, [], [], 900.0)
	# portiques de passage
	var ar := []
	for sp in PASSAGES:
		var r := piste.repere(sp)
		var i := int(sp / Piste.PAS)
		var h := piste.haut_pesanteur(sp)
		var a := (r[1] as Vector3).slide(h).normalized()
		ar.append(Transform3D(Basis(h.cross(-a), h, -a), r[0] + h * piste.profil(1.0, piste.creux[i]) * 0.6))
	_multi(maillage("arche"), ar)
	# panneaux de virage, à l'extérieur des courbes serrées
	var vi := []
	var i := 10
	while i < piste.n - 8:
		var c := piste.courbe[i]
		if absf(c) > 0.0085 and not piste.dans_vide(i * Piste.PAS, 6.0):
			var ext := signf(c)                 # virage à gauche : panneau à droite, chevrons vers la gauche
			var p := piste.pos[i] + piste.droite[i] * ext * (Piste.LARGE + 1.3) + piste.haut[i] * (piste.profil(1.0, piste.creux[i]) + 0.45)
			var h := piste.haut_pesanteur(i * Piste.PAS)
			var a := (-piste.avant[i]).slide(h).normalized().rotated(h, -ext * 0.75)
			var b := Basis(h.cross(a), h, a)
			if ext > 0.0:
				b = b * Basis(Vector3(0, 0, 1), PI)          # retourné : les chevrons pointent de l'autre côté
				p += h * 3.1
			vi.append(Transform3D(b, p))
			i += 7
		else:
			i += 1
	_multi(maillage("virage"), vi, [], [], 500.0)
	# poutre du monorail et ses suspentes
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sus := []
	for k in range(0, piste.n - 2, 2):
		var q := []
		for j in [k, k + 2]:
			var p := _voie(j * Piste.PAS, -19.0, 16.0)
			var d := piste.cote[j]
			q.append([p - d * 0.45 + Vector3.UP * 0.9, p + d * 0.45 + Vector3.UP * 0.9, p + d * 0.45, p - d * 0.45])
		for f in 4:
			for v in [q[0][f], q[1][f], q[1][(f + 1) % 4], q[0][f], q[1][(f + 1) % 4], q[0][(f + 1) % 4]]:
				st.add_vertex(v)
		if k % 16 == 0:
			var p := _voie(k * Piste.PAS, -19.0, 16.8)
			var h: float = plafond(p.z) + 10.0 - p.y
			sus.append(Transform3D(Basis.from_scale(Vector3(2.6, h, 2.6)), p + Vector3.UP * h * 0.5))
	st.generate_normals()
	var mp := StandardMaterial3D.new()
	mp.albedo_color = Color(0.24, 0.26, 0.55)
	mp.cull_mode = BaseMaterial3D.CULL_DISABLED
	_poser_mesh(st.commit(), mp)
	_multi(cable, sus, [], [], 1200.0)


## Point d'une voie parallèle à la route (écart latéral et hauteur constants, sans suivre le dévers)
func _voie(d: float, cote: float, h: float) -> Vector3:
	var f := clampf(d / Piste.PAS, 0.0, piste.n - 1.001)
	var i := int(f)
	var u := f - i
	var r := piste.cote[i].lerp(piste.cote[i + 1], u)
	return piste.pos[i].lerp(piste.pos[i + 1], u) + Vector3(r.x, 0, r.z).normalized() * cote + Vector3.UP * h


# ---------------------------------------------------------------- circulation

func _circulation() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var par := {}
	var liste := []
	for v in VOIES.size():
		var nb: int = VOIES[v][4]
		for k in nb:
			var mod: String = MODELES[rng.randi() % MODELES.size()]
			par[mod] = int(par.get(mod, 0)) + 1
			liste.append([mod, v, (k + rng.randf_range(0.1, 0.9)) / nb * piste.longueur, float(VOIES[v][3]) * rng.randf_range(0.94, 1.06), rng.randf_range(-1.6, 1.6), rng.randf() * TAU])
	var mms := {}
	var rang := {}
	for mod in par:
		var ts := []
		var cs := []
		for k in int(par[mod]):
			ts.append(Transform3D.IDENTITY)
			cs.append([Color.WHITE, Color(0.75, 0.8, 1.6), Color(1.5, 0.8, 1.5), Color(0.8, 1.5, 1.5), Color(0.55, 0.5, 0.8)][rng.randi() % 5])
		var n := _multi(maillage(mod), ts, cs)
		n.custom_aabb = AABB(Vector3(-3000, -1500, -4000), Vector3(6000, 3000, 6000))
		mms[mod] = n.multimesh
		rang[mod] = 0
	for l in liste:
		_vehicules.append([mms[l[0]], rang[l[0]], l[1], l[2], l[3], l[4], l[5]])
		rang[l[0]] = int(rang[l[0]]) + 1
	var tw := []
	for k in 12:
		tw.append(Transform3D.IDENTITY)
	var nw := _multi(maillage("wagon"), tw)
	nw.custom_aabb = AABB(Vector3(-3000, -1500, -4000), Vector3(6000, 3000, 6000))
	_wagons = nw.multimesh
	for k in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = maillage("koi")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.scale = Vector3.ONE * (0.75 if k else 0.9)
		mi.custom_aabb = AABB(Vector3(-40, -30, -50), Vector3(80, 60, 100))
		add_child(mi)
		_kois.append(mi)
	_rouler(0.0)


func _rouler(dt: float) -> void:
	var L := piste.longueur
	for v in _vehicules:
		var vo: Array = VOIES[v[2]]
		var sens: float = vo[2]
		v[3] = fposmod(float(v[3]) + float(v[4]) * sens * dt, L)
		var d: float = v[3]
		var f := d / Piste.PAS
		var i := mini(int(f), piste.n - 2)
		var u := f - i
		var r := piste.cote[i].lerp(piste.cote[i + 1], u)
		var p := piste.pos[i].lerp(piste.pos[i + 1], u) + r * (float(vo[0]) + float(v[5])) + Vector3.UP * (float(vo[1]) + sin(_t * 1.3 + float(v[6])) * 0.5)
		var z := piste.avant[i].lerp(piste.avant[i + 1], u) * sens
		var x := Vector3.UP.cross(z).normalized()
		(v[0] as MultiMesh).set_instance_transform(v[1], Transform3D(Basis(x, z.cross(x), z).scaled(Vector3.ONE * 1.35), p))
	for k in 12:
		var d := fposmod(_t * 31.0 + (k / 4) * L / 3.0 - (k % 4) * 15.7, L)
		var a := _voie(d, -19.0, 15.6)
		var z := (_voie(d + 4.0, -19.0, 15.6) - _voie(d - 4.0, -19.0, 15.6)).normalized()
		if z.length() < 0.5:
			z = Vector3.FORWARD
		var x := Vector3.UP.cross(z).normalized()
		_wagons.set_instance_transform(k, Transform3D(Basis(x, z.cross(x), z), a))
	for k in _kois.size():
		var d := fposmod(_t * 13.0 + 330.0 + k * L * 0.5, L)
		var p := _voie(d, 15.0 * sin(d * 0.012 + k), 34.0 + 5.0 * sin(d * 0.03))
		var p2 := _voie(minf(d + 5.0, L), 15.0 * sin((d + 5.0) * 0.012 + k), 34.0 + 5.0 * sin((d + 5.0) * 0.03))
		if p.distance_to(p2) > 0.5:
			var e := _kois[k].scale.x
			var z := (p2 - p).normalized()
			var x := Vector3.UP.cross(z).normalized()
			_kois[k].transform = Transform3D(Basis(x, z.cross(x), z).scaled(Vector3.ONE * e), p)


# ---------------------------------------------------------------- éclats de lune à ramasser

func _poser_eclats() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 14
	var d := 90.0
	while d < piste.longueur - 60.0:
		var u0 := rng.randf_range(-0.6, 0.6)
		var u1 := clampf(u0 + rng.randf_range(-0.7, 0.7), -0.7, 0.7)
		if not piste.dans_vide(d + 12.0, 26.0):
			for k in 6:
				_eclats.append([d + k * 5.0, piste.point(d + k * 5.0, lerpf(u0, u1, k / 5.0), 1.0)])
		d += rng.randf_range(80.0, 120.0)
	for v in Piste.SAUTS:                    # un arc au-dessus du vide
		for k in 7:
			var a: float = k / 6.0
			_eclats.append([v[0] + a * v[1], piste.point(v[0] + a * v[1], 0.0, 3.2 + sin(a * PI) * 1.6)])
	_eclats.sort_custom(func(a, b): return a[0] < b[0])
	var m := SphereMesh.new()
	m.radius = 0.34
	m.height = 1.1
	m.radial_segments = 4
	m.rings = 1
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = "shader_type spatial;\nrender_mode unshaded;\nvarying float k;\nvoid vertex() {\n\tfloat a = TIME * 2.6 + MODEL_MATRIX[3].x + MODEL_MATRIX[3].z;\n\tmat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));\n\tVERTEX.xz = r * VERTEX.xz;\n\tVERTEX.y += sin(a * 0.8) * 0.12;\n\tk = NORMAL.x * cos(a) + NORMAL.y * 0.5;\n}\nvoid fragment() {\n\tALBEDO = mix(vec3(0.3, 0.75, 1.0), vec3(1.0, 1.0, 1.0), step(0.1, k)) * 1.35;\n}\n"
	m.material = mat
	mesh_eclat = m
	var ts := []
	for e in _eclats:
		ts.append(Transform3D(Basis.IDENTITY, e[1]))
	_mm_eclats = _multi(m, ts, [], [], 0.0).multimesh


func total_eclats() -> int:
	return _eclats.size()


func _remettre() -> void:
	phase = "pret"
	chrono = 0.0
	eclats = 0
	_vus = 0
	s = 0.0
	_sol_s = 0.0
	nouveau = false
	planetes.remettre()
	for i in _eclats.size():
		_mm_eclats.set_instance_transform(i, Transform3D(Basis.IDENTITY, _eclats[i][1]))
		_eclats[i].resize(2)


# ================================================================ jeu

func _physics_process(dt: float) -> void:
	if not visible or not construit:
		return
	_t += dt
	_rouler(dt)
	if occupe:
		return
	if not planetes.vol.is_empty():
		planetes.voler(dt)
		return
	var p := to_local(heros.global_position)
	var pl := planetes.chercher(p)
	s = piste.proche(p, s if p.distance_to(piste.repere(s)[0]) < 130.0 else -1.0)
	profondeur = maxf(-p.y, 0.0)
	passage_t = maxf(passage_t - dt, 0.0)
	_elan_libre = maxf(_elan_libre - dt, 0.0)
	var r := piste.repere(s)
	var sur_piste := pl < 0 and p.z < -1.0 and s < piste.longueur - 2.0
	var o: Vector3 = p - r[0]
	var h := Vector3.UP
	if pl >= 0:
		h = planetes.haut(pl, p)
	elif sur_piste:
		h = piste.haut_pesanteur(s, clampf(o.dot(r[2]), -9.0, 9.0))
	heros.haut_vise = h
	if heros.au_sol and sur_piste:
		_sol_s = s
	if heros.au_sol and pl < 0:
		planetes.derniere = -1
	planetes.ramasser(p)
	# tombé : sous la route, dans le sens où il tombe
	if pl < 0 and (o.dot(h) < (-30.0 if h.y > 0.99 else -13.0) or (h.y < 0.99 and o.length() > 45.0)):
		relever()
		return
	_course(dt, p, sur_piste)
	_invites()
	_suivre_skate(dt, r[1])


func _course(dt: float, p: Vector3, sur_piste: bool) -> void:
	if phase == "pret" and sur_piste and s > 3.0:
		if s > 60.0:
			return                          # arrivé là autrement : pas de chrono
		phase = "course"
		chrono = 0.0
		Bruits.jouer(heros, "depart", heros.global_position)
		monde.interface.annoncer("DESCENDS !", CYAN, "%d MÈTRES PLUS BAS" % int(-piste.pos[piste.n - 1].y))
	if phase == "course":
		chrono += dt
		while _vus < PASSAGES.size() and s > PASSAGES[_vus]:
			_vus += 1
			if _vus > 1:
				passage_t = 2.0
				Bruits.jouer(heros, "gemme", heros.global_position, 0.75, 4.0)
		if s >= piste.longueur - 6.0:
			_arriver()
	# éclats
	for i in _eclats.size():
		var e: Array = _eclats[i]
		if e[0] < s - 8.0 or e.size() > 2:
			continue
		if e[0] > s + 8.0:
			break
		if (e[1] as Vector3).distance_to(p + heros.grav.y * 0.9) < 2.0:
			e.append(true)
			eclats += 1
			_mm_eclats.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), e[1]))
			Bruits.jouer(heros, "gemme", heros.global_position, 1.0 + 0.04 * (eclats % 12), -2.0)
			Vfx.gerbe(self, heros.global_position + heros.grav.y, "magie", 8, 0.5, CYAN)
			if heros.skate.sur:
				heros.skate.points += 20.0 if not heros.skate.noms.is_empty() else 0.0
	# plaques d'élan
	if _elan_libre <= 0.0 and heros.au_sol:
		for e in ELANS:
			if absf(s - e[0]) < 5.5 and p.distance_to(piste.point(e[0], e[1])) < 5.9 and absf((p - piste.point(s, e[1])).dot(piste.repere(s)[2])) < 2.3:
				_elan_libre = 1.0
				var a: Vector3 = piste.repere(s)[1]
				if heros.skate.sur:
					heros.skate.vit = clampf(heros.skate.vit + 13.0, 40.0, heros.skate.vmax)
				else:
					var al := heros.grav.transposed() * a
					heros.velocity += Vector3(al.x, 0, al.z) * 22.0
				heros.secouer(0.25)
				heros.impact(0.35)
				Bruits.jouer(heros, "dash", heros.global_position, 0.7, 4.0)
				Vfx.onde(self, heros.global_position + heros.grav.y * 0.2, CYAN, 4.0, 0.35, heros.grav.y)


func _arriver() -> void:
	phase = "fini"
	nouveau = record <= 0.0 or chrono < record
	if nouveau:
		record = chrono
	Bruits.jouer(heros, "niveau", heros.global_position)
	monde.interface.annoncer(temps(chrono), MAUVE if nouveau else CYAN, ("NOUVEAU RECORD   " if nouveau else "RECORD %s   " % temps(record)) + "ÉCLATS %d/%d" % [eclats, _eclats.size()])
	monde.combat.gagner_xp(15.0 + eclats * 0.8)
	monde.combat.sauver()


static func temps(v: float) -> String:
	return "%d:%04.1f" % [int(v / 60.0), fmod(v, 60.0)]


func _invites() -> void:
	var t := ""
	for a in [cab_depart, cab_village, cab_retour]:
		if a.pret():
			t = "%s : %s" % [Touches.nom("agir"), "REMONTER AU VILLAGE" if a.vers == "village" else "RETOURNER AU DÉPART"]
	if t == "" and planetes.invite() != "":
		t = "%s : %s" % [Touches.nom("agir"), planetes.invite()]
	monde.interface.invite = t


## En skate, sans toucher la souris, la caméra se replace doucement derrière la planche et regarde la pente
func _suivre_skate(dt: float, a: Vector3) -> void:
	if not heros.skate.sur or heros.vue_libre > 0.0 or heros.skate.vit < 6.0 or heros.skate.etat == "chute":
		return
	var k := 1.0 - exp(-dt * 1.9)
	heros.yaw_cam = lerp_angle(heros.yaw_cam, heros.skate.cap + PI, k)
	heros.pitch_cam = lerpf(heros.pitch_cam, clampf(asin(clampf(a.dot(heros.grav.y), -1.0, 1.0)) - 0.1, -0.6, 0.1), k)


## Tombé dans le vide : on repart d'où l'on était (ou de l'élan avant le saut manqué)
func relever() -> void:
	var d := maxf(_sol_s - 8.0, 2.0)
	for v in Piste.SAUTS:
		if d > v[0] - 60.0 and d < v[0] + v[1] + 2.0:
			d = v[0] - 78.0
	var skate := heros.skate.sur
	if skate:
		heros.skate.descendre()
	heros.velocity = Vector3.ZERO
	heros.pique = false
	heros._dash_t = 0.0
	if phase == "pret" and planetes.derniere >= 0:
		# tombé d'une planète : on y revient, près du tremplin suivant
		var t: Dictionary = planetes.tremplins[planetes.derniere]
		heros.gravite_nette(t.hb)
		heros.global_position = to_global(t.b + (t.hb as Vector3) * 0.4)
	elif phase == "pret":
		heros.gravite_nette(Vector3.UP)
		heros.global_position = to_global(Vector3(0, 0.3, 12))
		heros.yaw_cam = 0.0
	else:
		heros.gravite_nette(piste.haut_pesanteur(d))
		var a: Vector3 = heros.grav.transposed() * (piste.repere(d)[1] as Vector3)
		heros.global_position = to_global(piste.point(d, 0.0, 0.4))
		heros.yaw_cam = atan2(-a.x, -a.z)
		heros.pitch_cam = -0.3
		heros._cap = heros.yaw_cam + PI
		s = d
		if skate:
			heros.velocity = a * 14.0
			heros.skate.monter()
	heros.pivot_cam.global_position = heros.global_position + heros.grav.y * 1.55
	monde.ecran.flash_ecran(0.6)
	Bruits.jouer(heros, "cristal", heros.global_position)
	Vfx.gerbe(self, heros.global_position + heros.grav.y, "magie", 40, 1.2, VIOLET)


# ================================================================ trajets

func agir() -> bool:
	if occupe:
		return false
	for a in [gare, cab_depart, cab_village, cab_retour]:
		if a and a.is_visible_in_tree() and a.pret():
			match a.vers:
				"envers":
					descendre()
				"village":
					remonter(a)
				"depart":
					retour_depart()
			return true
	return visible and construit and planetes.decoller()


func _unhandled_input(e: InputEvent) -> void:
	if occupe and (Touches.appui(e, "agir") or Touches.appui(e, "saut")):
		_passer = true


## Le héros se place au milieu de la cabine et regarde les portes
func _monter_dans(a: Ascenseur) -> void:
	occupe = true
	_passer = false
	monde.interface.invite = ""
	monde.combat.relacher()
	if heros.skate.sur:
		heros.skate.descendre()
	heros.fige = true
	heros.velocity = Vector3.ZERO
	a.bloque = true
	var tw := create_tween()
	tw.tween_property(heros, "global_position", a.cabine.to_global(Vector3(0, 0.15, 0)), 0.3)
	heros._cap = a.global_rotation.y
	await tw.finished
	await _attendre(0.45)
	Bruits.jouer(a, "sonnette", heros.global_position)


func _attendre(t: float) -> void:
	await get_tree().create_timer(t, false, true).timeout


## La cabine bouge avec le héros dedans
func _glisser(a: Ascenseur, y0: float, y1: float, duree: float) -> void:
	var t := 0.0
	while t < duree:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		var u := clampf(t / duree, 0.0, 1.0)
		a.cabine.position.y = lerpf(y0, y1, u * u)
		heros.global_position = a.cabine.to_global(Vector3(0, 0.15, 0))


func descendre() -> void:
	await _monter_dans(gare)
	_glisser(gare, 0.0, -3.2, 1.3)
	await _attendre(0.65)
	await voile.aller(1.0, 0.5)
	await _attendre(0.7)
	gare.cabine.position.y = 0.0
	gare.bloque = false
	await get_tree().process_frame
	entrer()
	await _trajet()
	arriver(cab_depart)
	monde.interface.annoncer("SAKASA", VIOLET, "LE MONDE À L'ENVERS")


## Bascule dans le monde du dessous (ciel, lumière, interface) ; construit la ville la première fois
func entrer() -> void:
	construire()
	_remettre()
	heros.gravite_nette(Vector3.UP)
	visible = true
	monde.basculer_dessous(true)
	heros.skate.rails = rails
	heros.skate.vmax = 54.0
	var so := monde._soleil
	if _soleil.is_empty():
		_soleil = [so.rotation, so.light_color, so.light_energy]
	so.rotation = Vector3(-0.85, 2.5, 0.0)
	so.light_color = Color(0.62, 0.66, 1.0)
	so.light_energy = 0.75
	monde.ecran.changer_ambiance(env)
	regler()


func sortir() -> void:
	visible = false
	planetes.vol = {}
	heros.en_vol = false
	heros.gravite_nette(Vector3.UP)
	heros.skate.rails = monde.rails
	heros.skate.vmax = Skate.VMAX
	monde._soleil.rotation = _soleil[0]
	monde._soleil.light_color = _soleil[1]
	monde._soleil.light_energy = _soleil[2]
	monde.basculer_dessous(false)
	monde.ecran.changer_ambiance(monde._env)


func arriver(a: Ascenseur) -> void:
	a.cabine.position.y = 0.0
	a.ecran.text = "RC"
	heros.en_vol = false
	heros.gravite_nette(Vector3.UP)
	heros.global_position = a.cabine.to_global(Vector3(0, 0.15, 0))
	heros.velocity = Vector3.ZERO
	heros._cap = a.global_rotation.y
	heros.yaw_cam = a.global_rotation.y + PI
	heros.pitch_cam = -0.16
	heros.pivot_cam.global_position = heros.global_position + Vector3.UP * 1.55
	heros.fige = false
	heros.cam.make_current()
	a.bloque = false
	occupe = false
	Bruits.jouer(a, "sonnette", heros.global_position)


## La descente. D'abord dans la cabine, filmée du coin du plafond : le néon saute, la pesanteur lâche et le héros se
## retrouve debout au plafond. Puis dehors : une ville debout… la vue se retourne, et tout pend du plafond.
func _trajet() -> void:
	var a := cab_depart
	a.bloque = true
	var haut := plafond(31.0) + 6.0
	var y0 := haut + 128.0
	cam.make_current()
	cam.fov = 88.0
	monde.interface.trajet = 0.0
	var t := 0.0
	var duree := 13.0
	var fondu := false
	var avant := a.cabine.global_basis.z
	while t < duree and not _passer:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		var y: float
		if t < 5.0:
			var u := t / 5.0
			y = lerpf(y0, haut, u * u * 0.6 + u * 0.4)
		else:
			var u := clampf((t - 5.0) / (duree - 5.0), 0.0, 1.0)
			y = haut * pow(1.0 - u, 1.75)
		a.cabine.position.y = y
		a.ecran.text = "-%d" % clampi(int(t / duree * 99.0) + 1, 1, 99)
		if t < DEHORS:
			# il décolle, bascule, puis ses pieds trouvent le plafond
			var k := smoothstep(2.0, 4.0, t)
			var h := Vector3.UP.rotated(avant, PI * k)
			heros.en_vol = k > 0.02 and k < 0.98
			heros.gravite_nette(h, false)
			heros.global_position = a.cabine.to_global(Vector3(0, lerpf(1.05, 1.92, k), 0)) - h * 0.9
			var saute := (t > 1.8 and t < 2.2) or (t > 4.0 and t < DEHORS - 0.1)
			a.lampe.light_energy = 0.0 if t > DEHORS - 0.1 else (1.2 if not saute or randf() > 0.4 else 0.15)
			var c := Vector3(1.12, 2.62, 1.12)
			var tangue := sin(t * 23.0) * 0.004 + sin(t * 9.0) * 0.006
			cam.global_transform = a.cabine.global_transform * Transform3D(Basis.looking_at(Vector3(-0.28, 1.25, -0.35) - c, Vector3.UP) * Basis(Vector3(0, 0, 1), tangue), c)
		else:
			if heros.en_vol or not heros.droit:
				heros.en_vol = false
				heros.gravite_nette(Vector3.UP)
				cam.fov = 62.0
				a.lampe.light_energy = 1.2
			heros.global_position = a.cabine.to_global(Vector3(0, 0.15, 0))
			# dans le puits, la caméra reste contre la paroi ; dehors, elle s'écarte et la cabine laisse voir la ville
			var dehors := smoothstep(4.4, 7.6, t)
			var ang := 0.5 + t * 0.1
			var ray := lerpf(6.3, 15.0, dehors)
			# la vue est déjà retournée quand on sort de la roche, puis elle se remet d'aplomb
			var roulis := PI + PI * smoothstep(7.9, 9.9, t)
			var c := Vector3(0, y + 1.5, 31.0)
			cam.position = c + Vector3(sin(ang) * ray, lerpf(1.2, 4.5, dehors), cos(ang) * ray)
			var vise := c.lerp(c + Vector3(0, -6.0, -40.0), dehors * 0.7)
			cam.basis = Basis.looking_at((vise - cam.position).normalized(), Vector3.UP) * Basis(Vector3(0, 0, 1), roulis)
		monde.interface.trajet = t / duree
		if not fondu and t > 0.05:
			fondu = true
			voile.aller(2.0, 0.55)
	if _passer or t >= duree:
		if voile.k < 1.0 or voile.k > 1.99:
			voile.k = 0.0
			await voile.aller(1.0, 0.35)
	a.lampe.light_energy = 1.2
	monde.interface.trajet = -1.0
	voile.k = 1.0
	voile.aller(2.0, 0.5)


func remonter(a: Ascenseur) -> void:
	await _monter_dans(a)
	_glisser(a, 0.0, 9.0, 1.4)
	await _attendre(0.7)
	await voile.aller(1.0, 0.5)
	await _attendre(0.75)
	a.cabine.position.y = 0.0
	a.bloque = false
	sortir()
	arriver(gare)
	await _attendre(0.2)
	voile.aller(2.0, 0.5)


func retour_depart() -> void:
	await _monter_dans(cab_retour)
	_glisser(cab_retour, 0.0, 9.0, 1.4)
	await _attendre(0.7)
	await voile.aller(1.0, 0.5)
	await _attendre(0.75)
	cab_retour.cabine.position.y = 0.0
	cab_retour.bloque = false
	_remettre()
	arriver(cab_depart)
	await _attendre(0.1)
	voile.aller(2.0, 0.5)
