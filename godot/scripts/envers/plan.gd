class_name Plan
extends RefCounted
## Le plan de la ville du dessous : deux kilomètres de pente, sept quartiers tournés chacun à sa façon, et entre eux de la vraie
## nature (six biomes), reliés par des routes qui serpentent. Tout est calculé une fois, sur plusieurs cœurs, puis lu par Cite,
## Nature, Danger, les robots, la carte. Repère : l'ascenseur du haut est près de l'origine, y = 0, et tout descend vers -Z.

const COIN := Vector2(-1000.0, -1560.0)
const NX := 401
const NZ := 373
const PAS := 5.0                         # maille du terrain

const RANG := 64.0                       # d'une rue à l'autre dans un quartier
const RUE := 16.0
const ILOT := 48.0
const BORD := 0.16
const LARGES := [[-200.0, 16.0, 3.4], [-136.0, 16.0, 3.4], [-71.0, 18.0, 3.8], [0.0, 28.0, 4.2], [71.0, 18.0, 3.8], [136.0, 16.0, 3.4], [200.0, 16.0, 3.4]]
const ETROITES := [[-136.0, 16.0, 3.4], [-71.0, 18.0, 3.8], [0.0, 28.0, 4.2], [71.0, 18.0, 3.8], [136.0, 16.0, 3.4]]

