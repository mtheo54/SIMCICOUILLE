class_name Envers
extends Node3D
## LE MONDE À L'ENVERS (SAKASA, 逆街) : sous la terre des hommes, une ville futuriste pend du plafond, tête en bas.
## Le ciel, les étoiles et la lune sont EN BAS. Une seule route, qui ne fait que descendre entre les tours.
## Huit quartiers se suivent, chacun avec son décor, son ciel et son plafond (voir Biomes). La pesanteur suit la route quand
## celle-ci se vrille.
## Tout est construit à la première descente, puis gardé (invisible) quand on remonte.

const FOND := -1500.0                    # altitude du quai de départ
const KIT := "res://assets/envers/%s.glb"
const CYAN := Color(0.25, 0.88, 1.0)
const BLEU := Color(0.16, 0.36, 1.0)
const VIOLET := Color(0.56, 0.2, 1.0)
const MAUVE := Color(0.85, 0.35, 1.0)
const RAYONS := {"tour_a": 37.0, "tour_b": 33.0, "tour_c": 39.0, "tour_d": 26.0, "tour_e": 32.0, "tour_f": 36.0}       # rayon au sol
const FACES := {"tour_a": 29.0, "tour_b": 28.0, "tour_c": 34.0, "tour_d": 25.0, "tour_e": 27.0, "tour_f": 25.0, "pagode": 20.0, "usine_a": 24.0}       # de l'axe à la façade : celles-ci portent des enseignes
## voies aériennes : [écart latéral, hauteur, sens, vitesse, nombre]
const VOIES := [[27.0, 13.0, 1.0, 34.0, 13], [32.0, 22.0, -1.0, 27.0, 13], [-29.0, -7.0, 1.0, 38.0, 12], [-31.0, 30.0, -1.0, 30.0, 12],
	[24.0, -14.0, -1.0, 24.0, 10], [6.0, 44.0, 1.0, 46.0, 10], [-11.0, 58.0, -1.0, 40.0, 10]]
const MODELES := ["aero_auto", "aero_auto", "aero_auto", "aero_moto", "aero_camion", "aero_bus"]
const FENETRE := 1600.0                  # les véhicules ne circulent que sur ce tronçon autour du héros
const TRAFIC := ["centre", "port", "usine", "lanternes", "ciel"]        # ailleurs, seules les voies hautes sont ouvertes
const DEHORS := 4.75                     # moment du trajet où l'on voit la cabine de l'extérieur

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
var biome := 0                           # quartier où se trouve le héros
var _melange_vu := ""
var _ciel: ShaderMaterial
var _poussieres: Array[GPUParticles3D] = []
var _s_z := PackedFloat32Array()         # distance le long de la route en face de chaque rangée du plafond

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
var _elan_libre := 0.0
var _eclats: Array = []                  # [distance, position]
var _mm_eclats: MultiMesh
var _vehicules: Array = []               # [multimesh, rang, voie, distance, vitesse, décalage, phase]
var _wagons: MultiMesh
var _ouvert: Array[bool] = []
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
	_ciel = env.sky.sky_material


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
	_melange_vu = ""
	_ambiance()
	env.fog_aerial_perspective = 0.0
	if monde.cam:
		monde.cam.far = 2400.0
	monde._soleil.directional_shadow_max_distance = minf(monde._soleil.directional_shadow_max_distance, 160.0)


## Couleurs du quartier (fondues sur 90 m d'un quartier à l'autre) : ciel, brume, lumière
func _ambiance() -> void:
	if piste == null:
		return
	var m := piste.melange(s)
	var i: int = m[0]
	var j: int = m[1]
	var u := snappedf(m[2], 0.025)
	var cle := "%d %d %.3f" % [i, j, u]
	if cle == _melange_vu:
		return
	_melange_vu = cle
	env.fog_light_color = Biomes.couleur("brume", i, j, u)
	env.fog_density = Biomes.nombre("densite", i, j, u)
	env.ambient_light_color = Biomes.couleur("ambiante", i, j, u)
	monde._soleil.light_color = Biomes.couleur("soleil", i, j, u)
	_ciel.set_shader_parameter("horizon", Biomes.couleur("ciel", i, j, u))
	_ciel.set_shader_parameter("nuages", Biomes.couleur("nuages", i, j, u))
	_ciel.set_shader_parameter("taille_lune", Biomes.nombre("lune", i, j, u))
	_ciel.set_shader_parameter("aurore", Biomes.nombre("aurore", i, j, u))
	for k in _poussieres.size():
		_poussieres[k].emitting = k == i


