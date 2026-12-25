class_name Mine
extends Arene
## Une mine abandonnée, entre le monde du dessus et celui du dessous : des salles et des galeries creusées selon la graine du monde,
## des créatures salle après salle, trois pages de formules oubliées dans les recoins, et au fond un gardien et son coffre.
## C'est une « arène » (Arene) sans boss ni cercle : on y entre et on en sort pareil, mais à plusieurs. Le sol et le plafond sont deux
## reliefs tirés d'une même carte de distances aux galeries : ils se rejoignent sur les bords et font les parois.

const PAS := 1.5                         # maille de la carte
const BORD := 1.9                        # jusqu'où l'on dessine la roche, au-delà de la galerie

var fiche := {}
var numero := 0
var garde: Garde
var salles: Array = []                   # {p: Vector2, y, r, h, genre: "entree" "salle" "recoin" "fond"}
var tunnels: Array = []                  # [de, vers, points Vector2]
var _nx := 0
var _nz := 0
var _o := Vector2.ZERO                   # coin de la carte
var _d := PackedFloat32Array()
var _s := PackedFloat32Array()
var _p := PackedFloat32Array()
var _cages: Array[Vector3] = []
var _pages: Array = []                   # [nœud, nom]
var _coffre: Node3D
var _couvercle: Node3D
var _ouvert := false
var _lampes: Array = []
var _t := 0.0
var _bois: StandardMaterial3D
var _fer: StandardMaterial3D
var _luit: StandardMaterial3D
var _minerai: StandardMaterial3D


## Les bêtes de la mine : une salle s'éveille quand on approche, et reste vide une fois nettoyée
class Garde extends Menaces:
	var mine: Mine
	var _tenus := {}
	var _vides := {}

	func niveau(_p: Vector3) -> int:
		return maxi(int(mine.fiche.niveau), int(Reseau.niveau(2 + mine.numero, combat.niveau_heros()) * 0.75))

	func apparaitre(esp: String, p: Vector3, niv: int, eveil := 17.0, elite := "") -> Monstre:
		var m := super(esp, p, niv, eveil, elite)
		m.set_meta("sanctuaire", true)
		return m

	func _physics_process(dt: float) -> void:
		_maj_gemmes(dt)
		var z := 2 + mine.numero
		if not Reseau.dirige_zone(z):
			return
		if not _file.is_empty() and Engine.get_physics_frames() % 4 == 0:
			var f: Array = _file.pop_front()
			var m: Monstre = apparaitre(f[0], f[1], f[2], f[3], f[4])
			m.set_meta("lieu", f[5])
			if f[5] == mine.salles.size() - 1 and f[6]:
				_gardien(m)
			_tenus[f[5]] = (_tenus.get(f[5], []) as Array) + [m]
		_t -= dt
		if _t > 0.0 or not actif:
			return
		_t = 0.5
		for i in range(1, mine.salles.size()):
			if _vides.has(i):
				continue
			var s: Dictionary = mine.salles[i]
			if _tenus.has(i):
				if (_tenus[i] as Array).all(func(m): return not is_instance_valid(m) or m.mort) and not _file.any(func(f): return f[5] == i):
					_vides[i] = 1.0
					_tenus.erase(i)
					if i == mine.salles.size() - 1:
						mine.monde.ecran.message("Le gardien est tombé. Le coffre est à toi.", mine.fiche.couleur)
			elif Reseau.proche(mine.en_monde(s.p), z, heros) < 40.0 + s.r:
				_peupler(i, s)

	func _peupler(i: int, s: Dictionary) -> void:
		_tenus[i] = []
		var fond: bool = s.genre == "fond"
		var l: Array = mine.fiche.betes
		var n := (2 if s.genre == "recoin" else 4) + int(Difficulte.d().groupe) + mini(Reseau.heros_de(2 + mine.numero).size() - 1, 4)
		if fond:
			n = 3
			_file.append([mine.fiche.gardien, mine.en_monde(s.p + Vector2(0, -2)), niveau(Vector3.ZERO) + 2, 22.0, "", i, true])
		for k in n:
			var a := randf() * TAU
			var q: Vector2 = s.p + Vector2(cos(a), sin(a)) * s.r * randf_range(0.25, 0.7)
			var esp: String = "mimique" if k == 0 and s.genre == "recoin" and randf() < 0.5 else l[randi() % l.size()]
			_file.append([esp, mine.en_monde(q), niveau(Vector3.ZERO), 17.0, _meneur(niveau(Vector3.ZERO)) if k == 0 and not fond else "", i, false])

	## Le gardien du fond : une bête bien plus grosse, qui donne beaucoup d'expérience
	func _gardien(m: Monstre) -> void:
		m.pv_max = round(m.pv_max * 6.0 * (1.0 + 0.5 * (Reseau.heros_de(2 + mine.numero).size() - 1)))
		m.pv = m.pv_max
		m._degats *= 1.25
		m._xp *= 9.0
		m.scale *= 1.75
		mine.monde.interface.annoncer(String(mine.fiche.nom_gardien).to_upper(), mine.fiche.couleur, "GARDIEN DE LA MINE")


