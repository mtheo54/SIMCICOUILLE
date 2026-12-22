class_name Piste
extends RefCounted
## La grande descente du monde à l'envers : une route qui ne fait que descendre, dessinée tronçon par tronçon, puis
## échantillonnée tous les 3 m. Chaque échantillon a son repère (avant, droite, haut) : tout le reste s'y accroche
## (parapets, barres, tremplins, peintures, circulation, monorail, câbles).

const PAS := 3.0
const LARGE := 8.0                       # demi-largeur
const LIEN := 30                         # échantillons par tronçon de collision (90 m)
var n := 0
var pos := PackedVector3Array()
var avant := PackedVector3Array()
var droite := PackedVector3Array()
var haut := PackedVector3Array()
var courbe := PackedFloat32Array()       # radians par mètre (+ : à gauche)
var creux := PackedFloat32Array()
var pente := PackedFloat32Array()
var vrille := PackedFloat32Array()       # tour de la route sur elle-même, cumulé (radians)
var cote := PackedVector3Array()         # la droite, sans dévers ni vrille (circulation, monorail)
var longueur := 0.0
var debuts := PackedFloat32Array()       # où commence chaque biome
var quartier := PackedInt32Array()       # biome de chaque échantillon
## sauts : [distance du bord, longueur du vide] ; élans : [distance, place en travers] ; barres : [début, fin, place]
var sauts: Array = []
var elans: Array = []
var barres: Array = []
var passages := PackedFloat32Array()


func _init() -> void:
	var c0 := PackedFloat32Array()
	var p0 := PackedFloat32Array()
	var h0 := PackedFloat32Array()
	var v0 := PackedFloat32Array()
	for b in Biomes.LISTE.size():
		var bio: Dictionary = Biomes.LISTE[b]
		var d0 := c0.size() * PAS
		debuts.append(d0)
		passages.append(maxf(d0, 30.0))
		for v in bio.sauts:
			sauts.append([d0 + float(v[0]), float(v[1])])
		for v in bio.elans:
			elans.append([d0 + float(v[0]), float(v[1])])
		for v in bio.barres:
			barres.append([d0 + float(v[0]), d0 + float(v[1]), float(v[2])])
		for t in bio.trace:
			_ajouter(t, b, c0, p0, h0, v0)
	n = c0.size()
	courbe = _lisser(c0, 6)
	pente = _lisser(p0, 6)
	creux = _lisser(h0, 7)
	v0 = _lisser(v0, 5)
	var vr := 0.0
	var cap := 0.0
	var p := Vector3.ZERO
	for i in n:
		var a := Vector3(-sin(cap), -pente[i], -cos(cap)).normalized()
		pos.append(p)
		avant.append(a)
		var d := a.cross(Vector3.UP).normalized()
		var h := d.cross(a)
		var roulis := clampf(courbe[i] * 17.0, -0.3, 0.3) * (1.0 - creux[i] * 0.7)
		h = h.rotated(a, -roulis - vr)           # le virage est relevé vers l'extérieur
		vrille.append(vr)
		vr += v0[i]
		cote.append(d)
		haut.append(h)
		droite.append(a.cross(h).normalized())
		p += Vector3(-sin(cap), -pente[i], -cos(cap)) * PAS
		cap += courbe[i] * PAS
	longueur = (n - 1) * PAS


func _ajouter(t: Array, b: int, c0: PackedFloat32Array, p0: PackedFloat32Array, h0: PackedFloat32Array, v0: PackedFloat32Array) -> void:
	var k := roundi(float(t[0]) / PAS)
	for i in k:
		c0.append(deg_to_rad(float(t[1])) / (k * PAS))
		p0.append(float(t[2]))
		h0.append(float(t[3]))
		v0.append(deg_to_rad(float(t[4])) / k if t.size() > 4 else 0.0)
		quartier.append(b)


## Mélange de biomes à la distance s : [biome, voisin, part du voisin] (fondu de 90 m autour de chaque frontière)
func melange(s: float) -> Array:
	var b := quartier[clampi(int(s / PAS), 0, n - 1)]
	var avant_ := s - debuts[b]
	if b > 0 and avant_ < 45.0:
		return [b, b - 1, 0.5 - avant_ / 90.0]
	if b + 1 < debuts.size() and debuts[b + 1] - s < 45.0:
		return [b, b + 1, 0.5 - (debuts[b + 1] - s) / 90.0]
	return [b, b, 0.0]


static func _lisser(v: PackedFloat32Array, r: int) -> PackedFloat32Array:
	for passe in 2:
		var o := PackedFloat32Array()
		for i in v.size():
			var s := 0.0
			for k in range(-r, r + 1):
				s += v[clampi(i + k, 0, v.size() - 1)]
			o.append(s / (2 * r + 1))
		v = o
	return v


