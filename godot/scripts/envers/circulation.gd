class_name Circulation
extends Node3D
## Les véhicules volants : deux sens par avenue, des voies qui coupent la ville au-dessus des rues, et des voies express entre
## les tours. Quelques autobus passent bas et lentement : on peut atterrir sur leur toit et se laisser porter.

const PEINTS := ["taxi", "sport", "bus", "camion"]
const LAQUES := [Color(0.62, 0.36, 0.02), Color(0.03, 0.035, 0.045), Color(0.42, 0.44, 0.47), Color(0.34, 0.02, 0.025), Color(0.02, 0.06, 0.2), Color(0.55, 0.55, 0.53), Color(0.09, 0.02, 0.16), Color(0.01, 0.16, 0.18)]
const L := Cite.RANGS * Cite.PAS + 420.0  # longueur d'une voie d'avenue
const CX := 760.0                        # demi-longueur d'une voie en travers

var bus: Array = []                      # [corps, voie, distance]
var _voies: Array = []                   # [type, axe, hauteur, sens, vitesse]
var _v: Array = []                       # [multimesh, rang, voie, distance, vitesse, roulis]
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
		_voies.append([1, -r * Cite.PAS - 5.0, 24.0 + (r % 3) * 5.0, 1.0 if r % 2 else -1.0, 24.0])
		if r % 3 == 0:
			_voies.append([1, -r * Cite.PAS - 11.0, 66.0 + r * 1.5, -1.0 if r % 2 else 1.0, 42.0])
	var lots := {}
	for v in _voies.size():
		var n := 9 if _voies[v][0] == 0 else 8
		var long := L if _voies[v][0] == 0 else CX * 2.0
		var d := rng.randf() * 40.0
		for k in n:
			d += long / n * rng.randf_range(0.6, 1.4)
			var h := rng.randf()
			var nom: String = "taxi" if h < 0.42 else ("sport" if h < 0.68 else ("bus" if h < 0.84 else "camion"))
			if not lots.has(nom):
				lots[nom] = []
			lots[nom].append([v, fposmod(d, long), rng.randf_range(0.88, 1.12), rng.randf() * TAU])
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
			_v.append([mm, i, q[0], q[1], q[2], q[3]])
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
		bus.append([c, [0, float(Cite.AVENUES[a][0]) + (0.0 if a != 3 else (8.0 if k == 2 else -8.0)), 5.2, 1.0 if k % 2 == 0 else -1.0, 9.0], k * L / 8.0])
	rouler(0.0)


func _y(z: float) -> float:
	var t := clampf((160.0 - z) / 8.0, 0.0, _toit.size() - 1.001)
	return lerpf(_toit[int(t)], _toit[int(t) + 1], t - int(t))


## Repère d'un véhicule sur sa voie ; l'avant du modèle est +Z
func _repere(v: Array, d: float) -> Transform3D:
	if v[0] == 0:
		var z: float = 160.0 - d if v[3] > 0.0 else 160.0 - L + d
		var dz: float = -v[3]
		var y := _y(z)
		var av := Vector3(0, (_y(z + dz * 7.0) - _y(z - dz * 7.0)) / 14.0, dz).normalized()
		var x := Vector3.UP.cross(av).normalized()
		return Transform3D(Basis(x, av.cross(x), av), Vector3(v[1], y + float(v[2]), z))
	var px: float = (-CX + d) * v[3]
	return Transform3D(Basis(Vector3.UP, PI * 0.5 * v[3]), Vector3(px, Cite.pente(v[1]) + float(v[2]), v[1]))


func rouler(dt: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for q in _v:
		var v: Array = _voies[q[2]]
		q[3] = fposmod(q[3] + v[4] * q[4] * dt, L if v[0] == 0 else CX * 2.0)
		var r := _repere(v, q[3])
		r.origin.y += sin(t * 0.9 + q[5]) * 0.25
		r.basis = r.basis * Basis(Vector3(0, 0, 1), sin(t * 0.7 + q[5] * 2.0) * 0.03)
		(q[0] as MultiMesh).set_instance_transform(q[1], r)


## Les autobus que l'on peut prendre bougent au rythme de la physique : ils emportent qui se tient dessus
func porter(dt: float) -> void:
	for b in bus:
		b[2] = fposmod(b[2] + 9.0 * dt, L)
		(b[0] as AnimatableBody3D).transform = _repere(b[1], b[2])