## quartiers bâtis : [milieu de la rue du haut (x, z), cap en degrés (+ : tourne vers la gauche), altitude, avenues, hauteur perdue à chaque rang]
const VILLES := [
	[Vector2(0, 0), 0.0, 0.0, LARGES, [10.0, 13.0, 9.0, 15.0, 11.0, 12.0]],
	[Vector2(-492, -201), 40.0, -32.0, ETROITES, [12.0, 10.0, 14.0, 9.0, 13.0]],
	[Vector2(514, -282), -35.0, -42.0, ETROITES, [11.0, 14.0, 9.0, 13.0, 10.0]],
	[Vector2(-145, -801), -80.0, -105.0, ETROITES, [12.0, 10.0, 14.0, 11.0, 9.0]],
	[Vector2(-495, -779), 25.0, -122.0, ETROITES, [12.0, 9.0, 13.0, 10.0, 14.0, 11.0]],
	[Vector2(543, -962), -20.0, -150.0, ETROITES, [13.0, 9.0, 14.0, 10.0, 12.0]],
	[Vector2(0, -1290), 0.0, -212.0, ETROITES, [12.0, 11.0]],
]
## tous les lieux, quartiers puis biomes : [niveau des robots, nom, sous-titre, couleur, lumière des rues, brume, densité, nuages, ambiante]
const LIEUX := [
	[3, "CENTRE NÉON", "TOURS, ÉCRANS ET PLUIE", Color(0.25, 0.88, 1.0), Color(0.72, 0.84, 1.0), Color(0.05, 0.07, 0.2), 0.0024, Color(0.2, 0.15, 0.5), Color(0.2, 0.26, 0.6)],
	[5, "VIEUX QUARTIER", "LANTERNES ET TUILES", Color(1.0, 0.45, 0.2), Color(1.0, 0.62, 0.32), Color(0.1, 0.055, 0.12), 0.003, Color(0.34, 0.14, 0.3), Color(0.32, 0.2, 0.42)],
	[6, "JARDINS NOYÉS", "LA MOUSSE A GAGNÉ", Color(0.4, 1.0, 0.65), Color(0.72, 1.0, 0.82), Color(0.03, 0.1, 0.11), 0.004, Color(0.09, 0.24, 0.3), Color(0.12, 0.34, 0.36)],
	[9, "LES ATELIERS", "FORGES ET CONTENEURS", Color(1.0, 0.6, 0.15), Color(1.0, 0.7, 0.36), Color(0.12, 0.065, 0.04), 0.0036, Color(0.42, 0.18, 0.1), Color(0.34, 0.22, 0.24)],
	[10, "LES BAS-FONDS", "TÔLE, BOUE ET NÉONS MORTS", Color(0.85, 0.95, 0.3), Color(0.95, 0.95, 0.52), Color(0.075, 0.08, 0.045), 0.0046, Color(0.26, 0.26, 0.12), Color(0.27, 0.29, 0.24)],
	[12, "QUARTIER GELÉ", "IL NEIGE SOUS LA TERRE", Color(0.75, 0.9, 1.0), Color(0.8, 0.9, 1.0), Color(0.11, 0.15, 0.24), 0.0038, Color(0.24, 0.3, 0.52), Color(0.34, 0.42, 0.7)],
	[12, "LE BELVÉDÈRE", "AU BORD DU VIDE", Color(0.7, 0.4, 1.0), Color(0.75, 0.7, 1.0), Color(0.055, 0.05, 0.19), 0.002, Color(0.24, 0.14, 0.52), Color(0.26, 0.24, 0.64)],
	[7, "LE BOIS LUISANT", "LES CHAMPIGNONS ÉCLAIRENT LE CHEMIN", Color(0.3, 1.0, 0.8), Color(0.5, 1.0, 0.85), Color(0.02, 0.09, 0.13), 0.0044, Color(0.06, 0.24, 0.32), Color(0.12, 0.36, 0.46)],
	[4, "LES COLLINES AUX CERISIERS", "TERRASSES, PÉTALES ET PORTES ROUGES", Color(1.0, 0.55, 0.72), Color(1.0, 0.72, 0.5), Color(0.1, 0.06, 0.13), 0.0026, Color(0.36, 0.17, 0.36), Color(0.38, 0.27, 0.46)],
	[8, "LE CIMETIÈRE DES MACHINES", "ELLES NE SONT PAS TOUTES MORTES", Color(1.0, 0.5, 0.25), Color(1.0, 0.72, 0.42), Color(0.1, 0.075, 0.05), 0.0042, Color(0.32, 0.22, 0.13), Color(0.32, 0.27, 0.24)],
	[8, "LE CANYON DE ROUILLE", "ROCHE ROUGE ET VENT CHAUD", Color(1.0, 0.4, 0.2), Color(1.0, 0.6, 0.35), Color(0.14, 0.06, 0.045), 0.003, Color(0.46, 0.17, 0.11), Color(0.42, 0.25, 0.24)],
	[11, "LA TOUNDRA BLEUE", "GLACE VIVE ET SILENCE", Color(0.6, 0.85, 1.0), Color(0.7, 0.88, 1.0), Color(0.1, 0.15, 0.26), 0.0036, Color(0.22, 0.32, 0.56), Color(0.34, 0.45, 0.76)],
	[6, "LE CHAMP DE CRISTAL", "LA PIERRE CHANTE", Color(0.75, 0.45, 1.0), Color(0.72, 0.6, 1.0), Color(0.07, 0.045, 0.19), 0.003, Color(0.28, 0.13, 0.56), Color(0.29, 0.24, 0.66)],
]
const BOIS := 7
const CERISIERS := 8
const MACHINES := 9
const CANYON := 10
const TOUNDRA := 11
const CRISTAL := 12
const BIOMES := 6
## graines des biomes : la plus proche l'emporte, les lisières sont tordues par du bruit
const GRAINES := [[7, 330, -560], [7, 870, -700], [7, 410, -790], [7, 860, -430], [8, -330, -130], [8, -840, -170], [8, -330, -480], [8, -260, 200], [8, -900, -480], [9, -300, -700], [9, -880, -760], [9, -850, -1180], [9, -900, -1420],
	[10, -190, -1140], [10, -380, -1360], [10, 20, -560], [10, 120, -1140], [11, 900, -1080], [11, 390, -1180], [11, 720, -1430], [11, 400, -970], [12, 330, -90], [12, 850, -160], [12, 300, -1400], [12, 280, 210], [12, 300, -330]]

## routes : [départ, arrivée, points de passage] ; un bout est [quartier, côté, rang ou avenue] (g gauche, d droite, h haut, b bas)
const ROUTES := [
	[[0, "g", 2], [1, "h", 2], []],
	[[0, "d", 3], [2, "h", 2], []],
	[[0, "b", 3], [3, "d", 2], [Vector2(75, -510)]],
	[[1, "b", 2], [4, "h", 2], [Vector2(-745, -620)]],
	[[1, "d", 3], [3, "h", 2], [Vector2(-330, -640)]],
	[[2, "g", 3], [3, "b", 2], [Vector2(330, -700)]],
	[[2, "b", 2], [5, "h", 2], [Vector2(760, -770)]],
	[[3, "g", 3], [6, "h", 2], [Vector2(-75, -1130)]],
	[[4, "d", 4], [6, "g", 1], [Vector2(-330, -1230)]],
	[[5, "g", 3], [6, "d", 1], [Vector2(300, -1250)]],
	[[4, "d", 1], [3, "g", 1], [Vector2(-270, -1010)]],
	[[3, "b", 1], [5, "h", 1], [Vector2(310, -1010)]],
	[[6, "g", 2], [-1, "", 0], []],
	[[0, "g", 0], [1, "g", 1], [Vector2(-420, 80), Vector2(-760, 10), Vector2(-800, -110)]],
	[[0, "d", 1], [2, "d", 1], [Vector2(420, 40), Vector2(790, -70), Vector2(820, -200)]],
]
const JETEE := Vector2(-243, -1510)      # bout de la jetée de l'observatoire