## Repère à la distance s : [position, avant, droite, haut]
func repere(s: float) -> Array:
	var f := clampf(s / PAS, 0.0, n - 1.001)
	var i := int(f)
	var u := f - i
	return [pos[i].lerp(pos[i + 1], u), avant[i].lerp(avant[i + 1], u).normalized(), droite[i].lerp(droite[i + 1], u).normalized(), haut[i].lerp(haut[i + 1], u).normalized()]


## Le « haut » de la pesanteur sur la route : le vrai haut, tourné comme la route. La pente continue donc de tirer vers
## le bas de la piste, même tête en bas. x : écart à l'axe (en vrille, les bords montent ou descendent)
func haut_pesanteur(s: float, x := 0.0) -> Vector3:
	var f := clampf(s / PAS, 0.0, n - 1.001)
	var i := int(f)
	var dv := vrille[i + 1] - vrille[i]
	var v := vrille[i] + dv * (f - i)
	if absf(dv) < 0.00001 and absf(wrapf(v, -PI, PI)) < 0.001:
		return Vector3.UP
	var a := avant[i].lerp(avant[i + 1], f - i).normalized()
	return Vector3.UP.rotated(a, -v).rotated(cote[i].rotated(a, -v), atan(x * dv / PAS))


## Hauteur du profil en travers (u de −1 à 1)
func profil(u: float, c: float) -> float:
	return c * 4.4 * pow(absf(u), 2.6)


func point(s: float, u: float, dh := 0.0) -> Vector3:
	var r := repere(s)
	var c: float = creux[clampi(int(s / PAS), 0, n - 1)]
	return r[0] + r[2] * u * LARGE + r[3] * (profil(u, c) + dh)


func orientation(s: float) -> Basis:
	var r := repere(s)
	return Basis(r[2], r[3], -r[1])          # -Z : l'avant


## Distance le long de la piste du point le plus proche (recherche autour de « depuis », ou partout)
func proche(p: Vector3, depuis := -1.0) -> float:
	var i0 := 0
	var i1 := n - 1
	if depuis >= 0.0:
		i0 = maxi(int(depuis / PAS) - 14, 0)
		i1 = mini(int(depuis / PAS) + 22, n - 1)
	var d2 := INF
	var j := i0
	for i in range(i0, i1 + 1):
		var d := pos[i].distance_squared_to(p)
		if d < d2:
			d2 = d
			j = i
	return clampf((j + clampf((p - pos[j]).dot(avant[j]) / PAS, -0.5, 0.5)) * PAS, 0.0, longueur)


func dans_vide(s: float, marge := 0.0) -> bool:
	for v in sauts:
		if s > v[0] - marge and s < v[0] + v[1] + marge:
			return true
	return false


# ---------------------------------------------------------------- maillages

## Bande posée sur la route entre deux distances ; uv.x de 0 à 1 en travers, uv.y de 0 à 1 en long
func ruban(st: SurfaceTool, s0: float, s1: float, u0: float, u1: float, dh: float, cadre := Rect2(0, 0, 1, 1), montee := 0.0) -> void:
	var k := maxi(int(ceil((s1 - s0) / 1.5)), 1)
	var m := maxi(int(ceil(absf(u1 - u0) * 6.0)), 1)
	for i in k:
		for j in m:
			var q := []
			for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var a: float = (i + c.y) / k
				var b: float = (j + c.x) / m
				q.append([point(lerpf(s0, s1, a), lerpf(u0, u1, b), dh + montee * pow(a, 1.5)), cadre.position + cadre.size * Vector2(b, 1.0 - a)])
			for t in [0, 2, 1, 0, 3, 2]:
				st.set_uv(q[t][1])
				st.add_vertex(q[t][0])


