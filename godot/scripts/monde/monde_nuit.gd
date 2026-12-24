class_name MondeNuit
extends Node3D
## Un des mondes de la Nuit blanche (ArenaNuit) : son sol, son ciel, sa lumière, son décor, et la façon dont il est dessiné
## (shaders/monde_style.gdshader). Ils sont tous bâtis à l'entrée ; on passe de l'un à l'autre en une image.
##   fin : ce qu'il y a derrière l'image · futur : une ville au-dessus, une ville au-dessous · cretace : la jungle, avant nous
##   dessin : un cahier d'enfant · pixels : une vieille machine · blanc : plus rien du tout

const NOMS := ["fin", "futur", "cretace", "dessin", "pixels", "blanc"]
const LIEUX := {"fin": "CE QU'IL Y A DERRIÈRE", "futur": "DANS MILLE ANS", "cretace": "AVANT TOUT LE MONDE", "dessin": "TON CAHIER, PAGE 12", "pixels": "NIVEAU 99", "blanc": "RIEN"}

var nom := ""
var arene: Node3D
var sol: Morceaux
var env: Environment
var ciel: ShaderMaterial
var lum := [Vector3(-0.8, 0.5, 0), Color.WHITE, 1.4]
var style := 0
var force := 1.0
var pesanteur := 1.0
var rayon := 60.0                        # au-delà, on ne passe pas (60 : on tombe avant)
var agite := 0.0
var _t := 0.0
var _flotte: Array = []                  # [nœud, vitesse de rotation, amplitude, départ, y]
var _betes: Array = []                   # [Dino, chemin]
var _h := RandomNumberGenerator.new()


func batir(n: String, a: Node3D) -> MondeNuit:
	nom = n
	arene = a
	name = "monde_" + n
	_h.seed = hash(n)
	a.add_child(self)
	sol = Morceaux.new()
	add_child(sol)
	call("_" + n)
	sol.forme = forme
	sol.poser()
	allumer(false)
	return self


## Éteint, il ne coûte rien : ni image, ni collision, ni calcul
func allumer(oui: bool) -> void:
	visible = oui
	process_mode = Node.PROCESS_MODE_INHERIT if oui else Node.PROCESS_MODE_DISABLED
	if oui:
		sol.t = 0.0
		sol.agite = agite
		sol.poser()


# ---------------------------------------------------------------- outils

func _ambiance(ambiante: Color, k: float, brume: Color, dens: float, expo := 1.0) -> void:
	env = Cite.environnement()
	env.ambient_light_color = ambiante
	env.ambient_light_energy = k
	env.fog_light_color = brume
	env.fog_density = dens
	env.tonemap_exposure = expo
	env.glow_bloom = 0.02
	env.ssao_enabled = true


func _au_ciel(sh: String, val: Dictionary) -> void:
	ciel = ShaderMaterial.new()
	ciel.shader = load("res://shaders/%s.gdshader" % sh)
	for x in val:
		ciel.set_shader_parameter(x, val[x])
	env.sky = env.sky.duplicate()
	env.sky.sky_material = ciel