static var alt := PackedFloat32Array()   # altitude du terrain
static var lieu := PackedByteArray()     # lieu de chaque point
static var pres := PackedByteArray()     # 1 + quartier à portée de ce point
static var poids: Array[PackedFloat32Array] = []   # part de chaque biome
static var rd := PackedFloat32Array()    # distance à l'axe de la route la plus proche
static var ry := PackedFloat32Array()    # altitude de cette route
static var routes: Array = []            # chacune : PackedVector3Array, un point tous les 4 m
static var niveaux: Array = []           # par quartier : altitude de chaque rue
static var pistes := {}                  # circuit → Piste
static var fait := false
static var _reperes: Array = []          # [cos, sin] de chaque quartier


# ================================================================ quartiers

static func _preparer() -> void:
	if not niveaux.is_empty():
		return
	for v in VILLES:
		var l := PackedFloat32Array([0.0])
		for c in v[4]:
			l.append(l[-1] - float(c))
		niveaux.append(l)
		_reperes.append([cos(deg_to_rad(v[1])), sin(deg_to_rad(v[1]))])


static func rangs(v: int) -> int:
	return (VILLES[v][4] as Array).size()


static func demi(v: int) -> float:
	return float(VILLES[v][3][-1][0]) + float(VILLES[v][3][-1][1]) * 0.5


static func fond(v: int) -> float:
	return rangs(v) * RANG + RUE


## Repère d'un quartier dans celui de la ville
static func repere(v: int) -> Transform3D:
	var o: Vector2 = VILLES[v][0]
	return Transform3D(Basis(Vector3.UP, deg_to_rad(VILLES[v][1])), Vector3(o.x, VILLES[v][2], o.y))


static func local(v: int, x: float, z: float) -> Vector2:
	_preparer()
	var o: Vector2 = VILLES[v][0]
	var c: float = _reperes[v][0]
	var s: float = _reperes[v][1]
	x -= o.x
	z -= o.y
	return Vector2(x * c - z * s, x * s + z * c)


## Point d'un quartier donné dans son repère : sol de l'avenue + h
static func en(v: int, lx: float, lz: float, h := 0.0) -> Vector3:
	return repere(v) * Vector3(lx, pente(v, lz) + h, lz)


## Altitude de la chaussée d'une avenue, dans le repère du quartier
static func pente(v: int, z: float) -> float:
	_preparer()
	if z >= -RUE:
		return 0.0
	var niv: PackedFloat32Array = niveaux[v]
	var r := int(-z / RANG)
	if r >= niv.size() - 1:
		return niv[-1]
	var t := -z - r * RANG - RUE
	if t <= 0.0:
		return niv[r]
	# crête franche en haut (on décolle), pied arrondi en bas
	var u := t / ILOT
	var k := u if u < 0.86 else u - (u - 0.86) * (u - 0.86) * 3.57 * 0.5
	return lerpf(niv[r], niv[r + 1], minf(k / 0.965, 1.0))


## Quartier qui contient ce point, ou −1
static func ville(x: float, z: float) -> int:
	var i := _case(x, z)
	if i < 0 or pres.is_empty() or pres[i] == 0:
		return -1
	var v := int(pres[i]) - 1
	var l := local(v, x, z)
	return v if absf(l.x) < demi(v) and l.y < 0.0 and l.y > -fond(v) else -1


## Distance au bord du quartier (négative dedans)
static func _ecart(v: int, l: Vector2) -> float:
	var f := fond(v)
	var d := Vector2(absf(l.x) - demi(v), absf(l.y + f * 0.5) - f * 0.5)
	return Vector2(maxf(d.x, 0.0), maxf(d.y, 0.0)).length() + minf(maxf(d.x, d.y), 0.0)