## Rend [Mesh de la route (3 surfaces : chaussée, structure, néons), forme de collision] pour les échantillons i0..i1
func troncon(i0: int, i1: int) -> Array:
	var us := [-1.0, -0.86, -0.66, -0.4, 0.0, 0.4, 0.66, 0.86, 1.0]
	var route := SurfaceTool.new()
	var struct := SurfaceTool.new()
	var neon := SurfaceTool.new()
	for s in [route, struct, neon]:
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var coll := PackedVector3Array()
	var quad := func(st: SurfaceTool, a: Array, dur: bool) -> void:
		# a : 4 coins [point, normale, uv] dans le sens des aiguilles d'une montre vu de dehors
		for t in [0, 1, 2, 0, 2, 3]:
			st.set_normal(a[t][1])
			st.set_uv(a[t][2])
			st.add_vertex(a[t][0])
			if dur:
				coll.append(a[t][0])
	for i in range(i0, i1):
		if dans_vide((i + 0.5) * PAS):
			continue
		var bout0 := dans_vide((i - 0.5) * PAS)
		var bout1 := dans_vide((i + 1.5) * PAS)
		var prof := []
		for k in 2:
			var j := i + k
			var ligne := []
			for u in us:
				var y := profil(u, creux[j])
				var dy := (profil(minf(u + 0.02, 1.0), creux[j]) - profil(maxf(u - 0.02, -1.0), creux[j])) / (0.04 * LARGE)
				ligne.append([pos[j] + droite[j] * u * LARGE + haut[j] * y, (haut[j] - droite[j] * dy).normalized(), Vector2(u * LARGE, j * PAS)])
			prof.append(ligne)
		for q in us.size() - 1:
			quad.call(route, [prof[0][q], prof[1][q], prof[1][q + 1], prof[0][q + 1]], true)
		# parapets, dessous, néons
		for c in [-1.0, 1.0]:
			var a := []
			for k in 2:
				var j := i + k
				var o: Vector3 = pos[j] + droite[j] * c * LARGE + haut[j] * profil(1.0, creux[j])
				var d: Vector3 = droite[j] * c
				var h := haut[j]
				a.append([o, o + h * 0.5, o + d * 0.5 + h * 0.5, o + d * 0.7 - h * 1.3, pos[j] + d * LARGE * 0.55 - h * 2.0, d, h])
			var faces := [[0, 1, -1.0, 5], [1, 2, 1.0, 6], [2, 3, 1.0, 5], [3, 4, -1.0, 6]]
			for f in faces:
				var nn: Vector3 = a[0][f[3]] * f[2]
				var v := [[a[0][f[0]], nn, Vector2.ZERO], [a[0][f[1]], nn, Vector2.ZERO], [a[1][f[1]], nn, Vector2.ZERO], [a[1][f[0]], nn, Vector2.ZERO]]
				if c < 0.0:
					v.reverse()
				quad.call(struct, v, f[0] != 3)
			# tube de néon sur le parapet (il se glisse) et filet sous la route
			for z in [[1, 0.25, 0.1, 0.07], [3, -0.02, 0.0, 0.1]]:
				var e: float = z[3]
				var m := []
				for k in 2:
					m.append(a[k][z[0]] + a[k][5] * z[1] + a[k][6] * z[2])
				for f in 4:
					var w := []
					for k in 2:
						var x: Vector3 = a[k][5]
						var y: Vector3 = a[k][6]
						var co := [x + y, x - y, -x - y, -x + y]
						w.append([m[k] + co[f] * e, m[k] + co[(f + 1) % 4] * e])
					var nn: Vector3 = [a[0][5], -a[0][6], -a[0][5], a[0][6]][f]
					var v := [[w[0][0], nn, Vector2(c, i * PAS)], [w[1][0], nn, Vector2(c, (i + 1) * PAS)], [w[1][1], nn, Vector2(c, (i + 1) * PAS)], [w[0][1], nn, Vector2(c, i * PAS)]]
					if c > 0.0:
						v.reverse()
					quad.call(neon, v, false)
		# dessous plat
		var b := []
		for k in 2:
			var j := i + k
			for c in [-1.0, 1.0]:
				b.append([pos[j] + droite[j] * c * LARGE * 0.55 - haut[j] * 2.0, -haut[j], Vector2.ZERO])
		quad.call(struct, [b[0], b[1], b[3], b[2]], false)
		# tranche de la route au bord d'un saut
		for bord in [[bout0, 0, -1.0], [bout1, 1, 1.0]]:
			if bord[0]:
				var j: int = i + bord[1]
				var nn: Vector3 = avant[j] * bord[2]
				var v := []
				for e in [[-1.0, 0.0], [1.0, 0.0], [0.55, -2.0], [-0.55, -2.0]]:
					v.append([pos[j] + droite[j] * e[0] * (LARGE + 0.6) + haut[j] * e[1], nn, Vector2.ZERO])
				if bord[2] > 0.0:
					v.reverse()
				quad.call(struct, v, true)
	var m := ArrayMesh.new()
	for s in [route, struct, neon]:
		s.commit(m)
	var forme := ConcavePolygonShape3D.new()
	forme.backface_collision = true
	forme.set_faces(coll)
	return [m, forme]


## Barres à glisser sur les parapets : une tous les 6 m, bout à bout
func barres_parapets() -> Array:
	var r := []
	for i in range(0, n - 2, 2):
		var s := i * PAS
		if dans_vide(s, 0.1) or dans_vide(s + 2.0 * PAS, 0.1):
			continue
		for c in [-1.0, 1.0]:
			var q := []
			for k in [i, i + 2]:
				q.append(pos[k] + droite[k] * c * (LARGE + 0.25) + haut[k] * (profil(1.0, creux[k]) + 0.67))
			r.append(q)
	return r