## Lucioles, pluie qui remonte, braises, pétales, neige… : un nuage de particules par quartier, qui suit le héros
func _poussiere() -> void:
	for b in Biomes.LISTE:
		var d: Array = b.poussiere
		var gp := GPUParticles3D.new()
		gp.amount = d[5]
		gp.lifetime = 3.0
		gp.emitting = false
		gp.local_coords = false
		gp.visibility_aabb = AABB(Vector3(-120, -80, -120), Vector3(240, 160, 240))
		gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(27, 13, 27)
		pm.gravity = Vector3.ZERO
		pm.direction = Vector3.UP
		pm.spread = clampf(float(d[3]) * 22.0, 0.0, 60.0)
		pm.initial_velocity_min = float(d[2]) * 0.6
		pm.initial_velocity_max = float(d[2]) * 1.4
		pm.turbulence_enabled = float(d[3]) > 0.5
		pm.turbulence_noise_strength = float(d[3])
		pm.turbulence_influence_max = 0.12
		pm.scale_min = 0.5
		pm.scale_max = 1.3
		var cv := Curve.new()
		for q in [Vector2(0, 0), Vector2(0.15, 1), Vector2(0.8, 1), Vector2(1, 0)]:
			cv.add_point(q)
		var ct := CurveTexture.new()
		ct.curve = cv
		pm.scale_curve = ct
		gp.process_material = pm
		var me := SphereMesh.new()
		me.radial_segments = 4
		me.rings = 1
		me.radius = d[1]
		me.height = float(d[1]) * 2.0 * float(d[4])
		var ma := StandardMaterial3D.new()
		ma.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ma.albedo_color = d[0]
		me.material = ma
		gp.draw_pass_1 = me
		add_child(gp)
		_poussieres.append(gp)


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
	_poussiere()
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
		var dz := INF
		var ss := 0.0
		for j in range(0, piste.n, 2):
			var e := absf(piste.pos[j].z - zz)
			if e < 90.0:
				y = maxf(y, piste.pos[j].y)
			if e < dz:
				dz = e
				ss = j * Piste.PAS
		_s_z.append(ss)
		var m := piste.melange(ss)
		_toits[i] = y + (z - zz) * 0.2 + Biomes.nombre("plafond", m[0], m[1], m[2])
	_toits = Piste._lisser(_toits, 3)


func plafond(z: float) -> float:
	var f := clampf((z - _z0) / 50.0, 0.0, _toits.size() - 1.001)
	return lerpf(_toits[int(f)], _toits[int(f) + 1], f - int(f))


# ---------------------------------------------------------------- la route

func _route() -> void:
	var i := 0
	var k := 0
	while i < piste.n - 1:
		# un tronçon ne chevauche jamais deux quartiers : la chaussée change de couleur sous le portique
		var q := piste.quartier[i]
		var j := mini(i + Piste.LIEN, piste.n - 1)
		if q + 1 < piste.debuts.size():
			j = mini(j, maxi(roundi(piste.debuts[q + 1] / Piste.PAS), i + 1))
		var b: Dictionary = Biomes.LISTE[q]
		var t := piste.troncon(i, j)
		var mi := MeshInstance3D.new()
		mi.mesh = t[0]
		mi.set_surface_override_material(0, _chaussee(q))
		mi.set_surface_override_material(1, _toon(Color(0.1, 0.09, 0.3).lerp(b.roche, 0.6)))
		mi.set_surface_override_material(2, _toon([b.a, b.b, (b.a as Color).lerp(b.b, 0.6)][k % 3], 1.7))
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
	for e in piste.elans:
		piste.ruban(st, e[0] - 5.0, e[0] + 5.0, e[1] - 0.24, e[1] + 0.24, 0.05)
	var me := ShaderMaterial.new()
	me.shader = load("res://shaders/elan.gdshader")
	_poser_mesh(st.commit(), me)
	# tremplins au bord des sauts
	for v in piste.sauts:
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
	for b in piste.barres:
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


