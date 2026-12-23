class_name Reveil
extends Node3D
## LE RÉVEIL : la machine qui a supprimé le sommeil. Un cadran de cent mètres, des engrenages, deux timbales, un œil rouge.
## Bâti par code avec les métaux de la ville. Pour l'instant il ne se voit que dans l'introduction.

const R := 46.0

var heure := -0.12                       # position de la grande aiguille (tours, 0 = minuit)
var vie := 1.0                           # 1 : il tourne et il brille ; 0 : éteint
var marteau := 0.0                       # 1 : la sonnerie bat
var _t := 0.0
var _roues: Array = []                   # [nœud, vitesse]
var _grande: Node3D
var _petite: Node3D
var _batteur: Node3D
var _timbales: Array[Node3D] = []
var _lueurs: Array = []                  # [matière, force]
var _oeil: OmniLight3D
var _froids: Array[SpotLight3D] = []


func _piece(m: Mesh, mat: Material, t: Transform3D, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.transform = t
	(parent if parent else self).add_child(mi)
	return mi


func _lueur(c: Color, f: float) -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.albedo_color = c.darkened(0.7)
	s.emission_enabled = true
	s.emission = c
	s.emission_energy_multiplier = f
	_lueurs.append([s, f])
	return s


static func _boite(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


static func _tube(r: float, h: float, r2 := -1.0, n := 48) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = r if r2 < 0.0 else r2
	c.height = h
	c.radial_segments = n
	return c


static func _tore(a: float, b: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = a
	t.outer_radius = b
	t.rings = 96
	t.ring_segments = 14
	return t


## Une roue dentée debout, face à +Z
func _roue(p: Vector3, r: float, vit: float, mat: Material) -> Node3D:
	var n := Node3D.new()
	n.position = p
	add_child(n)
	var debout := Basis(Vector3.RIGHT, PI / 2)
	_piece(_tore(r * 0.80, r * 0.98), mat, Transform3D(debout.scaled(Vector3(1, 1, 1)), Vector3.ZERO), n)
	_piece(_tube(r * 0.2, r * 0.3), mat, Transform3D(debout, Vector3.ZERO), n)
	for i in 6:
		var a := i * TAU / 6.0
		_piece(_boite(r * 0.8, r * 0.1, r * 0.1), mat, Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a), sin(a), 0) * r * 0.5), n)
	var dents := int(r * 3.2) + 8
	for i in dents:
		var a := i * TAU / dents
		_piece(_boite(r * 0.14, TAU * r / dents * 0.5, r * 0.16), mat, Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a), sin(a), 0) * r * 1.02), n)
	_roues.append([n, vit])
	return n


