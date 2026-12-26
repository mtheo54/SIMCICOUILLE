class_name SecretNoir
extends Secret
## La maison sans lumière : un labyrinthe dans le noir, cinq bougies à allumer, et quelqu'un qui les souffle. Elle suit le héros, mais
## n'approche jamais d'une bougie allumée : chacune devient un abri. Prise : une bougie s'éteint et l'on revient à l'entrée.

const N := 9                             # cases de côté
const C := 6.0                           # taille d'une case
const ABRI := 5.0                        # rayon de lumière où elle n'entre pas

var _ouvert := {}                        # case -> cases voisines où l'on passe
var bougies: Array = []                  # {p, allumee, lampe, flamme}
var elle: Node3D
var _chemin: Array = []
var _tour := 0.0
var _souffle := 0.0
var _boude := 0.0                        # elle attend devant la lumière, puis s'en va


func depart() -> Vector3:
	return centre() + _au(Vector2i(N / 2, N / 2)) + Vector3.UP * 0.3


func _au(q: Vector2i) -> Vector3:
	return Vector3((q.x - N / 2) * C, 0, (q.y - N / 2) * C)


func _case(p: Vector3) -> Vector2i:
	var l := p - centre()
	return Vector2i(clampi(roundi(l.x / C) + N / 2, 0, N - 1), clampi(roundi(l.z / C) + N / 2, 0, N - 1))


func _construire() -> void:
	_ambiance(Color(0.012, 0.01, 0.02), Color(0.4, 0.4, 0.62), 0.55, 0.028)
	var r := RandomNumberGenerator.new()
	r.seed = monde.gen.graine + 77
	var vues := {Vector2i(N / 2, N / 2): true}
	var pile := [Vector2i(N / 2, N / 2)]
	for x in N:
		for y in N:
			_ouvert[Vector2i(x, y)] = []
	var dirs := [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]
	var relier := func(a: Vector2i, b: Vector2i) -> void:
		if not b in _ouvert[a]:
			_ouvert[a].append(b)
			_ouvert[b].append(a)
	while not pile.is_empty():
		var a: Vector2i = pile.back()
		var l := dirs.map(func(d: Vector2i) -> Vector2i: return a + d).filter(func(q: Vector2i) -> bool: return _ouvert.has(q) and not vues.has(q))
		if l.is_empty():
			pile.pop_back()
			continue
		var b: Vector2i = l[r.randi() % l.size()]
		vues[b] = true
		relier.call(a, b)
		pile.append(b)
	for i in 26:                              # des boucles : on peut toujours la contourner
		var a := Vector2i(r.randi() % N, r.randi() % N)
		var b: Vector2i = a + dirs[r.randi() % 4]
		if _ouvert.has(b):
			relier.call(a, b)
	var mur := _mat(Color(0.33, 0.27, 0.34))
	var plinthe := _mat(Color(0.2, 0.13, 0.14))
	_bloc(Vector3(N * C + 2, 1, N * C + 2), Vector3(0, -0.5, 0), _mat(Color(0.24, 0.18, 0.17)))
	for a: Vector2i in _ouvert:
		for d: Vector2i in dirs:
			var b := a + d
			if _ouvert.has(b) and (b in _ouvert[a] or d in [Vector2i.LEFT, Vector2i.UP]):
				continue
			if not _ouvert.has(b) or d in [Vector2i.RIGHT, Vector2i.DOWN]:
				var p := (_au(a) + _au(b)) * 0.5
				var t := Vector3(0.6, 5.0, C + 0.6) if d.x != 0 else Vector3(C + 0.6, 5.0, 0.6)
				_bloc(t, p + Vector3.UP * 2.5, mur)
				_maille(Reveil._boite(t.x + 0.12, 0.4, t.z + 0.12), plinthe, p + Vector3.UP * 0.2)
	# les bougies, loin de l'entrée et loin l'une de l'autre
	var cases := _ouvert.keys()
	for essai in 4000:
		if bougies.size() >= 5:
			break
		var q: Vector2i = cases[r.randi() % cases.size()]
		var ecart := 4.0 if essai < 2000 else 2.9
		if Vector2(q - Vector2i(N / 2, N / 2)).length() < 2.9 or bougies.any(func(b: Dictionary) -> bool: return Vector2(q - (b.q as Vector2i)).length() < ecart):
			continue
		var p := _au(q)
		var n := Node3D.new()
		add_child(n)
		n.position = p
		_maille(Reveil._boite(0.7, 0.9, 0.7), plinthe, Vector3(0, 0.45, 0), n)
		_maille(Reveil._tube(0.12, 0.5, 0.12, 8), _mat(Color(0.9, 0.86, 0.76), 0.12), Vector3(0, 1.15, 0), n)
		var fl := _maille(Reveil._tube(0.09, 0.28, 0.01, 6), _mat(Color(1.0, 0.72, 0.3), 5.0), Vector3(0, 1.54, 0), n)
		fl.visible = false
		var la := _lampe(Vector3(0, 2.2, 0), Color(1.0, 0.7, 0.36), 0.0, 13.0, n)
		bougies.append({"q": q, "p": p, "allumee": false, "lampe": la, "flamme": fl})
	_lampe(Vector3(0, 4, 0), Color(0.5, 0.6, 1.0), 2.4, 10.0)
	_lampe(Vector3(0, 2.6, 0), Color(0.75, 0.8, 1.0), 1.8, 11.0, _suivre())
	# elle : un long manteau, pas de visage, deux yeux
	elle = Node3D.new()
	add_child(elle)
	var noir := _mat(Color(0.02, 0.02, 0.03))
	_maille(Reveil._tube(0.75, 3.1, 0.16, 9), noir, Vector3(0, 1.55, 0), elle)
	_maille(Reveil._boite(0.42, 0.6, 0.42), noir, Vector3(0, 3.2, 0), elle)
	for x: float in [-1.0, 1.0]:
		_maille(Reveil._boite(0.09, 0.05, 0.03), _mat(Color(1, 1, 1), 6.0), Vector3(0.1 * x, 3.25, 0.22), elle)
	_lampe(Vector3(0, 3.2, 0.6), Color(0.8, 0.85, 1.0), 0.35, 4.0, elle)
	_remettre()