## Le relief que voient les créatures : celui de la mine
class Fond extends GenMonde:
	var mine: Mine

	func hauteur(x: float, z: float) -> float:
		return mine.sol(x, z)


func centre() -> Vector3:
	return Vector3(5200, 900, 2400.0 * (numero - 1))


func en_monde(q: Vector2) -> Vector3:
	return Vector3(centre().x + q.x, sol(centre().x + q.x, centre().z + q.y), centre().z + q.y)


func zone_reseau() -> int:
	return 2 + numero


func _lire(t: PackedFloat32Array, x: float, z: float) -> float:
	var u := clampf((x - centre().x - _o.x) / PAS, 0.0, _nx - 1.001)
	var v := clampf((z - centre().z - _o.y) / PAS, 0.0, _nz - 1.001)
	var i := int(u)
	var j := int(v)
	u -= i
	v -= j
	var a := t[j * _nx + i]
	var b := t[j * _nx + i + 1]
	var c := t[(j + 1) * _nx + i]
	var e := t[(j + 1) * _nx + i + 1]
	# les mêmes triangles que la roche dessinée
	return a + (b - a) * u + (c - a) * v if u + v <= 1.0 else e + (c - e) * (1.0 - u) + (b - e) * (1.0 - v)


func sol(x: float, z: float) -> float:
	return centre().y + (_lire(_s, x, z) if _nx > 0 else 0.0)


func plafond(x: float, z: float) -> float:
	return centre().y + _lire(_p, x, z)


## Distance à la paroi : négative à l'intérieur
func profondeur(x: float, z: float) -> float:
	return _lire(_d, x, z)


func depart() -> Vector3:
	return en_monde(salles[0].p) + Vector3.UP * 0.3


func niveau() -> float:
	return heros.global_position.y


func hors_des_murs(p: Vector3) -> Vector3:
	return p


# ---------------------------------------------------------------- creuser

func _tracer(rng: RandomNumberGenerator) -> bool:
	salles.clear()
	tunnels.clear()
	var a := rng.randf() * TAU
	salles.append({"p": Vector2.ZERO, "y": 0.0, "r": 7.0, "h": 6.0, "genre": "entree"})
	var n := 6
	for i in range(1, n):
		var ok := false
		for essai in 60:
			var b := a + rng.randf_range(-1.0, 1.0)
			var q: Vector2 = salles[i - 1].p + Vector2.from_angle(b) * (rng.randf_range(34, 42) if i < n - 1 else 46.0)
			if _libre(q, i - 1, 26.0 if i < n - 1 else 34.0):
				a = b
				salles.append({"p": q, "y": salles[i - 1].y - rng.randf_range(4.0, 7.5), "r": rng.randf_range(8.5, 11.5) if i < n - 1 else 17.0, "h": rng.randf_range(7.0, 10.0) if i < n - 1 else 15.0, "genre": "salle" if i < n - 1 else "fond"})
				tunnels.append([i - 1, i, _courbe(salles[i - 1].p, q, rng)])
				ok = true
				break
		if not ok:
			return false
	var fond: Dictionary = salles.pop_back()
	var ordre := [1, 3, 4, 2, 0]
	var recoins := 0
	for k: int in ordre:
		if recoins == 3:
			break
		for essai in 50:
			var q: Vector2 = salles[k].p + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(25, 31)
			if _libre(q, k, 23.0) and q.distance_to(fond.p) > 34.0 and _loin(salles[k].p, q, k):
				salles.append({"p": q, "y": salles[k].y - rng.randf_range(1.0, 3.0), "r": 6.5, "h": 6.0, "genre": "recoin"})
				tunnels.append([k, salles.size() - 1, _courbe(salles[k].p, q, rng)])
				recoins += 1
				break
	salles.append(fond)                      # la salle du fond est toujours la dernière
	for t in tunnels:
		if t[1] == n - 1 and t[0] == n - 2:
			t[1] = salles.size() - 1
			break
	return recoins == 3


