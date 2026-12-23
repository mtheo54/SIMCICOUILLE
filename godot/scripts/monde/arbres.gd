class_name Arbres
extends Node3D
## Le modèle complet des arbres (des milliers de triangles) n'est posé qu'autour du héros : un seul lot par espèce,
## refait dès qu'il a bougé de quelques mètres. Ailleurs, les lots simplifiés de Monde prennent le relais.

const DOSSIER := "res://assets/monde/arbres/"
const CASE := 16.0
## taille par rapport aux maillages fabriqués (défaut 0,68)
const ECHELLE := {"buisson": 0.55, "buisson_fleuri": 0.55, "chene_geant": 0.62, "arbre_mort": 0.62, "sapin": 0.85, "sapin_neige": 0.85}
const PAS := 5.0
var rayon := 55.0
var _cases := {}                  # Vector2i -> [[espèce, Transform3D, Color]…]
var _lots := {}                   # espèce -> MultiMeshInstance3D
var _centre := Vector3(1e9, 0, 0)


static func existe(nom: String) -> bool:
	return ResourceLoader.exists(DOSSIER + nom + ".res")


static func maillage(nom: String, role: String) -> Mesh:
	return load(DOSSIER + nom + ("_loin" if role == "loin" else "_moyen") + ".res")


## Un arbre isolé (île flottante, menu, repaire) : toujours le modèle complet
static func seul(nom: String) -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = load(DOSSIER + nom + ".res")
	mi.scale = Vector3.ONE * float(ECHELLE.get(nom, 0.68))
	n.add_child(mi)
	return n


## Met les poses à l'échelle de l'espèce (sur place)
static func ajuster(nom: String, ts: Array) -> void:
	var k: float = ECHELLE.get(nom, 0.68)
	for i in ts.size():
		var t: Transform3D = ts[i]
		ts[i] = Transform3D(t.basis * k, t.origin)


func ajouter(nom: String, ts: Array, cs: Array) -> void:
	for i in ts.size():
		var p: Vector3 = (ts[i] as Transform3D).origin
		var k := Vector2i(floori(p.x / CASE), floori(p.z / CASE))
		if not _cases.has(k):
			_cases[k] = []
		_cases[k].append([nom, ts[i], cs[i]])
	if not _lots.has(nom):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = load(DOSSIER + nom + ".res")
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		add_child(mi)
		_lots[nom] = mi


func regler(r: float) -> void:
	if r != rayon:
		rayon = r
		_centre = Vector3(1e9, 0, 0)


func suivre(p: Vector3) -> void:
	if Vector2(p.x - _centre.x, p.z - _centre.z).length() < PAS:
		return
	_centre = p
	RenderingServer.global_shader_parameter_set("arbres_centre", p)
	RenderingServer.global_shader_parameter_set("arbres_rayon", rayon)
	var par := {}
	for n in _lots:
		par[n] = []
	var r := ceili(rayon / CASE)
	var c := Vector2i(floori(p.x / CASE), floori(p.z / CASE))
	if rayon > 0.0:
		for j in range(-r, r + 1):
			for i in range(-r, r + 1):
				for a in _cases.get(c + Vector2i(i, j), []):
					var o: Vector3 = (a[1] as Transform3D).origin
					if Vector2(o.x - p.x, o.z - p.z).length() < rayon:
						par[a[0]].append(a)
	for n in _lots:
		var mm: MultiMesh = (_lots[n] as MultiMeshInstance3D).multimesh
		var liste: Array = par[n]
		if mm.instance_count < liste.size():
			mm.instance_count = liste.size() + 16
		for i in liste.size():
			mm.set_instance_transform(i, liste[i][1])
			mm.set_instance_color(i, liste[i][2])
		mm.visible_instance_count = liste.size()
		(_lots[n] as Node3D).visible = not liste.is_empty()
