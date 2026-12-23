class_name Circulation
extends Node3D
## Les véhicules volants : deux sens par avenue, des voies qui coupent la ville au-dessus des rues, et des voies express entre
## les tours. Quelques autobus passent bas et lentement : on peut atterrir sur leur toit et se laisser porter.
## Personne ne traverse rien : une fois la ville posée, chaque voie est balayée et monte au-dessus de ce qui la coupe ;
## tous les véhicules d'une voie roulent à la même allure, et les voies qui se croisent sont étagées.

const PEINTS := ["taxi", "sport", "bus", "camion"]
const LAQUES := [Color(0.62, 0.36, 0.02), Color(0.03, 0.035, 0.045), Color(0.42, 0.44, 0.47), Color(0.34, 0.02, 0.025), Color(0.02, 0.06, 0.2), Color(0.55, 0.55, 0.53), Color(0.09, 0.02, 0.16), Color(0.01, 0.16, 0.18)]
const L := Cite.RANGS * Cite.PAS + 420.0  # longueur d'une voie d'avenue
const CX := 760.0                        # demi-longueur d'une voie en travers

var bus: Array = []                      # [corps, voie, distance]
var _voies: Array = []                   # [type, axe, hauteur, sens, vitesse, détours en hauteur]
var _v: Array = []                       # [multimesh, rang, voie, distance, roulis]
var _t := 0.0
var regle := false                       # les détours sont calculés
const PAS_D := 6.0                       # pas des détours
var _toit := PackedFloat32Array()        # profil adouci des avenues


func construire(rng: RandomNumberGenerator) -> void:
	Cite.niveaux()
	# la pente, lissée : on ne vole pas en épousant chaque marche
	for k in int(L / 8.0) + 2:
		var z := 160.0 - k * 8.0
		var s := 0.0
		for d in range(-5, 6):
			s += Cite.pente(z + d * 9.0)
		_toit.append(s / 11.0)
	for a in Cite.AVENUES.size():
		var x: float = Cite.AVENUES[a][0]
		var e := 3.4 if a != 3 else 7.0
		_voies.append([0, x + e, 13.5, 1.0, 21.0])
		_voies.append([0, x - e, 17.5, -1.0, 19.0])
		if a % 2:
			_voies.append([0, x + e * 0.6, 44.0, 1.0, 38.0])
			_voies.append([0, x - e * 0.6, 52.0, -1.0, 34.0])
	for r in range(1, Cite.RANGS + 1):
		_voies.append([1, -r * Cite.PAS - 5.0, 31.0 + (r % 3) * 2.5, 1.0 if r % 2 else -1.0, 24.0])
		if r % 3 == 0:
			_voies.append([1, -r * Cite.PAS - 11.0, 66.0 + r * 1.5, -1.0 if r % 2 else 1.0, 42.0])
	for v in _voies:
		v.append(PackedFloat32Array())
	var lots := {}
	for v in _voies.size():
		var n := 9 if _voies[v][0] == 0 else 8
		var long := L if _voies[v][0] == 0 else CX * 2.0
		var d0 := rng.randf() * long
		for k in n:
			var d := d0 + long / n * (k + rng.randf_range(-0.36, 0.36))
			var h := rng.randf()
			var nom: String = "taxi" if h < 0.42 else ("sport" if h < 0.68 else ("bus" if h < 0.84 else "camion"))
			if not lots.has(nom):
				lots[nom] = []
			lots[nom].append([v, fposmod(d, long), rng.randf() * TAU])
	for nom in lots:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = Matieres.modele(nom)[0]
		mm.instance_count = lots[nom].size()
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.custom_aabb = AABB(Vector3(-900, -450, -1800), Vector3(1800, 750, 2200))
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		for i in lots[nom].size():
			var q: Array = lots[nom][i]
			mm.set_instance_color(i, LAQUES[rng.randi() % LAQUES.size()] if nom != "bus" else [Color(0.02, 0.09, 0.3), Color(0.35, 0.03, 0.03), Color(0.5, 0.5, 0.5)][i % 3])
			_v.append([mm, i, q[0], q[1], q[2]])
	# autobus que l'on peut prendre
	for k in 8:
		var a: int = [1, 2, 3, 3, 4, 5, 2, 4][k]
		var c := AnimatableBody3D.new()
		c.sync_to_physics = false
		var mi := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = Matieres.modele("bus")[0]
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D.IDENTITY)
		mm.set_instance_color(0, [Color(0.02, 0.09, 0.3), Color(0.4, 0.2, 0.02)][k % 2])
		mi.multimesh = mm
		c.add_child(mi)
		var f := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(2.7, 2.9, 12.4)
		f.shape = b
		f.position.y = 1.76
		c.add_child(f)
		var o := SpotLight3D.new()
		o.position = Vector3(0, 0.9, 6.6)
		o.rotation = Vector3(-0.35, PI, 0)
		o.light_color = Color(0.85, 0.92, 1.0)
		o.light_energy = 22.0
		o.spot_range = 26.0
		o.spot_angle = 34.0
		o.distance_fade_enabled = true
		o.distance_fade_begin = 90.0
		o.distance_fade_length = 40.0
		c.add_child(o)
		add_child(c)
		bus.append([c, [0, float(Cite.AVENUES[a][0]) + (0.0 if a in [1, 5] else (8.0 if a == 3 else 3.6) * (1.0 if k % 2 == 0 else -1.0)), 5.2, 1.0 if k % 2 == 0 else -1.0, 9.0, PackedFloat32Array()], k * L / 8.0])
	rouler(0.0)
	_regler()