func _chaussee(q: int) -> ShaderMaterial:
	var cle := "route%d" % q
	if not _meshes.has(cle):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/route_envers.gdshader")
		var b: Dictionary = Biomes.LISTE[q]
		m.set_shader_parameter("rive", b.a)
		m.set_shader_parameter("rive_2", b.b)
		m.set_shader_parameter("roche", b.roche)
		_meshes[cle] = m
	return _meshes[cle]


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
			var x := (-1.0 if k < 3 else 1.0) * 24.5
			ts.append((q as Node3D).transform * Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(6.0, 12.0, 1.0)), Vector3(x, 9.0, 8.0 + (k % 3) * 11.0)))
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
	var teintes := []                         # [couleur de la roche, (rues allumées, eau)]
	for j in _toits.size():
		var m := piste.melange(_s_z[j])
		teintes.append([Biomes.couleur("roche", m[0], m[1], m[2]).srgb_to_linear(), Vector2(Biomes.nombre("rues", m[0], m[1], m[2]), Biomes.nombre("eau", m[0], m[1], m[2]))])
	var h := func(x: float, z: float) -> Vector3:
		var eau: float = teintes[clampi(roundi((z - _z0) / pas), 0, _toits.size() - 1)][1].y
		return Vector3(x, plafond(z) + lerpf(10.0 + br.get_noise_2d(x, z) * 26.0, 0.0, eau), z)       # la mer, elle, est lisse
	for i in nx:
		for j in _toits.size() - 1:
			var x := x0 + i * pas
			var z := _z0 + j * pas
			var a: Vector3 = h.call(x, z)
			var b: Vector3 = h.call(x + pas, z)
			var c: Vector3 = h.call(x + pas, z + pas)
			var d: Vector3 = h.call(x, z + pas)
			for v in [[a, 0], [c, 1], [b, 0], [a, 0], [d, 1], [c, 1]]:
				st.set_color(teintes[j + v[1]][0])
				st.set_uv(teintes[j + v[1]][1])
				st.add_vertex(v[0])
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


## Rayon au sol d'un modèle suspendu
func _rayon(nom: String) -> float:
	if RAYONS.has(nom):
		return RAYONS[nom]
	var b := maillage(nom).get_aabb()
	return maxf(maxf(-b.position.x, b.end.x), maxf(-b.position.z, b.end.z))