func _libre(q: Vector2, depuis: int, ecart: float) -> bool:
	for j in salles.size():
		if j != depuis and (salles[j].p as Vector2).distance_to(q) < ecart:
			return false
	for t in tunnels:
		for x: Vector2 in t[2]:
			if x.distance_to(q) < ecart * 0.75 and x.distance_to(salles[depuis].p) > 9.0:
				return false
	return true


## La galerie d'un recoin ne doit pas en longer une autre
func _loin(p0: Vector2, q: Vector2, depuis: int) -> bool:
	for t in tunnels:
		for x: Vector2 in t[2]:
			if x.distance_to(p0) > salles[depuis].r + 4.0 and Geometry2D.get_closest_point_to_segment(x, p0, q).distance_to(x) < 10.0:
				return false
	return true


func _courbe(p0: Vector2, q: Vector2, rng: RandomNumberGenerator) -> PackedVector2Array:
	var m := (p0 + q) * 0.5 + (q - p0).orthogonal().normalized() * rng.randf_range(-6.0, 6.0)
	var l := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		l.append(p0.lerp(m, t).lerp(m.lerp(q, t), t))
	return l


func _creuser() -> void:
	var mini_ := Vector2.INF
	var maxi_ := -Vector2.INF
	for s in salles:
		mini_ = mini_.min((s.p as Vector2) - Vector2.ONE * (s.r + 8.0))
		maxi_ = maxi_.max((s.p as Vector2) + Vector2.ONE * (s.r + 8.0))
	_o = (mini_ / PAS).floor() * PAS
	_nx = int((maxi_.x - _o.x) / PAS) + 2
	_nz = int((maxi_.y - _o.y) / PAS) + 2
	var n := _nx * _nz
	var poids := PackedFloat32Array()
	var somme := PackedFloat32Array()
	var haut := PackedFloat32Array()
	for t in [_d, _s, _p, poids, somme, haut]:
		t.resize(n)
	_d.fill(99.0)
	# [de, vers, y de, y vers, demi-largeur, hauteur] : une salle est un trait de longueur nulle
	var traits: Array = []
	for s in salles:
		traits.append([s.p, s.p, s.y, s.y, s.r, s.h])
	for t in tunnels:
		var pts: PackedVector2Array = t[2]
		var y0: float = salles[t[0]].y
		var y1: float = salles[t[1]].y
		var r0: float = salles[t[0]].r
		var r1: float = salles[t[1]].r
		var total := pts[0].distance_to(pts[8])
		for i in 8:
			var ya := smoothstep(r0 / total, 1.0 - r1 / total, i / 8.0)
			var yb := smoothstep(r0 / total, 1.0 - r1 / total, (i + 1) / 8.0)
			traits.append([pts[i], pts[i + 1], lerpf(y0, y1, ya), lerpf(y0, y1, yb), 3.1, 4.9])
	var bruit := FastNoiseLite.new()
	bruit.seed = monde.gen.graine + numero
	bruit.frequency = 0.11
	for tr in traits:
		var pa: Vector2 = tr[0]
		var pb: Vector2 = tr[1]
		var e: float = tr[4] + 7.0
		var i0 := maxi(int((minf(pa.x, pb.x) - e - _o.x) / PAS), 0)
		var i1 := mini(int((maxf(pa.x, pb.x) + e - _o.x) / PAS) + 1, _nx - 1)
		var j0 := maxi(int((minf(pa.y, pb.y) - e - _o.y) / PAS), 0)
		var j1 := mini(int((maxf(pa.y, pb.y) + e - _o.y) / PAS) + 1, _nz - 1)
		var ab := pb - pa
		var l2 := maxf(ab.length_squared(), 0.0001)
		for j in range(j0, j1 + 1):
			for i in range(i0, i1 + 1):
				var q := _o + Vector2(i, j) * PAS
				var u := clampf((q - pa).dot(ab) / l2, 0.0, 1.0)
				var d := q.distance_to(pa + ab * u) - float(tr[4])
				var k := j * _nx + i
				_d[k] = minf(_d[k], d)
				var w := exp(-1.1 * maxf(d + 1.5, 0.0))
				poids[k] += w
				somme[k] += w * lerpf(tr[2], tr[3], u)
				haut[k] += w * float(tr[5])
	for j in _nz:
		for i in _nx:
			var k := j * _nx + i
			if _d[k] > 90.0:
				continue
			var b := bruit.get_noise_2d(i * PAS, j * PAS)
			var b2 := bruit.get_noise_2d(i * PAS * 2.3 + 90.0, j * PAS * 2.3)
			var d := _d[k] + b * 1.1
			_d[k] = d
			var y := somme[k] / maxf(poids[k], 0.00001)
			var h := haut[k] / maxf(poids[k], 0.00001)
			var pied := clampf((d + 1.5) / 2.2, 0.0, 1.6)
			_s[k] = y + b2 * 0.16 + pow(pied, 2.2) * h * 0.55
			var voute := clampf((d + h * 0.8) / (h * 0.8 + 0.7), 0.0, 1.0)
			_p[k] = y + h * sqrt(maxf(1.0 - voute * voute, 0.0)) + b2 * 0.7 * (1.0 - voute) + (0.0 if d < 0.7 else -d)


