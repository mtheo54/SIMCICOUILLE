class_name BossGobelin
extends Boss
## GROSH, le roi qui voulait des amis. Cinq formes (Formes), chacune garde les gestes de la précédente :
## 1 le roi des gobelins (modèle et gestes de Boss) ; 2 il s'est cuirassé avec ce qu'il a volé ; 3 sa bande est revenue sur ses épaules ;
## 4 son or a fondu sur lui, il tient deux massues ; 5 LE TAS : tout le butin se lève, et c'est un tout petit gobelin à la couronne de
## carton qui le conduit.
## pillage : le butin tombe en spirale autour de lui ; cavalcade : la bande traverse l'arène, un couloir sur deux, puis les autres ;
## croix : des coups en croix, qui tournent d'un huitième de tour à chaque fois ; partage : l'arène en cible, une part sur deux tombe,
## puis l'autre.
## Ce qu'on ajoute au corps est soudé par pièce et par matière : peu de choses à dessiner.

static var _matieres := {}
static var _triangles := {}
var _soudures := {}                           # [pièce, matière] -> SurfaceTool
var _petit: Node3D                       # celui qui conduit le Tas
var _pas_grele := 0.0


# ================================================================ le corps

static func matiere(nom: String) -> StandardMaterial3D:
	if not _matieres.has(nom):
		var c: Color = {"fer": Color(0.52, 0.56, 0.62), "bois": Color(0.46, 0.28, 0.14), "bois2": Color(0.62, 0.42, 0.22), "or": Color(1.0, 0.72, 0.2), "rouge": Color(0.78, 0.14, 0.16),
			"bleu": Color(0.2, 0.36, 0.72), "os": Color(0.9, 0.85, 0.7), "sac": Color(0.6, 0.48, 0.3), "carton": Color(0.8, 0.6, 0.36), "ombre": Color(0.12, 0.07, 0.1), "terre": Color(0.3, 0.2, 0.15),
			"vert": Color(0.28, 0.6, 0.36), "fonte": Color(1.0, 0.55, 0.1), "oeil": Color(1.0, 0.9, 0.45)}[nom]
		var m := StandardMaterial3D.new()
		m.resource_name = "grosh_" + nom
		m.albedo_color = c
		if nom in ["fonte", "oeil"]:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = 2.4
		_matieres[nom] = m
	return _matieres[nom]


## Les formes de base, dont on ne garde que les triangles
static func _forme_de(genre: String) -> PackedVector3Array:
	if not _triangles.has(genre):
		var m: PrimitiveMesh
		match genre:
			"boite":
				m = BoxMesh.new()
				m.size = Vector3.ONE
			"disque", "pic":
				m = CylinderMesh.new()
				m.top_radius = 1.0 if genre == "disque" else 0.0
				m.bottom_radius = 1.0
				m.height = 1.0
				m.radial_segments = 9 if genre == "disque" else 5
				m.rings = 0
				m.cap_top = genre == "disque"
			_:
				m = SphereMesh.new()
				m.radius = 1.0
				m.height = 2.0
				m.radial_segments = 8
				m.rings = 4
		_triangles[genre] = m.get_faces()
	return _triangles[genre]


## Une forme de base, posée sur une pièce : place, taille, rotation, dans le repère x (celui d'un objet entier)
func _mettre(n: Node3D, genre: String, mat: String, p: Vector3, t: Vector3, rot := Vector3.ZERO, x := Transform3D.IDENTITY) -> void:
	var cle := [n, mat]
	if not _soudures.has(cle):
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		s.set_smooth_group(-1)
		_soudures[cle] = s
	var st: SurfaceTool = _soudures[cle]
	var tr := x * Transform3D(Basis.from_euler(rot) * Basis.from_scale(t), p)
	for v in _forme_de(genre):
		st.add_vertex(tr * v)


