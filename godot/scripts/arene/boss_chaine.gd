class_name BossChaine
extends Boss
## Boss en forme de serpent : la tête vole ou rampe, les anneaux suivent exactement son chemin.
##   ryū noir          il vole en ondulant : charge en piqué, souffle, foudre noire, étau de ses anneaux ;
##                     puis il se pose, essoufflé : c'est le moment de frapper
##   dragon d'acier    même vol, mais des ailes, un rayon de plasma continu et des salves de missiles ;
##   ver des sables    il nage sous le sable, jaillit sous tes pieds, crache, aspire le sol

## [taille, écart entre anneaux, nombre d'anneaux, allongement d'un anneau], avant agrandissement.
## Toutes les distances de ce fichier sont à cette échelle ; _g les agrandit et _l ralentit le temps.
const FORMES := {"ryu": [1.75, 1.5, 28, 1.3], "ver": [2.5, 2.3, 13, 2.0], "dragon": [1.7, 1.5, 26, 1.3]}

var _vole := true                        # ryū et dragon d'acier ; le ver, lui, nage dans le sable
var _ailes: Array = []                   # [nœud, côté]
var _faisceau: MeshInstance3D
var _fo: Array = []                      # la forme, agrandie
var tete: Node3D
var _mach: Node3D
var _m0: Transform3D
var _anneaux: Array[Node3D] = []
var _profil: PackedFloat32Array = []
var _corps: Array[AnimatableBody3D] = []
var _maillages: Array[MeshInstance3D] = []
var _pattes: Array = []                  # [nœud, anneau, phase]
var _perle: Node3D
var _piste := PackedVector3Array()       # chemin de la tête, le plus récent d'abord
var _cap := Vector3.FORWARD
var _allure := 0.0
var _gueule := 0.0                       # 0 fermée, 1 grande ouverte
var _regard := Vector3.INF               # la tête fixe un point au lieu de suivre son cap
var _suite := 0                          # attaques depuis le dernier repos
var _flash_t := 0.0
var _angle := 0.0
var _bas := 2.2                          # hauteur minimale de la tête au-dessus du sol
var _sens := 1.0
var _tir_t := 0.0
var _balai := Vector3.ZERO
var _reste := 0
var _calme := 0.0                        # l'onde du corps s'apaise au repos
var _roulis := 0.0
var _mur_t := 0.0                        # minuterie interne d'une attaque
var _derniere_attaque := ""
var _feu: Flammes.Souffle                # le souffle en cours
const FEU := Color(1.0, 0.36, 0.05)


func _monter() -> void:
	_vole = espece != "ver"
	var f0: Array = FORMES[espece]
	_fo = [f0[0] * _g, f0[1] * _g, f0[2], f0[3] * _g]
	var f := _fo
	var sc: PackedScene = load("res://assets/arsenal/lowpoly/boss/%s.glb" % espece if espece != "dragon" else Matieres.ROBOT % espece)
	var src := sc.instantiate()
	if espece == "dragon":
		Matieres.habiller(src)
	var n: int = f[2]
	tete = _piece(src, "tete")
	_mach = _piece(src, "machoire", tete)
	_m0 = _mach.transform
	tete.scale = Vector3.ONE * f[0] * (1.15 if _vole else 1.0)
	_ajouter_corps(tete, 0.85)
	for i in n:
		var u := i / float(n - 1)
		# ryū : fin au cou, puissant au milieu, effilé vers la queue ; ver : presque droit
		var k := lerpf(0.72, 1.0, smoothstep(0.0, 0.25, u)) * lerpf(1.0, 0.42, smoothstep(0.45, 1.0, u)) if _vole else lerpf(1.0, 0.6, smoothstep(0.4, 1.0, u))
		_profil.append(k)
		var a := _piece(src, "queue" if i == n - 1 else ("seg_b" if espece == "dragon" and i % 4 == 2 else "seg"))
		_anneaux.append(a)
		if i % 2 == 0:
			_ajouter_corps(a, 0.68)
	if _vole:
		for x in [[4, 0.0], [17, 2.0]]:
			for c in ["g", "d"]:
				var p := _piece(src, "patte_" + c)
				_pattes.append([p, x[0], x[1] + (PI if c == "d" else 0.0), 1.0 if c == "d" else -1.0])
		if espece == "ryu":
			_perle = _piece(src, "perle")
		else:
			for c in [-1.0, 1.0]:
				_ailes.append([_piece(src, "aile_g" if c < 0 else "aile_d"), c])
	src.free()
	_maillages.assign(find_children("*", "MeshInstance3D", true, false))
	if espece == "dragon":
		_allumer()
		return
	Toon.appliquer(self, 0.02, false, true, 0.0 if espece == "ryu" else 0.05 / (_g * 0.6))
	if espece == "ryu":
		# noir total : un mince liseré froid et un éclat de laque dessinent les formes
		for m in _maillages:
			for i in m.mesh.get_surface_count():
				var t := m.get_surface_override_material(i) as ShaderMaterial
				if t and not t.has_meta("noir") and (t.get_shader_parameter("couleur") as Color).v < 0.35:
					t.set_meta("noir", true)       # ces matières sont partagées : une seule fois
					t.set_shader_parameter("lisere", Color(0.045, 0.048, 0.07))
					t.set_shader_parameter("brillance", 0.01)
					t.set_shader_parameter("bord", 0.0)
					t.set_shader_parameter("couleur", (t.get_shader_parameter("couleur") as Color).darkened(0.3))
					t.next_pass = null


func _piece(src: Node, nom: String, parent: Node = null) -> Node3D:
	var o: Node3D = src.find_child(nom, true, false)
	var c := Node3D.new()
	var d := o.duplicate() as Node3D
	c.transform = o.transform if parent else Transform3D.IDENTITY
	d.transform = Transform3D.IDENTITY
	c.add_child(d)
	(parent if parent else self).add_child(c)
	if parent == null:
		c.top_level = true
	return c


