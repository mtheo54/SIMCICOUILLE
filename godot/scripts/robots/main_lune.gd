class_name MainLune
extends Node3D
## Une main de Monsieur Lune : elle sort de terre, longue comme un autobus, cherche sa proie, puis s'abat à plat. main.glb : poignet à
## l'origine, doigts vers +Z, paume vers -Y ; chaque phalange a son pivot, la hiérarchie est remontée ici.

const ECH := 4.4
const PORTEE := 9.6                      # du trou au milieu de la main posée

var poignet: Node3D
var doigts: Array = []
var fin := Callable()
var _vif := 1.0
var _t := 0.0
var _dir := Vector3.FORWARD
var _bruit := randf() * 10.0
var _frappe := false


func _init() -> void:
	poignet = Node3D.new()
	add_child(poignet)
	var n: Node3D = (load(Matieres.ROBOT % "main") as PackedScene).instantiate()
	Matieres.habiller(n)
	poignet.add_child(n)
	poignet.scale = Vector3.ONE * ECH
	var parts := {}
	for x in n.find_children("*", "MeshInstance3D", true, false):
		parts[String(x.name)] = x
		(x as Node).owner = null
	for d in 5:
		var l := []
		for j in 4:
			var q: Node3D = parts["d%d_%d" % [d, j]]
			var par: Node3D = parts["paume"] if j == 0 else l[j - 1]
			var p := q.position
			q.get_parent().remove_child(q)
			par.add_child(q)
			q.transform = Transform3D(Basis.IDENTITY, p)
			l.append(q)
		doigts.append(l)


## but : où elle s'abat ; d : d'où elle vient (vers le but). Renvoie le temps avant l'impact.
func lancer(but: Vector3, d: Vector3, vif: float, quand: Callable) -> float:
	_dir = d.slide(Vector3.UP).normalized()
	_vif = vif
	fin = quand
	global_position = Danger.au_sol(but - _dir * PORTEE)
	for k in 3:
		Vfx.gerbe(get_parent(), global_position + Vector3(randf_range(-1.5, 1.5), 0.5, randf_range(-1.5, 1.5)), "poussiere", 30, 2.6)
	Bruits.jouer(self, "craque", global_position, 0.45, 6.0)
	Bruits.jouer(self, "roule", global_position, 0.7, 6.0)
	_bouger()
	return 1.72 / vif


func _physics_process(dt: float) -> void:
	_t += dt * _vif
	_bouger()
	if _t >= 1.72 and not _frappe:
		_frappe = true
		if fin.is_valid():
			fin.call()
	if _t > 4.0:
		queue_free()


func _bouger() -> void:
	var sort := smoothstep(0.0, 0.75, _t)
	var tombe := clampf((_t - 1.5) / 0.22, 0.0, 1.0)
	tombe *= tombe
	var rentre := smoothstep(2.7, 3.9, _t)
	var a := lerpf(PI * 0.5 + 0.16 * smoothstep(0.9, 1.45, _t), 0.0, tombe) + rentre * 0.35
	var y := Vector3.UP * cos(a) - _dir * sin(a)
	var z := _dir * cos(a) + Vector3.UP * sin(a)
	var b := Basis(y.cross(z), y, z)
	b = b * Basis(Vector3.BACK, sin(_bruit + _t * 2.2) * 0.13 * (1.0 - tombe))
	var l := lerpf(-13.0, 5.4, sort) - rentre * 17.0
	poignet.transform = Transform3D(b.scaled_local(Vector3.ONE * ECH), z * l + Vector3.UP * 0.35)
	# les doigts s'ouvrent, tâtonnent l'un après l'autre, puis s'écrasent
	for d in 5:
		var fil := sin(_t * 5.5 + d * 1.1 + _bruit)
		var plie := lerpf(1.0, 0.24 + 0.16 * fil, smoothstep(0.35, 0.9, _t))
		plie = lerpf(plie, 0.03, tombe)
		plie = lerpf(plie, 0.55, rentre)
		var ecarte := (2 - d) * -0.12 - (0.75 if d == 0 else 0.0)
		for j in 4:
			(doigts[d][j] as Node3D).rotation = Vector3(plie * [0.45, 0.75, 0.8, 0.5][j] + (0.06 if j == 1 and tombe > 0.9 else 0.0), ecarte * (1.0 if j == 0 else 0.0), 0)