static func longueur(v: Array) -> float:
	return L if v[0] == 0 else CX * 2.0


## Balaye chaque voie au gabarit d'un autobus et relève celles que la ville coupe (deux voies par image : pas d'à-coup)
func _regler() -> void:
	for i in 2:
		await get_tree().physics_frame
	var q := PhysicsShapeQueryParameters3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(3.8, 4.4, 14.5)
	q.shape = b
	var corps: Array[RID] = []
	for x in bus:
		corps.append((x[0] as AnimatableBody3D).get_rid())
	q.exclude = corps
	q.collision_mask = 1
	var n := 0
	for v in _voies + bus.map(func(x: Array) -> Array: return x[1]):
		_detour(v, q)
		n += 1
		if n % 2 == 0:
			await get_tree().physics_frame
	regle = true


func _detour(v: Array, q: PhysicsShapeQueryParameters3D) -> void:
	var es := get_world_3d().direct_space_state
	var n := int(longueur(v) / PAS_D) + 2
	var brut := PackedFloat32Array()
	brut.resize(n)
	for passe in 4:
		var touche := false
		for i in n:
			var r := _repere(v, minf(i * PAS_D, longueur(v)))
			var h := 0.0
			while h < 70.0:
				q.transform = global_transform * Transform3D(r.basis, r * Vector3(0, 1.8, 0) + Vector3.UP * h)
				if es.intersect_shape(q, 1).is_empty():
					break
				h += 1.5
			if h > 0.0:
				touche = true
				brut[i] = (float(v[5][i]) if v[5].size() else 0.0) + h
		if not touche:
			return
		# rampe douce avant et après l'obstacle, puis arrondie
		var haut := PackedFloat32Array()
		haut.resize(n)
		for i in n:
			for j in range(maxi(i - 40, 0), mini(i + 41, n)):
				haut[i] = maxf(haut[i], brut[j] - maxf(absf(i - j) - 3.0, 0.0) * PAS_D * 0.22)
		var doux := PackedFloat32Array()
		doux.resize(n)
		for i in n:
			var s := 0.0
			for j in range(-3, 4):
				s += haut[clampi(i + j, 0, n - 1)]
			doux[i] = s / 7.0
		v[5] = doux


func _y(z: float) -> float:
	var t := clampf((160.0 - z) / 8.0, 0.0, _toit.size() - 1.001)
	return lerpf(_toit[int(t)], _toit[int(t) + 1], t - int(t))


## Point d'une voie, détours compris
func _point(v: Array, d: float) -> Vector3:
	var lev: PackedFloat32Array = v[5]
	var h: float = v[2]
	if lev.size():
		var u := clampf(d / PAS_D, 0.0, lev.size() - 1.001)
		h += lerpf(lev[int(u)], lev[int(u) + 1], u - int(u))
	if v[0] == 1:
		return Vector3((-CX + d) * float(v[3]), _y(v[1]) + h, v[1])
	var z: float = 160.0 - d if v[3] > 0.0 else 160.0 - L + d
	return Vector3(v[1], _y(z) + h, z)


## Repère d'un véhicule sur sa voie ; l'avant du modèle est +Z
func _repere(v: Array, d: float) -> Transform3D:
	var av := (_point(v, d + 7.0) - _point(v, d - 7.0)).normalized()
	var x := Vector3.UP.cross(av).normalized()
	return Transform3D(Basis(x, av.cross(x), av), _point(v, d))


func rouler(dt: float) -> void:
	_t += dt
	for q in _v:
		var v: Array = _voies[q[2]]
		var long := longueur(v)
		q[3] = fposmod(q[3] + v[4] * dt, long)
		var r := _repere(v, q[3])
		r.origin.y += sin(_t * 0.9 + q[4]) * 0.2
		# au bout de sa voie, un véhicule s'efface au lieu de disparaître d'un coup
		var e := smoothstep(0.0, 40.0, minf(q[3], long - q[3]))
		r.basis = r.basis * Basis(Vector3(0, 0, 1), sin(_t * 0.7 + q[4] * 2.0) * 0.025) * Basis.from_scale(Vector3.ONE * maxf(e, 0.001))
		(q[0] as MultiMesh).set_instance_transform(q[1], r)


## Les autobus que l'on peut prendre bougent au rythme de la physique : ils emportent qui se tient dessus
func porter(dt: float) -> void:
	for b in bus:
		b[2] = fposmod(b[2] + 9.0 * dt, L)
		(b[0] as AnimatableBody3D).transform = _repere(b[1], b[2])