func _ajouter_corps(n: Node3D, r: float) -> void:
	var b := AnimatableBody3D.new()
	b.sync_to_physics = false
	b.collision_layer = COUCHE
	b.collision_mask = 0
	b.top_level = true
	var cs := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = r * float(_fo[0])
	cs.shape = s
	b.add_child(cs)
	n.add_child(b)
	_corps.append(b)


func _ready() -> void:
	super()
	_replier.call_deferred()


## Enroulé dans son repaire (ryū) ou caché sous le sable (ver)
func _replier() -> void:
	_piste.clear()
	var f := _fo
	var L: float = f[1] * f[2] + 4.0 * _g
	var s := 0.0
	while s < L:
		if _vole:
			var a := s / (6.5 * _g)
			_piste.append(Danger.au_sol(maison + Vector3(cos(a), 0, sin(a)) * (6.5 * _g - s * 0.05)) + Vector3.UP * (1.1 + maxf(1.0 - s / (6.0 * _g), 0.0) * 0.8) * _g)
		else:
			_piste.append(maison + Vector3(0, -6.0 * _g - s * 0.2, s * 0.9))
		s += 0.4 * _g
	global_position = _piste[0]
	_cap = (_piste[0] - _piste[1]).normalized()
	_enfiler()


# ---------------------------------------------------------------- toucher

func milieu() -> Vector3:
	return tete.global_position


func point_proche(p: Vector3) -> Vector3:
	var best := INF
	var q := global_position
	for b in _corps:
		var d := b.global_position.distance_to(p)
		var r: float = ((b.get_child(0) as CollisionShape3D).shape as SphereShape3D).radius
		if d - r < best:
			best = d - r
			q = b.global_position + (p - b.global_position).limit_length(r)
	return q


func _fragilite() -> float:
	if espece == "ver" and _sous():
		return 0.0
	return 1.6 if action == "repos" else 1.0


func _sous() -> bool:
	return tete.global_position.y < Danger.sol(tete.global_position.x, tete.global_position.z) - _g and _anneaux[4].global_position.y < Danger.sol(_anneaux[4].global_position.x, _anneaux[4].global_position.z) - 0.8 * _g


func _clignoter() -> void:
	if _flash_t <= 0.0:
		if Pantin._mat_blanc == null:
			Pantin._mat_blanc = StandardMaterial3D.new()
			Pantin._mat_blanc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			Pantin._mat_blanc.albedo_color = Color(1, 1, 1, 0.85)
			Pantin._mat_blanc.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		for m in _maillages:
			m.material_overlay = Pantin._mat_blanc
	_flash_t = 0.06


func _process(dt: float) -> void:
	_degager_vue()
	if _feu and (action != "souffle" or etat != "combat"):
		_eteindre()
	if _flash_t > 0.0:
		_flash_t -= dt
		if _flash_t <= 0.0:
			for m in _maillages:
				if is_instance_valid(m):
					m.material_overlay = null


## Les anneaux qui passent sur la caméra, ou entre elle et le héros, s'effacent
func _degager_vue() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or joueur == null or etat == "agonie":
		return
	var a := cam.global_position
	var b := victime().global_position + Vector3.UP * 1.2
	for i in _anneaux.size():
		var p := _anneaux[i].global_position
		var r := _profil[i] * float(_fo[0])
		var cache := a.distance_to(b) < 40.0 and Geometry3D.get_closest_point_to_segment(p, a, b).distance_to(p) < r
		(_anneaux[i].get_child(0) as Node3D).visible = not cache


# ---------------------------------------------------------------- la chaîne

func _avancer_tete(dt: float, but: Vector3, vitesse: float, virage: float) -> void:
	if espece == "dragon":
		# il évite les tours qui bordent le belvédère
		but.x = clampf(but.x, maison.x - 84.0, maison.x + 84.0)
		but.z = minf(but.z, maison.z + 44.0)
	_allure = move_toward(_allure, vitesse, dt * 26.0)
	var d := but - global_position
	if d.length() > 0.5:
		d = d.normalized()
		var a := _cap.angle_to(d)
		if a > 0.001:
			var axe := _cap.cross(d)
			if axe.length() < 0.001:
				axe = Vector3.UP
			var pas := minf(virage * dt, a)
			_roulis = lerpf(_roulis, clampf(axe.y * a * 1.2, -0.7, 0.7), 1.0 - exp(-dt * 3.0))
			_cap = _cap.rotated(axe.normalized(), pas).normalized()
	_poser_tete(global_position + _cap * _allure * dt * _g)


func _poser_tete(p: Vector3) -> void:
	if _bas > -50.0:
		p.y = maxf(p.y, Danger.sol(p.x, p.z) + _bas * _g)
	global_position = p
	if _piste.is_empty() or _piste[0].distance_to(p) > 0.35 * _g:
		_piste.insert(0, p)
		var maxi_ := int((float(_fo[1]) * float(_fo[2]) + 6.0 * _g) / (0.35 * _g))
		if _piste.size() > maxi_:
			_piste.resize(maxi_)