## Une petite clarté qui suit le héros : sans elle, on ne verrait pas ses pieds
func _suivre() -> Node3D:
	var n := Node3D.new()
	n.name = "Clarte"
	add_child(n)
	return n


func allumees() -> int:
	return bougies.filter(func(b: Dictionary) -> bool: return b.allumee).size()


func _remettre() -> void:
	var loin := Vector2i(0, 0)
	for q: Vector2i in _ouvert:
		if centre().distance_to(heros.global_position) < 200.0 and (centre() + _au(q)).distance_to(heros.global_position) > (centre() + _au(loin)).distance_to(heros.global_position):
			loin = q
	elle.position = _au(loin)
	_chemin.clear()
	_boude = 0.0


func _allumer(b: Dictionary, oui: bool) -> void:
	b.allumee = oui
	(b.flamme as Node3D).visible = oui
	(b.lampe as OmniLight3D).light_energy = 2.6 if oui else 0.0


func _a_l_abri(p: Vector3) -> bool:
	return bougies.any(func(b: Dictionary) -> bool: return b.allumee and (centre() + (b.p as Vector3)).distance_to(p) < ABRI)


## Le plus court chemin dans les couloirs
func _route(a: Vector2i, b: Vector2i) -> Array:
	var d := {a: a}
	var file := [a]
	while not file.is_empty():
		var q: Vector2i = file.pop_front()
		if q == b:
			break
		for v: Vector2i in _ouvert[q]:
			if not d.has(v):
				d[v] = q
				file.append(v)
	var l := []
	var x := b
	while x != a and d.has(x):
		l.push_front(x)
		x = d[x]
	return l


func _jouer(dt: float, h: Vector3) -> void:
	(get_node("Clarte") as Node3D).global_position = h
	for b in bougies:
		if b.allumee:
			(b.lampe as OmniLight3D).light_energy = 2.6 + sin(_t * 9.0 + (b.p as Vector3).x) * 0.25
		elif (centre() + (b.p as Vector3)).distance_to(h) < 2.2:
			_allumer(b, true)
			Bruits.jouer(heros, "incante", h, 1.5, 2.0)
			var n := allumees()
			monde.ecran.message("Une bougie de plus : %d sur 5." % n if n < 5 else "Toutes les bougies brûlent. Reviens à l'entrée.", Color(1.0, 0.8, 0.45))
	if allumees() >= 5 and h.distance_to(depart()) < 3.5:
		elle.visible = false
		reussir()
		return
	# elle marche, case par case ; elle ne court jamais
	_tour -= dt
	var ou := elle.global_position
	var d := Vector2(ou.x - h.x, ou.z - h.z).length()
	if _boude > 0.0:
		_boude -= dt
	if _tour <= 0.0:
		_tour = 0.35
		if _boude <= 0.0:
			_chemin = _route(_case(ou), _case(h))
			if _a_l_abri(h) and d < 9.0:       # elle renonce un moment, et va voir ailleurs
				_boude = 7.0
				_chemin = _route(_case(ou), Vector2i(randi() % N, randi() % N))
	var but := h if _boude <= 0.0 and _case(ou) == _case(h) else (centre() + _au(_chemin[0]) if not _chemin.is_empty() else ou)
	var pas := (but - ou).slide(Vector3.UP)
	if pas.length() < 0.25 and not _chemin.is_empty():
		_chemin.pop_front()
	var v := (2.5 + 0.35 * allumees()) * allure()
	var q := ou + pas.limit_length(v * dt)
	if not _a_l_abri(q) or _a_l_abri(ou):
		elle.global_position = q
	if pas.length() > 0.05:
		elle.rotation.y = lerp_angle(elle.rotation.y, atan2(pas.x, pas.z), 1.0 - exp(-dt * 5.0))
	_souffle -= dt
	if d < 22.0 and _souffle <= 0.0:          # on l'entend avant de la voir
		_souffle = clampf(d / 9.0, 0.45, 2.4)
		Bruits.jouer(self, "murmure", ou + Vector3.UP * 2.0, 0.6, 2.0)
	if d < 1.5 and not _a_l_abri(h):
		_attrape()


func _attrape() -> void:
	var l := bougies.filter(func(b: Dictionary) -> bool: return b.allumee)
	if not l.is_empty():
		_allumer(l[randi() % l.size()], false)
	Bruits.jouer(heros, "hurle", heros.global_position, 0.6, 2.0)
	essais += 1
	monde.ecran.flash_ecran(0.8)
	monde.ecran.message("Elle t'a soufflé. Une bougie s'est éteinte." if not l.is_empty() else "Elle t'a soufflé.", Color(0.8, 0.85, 1.0))
	_placer()
	_remettre()


func _dire() -> String:
	return "BOUGIES : %d SUR 5" % allumees() if allumees() < 5 else "REVIENS À L'ENTRÉE"