func _tours() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var places: Array = []                 # {x, z, r, nom, ech (Vector3), ang, d (à la route), s, y, b (quartier)}
	var par2 := PackedVector2Array()
	for i in range(0, piste.n, 5):
		par2.append(Vector2(piste.pos[i].x, piste.pos[i].z))
	# au cœur des spirales : un seul objet, étiré du plafond jusque sous le dernier tour
	for q in Biomes.LISTE.size():
		if not Biomes.LISTE[q].has("coeur"):
			continue
		var co: Array = Biomes.LISTE[q].coeur
		var sv: float = piste.debuts[q] + float(co[0])
		var r0 := piste.repere(sv)
		var c0: float = piste.courbe[int(sv / Piste.PAS)]
		var cv: Vector3 = r0[0] - Vector3(r0[2].x, 0, r0[2].z).normalized() / c0
		var bas := INF
		for i in range(int(piste.debuts[q] / Piste.PAS), mini(int(piste.debuts[q] / Piste.PAS) + 200, piste.n)):
			if absf(piste.courbe[i]) > absf(c0) * 0.8 and Vector2(piste.pos[i].x - cv.x, piste.pos[i].z - cv.z).length() < 60.0:
				bas = minf(bas, piste.pos[i].y)
		var y := plafond(cv.z) + 14.0
		places.append({"x": cv.x, "z": cv.z, "r": 24.0, "nom": co[1], "ech": Vector3(co[2], (y - bas + 22.0) / float(co[3]), co[2]), "ang": 0.4, "d": 45.0, "s": sv, "y": y, "b": q})
	for essai in 7600:
		var i := rng.randi() % piste.n
		var p := piste.pos[i]
		var d := piste.droite[i]
		var q := piste.quartier[i]
		var bio: Dictionary = Biomes.LISTE[q]
		var pres := essai < 3600
		var e := rng.randf_range(44.0, 105.0) if pres else rng.randf_range(120.0, 520.0)
		var ici := Vector2(p.x, p.z) + Vector2(d.x, d.z).normalized() * e * (1.0 if rng.randf() < 0.5 else -1.0)
		if essai % 18 == 0 and (q == 0 or q == Biomes.LISTE.size() - 1):
			ici = Vector2(p.x + rng.randf_range(-450, 450), p.z + rng.randf_range(-600, 500))       # aussi devant et derrière
		# tirage selon les poids du quartier
		var tot := 0.0
		for t in bio.tours:
			tot += float(t[1])
		var x := rng.randf() * tot
		var ty: Array = bio.tours[0]
		for t in bio.tours:
			ty = t
			x -= float(t[1])
			if x <= 0.0:
				break
		var ville := RAYONS.has(ty[0])
		var ech := rng.randf_range(ty[2], lerpf(ty[2], ty[3], 0.6)) if pres else rng.randf_range(lerpf(ty[2], ty[3], 0.2), float(ty[3]) * 1.12)
		var r := _rayon(ty[0]) * ech
		if ici.distance_to(Vector2(0, 31)) < r + 30.0:
			continue
		var ecart := (16.0 if pres else 52.0) if ville else (3.0 if pres else 26.0)
		var ok := true
		for t in places:
			var l := r + float(t.r) + ecart
			if absf(float(t.z) - ici.y) < l and Vector2(t.x, t.z).distance_squared_to(ici) < l * l:
				ok = false
				break
		if not ok:
			continue
		var dm := INF
		var js := 0
		for j in par2.size():
			var dd := par2[j].distance_squared_to(ici)
			if dd < dm:
				dm = dd
				js = j
		dm = sqrt(dm)
		var sj := js * 5 * Piste.PAS
		# large trouée devant l'ascenseur : c'est de là qu'on découvre la ville et la lune ; ailleurs, le décor laisse passer les voies aériennes
		if dm < r + (68.0 if sj < 260.0 else (36.0 if ville or TRAFIC.has(bio.cle) else 15.0)):
			continue
		if dm > 150.0 and piste.quartier[js * 5] != q:
			continue
		var y := plafond(ici.y) + 14.0 + rng.randf_range(ty[4], ty[5])
		if float(ty[4]) < 0.0:               # flotte dans le vide, à toutes les hauteurs
			y = piste.pos[js * 5].y + rng.randf_range(-90.0, 95.0)
		elif bio.eau > 0.5:
			y -= 14.0                            # posé sur la mer
		places.append({"x": ici.x, "z": ici.y, "r": r, "nom": ty[0], "ech": Vector3.ONE * ech, "ang": rng.randf() * TAU, "d": dm, "s": sj, "y": y, "b": q})
	var lots := {}
	var ts := []
	var infos := []
	var corps := StaticBody3D.new()
	add_child(corps)
	var formes := {}
	for t in places:
		var bio: Dictionary = Biomes.LISTE[t.b]
		var tangage := Basis.IDENTITY
		if bio.eau > 0.5:                    # couché le long de la surface, qui descend comme la ville
			tangage = Basis(Vector3.RIGHT, -atan((plafond(float(t.z) + 60.0) - plafond(float(t.z) - 60.0)) / 120.0))
		elif float(bio.plafond) > 250.0:
			tangage = Basis(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.0, 0.35))
		var base := Transform3D(tangage * Basis(Vector3.UP, t.ang) * Basis.from_scale(t.ech), Vector3(t.x, t.y, t.z))
		var cle := [t.nom, int(floorf(float(t.s) / 450.0))]
		if not lots.has(cle):
			lots[cle] = [[], []]
		lots[cle][0].append(base)
		lots[cle][1].append(bio.teinte if RAYONS.has(t.nom) else Color.WHITE)
		if t.d < 150.0:
			if not formes.has(t.nom):
				formes[t.nom] = maillage(t.nom).create_trimesh_shape()
			var cs := CollisionShape3D.new()
			cs.shape = formes[t.nom]
			cs.transform = base
			corps.add_child(cs)
		# enseignes en drapeau, tournées vers ceux qui descendent
		if t.d < 230.0 and FACES.has(t.nom) and t.d > 46.0:
			var rp := piste.repere(t.s)
			var vers := Vector3(rp[0].x - t.x, 0, rp[0].z - t.z).normalized()
			var cap := atan2(-rp[1].x, -rp[1].z)
			for k in rng.randi_range(2, 4) if RAYONS.has(t.nom) else rng.randi_range(0, 2):
				var h := rng.randf_range(11.0, 21.0) * (1.0 if t.d < 110.0 else 1.6)
				var w := h * 0.5
				var pt: Vector3 = Vector3(t.x, rp[0].y + rng.randf_range(-12.0, 58.0), t.z) + vers * (float(FACES[t.nom]) * t.ech.x * 0.86 + w * 0.5) + Vector3(cos(cap), 0, -sin(cap)) * rng.randf_range(-6, 6)
				ts.append(Transform3D(Basis(Vector3.UP, cap + rng.randf_range(-0.25, 0.25)) * Basis.from_scale(Vector3(w, h, 1.0)), pt))
				infos.append(Color(float(rng.randi() % 32), rng.randf(), 1.0 if rng.randf() < 0.22 else 0.0, 0))
	for cle in lots:
		_multi(maillage(cle[0]), lots[cle][0], lots[cle][1])
	_enseignes(ts, infos)
	print("décor suspendu : %d objets, %d enseignes" % [places.size(), ts.size()])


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
	# portiques : un à l'entrée de chaque quartier, puis tous les 210 m environ
	for q in Biomes.LISTE.size():
		var ar := []
		var fin_q: float = piste.debuts[q + 1] if q + 1 < piste.debuts.size() else piste.longueur - 40.0
		var sp: float = piste.passages[q]
		while sp < fin_q - 60.0:
			var libre := not piste.dans_vide(sp, 45.0)
			for b in piste.barres:
				libre = libre and (sp < b[0] - 6.0 or sp > b[1] + 6.0)
			if libre or sp == piste.passages[q]:
				var r := piste.repere(sp)
				var h := piste.haut_pesanteur(sp)
				var a := (r[1] as Vector3).slide(h).normalized()
				ar.append(Transform3D(Basis(h.cross(-a), h, -a), r[0] + h * piste.profil(1.0, piste.creux[int(sp / Piste.PAS)]) * 0.6))
				sp += 210.0
			else:
				sp += 12.0
		_multi(maillage(Biomes.LISTE[q].arche), ar)
	_bords()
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