## Chaque anneau à sa distance le long du chemin, orienté vers celui qui le précède
func _enfiler() -> void:
	var f := _fo
	var ech: float = f[0]
	var ecart: float = f[1]
	# tête
	var av := _cap
	if _regard != Vector3.INF:
		av = (_regard - global_position).normalized()
	if av.length() < 0.5:
		_cap = tete.global_basis.z.normalized()
		av = _cap
	var ondule := Vector3(sin(_t * 1.9) * 0.12, sin(_t * 1.3) * 0.1, 0) if _vole else Vector3.ZERO
	var bt := _base(av, -_roulis) * Basis.from_euler(ondule)
	tete.global_transform = Transform3D(tete.global_basis.orthonormalized().slerp(bt.orthonormalized(), 0.25).scaled(Vector3.ONE * ech * (1.15 if _vole else 1.0)), global_position)
	if _vole:
		_mach.transform = _m0 * Transform3D(Basis(Vector3.RIGHT, 0.12 + _gueule * 0.55 + sin(_t * 2.0) * 0.04), Vector3.ZERO)
	else:
		_mach.transform = _m0 * Transform3D(Basis(Vector3.BACK, _t * 0.6).scaled(Vector3(1.0 + _gueule * 0.5, 1.0 + _gueule * 0.5, 1.0)), Vector3.ZERO)
	# anneaux : une seule marche le long du chemin
	var i := 0
	var s := 0.0
	var a := global_position
	var k := 0
	var devant := global_position
	var cible := ecart * (0.95 if _vole else 0.75)
	while i < _anneaux.size():
		var b: Vector3 = _piste[k] if k < _piste.size() else a - _cap * 0.35 * _g
		var d := a.distance_to(b)
		if s + d >= cible and d > 0.0001:
			var p := a.lerp(b, (cible - s) / d)
			if _vole and etat != "dort":
				# l'onde parcourt le corps même quand la tête s'arrête
				var u := i / float(_anneaux.size())
				var cote := (devant - p).cross(Vector3.UP).normalized()
				p += _g * (1.0 - 0.75 * _calme) * (cote * sin(i * 0.5 - _t * 3.0) * 0.9 + Vector3.UP * cos(i * 0.42 - _t * 2.3) * 0.45) * smoothstep(0.0, 0.3, u)
				p.y = maxf(p.y, Danger.sol(p.x, p.z) + 0.75 * _profil[i] * ech)
			var g := _profil[i] * ech
			var dir := devant - p
			dir = dir.normalized() if dir.length() > 0.01 else _cap
			_anneaux[i].global_transform = Transform3D(_base(dir, 0.0).scaled_local(Vector3(g, g, float(f[3]) if i < _anneaux.size() - 1 else g * 1.6)), p)
			devant = p
			i += 1
			cible += ecart
		else:
			s += d
			a = b
			k += 1
			if k > _piste.size() + 400:
				break
	for x in _pattes:
		var o: Node3D = _anneaux[x[1]]
		var bat := sin(_t * 3.0 + x[2]) * 0.35 + (0.7 if action == "charge" else 0.0)
		var g2 := ech * 1.0
		(x[0] as Node3D).global_transform = Transform3D((o.global_basis.orthonormalized() * Basis(Vector3.RIGHT, bat) * Basis(Vector3.BACK, x[3] * -0.25)).scaled(Vector3.ONE * g2), o.global_position + o.global_basis.x.normalized() * x[3] * 0.75 * ech + o.global_basis.y.normalized() * -0.25 * ech)
	for x in _ailes:
		# les ailes battent lentement ; repliées quand il dort, tendues en charge
		var o3: Node3D = _anneaux[3]
		var c: float = x[1]
		var plie := 1.15 if etat == "dort" else (0.55 if action == "charge" else 0.0) + 0.5 * _calme
		var bat2 := (sin(_t * 2.4) * 0.42 + 0.22) * (1.0 - 0.85 * _calme) if etat != "dort" else -0.25
		(x[0] as Node3D).global_transform = Transform3D((o3.global_basis.orthonormalized() * Basis(Vector3.BACK, c * bat2) * Basis(Vector3.UP, c * plie)).scaled(Vector3.ONE * ech * 1.2), o3.global_position + o3.global_basis.x.normalized() * c * 0.7 * ech + o3.global_basis.y.normalized() * 0.3 * ech)
	if _perle:
		var o2: Node3D = _pattes[0][0]
		_perle.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * _g * (1.7 + sin(_t * 5.0) * 0.12)), o2.global_transform * Vector3(-0.95, -1.75, 0.6))
	for c in _corps:
		c.global_position = (c.get_parent() as Node3D).global_position


static func _base(av: Vector3, roulis: float) -> Basis:
	var h := Vector3.UP if absf(av.y) < 0.97 else Vector3.BACK
	var x := h.cross(av).normalized()
	return Basis(x, av.cross(x).normalized(), av) * Basis(Vector3.BACK, roulis)


## Le corps touche le héros : une fois par passage
func _frotter(k: float, force: float, jusqua := 99) -> void:
	if _a_touche:
		return
	var j := victime()
	var h := j.global_position + Vector3.UP * 0.9
	for i in mini(_corps.size(), jusqua):
		var b := _corps[i]
		var r: float = ((b.get_child(0) as CollisionShape3D).shape as SphereShape3D).radius
		var ec := h - b.global_position
		if Vector2(ec.x, ec.z).length() < r + 0.6 and absf(ec.y) < r + 2.0:
			_a_touche = true
			var d := h - b.global_position
			d.y = 0.0
			j.subir(_degats * k, d.normalized() * force + Vector3.UP * force * 0.5)
			return


# ---------------------------------------------------------------- vie

func _sommeil(dt: float) -> void:
	if _vole and not _piste.is_empty():
		_gueule = 0.1 + 0.1 * sin(_t * 1.2)
		_enfiler()
	elif not _piste.is_empty() and fmod(_t, 1.5) < dt:
		Vfx.gerbe(get_parent(), Danger.au_sol(maison + Vector3(cos(_t) * 5.0, 0, sin(_t) * 5.0) * _g), "poussiere", 14, _g)


func _dormir() -> void:
	super()
	_regard = Vector3.INF
	_suite = 0
	_replier()


func _reveil() -> void:
	super()
	_sens = 1.0 if randf() < 0.5 else -1.0
	action = "eveil"
	_marques.clear()
	_at = 0.0