## Une porte du quartier : [point, direction vers le dehors]
static func porte(p: Array) -> Array:
	if p[0] < 0:
		return [Vector3(JETEE.x, VILLES[6][2] + niveaux[6][-1], JETEE.y), Vector3(0.25, 0, 1).normalized()]
	var v: int = p[0]
	var t := repere(v)
	var q: Vector3
	var d: Vector3
	match p[1]:
		"g", "d":
			var c := -1.0 if p[1] == "g" else 1.0
			q = Vector3(c * demi(v), niveaux[v][p[2]], -float(p[2]) * RANG - RUE * 0.5)
			d = Vector3(c, 0, 0)
		"h":
			q = Vector3(VILLES[v][3][p[2]][0], 0, 0)
			d = Vector3(0, 0, 1)
		"b":
			q = Vector3(VILLES[v][3][p[2]][0], niveaux[v][-1], -fond(v))
			d = Vector3(0, 0, -1)
	return [t * q, t.basis * d]


# ================================================================ relief

static var _b1: FastNoiseLite
static var _b2: FastNoiseLite
static var _b3: FastNoiseLite


static func _bruits() -> void:
	_b1 = FastNoiseLite.new()
	_b1.seed = 11
	_b1.frequency = 0.0042
	_b1.fractal_octaves = 3
	_b2 = FastNoiseLite.new()
	_b2.seed = 27
	_b2.frequency = 0.016
	_b2.fractal_octaves = 3
	_b3 = FastNoiseLite.new()
	_b3.seed = 5
	_b3.frequency = 0.0075
	_b3.fractal_octaves = 2


static func _palier(h: float, pas: float, raide: float) -> float:
	var k := floorf(h / pas)
	var u := h / pas - k
	return (k + smoothstep(0.5 - raide, 0.5 + raide, u)) * pas


## Part de chaque biome en un point
static func _parts(x: float, z: float) -> PackedFloat32Array:
	var o := Vector2(x + _b1.get_noise_2d(x * 2.0, z * 2.0) * 90.0, z + _b1.get_noise_2d(z * 2.0 + 700.0, x * 2.0) * 90.0)
	var d := PackedFloat32Array([1e9, 1e9, 1e9, 1e9, 1e9, 1e9])
	for g in GRAINES:
		var k: int = g[0] - 7
		d[k] = minf(d[k], o.distance_to(Vector2(g[1], g[2])))
	var m := 1e9
	for k in 6:
		m = minf(m, d[k])
	var s := 0.0
	for k in 6:
		d[k] = maxf(1.0 - (d[k] - m) / 70.0, 0.0)
		d[k] *= d[k]
		s += d[k]
	for k in 6:
		d[k] /= s
	return d


## Le bord du vide, au bout de la ville
static func bord(x: float) -> float:
	var z := -1452.0 - 26.0 * _b1.get_noise_2d(x * 1.7, 90.0)
	if absf(x) < 175.0:
		z = lerpf(-1441.0, z, smoothstep(140.0, 175.0, absf(x)))
	return z - 98.0 * smoothstep(48.0, 18.0, absf(x + 232.0))      # l'éperon d'où part la jetée


## Le relief sans quartiers ni routes : la grande pente, et ce que chaque biome en fait
static func _nature(x: float, z: float, w: PackedFloat32Array) -> float:
	var a := _b1.get_noise_2d(x, z)
	var b := _b2.get_noise_2d(x, z)
	var c := _b3.get_noise_2d(x, z)
	var h := z * 0.155 + a * 30.0
	var f := 0.0
	f += w[0] * (c * 18.0 + b * 3.0)
	if w[1] > 0.0:
		f += w[1] * (_palier(h + c * 26.0, 4.5, 0.16) - h)      # rizières en gradins
	f += w[2] * (absf(b) * 9.0 + c * 6.0 - 3.0)
	if w[3] > 0.0:
		# mesas et ravins : des murs presque droits
		var m := smoothstep(0.02, 0.09, c) * 24.0 + smoothstep(0.24, 0.3, c) * 18.0 - smoothstep(-0.12, -0.2, c) * 20.0
		f += w[3] * (m + b * 3.5)
	f += w[4] * (c * 15.0 + absf(a) * 14.0 + b * 1.5)
	f += w[5] * (absf(c) * 26.0 - 8.0 + b * 4.0)
	h += f
	# la roche qui ferme la ville sur les côtés et derrière l'ascenseur
	var mur := maxf(maxf(absf(x) - 905.0, z - 175.0), 0.0) + 0.0
	h += minf(pow(mur / 22.0, 1.7) * 22.0, 190.0) * (1.0 + b * 0.5)
	return h