func _roche() -> void:
	var f := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + numero
	var terre: Color = fiche.sol
	var roc: Color = fiche.roche
	for j in _nz - 1:
		for i in _nx - 1:
			var ks := [j * _nx + i, j * _nx + i + 1, (j + 1) * _nx + i, (j + 1) * _nx + i + 1]
			if minf(minf(_d[ks[0]], _d[ks[1]]), minf(_d[ks[2]], _d[ks[3]])) > BORD:
				continue
			for haut in [false, true]:
				var t := _p if haut else _s
				var v: Array[Vector3] = []
				for q in 4:
					v.append(Vector3(_o.x + (i + q % 2) * PAS, t[ks[q]], _o.y + (j + q / 2) * PAS))
				for tri in [[0, 1, 2], [3, 2, 1]]:
					var a: Vector3 = v[tri[0]]
					var b: Vector3 = v[tri[1]]
					var e: Vector3 = v[tri[2]]
					var nn := (e - a).cross(b - a).normalized()
					if nn.y < 0.0:
						nn = -nn
					var plat := smoothstep(0.72, 0.95, nn.y) if not haut else 0.0
					var col := roc.lerp(terre, plat) * rng.randf_range(0.84, 1.12)
					if plat < 0.4 and rng.randf() < 0.045:
						col = (fiche.minerai as Color).darkened(0.25)
					col.a = 1.0
					var l := [a, b, e] if not haut else [a, e, b]
					f.append_array(PackedVector3Array(l))
					for q in 3:
						n.append(-nn if haut else nn)
						c.append(col)
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = f
	ar[Mesh.ARRAY_NORMAL] = n
	ar[Mesh.ARRAY_COLOR] = c
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mat.metallic_specular = 0.15
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var corps := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var forme := ConcavePolygonShape3D.new()
	forme.backface_collision = true
	forme.set_faces(f)
	cs.shape = forme
	corps.add_child(cs)
	add_child(corps)


# ---------------------------------------------------------------- meubler