## Tout ce qui a été posé devient un maillage par pièce et par matière, habillé comme le reste
func _souder() -> void:
	for cle in _soudures:
		var st: SurfaceTool = _soudures[cle]
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.mesh.surface_set_material(0, matiere(cle[1]))
		var seul := Node3D.new()
		(cle[0] as Node3D).add_child(seul)
		seul.add_child(mi)
		Toon.appliquer(seul, 0.012, false, true, 0.075 / (_g * 0.6))
		pantin._mats_flash.append(mi)
	_soudures.clear()


## Un objet volé, debout sur y, tourné vers +z. Taille : un mètre environ
func _objet(n: Node3D, quoi: String, x: Transform3D) -> void:
	match quoi:
		"bouclier":
			_mettre(n, "disque", "bois", Vector3.ZERO, Vector3(0.5, 0.1, 0.5), Vector3(PI * 0.5, 0, 0), x)
			_mettre(n, "disque", "rouge", Vector3(0, 0, 0.04), Vector3(0.42, 0.1, 0.42), Vector3(PI * 0.5, 0, 0), x)
			_mettre(n, "boule", "fer", Vector3(0, 0, 0.1), Vector3(0.15, 0.15, 0.1), Vector3.ZERO, x)
		"coffre":
			_mettre(n, "boite", "bois", Vector3(0, 0, 0), Vector3(0.95, 0.5, 0.6), Vector3.ZERO, x)
			_mettre(n, "boite", "bois2", Vector3(0, 0.34, 0), Vector3(1.0, 0.2, 0.65), Vector3.ZERO, x)
			_mettre(n, "boite", "or", Vector3(0, 0.1, 0.31), Vector3(0.18, 0.24, 0.1), Vector3.ZERO, x)
			for c: float in [-0.36, 0.36]:
				_mettre(n, "boite", "or", Vector3(c, 0.09, 0), Vector3(0.1, 0.74, 0.7), Vector3.ZERO, x)
		"porte":
			_mettre(n, "boite", "bois2", Vector3.ZERO, Vector3(0.8, 1.4, 0.12), Vector3.ZERO, x)
			for c: float in [-0.45, 0.45]:
				_mettre(n, "boite", "fer", Vector3(0, c, 0.03), Vector3(0.84, 0.12, 0.14), Vector3.ZERO, x)
			_mettre(n, "boule", "or", Vector3(0.28, 0, 0.1), Vector3.ONE * 0.07, Vector3.ZERO, x)
		"epee":
			_mettre(n, "boite", "fer", Vector3(0, 0.55, 0), Vector3(0.16, 1.1, 0.05), Vector3.ZERO, x)
			_mettre(n, "boite", "or", Vector3.ZERO, Vector3(0.5, 0.1, 0.12), Vector3.ZERO, x)
			_mettre(n, "boite", "bois", Vector3(0, -0.2, 0), Vector3(0.1, 0.34, 0.1), Vector3.ZERO, x)
		"roue":
			_mettre(n, "disque", "bois", Vector3.ZERO, Vector3(0.6, 0.14, 0.6), Vector3(PI * 0.5, 0, 0), x)
			_mettre(n, "disque", "ombre", Vector3(0, 0, 0.02), Vector3(0.45, 0.14, 0.45), Vector3(PI * 0.5, 0, 0), x)
			for k in 3:
				_mettre(n, "boite", "bois2", Vector3(0, 0, 0.05), Vector3(0.1, 1.05, 0.12), Vector3(0, 0, k * PI / 3.0), x)
		"tonneau":
			_mettre(n, "disque", "bois2", Vector3.ZERO, Vector3(0.36, 0.9, 0.36), Vector3.ZERO, x)
			for c: float in [-0.28, 0.28]:
				_mettre(n, "disque", "fer", Vector3(0, c, 0), Vector3(0.39, 0.1, 0.39), Vector3.ZERO, x)
		"piece":
			_mettre(n, "disque", "or", Vector3.ZERO, Vector3(0.4, 0.1, 0.4), Vector3(PI * 0.5, 0, 0), x)
		"livre":
			_mettre(n, "boite", "bleu", Vector3.ZERO, Vector3(0.6, 0.8, 0.22), Vector3.ZERO, x)
			_mettre(n, "boite", "os", Vector3(0.05, 0, 0), Vector3(0.58, 0.72, 0.16), Vector3.ZERO, x)
		"cube":                                # un cube de bois peint, comme dans un coffre à jouets
			_mettre(n, "boite", "vert", Vector3.ZERO, Vector3.ONE * 0.6, Vector3.ZERO, x)
			_mettre(n, "boite", "os", Vector3.ZERO, Vector3(0.4, 0.4, 0.64), Vector3.ZERO, x)
		"horloge":
			_mettre(n, "disque", "bois", Vector3.ZERO, Vector3(0.5, 0.2, 0.5), Vector3(PI * 0.5, 0, 0), x)
			_mettre(n, "disque", "os", Vector3(0, 0, 0.03), Vector3(0.42, 0.2, 0.42), Vector3(PI * 0.5, 0, 0), x)
			_mettre(n, "boite", "ombre", Vector3(0, 0.13, 0.15), Vector3(0.05, 0.3, 0.05), Vector3.ZERO, x)
			_mettre(n, "boite", "ombre", Vector3(0.1, 0, 0.15), Vector3(0.24, 0.05, 0.05), Vector3.ZERO, x)