static func _base(x: float, z: float, w: PackedFloat32Array) -> float:
	var h := _nature(x, z, w)
	var reste := 1.0
	var s := 0.0
	var t := 0.0
	for v in VILLES.size():
		var l := local(v, x, z)
		var d := _ecart(v, l)
		if d > 120.0:
			continue
		var hb := float(VILLES[v][2]) + pente(v, l.y)
		var p := 1.0 - smoothstep(0.0, 120.0, maxf(d, 0.0))
		p = p * p
		if d <= 0.0:
			return hb
		s += hb * p
		t += p
		reste *= 1.0 - p
	# l'esplanade de l'ascenseur
	var e := Vector2(maxf(absf(x) - 64.0, 0.0), maxf(maxf(-z, z - 74.0), 0.0)).length()
	if e < 90.0:
		var p := pow(1.0 - e / 90.0, 2.0)
		if e <= 0.0:
			return 0.0
		t += p
		reste *= 1.0 - p
	if t > 0.0:
		h = lerpf(s / t, h, reste)
	return h


## Cette maille est-elle sous un quartier ?
static func _dedans(i: int) -> bool:
	if pres[i] == 0:
		return false
	var v := int(pres[i]) - 1
	return _ecart(v, local(v, COIN.x + (i % NX) * PAS, COIN.y + (i / NX) * PAS)) < 1.0


static func _case(x: float, z: float) -> int:
	var i := int((x - COIN.x) / PAS + 0.5)
	var j := int((z - COIN.y) / PAS + 0.5)
	return j * NX + i if i >= 0 and j >= 0 and i < NX and j < NZ else -1


static func _lire(t: PackedFloat32Array, x: float, z: float) -> float:
	var u := clampf((x - COIN.x) / PAS, 0.0, NX - 1.001)
	var w := clampf((z - COIN.y) / PAS, 0.0, NZ - 1.001)
	var i := int(u)
	var j := int(w)
	u -= i
	w -= j
	var k := j * NX + i
	# les deux triangles de la maille, comme le maillage : coupée de (0,1) à (1,0)
	if u + w <= 1.0:
		return t[k] + (t[k + 1] - t[k]) * u + (t[k + NX] - t[k]) * w
	return t[k + NX + 1] + (t[k + NX] - t[k + NX + 1]) * (1.0 - u) + (t[k + 1] - t[k + NX + 1]) * (1.0 - w)


static func terrain(x: float, z: float) -> float:
	return _lire(alt, x, z)


## Sol de la nature, routes comprises
static func sol(x: float, z: float) -> float:
	var i := _case(x, z)
	if i >= 0 and rd[i] < 6.0:
		var r := route_en(x, z)
		if r[0] < 5.2:
			return r[1]
	return _lire(alt, x, z)


## [distance à l'axe de la route la plus proche, son altitude]
static var _cases_route := {}