## Petits décors sur les parapets et longs objets qui pendent autour de la route
func _bords() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for q in Biomes.LISTE.size():
		var bio: Dictionary = Biomes.LISTE[q]
		var i0 := int(piste.debuts[q] / Piste.PAS) + 4
		var i1 := (int(piste.debuts[q + 1] / Piste.PAS) if q + 1 < piste.debuts.size() else piste.n) - 6
		if bio.bord != "":
			var ts := []
			var i := i0
			while i < i1:
				for c in [-1.0, 1.0]:
					var j := mini(i + (3 if c > 0.0 else 0), i1)
					if piste.dans_vide(j * Piste.PAS, 6.0) or (absf(piste.courbe[j]) > 0.0085 and signf(piste.courbe[j]) == c):
						continue                       # le vide, ou la place d'un panneau de virage
					var h := piste.haut[j]
					var z: Vector3 = -piste.droite[j] * c
					var p: Vector3 = piste.pos[j] + piste.droite[j] * c * (Piste.LARGE + 0.5) + h * (piste.profil(1.0, piste.creux[j]) + 0.45)
					ts.append(Transform3D(Basis(h.cross(z), h, z) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.8, 1.25)), p))
				i += rng.randi_range(6, 10)
			_multi(maillage(bio.bord), ts, [], [], 650.0)
		if bio.pendant != "":
			var ts := []
			for i in range(i0, i1, 3):
				var l: float = [rng.randf_range(15.5, 21.0), rng.randf_range(37.0, 80.0), -rng.randf_range(37.0, 80.0)][rng.randi() % 3]
				var p := _voie(i * Piste.PAS, l, rng.randf_range(-14.0, 48.0))
				var ok := true
				for j in range(maxi(i - 170, 0), mini(i + 170, piste.n), 2):
					if Vector2(piste.pos[j].x - p.x, piste.pos[j].z - p.z).length_squared() < 200.0:
						ok = false
						break
				if ok:
					var ey := maxf((plafond(p.z) + 34.0 - p.y) / 200.0, 0.9)
					ts.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(1.25, ey, 1.25)), p + Vector3.UP * 200.0 * ey))
			_multi(maillage(bio.pendant), ts, [], [], 1100.0)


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
			liste.append([mod, v, (k + rng.randf_range(0.1, 0.9)) / nb * FENETRE, float(VOIES[v][3]) * rng.randf_range(0.94, 1.06), rng.randf_range(-1.6, 1.6), rng.randf() * TAU])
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
	var s0 := s - 450.0
	var cache := Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, 900, 0))
	if _ouvert.is_empty():
		for b in Biomes.LISTE:
			_ouvert.append(TRAFIC.has(b.cle))
	var ouvert := _ouvert
	for v in _vehicules:
		var vo: Array = VOIES[v[2]]
		var sens: float = vo[2]
		# rangé dans la fenêtre qui accompagne le héros : jamais de véhicule calculé là où personne ne le voit
		var d := s0 + fposmod(float(v[3]) + float(v[4]) * sens * dt - s0, FENETRE)
		v[3] = d
		if d < 0.0 or d > L or (int(v[2]) < 5 and not ouvert[piste.quartier[int(d / Piste.PAS)]]):
			(v[0] as MultiMesh).set_instance_transform(v[1], cache)
			continue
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
		var d := clampf(s0 + fposmod(_t * 13.0 + 780.0 + k * 700.0 - s0, 1400.0), 0.0, L)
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
	for v in piste.sauts:                    # un arc au-dessus du vide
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
	biome = 0
	s = 0.0
	_sol_s = 0.0
	nouveau = false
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
	var p := to_local(heros.global_position)
	s = piste.proche(p, s if p.distance_to(piste.repere(s)[0]) < 130.0 else -1.0)
	profondeur = maxf(-p.y, 0.0)
	passage_t = maxf(passage_t - dt, 0.0)
	_elan_libre = maxf(_elan_libre - dt, 0.0)
	var r := piste.repere(s)
	var sur_piste := p.z < -1.0 and s < piste.longueur - 2.0
	var o: Vector3 = p - r[0]
	var h := Vector3.UP
	if sur_piste:
		h = piste.haut_pesanteur(s, clampf(o.dot(r[2]), -9.0, 9.0))
	heros.haut_vise = h
	if heros.au_sol and sur_piste:
		_sol_s = s
	# tombé : sous la route, dans le sens où il tombe
	if o.dot(h) < (-30.0 if h.y > 0.99 else -13.0) or (h.y < 0.99 and o.length() > 45.0):
		relever()
		return
	_ambiance()
	_quartier()
	_course(dt, p, sur_piste)
	_invites()
	_suivre_skate(dt, r[1])