func _semer(mesh: Mesh, mat: Material, l: Array[Transform3D]) -> void:
	if l.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = l.size()
	for i in l.size():
		mm.set_instance_transform(i, l[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	add_child(mi)


func _boite(t: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = t
	return b


func _ici(q: Vector2, y := 0.0) -> Vector3:
	return to_local(en_monde(q)) + Vector3.UP * y


func _lampe(p: Vector3, col: Color, force: float, portee: float) -> void:
	var o := OmniLight3D.new()
	o.light_color = col
	o.light_energy = force
	o.omni_range = portee
	o.omni_attenuation = 1.1
	o.shadow_enabled = false
	o.distance_fade_enabled = true
	o.distance_fade_begin = 55.0
	o.distance_fade_length = 18.0
	add_child(o)
	o.position = p
	_lampes.append([o, force, randf() * 9.0])


## Un cadre de bois en travers de la galerie, avec sa lanterne
func _cadre(q: Vector2, dir: Vector2, poutres: Array[Transform3D], lanternes: Array[Transform3D], eclaire: bool) -> void:
	var cote := dir.orthogonal()
	var a := atan2(dir.x, dir.y)
	var b := Basis(Vector3.UP, a)
	var y := _ici(q).y
	for s in [-1.0, 1.0]:
		var p: Vector2 = q + cote * s * 2.2
		poutres.append(Transform3D(b * Basis(Vector3.BACK, s * 0.08) * Basis.from_scale(Vector3(0.28, 3.9, 0.28)), Vector3(_ici(p).x, y + 1.7, _ici(p).z)))
	poutres.append(Transform3D(b * Basis.from_scale(Vector3(5.2, 0.32, 0.36)), Vector3(q.x, y + 3.62, q.y)))
	var l := Vector3(q.x, y + 3.0, q.y) + Vector3(cote.x, 0, cote.y) * 1.1
	lanternes.append(Transform3D(b, l))
	if eclaire:
		_lampe(l + Vector3.DOWN * 0.3, fiche.lampe, 3.6, 13.0)


func _wagon(q: Vector2, dir: Vector2) -> void:
	var n := Node3D.new()
	add_child(n)
	n.position = _ici(q, 0.12)
	n.rotation.y = atan2(dir.x, dir.y)
	var am := Delires.piece
	am.call(n, _boite(Vector3(1.25, 0.12, 2.0)), _fer, Vector3(0, 0.42, 0))
	for s in [-1.0, 1.0]:
		am.call(n, _boite(Vector3(0.09, 0.85, 2.1)), _bois, Vector3(s * 0.7, 0.86, 0), Vector3(0, 0, -s * 0.14))
		am.call(n, _boite(Vector3(1.4, 0.85, 0.09)), _bois, Vector3(0, 0.86, s * 1.02), Vector3(s * 0.1, 0, 0))
		for t in [-0.6, 0.6]:
			var r := CylinderMesh.new()
			r.top_radius = 0.24
			r.bottom_radius = 0.24
			r.height = 0.1
			r.radial_segments = 10
			am.call(n, r, _fer, Vector3(s * 0.6, 0.24, t), Vector3(0, 0, PI * 0.5))
	for k in 7:
		am.call(n, _gemme(), _minerai if k % 2 else _luit, Vector3(randf_range(-0.4, 0.4), 1.05 + randf() * 0.25, randf_range(-0.7, 0.7)), Vector3(randf() * TAU, randf() * TAU, 0)).scale = Vector3.ONE * randf_range(0.4, 0.8)
	var corps := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.5, 1.3, 2.2)
	cs.shape = bx
	cs.position.y = 0.65
	corps.add_child(cs)
	n.add_child(corps)


func _gemme() -> Mesh:
	var s := SphereMesh.new()
	s.radius = 0.4
	s.height = 0.8
	s.radial_segments = 6
	s.rings = 2
	return s


## Une plateforme de bois et sa cage : on remonte par là
func _cage(q: Vector2) -> void:
	var p := _ici(q)
	_cages.append(to_global(p))
	Delires.piece(self, _boite(Vector3(3.0, 0.16, 3.0)), _bois, p + Vector3.UP * 0.06)
	for x in [-1.4, 1.4]:
		for z in [-1.4, 1.4]:
			Delires.piece(self, _boite(Vector3(0.16, 4.6, 0.16)), _bois, p + Vector3(x, 2.3, z))
	Delires.piece(self, _boite(Vector3(3.1, 0.16, 3.1)), _bois, p + Vector3.UP * 4.6)
	for x in [-1.4, 1.4]:
		Delires.piece(self, _boite(Vector3(0.05, 40.0, 0.05)), _fer, p + Vector3(x, 24.0, 0))
	_lampe(p + Vector3.UP * 3.9, Color(1.0, 0.86, 0.55), 5.0, 14.0)
	Delires.piece(self, _gemme(), _luit, p + Vector3.UP * 4.2).scale = Vector3.ONE * 0.4


func _batir() -> void:
	name = "Mine"
	rayon = 9999.0
	var rng := RandomNumberGenerator.new()
	rng.seed = monde.gen.graine * 7 + numero * 131 + 5
	for essai in 200:
		if _tracer(rng):
			break
	_creuser()
	_bois = Delires.matiere(Color(0.36, 0.22, 0.12))
	_fer = Delires.matiere(Color(0.3, 0.29, 0.31))
	_fer.metallic = 0.6
	_fer.roughness = 0.45
	_luit = StandardMaterial3D.new()
	_luit.albedo_color = fiche.couleur
	_luit.emission_enabled = true
	_luit.emission = fiche.couleur
	_luit.emission_energy_multiplier = 1.6
	_luit.roughness = 0.25
	_minerai = Delires.matiere(fiche.minerai)
	_minerai.metallic = 0.55
	_minerai.roughness = 0.35
	_roche()
	_galeries(rng)
	_salles(rng)
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = fiche.brume
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = fiche.ambiance
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = fiche.brume
	env.fog_density = 0.016
	env.glow_enabled = true
	env.glow_intensity = 0.5
	garde = Garde.new()
	garde.mine = self
	add_child(garde)
	garde.top_level = true
	garde.global_transform = Transform3D.IDENTITY
	var g := Fond.new(monde.gen.graine)
	g.mine = self
	garde.gen = g
	garde.heros = heros
	garde.combat = monde.combat
	garde.magie = monde.combat.magie
	garde.actif = monde.menaces.actif


func _galeries(rng: RandomNumberGenerator) -> void:
	var poutres: Array[Transform3D] = []
	var lanternes: Array[Transform3D] = []
	var traverses: Array[Transform3D] = []
	var rails: Array[Transform3D] = []
	for t in tunnels:
		var pts: PackedVector2Array = t[2]
		var long := 0.0
		for i in 8:
			long += pts[i].distance_to(pts[i + 1])
		var voie: bool = salles[t[1]].genre != "recoin"
		var avant := pts[0]
		var fait := 0.0
		var suivant: float = salles[t[0]].r + 1.0
		var pair := 0
		var m := int(long / 0.7)
		for k in range(1, m + 1):
			var u := float(k) / m * 8.0
			var i := mini(int(u), 7)
			var q := pts[i].lerp(pts[i + 1], u - i)
			var dir := (q - avant).normalized()
			if voie:
				var a3 := _ici(avant, 0.05)
				var b3 := _ici(q, 0.05)
				var v := b3 - a3
				var base := Basis.looking_at(v, Vector3.UP)
				traverses.append(Transform3D(base * Basis.from_scale(Vector3(1.7, 0.1, 0.24)), (a3 + b3) * 0.5))
				for s in [-0.6, 0.6]:
					rails.append(Transform3D(base * Basis.from_scale(Vector3(0.09, 0.14, v.length() + 0.06)), (a3 + b3) * 0.5 + base.x * s + Vector3.UP * 0.1))
			fait += avant.distance_to(q)
			if fait > suivant and fait < long - float(salles[t[1]].r) - 0.5:
				suivant += 6.5
				_cadre(q, dir, poutres, lanternes, pair % 2 == 0)
				pair += 1
			avant = q
		if voie and t[0] > 0 and rng.randf() < 0.75:
			_wagon(pts[1].lerp(pts[2], rng.randf()), pts[2] - pts[1])
	_semer(_boite(Vector3.ONE), _bois, poutres)
	_semer(_boite(Vector3.ONE), _bois, traverses)
	_semer(_boite(Vector3.ONE), _fer, rails)
	var lan := CylinderMesh.new()
	lan.top_radius = 0.13
	lan.bottom_radius = 0.17
	lan.height = 0.36
	lan.radial_segments = 6
	var ml := StandardMaterial3D.new()
	ml.albedo_color = fiche.lampe
	ml.emission_enabled = true
	ml.emission = fiche.lampe
	ml.emission_energy_multiplier = 3.0
	_semer(lan, ml, lanternes)


func _salles(rng: RandomNumberGenerator) -> void:
	var cristaux: Array[Transform3D] = []
	var pierres: Array[Transform3D] = []
	var pepites: Array[Transform3D] = []
	var recoins := 0
	for i in salles.size():
		var s: Dictionary = salles[i]
		var fond: bool = s.genre == "fond"
		# des grappes de cristaux contre les parois, des pointes de roche au sol et au plafond
		for g in (7 if fond else 4):
			var a := rng.randf() * TAU
			var q: Vector2 = s.p + Vector2.from_angle(a) * (float(s.r) - 0.7)
			var p := _ici(q)
			if profondeur(to_global(p).x, to_global(p).z) > 0.1 or _sur_galerie(q):
				continue
			var k := rng.randf_range(0.7, 1.5) * (1.5 if fond else 1.0)
			for c in 5:
				cristaux.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.6, 0.6), rng.randf() * TAU, rng.randf_range(-0.6, 0.6))) * Basis.from_scale(Vector3(0.32, rng.randf_range(1.0, 2.2), 0.32) * k), p + Vector3(rng.randf_range(-0.7, 0.7), 0.1, rng.randf_range(-0.7, 0.7)) * k))
			if g % 2 == 0:
				_lampe(p + Vector3.UP * 1.4, fiche.couleur, 3.0, 11.0)
		for g in (16 if fond else 9):
			var a := rng.randf() * TAU
			var q: Vector2 = s.p + Vector2.from_angle(a) * float(s.r) * sqrt(rng.randf_range(0.1, 0.95))
			var p := _ici(q)
			var h := to_local(Vector3(to_global(p).x, plafond(to_global(p).x, to_global(p).z), to_global(p).z)).y
			var l := rng.randf_range(0.8, 2.4) * (1.6 if fond else 1.0)
			pierres.append(Transform3D(Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3(l * 0.34, l, l * 0.34)), Vector3(p.x, h - l * 0.42, p.z)))
			if q.distance_to(s.p) > float(s.r) * 0.8 and not _sur_galerie(q):
				pierres.append(Transform3D(Basis.from_scale(Vector3(l * 0.4, l * 0.8, l * 0.4)), p + Vector3.UP * l * 0.3))
			pepites.append(Transform3D(Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, 0)) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.2, 0.55)), p + Vector3.UP * 0.05))
		_lampe(_ici(s.p, float(s.h) * 0.62), (fiche.lampe as Color).lerp(fiche.couleur, 0.35), 4.0 if not fond else 6.5, float(s.r) * 2.0)
		if s.genre == "salle" and rng.randf() < 0.7:
			for k in 3:
				var n: Node3D = (monde._scene(["caisse", "tonneau"][k % 2]) as PackedScene).instantiate()
				Toon.appliquer(n, 0.012, false)
				add_child(n)
				n.position = _ici((s.p as Vector2) + Vector2.from_angle(2.0 + k * 0.32) * float(s.r) * 0.72)
				n.rotation.y = rng.randf() * TAU
				n.scale = Vector3.ONE * 1.3
		if s.genre == "recoin":
			_page(s.p, fiche.pages[recoins])
			recoins += 1
	_semer(_cone(), _luit, cristaux)
	_semer(_cone(), Delires.matiere((fiche.roche as Color).lightened(0.08)), pierres)
	_semer(_gemme(), _minerai, pepites)
	_cage((salles[0].p as Vector2) - _sens(0) * 3.6)
	_cage((salles[-1].p as Vector2) + _sens(salles.size() - 1) * 12.0)
	_poser_coffre()


