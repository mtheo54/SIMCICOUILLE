class_name FaceCachee
extends Node3D
## LA FACE CACHÉE : l'arène de Monsieur Lune, et rien qu'à lui. Un cratère de cendre bordé de dents, au milieu de nulle part ; la ville
## n'est plus qu'une tache de lumière au-dessus de la tête. On y pèse deux fois moins lourd. Des yeux dorment dans la poussière, et ceux
## qui l'ont regardé trop longtemps sont encore là, en pierre. Ils ne bougent pas. Pas tant qu'on les regarde.

const CENTRE := Vector3(6000, -1500, 0)
const R := 40.0                          # rayon du fond, à peu près plat
const PESANTEUR := 0.55
## abris : [angle, rayon, modèle, échelle]
const DENTS := [[0.35, 19.0, 1, 1.0], [1.0, 24.0, 3, 0.95], [2.35, 15.0, 2, 1.1], [3.25, 27.0, 1, 1.1], [4.2, 18.0, 3, 0.85], [5.1, 29.0, 2, 1.25], [5.85, 31.0, 1, 0.9]]
const TROUS := [[0.9, 12.0, 4.2], [2.9, 31.0, 5.0], [4.7, 9.0, 3.4], [5.5, 21.0, 4.6], [1.9, 33.0, 4.4], [3.8, 34.0, 3.6]]

static var _grain: FastNoiseLite

var env: Environment
var noir := 0.0                          # 0 clair de terre, 1 plus rien
var rage := 0.0
var eveil := 0.0                         # yeux du sol
var statues: Array = []                  # [nœud, place d'origine]
var yeux: Array = []                     # places des yeux du sol (monde)
var _ciel: ShaderMaterial
var _yeux: MeshInstance3D
var _mat_yeux: ShaderMaterial
var _veilleuse: OmniLight3D
var _soleil: DirectionalLight3D
var _vu := -1.0
var _modeles := {}
var _rng := RandomNumberGenerator.new()


static func relief(x: float, z: float) -> float:
	if _grain == null:
		_grain = FastNoiseLite.new()
		_grain.seed = 13
		_grain.frequency = 0.05
		_grain.fractal_octaves = 3
	var r := Vector2(x, z).length()
	var n := _grain.get_noise_2d(x, z)
	var h := n * 0.4
	for t in TROUS:
		var d := Vector2(x - cos(t[0]) * t[1], z - sin(t[0]) * t[1]).length() / float(t[2])
		if d < 1.6:
			h += -0.5 * smoothstep(1.0, 0.2, d) + 0.3 * smoothstep(0.7, 1.0, d) * smoothstep(1.6, 1.0, d)
	var bord := smoothstep(R, R + 17.0, r)
	var a := atan2(z, x)
	h += bord * (6.0 + 4.0 * _grain.get_noise_2d(cos(a) * 40.0 + 300.0, sin(a) * 40.0) + n * 3.0)
	h -= smoothstep(R + 20.0, R + 90.0, r) * (24.0 - n * 16.0)
	return h


static func sol(x: float, z: float) -> float:
	return CENTRE.y + relief(x - CENTRE.x, z - CENTRE.z)


func construire(soleil: DirectionalLight3D) -> void:
	_soleil = soleil
	_rng.seed = 5
	position = CENTRE - Vector3(0, Envers.FOND, 0)
	var n: Node3D = (load(Matieres.ROBOT % "face_cachee") as PackedScene).instantiate()
	Matieres.habiller(n)
	for x in n.find_children("*", "MeshInstance3D", true, false):
		_modeles[String(x.name)] = (x as MeshInstance3D).mesh
	n.free()
	_terrain()
	_abris()
	_couronne()
	_petrifies()
	_semer_yeux()
	_ambiance()
	_veilleuse = OmniLight3D.new()
	_veilleuse.omni_range = 9.0
	_veilleuse.light_color = Color(0.6, 0.72, 1.0)
	_veilleuse.light_energy = 0.0
	add_child(_veilleuse)


func _terrain() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var na := 168
	var rs := [0.0]
	while rs[-1] < 190.0:
		rs.append(rs[-1] + (0.95 if rs[-1] < 60.0 else 4.0 + (rs[-1] - 60.0) * 0.08))
	for r in rs:
		for k in na:
			var a := k * TAU / na
			var x: float = cos(a) * r
			var z: float = sin(a) * r
			st.set_normal(Vector3(relief(x - 0.4, z) - relief(x + 0.4, z), 0.8, relief(x, z - 0.4) - relief(x, z + 0.4)).normalized())
			st.add_vertex(Vector3(x, relief(x, z), z))
	for j in rs.size() - 1:
		for k in na:
			var a: int = j * na + k
			var b: int = j * na + (k + 1) % na
			for i in ([a, a + na, b + na, a, b + na, b] if j else [a, a + na, b + na]):
				st.add_index(i)
	var m := st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = Matieres.mat("sol_lune")
	add_child(mi)
	var c := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = m.create_trimesh_shape()
	(f.shape as ConcavePolygonShape3D).backface_collision = true
	c.add_child(f)
	add_child(c)