## Couvre une masse (centre, rayons) d'objets qui regardent dehors
func _couvrir(n: Node3D, centre: Vector3, r: Vector3, combien: int, ech: float, graine: int, choix: Array) -> void:
	_mettre(n, "boule", "terre", centre, r * 0.93)
	var h := RandomNumberGenerator.new()
	h.seed = graine
	for i in combien:
		var y := 1.0 - 2.0 * (i + 0.5) / combien          # répartis régulièrement sur la boule
		var a := i * 2.39996 + h.randf() * 0.5
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		var b := Basis.looking_at(-d, Vector3.UP if absf(y) < 0.95 else Vector3.RIGHT)
		b = b * Basis.from_euler(Vector3(h.randf_range(-0.35, 0.35), h.randf_range(-0.35, 0.35), h.randf() * TAU))
		_objet(n, choix[h.randi() % choix.size()], Transform3D(b.scaled(Vector3.ONE * ech * h.randf_range(0.8, 1.2)), centre + d * r))


## Un petit gobelin de la bande, assis là
func _copain(n: Node3D, p: Vector3, ech: float, cap: float) -> Node3D:
	var g: Node3D = (load("res://assets/arsenal/lowpoly/gobelin.glb") as PackedScene).instantiate()
	n.add_child(g)
	g.position = p
	g.rotation.y = cap
	g.scale = Vector3.ONE * ech
	Toon.appliquer(g, 0.012, false, true, 0.075 / (_g * 0.6))
	return g


func _fanion(n: Node3D, p: Vector3, haut: float, penche: float, mat: String) -> void:
	var x := Transform3D(Basis.from_euler(Vector3(-0.12, 0, penche)), p)
	_mettre(n, "boite", "bois", Vector3(0, haut * 0.5, 0), Vector3(0.09, haut, 0.09), Vector3.ZERO, x)
	_mettre(n, "boite", mat, Vector3(0.5, haut - 0.42, 0), Vector3(1.0, 0.75, 0.05), Vector3.ZERO, x)
	_mettre(n, "boule", "os", Vector3(0.45, haut - 0.4, 0.04), Vector3(0.17, 0.17, 0.05), Vector3.ZERO, x)
	_mettre(n, "pic", "fer", Vector3(0, haut + 0.14, 0), Vector3(0.12, 0.35, 0.12), Vector3.ZERO, x)


func _modeler() -> void:
	if forme < 5:
		super()
		_parer()
	else:
		_tasser()
	_souder()


