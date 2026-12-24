class_name Dino
extends Node3D
## Les dinosaures de la Nuit blanche (MondeNuit, « cretace ») : corps tournés au tour le long d'une ligne, articulés et animés par le code.
## genres : rex (le grand carnassier), long (le long cou, au loin), vol (celui qui plane). Ils regardent vers +Z.

var genre := "rex"
var allure := 0.0                        # 0 : sur place, 1 : au pas, 2 : à la course
var gueule := 0.0                        # 0 fermée, 1 grande ouverte
var _t := 0.0
var _phase := 0.0
var _os := {}
var _y0 := 0.0

static var _peaux := {}


static func creer(g: String, taille := 1.0) -> Dino:
	var d := Dino.new()
	d.genre = g
	d.scale = Vector3.ONE * taille
	d._t = randf() * 10.0
	match g:
		"rex": d._rex()
		"long": d._long()
		"vol": d._vol()
	return d


## Un volume tourné autour d'une ligne : l = [[point, rayon en travers, rayon en hauteur], …]. Le dos est rayé, le ventre clair.
static func tour(l: Array, dos: Color, ventre: Color, raies := 0.5, n := 14, pas := 4) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array = []
	for i in l.size() - 1:
		for k in pas:
			var u := k / float(pas)
			var a: Array = l[maxi(i - 1, 0)]
			var b: Array = l[i]
			var c: Array = l[i + 1]
			var d: Array = l[mini(i + 2, l.size() - 1)]
			pts.append([(b[0] as Vector3).cubic_interpolate(c[0], a[0], d[0], u), maxf(cubic_interpolate(b[1], c[1], a[1], d[1], u), 0.01), maxf(cubic_interpolate(b[2], c[2], a[2], d[2], u), 0.01)])
	pts.append(l[-1])
	var long_ := 0.0
	for i in pts.size():
		var av: Vector3 = pts[mini(i + 1, pts.size() - 1)][0] - pts[maxi(i - 1, 0)][0]
		var z := av.normalized()
		var x := (Vector3.UP if absf(z.y) < 0.9 else Vector3.BACK).cross(z).normalized()
		var y := z.cross(x)
		if i > 0:
			long_ += (pts[i][0] as Vector3).distance_to(pts[i - 1][0])
		for k in n:
			var a := k * TAU / n
			var h := cos(a)
			var raie := smoothstep(0.35, 0.9, sin(long_ * 5.0 + sin(a * 3.0) * 0.8)) * raies * smoothstep(-0.2, 0.7, h)
			st.set_color(ventre.lerp(dos, smoothstep(-0.65, -0.1, h)).darkened(raie * 0.55))
			st.set_uv(Vector2(k / float(n) * 4.0, long_ * 0.8))
			st.set_normal((x * sin(a) + y * h).normalized())
			st.add_vertex((pts[i][0] as Vector3) + x * sin(a) * float(pts[i][1]) + y * h * float(pts[i][2]))
	for i in pts.size() - 1:
		for k in n:
			var a := i * n + k
			var b := i * n + (k + 1) % n
			for q in [a, a + n, b, b, a + n, b + n]:
				st.add_index(q)
	# les deux bouts
	for fin in 2:
		var i0 := 0 if fin == 0 else (pts.size() - 1) * n
		for k in range(1, n - 1):
			for q in ([i0, i0 + k, i0 + k + 1] if fin == 0 else [i0, i0 + k + 1, i0 + k]):
				st.add_index(q)
	st.generate_normals()
	return st.commit()


static func peau() -> StandardMaterial3D:
	if not _peaux.has("m"):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.72
		m.rim_enabled = true
		m.rim = 0.35
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		var b := NoiseTexture2D.new()
		b.seamless = true
		b.as_normal_map = true
		b.bump_strength = 6.0
		var f := FastNoiseLite.new()
		f.noise_type = FastNoiseLite.TYPE_CELLULAR
		f.frequency = 0.05
		b.noise = f
		m.normal_enabled = true
		m.normal_texture = b
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.6
		_peaux.m = m
	return _peaux.m


func _joint(nom: String, parent: String, p: Vector3) -> Node3D:
	var n := Node3D.new()
	(_os[parent] if parent != "" else self).add_child(n)
	n.position = p
	_os[nom] = n
	return n