func _poser(nom: String, p: Vector3, b: Basis, solide := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _modeles[nom]
	mi.transform = Transform3D(b, p)
	add_child(mi)
	if solide:
		var c := StaticBody3D.new()
		var f := CollisionShape3D.new()
		f.shape = (_modeles[nom] as Mesh).create_convex_shape()
		c.add_child(f)
		mi.add_child(c)
	return mi


func _au_sol(a: float, r: float, dy := 0.0) -> Vector3:
	var x := cos(a) * r
	var z := sin(a) * r
	return Vector3(x, relief(x, z) + dy, z)


func _abris() -> void:
	for d in DENTS:
		_poser("dent%d" % d[2], _au_sol(d[0], d[1], -0.3), Basis(Vector3.UP, float(d[0]) * 3.0) * Basis.from_scale(Vector3.ONE * float(d[3])))


## Le bord du cratère est une mâchoire : une rangée de dents penchées vers l'intérieur
func _couronne() -> void:
	var a := 0.0
	var k := 0
	while a < TAU - 0.06:
		var e := _rng.randf_range(0.7, 1.25)
		var p := _au_sol(a, R + 13.0 + _rng.randf_range(-1.5, 2.5), -2.0)
		var vers := Vector3(-cos(a), 0, -sin(a))
		var b := Basis(Vector3.UP, atan2(vers.x, vers.z)) * Basis(Vector3.RIGHT, _rng.randf_range(0.16, 0.42)) * Basis(Vector3.BACK, _rng.randf_range(-0.16, 0.16))
		_poser("dent%d" % (1 + k % 3), p, b.scaled_local(Vector3(e, e * _rng.randf_range(0.8, 1.25), e)), false)
		a += e * 5.6 / (R + 13.0)
		k += 1
	for i in 6:
		var t := i * TAU / 6.0 + 0.5
		_poser("pieu", _au_sol(t, _rng.randf_range(34.0, 44.0)), Basis(Vector3.UP, _rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * _rng.randf_range(0.9, 1.3)), false)


func _petrifies() -> void:
	for i in 20:
		var a := i * 2.39996 + 0.3
		var r := _rng.randf_range(11.0, 38.0)
		var p := _au_sol(a, r)
		if DENTS.any(func(d): return Vector2(p.x, p.z).distance_to(Vector2(cos(d[0]), sin(d[0])) * float(d[1])) < 5.0) or p.distance_to(Vector3(0, 0, 26)) < 6.0:
			continue
		var s := _poser("statue%d" % (1 + i % 3), p, Basis(Vector3.UP, _rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * _rng.randf_range(0.95, 1.15)), false)
		statues.append([s, p])


## Des yeux dans la poussière, un seul maillage couché (repère x, z = ouverture ; y de l'ombre = -z du monde)
func _semer_yeux() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var id := 0
	for i in 90:
		var a := i * 2.39996
		var r := 5.0 + 34.0 * sqrt((i + 0.5) / 90.0)
		var g := _rng.randf_range(0.22, 0.62) * (1.9 if i % 11 == 0 else 1.0)
		var p := _au_sol(a, r)
		if DENTS.any(func(d): return Vector2(p.x, p.z).distance_to(Vector2(cos(d[0]), sin(d[0])) * float(d[1])) < 3.6 + g):
			continue
		yeux.append(CENTRE + p)
		var q := Basis(Vector3.UP, _rng.randf_range(-0.7, 0.7))
		var pts := []
		for j in 9:
			for k in 24:
				var t := k * TAU / 24.0
				var u := j / 8.0
				var e := Vector2(cos(t), sin(t)) * u
				var v := q * Vector3(e.x * g * 1.25, 0, -e.y * g)
				var y := sqrt(maxf(1.0 - u * u * 0.98, 0.0)) * g * 0.68 - 0.08
				var o := p + v
				o.y = lerpf(p.y, relief(o.x, o.z), u) + y
				pts.append([Vector3(o.x, -o.z, o.y), Vector2(id * 10.0 + 5.0 + e.x, 1.0 - e.y), Vector3(v.x * 0.6, -v.z * 0.6, g * 0.55).normalized()])
		for j in 8:
			for k in 24:
				var k2 := (k + 1) % 24
				for c in [j * 24 + k, j * 24 + k2, (j + 1) * 24 + k2, j * 24 + k, (j + 1) * 24 + k2, (j + 1) * 24 + k]:
					st.set_normal(pts[c][2])
					st.set_uv(pts[c][1])
					st.add_vertex(pts[c][0])
		id += 1
	_mat_yeux = (Matieres.mat("yeux_lune") as ShaderMaterial).duplicate()
	_mat_yeux.set_shader_parameter("sombre", 0.55)
	_yeux = MeshInstance3D.new()
	_yeux.mesh = st.commit()
	_yeux.material_override = _mat_yeux
	_yeux.rotation.x = -PI * 0.5
	_yeux.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_yeux)