## Ce que chaque forme ajoute à la précédente. Les articulations sont celles du modèle (tools/blender/make_boss.py).
func _parer() -> void:
	var p := pantin.pieces
	if forme >= 2:                           # une cuirasse de bric et de broc, un sac plein dans le dos, une massue ferrée
		_objet(p.corps, "porte", Transform3D(Basis.from_euler(Vector3(-0.35, 0.0, 0.12)).scaled(Vector3.ONE * 1.05), Vector3(0.05, 1.5, 1.12)))
		for c: float in [1.0, -1.0]:
			_objet(p.corps, "bouclier", Transform3D(Basis.from_euler(Vector3(0.1, 0.85 * c, 0)).scaled(Vector3.ONE * 1.35), Vector3(1.08 * c, 0.55, 0.98)))
			var bras: Node3D = p["bras_d" if c > 0.0 else "bras_g"]
			_mettre(bras, "boule", "fer", Vector3(0.18 * c, 0.1, 0), Vector3(0.7, 0.55, 0.7))
			for k in 3:
				_mettre(bras, "pic", "os", Vector3((0.02 + k * 0.28) * c, 0.72 - k * 0.12, 0), Vector3(0.14, 0.6, 0.14), Vector3(0, 0, -0.35 * k * c))
			_mettre(p["avant_d" if c > 0.0 else "avant_g"], "disque", "fer", Vector3(0.08 * c, -0.45, 0.12), Vector3(0.5, 0.4, 0.5), Vector3(0.28, 0, 0))
			_mettre(p["pied_d" if c > 0.0 else "pied_g"], "boite", "fer", Vector3(0, -0.45, 0.36), Vector3(0.7, 0.7, 0.2), Vector3(-0.15, 0, 0))
		_mettre(p.corps, "boule", "sac", Vector3(0, 1.75, -1.55), Vector3(1.05, 1.2, 0.85))
		for k in 5:
			_objet(p.corps, ["epee", "livre", "epee", "piece", "horloge"][k], Transform3D(Basis.from_euler(Vector3(-0.3, k * 0.7, (k - 2) * -0.3)), Vector3((k - 2) * 0.4, 2.8, -1.5)))
		for k in 9:                              # les pointes de la massue
			var a := k * TAU / 9.0
			_mettre(p.avant_d, "pic", "fer", Vector3(0.27 + cos(a) * 0.72, -0.68 + sin(a) * 0.76, 2.35), Vector3(0.14, 0.55, 0.14), Vector3(0, 0, a - PI * 0.5))
	if forme >= 3:                           # la bande : deux sur les épaules, un sur le sac, leurs fanions
		_copain(p.corps, Vector3(1.45, 2.55, -0.1), 1.25, 0.25)
		_copain(p.corps, Vector3(-1.45, 2.55, -0.1), 1.25, -0.25)
		_copain(p.corps, Vector3(0, 2.95, -1.45), 1.35, 0.0)
		_fanion(p.corps, Vector3(1.05, 2.0, -1.4), 3.6, -0.22, "rouge")
		_fanion(p.corps, Vector3(-1.05, 2.0, -1.4), 3.2, 0.26, "bleu")
		for k in 7:                              # une guirlande de trophées à la ceinture
			var a := (k - 3) * 0.42
			_objet(p.corps, ["piece", "livre", "bouclier", "piece", "cube", "horloge", "piece"][k], Transform3D(Basis.from_euler(Vector3(0, a, 0)).scaled(Vector3.ONE * 0.6), Vector3(sin(a) * 1.5, -0.3 - 0.12 * cos(a * 2.0), cos(a) * 1.4)))
	if forme >= 4:                           # l'or a fondu : il coule de la couronne, et il en a fait une deuxième massue
		for k in 10:
			var a := k * TAU / 10.0
			_mettre(p.tete, "pic", "or" if k % 2 else "fonte", Vector3(0.15 + cos(a) * 0.82, 1.65, 0.02 + sin(a) * 0.82), Vector3(0.2, 1.5 if k % 2 else 0.95, 0.2), Vector3(sin(a) * 0.3, 0, -cos(a) * 0.3))
		_mettre(p.tete, "disque", "or", Vector3(0.15, 1.1, 0.02), Vector3(0.95, 0.3, 0.95))
		for k in 13:                             # les coulées, sur la panse et le dos
			var a := (k - 6) * 0.46
			var y := 1.1 + 0.35 * cos(k * 2.3)
			_mettre(p.corps, "boule", "fonte", Vector3(sin(a) * 1.42, y, cos(a) * 1.3), Vector3(0.1, 0.55 + 0.2 * (k % 3), 0.1))
		for c: float in [1.0, -1.0]:
			_mettre(p["bras_d" if c > 0.0 else "bras_g"], "boule", "fonte", Vector3(0.35 * c, -0.45, 0.32), Vector3(0.1, 0.45, 0.1))
			_mettre(p["avant_d" if c > 0.0 else "avant_g"], "boule", "or", Vector3(0.22 * c, -1.18, 0.36), Vector3.ONE * 0.52)
			_mettre(p.corps, "pic", "or", Vector3(1.35 * c, 2.75, -0.55), Vector3(0.3, 1.7, 0.3), Vector3(-0.4, 0, -0.65 * c))
		var g: Node3D = p.avant_g
		_mettre(g, "disque", "bois", Vector3(-0.24, -0.95, 1.4), Vector3(0.16, 2.2, 0.16), Vector3(PI * 0.5 - 0.24, 0, 0))
		_mettre(g, "boite", "or", Vector3(-0.27, -0.68, 2.5), Vector3(1.0, 1.7, 1.0), Vector3(-0.24, 0, 0))
		for y: float in [-0.75, 0.75]:
			_mettre(g, "boite", "fonte", Vector3(-0.27, -0.68 + y, 2.5 - y * 0.24), Vector3(1.12, 0.16, 1.12), Vector3(-0.24, 0, 0))