func _cone() -> Mesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = 0.5
	c.height = 1.0
	c.radial_segments = 6
	c.rings = 0
	return c


func _sur_galerie(q: Vector2) -> bool:
	for t in tunnels:
		for i in 8:
			if Geometry2D.get_closest_point_to_segment(q, t[2][i], t[2][i + 1]).distance_to(q) < 3.4:
				return true
	return false


## La direction de la galerie qui part de l'entrée, ou qui arrive au fond
func _sens(i: int) -> Vector2:
	for t in tunnels:
		if i == 0 and t[0] == 0 and salles[t[1]].genre != "recoin":
			return ((t[2][2] as Vector2) - t[2][0]).normalized()
		if i > 0 and t[1] == i:
			return ((t[2][8] as Vector2) - t[2][6]).normalized()
	return Vector2.UP


func _page(q: Vector2, nom: String) -> void:
	var p := _ici(q)
	var socle := CylinderMesh.new()
	socle.top_radius = 0.5
	socle.bottom_radius = 0.72
	socle.height = 1.0
	socle.radial_segments = 6
	Delires.piece(self, socle, _fer, p + Vector3.UP * 0.45)
	if monde.combat.maitrise.trouvailles.has("page:" + nom):
		return
	var n: Node3D = (monde._scene("parchemin") as PackedScene).instantiate()
	Toon.appliquer(n, 0.012, false)
	add_child(n)
	n.position = p + Vector3.UP * 1.7
	n.scale = Vector3.ONE * 1.5
	var o := OmniLight3D.new()
	o.light_color = Color(1.0, 0.82, 0.4)
	o.light_energy = 4.0
	o.omni_range = 8.0
	n.add_child(o)
	_pages.append([n, nom, p.y + 1.7])