func _ready() -> void:
	var fonte := Matieres.mat("fonte")
	var laiton := Matieres.mat("laiton")
	var noir := Matieres.mat("blindage_n")
	var rouille := Matieres.mat("rouille")
	var debout := Basis(Vector3.RIGHT, PI / 2)
	# le corps, le cadran en creux, deux lunettes
	_piece(_tube(R * 1.05, 16.0, -1.0, 96), noir, Transform3D(debout, Vector3(0, 0, -9)))
	_piece(_tore(R * 0.96, R * 1.12), laiton, Transform3D(debout, Vector3.ZERO))
	_piece(_tore(R * 1.12, R * 1.2), rouille, Transform3D(debout, Vector3(0, 0, -5)))
	_piece(_tore(R * 0.52, R * 0.55), laiton, Transform3D(debout, Vector3(0, 0, -0.6)))
	var fond := StandardMaterial3D.new()
	fond.albedo_color = Color(0.03, 0.025, 0.04)
	fond.metallic = 0.6
	fond.roughness = 0.35
	_piece(_tube(R * 0.98, 0.5, -1.0, 96), fond, Transform3D(debout, Vector3(0, 0, -0.9)))
	var blanc := _lueur(Color(1.0, 0.86, 0.68), 1.9)
	var rouge := _lueur(Color(1.0, 0.05, 0.02), 4.5)
	for i in 60:
		var a := i * TAU / 60.0
		var g := i % 5 == 0
		_piece(_boite(1.5 if g else 0.5, 6.5 if g else 2.2, 0.6), blanc, Transform3D(Basis(Vector3.BACK, -a), Vector3(sin(a), cos(a), 0) * R * (0.86 if g else 0.9)))
	# derrière le cadran ajouré : les engrenages, et ceux qui débordent
	for d in [[Vector3(-17, 14, 0.4), 11.0, 0.35], [Vector3(6, 21, 0.4), 8.0, -0.5], [Vector3(19, -8, 0.4), 13.0, -0.3], [Vector3(-13, -19, 0.4), 10.0, 0.42]]:
		_roue(d[0], d[1], d[2], laiton)
	for d in [[Vector3(-R * 1.18, -10, -6), 17.0, -0.24], [Vector3(R * 1.2, 4, -7), 15.0, 0.27], [Vector3(R * 1.02, -31, -5), 12.0, -0.33], [Vector3(-R * 1.0, -37, -8), 14.0, 0.29], [Vector3(-R * 0.98, 25, -9), 10.0, 0.4]]:
		_roue(d[0], d[1], d[2], fonte)
	# aiguilles et œil
	_petite = Node3D.new()
	_petite.position.z = 2.6
	add_child(_petite)
	_piece(_boite(3.4, 25, 0.9), blanc, Transform3D(Basis.IDENTITY, Vector3(0, 10.5, 0)), _petite)
	_grande = Node3D.new()
	_grande.position.z = 4.0
	add_child(_grande)
	_piece(_boite(2.2, 41, 0.9), blanc, Transform3D(Basis.IDENTITY, Vector3(0, 16.5, 0)), _grande)
	_piece(_tube(6.4, 3.0), laiton, Transform3D(debout, Vector3(0, 0, 4.6)))
	var boule := SphereMesh.new()
	boule.radius = 4.6
	boule.height = 9.2
	_piece(boule, rouge, Transform3D(Basis.IDENTITY.scaled(Vector3(1, 1, 0.6)), Vector3(0, 0, 5.6)))
	var pup := SphereMesh.new()
	pup.radius = 1.7
	pup.height = 3.4
	_piece(pup, fond, Transform3D(Basis.IDENTITY.scaled(Vector3(0.6, 1.6, 0.6)), Vector3(0, 0, 7.9)))
	# timbales et marteau
	for c in [-1.0, 1.0]:
		var n := Node3D.new()
		n.position = Vector3(c * 25, R * 1.16, -8)
		n.rotation.z = -c * 0.45
		add_child(n)
		var d := SphereMesh.new()
		d.radius = 15.0
		d.height = 15.0
		d.is_hemisphere = true
		_piece(d, laiton, Transform3D.IDENTITY, n)
		_piece(_tube(1.6, 14.0, -1.0, 12), fonte, Transform3D(Basis.IDENTITY, Vector3(0, -5, 0)), n)
		_timbales.append(n)
	_batteur = Node3D.new()
	_batteur.position = Vector3(0, R * 1.05, -8)
	add_child(_batteur)
	_piece(_tube(1.2, 26.0, -1.0, 12), fonte, Transform3D(Basis.IDENTITY, Vector3(0, 13, 0)), _batteur)
	_piece(_tube(3.6, 9.0, -1.0, 24), fonte, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, 26, 0)), _batteur)
	# les jambes : un chevalement d'usine
	for x in [-34.0, -12.0, 12.0, 34.0]:
		_piece(_boite(4.5, 130, 4.5), noir, Transform3D(Basis(Vector3.BACK, x * 0.003), Vector3(x * 1.15, -R - 40, -9)))
	for i in 9:
		_piece(_boite(84, 1.6, 1.6), rouille, Transform3D(Basis(Vector3.BACK, 0.24 if i % 2 else -0.24), Vector3(0, -R - 8 - i * 11, -7)))
	# deux projecteurs froids : le métal se lit, l'œil garde le rouge
	for x in [-1.0, 1.0]:
		var p := SpotLight3D.new()
		p.light_color = Color(0.5, 0.62, 1.0)
		p.light_energy = 26.0
		p.spot_range = 190.0
		p.spot_angle = 34.0
		add_child(p)
		p.look_at_from_position(Vector3(x * 78, -50 + 60 * x, 74), Vector3(0, 4, 0))
		_froids.append(p)
	_oeil = OmniLight3D.new()
	_oeil.light_color = Color(1.0, 0.16, 0.08)
	_oeil.omni_range = 130.0
	_oeil.light_energy = 15.0
	_oeil.position = Vector3(0, 0, 24)
	add_child(_oeil)


func _process(dt: float) -> void:
	_t += dt
	for r in _roues:
		(r[0] as Node3D).rotation.z += float(r[1]) * dt * vie
	# les aiguilles avancent par à-coups, comme une vraie trotteuse
	_grande.rotation.z = -heure * TAU
	_petite.rotation.z = -heure * TAU / 12.0
	_batteur.rotation.z = sin(_t * 60.0) * 0.32 * marteau
	for i in 2:
		_timbales[i].position.x = (i * 2 - 1) * 25.0 + sin(_t * 75.0 + i) * 0.5 * marteau
	for l in _lueurs:
		(l[0] as StandardMaterial3D).emission_energy_multiplier = float(l[1]) * vie
	for p in _froids:
		p.light_energy = 26.0 * vie
	_oeil.light_energy = (15.0 + 4.0 * sin(_t * 3.0)) * vie