## Le Tas : la même carrure, mais il n'y a personne dedans. Rien que des affaires.
func _tasser() -> void:
	pantin = Pantin.new()
	add_child(pantin)
	pantin.scale = Vector3.ONE * _g
	for x in [["corps", Vector3(0, 1.4, 0)], ["tete", Vector3(0, 3.75, 0.2)], ["bras_d", Vector3(1.2, 3.3, 0)], ["bras_g", Vector3(-1.2, 3.3, 0)], ["pied_d", Vector3(0.6, 1.2, 0)], ["pied_g", Vector3(-0.6, 1.2, 0)]]:
		var n := Node3D.new()
		n.position = x[1]
		pantin.ajouter(x[0], n)
	for c in ["d", "g"]:
		var n := Node3D.new()
		n.position = Vector3(0.5 if c == "d" else -0.5, -1.0, 0)
		pantin.ajouter("avant_" + c, n, pantin.pieces["bras_" + c])
	var p := pantin.pieces
	var tout := ["coffre", "bouclier", "piece", "livre", "roue", "tonneau", "cube", "horloge", "porte", "piece"]
	_couvrir(p.corps, Vector3(0, 0.55, 0), Vector3(1.5, 1.3, 1.25), 34, 0.72, 5, tout)
	_couvrir(p.corps, Vector3(0, 1.85, -0.05), Vector3(1.25, 0.8, 0.95), 20, 0.62, 6, tout)
	for k in 6:                                  # des épées plantées dans son dos, comme une crinière
		_objet(p.corps, "epee", Transform3D(Basis.from_euler(Vector3(-0.7, 0, (k - 2.5) * -0.32)).scaled(Vector3.ONE * 1.35), Vector3((k - 2.5) * 0.42, 2.1, -0.85)))
	_objet(p.corps, "horloge", Transform3D(Basis.from_scale(Vector3.ONE * 1.5), Vector3(0, 0.75, 1.32)))
	# la tête : un grand coffre ouvert, des dents de lattes, deux yeux au fond
	_mettre(p.tete, "boite", "bois", Vector3(0, 0.05, 0.25), Vector3(2.0, 0.55, 1.5))
	_mettre(p.tete, "boite", "ombre", Vector3(0, 0.55, 0.0), Vector3(1.8, 0.7, 1.0))
	var couvercle := Transform3D(Basis.from_euler(Vector3(-0.42, 0, 0)), Vector3(0, 0.95, -0.45))
	_mettre(p.tete, "boite", "bois2", Vector3(0, 0.28, 0.72), Vector3(2.1, 0.5, 1.6), Vector3.ZERO, couvercle)
	for c: float in [1.0, -1.0]:
		_mettre(p.tete, "boite", "or", Vector3(0.72 * c, 0.05, 0.27), Vector3(0.2, 0.62, 1.56))
		_mettre(p.tete, "boite", "or", Vector3(0.72 * c, 0.29, 0.74), Vector3(0.2, 0.58, 1.66), Vector3.ZERO, couvercle)
		_mettre(p.tete, "boule", "oeil", Vector3(0.42 * c, 0.68, 0.52), Vector3(0.17, 0.2, 0.1))
	for k in 6:
		_mettre(p.tete, "pic", "os", Vector3((k - 2.5) * 0.32, 0.46, 0.92), Vector3(0.12, 0.36, 0.12))
		_mettre(p.tete, "pic", "os", Vector3((k - 2.5) * 0.32, -0.1, 1.42), Vector3(0.12, 0.36, 0.12), Vector3(PI, 0, 0), couvercle)
	_mettre(p.tete, "boite", "rouge", Vector3(0.1, 0.36, 0.85), Vector3(0.55, 0.08, 1.0), Vector3(0.18, 0, 0))      # une langue : un tapis roulé
	for c: float in [1.0, -1.0]:
		var d := "d" if c > 0.0 else "g"
		_couvrir(p["bras_" + d], Vector3(0.25 * c, -0.35, 0), Vector3(0.5, 0.75, 0.5), 11, 0.5, 20 + int(c), tout)
		_couvrir(p["avant_" + d], Vector3(0.12 * c, -0.5, 0.15), Vector3(0.45, 0.62, 0.45), 9, 0.46, 30 + int(c), tout)
		_couvrir(p["pied_" + d], Vector3(0.05 * c, -0.55, 0.1), Vector3(0.55, 0.62, 0.62), 11, 0.5, 40 + int(c), tout)
		# un coffre dans une main, une charrette entière dans l'autre
		_objet(p["avant_" + d], "coffre", Transform3D(Basis.from_scale(Vector3.ONE * 1.25), Vector3(0.22 * c, -1.25, 0.4)))
	var m: Node3D = p.avant_d
	_mettre(m, "disque", "bois", Vector3(0.24, -0.98, 1.5), Vector3(0.15, 2.4, 0.15), Vector3(PI * 0.5 - 0.24, 0, 0))
	_mettre(m, "boite", "bois2", Vector3(0.27, -0.62, 2.6), Vector3(0.95, 1.4, 0.7), Vector3(-0.24, 0, 0))
	for c: float in [1.0, -1.0]:
		for y: float in [0.45, -0.45]:
			_objet(m, "roue", Transform3D(Basis.from_euler(Vector3(0, PI * 0.5 * c, 0)).scaled(Vector3.ONE * 0.8), Vector3(0.27 + 0.53 * c, -0.62 + y, 2.6 - y * 0.24)))
	# et tout en haut, le roi : une couronne en carton, trop grande
	_petit = _copain(p.tete, Vector3(0.1, 1.85, 0.1), 1.3, 0.0)
	var tete := _petit.find_child("tete", true, false) as Node3D
	if tete:
		_mettre(tete, "disque", "carton", Vector3(0.02, 0.36, 0), Vector3(0.21, 0.1, 0.21), Vector3(0, 0, -0.14))
		for k in 6:
			var a := k * TAU / 6.0
			_mettre(tete, "pic", "carton", Vector3(0.02 + cos(a) * 0.17, 0.47 - cos(a) * 0.024, sin(a) * 0.17), Vector3(0.075, 0.17, 0.075), Vector3(0, 0, -0.14))