func _vivre(dt: float, _e: Vector3, _plat: float) -> void:
	dt /= _l
	_at += dt * (1.15 if fureur else 1.0)
	if action == "":                          # il vient d'enrager
		_nouvelle("ronde")
	_poussee = Vector3.ZERO
	_calme = move_toward(_calme, 1.0 if action == "repos" else 0.0, dt * 0.8)
	if _vole:
		_ryu(dt)
	else:
		_ver(dt)
	_enfiler()


func _nouvelle(a: String) -> void:
	if Reseau.retenir(self, "_nouvelle", [a]):
		return
	if _faisceau:
		_faisceau.visible = false
	_commencer(a, 99.0)
	_regard = Vector3.INF
	_gueule = 0.0
	_a_touche = false


func _attaquer(l: Array) -> void:
	if not Reseau.dirige(self):
		return                                # il attend le choix du directeur
	if _suite >= (4 if fureur else 3):
		_suite = 0
		_nouvelle("repos")
		return
	_suite += 1
	_nouvelle(_choisir(l.filter(func(x): return x != _derniere_attaque)))
	_derniere_attaque = action
	_reste = 2 if fureur else 1


# ---------------------------------------------------------------- ryū noir

func _ryu(dt: float) -> void:
	var h := joueur.global_position
	var sol := Danger.sol(global_position.x, global_position.z)
	var rap := 1.2 if fureur else 1.0
	_bas = 2.4
	# une fumée noire s'échappe de ses naseaux et de son corps
	if fmod(_t, 0.2) < dt:
		Vfx.gerbe(get_parent(), _anneaux[randi() % 12].global_position, "fumee" if espece == "ryu" or fureur else "etincelles", 2, 0.7 * _g if espece == "ryu" else 0.9, Color(0.02, 0.02, 0.03))
	match action:
		"eveil":
			# il se déroule et monte en spirale en rugissant
			_angle += dt * 1.5 * _sens
			_avancer_tete(dt, maison + Vector3(cos(_angle) * 14.0, 6.0 + _at * 3.5, sin(_angle) * 14.0) * _g, 15.0, 2.6)
			_gueule = PosesBoss._c(0.3, 0.6, 1.8, 2.3, _at)
			if _at > 3.2:
				_nouvelle("ronde")
		"ronde":
			_angle = atan2(global_position.z - h.z, global_position.x - h.x) + 0.7 * _sens
			var r := 21.0
			_avancer_tete(dt, h + Vector3(cos(_angle) * r, 8.0 + sin(_t * 1.1) * 3.0, sin(_angle) * r) * _g, _vitesse * rap, 1.9)
			if _at > (1.6 if fureur else 2.6):
				_attaquer(["charge", "souffle", "foudre", "etau"] if espece == "ryu" else ["charge", "rayon", "foudre", "etau", "salve"])
		"charge":
			_charge(dt, h, rap)
		"souffle":
			_souffle_noir(dt, h)
		"rayon":
			_rayon_plasma(dt, h)
		"salve":
			_salve(dt, h, rap)
		"foudre":
			# il s'enroule haut dans le ciel, et la foudre noire tombe
			_angle += dt * 1.7 * _sens
			_avancer_tete(dt, h + Vector3(cos(_angle) * 10.0, 14.0, sin(_angle) * 10.0) * _g, _vitesse * 1.1, 3.0)
			_gueule = 0.6
			if _passe(0.6):
				Bruits.jouer(self, "rugit", global_position, 1.0)
			for k in (7 if fureur else 5):
				if _passe(1.3 + k * 0.5):
					var v := joueur as CharacterBody3D
					var av := Vector3(v.velocity.x, 0, v.velocity.z) * 0.6 if v else Vector3.ZERO
					_eclair_noir(h)
					_eclair_noir(h + av + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)))
					for i in 2:
						_eclair_noir(h + Vector3(randf_range(-8, 8), 0, randf_range(-8, 8)) * _z)
			if _at > (5.4 if fureur else 4.4):
				_nouvelle("ronde")
		"etau":
			_etau(dt, h)
		"repos":
			# il se pose, essoufflé
			if _passe(0.0):
				_but = Danger.au_sol(h + (global_position - h).slide(Vector3.UP).normalized() * 6.5 * _g) + Vector3.UP * 2.5 * _g
			_bas = 1.9
			var d := global_position.distance_to(_but) / _g
			if _attente > 0.0 or _at < 0.3:
				_attente = 1.0 if d > 3.5 and _at < 5.0 else 0.0
				_avancer_tete(dt, _but, clampf(d * 1.6, 5.0, _vitesse), 3.5)
				_mur_t = 0.0
			else:
				_mur_t += dt
				_allure = move_toward(_allure, 0.0, dt * 20.0)
				_poser_tete(global_position + (_cap * _allure * dt + Vector3.UP * sin(_t * 5.0) * 0.012) * _g)
				# tout son corps s'affaisse au sol, de la tête à la queue
				for k in _piste.size():
					var q := _piste[k]
					var y := Danger.sol(q.x, q.z) + 1.3 * _g
					if q.y > y:
						_piste[k].y = maxf(q.y - dt * 9.0 * _g * clampf(_mur_t * 2.0 - k * 0.006, 0.0, 1.0), y)
				_regard = global_position + Vector3(h.x - global_position.x, -_g, h.z - global_position.z)
				_gueule = 0.45 + 0.3 * sin(_t * 6.0)
				if _mur_t > (3.0 if fureur else 4.2):
					_attente = 1.0
					_nouvelle("ronde")
	if global_position.y > sol + 100.0:
		global_position.y = sol + 100.0