static func route_en(x: float, z: float) -> Array:
	var c := Vector2i(floori(x / 16.0), floori(z / 16.0))
	var dm := 1e9
	var y := 0.0
	var p := Vector2(x, z)
	for q in _cases_route.get(c, []):
		var a: Vector3 = q[0]
		var b: Vector3 = q[1]
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var u := clampf((p - Vector2(a.x, a.z)).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d := p.distance_to(Vector2(a.x, a.z) + ab * u)
		if d < dm:
			dm = d
			y = lerpf(a.y, b.y, u)
	return [dm, y]


static func normale(x: float, z: float) -> Vector3:
	return Vector3(terrain(x - 2.5, z) - terrain(x + 2.5, z), 5.0, terrain(x, z - 2.5) - terrain(x, z + 2.5)).normalized()


# ================================================================ calcul

## Fait un travail par ligne, sur tous les cœurs ; f(j) rend ce qui va dans la case j du résultat
static func _lignes(f: Callable, n := NZ) -> Array:
	var r := []
	r.resize(n)
	var m := Mutex.new()
	var g := WorkerThreadPool.add_group_task(func(j: int) -> void:
		var x: Variant = f.call(j)
		m.lock()
		r[j] = x
		m.unlock(), n, -1, true)
	WorkerThreadPool.wait_for_group_task_completion(g)
	return r


static func calculer() -> void:
	if fait:
		return
	_preparer()
	_bruits()
	# 1. le relief avec les quartiers posés dessus
	var l := _lignes(func(j: int) -> Array:
		var z := COIN.y + j * PAS
		var h := PackedFloat32Array()
		var w := []
		for k in 6:
			w.append(PackedFloat32Array())
		var li := PackedByteArray()
		var pr := PackedByteArray()
		for i in NX:
			var x := COIN.x + i * PAS
			var p := _parts(x, z)
			var mieux := 0
			for k in 6:
				w[k].append(p[k])
				if p[k] > p[mieux]:
					mieux = k
			h.append(_base(x, z, p))
			var v_ := 0
			var q := 7 + mieux
			for v in VILLES.size():
				var d := _ecart(v, local(v, x, z))
				if d < 12.0:
					v_ = v + 1
				if d < 6.0:
					q = v
			if absf(x) < 70.0 and z >= 0.0 and z < 76.0 or absf(x) < 106.0 and z < -1434.0:
				q = 0 if z >= 0.0 else 6
			li.append(q)
			pr.append(v_)
		return [h, w, li, pr])
	alt = PackedFloat32Array()
	lieu = PackedByteArray()
	pres = PackedByteArray()
	poids = []
	for k in 6:
		poids.append(PackedFloat32Array())
	for r in l:
		alt.append_array(r[0])
		for k in 6:
			poids[k].append_array(r[1][k])
		lieu.append_array(r[2])
		pres.append_array(r[3])
	# 2. les routes, creusées dans le relief
	routes = []
	_cases_route = {}
	for r in ROUTES:
		routes.append(_tracer_route(r))
	rd = PackedFloat32Array()
	rd.resize(alt.size())
	rd.fill(1e9)
	ry = rd.duplicate()
	for r in routes:
		_empreinte(r, 30.0, rd, ry)
		for i in r.size() - 1:
			var a: Vector3 = r[i]
			var b: Vector3 = r[i + 1]
			var vus := {}
			for dx in [-9.0, 0.0, 9.0]:
				for dz in [-9.0, 0.0, 9.0]:
					vus[Vector2i(floori((a.x + dx) / 16.0), floori((a.z + dz) / 16.0))] = true
			for c in vus:
				if not _cases_route.has(c):
					_cases_route[c] = []
				_cases_route[c].append([a, b])
	for i in alt.size():
		if rd[i] < 30.0 and not _dedans(i):
			alt[i] = lerpf(ry[i] - (0.7 if rd[i] < 5.0 else 0.12), alt[i], smoothstep(8.0, 30.0, rd[i]))
	# 3. les circuits de skate passent au-dessus ; là où la colline les toucherait, elle s'écarte
	for id in RouteSkate.CIRCUITS:
		pistes[id] = RouteSkate.tracer(id)
		var pts: PackedVector3Array = (pistes[id] as Piste).pos.duplicate()
		for i in pts.size():
			# en vrille ou en virage relevé, un bord descend plus bas que l'axe
			pts[i].y -= (pistes[id] as Piste).eleve + 2.6 + absf((pistes[id] as Piste).droite[i].y) * Piste.LARGE
		_trancher(pts, 30.0)
	# 4. le vide au bout, et le dessous des quartiers
	for j in NZ:
		var z := COIN.y + j * PAS
		for i in NX:
			var x := COIN.x + i * PAS
			var k := j * NX + i
			var b := bord(x)
			if z < b:
				alt[k] -= pow((b - z) / 7.0, 1.6) * 16.0
			if pres[k] > 0:
				var v := int(pres[k]) - 1
				var l_ := local(v, x, z)
				var e := _ecart(v, l_)
				if e < -10.5:
					alt[k] -= 2.0
				elif e < 4.0:
					if e < -3.0:
						# descend en douceur sous le trottoir : pas de dents de scie au bord
						alt[k] = minf(alt[k], VILLES[v][2] + pente(v, maxf(l_.y - 6.0, -fond(v)))) - 0.3
					# au pied d'une pente, la maille de cinq mètres passerait au-dessus du trottoir
					alt[k] -= 0.06 + maxf((pente(v, l_.y - PAS) + pente(v, l_.y + PAS)) * 0.5 - pente(v, l_.y), 0.0)
					alt[k] = minf(alt[k], VILLES[v][2] + pente(v, clampf(l_.y - 2.5, -fond(v), 0.0)))
			if absf(x) < 58.0 and z > 3.0 and z < 68.0 or absf(x) < 100.0 and z < -1434.0:
				alt[k] -= 2.0
	fait = true


## Écrit dans d et y, autour d'une ligne, la distance et l'altitude du point le plus proche
static func _empreinte(r: PackedVector3Array, l: float, d: PackedFloat32Array, y: PackedFloat32Array) -> void:
	for i in r.size() - 1:
		var a := r[i]
		var b := r[i + 1]
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var l2 := maxf(ab.length_squared(), 0.0001)
		var i0 := maxi(int((minf(a.x, b.x) - l - COIN.x) / PAS), 0)
		var i1 := mini(int((maxf(a.x, b.x) + l - COIN.x) / PAS) + 1, NX - 1)
		var j0 := maxi(int((minf(a.z, b.z) - l - COIN.y) / PAS), 0)
		var j1 := mini(int((maxf(a.z, b.z) + l - COIN.y) / PAS) + 1, NZ - 1)
		for j in range(j0, j1 + 1):
			for k in range(i0, i1 + 1):
				var p := Vector2(COIN.x + k * PAS - a.x, COIN.y + j * PAS - a.z)
				var u := clampf(p.dot(ab) / l2, 0.0, 1.0)
				var e := (p - ab * u).length()
				var c := j * NX + k
				if e < d[c]:
					d[c] = e
					y[c] = lerpf(a.y, b.y, u)


## Écarte la colline d'un circuit : le plus bas l'emporte là où il repasse au-dessus de lui-même
static func _trancher(r: PackedVector3Array, l: float) -> void:
	var avant := alt.duplicate()
	for i in range(0, r.size() - 1, 2):
		var a := r[i]
		var i0 := maxi(int((a.x - l - COIN.x) / PAS), 0)
		var i1 := mini(int((a.x + l - COIN.x) / PAS) + 1, NX - 1)
		var j0 := maxi(int((a.z - l - COIN.y) / PAS), 0)
		var j1 := mini(int((a.z + l - COIN.y) / PAS) + 1, NZ - 1)
		for j in range(j0, j1 + 1):
			for k in range(i0, i1 + 1):
				var c := j * NX + k
				if pres[c] > 0 or avant[c] < a.y:
					continue
				var e := Vector2(COIN.x + k * PAS - a.x, COIN.y + j * PAS - a.z).length()
				alt[c] = minf(alt[c], lerpf(a.y, avant[c], smoothstep(12.0, l, e)))


## Une route d'une porte à l'autre : courbe douce, profil lissé sur le relief
static func _tracer_route(r: Array) -> PackedVector3Array:
	var a := porte(r[0])
	var b := porte(r[1])
	var pts: Array = [Vector2(a[0].x, a[0].z)]
	for p in r[2]:
		pts.append(p)
	pts.append(Vector2(b[0].x, b[0].z))
	var tg := []
	for i in pts.size():
		if i == 0:
			tg.append(Vector2(a[1].x, a[1].z))
		elif i == pts.size() - 1:
			tg.append(-Vector2(b[1].x, b[1].z))
		else:
			tg.append(((pts[i + 1] as Vector2) - pts[i - 1]).normalized())
	var fin := []
	for i in pts.size() - 1:
		var p: Vector2 = pts[i]
		var q: Vector2 = pts[i + 1]
		var k := p.distance_to(q) * 0.42
		for u in 60:
			fin.append(p.bezier_interpolate(p + tg[i] * k, q - tg[i + 1] * k, q, u / 60.0))
	fin.append(pts[-1])
	# points réguliers
	var long := 0.0
	for i in fin.size() - 1:
		long += (fin[i] as Vector2).distance_to(fin[i + 1])
	var n := roundi(long / 4.0)
	var pas := long / n
	var s := PackedVector2Array([fin[0]])
	var reste := pas
	for i in fin.size() - 1:
		var p: Vector2 = fin[i]
		var q: Vector2 = fin[i + 1]
		while p.distance_to(q) >= reste and s.size() < n:
			p = p + (q - p).normalized() * reste
			s.append(p)
			reste = pas
		reste -= p.distance_to(q)
	s.append(fin[-1])
	var y := PackedFloat32Array()
	for p in s:
		y.append(terrain(p.x, p.y))
	y[0] = a[0].y
	y[-1] = b[0].y
	y = lisser(y, 8, 14)
	for passe in 400:
		var bon := true
		for i in y.size() - 1:
			var d := y[i + 1] - y[i]
			var trop := absf(d) - 0.19 * pas
			if trop > 0.01:
				bon = false
				if i > 0:
					y[i] += signf(d) * trop * 0.5
				if i + 1 < y.size() - 1:
					y[i + 1] -= signf(d) * trop * 0.5
		if bon:
			break
	y = lisser(y, 4, 2)
	var o := PackedVector3Array()
	for i in s.size():
		o.append(Vector3(s[i].x, y[i], s[i].y))
	return o


## Moyenne glissante répétée ; les bouts ne bougent pas
static func lisser(y: PackedFloat32Array, r: int, passes: int, boucle := false) -> PackedFloat32Array:
	var n := y.size()
	for p in passes:
		var o := y.duplicate()
		for i in range(0 if boucle else 1, n if boucle else n - 1):
			var k := r if boucle else mini(r, mini(i, n - 1 - i))
			var s := 0.0
			for j in range(-k, k + 1):
				s += y[posmod(i + j, n) if boucle else i + j]
			o[i] = s / (2 * k + 1)
		y = o
	return y


# ================================================================ images : matières, carte

## Pour les matières de la ville : r mousse, g neige, b rouille, a encens
static func image_quartiers() -> Image:
	return _image(func(x: int, y: int) -> Color:
		var k := y * 2 * NX + x * 2
		var q := lieu[k]
		return Color(1.0 if q == 2 else (0.75 if q == BOIS else 0.0), 1.0 if q == 5 or q == TOUNDRA else 0.0, 1.0 if q == 3 else (0.7 if q == CANYON or q == MACHINES else 0.0), 1.0 if q == 1 else 0.0), NX / 2 + 1, NZ / 2 + 1)


static func image_misere() -> Image:
	return _image(func(x: int, y: int) -> Color:
		var q := lieu[y * 2 * NX + x * 2]
		return Color(1.0 if q == 4 else (0.55 if q == MACHINES else 0.0), 0, 0), NX / 2 + 1, NZ / 2 + 1, Image.FORMAT_R8)


static func _image(f: Callable, w: int, h: int, forme := Image.FORMAT_RGBA8) -> Image:
	var im := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			im.set_pixel(x, y, f.call(x, y))
	im.convert(forme)
	return im


const COUL_CARTE := [Color(0.13, 0.17, 0.42), Color(0.4, 0.2, 0.2), Color(0.1, 0.32, 0.26), Color(0.42, 0.27, 0.12), Color(0.3, 0.32, 0.14), Color(0.5, 0.6, 0.74), Color(0.26, 0.17, 0.46),
	Color(0.05, 0.27, 0.3), Color(0.38, 0.2, 0.32), Color(0.25, 0.2, 0.16), Color(0.42, 0.16, 0.1), Color(0.42, 0.53, 0.68), Color(0.25, 0.14, 0.42)]


## La carte vue de dessus : lieux, relief ombré, rues, routes, circuits
static func image_carte() -> Image:
	var im := _image(func(x: int, y: int) -> Color:
		var k := y * NX + x
		var q := lieu[k]
		var c: Color = COUL_CARTE[q]
		if q >= 7 or pres[k] == 0:
			var d := alt[mini(k + 1, alt.size() - 1)] - alt[maxi(k - 1, 0)] + alt[mini(k + NX, alt.size() - 1)] - alt[maxi(k - NX, 0)]
			c = c.lightened(clampf(d * 0.03, 0.0, 0.5)) if d > 0.0 else c.darkened(clampf(-d * 0.03, 0.0, 0.6))
			if COIN.y + y * PAS < bord(COIN.x + x * PAS) - 4.0 and not (absf(COIN.x + x * PAS) < 106.0):
				return Color(0.02, 0.02, 0.05)
			if rd[k] < 4.5:
				return Color(0.86, 0.84, 0.95)
			return c
		var v := int(pres[k]) - 1
		var l := local(v, COIN.x + x * PAS, COIN.y + y * PAS)
		if _ecart(v, l) > 0.0:
			return c
		for a in VILLES[v][3]:
			if absf(l.x - a[0]) < maxf(a[1] * 0.3, 4.0):
				return Color(0.75, 0.75, 0.9)
		if fposmod(-l.y, RANG) < RUE and fposmod(-l.y, RANG) > 4.0:
			return Color(0.75, 0.75, 0.9)
		return c.lightened(0.12), NX, NZ)
	for id in pistes:
		var p: Piste = pistes[id]
		for i in p.n:
			var k := Vector2i(int((p.pos[i].x - COIN.x) / PAS), int((p.pos[i].z - COIN.y) / PAS))
			if k.x > 0 and k.y > 0 and k.x < NX - 1 and k.y < NZ - 1:
				im.set_pixelv(k, Color(0.2, 0.95, 1.0) if id == "vrille" else Color(0.95, 0.35, 1.0))
	return im