func _physics_process(dt: float) -> void:
	super(dt)
	if mort or etat != "combat":
		return
	if _petit:                               # il trépigne quand le Tas frappe, il regarde ses pieds sinon
		_petit.position.y = 1.85 + absf(sin(_t * (9.0 if action != "" else 2.2))) * (0.22 if action != "" else 0.05)
		_petit.rotation.z = sin(_t * 3.0) * 0.1
	_pas_grele -= dt
	if forme >= 4 and _pas_grele <= 0.0:
		_pas_grele = 0.5
		Vfx.gerbe(get_parent(), pantin.pieces.tete.global_position + Vector3.UP * _g, "etincelles", 6, _g * 0.3, Color(1.0, 0.75, 0.25))


# ================================================================ les gestes

func _roi_gobelin(vers: Vector3, plat: float) -> Vector3:
	var teinte: Color = fiche.couleur
	match action:
		"massue":
			if forme >= 4 and _passe(0.78):
				# forme 4+ : deuxième massue rapide, décalée vers le joueur
				var cible_d := (joueur.global_position - global_position).slide(Vector3.UP).normalized()
				if cible_d == Vector3.ZERO:
					cible_d = _dir
				_zone(global_position + cible_d * minf(plat + 1.5, 4.6 * _g), 3.4, 0.72, 1.35, func(q: Vector3): _choc_sol(q, 3.2))
			return super(vers, plat)
		"pillage":
			# deux bras de spirale (trois en colère ou dès la forme 4) qui s'enroulent en s'éloignant
			var bras := 3 if (fureur or forme >= 4) else 2
			if _passe(0.35):
				_but = _dir
				Bruits.jouer(self, "rire", global_position, 0.6, 4.0)
			for k in 10:
				if _passe(0.45 + k * 0.12):
					for b in bras:
						var d := _but.rotated(Vector3.UP, b * TAU / bras + k * 0.4)
						var q0 := Danger.au_sol(global_position + d * (_rayon() + (1.6 + k * 2.0) * _z))
						_zone(q0, 1.7, 1.05, 1.05, func(q: Vector3): _choc_sol(q, 1.5))
						if k % 2 == 0:
							var p0 := milieu() + Vector3.UP * 0.5 * float(fiche.taille[1])
							var duree := 1.05 * _l / (1.15 if fureur else 1.0)
							Danger.tir(get_parent(), p0, Danger.cloche(p0, q0, duree), 0.0, null, Color(1.0, 0.8, 0.25), {"gravite": 18.0, "taille": 0.6, "vie": duree})
			return Vector3.ZERO
		"cavalcade":
			# la bande charge en rangs : un couloir sur deux, puis les autres (3 vagues en forme 5)
			var vagues := 3 if forme >= 5 else 2
			for v in vagues:
				if _passe(0.45 + v * 1.45):
					if v == 0:
						_but = _dir
					var d := _but if v % 2 == 0 else -_but
					var w := _but.cross(Vector3.UP)
					var large := 2.3 * _z
					var delai := maxf(1.2 * _l / (1.15 if fureur else 1.0), 0.72)
					var milieu_ := (joueur.global_position - maison).dot(w) if v == 0 else float(get_meta("couloir", 0.0))
					set_meta("couloir", milieu_)
					for i in range(-4, 5):
						if posmod(i, 2) != v % 2:
							continue
						var de := maison + w * (milieu_ + i * large * 2.0) - d * 72.0
						Danger.bande(get_parent(), de, d, 144.0, large * 0.9, delai, _degats * 1.15 * _mult_degats_parade(), joueur, func(_q: Vector3): _charge(de, d), 1.6)
					Bruits.jouer(self, "rugit", global_position, 1.6, 4.0)
			return Vector3.ZERO
		"croix":
			for k in (4 if fureur else 3):
				if _passe(0.15 + k * 0.85):
					if k == 0:
						_but = _dir
					for i in 4:
						var d := _but.rotated(Vector3.UP, i * PI * 0.5 + k * PI * 0.25)
						Danger.bande(get_parent(), global_position + d * _rayon() * 0.6, d, 46.0, 1.45 * _z, 1.0 * _l / (1.15 if fureur else 1.0), _degats * 1.2, joueur, func(q: Vector3):
							for m in 6:
								_piques(Danger.au_sol(q + d * (_rayon() * 0.5 + 3.0 + m * 7.0)), 1.1, teinte, 4, 1.7), 1.5)
			return Vector3.ZERO
		"partage":
			# « une part pour moi… et l'autre aussi » : huit quartiers, trois couronnes, en damier
			for v in 2:
				if _passe(0.6 + v * 1.9):
					if v == 0:
						_but = _dir                     # un quartier entier pour lui, jamais la ligne entre deux
					for c in 3:
						var r := _rayon() + [6.0, 19.0, 34.0][c] as float
						for i in 8:
							if (i + c) % 2 != v:
								continue
							var q0 := Danger.au_sol(global_position + _but.rotated(Vector3.UP, i * TAU / 8.0) * r)
							var delai := 1.7 * _l / (1.15 if fureur else 1.0)
							Danger.zone(get_parent(), q0, r * sin(PI / 8.0) * 0.96, delai, _degats * 1.35, joueur, func(q: Vector3):
								Vfx.gerbe(get_parent(), q + Vector3.UP * 0.4, "etincelles", 24, 2.0, teinte)
								_choc_sol(q, 2.2), 2.5)
							if (i + c) % 4 == v:
								Danger.tir(get_parent(), q0 + Vector3.UP * (3.0 + 9.0 * delai * delai), Vector3.DOWN * 3.0 / delai, 0.0, null, teinte, {"gravite": 18.0, "taille": 1.0, "vie": delai, "modele": _caisse(), "trainee": false, "tourne": 1.5})
					Bruits.jouer(self, "charge", global_position, 0.5, 6.0)
			return Vector3.ZERO
	return super(vers, plat)