func _charge(dt: float, h: Vector3, rap: float) -> void:
	# il prend du recul, vise, puis traverse en rasant le sol
	if not _marques.has("vise"):
		var loin := (global_position - h).slide(Vector3.UP).normalized() * 26.0 * _g
		_avancer_tete(dt, h + loin + Vector3.UP * 11.0 * _g, _vitesse * 1.4, 2.8)
		_gueule = minf(_at, 0.5)
		if (global_position.distance_to(h + loin + Vector3.UP * 11.0 * _g) < 9.0 * _g and _at > 0.7) or _at > 3.0:
			_marques["vise"] = true
			_mur_t = 0.0
			_but = Danger.au_sol(h)
			_dir = (_but - global_position).slide(Vector3.UP).normalized()
			for k in 9:
				_zone(_but + _dir * (k - 3) * 3.0 * _g, 2.3, 0.8 + k * 0.05, 0.0)
			Bruits.jouer(self, "rugit", global_position, 1.35)
		return
	_mur_t += dt * rap
	_gueule = 1.0
	if _mur_t < 0.6:
		_regard = _but + Vector3.UP
		_avancer_tete(dt, _but + Vector3.UP * 2.0 * _g, 3.0, 6.0)
		return
	_regard = Vector3.INF
	_bas = 1.0
	var passe := (global_position - _but).slide(Vector3.UP).dot(_dir) / _g
	var vise := _but + Vector3.UP * 0.5 * _g if passe < -3.0 else global_position + (_dir * 8.0 + Vector3.DOWN * 0.5) * _g
	if passe > 20.0:
		_nouvelle("ronde")
		_reste -= 1
		if _reste > 0:
			_nouvelle("charge")
			_reste = 1
		return
	_avancer_tete(dt, vise, 34.0 * rap, 5.0)
	_frotter(1.5, 18.0, 9)
	if global_position.y < Danger.sol(global_position.x, global_position.z) + 4.0 * _g and fmod(_t, 0.06) < dt:
		Vfx.gerbe(get_parent(), Danger.au_sol(global_position), "poussiere", 14, 1.2 * _g)
		if fmod(_t, 0.24) < dt:
			_trembler(0.6, global_position)
	if _mur_t > 4.0:
		_nouvelle("ronde")


func _souffle_noir(dt: float, h: Vector3) -> void:
	# il plane, tête levée, et balaie le sol d'un jet de feu
	if _passe(0.0):
		_sens = -_sens
	_angle = atan2(global_position.z - h.z, global_position.x - h.x) + 0.25 * _sens
	_avancer_tete(dt, h + Vector3(cos(_angle) * 15.0, 7.5, sin(_angle) * 15.0) * _g, _vitesse * 0.9 if _at < 1.1 else 4.5, 2.4)
	_regard = h + Vector3.UP
	if _at > 0.6 and _passe(0.6):
		_balai = Danger.au_sol(h + (global_position - h).slide(Vector3.UP).normalized() * 6.0 * _z)
		Bruits.jouer(self, "incante", global_position, 0.6, 5.0)
		if magie:
			magie.cercle_runes(global_position, 4.0 * _g, fiche.couleur, 0.8)
	_gueule = smoothstep(0.5, 1.2, _at)
	if _at < 1.3:
		return
	_regard = _balai
	_balai = Danger.au_sol(_balai.move_toward(h, dt * _l * (8.5 if fureur else 6.8)))
	var bouche := tete.global_position + (tete.global_basis.z.normalized() * 1.35 - tete.global_basis.y.normalized() * 0.75) * _g    # entre les mâchoires
	var fin := 4.6 if fureur else 3.9
	if _passe(1.3) or _passe(2.6):
		Bruits.jouer(self, "souffle_feu", bouche, 0.8, 4.0)
	if _feu == null and _at < fin - 0.5:
		_feu = Flammes.Souffle.new()
		add_child(_feu)
		_feu.monter(FEU, _g * 1.05)
	if _feu:
		_feu.viser(bouche, _balai)
	# le feu brûle ce qui se trouve dans le jet, et là où il touche le sol
	_tir_t -= dt
	if _tir_t <= 0.0:
		_tir_t = 0.2
		_trembler(0.12, _balai)
		var c := victime().global_position + Vector3.UP * 0.9
		var u := Geometry3D.get_closest_point_to_segment(c, bouche, _balai)
		var large := lerpf(0.8, 2.6, clampf(bouche.distance_to(u) / maxf(bouche.distance_to(_balai), 0.1), 0.0, 1.0))
		if u.distance_to(c) < large:
			victime().subir(_degats * 0.32, (c - _balai).slide(Vector3.UP).normalized() * 3.0 + Vector3.UP * 2.0)
	if fmod(_at, 0.3) < dt * 1.2:
		Flammes.trainee(get_parent(), _balai, 1.5 * _z, FEU)
		_zone(_balai, 2.4, 0.3, 0.55)
	if _at > fin - 0.25:
		_eteindre()
	if _at > fin:
		_nouvelle("ronde")


func _eteindre() -> void:
	if is_instance_valid(_feu):
		_feu.couper()
	_feu = null


## Dragon d'acier : lueurs du corps et rayon de la gueule
func _allumer() -> void:
	for i in [0, 4, 9, 14, 19, 23]:
		var o := OmniLight3D.new()
		# au-dessus et au-dessous du corps en alternance : l'acier se découpe sur la nuit
		o.light_color = Color(0.7, 0.75, 1.0) if i % 2 == 0 else fiche.couleur
		o.light_energy = 75.0
		o.omni_range = 13.0 * _g
		o.light_volumetric_fog_energy = 0.1
		o.position = Vector3(0.6, 1.9 if i % 2 == 0 else -1.9, 1.6 if i == 0 else 0.0)
		o.shadow_enabled = false
		(tete if i == 0 else _anneaux[i]).add_child(o)
	_faisceau = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.5
	c.bottom_radius = 0.5
	c.height = 1.0
	c.radial_segments = 12
	c.rings = 1
	_faisceau.mesh = c
	_faisceau.material_override = Vfx.mat_lumiere(Color(0.75, 0.6, 1.0), 1.0)
	var c2 := MeshInstance3D.new()
	c2.mesh = c
	c2.scale = Vector3(2.4, 1.0, 2.4)
	c2.material_override = Vfx.mat_lumiere(fiche.couleur, 0.35)
	_faisceau.add_child(c2)
	for x in [_faisceau, c2]:
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_faisceau.top_level = true
	_faisceau.visible = false
	add_child(_faisceau)