func _ambiance() -> void:
	env = Cite.environnement()
	_ciel = ShaderMaterial.new()
	_ciel.shader = load("res://shaders/cite/ciel_mort.gdshader")
	env.sky.sky_material = _ciel
	env.ambient_light_color = Color(0.3, 0.35, 0.5)
	env.ambient_light_energy = 0.2
	env.fog_light_color = Color(0.012, 0.014, 0.028)
	env.fog_density = 0.005
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 2.6


## Lumière dure et rasante : les ombres des dents traversent tout le cratère
func eclairer() -> void:
	_soleil.rotation = Vector3(-0.36, 2.5, 0)
	_soleil.light_color = Color(0.78, 0.86, 1.0)
	_soleil.light_volumetric_fog_energy = 0.0
	_soleil.directional_shadow_max_distance = 130.0
	_vu = -1.0


func vivre(cam: Camera3D, heros: Heros, dt: float) -> void:
	var cle := noir + rage * 10.0
	if absf(cle - _vu) > 0.002:
		_vu = cle
		var k := 1.0 - noir
		_soleil.light_energy = 0.75 * k * k
		_soleil.light_color = Color(0.78, 0.86, 1.0).lerp(Color(1.0, 0.36, 0.3), rage * 0.55)
		env.ambient_light_energy = lerpf(0.012, 0.2, k)
		_ciel.set_shader_parameter("force", lerpf(0.03, 1.0, k))
		_ciel.set_shader_parameter("rouge", rage)
	var h := heros.global_position
	_veilleuse.global_position = h + Vector3(0, 2.6, 0)
	_veilleuse.light_energy = noir * 0.55
	_mat_yeux.set_shader_parameter("eveil", eveil)
	_mat_yeux.set_shader_parameter("rage", rage)
	_mat_yeux.set_shader_parameter("eclat", (0.12 + 0.3 * eveil) * (1.0 - 0.8 * noir))
	_mat_yeux.set_shader_parameter("cible", _yeux.to_local(h + Vector3.UP * 1.5))
	if cam == null:
		return
	# les secousses ne font pas passer la caméra sous la poussière
	var plancher := sol(cam.global_position.x, cam.global_position.z) + 0.4
	if cam == heros.cam and cam.global_position.y < plancher:
		cam.global_position.y = plancher
	for s in statues:
		var n: MeshInstance3D = s[0]
		var p := n.global_position
		if cam.is_position_in_frustum(p + Vector3.UP * 1.1):
			continue
		# personne ne la regarde : elle se tourne vers lui et fait un pas
		var v := (h - p).slide(Vector3.UP)
		if v.length() < 0.5:
			continue
		var e := n.scale
		n.rotation = Vector3(0, atan2(v.x, v.z), 0)
		n.scale = e
		var but := p + v.normalized() * dt * 0.7
		var o: Vector3 = CENTRE + (s[1] as Vector3)
		if v.length() > 5.0 and but.distance_to(o) < 6.0:
			n.global_position = Vector3(but.x, sol(but.x, but.z), but.z)


## On ne sort pas du cratère : la pente ramène en bas
func retenir(heros: Heros) -> void:
	var e := (heros.global_position - CENTRE).slide(Vector3.UP)
	var lim := R + 7.0
	if e.length() > lim:
		var p := CENTRE + e.limit_length(lim)
		heros.global_position = Vector3(p.x, maxf(heros.global_position.y, sol(p.x, p.z)), p.z)
		var d := e.normalized()
		var v := heros.velocity.dot(d)
		if v > 0.0:
			heros.velocity -= d * v


## Le sol s'ouvre près de lui : les yeux les plus proches
func yeux_proches(p: Vector3, n: int) -> Array:
	var l := yeux.duplicate()
	l.sort_custom(func(a, b): return a.distance_squared_to(p) < b.distance_squared_to(p))
	return l.slice(0, n)