## Trois de la bande filent dans leur couloir
func _charge(de: Vector3, d: Vector3) -> void:
	for k in 3:
		var n := Node3D.new()
		_copain(n, Vector3.ZERO, 4.2, atan2(d.x, d.z))
		var p := de + d * (18.0 + k * 15.0) + d.cross(Vector3.UP) * (k - 1) * 2.2
		Danger.tir(get_parent(), Danger.au_sol(p) + Vector3.UP * 0.2, d * 95.0, 0.0, null, fiche.couleur, {"vie": 0.85, "modele": n, "trainee": false, "tourne": 0.0})
	for m in 6:
		Vfx.gerbe(get_parent(), Danger.au_sol(de + d * (20.0 + m * 20.0)) + Vector3.UP * 0.4, "poussiere", 12, 1.8)


func _caisse() -> Node3D:
	var n := Node3D.new()
	for x in [["bois", Vector3.ZERO, Vector3(4.2, 2.3, 2.8)], ["bois2", Vector3(0, 1.5, 0), Vector3(4.5, 0.9, 3.0)], ["or", Vector3(1.5, 0.45, 0), Vector3(0.5, 3.3, 3.1)], ["or", Vector3(-1.5, 0.45, 0), Vector3(0.5, 3.3, 3.1)]]:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = x[2]
		mi.mesh = b
		mi.material_override = matiere(x[0])
		mi.position = x[1]
		n.add_child(mi)
	return n


## Le Tas s'écroule : il ne reste que le petit roi, qui saute à terre, salue, et s'en va
func _exploser() -> void:
	if _petit:
		_descendre(_petit, 2.0, 0.05)
	super()