## Il plane et laboure la place d'un rayon continu qui poursuit le héros
func _rayon_plasma(dt: float, h: Vector3) -> void:
	if _passe(0.0):
		_sens = -_sens
	_angle = atan2(global_position.z - h.z, global_position.x - h.x) + 0.25 * _sens
	_avancer_tete(dt, h + Vector3(cos(_angle) * 14.0, 6.5, sin(_angle) * 14.0) * _g, _vitesse * 0.9 if _at < 1.1 else 4.0, 2.4)
	_regard = h + Vector3.UP
	_gueule = smoothstep(0.4, 1.1, _at)
	var bouche := tete.global_position + tete.global_basis.z.normalized() * 2.2 * _g
	if _at < 1.4:
		if _passe(0.4):
			Bruits.jouer(self, "charge", bouche, 0.45, 10.0)
		_balai = Danger.au_sol(h + (global_position - h).slide(Vector3.UP).normalized() * 7.0 * _z)
		if _at > 0.4 and fmod(_at, 0.08) < dt:
			Vfx.gerbe(get_parent(), bouche, "magie", 4, 1.0 + _at, fiche.couleur)
		return
	if _passe(1.4) or _passe(2.7):
		Bruits.jouer(self, "souffle_feu", bouche, 1.5, 6.0)
		Bruits.jouer(self, "laser", bouche, 0.3, 8.0)
	_regard = _balai
	_balai = Danger.au_sol(_balai.move_toward(h, dt * _l * (9.0 if fureur else 7.2)))
	var d := _balai - bouche
	var gros := (0.9 + sin(_t * 50.0) * 0.12) * clampf((_at - 1.4) * 6.0, 0.05, 1.0)
	_faisceau.visible = _at < (4.7 if fureur else 4.0)
	_faisceau.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(gros, d.length(), gros)), bouche + d * 0.5)
	_tir_t -= dt
	if _tir_t <= 0.0 and _faisceau.visible:
		_tir_t = 0.22
		Vfx.gerbe(get_parent(), _balai + Vector3.UP * 0.2, "etincelles", 22, 1.8)
		Vfx.flash(get_parent(), _balai + Vector3.UP * 1.5, fiche.couleur, 5.0, 14.0, 0.25)
		var c := victime().global_position + Vector3.UP * 0.9
		if Geometry3D.get_closest_point_to_segment(c, bouche, _balai).distance_to(c) < 1.9:
			victime().subir(_degats * 0.35, (c - _balai).slide(Vector3.UP).normalized() * 3.0 + Vector3.UP * 2.0)
		_zone(_balai, 1.3, 0.4, 0.45, func(q: Vector3): Vfx.gerbe(get_parent(), q, "feu", 10, 1.4))
	if _at > (5.0 if fureur else 4.3):
		_faisceau.visible = false
		_nouvelle("ronde")


## Des missiles jaillissent de ses flancs et cherchent le héros
func _salve(dt: float, h: Vector3, rap: float) -> void:
	_angle = atan2(global_position.z - h.z, global_position.x - h.x) + 0.7 * _sens
	_avancer_tete(dt, h + Vector3(cos(_angle) * 17.0, 9.0, sin(_angle) * 17.0) * _g, _vitesse * rap, 2.0)
	_gueule = 0.3
	var n := 14 if fureur else 10
	for k in n:
		if _passe(0.5 + k * 0.16):
			var a := _anneaux[4 + (k * 3) % 16]
			var c := a.global_basis.x.normalized() * (1.0 if k % 2 else -1.0)
			Danger.tir(get_parent(), a.global_position + c * 1.6 * _g, (c + Vector3.UP * 0.7).normalized() * 14.5, _degats * 0.36, joueur, Color(1.0, 0.45, 0.15) if k % 2 else fiche.couleur, {"guide": 1.7, "vie": 5.0, "taille": 0.32, "rayon": 0.9, "force": 5.0, "fin": _eclate})
			Bruits.jouer(self, "dash", a.global_position, 0.8, 6.0)
	if _at > 3.4:
		_nouvelle("ronde")


func _eclate(p: Vector3) -> void:
	Vfx.boule(get_parent(), p, Color(1.0, 0.5, 0.2), 1.8, 0.3)
	Bruits.jouer(self, "impact", p, 1.1, -2.0)


func _eclair_noir(p: Vector3) -> void:
	_zone(p, 2.3, 0.95, 1.0, func(q: Vector3):
		var haut := q + Vector3(randf_range(-6, 6), 46.0, randf_range(-6, 6))
		Vfx.eclair(get_parent(), haut, q, fiche.couleur, 0.34, 0.35)
		Vfx.eclair(get_parent(), haut, q, Color(1, 0.85, 0.85), 0.1, 0.25)
		Vfx.flash(get_parent(), q + Vector3.UP * 2.0, fiche.couleur, 4.0, 10.0, 0.25)
		Vfx.gerbe(get_parent(), q, "etincelles", 24, 1.2 * _z, fiche.couleur)
		Bruits.jouer(self, "tonnerre", q, 1.0)
		_trembler(0.25, q), 40.0)