static func _mat(c: Color, rug := 0.85, lueur := 0.0, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rug
	m.metallic = metal
	if lueur > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = lueur
	return m


static func _grain(c: Color, sombre: Color, clair: Color, ech := 0.09, rug := 0.9) -> StandardMaterial3D:
	var m := _mat(c, rug)
	var b := NoiseTexture2D.new()
	b.seamless = true
	var f := FastNoiseLite.new()
	f.frequency = 0.014
	f.fractal_octaves = 5
	b.noise = f
	var g := Gradient.new()
	g.set_color(0, sombre)
	g.set_color(1, clair)
	b.color_ramp = g
	m.albedo_texture = b
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * ech
	return m


func _pose(m: Mesh, mat: Material, p: Vector3, rot := Vector3.ZERO, ech := Vector3.ONE, parent: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = p
	mi.rotation = rot
	mi.scale = ech
	(parent if parent else self).add_child(mi)
	return mi


func _modele(n: String) -> Node3D:
	if Arbres.existe(n):
		return Arbres.seul(n)
	var x: Node3D = (arene.monde._scene(n) as PackedScene).instantiate()
	Toon.appliquer(x, 0.02, false)
	return x


func _morceau(genre: String, poly: PackedVector2Array, c: Vector2, dessus: Material, dessous: Material, ep: float, i: int, murs := []) -> Morceaux.Morceau:
	var m := sol.ajouter(genre, [[Morceaux.roche(poly, ep, i), dessous], [ArenaReve._dalle(poly), dessus]], poly, murs)
	m.pos = Vector3(c.x, 0, c.y)
	m.n.set_meta("base", m.pos)
	return m


## Beaucoup de fois le même objet
func _foule(mesh: Mesh, mat: Material, l: Array, custom := []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = not custom.is_empty()
	mm.mesh = mesh
	mm.instance_count = l.size()
	for i in l.size():
		mm.set_instance_transform(i, l[i])
		if not custom.is_empty():
			mm.set_instance_custom_data(i, custom[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	if mat:
		mi.material_override = mat
	add_child(mi)
	return mi


## Où va chaque morceau du sol
func forme(m: Morceaux.Morceau, t: float) -> Array:
	var b: Vector3 = m.n.get_meta("base")
	var r := Vector2(b.x, b.z).length()
	match nom:
		"fin":                                # tout part à la dérive ; le milieu tient
			if m.genre == "bord":
				return [b * 1.05 + Vector3.UP * (sin(t * 0.5 + m.i * 1.9) * 1.1 + 0.3), sin(t * 0.3 + m.i) * 0.07, (m.i + int(t / 9.0)) % 5 != 0]
			return [b + Vector3.UP * (0.0 if r < 1.0 else sin(t * 0.45 + m.i * 2.3) * 0.28), 0.0, true]
		"futur":                              # les dalles montent et descendent, comme un égaliseur
			var k := smoothstep(9.0, 26.0, r)
			return [b + Vector3.UP * roundf(sin(t * 1.1 + b.x * 0.16 + b.z * 0.11) * 2.0) * 0.55 * k, 0.0, true]
		"dessin":                             # des feuilles qui respirent
			return [b + Vector3.UP * sin(t * 0.7 + b.x * 0.1 + b.z * 0.13) * 0.35 * smoothstep(4.0, 24.0, r), sin(t * 0.4 + m.i) * 0.03, true]
		"pixels":                             # des blocs, par paliers entiers, et des trous qui changent de place
			var tour := int(t / 7.0)
			var haut := float((m.i * 7 + tour * 3) % 3) * 0.7 if r > 12.0 else 0.0
			return [b + Vector3.UP * haut, 0.0, r < 12.0 or (m.i * 5 + tour * 11) % 9 != 0]
	return [b, 0.0, true]


func _process(dt: float) -> void:
	_t += dt
	for x in _flotte:
		var n := x[0] as Node3D
		n.position.y = float(x[4]) + sin(_t * 0.35 + float(x[3])) * float(x[2])
		n.rotate_y(float(x[1]) * dt)
		if nom == "fin":                      # aspirés, lentement, vers le haut
			x[4] = float(x[4]) + dt * 1.6
			if float(x[4]) > 150.0:
				x[4] = -60.0
	for x in _betes:
		(x[1] as Callable).call(x[0], _t)


# ---------------------------------------------------------------- 1. ce qu'il y a derrière

func _fin() -> void:
	style = 1
	force = 0.85
	agite = 0.35
	_ambiance(Color(0.6, 0.3, 0.34), 0.75, Color(0.3, 0.04, 0.03), 0.0016, 1.05)
	_au_ciel("ciel_fin", {"futur": 0.0})
	lum = [Vector3(-0.42, 0.15, 0), Color(1.0, 0.72, 0.6), 1.7]
	var herbe := _grain(Color(0.42, 0.55, 0.3), Color(0.6, 0.6, 0.55), Color(1.1, 1.1, 1.0))
	var route := _grain(Color(0.2, 0.2, 0.23), Color(0.6, 0.6, 0.62), Color(1.15, 1.15, 1.15), 0.3)
	var roc := _grain(Color(0.24, 0.17, 0.16), Color(0.5, 0.5, 0.5), Color(1.1, 1.05, 1.0))
	var blanc := _mat(Color(0.95, 0.93, 0.88), 0.8, 0.25)
	for i in 19:
		var p: Array
		var g := "moyeu"
		if i == 0:
			p = Morceaux.part(0.0, 8.0, 0.0, TAU)
		elif i <= 6:
			g = "milieu"
			p = Morceaux.part(8.0, 18.0, (i - 1.5) * TAU / 6.0, (i - 0.5) * TAU / 6.0)
		else:
			g = "bord"
			p = Morceaux.part(18.0, 29.0, (i - 7.5) * TAU / 12.0, (i - 6.5) * TAU / 12.0)
		# un bout de prairie, un bout de rue : les deux mondes ont été déchirés ensemble
		var ru := i % 3 == 1
		var m := _morceau(g, p[0], p[1], route if ru else herbe, roc, 7.0, i)
		if ru:
			for k in 3:
				_pose(Reveil._boite(0.22, 0.03, 1.5), blanc, Vector3((k - 1) * 0.1, 0.04, (k - 1) * 2.8), Vector3.ZERO, Vector3.ONE, m.n)
	# ce qui restait des deux mondes s'en va par le haut
	var l := ["maison_a", "maison_b", "maison_c", "eglise", "moulin", "arbre_rond", "sapin", "chene_geant", "puits", "charrette", "lanterne"]
	for i in 46:
		var n := _modele(l[i % l.size()])
		_dans_le_vide(n, _h.randf_range(1.2, 2.6), 45.0, 190.0)
	var bat := ["conteneur", "bus", "camion", "distributeur", "epave", "cabane_a", "feu"]
	for i in 26:
		var n := (load("res://assets/cite/modeles/%s.glb" % bat[i % bat.size()]) as PackedScene).instantiate() as Node3D
		_dans_le_vide(n, _h.randf_range(1.0, 2.2), 40.0, 150.0)
	var tour := _mat(Color(0.06, 0.06, 0.08), 0.6)
	var sh := ShaderMaterial.new()
	sh.shader = load("res://shaders/tour_futur.gdshader")
	var ts: Array = []
	var cs: Array = []
	for i in 34:
		var a := _h.randf() * TAU
		var r := _h.randf_range(110, 330)
		var b := Basis.from_euler(Vector3(_h.randf_range(-0.7, 0.7), a, _h.randf_range(-0.7, 0.7))).scaled_local(Vector3(_h.randf_range(14, 26), _h.randf_range(60, 150), _h.randf_range(14, 26)))
		ts.append(Transform3D(b, Vector3(sin(a) * r, _h.randf_range(-70, 90), cos(a) * r)))
		cs.append(Color(0.9, 0.1, 0, 0))
	_foule(Reveil._boite(1, 1, 1), tour, ts, cs)
	_braises()


func _dans_le_vide(n: Node3D, ech: float, r0: float, r1: float) -> void:
	add_child(n)
	var a := _h.randf() * TAU
	var r := _h.randf_range(r0, r1)
	n.position = Vector3(sin(a) * r, _h.randf_range(-60, 150), cos(a) * r)
	n.rotation = Vector3(_h.randf_range(-0.8, 0.8), _h.randf() * TAU, _h.randf_range(-0.8, 0.8))
	n.scale = Vector3.ONE * ech
	_flotte.append([n, _h.randf_range(-0.2, 0.2), 1.5, _h.randf() * 9.0, n.position.y])


func _braises() -> void:
	var g := GPUParticles3D.new()
	g.amount = 500
	g.lifetime = 7.0
	g.preprocess = 7.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(60, 10, 60)
	pm.direction = Vector3.UP
	pm.spread = 20.0
	pm.initial_velocity_min = 4.0
	pm.initial_velocity_max = 9.0
	pm.gravity = Vector3.ZERO
	g.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.16
	q.material = Vfx.mat_lumiere(Color(1.0, 0.9, 0.8), 0.9)
	(q.material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	g.draw_pass_1 = q
	g.visibility_aabb = AABB(Vector3(-80, -40, -80), Vector3(160, 120, 160))
	add_child(g)


# ---------------------------------------------------------------- 2. dans mille ans

func _futur() -> void:
	style = 2
	_ambiance(Color(0.42, 0.45, 0.95), 0.8, Color(0.3, 0.05, 0.32), 0.0022, 1.15)
	env.glow_intensity = 0.7
	_au_ciel("ciel_fin", {"futur": 1.0})
	lum = [Vector3(-0.9, 0.7, 0), Color(0.75, 0.7, 1.0), 1.0]
	var verre := _mat(Color(0.03, 0.035, 0.07), 0.16, 0.0, 0.6)
	var cyan := _mat(Color(0.1, 0.9, 1.0), 0.4, 2.2)
	var rose := _mat(Color(1.0, 0.15, 0.7), 0.4, 2.2)
	var R := 4.6
	var i := 0
	for q in range(-4, 5):
		for s in range(-4, 5):
			var c := Vector2(R * 1.5 * q, R * sqrt(3.0) * (s + q * 0.5))
			if c.length() > 28.5:
				continue
			var hexa := PackedVector2Array()
			var fil := PackedVector2Array()
			for k in 6:
				hexa.append(Vector2.from_angle(k * TAU / 6.0) * (R - 0.09))
				fil.append(Vector2.from_angle(k * TAU / 6.0) * (R - 0.02))
			var m := sol.ajouter("hexa", [[_colonne(hexa, 2.6), verre]], hexa)
			m.pos = Vector3(c.x, 0, c.y)
			m.n.set_meta("base", m.pos)
			var fi := _pose(_cadre(fil, 0.16), cyan if (q + s) % 2 == 0 else rose, Vector3(0, 0.03, 0), Vector3.ZERO, Vector3.ONE, m.n)
			fi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			i += 1
	var sh := ShaderMaterial.new()
	sh.shader = load("res://shaders/tour_futur.gdshader")
	var ts: Array = []
	var cs: Array = []
	for haut in 2:                            # une ville pousse vers le haut, l'autre pend du ciel
		for k in 190:
			var a := _h.randf() * TAU
			var r := 62.0 + 430.0 * sqrt(_h.randf())
			var l := _h.randf_range(12, 34)
			var y := _h.randf_range(80, 210) * (1.0 + r / 700.0)
			var p := Vector3(sin(a) * r, -110.0 + y * 0.5 if haut == 0 else 330.0 - y * 0.5, cos(a) * r)
			ts.append(Transform3D(Basis(Vector3.UP, roundf(_h.randf() * 4.0) * PI / 8.0).scaled_local(Vector3(l, y, l * _h.randf_range(0.6, 1.0))), p))
			cs.append(Color(_h.randf(), _h.randf(), 0, 0))
	var mt := _foule(Reveil._boite(1, 1, 1), sh, ts, cs)
	mt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tr := ShaderMaterial.new()
	tr.shader = load("res://shaders/trafic_futur.gdshader")
	ts = []
	cs = []
	for v in 26:
		var a := _h.randf() * TAU
		var o := Vector3(cos(a), 0, -sin(a)) * _h.randf_range(38, 210) * (1.0 if v % 2 else -1.0) + Vector3.UP * _h.randf_range(-24, 90)
		var vit := _h.randf_range(0.09, 0.2)
		for k in 34:
			ts.append(Transform3D(Basis(Vector3.UP, a), o + Vector3(_h.randf_range(-1.2, 1.2), _h.randf_range(-0.5, 0.5), 0)))
			cs.append(Color(vit * (1.0 if v % 2 else -1.0), _h.randf(), float(v % 2), 0))
	var tf := _foule(Reveil._boite(0.5, 0.25, 5.0), tr, ts, cs)
	tf.custom_aabb = AABB(Vector3(-600, -100, -600), Vector3(1200, 300, 1200))
	for k in 6:                               # de grands anneaux qui tournent
		var an := _pose(Reveil._tore(1.0, 1.02), cyan if k % 2 else rose, Vector3(0, 40.0 + 18.0 * k, 0), Vector3(_h.randf_range(-0.3, 0.3), 0, _h.randf_range(-0.3, 0.3)), Vector3.ONE * (70.0 + 22.0 * k))
		an.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flotte.append([an, 0.1 + 0.05 * k, 3.0, k, an.position.y])


static func _colonne(poly: PackedVector2Array, ep: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for k in poly.size():
		var a := poly[k]
		var b := poly[(k + 1) % poly.size()]
		for q in [Vector3.ZERO, Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y)]:
			st.add_vertex(q)
		for q in [Vector3(a.x, 0, a.y), Vector3(a.x, -ep, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, 0, b.y), Vector3(a.x, -ep, a.y), Vector3(b.x, -ep, b.y)]:
			st.add_vertex(q)
	st.generate_normals()
	return st.commit()


## Un liseré plat à l'intérieur d'un contour
static func _cadre(poly: PackedVector2Array, l: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in poly.size():
		var a := poly[k]
		var b := poly[(k + 1) % poly.size()]
		var ia := a * (1.0 - l / a.length())
		var ib := b * (1.0 - l / b.length())
		for q in [a, b, ib, a, ib, ia]:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(q.x, 0, q.y))
	return st.commit()


# ---------------------------------------------------------------- 3. avant tout le monde

func _cretace() -> void:
	style = 3
	rayon = 30.5                              # la terre continue, mais la jungle ne laisse pas passer
	_ambiance(Color(0.62, 0.62, 0.55), 0.8, Color(0.78, 0.55, 0.34), 0.0021, 1.05)
	_au_ciel("ciel_reve", {"haut": Color(0.2, 0.36, 0.5), "bas": Color(1.0, 0.62, 0.34), "nuit": 0.0, "astre": Vector3(0.55, 0.36, -1.0), "astre_c": Color(1.0, 0.75, 0.45), "astre_r": 0.045})
	lum = [Vector3(-0.5, 0.75, 0), Color(1.0, 0.82, 0.58), 2.1]
	var terre := _grain(Color(0.44, 0.34, 0.2), Color(0.5, 0.62, 0.4), Color(1.2, 1.05, 0.9), 0.07)
	var roc := _grain(Color(0.34, 0.27, 0.2), Color(0.5, 0.5, 0.5), Color(1.1, 1.05, 1.0))
	for i in 15:
		var p: Array
		if i == 0:
			p = Morceaux.part(0.0, 11.0, 0.0, TAU)
		elif i <= 5:
			p = Morceaux.part(11.0, 21.0, (i - 1.5) * TAU / 5.0, (i - 0.5) * TAU / 5.0, 0.0)
		else:
			p = Morceaux.part(21.0, 32.0, (i - 6.5) * TAU / 9.0, (i - 5.5) * TAU / 9.0, 0.0)
		_morceau("terre", p[0], p[1], terre, roc, 6.0, i)
	_pose(_terrain_cretace(), terre, Vector3.ZERO)
	var lave := _mat(Color(1.0, 0.32, 0.05), 0.6, 3.0)
	_pose(Reveil._tube(17.0, 1.0, 17.0, 24), lave, _VOLCAN + Vector3.UP * 118.0)
	for k in 5:                               # des coulées
		var a := -0.9 + k * 0.45
		var st: Array = []
		for j in 9:
			var r := 18.0 + j * 15.0
			var q := Vector2(_VOLCAN.x, _VOLCAN.z) + Vector2(sin(a + sin(j * 1.1 + k) * 0.12), cos(a + sin(j * 1.1 + k) * 0.12)) * r
			st.append([Vector3(q.x, _y_cretace(q.x, q.y) + 0.2, q.y), 2.4 - 0.12 * j, 0.7])
		_pose(Dino.tour(st, Color.WHITE, Color.WHITE, 0.0, 8, 3), lave, Vector3.ZERO)
	_fumee(_VOLCAN + Vector3.UP * 122.0)
	# la jungle : palmiers et fougères plus hautes que des maisons
	for x in [["palmier", 150, 2.2, 4.6, 34.0, 210.0], ["fougere", 420, 3.5, 9.0, 32.5, 120.0], ["arbre_sombre", 90, 3.0, 5.5, 60.0, 260.0]]:
		var ts: Array = []
		for k in int(x[1]):
			var a := _h.randf() * TAU
			var r := lerpf(x[4], x[5], pow(_h.randf(), 1.5))
			var p := Vector3(sin(a) * r, 0, cos(a) * r)
			if Vector2(p.x - _VOLCAN.x, p.z - _VOLCAN.z).length() < 95.0 or absf(fposmod(a + 0.35, TAU) - 0.0) < 0.12:
				continue
			p.y = _y_cretace(p.x, p.z) - 0.3
			ts.append(Transform3D(Basis.from_euler(Vector3(_h.randf_range(-0.1, 0.1), _h.randf() * TAU, _h.randf_range(-0.1, 0.1))).scaled(Vector3.ONE * _h.randf_range(x[2], x[3])), p))
		if Arbres.existe(x[0]):
			for t: Transform3D in ts:
				var n := Arbres.seul(x[0])
				add_child(n)
				n.transform = t
		else:
			_foule(arene.monde._mesh_toon(x[0], false), null, ts)
	for k in 9:                               # des rochers à la lisière
		var a := k * TAU / 9.0 + 0.3
		var n := _modele("rocher_grand")
		add_child(n)
		n.position = Vector3(sin(a) * 35.0, -0.6, cos(a) * 35.0)
		n.rotation.y = _h.randf() * TAU
		n.scale = Vector3.ONE * _h.randf_range(1.4, 2.6)
	# ceux qui passent : deux longs cous au loin, des planeurs, et le grand carnassier qui nous tourne autour
	for k in 3:
		var d := Dino.creer("long", 2.6 + 0.4 * k)
		add_child(d)
		d.allure = 0.8
		_betes.append([d, func(b: Dino, t: float) -> void:
			var a := t * 0.012 + k * 0.5 - 0.5
			var r := 92.0 + 16.0 * k
			var p := Vector3(sin(a + PI) * r, 0, cos(a + PI) * r)
			b.position = Vector3(p.x, _y_cretace(p.x, p.z) - 0.4, p.z)
			b.rotation.y = a + PI + PI * 0.5])
	for k in 7:
		var d := Dino.creer("vol", 2.2)
		add_child(d)
		d.allure = 0.25
		_betes.append([d, func(b: Dino, t: float) -> void:
			var a := t * (0.16 + 0.02 * k) + k * 1.3
			var r := 38.0 + 11.0 * k
			b.position = Vector3(sin(a) * r, 26.0 + 5.0 * k + 3.0 * sin(t * 0.4 + k), cos(a) * r)
			b.rotation = Vector3(0, a + PI * 0.5, -0.25)])
	var rex := Dino.creer("rex", 2.1)
	add_child(rex)
	rex.allure = 0.7
	set_meta("rex", rex)
	_betes.append([rex, func(b: Dino, t: float) -> void:
		var a := -t * 0.07 + 2.6
		b.position = Vector3(sin(a) * 41.0, _y_cretace(sin(a) * 41.0, cos(a) * 41.0) - 0.2, cos(a) * 41.0)
		b.rotation.y = a - PI * 0.5
		b.gueule = smoothstep(0.75, 1.0, sin(t * 0.6))])
	# et ce qui arrive : il grossit tout le long du combat
	var m := _pose(_boule(1.0, 24), _grain(Color(0.35, 0.14, 0.08), Color(0.3, 0.3, 0.3), Color(1.4, 1.0, 0.8), 0.4), Vector3.ZERO)
	(m.material_override as StandardMaterial3D).emission_enabled = true
	(m.material_override as StandardMaterial3D).emission = Color(1.0, 0.3, 0.05)
	(m.material_override as StandardMaterial3D).emission_energy_multiplier = 0.7
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tr := _pose(Reveil._tube(1.0, 9.0, 0.05, 20), Vfx.mat_lumiere(Color(1.0, 0.5, 0.15), 0.35), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, m)
	var dir := Vector3(-0.55, 0.62, -1.0).normalized()
	tr.quaternion = Quaternion(Vector3.UP, dir)
	tr.position = dir * 4.4
	set_meta("meteore", m)


const _VOLCAN := Vector3(-70, 0, -235)


static func _boule(r: float, n: int) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = n
	@warning_ignore("integer_division")
	s.rings = n / 2
	return s


static var _bruit: FastNoiseLite


static func _y_cretace(x: float, z: float) -> float:
	if _bruit == null:
		_bruit = FastNoiseLite.new()
		_bruit.frequency = 0.012
		_bruit.seed = 65
	var r := Vector2(x, z).length()
	var y := -0.35 + (_bruit.get_noise_2d(x, z) * 0.5 + 0.35) * 26.0 * smoothstep(34.0, 170.0, r) + 34.0 * smoothstep(200.0, 420.0, r)
	var v := Vector2(x - _VOLCAN.x, z - _VOLCAN.z).length()
	return maxf(y, 122.0 * exp(-maxf(v - 16.0, 0.0) / 52.0) - 6.0 + _bruit.get_noise_2d(x * 3.0, z * 3.0) * 6.0)


func _terrain_cretace() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var na := 120
	var rs: Array[float] = []
	for i in 46:
		rs.append(31.0 * pow(480.0 / 31.0, i / 45.0))
	for r in rs:
		for k in na:
			var a := k * TAU / na
			var p := Vector3(sin(a) * r, 0, cos(a) * r)
			st.add_vertex(Vector3(p.x, _y_cretace(p.x, p.z), p.z))
	for i in rs.size() - 1:
		for k in na:
			var a := i * na + k
			var b := i * na + (k + 1) % na
			for q in [a, b, a + na, b, b + na, a + na]:
				st.add_index(q)
	st.generate_normals(true)
	return st.commit()


func _fumee(p: Vector3) -> void:
	var g := GPUParticles3D.new()
	g.amount = 60
	g.lifetime = 14.0
	g.preprocess = 14.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 10.0
	pm.direction = Vector3(0.3, 1, 0)
	pm.spread = 12.0
	pm.initial_velocity_min = 8.0
	pm.initial_velocity_max = 14.0
	pm.gravity = Vector3(1.0, 0.4, 0)
	pm.scale_min = 0.7
	pm.scale_max = 1.5
	pm.scale_curve = Vfx._courbe(0.4, 1.0)
	pm.color_ramp = Vfx._rampe(Color(0.4, 0.2, 0.12), Color(0.16, 0.13, 0.13), 0.75)
	g.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(60, 60)
	q.material = Vfx.mat_particule(false)
	g.draw_pass_1 = q
	g.position = p
	g.visibility_aabb = AABB(Vector3(-150, -50, -150), Vector3(300, 350, 300))
	add_child(g)


## k : 0 un point dans le ciel, 1 il est là
func meteore(k: float) -> void:
	if has_meta("meteore"):
		var m := get_meta("meteore") as Node3D
		m.position = Vector3(-0.42, 0.62 - 0.12 * k, -1.0).normalized() * lerpf(900.0, 330.0, k)
		m.scale = Vector3.ONE * lerpf(16.0, 62.0, k * k)


# ---------------------------------------------------------------- 4. ton cahier

func _dessin() -> void:
	style = 4
	_ambiance(Color(0.95, 0.95, 1.0), 0.5, Color(0.95, 0.95, 0.95), 0.0, 1.0)      # pas trop clair : sur du blanc brûlé, le rouge des dangers disparaît
	_au_ciel("ciel_reve", {"haut": Color(0.45, 0.72, 1.0), "bas": Color(0.86, 0.95, 1.0), "nuit": 0.0, "astre_r": 0.0})
	lum = [Vector3(-0.85, 0.5, 0), Color(1.0, 0.97, 0.9), 0.55]
	var page := _mat(Color.WHITE, 1.0)
	var im := Image.create(256, 256, true, Image.FORMAT_RGB8)
	im.fill(Color(0.99, 0.98, 0.95))
	for y in range(0, 256, 32):
		im.fill_rect(Rect2i(0, y, 256, 2), Color(0.55, 0.7, 0.95))
	im.generate_mipmaps()
	page.albedo_texture = ImageTexture.create_from_image(im)
	page.uv1_triplanar = true
	page.uv1_scale = Vector3.ONE * 0.18
	var tranche := _mat(Color(0.93, 0.92, 0.88), 1.0)
	var rouge := _mat(Color(0.95, 0.25, 0.28), 1.0)
	var i := 0
	for x in range(-2, 3):
		for z in range(-2, 3):
			if absi(x) == 2 and absi(z) == 2:
				continue
			var p := Decoupe.froisser(Morceaux.rectangle(11.7, 11.7), i + 3, 0.12)
			var m := sol.ajouter("page", [[_colonne(p, 0.5), tranche], [ArenaReve._dalle(p), page]], p)
			m.pos = Vector3(x * 11.8, 0, z * 11.8)
			m.n.set_meta("base", m.pos)
			if x == -2:
				_pose(Reveil._boite(0.12, 0.02, 11.4), rouge, Vector3(-3.0, 0.04, 0), Vector3.ZERO, Vector3.ONE, m.n)
			i += 1
	# les dessins, debout tout autour, tels qu'on les faisait : la maison, le soleil, les nuages, papa, maman, le chien
	var coul := [Color(0.9, 0.2, 0.2), Color(0.15, 0.55, 0.25), Color(0.2, 0.35, 0.9), Color(1.0, 0.65, 0.1), Color(0.55, 0.25, 0.7), Color(0.4, 0.25, 0.15)]
	for k in 15:
		var a := k * TAU / 15.0 + _h.randf_range(-0.08, 0.08)
		var r := _h.randf_range(52, 84)
		var n := Node3D.new()
		add_child(n)
		n.position = Vector3(sin(a) * r, -5.0, cos(a) * r)
		n.rotation = Vector3(0, a + PI, _h.randf_range(-0.06, 0.06))
		match k % 5:
			0: _maison_dessinee(n, coul[k % 6], 22.0)
			1: _arbre_dessine(n, 24.0)
			2: _bonhomme(n, coul[(k + 2) % 6], 20.0)
			3: _bonhomme(n, coul[(k + 1) % 6], 15.0)
			4: _chien_dessine(n, 12.0)
	var so := Node3D.new()
	add_child(so)
	so.position = Vector3(-62, 66, -105)
	so.rotation.y = 0.5
	_soleil_dessine(so, 15.0)
	for k in 9:
		var a := k * TAU / 9.0
		var n := Node3D.new()
		add_child(n)
		n.position = Vector3(sin(a) * 110.0, _h.randf_range(38, 62), cos(a) * 110.0)
		n.rotation.y = a + PI
		_nuage_dessine(n, 13.0)
		_flotte.append([n, 0.0, 2.0, k, n.position.y])
	for k in 8:                               # des crayons de couleur, plantés là
		var a := k * TAU / 8.0 + 0.2
		var c := crayon(coul[k % 6])
		add_child(c)
		c.position = Vector3(sin(a) * 40.0, -8.0, cos(a) * 40.0)
		c.rotation = Vector3(_h.randf_range(-0.3, 0.3), 0, _h.randf_range(-0.3, 0.3))
		c.scale = Vector3.ONE * _h.randf_range(1.0, 1.7)


## Un crayon de couleur de treize mètres, la pointe en bas
static func crayon(c: Color) -> Node3D:
	var n := Node3D.new()
	for x in [[0.12, 0.55, 0.9, 0.45, c], [0.55, 1.1, 1.6, 1.7, Color(0.93, 0.76, 0.52)], [1.1, 1.1, 10.0, 7.5, c], [1.1, 1.1, 0.7, 12.85, Color(0.8, 0.8, 0.84)]]:
		var mi := MeshInstance3D.new()
		mi.mesh = Reveil._tube(x[0], x[2], x[1], 6)
		mi.material_override = _mat(x[4], 0.7)
		mi.position.y = x[3]
		n.add_child(mi)
	return n


## Un trait de feutre : une bande plate qui suit les points, un peu de travers
func _trait(n: Node3D, pts: Array, c: Color, l := 0.5) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var d := (b - a).normalized()
		var o := d.orthogonal() * l * 0.5
		a -= d * l * 0.3
		b += d * l * 0.3
		for q in [a + o, b + o, b - o, a + o, b - o, a - o]:
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3(q.x, q.y, 0.05 * (i % 3)))
	var m := _mat(c, 1.0)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_pose(st.commit(), m, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, n)


func _tremble(a: float) -> Vector2:
	return Vector2(_h.randf_range(-a, a), _h.randf_range(-a, a))


func _rond(c: Vector2, r: float, tours := 1.0) -> Array:
	var l: Array = []
	for i in int(22 * tours) + 1:
		l.append(c + Vector2.from_angle(i * TAU / 21.0) * r * (1.0 - 0.0 * i) + _tremble(r * 0.05))
	return l


func _gribouille(x0: float, x1: float, y0: float, y1: float, n: int) -> Array:
	var l: Array = []
	for i in n:
		l.append(Vector2(lerpf(x0, x1, float(i % 2)), lerpf(y0, y1, i / float(n - 1))) + _tremble(0.25))
	return l


func _maison_dessinee(n: Node3D, c: Color, h: float) -> void:
	var l := h * 0.42
	_trait(n, _gribouille(-l * 0.9, l * 0.9, h * 0.05, h * 0.52, 17), c.lightened(0.45), 0.9)
	_trait(n, [Vector2(-l, 0), Vector2(-l, h * 0.55), Vector2(l, h * 0.56), Vector2(l * 1.02, 0), Vector2(-l, 0.2)], c, 0.6)
	_trait(n, [Vector2(-l * 1.15, h * 0.54), Vector2(0.3, h), Vector2(l * 1.16, h * 0.55)], Color(0.4, 0.25, 0.15), 0.8)
	_trait(n, [Vector2(-1.6, 0), Vector2(-1.6, h * 0.25), Vector2(1.4, h * 0.26), Vector2(1.5, 0)], Color(0.4, 0.25, 0.15), 0.5)
	for s in [-1.0, 1.0]:
		var o := Vector2(l * 0.58 * s, h * 0.36)
		_trait(n, [o + Vector2(-1.7, -1.7), o + Vector2(1.7, -1.6), o + Vector2(1.6, 1.7), o + Vector2(-1.7, 1.6), o + Vector2(-1.7, -1.7)], Color(0.2, 0.35, 0.9), 0.4)
		_trait(n, [o + Vector2(0, -1.7), o + Vector2(0, 1.7)], Color(0.2, 0.35, 0.9), 0.3)
	var f: Array = []
	for i in 26:                               # la fumée fait un ressort
		f.append(Vector2(l * 0.6 + sin(i * 0.9) * 1.3 + i * 0.12, h * 0.85 + i * 0.42))
	_trait(n, f, Color(0.45, 0.45, 0.5), 0.35)


func _arbre_dessine(n: Node3D, h: float) -> void:
	_trait(n, _gribouille(-1.1, 1.1, 0, h * 0.45, 13), Color(0.45, 0.28, 0.15), 0.8)
	var l: Array = []
	for i in 90:
		var a := i * 0.62
		l.append(Vector2(0, h * 0.68) + Vector2.from_angle(a) * h * 0.3 * sqrt(i / 90.0) + _tremble(0.4))
	_trait(n, l, Color(0.2, 0.62, 0.25), 0.8)
	for i in 6:
		_trait(n, _rond(Vector2(_h.randf_range(-4, 4), h * _h.randf_range(0.55, 0.85)), 0.6), Color(0.9, 0.15, 0.15), 0.6)


func _bonhomme(n: Node3D, c: Color, h: float) -> void:
	_trait(n, _rond(Vector2(0, h * 0.8), h * 0.17), Color(0.15, 0.15, 0.2), 0.45)
	for s in [-1.0, 1.0]:
		_trait(n, _rond(Vector2(h * 0.06 * s, h * 0.83), 0.35), Color(0.1, 0.1, 0.15), 0.5)
		_trait(n, [Vector2(0, h * 0.27), Vector2(h * 0.16 * s, 0), Vector2(h * 0.24 * s, 0.1)], c, 0.5)
		var m := Vector2(h * 0.34 * s, h * 0.62)
		_trait(n, [Vector2(0, h * 0.5), m], c, 0.5)
		for k in 4:
			_trait(n, [m, m + Vector2.from_angle(PI * 0.5 - s * (0.2 + 0.4 * k)) * 1.4], c, 0.25)
	_trait(n, [Vector2(-h * 0.08, h * 0.76), Vector2(-h * 0.03, h * 0.725), Vector2(h * 0.04, h * 0.725), Vector2(h * 0.09, h * 0.77)], Color(0.9, 0.2, 0.2), 0.4)
	_trait(n, _gribouille(-h * 0.1, h * 0.1, h * 0.26, h * 0.6, 13), c, 0.7)
	for k in 7:
		_trait(n, [Vector2(0, h * 0.8) + Vector2.from_angle(0.5 + k * 0.36) * h * 0.17, Vector2(0, h * 0.8) + Vector2.from_angle(0.5 + k * 0.36) * h * 0.24], Color(0.4, 0.25, 0.15), 0.3)


func _chien_dessine(n: Node3D, h: float) -> void:
	var c := Color(0.5, 0.3, 0.15)
	_trait(n, _rond(Vector2(0, h * 0.5), h * 0.3), c, 0.5)
	_trait(n, _gribouille(-h * 0.24, h * 0.24, h * 0.3, h * 0.7, 11), c.lightened(0.3), 0.7)
	_trait(n, _rond(Vector2(h * 0.45, h * 0.8), h * 0.18), c, 0.5)
	_trait(n, _rond(Vector2(h * 0.5, h * 0.84), 0.25), Color(0.1, 0.1, 0.1), 0.4)
	for x in [-0.25, -0.12, 0.12, 0.25]:
		_trait(n, [Vector2(h * x, h * 0.25), Vector2(h * x, 0)], c, 0.5)
	_trait(n, [Vector2(-h * 0.28, h * 0.6), Vector2(-h * 0.5, h * 0.85), Vector2(-h * 0.45, h * 1.0)], c, 0.5)
	_trait(n, [Vector2(h * 0.4, h * 0.95), Vector2(h * 0.3, h * 1.2), Vector2(h * 0.5, h * 0.98)], c, 0.4)


func _soleil_dessine(n: Node3D, r: float) -> void:
	var c := Color(1.0, 0.75, 0.05)
	var l: Array = []
	for i in 120:
		l.append(Vector2.from_angle(i * 0.5) * r * sqrt(i / 120.0) + _tremble(0.3))
	_trait(n, l, Color(1.0, 0.88, 0.3), 1.3)
	_trait(n, _rond(Vector2.ZERO, r), c, 0.9)
	for k in 14:
		_trait(n, [Vector2.from_angle(k * TAU / 14.0) * r * 1.2, Vector2.from_angle(k * TAU / 14.0 + 0.05) * r * _h.randf_range(1.5, 1.8)], c, 0.9)
	for s in [-1.0, 1.0]:                      # il dort
		_trait(n, [Vector2(r * 0.5 * s, r * 0.15), Vector2(r * 0.35 * s, 0.2), Vector2(r * 0.18 * s, r * 0.13)], Color(0.2, 0.15, 0.1), 0.7)
	_trait(n, [Vector2(-r * 0.3, -r * 0.3), Vector2(0, -r * 0.45), Vector2(r * 0.3, -r * 0.3)], Color(0.2, 0.15, 0.1), 0.7)


func _nuage_dessine(n: Node3D, l: float) -> void:
	var p: Array = []
	for i in 40:
		var a := i * TAU / 39.0
		p.append(Vector2(cos(a) * l, sin(a) * l * 0.4) * (1.0 + 0.16 * absf(sin(a * 3.5))) + _tremble(0.2))
	_trait(n, p, Color(0.35, 0.5, 0.85), 0.6)
	_trait(n, _gribouille(-l * 0.7, l * 0.7, -l * 0.25, l * 0.25, 9), Color(0.65, 0.8, 1.0), 0.8)


# ---------------------------------------------------------------- 5. niveau 99

func _pixels() -> void:
	style = 5
	_ambiance(Color(0.85, 0.88, 1.0), 0.95, Color(0.4, 0.65, 1.0), 0.0004, 1.0)
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.32, 0.6, 1.0)
	env.ssao_enabled = false
	lum = [Vector3(-0.9, 0.6, 0), Color(1.0, 0.97, 0.88), 1.7]
	var herbe := _mat(Color.WHITE, 1.0)
	herbe.albedo_texture = _carreaux([Color(0.36, 0.78, 0.25), Color(0.29, 0.68, 0.2), Color(0.45, 0.86, 0.32)], 5)
	var terre := _mat(Color.WHITE, 1.0)
	terre.albedo_texture = _carreaux([Color(0.62, 0.38, 0.2), Color(0.52, 0.3, 0.16), Color(0.7, 0.46, 0.26)], 6)
	for m in [herbe, terre]:
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.uv1_triplanar = true
		m.uv1_world_triplanar = false
		m.uv1_scale = Vector3.ONE * 0.25
	var i := 0
	for x in range(-3, 4):
		for z in range(-3, 4):
			if absi(x) + absi(z) > 5:
				continue
			var p := Morceaux.rectangle(8.0, 8.0)
			var m := sol.ajouter("bloc", [[_colonne(p, 8.0), terre], [_colonne(Morceaux.rectangle(8.02, 8.02), 0.9), herbe, Transform3D(Basis.IDENTITY, Vector3(0, 0.01, 0))]], p)
			m.pos = Vector3(x * 8.0, 0, z * 8.0)
			m.n.set_meta("base", m.pos)
			i += 1
	# collines, arbres et nuages en cubes
	var cubes := {"vert": [], "vert_f": [], "tronc": [], "blanc": [], "roc": []}
	for k in 26:
		var a := _h.randf() * TAU
		var r := _h.randf_range(75, 170)
		var c := Vector3(roundf(sin(a) * r / 8.0) * 8.0, -20.0, roundf(cos(a) * r / 8.0) * 8.0)
		var n := _h.randi_range(2, 5)
		for q in n:
			var l := (n - q) * 16.0
			cubes["vert" if q % 2 else "vert_f"].append(Transform3D(Basis.IDENTITY.scaled(Vector3(l, 9.0, l)), c + Vector3(0, q * 9.0, 0)))
	for k in 26:
		var a := _h.randf() * TAU
		var r := _h.randf_range(42, 66)
		var c := Vector3(roundf(sin(a) * r / 4.0) * 4.0, -7.0, roundf(cos(a) * r / 4.0) * 4.0)
		cubes.roc.append(Transform3D(Basis.IDENTITY.scaled(Vector3(12, 4, 12)), c - Vector3(0, 2, 0)))
		cubes.tronc.append(Transform3D(Basis.IDENTITY.scaled(Vector3(2, 8, 2)), c + Vector3(0, 4, 0)))
		for q in [[10, 4, 9.0], [7, 4, 12.5], [4, 3, 15.5]]:
			cubes["vert_f" if k % 2 else "vert"].append(Transform3D(Basis.IDENTITY.scaled(Vector3(q[0], q[1], q[0])), c + Vector3(0, q[2], 0)))
	for k in 16:
		var a := _h.randf() * TAU
		var r := _h.randf_range(70, 180)
		var c := Vector3(sin(a) * r, _h.randf_range(34, 70), cos(a) * r)
		for q in 4:
			cubes.blanc.append(Transform3D(Basis(Vector3.UP, roundf(a / (PI * 0.5)) * PI * 0.5).scaled_local(Vector3(_h.randf_range(9, 18), 5, 7)), c + Vector3(_h.randf_range(-9, 9), _h.randi_range(0, 1) * 4.0, _h.randf_range(-5, 5))))
	for x in [["vert", Color(0.35, 0.75, 0.28)], ["vert_f", Color(0.18, 0.55, 0.24)], ["tronc", Color(0.45, 0.28, 0.16)], ["blanc", Color(1, 1, 1)], ["roc", Color(0.55, 0.36, 0.2)]]:
		_foule(Reveil._boite(1, 1, 1), _mat(x[1], 1.0, 0.25 if x[0] == "blanc" else 0.0), cubes[x[0]])
	_pose(Reveil._boite(24, 24, 1), _mat(Color(1.0, 0.92, 0.35), 1.0, 1.6), Vector3(70, 78, -170), Vector3(0, -0.35, 0))


func _carreaux(c: Array, graine: int) -> ImageTexture:
	var h := RandomNumberGenerator.new()
	h.seed = graine
	var im := Image.create(16, 16, false, Image.FORMAT_RGB8)
	for x in 16:
		for y in 16:
			var q := h.randf()
			im.set_pixel(x, y, c[0] if q < 0.6 else (c[1] if q < 0.85 else c[2]))
	return ImageTexture.create_from_image(im)


# ---------------------------------------------------------------- 6. rien

func _blanc() -> void:
	style = 6
	rayon = 31.0
	_ambiance(Color(1, 1, 1), 1.0, Color(1, 1, 1), 0.0, 1.0)
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(1, 1, 1)
	env.ssao_enabled = false
	env.glow_enabled = false
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	lum = [Vector3(-1.0, 0.4, 0), Color(1, 1, 1), 0.5]
	var bl := _mat(Color(1, 1, 1), 1.0)
	bl.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bl.albedo_color = Color(0.97, 0.97, 0.97)
	for i in 7:
		var p := Morceaux.part(0.0, 12.0, 0.0, TAU) if i == 0 else Morceaux.part(12.0, 33.0, (i - 1.5) * TAU / 6.0, (i - 0.5) * TAU / 6.0, 0.0)
		_morceau("rien", p[0], p[1], bl, bl, 3.0, i)
	# un trait au bord du monde, et ton lit, au bout
	var noir := _mat(Color(0.02, 0.02, 0.03), 1.0)
	noir.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_pose(Reveil._tore(32.0, 32.18), noir, Vector3(0, 0.05, 0))
	var lit := Node3D.new()
	add_child(lit)
	lit.position = Vector3(0, 0, -46)
	for x in [[Vector3(3.4, 0.7, 5.6), Vector3(0, 0.8, 0)], [Vector3(3.6, 2.8, 0.25), Vector3(0, 1.6, -2.8)], [Vector3(3.6, 1.4, 0.25), Vector3(0, 1.0, 2.8)], [Vector3(1.8, 0.4, 1.0), Vector3(0, 1.35, -2.0)]]:
		_aretes(lit, x[0], x[1], noir)
	lit.scale = Vector3.ONE * 1.6


func _aretes(n: Node3D, t: Vector3, c: Vector3, m: Material) -> void:
	for axe in 3:
		for a in [-0.5, 0.5]:
			for b in [-0.5, 0.5]:
				var p := Vector3.ZERO
				var s := Vector3.ONE * 0.07
				p[(axe + 1) % 3] = a * t[(axe + 1) % 3]
				p[(axe + 2) % 3] = b * t[(axe + 2) % 3]
				s[axe] = t[axe]
				_pose(Reveil._boite(s.x, s.y, s.z), m, c + p, Vector3.ZERO, Vector3.ONE, n)