func _poser_coffre() -> void:
	var s: Dictionary = salles[-1]
	var d := _sens(salles.size() - 1)
	_coffre = Node3D.new()
	add_child(_coffre)
	_coffre.position = _ici((s.p as Vector2) + d * 6.0)
	_coffre.rotation.y = atan2(-d.x, -d.y)
	Delires.piece(_coffre, _boite(Vector3(2.2, 0.95, 1.3)), _bois, Vector3(0, 0.55, 0))
	for x in [-0.95, 0.0, 0.95]:
		Delires.piece(_coffre, _boite(Vector3(0.16, 1.02, 1.38)), _fer, Vector3(x, 0.55, 0))
	_couvercle = Node3D.new()
	_coffre.add_child(_couvercle)
	_couvercle.position = Vector3(0, 1.03, -0.65)
	Delires.piece(_couvercle, _boite(Vector3(2.24, 0.42, 1.34)), _bois, Vector3(0, 0.2, 0.65))
	for x in [-0.95, 0.0, 0.95]:
		Delires.piece(_couvercle, _boite(Vector3(0.16, 0.48, 1.42)), _fer, Vector3(x, 0.2, 0.65))
	Delires.piece(_couvercle, _boite(Vector3(0.34, 0.4, 0.1)), _luit, Vector3(0, -0.02, 1.36))
	var corps := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(2.2, 1.4, 1.4)
	cs.shape = bx
	cs.position.y = 0.7
	corps.add_child(cs)
	_coffre.add_child(corps)