## Ses anneaux tournent autour du héros, au ras du sol, et se resserrent ; puis tout explose
func _etau(dt: float, h: Vector3) -> void:
	if _passe(0.0):
		_but = Danger.au_sol(h)
		_angle = atan2(global_position.z - h.z, global_position.x - h.x)
	var approche := smoothstep(0.0, 1.4, _at)
	var r := lerpf(17.0, 10.5, approche) - maxf(_at - 1.6, 0.0) * 1.3
	_bas = 1.7
	var v := lerpf(_vitesse * 1.3, 24.0, approche)
	_angle += v / maxf(r, 4.0) * dt * _sens
	var p := _but + Vector3(cos(_angle) * r, 0, sin(_angle) * r) * _g
	p.y = lerpf(global_position.y, Danger.sol(p.x, p.z) + 1.9 * _g, 1.0 - exp(-dt * 3.0))
	_cap = (_cap.slerp((p - global_position).normalized(), 0.5) if global_position.distance_to(p) > 0.02 else _cap).normalized()
	_poser_tete(global_position.move_toward(p, v * 1.6 * dt * _g))
	if _at > 1.4:
		if fmod(_at, 0.9) < 0.03:
			_a_touche = false
		_frotter(0.8, 13.0)
	if _passe(3.5):
		_zone(_but, 6.5, 1.1, 1.7, func(q: Vector3):
			_choc_sol(q, 6.5)
			Vfx.boule(get_parent(), q + Vector3.UP, fiche.couleur, 6.0 * _z, 0.5), 3.4)
	if _at > 4.8:
		_nouvelle("ronde")


# ---------------------------------------------------------------- ver des sables

func _ver(dt: float) -> void:
	var h := joueur.global_position
	var sable := Color(0.9, 0.7, 0.4)
	_bas = -99.0
	var sol := Danger.sol(global_position.x, global_position.z)
	var prof := sol - global_position.y
	if prof > 0.5 and prof < 9.0 * _g and fmod(_t, 0.12) < dt:
		Vfx.gerbe(get_parent(), Danger.au_sol(global_position) + Vector3.UP * 0.2, "poussiere", 12, 1.3 * _g)
	match action:
		"eveil", "ronde":
			# il nage sous le sable, un sillon de poussière le trahit
			_avancer_tete(dt, Vector3(h.x, Danger.sol(h.x, h.z) - 5.0 * _g, h.z) + Vector3(cos(_t), 0, sin(_t)) * 7.0 * _g, _vitesse * (1.3 if fureur else 1.0), 2.6)
			if _passe(0.3) or _passe(1.4):
				Bruits.jouer(self, "roule", Danger.au_sol(global_position), 0.6, 5.0)
				_trembler(0.3, h)
			if _at > (1.5 if fureur else 2.3) and prof > 2.0 * _g:
				_attaquer(["jaillir", "cracher", "aspirer"])
		"jaillir":
			if _passe(0.0):
				_but = Danger.au_sol(h)
				_vol_plane = false
				_zone(_but, 4.0, 1.1, 1.5, func(q: Vector3):
					_choc_sol(q, 5.0)
					Vfx.gerbe(get_parent(), q, "poussiere", 80, 3.0 * _g))
				Bruits.jouer(self, "roule", _but, 0.8, 6.0)
			if not _vol_plane:
				_avancer_tete(dt, _but + Vector3.DOWN * 7.0 * _g, 15.0, 5.0)
				if _at > 1.0:
					# il se place juste dessous et bondit hors du sable
					_vol_plane = true
					_poser_tete(_but + Vector3.DOWN * 3.0 * _g)
					var d := (h - _but).slide(Vector3.UP)
					_dir = (d.normalized() if d.length() > 1.0 else Vector3(cos(_t), 0, sin(_t)))
					velocity = Vector3.UP * 25.0 + _dir * 7.0
					_cap = Vector3.UP
					_gueule = 1.0
					var tv := 2.35
					_zone(_but + _dir * 7.0 * tv * _g, 3.6, tv, 1.4, func(q: Vector3): _choc_sol(q, 4.0))
				return
			velocity.y -= 21.0 * dt
			_cap = velocity.normalized()
			_poser_tete(global_position + velocity * dt * _g)
			_gueule = 1.0 if velocity.y > -5.0 else 0.5
			if global_position.y < sol - 6.0 * _g and velocity.y < 0.0:
				_vol_plane = false
				velocity = Vector3.ZERO
				_reste -= 1
				_nouvelle("jaillir" if _reste > 0 else "ronde")
		"cracher":
			# il se dresse, à demi sorti, et bombarde
			if _passe(0.0):
				var d := (global_position - h).slide(Vector3.UP).normalized()
				_but = Danger.au_sol(h + (d if d != Vector3.ZERO else Vector3.RIGHT) * 11.0 * _g)
				_zone(_but, 3.4, 0.9, 1.2, func(q: Vector3): _choc_sol(q, 4.0))
			if _at < 0.9:
				_avancer_tete(dt, _but + Vector3.DOWN * 6.0 * _g, 16.0, 6.0)
				return
			if _passe(0.9):
				_poser_tete(_but + Vector3.DOWN * 4.0 * _g)
				_cap = Vector3.UP
			var haut := 9.0 * smoothstep(0.9, 1.5, _at) * (1.0 - smoothstep(4.3, 5.0, _at)) - 5.0 * (1.0 - smoothstep(0.9, 1.5, _at) * (1.0 - smoothstep(4.3, 5.0, _at)))
			var penche := Vector3(sin(_t * 1.4), 0, cos(_t * 1.1)) * 0.9
			_piste.clear()
			for k in 90:
				var u := k * 0.35
				_piste.append(_but + (Vector3.UP * (haut - u) + penche * smoothstep(0.0, 9.0, haut - u)) * _g)
			global_position = _piste[0]
			_cap = Vector3.UP
			_regard = h + Vector3.UP
			for k in (4 if fureur else 3):
				_gueule = maxf(_gueule - dt * 0.6, 0.15)
				if _passe(1.7 + k * 0.75):
					_gueule = 1.0
					Bruits.jouer(self, "tir", global_position, 0.45, 6.0)
					for i in 4:
						var but := Danger.au_sol(h + (Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)) * _z if i else Vector3.ZERO))
						var p0 := tete.global_position + tete.global_basis.z.normalized() * 2.5 * _g
						_zone(but, 2.0, 1.1 * (1.15 if fureur else 1.0), 0.9, func(q: Vector3): _choc_sol(q, 1.8))
						Danger.tir(get_parent(), p0, Danger.cloche(p0, but, 1.1 * _l), 0.0, null, sable, {"gravite": 18.0, "taille": 0.45 * _g, "vie": 1.12 * _l})
			if _at > 5.0:
				_nouvelle("ronde")
		"aspirer":
			# le sable s'effondre en entonnoir et t'entraîne vers sa gueule
			if _passe(0.0):
				_but = Danger.au_sol(h)
				_zone(_but, 3.6, 3.3, 2.0, func(q: Vector3): _choc_sol(q, 5.0), 3.0)
			if _at < 1.0:
				_avancer_tete(dt, _but + Vector3.DOWN * 7.0 * _g, 16.0, 6.0)
				return
			_poser_tete(Vector3(_but.x, _but.y + _g * (-3.2 if _at < 3.2 else lerpf(-3.2, 4.0, smoothstep(3.2, 3.45, _at)) - 9.0 * smoothstep(3.7, 4.4, _at)), _but.z))
			_cap = Vector3.UP
			_gueule = 1.0 if _at < 3.35 else 0.0
			if _at < 3.2:
				var j := victime()
				var d := _but - j.global_position
				d.y = 0.0
				if d.length() < 13.0 * _z and d.length() > 0.6 and j.has_method("attirer"):
					j.attirer(d.normalized() * lerpf(15.0, 6.0, d.length() / (13.0 * _z)) * dt * _l)
				if fmod(_at, 0.3) < dt * 1.2:
					Vfx.onde(get_parent(), _but + Vector3.UP * 0.2, sable, (13.0 - fmod(_at, 1.2) * 8.0) * _z, 0.4)
					Vfx.gerbe(get_parent(), Danger.au_sol(_but + Vector3(cos(_t * 3.0), 0, sin(_t * 3.0)) * 6.0 * _z), "poussiere", 14, 1.4 * _z)
			if _at > 4.4:
				_nouvelle("ronde")
		"repos":
			# échoué sur le sable, il se tortille
			if _passe(0.0):
				_but = Danger.au_sol(h + (global_position - h).slide(Vector3.UP).normalized() * 8.0 * _g)
				_choc_sol(_but, 4.0)
				_dir = (h - _but).slide(Vector3.UP).normalized().rotated(Vector3.UP, 1.2)
				_piste.clear()
				for k in 110:
					var q := _but + (_dir.cross(Vector3.UP) * sin(k * 0.12) * 1.8 - _dir * k * 0.35) * _g
					_piste.append(Danger.au_sol(q) + Vector3.UP * (1.1 - smoothstep(0.75, 1.0, k / 110.0) * 6.0) * _g)
				global_position = _piste[0]
			_bas = 1.1
			_avancer_tete(dt, Danger.au_sol(global_position + _dir.rotated(Vector3.UP, sin(_t * 2.0) * 0.9) * 6.0 * _g) + Vector3.UP * 1.1 * _g, 2.2, 2.5)
			_gueule = 0.4 + 0.4 * sin(_t * 5.0)
			if _at > (3.4 if fureur else 4.6):
				_nouvelle("ronde")