func _chair(os: String, m: Mesh, mat: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat if mat else peau()
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_os[os].add_child(mi)
	return mi


func _cone(os: String, p: Vector3, d: Vector3, r: float, c: Color) -> void:
	var m := CylinderMesh.new()
	m.bottom_radius = r
	m.top_radius = 0.0
	m.height = d.length()
	m.radial_segments = 5
	m.rings = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = 0.4
	var mi := _chair(os, m, mat)
	mi.position = p + d * 0.5
	mi.quaternion = Quaternion(Vector3.UP, d.normalized())


func _oeil(os: String, p: Vector3, r: float, c: Color) -> void:
	for s in [-1.0, 1.0]:
		var m := SphereMesh.new()
		m.radius = r
		m.height = r * 2.0
		m.radial_segments = 10
		m.rings = 6
		var mat := StandardMaterial3D.new()
		mat.albedo_color = c
		mat.emission_enabled = true
		mat.emission = c
		mat.emission_energy_multiplier = 2.5
		_chair(os, m, mat).position = Vector3(p.x * s, p.y, p.z)


# ---------------------------------------------------------------- les trois bêtes

func _rex() -> void:
	var d := Color(0.3, 0.22, 0.13)
	var v := Color(0.72, 0.6, 0.42)
	_y0 = 3.9
	_joint("bassin", "", Vector3(0, _y0, 0))
	_chair("bassin", tour([[Vector3(0, 0.05, -1.7), 0.75, 0.85], [Vector3(0, 0.2, -0.4), 1.1, 1.4], [Vector3(0, 0.4, 1.1), 1.12, 1.4], [Vector3(0, 0.9, 2.3), 0.78, 1.05], [Vector3(0, 1.6, 3.1), 0.55, 0.8], [Vector3(0, 1.95, 3.5), 0.5, 0.65]], d, v))
	for i in 9:
		var z := -1.5 + i * 0.55
		_cone("bassin", Vector3(0, 1.35 + (0.9 if i > 5 else 0.18 * minf(i, 3.0)) + maxf(i - 5.0, 0.0) * 0.32, z), Vector3(0, 0.42, -0.2), 0.14, d.darkened(0.5))
	var avant := "bassin"
	for i in 5:
		var nom := "queue%d" % i
		_joint(nom, avant, Vector3(0, 0.05, -1.6) if i == 0 else Vector3(0, -0.04, -1.5))
		var r := 0.76 * pow(0.66, i)
		_chair(nom, tour([[Vector3.ZERO + Vector3(0, 0, 0.15), r * 0.98, r * 1.1], [Vector3(0, 0, -0.75), r * 0.82, r * 0.92], [Vector3(0, -0.04, -1.55), r * 0.64, r * 0.7]], d, v, 0.6, 12, 3))
		avant = nom
	_joint("tete", "bassin", Vector3(0, 1.95, 3.35))
	_chair("tete", tour([[Vector3(0, 0.0, -0.35), 0.4, 0.45], [Vector3(0, 0.2, 0.3), 0.62, 0.62], [Vector3(0, 0.16, 1.1), 0.5, 0.5], [Vector3(0, 0.06, 1.9), 0.36, 0.36], [Vector3(0, -0.02, 2.45), 0.22, 0.22]], d, d.lightened(0.15), 0.3))
	_joint("machoire", "tete", Vector3(0, -0.28, 0.1))
	_chair("machoire", tour([[Vector3(0, 0, -0.1), 0.42, 0.24], [Vector3(0, -0.12, 0.8), 0.4, 0.2], [Vector3(0, -0.08, 1.6), 0.28, 0.16], [Vector3(0, 0.0, 2.1), 0.15, 0.11]], v.darkened(0.15), v, 0.0, 12, 3))
	_chair("machoire", tour([[Vector3(0, 0.08, 0.2), 0.3, 0.05], [Vector3(0, 0.02, 1.5), 0.2, 0.05]], Color(0.5, 0.12, 0.12), Color(0.5, 0.12, 0.12), 0.0, 8, 2))
	for i in 8:
		var z := 0.75 + i * 0.21
		var x := 0.44 - 0.035 * i
		for s in [-1.0, 1.0]:
			_cone("tete", Vector3(x * s, -0.12 - 0.01 * i, z), Vector3(0, -0.26 - 0.08 * (i % 3), 0.03), 0.055, Color(0.95, 0.9, 0.75))
			_cone("machoire", Vector3(x * 0.82 * s, 0.02, z - 0.1), Vector3(0, 0.2 + 0.05 * (i % 2), 0.02), 0.045, Color(0.95, 0.9, 0.75))
	_oeil("tete", Vector3(0.47, 0.5, 0.62), 0.1, Color(1.0, 0.72, 0.1))
	for s in [-1.0, 1.0]:
		_cone("tete", Vector3(0.36 * s, 0.62, 0.5), Vector3(0.12 * s, 0.3, 0.1), 0.16, d.darkened(0.45))
		var c := "g" if s < 0.0 else "d"
		_joint("cuisse_" + c, "bassin", Vector3(0.82 * s, 0.0, -0.3))
		_chair("cuisse_" + c, tour([[Vector3(0, 0.45, 0), 0.34, 0.6], [Vector3(0, -0.3, 0.15), 0.5, 0.85], [Vector3(0, -1.1, 0.45), 0.36, 0.55], [Vector3(0, -1.6, 0.6), 0.26, 0.34]], d, d.lightened(0.12), 0.6, 12, 3))
		_joint("tibia_" + c, "cuisse_" + c, Vector3(0, -1.55, 0.55))
		_chair("tibia_" + c, tour([[Vector3(0, 0.15, 0.05), 0.24, 0.3], [Vector3(0, -0.5, -0.2), 0.26, 0.34], [Vector3(0, -1.35, -0.65), 0.15, 0.17]], d, d.lightened(0.1), 0.3, 10, 3))
		_joint("pied_" + c, "tibia_" + c, Vector3(0, -1.32, -0.65))
		_chair("pied_" + c, tour([[Vector3(0, 0.1, -0.05), 0.15, 0.17], [Vector3(0, -0.55, 0.2), 0.15, 0.16], [Vector3(0, -0.9, 0.35), 0.24, 0.16]], d.darkened(0.2), d, 0.0, 10, 3))
		for k in 3:
			var o := Vector3(0.24 * (k - 1), 0, 0.75 - 0.1 * absf(k - 1.0))
			_chair("pied_" + c, tour([[Vector3(0, -0.86, 0.3), 0.13, 0.13], [Vector3(0, -0.93, 0.35) + o * 0.6, 0.12, 0.11], [Vector3(0, -0.98, 0.35) + o, 0.08, 0.07]], d.darkened(0.2), d, 0.0, 8, 2))
			_cone("pied_" + c, Vector3(0, -0.97, 0.33) + o, Vector3(o.x * 0.3, -0.06, 0.26), 0.07, Color(0.12, 0.1, 0.08))
		_joint("bras_" + c, "bassin", Vector3(0.6 * s, 0.55, 2.3))
		_chair("bras_" + c, tour([[Vector3(0, 0.05, 0), 0.14, 0.16], [Vector3(0.05 * s, -0.4, 0.1), 0.1, 0.1], [Vector3(0, -0.55, 0.45), 0.06, 0.06]], d, v, 0.0, 8, 2))


func _long() -> void:
	var d := Color(0.34, 0.4, 0.36)
	var v := Color(0.66, 0.66, 0.54)
	_y0 = 5.2
	_joint("bassin", "", Vector3(0, _y0, 0))
	_chair("bassin", tour([[Vector3(0, -0.2, -3.6), 0.9, 1.0], [Vector3(0, 0, -2.0), 1.9, 2.1], [Vector3(0, 0.1, 0.3), 2.2, 2.4], [Vector3(0, 0.7, 2.6), 1.6, 1.9], [Vector3(0, 1.7, 4.0), 0.9, 1.1]], d, v, 0.35))
	var avant := "bassin"
	for i in 6:
		var nom := "cou%d" % i
		_joint(nom, avant, Vector3(0, 1.6, 3.8) if i == 0 else Vector3(0, 1.5, 0.75))
		var r := 0.85 * pow(0.86, i)
		_chair(nom, tour([[Vector3(0, -0.25, -0.12), r, r * 1.1], [Vector3(0, 0.75, 0.38), r * 0.93, r], [Vector3(0, 1.6, 0.8), r * 0.84, r * 0.9]], d, v, 0.35, 12, 3))
		avant = nom
	_joint("tete", avant, Vector3(0, 1.55, 0.8))
	_chair("tete", tour([[Vector3(0, -0.1, -0.35), 0.36, 0.36], [Vector3(0, 0.12, 0.3), 0.44, 0.42], [Vector3(0, 0.0, 1.0), 0.34, 0.26], [Vector3(0, -0.05, 1.4), 0.24, 0.16]], d, v, 0.0, 12, 3))
	_oeil("tete", Vector3(0.38, 0.24, 0.35), 0.08, Color(0.9, 0.8, 0.4))
	avant = "bassin"
	for i in 6:
		var nom := "queue%d" % i
		_joint(nom, avant, Vector3(0, -0.2, -3.4) if i == 0 else Vector3(0, -0.12, -2.0))
		var r := 0.95 * pow(0.66, i)
		_chair(nom, tour([[Vector3(0, 0, 0.25), r, r * 1.05], [Vector3(0, -0.05, -1.0), r * 0.82, r * 0.88], [Vector3(0, -0.12, -2.1), r * 0.64, r * 0.68]], d, v, 0.35, 10, 3))
		avant = nom
	for z in [2.0, -2.0]:
		for s in [-1.0, 1.0]:
			var nom := "patte_%s%s" % ["av" if z > 0.0 else "ar", "g" if s < 0.0 else "d"]
			_joint(nom, "bassin", Vector3(1.4 * s, -0.4, z))
			_chair(nom, tour([[Vector3(0, 0.6, 0), 0.6, 0.9], [Vector3(0, -1.6, 0.1), 0.6, 0.75], [Vector3(0, -3.4, 0.0), 0.46, 0.52], [Vector3(0, -4.8, 0.05), 0.6, 0.66]], d.darkened(0.08), d, 0.2, 12, 3))


func _vol() -> void:
	var d := Color(0.42, 0.2, 0.14)
	var v := Color(0.78, 0.55, 0.36)
	_y0 = 0.0
	_joint("bassin", "", Vector3.ZERO)
	_chair("bassin", tour([[Vector3(0, 0, -1.1), 0.1, 0.1], [Vector3(0, 0, -0.4), 0.3, 0.3], [Vector3(0, 0.05, 0.5), 0.34, 0.36], [Vector3(0, 0.2, 1.1), 0.16, 0.18]], d, v, 0.0, 10, 3))
	_joint("tete", "bassin", Vector3(0, 0.2, 1.05))
	_chair("tete", tour([[Vector3(0, 0, -0.1), 0.15, 0.16], [Vector3(0, 0.06, 0.35), 0.18, 0.2], [Vector3(0, 0, 1.0), 0.09, 0.1], [Vector3(0, -0.06, 1.9), 0.02, 0.02]], d, v, 0.0, 8, 3))
	_chair("tete", tour([[Vector3(0, 0.12, 0.3), 0.05, 0.12], [Vector3(0, 0.42, -0.4), 0.03, 0.09], [Vector3(0, 0.6, -1.1), 0.01, 0.02]], Color(0.8, 0.25, 0.1), Color(0.8, 0.25, 0.1), 0.0, 6, 3))
	_oeil("tete", Vector3(0.15, 0.12, 0.42), 0.045, Color(1.0, 0.8, 0.2))
	for s in [-1.0, 1.0]:
		var c := "g" if s < 0.0 else "d"
		_joint("aile_" + c, "bassin", Vector3(0.25 * s, 0.12, 0.5))
		_joint("bout_" + c, "aile_" + c, Vector3(2.1 * s, 0.05, 0.35))
		_chair("aile_" + c, tour([[Vector3.ZERO, 0.11, 0.11], [Vector3(2.1 * s, 0.05, 0.35), 0.07, 0.07]], d, d, 0.0, 6, 2))
		_chair("bout_" + c, tour([[Vector3.ZERO, 0.07, 0.07], [Vector3(2.9 * s, 0, -0.9), 0.02, 0.02]], d, d, 0.0, 6, 2))
		_chair("aile_" + c, _toile([Vector3.ZERO, Vector3(2.1 * s, 0.05, 0.35), Vector3(1.9 * s, -0.05, -1.0), Vector3(0, 0, -1.4)], v.darkened(0.15)))
		_chair("bout_" + c, _toile([Vector3.ZERO, Vector3(2.9 * s, 0, -0.9), Vector3(1.0 * s, -0.05, -1.0), Vector3(-0.2 * s, -0.1, -1.35)], v.darkened(0.15)))


static func _toile(p: Array, c: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [0, 1, 2, 0, 2, 3]:
		st.set_color(c)
		st.set_uv(Vector2.ZERO)
		st.add_vertex(p[q])
	st.generate_normals()
	return st.commit()


# ---------------------------------------------------------------- bouger

func _process(dt: float) -> void:
	_t += dt
	_phase += dt * (2.0 + 3.2 * allure) * clampf(allure * 3.0, 0.0, 1.0)
	var b: Node3D = _os.bassin
	var a := clampf(allure, 0.0, 1.6)
	match genre:
		"rex":
			var pas := sin(_phase)
			b.position.y = _y0 + absf(cos(_phase)) * 0.16 * a - 0.08 * a + sin(_t * 1.4) * 0.04
			b.rotation = Vector3(0.1 * a, pas * 0.05 * a, pas * 0.05 * a)
			for i in 5:
				(_os["queue%d" % i] as Node3D).rotation = Vector3(-0.03 * i + 0.05 * a, sin(_t * 1.1 - i * 0.6 + _phase * 0.5) * (0.09 + 0.05 * a), 0)
			(_os.tete as Node3D).rotation = Vector3(0.12 - 0.12 * a - gueule * 0.25 + sin(_t * 0.9) * 0.04, sin(_t * 0.6) * 0.16 * (1.0 - minf(a, 1.0)), 0)
			(_os.machoire as Node3D).rotation.x = 0.06 + gueule * 0.75 + maxf(sin(_t * 0.8), 0.0) * 0.06
			for s in 2:
				var c: String = ["g", "d"][s]
				var p := _phase + s * PI
				(_os["cuisse_" + c] as Node3D).rotation.x = -sin(p) * 0.55 * a
				(_os["tibia_" + c] as Node3D).rotation.x = maxf(cos(p), 0.0) * 0.8 * a
				(_os["pied_" + c] as Node3D).rotation.x = (sin(p) * 0.35 - maxf(cos(p), 0.0) * 0.3) * a
				(_os["bras_" + c] as Node3D).rotation.x = sin(_t * 2.0 + s) * 0.12
		"long":
			b.position.y = _y0 + absf(cos(_phase * 0.5)) * 0.1 * a
			for i in 6:
				(_os["cou%d" % i] as Node3D).rotation = Vector3(0.02 + sin(_t * 0.35 + i * 0.3) * 0.045 - 0.05 * gueule, sin(_t * 0.22 + i * 0.35) * 0.06, 0)
				(_os["queue%d" % i] as Node3D).rotation = Vector3(-0.05, sin(_t * 0.5 - i * 0.6) * 0.09, 0)
			(_os.tete as Node3D).rotation.x = 0.9
			for i in 4:
				(_os[["patte_avg", "patte_ard", "patte_avd", "patte_arg"][i]] as Node3D).rotation.x = sin(_phase * 0.5 + i * PI * 0.5) * 0.3 * a
		"vol":
			var bat := sin(_t * (2.2 + 4.0 * a)) * (0.18 + 0.3 * a)
			for s in 2:
				var c: String = ["g", "d"][s]
				var sens := -1.0 if s == 0 else 1.0
				(_os["aile_" + c] as Node3D).rotation.z = (bat + 0.08) * sens
				(_os["bout_" + c] as Node3D).rotation.z = (sin(_t * (2.2 + 4.0 * a) - 0.8) * (0.15 + 0.25 * a) - 0.1) * sens
			(_os.tete as Node3D).rotation.x = 0.1