# ---------------------------------------------------------------- y vivre

func _eclairer(so: DirectionalLight3D) -> void:
	so.light_energy = 0.0


func _poser_boss() -> void:
	etat = "attente"


func _placer() -> void:
	super()
	var d := _sens(0)
	heros.yaw_cam = atan2(-d.x, -d.y)
	heros._cap = heros.yaw_cam + PI
	heros.sans_lissage()


func _presenter() -> void:
	monde.interface.annoncer(String(fiche.nom).to_upper(), fiche.couleur, "MINE ABANDONNÉE   ·   NIVEAU %d" % garde.niveau(Vector3.ZERO))


## Tombé : on se relève à la cage de l'entrée ; les salles déjà vidées le restent
func recommencer() -> void:
	monde.combat.pv = monde.combat.pv_max
	monde.combat.mana = monde.combat.mana_max
	_placer()
	monde.ecran.flash_ecran(0.5)


func _pres_d_une_cage() -> bool:
	return _cages.any(func(c: Vector3) -> bool: return c.distance_to(heros.global_position) < 2.6)


func _pres_du_coffre() -> bool:
	return not _ouvert and _coffre.global_position.distance_to(heros.global_position) < 3.4


func _physics_process(dt: float) -> void:
	if dedans != self or _fermee or garde == null:
		return
	_t += dt
	var h := heros.global_position
	if h.y < sol(h.x, h.z) - 3.0 or profondeur(h.x, h.z) > 3.5:
		_repecher_dedans(h)
	for l in _lampes:
		var o: OmniLight3D = l[0]
		o.light_energy = float(l[1]) * (0.9 + 0.1 * sin(_t * 7.0 + l[2]) * sin(_t * 3.1 + l[2] * 2.0))
	for x in _pages.duplicate():
		var n: Node3D = x[0]
		n.position.y = float(x[2]) + sin(_t * 2.0) * 0.12
		n.rotation.y += dt * 1.4
		if n.global_position.distance_to(h + Vector3.UP) < 2.0 and not heros.fige:
			_pages.erase(x)
			n.queue_free()
			monde.combat.trouver("page:" + x[1])
	if monde.envers.occupe or heros.fige:
		return
	var t := ""
	if _pres_d_une_cage():
		t = "%s : REMONTER À LA SURFACE" % Touches.nom("agir")
	elif _pres_du_coffre():
		t = "%s : OUVRIR LE COFFRE" % Touches.nom("agir") if garde._vides.has(salles.size() - 1) else "LE GARDIEN VEILLE ENCORE"
	monde.interface.invite = t if not monde.ecran_ouvert() else ""


## Passé à travers la roche : retour au point le plus proche d'une galerie
func _repecher_dedans(h: Vector3) -> void:
	var q := Vector2(h.x - centre().x, h.z - centre().z)
	var mieux: Vector2 = salles[0].p
	for t in tunnels:
		for x: Vector2 in t[2]:
			if x.distance_to(q) < mieux.distance_to(q):
				mieux = x
	heros.global_position = en_monde(mieux) + Vector3.UP * 0.5
	heros.velocity = Vector3.ZERO


func agir() -> bool:
	if monde.envers.occupe:
		return false
	if _pres_d_une_cage():
		sortir()
		return true
	if _pres_du_coffre() and garde._vides.has(salles.size() - 1):
		_ouvert = true
		Reseau.clans.exploit(2)
		_couvercle.create_tween().tween_property(_couvercle, "rotation:x", -1.9, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var p := _coffre.global_position + Vector3.UP * 1.2
		Bruits.jouer(heros, "sonnette", p, 0.8, 4.0)
		Vfx.gerbe(monde, p, "magie", 60, 1.2, fiche.couleur)
		_lampe(to_local(p + Vector3.UP), Color(1.0, 0.8, 0.4), 6.0, 10.0)
		for i in 8:
			garde.gemme(p, 14.0 + 4.0 * float(fiche.niveau))
		if not monde.combat.trouver("arme:" + String(fiche.arme)):
			monde.ecran.message("Le coffre est plein de gemmes. L'arme, tu l'as déjà.", fiche.couleur)
		return true
	return false