## Changement de quartier : son nom s'affiche ; les particules restent autour du héros
func _quartier() -> void:
	var q := piste.quartier[clampi(int(s / Piste.PAS), 0, piste.n - 1)]
	if q != biome:
		if q > biome and phase == "course":
			passage_t = 2.0
			Bruits.jouer(heros, "gemme", heros.global_position, 0.75, 4.0)
			monde.interface.annoncer(Biomes.LISTE[q].nom, Biomes.LISTE[q].a, Biomes.LISTE[q].sous)
		biome = q
	var v := heros.grav * heros.velocity
	_poussieres[q].global_position = heros.global_position + v.limit_length(50.0) * 0.9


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
		for e in piste.elans:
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
	monde.combat.gagner_xp(20.0 + eclats * 0.5)
	monde.combat.sauver()


static func temps(v: float) -> String:
	return "%d:%04.1f" % [int(v / 60.0), fmod(v, 60.0)]


func _invites() -> void:
	var t := ""
	for a in [cab_depart, cab_village, cab_retour]:
		if a.pret():
			t = "%s : %s" % [Touches.nom("agir"), "REMONTER AU VILLAGE" if a.vers == "village" else "RETOURNER AU DÉPART"]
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
	for v in piste.sauts:
		if d > v[0] - 60.0 and d < v[0] + v[1] + 2.0:
			d = v[0] - 78.0
	var skate := heros.skate.sur
	if skate:
		heros.skate.descendre()
	heros.velocity = Vector3.ZERO
	heros.pique = false
	heros._dash_t = 0.0
	if phase == "pret":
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
	return false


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
	so.light_energy = 0.75
	monde.ecran.changer_ambiance(env)
	regler()


func sortir() -> void:
	visible = false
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