# ---------------------------------------------------------------- fin

## Il tombe, puis explose de la queue à la tête
func _agonie(dt: float) -> void:
	_fin_t += dt
	if _faisceau:
		_faisceau.visible = false
	_regard = Vector3.INF
	_gueule = 0.8
	var sol := Danger.sol(global_position.x, global_position.z) + 1.6 * _g
	if _fin_t < 1.6:
		_bas = 1.6
		_cap = (_cap + Vector3.DOWN * dt * 2.0).normalized() if global_position.y > sol + _g else _cap.slide(Vector3.UP).normalized()
		_allure = move_toward(_allure, 9.0 if global_position.y > sol + _g else 0.0, dt * 14.0)
		_poser_tete(global_position + (_cap * _allure * dt + Vector3.DOWN * dt * 6.0) * _g)
	_enfiler()
	if _fin_t > 0.9:
		var reste := int(_anneaux.size() * (1.0 - (_fin_t - 0.9) / 2.2))
		for i in range(maxi(reste, 0), _anneaux.size()):
			if _anneaux[i].visible:
				if espece == "dragon":
					for m in _anneaux[i].find_children("*", "MeshInstance3D", true, false):
						Automate.debris(get_parent(), m, _anneaux[i].global_position + Vector3.DOWN, Vector3.UP * 6.0, 4.0, 4.0)
				_anneaux[i].visible = false
				Vfx.boule(get_parent(), _anneaux[i].global_position, fiche.couleur, 1.9 * _g, 0.35)
				Vfx.gerbe(get_parent(), _anneaux[i].global_position, "fumee", 8, 1.2 * _g)
				if i % 2 == 0:
					Bruits.jouer(self, "impact", _anneaux[i].global_position, randf_range(0.7, 1.2))
		for x in _pattes:
			if not _anneaux[x[1]].visible:
				(x[0] as Node3D).visible = false
				for q in _ailes:
					if x[1] < 6:
						(q[0] as Node3D).visible = false
				if _perle and x[1] < 6:
					_perle.visible = false
	if _fin_t > 3.2:
		set_physics_process(false)
		_butin()
		queue_free()
