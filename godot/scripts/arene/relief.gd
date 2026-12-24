class_name Relief
extends RefCounted
## Ce qui dépasse autour d'une arène : à quelle altitude un dragon doit voler pour que son corps ne touche aucun bâtiment.
## On sonde le décor une fois, à l'entrée ; chaque toit est élargi de la largeur du corps, puis entouré d'une pente douce :
## en restant au-dessus de plancher(), la tête monte et redescend à temps, et tout le corps, qui suit le même chemin, passe aussi.

const CASE := 10.0
const MOITIE := 72                       # cases de chaque côté du centre
const N := MOITIE * 2 + 1
const PENTE := 0.8                       # mètres gagnés par mètre parcouru

var centre := Vector3.ZERO
var toits := PackedFloat32Array()        # altitude brute de ce qui est là
var _h := PackedFloat32Array()           # vol normal : de loin, il a déjà pris de la hauteur
var _p := PackedFloat32Array()           # au plus près, pour frapper : le corps passe tout juste


## large : demi-largeur du corps ; haut : place à garder au-dessus des toits ; sauf : rayon laissé libre autour du centre (l'arène elle-même)
func sonder(monde: World3D, c: Vector3, large: float, haut: float, sauf: float, exclus: Array[RID] = []) -> void:
	centre = c
	toits.resize(N * N)
	var e := monde.direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()      # une case entière à la fois : ni mât ni édicule ne passe entre deux sondes
	var f := BoxShape3D.new()
	f.size = Vector3(CASE, 1.0, CASE)
	q.shape = f
	q.motion = Vector3.DOWN * 660.0
	q.collision_mask = 1
	q.exclude = exclus
	for j in N:
		for i in N:
			var p := c + Vector3((i - MOITIE) * CASE, 0, (j - MOITIE) * CASE)
			var y := c.y - 260.0
			if absf(p.x - c.x) > sauf or absf(p.z - c.z) > sauf:
				q.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, c.y + 400.0, p.z))
				y = c.y + 400.0 - 660.0 * e.cast_motion(q)[1]
			toits[j * N + i] = y
	_h = _champ(large, haut, PENTE)
	_p = _champ(large - 8.0, haut - 4.0, 2.2)


func _champ(large: float, haut: float, pente: float) -> PackedFloat32Array:
	var k := int(ceil(large / CASE))
	var t := _plus_haut(_plus_haut(toits, k, 1), k, N)      # élargir : le plus haut toit à portée du corps
	for i in t.size():
		t[i] += haut
	_pentes(t, pente * CASE)
	_adoucir(t)
	_adoucir(t)
	return t


func _plus_haut(t: PackedFloat32Array, k: int, pas: int) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(t.size())
	for j in N:
		for i in N:
			var ici := i if pas == 1 else j
			var m := -INF
			var o := j * N + i
			for d in range(maxi(-k, -ici), mini(k, N - 1 - ici) + 1):
				m = maxf(m, t[o + d * pas])
			s[o] = m
	return s


## Deux passes suffisent pour que rien ne monte plus vite que PENTE
static func _pentes(t: PackedFloat32Array, d1: float) -> void:
	var d2 := d1 * sqrt(2.0)
	for passe in 2:
		var s := 1 if passe == 0 else -1
		for jj in N:
			var j := jj if s == 1 else N - 1 - jj
			for ii in N:
				var i := ii if s == 1 else N - 1 - ii
				var o := j * N + i
				var m := t[o]
				var a := i - s >= 0 and i - s < N
				var b := j - s >= 0 and j - s < N
				if a:
					m = maxf(m, t[o - s] - d1)
				if b:
					m = maxf(m, t[o - s * N] - d1)
					if a:
						m = maxf(m, t[o - s * N - s] - d2)
					if i + s >= 0 and i + s < N:
						m = maxf(m, t[o - s * N + s] - d2)
				t[o] = m


static func _adoucir(s: PackedFloat32Array) -> void:
	var t := s.duplicate()
	for j in range(1, N - 1):
		for i in range(1, N - 1):
			var o := j * N + i
			s[o] = maxf(t[o], (t[o] * 2.0 + t[o - 1] + t[o + 1] + t[o - N] + t[o + N]) / 6.0)


## Le plus bas que la ligne du dos puisse passer au-dessus de (x, z)
func plancher(x: float, z: float, serre := false) -> float:
	var u := (x - centre.x) / CASE + MOITIE
	var v := (z - centre.z) / CASE + MOITIE
	if u < 0.0 or v < 0.0 or u >= N - 1.0 or v >= N - 1.0:
		u = clampf(u, 0.0, N - 1.001)
		v = clampf(v, 0.0, N - 1.001)
	var i := int(u)
	var j := int(v)
	var o := j * N + i
	var h := _p if serre else _h
	return lerpf(lerpf(h[o], h[o + 1], u - i), lerpf(h[o + N], h[o + N + 1], u - i), v - j)
