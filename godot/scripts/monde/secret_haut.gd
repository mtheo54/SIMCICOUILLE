class_name SecretHaut
extends Secret
## Tomber longtemps : une chute de neuf cents mètres. On se dirige en l'air pour passer dans les anneaux et éviter les grandes aiguilles.
## Pas assez d'anneaux en bas : on remonte et on recommence.

const ANNEAUX := 26
const ECART := 34.0
const PART := [0.5, 0.62, 0.75, 0.88]    # part des anneaux qu'il faut
const VITESSE := 25.0
const R := 5.0

var anneaux: Array = []                  # {p, n, etat} : 0 devant, 1 passé dedans, 2 manqué
var _aiguilles: Array = []               # {p, n, sens}
var pris := 0
var _tombe := false
var _choc := 0.0
var _or: StandardMaterial3D
var _vert: StandardMaterial3D
var _gris: StandardMaterial3D


func fond() -> float:
	return centre().y - (ANNEAUX + 1.5) * ECART


func depart() -> Vector3:
	return centre() + Vector3(0, 0.3, 0)


func requis() -> int:
	return ceili(ANNEAUX * float(PART[clampi(int(Qualite.o.difficulte), 0, 3)]))


func _construire() -> void:
	_ambiance(Color(0.5, 0.74, 0.95), Color(0.85, 0.92, 1.0), 0.9, 0.0035)
	_or = _mat(Color(1.0, 0.78, 0.3), 1.6)
	_vert = _mat(Color(0.45, 1.0, 0.6), 1.8)
	_gris = _mat(Color(0.5, 0.52, 0.6))
	var r := RandomNumberGenerator.new()
	r.seed = monde.gen.graine + 78
	var pierre := _mat(Color(0.62, 0.62, 0.7))
	_bloc(Vector3(7, 1, 7), Vector3(0, -0.5, 0), pierre)
	_bloc(Vector3(160, 2, 160), Vector3(0, fond() - centre().y - 1.0, 0), _mat(Color(0.95, 0.97, 1.0), 0.25))
	var q := Vector2(0, -9)
	for i in ANNEAUX:
		q = (q + Vector2.from_angle(r.randf() * TAU) * r.randf_range(5.0, 11.0)).limit_length(34.0)
		var p := Vector3(q.x, -(i + 1) * ECART, q.y)
		anneaux.append({"p": p, "n": _maille(Reveil._tore(R - 0.45, R + 0.1), _or, p), "etat": 0})
		if i % 4 == 3:                        # une aiguille d'horloge, à mi-chemin du suivant, qui balaie
			var n := Node3D.new()
			add_child(n)
			n.position = p + Vector3(0, -ECART * 0.5, 0)
			_maille(Reveil._boite(26.0, 0.8, 1.3), _mat(Color(0.16, 0.14, 0.22)), Vector3(9.0, 0, 0), n)
			_maille(Reveil._tube(1.6, 1.2, 1.6, 14), _or, Vector3.ZERO, n)
			_aiguilles.append({"n": n, "sens": 1.0 if r.randf() < 0.5 else -1.0})
	for i in 70:                              # des morceaux de monde, autour, pour sentir la vitesse
		var a := r.randf() * TAU
		var d := r.randf_range(48.0, 95.0)
		var t := r.randf_range(4.0, 13.0)
		var b := _maille(Reveil._boite(t, t * r.randf_range(0.4, 1.6), t), pierre, Vector3(sin(a) * d, r.randf_range(fond() - centre().y, 20.0), cos(a) * d))
		b.rotation = Vector3(r.randf() * TAU, r.randf() * TAU, 0)


func _eclairer(so: DirectionalLight3D) -> void:
	so.light_energy = 1.3
	so.light_color = Color(1.0, 0.96, 0.88)
	so.rotation = Vector3(-0.9, 0.6, 0)


func _placer() -> void:
	super()
	heros.pitch_cam = -0.5


func _remettre() -> void:
	pris = 0
	_tombe = false
	for a in anneaux:
		a.etat = 0
		(a.n as MeshInstance3D).material_override = _or
		(a.n as Node3D).scale = Vector3.ONE


func _jouer(dt: float, h: Vector3) -> void:
	var l := h - centre()
	for x in _aiguilles:
		(x.n as Node3D).rotate_y(dt * 0.9 * float(x.sens) * allure())
	if not _tombe:
		if l.y < -2.0:
			_tombe = true
			heros.pitch_cam = -1.05
			Bruits.jouer(heros, "dash", h, 0.6, 3.0)
		return
	# la chute garde son allure, et l'on se dirige mieux qu'au-dessus du sol
	heros.velocity.y = -VITESSE * lerpf(1.0, allure(), 0.5)
	var plat := heros.velocity.slide(Vector3.UP)
	heros.global_position += plat * dt * 0.8
	_choc -= dt
	for i in anneaux.size():
		var a: Dictionary = anneaux[i]
		var p: Vector3 = a.p
		if a.etat != 0 or l.y > p.y:
			continue
		var dans := Vector2(l.x - p.x, l.z - p.z).length() < R
		a.etat = 1 if dans else 2
		(a.n as MeshInstance3D).material_override = _vert if dans else _gris
		if dans:
			pris += 1
			Bruits.jouer(heros, "gemme", h, 0.7 + 0.035 * pris, 4.0)
			Vfx.onde(self, h, Color(0.6, 1.0, 0.7), 9.0, 0.35)
	if _choc <= 0.0:
		for x in _aiguilles:
			var n: Node3D = x.n
			var v := n.to_local(h + Vector3.UP * 0.8)
			if absf(v.y) < 1.3 and absf(v.z) < 1.3 and v.x > -4.0 and v.x < 22.0:
				_choc = 1.0
				pris = maxi(pris - 1, 0)
				heros.velocity += n.global_basis.z * 14.0 * float(x.sens) * -1.0
				Bruits.jouer(heros, "choc", h, 0.8, 4.0)
				monde.ecran.secousse(0.7)
				monde.ecran.message("L'aiguille t'a pris un anneau.", Color(1.0, 0.7, 0.5))
	if h.y < fond() + 2.5:
		if pris >= requis():
			reussir()
		else:
			monde.ecran.message("%d anneaux. Il en faut %d : on recommence de là-haut." % [pris, requis()], Color(0.6, 0.85, 1.0))
			recommencer()


func _dire() -> String:
	return "ANNEAUX : %d     IL EN FAUT %d" % [pris, requis()] if _tombe else "SAUTE DANS LE VIDE"
