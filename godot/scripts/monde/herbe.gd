class_name Herbe
extends Node3D
## Herbe DENSE autour du joueur : touffes texturées (herbes, fleurs, épis) de tailles et de couleurs différentes,
## posés par tuiles de 24 m qui se chargent autour de la caméra et se déchargent derrière elle (au plus
## deux tuiles par image, pour ne jamais saccader). Chaque tuile est toujours la même au même endroit.
## Couleurs et hauteurs selon le biome ; blé doré dans les champs ; rien sur l'eau, la roche, les routes, la neige.

const TUILE := 24.0
var rayon := 4                    # tuiles autour de la caméra (9 × 9 en ultra)
var densite := 1.0
const DENSITE := [5.4, 2.8, 1.3]  # touffes par m² : tuiles proches, moyennes, lointaines

var gen: GenMonde
var tondu := {}                   # carrés d'un mètre où rien ne pousse (villages de guilde) ; remplacé, jamais modifié : les calculs le lisent
var _niveaux := {}                # Vector2i -> niveau de détail de la tuile (0 proche, 2 loin)
var _tuiles := {}                 # Vector2i -> MultiMeshInstance3D
var _attente: Array[Vector2i] = []
var _mesh: ArrayMesh              # trois cartes croisées, pliables
var _mesh_loin: ArrayMesh         # deux cartes simples
var _trace: Array[Vector4] = []   # herbe encore couchée derrière le héros : position, force
var _dernier := Vector3(1e9, 0, 0)
var _mat: ShaderMaterial
# détails du sol en vrai relief (près du joueur) : pavés, dalles, cailloux
var _pave: ArrayMesh
var _dalle: ArrayMesh
var _caillou: ArrayMesh
var _mat_pierre: ShaderMaterial

## [couleurs de base], hauteur min, hauteur max, densité relative
const STYLE := {
	GenMonde.B.PRAIRIE: [[Color(0.42, 0.72, 0.24), Color(0.55, 0.8, 0.28), Color(0.33, 0.6, 0.2), Color(0.7, 0.78, 0.3)], 0.25, 0.75, 1.0],
	GenMonde.B.FORET: [[Color(0.24, 0.52, 0.2), Color(0.3, 0.6, 0.22), Color(0.4, 0.55, 0.2)], 0.2, 0.6, 0.95],
	GenMonde.B.MARAIS: [[Color(0.42, 0.5, 0.22), Color(0.5, 0.55, 0.25), Color(0.3, 0.42, 0.2)], 0.4, 1.2, 1.0],
	GenMonde.B.DESERT: [[Color(0.82, 0.72, 0.4), Color(0.7, 0.66, 0.35)], 0.2, 0.45, 0.06],
	GenMonde.B.TOUNDRA: [[Color(0.7, 0.75, 0.6), Color(0.55, 0.65, 0.5)], 0.15, 0.35, 0.25],
	GenMonde.B.MONTAGNE: [[Color(0.4, 0.6, 0.28), Color(0.5, 0.65, 0.3), Color(0.58, 0.62, 0.35)], 0.2, 0.55, 0.95],
	GenMonde.B.ENCHANTEE: [[Color(0.55, 0.45, 0.85), Color(0.35, 0.75, 0.75), Color(0.85, 0.5, 0.8), Color(0.45, 0.6, 0.9)], 0.25, 0.8, 1.0],
}


## part de touffes fleuries, par biome
const FLEURS := {GenMonde.B.PRAIRIE: 0.3, GenMonde.B.FORET: 0.12, GenMonde.B.MONTAGNE: 0.22, GenMonde.B.ENCHANTEE: 0.4, GenMonde.B.MARAIS: 0.06}


## Les fleurs poussent par parterres : 0 entre deux, 1 au milieu
static func _bouquet(x: float, z: float) -> float:
	return smoothstep(0.1, 0.9, sin(x * 0.13 + sin(z * 0.07) * 2.0) * sin(z * 0.11 + sin(x * 0.05) * 2.0) + 0.25)


func regler(r: int, d: float) -> void:
	if r == rayon and is_equal_approx(d, densite):
		return
	rayon = r
	densite = d
	for t in _tuiles.values():
		(t as Node).queue_free()
	_tuiles.clear()
	_attente.clear()


func preparer(g: GenMonde) -> void:
	attendre()
	gen = g
	for t in _tuiles.values():
		(t as Node).queue_free()
	_tuiles.clear()
	_attente.clear()
	if _mesh == null:
		_mesh = _touffe(3, 2)
		_mesh_loin = _touffe(2, 1)
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/herbe_touffes.gdshader")
		_mat.set_shader_parameter("touffes", load("res://assets/monde/herbe/touffes.png"))
		_mat.set_shader_parameter("vent", load("res://assets/monde/herbe/vent.png"))
		_pave = _bloc([[0.0, 0.15, 0.12], [0.055, 0.15, 0.12], [0.1, 0.105, 0.08]])
		_dalle = _bloc([[0.0, 0.675, 0.425], [0.05, 0.675, 0.425], [0.075, 0.645, 0.4]])
		_caillou = _bloc([[0.0, 0.075, 0.065], [0.035, 0.1, 0.085], [0.07, 0.085, 0.07], [0.095, 0.045, 0.04]], 0.25)
		_mat_pierre = ShaderMaterial.new()
		_mat_pierre.shader = load("res://shaders/toon.gdshader")
		_mat_pierre.set_shader_parameter("couleur", Color(1, 1, 1))
		_mat_pierre.set_shader_parameter("grain", 0.12)


## Bloc biseauté (pavé, dalle, caillou) : anneaux [hauteur, demi-largeur, demi-profondeur], facettes plates
func _bloc(anneaux: Array, torsion := 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var coins := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	var pts: Array = []
	for r in anneaux:
		var anneau: Array[Vector3] = []
		for ci in 4:
			var c: Vector2 = coins[ci]
			var t := torsion * float(r[0]) * (1.0 if ci % 2 == 0 else -1.0)
			anneau.append(Vector3(c.x * float(r[1]) + t, float(r[0]), c.y * float(r[2])))
		pts.append(anneau)
	var tri := func(a: Vector3, b: Vector3, c: Vector3):
		var n := (b - a).cross(c - a).normalized()
		# Godot affiche les faces dont les sommets tournent dans le sens horaire vues de l'extérieur
		if n.dot((a + b + c) / 3.0 - Vector3(0, 0.03, 0)) < 0.0:
			n = -n
		else:
			var x := b
			b = c
			c = x
		for v in [a, b, c]:
			st.set_normal(n)
			st.add_vertex(v)
	for r in pts.size() - 1:
		for ci in 4:
			var a: Vector3 = pts[r][ci]
			var b: Vector3 = pts[r][(ci + 1) % 4]
			var c: Vector3 = pts[r + 1][(ci + 1) % 4]
			var d: Vector3 = pts[r + 1][ci]
			tri.call(a, b, c)
			tri.call(a, c, d)
	var h: Array = pts[pts.size() - 1]
	tri.call(h[0], h[1], h[2])
	tri.call(h[0], h[2], h[3])
	return st.commit()


## Une touffe : des cartes croisées de hauteur 1, coupées en étages pour se plier sous le vent
func _touffe(cartes: int, etages: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in cartes:
		var a := c * PI / cartes + 0.2
		var u := Vector3(cos(a), 0, sin(a)) * 0.5
		var o := Vector3(-sin(a), 0, cos(a)) * (0.08 if c % 2 == 0 else -0.08)
		for e in etages:
			var y0 := float(e) / etages
			var y1 := float(e + 1) / etages
			for p in [[-1, y0], [1, y0], [1, y1], [-1, y0], [1, y1], [-1, y1]]:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(0.5 + 0.5 * p[0], 1.0 - p[1]))
				st.add_vertex(o + u * float(p[0]) + Vector3.UP * float(p[1]))
	return st.commit()


## L'herbe se couche sous les pas : le héros, sa trace qui se relève en deux secondes, les monstres les plus proches
func presser(heros: Vector3, autres: Array, dt: float) -> void:
	for i in range(_trace.size() - 1, -1, -1):
		_trace[i].w -= dt * 0.5
		if _trace[i].w <= 0.0:
			_trace.remove_at(i)
	if _dernier.distance_to(heros) > 0.8:
		_dernier = heros
		_trace.append(Vector4(heros.x, heros.y, heros.z, 0.95))
		if _trace.size() > 6:
			_trace.pop_front()
	var l: Array[Vector4] = [Vector4(heros.x, heros.y, heros.z, 1.0)]
	l.append_array(_trace)
	for p: Vector3 in autres:
		if l.size() < 12:
			l.append(Vector4(p.x, p.y, p.z, 1.0))
	_mat.set_shader_parameter("nb_presses", l.size())
	while l.size() < 12:
		l.append(Vector4.ZERO)
	_mat.set_shader_parameter("presses", l)


func suivre(pos: Vector3, tout_de_suite := false) -> void:
	if gen == null:
		return
	if rayon <= 0 or densite <= 0.0:
		if not _tuiles.is_empty():
			for t in _tuiles.values():
				(t as Node).queue_free()
			_tuiles.clear()
		_attente.clear()
		return
	var c := Vector2i(int(floor(pos.x / TUILE)), int(floor(pos.z / TUILE)))
	var voulues := {}
	for dj in range(-rayon, rayon + 1):
		for di in range(-rayon, rayon + 1):
			var t := c + Vector2i(di, dj)
			voulues[t] = true
			# tuile absente, ou chargée de loin et dont on s'est rapproché : à (re)construire
			if (not _tuiles.has(t) or int(_niveaux[t]) > _niveau_pour(t - c)) and not _attente.has(t):
				_attente.append(t)
	for t in _tuiles.keys():
		if not voulues.has(t):
			(_tuiles[t] as Node).queue_free()
			_tuiles.erase(t)
	_attente = _attente.filter(func(t): return voulues.has(t))
	# les plus proches d'abord
	_attente.sort_custom(func(a, b): return (a - c).length_squared() < (b - c).length_squared())
	if tout_de_suite:
		attendre()
		var reste: Array[Vector2i] = []
		for t: Vector2i in _attente:
			# au chargement : on ne construit synchronement que les tuiles collées au joueur, le reste arrive en fond
			if (t - c).length_squared() <= 2:
				var niv := _niveau_pour(t - c)
				_planter(t, niv, _calculer(gen, t, niv, densite, tondu))
			else:
				reste.append(t)
		_attente = reste
		return
	# le calcul se fait à côté, sur un autre cœur ; l'image ne fait que poser une tuile finie à la fois
	for t: Vector2i in _calculs.keys():
		var k: Array = _calculs[t]
		if WorkerThreadPool.is_task_completed(k[0]):
			WorkerThreadPool.wait_for_task_completion(k[0])
			_calculs.erase(t)
			if voulues.has(t):
				_planter(t, k[1], k[2][0])
			break
	while _calculs.size() < 3 and not _attente.is_empty():
		var t: Vector2i = _attente.pop_front()
		if _calculs.has(t):
			continue
		var niv := _niveau_pour(t - c)
		var boite := [null]
		var g := gen
		var de := densite
		var rase := tondu
		_calculs[t] = [WorkerThreadPool.add_task(func() -> void: boite[0] = _calculer(g, t, niv, de, rase)), niv, boite]


var _calculs := {}                      # tuile → [tâche, niveau, résultat]


## Attend la fin des calculs en cours (avant de changer de monde ou de quitter)
func attendre() -> void:
	for t in _calculs:
		WorkerThreadPool.wait_for_task_completion(_calculs[t][0])
	_calculs.clear()


func _exit_tree() -> void:
	attendre()


## Coupe l'herbe sur ces carrés ; seules les tuiles qui changent repoussent
func tondre(d: Dictionary) -> void:
	var touche := {}
	for a: Dictionary in [d, tondu]:
		var b: Dictionary = tondu if a == d else d
		for k: Vector2i in a:
			if not b.has(k):
				touche[Vector2i(floori(k.x / TUILE), floori(k.y / TUILE))] = true
	if touche.is_empty():
		return
	attendre()
	tondu = d
	for t in touche:
		if _niveaux.has(t):
			_niveaux[t] = 9


## Tout ce qui pousse sur une tuile, prêt à être envoyé à la carte graphique : [nom, nombre, données]
static func _calculer(g: GenMonde, t: Vector2i, niveau: int, de: float, rase := {}) -> Array:
	var r := [_construire(g, t, niveau, de, rase)]
	if niveau <= 1:
		r.append_array(_pierres(g, t))
	return r


static func _paquet(ts: Array, cs: Array) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(ts.size() * 16)
	var k := 0
	for i in ts.size():
		var t: Transform3D = ts[i]
		var c: Color = cs[i]
		b[k] = t.basis.x.x; b[k + 1] = t.basis.y.x; b[k + 2] = t.basis.z.x; b[k + 3] = t.origin.x
		b[k + 4] = t.basis.x.y; b[k + 5] = t.basis.y.y; b[k + 6] = t.basis.z.y; b[k + 7] = t.origin.y
		b[k + 8] = t.basis.x.z; b[k + 9] = t.basis.y.z; b[k + 10] = t.basis.z.z; b[k + 11] = t.origin.z
		b[k + 12] = c.r; b[k + 13] = c.g; b[k + 14] = c.b; b[k + 15] = c.a
		k += 16
	return b


func _planter(t: Vector2i, niv: int, lots: Array) -> void:
	if _tuiles.has(t):
		(_tuiles[t] as Node).queue_free()
	var noeud := Node3D.new()
	for l in lots:
		if l[1] == 0:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = {"herbe": _mesh if niv < 2 else _mesh_loin, "pave": _pave, "dalle": _dalle, "caillou": _caillou}[l[0]]
		mm.instance_count = l[1]
		mm.buffer = l[2]
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = _mat if l[0] == "herbe" else _mat_pierre
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		noeud.add_child(mmi)
	add_child(noeud)
	_tuiles[t] = noeud
	_niveaux[t] = niv


func _niveau_pour(ecart: Vector2i) -> int:
	var d := ecart.length()
	return 0 if d <= 1.5 else (1 if d <= 3.0 else 2)


static func _construire(gen: GenMonde, t: Vector2i, niveau: int, densite: float, rase := {}) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(t) ^ gen.graine
	var x0 := t.x * TUILE
	var z0 := t.y * TUILE
	var n := int(TUILE * TUILE * float(DENSITE[niveau]) * densite)
	var ts: Array[Transform3D] = []
	var cs: Array[Color] = []
	for i in n:
		var x := x0 + rng.randf() * TUILE
		var z := z0 + rng.randf() * TUILE
		var k := gen.idx(x, z)
		if rase.has(Vector2i(floori(x), floori(z))):
			continue
		var m: int = gen.marque[k]
		# l'herbe s'arrête au bord exact des rues et des routes (avec quelques brins qui débordent)
		var debord := 0.5 + rng.randf_range(-0.05, 0.02)
		if m == 5 or gen.part(x, z, 1) > debord or gen.part(x, z, 2) > 0.48 or gen.part(x, z, 3) > 0.48:
			continue
		var hh := gen.hauteur(x, z)
		if hh < GenMonde.NIVEAU_EAU + 0.2 or hh > 64.0:
			continue
		var b: int = gen.biome[k]
		var st: Array = STYLE[b]
		if rng.randf() > float(st[3]):
			continue
		var col: Color
		var haut: float
		var case := 0
		if m == 4:
			# champ : blé doré haut, ou pousses vertes
			var dore: bool = (gen.couleur[k] as Color).r > 0.8
			col = Color(0.95, 0.78, 0.3) if dore else Color(0.5, 0.78, 0.25)
			haut = rng.randf_range(0.7, 1.15) if dore else rng.randf_range(0.25, 0.45)
			case = 3 if dore else 1
		else:
			if gen.pente(x, z) > 0.8:
				continue
			var base: Array = st[0]
			col = base[rng.randi() % base.size()]
			haut = rng.randf_range(float(st[1]), float(st[2]))
			# quelques grandes herbes au milieu des petites
			if rng.randf() < 0.08:
				haut *= 1.7
			var t2 := rng.randf()
			case = 1 if t2 < 0.4 else 0
			if t2 > 1.0 - float(FLEURS.get(b, 0.0)) * _bouquet(x, z):
				case = 2
			elif t2 > 0.9 and b != GenMonde.B.TOUNDRA:
				case = 3
		col = Color.from_hsv(fposmod(col.h + rng.randf_range(-0.025, 0.025), 1.0), clampf(col.s * rng.randf_range(0.85, 1.15), 0.0, 1.0),
			clampf(col.v * rng.randf_range(0.8, 1.15), 0.0, 1.0))
		var l := haut * rng.randf_range(0.8, 1.2)
		var bs := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(minf(l * 1.35, 1.3), minf(haut * 1.3, 1.5), minf(l * 1.35, 1.3)))
		ts.append(Transform3D(bs, Vector3(x, hh + 0.03, z)))
		col = col.srgb_to_linear()
		col.a = case * 0.25
		cs.append(col)
	return ["herbe", ts.size(), _paquet(ts, cs)]


## Pavés, dalles et cailloux en relief sur une tuile (là où le sol est une rue, la place, une route, de l'herbe)
static func _pierres(gen: GenMonde, t: Vector2i) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(t) ^ (gen.graine * 7 + 1)
	var x0 := t.x * TUILE
	var z0 := t.y * TUILE
	var a_rue := false
	var a_place := false
	var a_route := false
	for j in range(0, 7):
		for i in range(0, 7):
			var m: int = gen.marque[gen.idx(x0 + i * 4.0, z0 + j * 4.0)]
			a_rue = a_rue or m == 2
			a_place = a_place or m == 3
			a_route = a_route or m == 1
	var lots := {"pave": [[], []], "dalle": [[], []], "caillou": [[], []]}
	if a_rue:
		# pavés en quinconce, chacun un peu tourné, plus ou moins haut, d'une teinte différente
		var pas := Vector2(0.33, 0.27)       # même appareil que dans sol.gdshaderinc
		for j in range(int(floor(z0 / pas.y)), int(ceil((z0 + TUILE) / pas.y))):
			var decal := 0.5 if j % 2 != 0 else 0.0
			for i in range(int(floor(x0 / pas.x)), int(ceil((x0 + TUILE) / pas.x)) + 1):
				var x := (i + 0.5 - decal) * pas.x
				var z := (j + 0.5) * pas.y
				if x < x0 or x >= x0 + TUILE or z < z0 or z >= z0 + TUILE:
					continue
				if gen.part(x, z, 2) < 0.49 or gen.part(x, z, 3) > 0.5:
					continue
				var b := Basis(Vector3.UP, rng.randf_range(-0.15, 0.15)).scaled(Vector3(rng.randf_range(0.85, 1.05), rng.randf_range(0.7, 1.3), rng.randf_range(0.85, 1.05)))
				b = Basis(Vector3(1, 0, 0), rng.randf_range(-0.05, 0.05)) * b
				lots.pave[0].append(Transform3D(b, Vector3(x, gen.hauteur(x, z) - 0.03, z)))
				var g := rng.randf_range(0.46, 0.66)
				var chaud := rng.randf_range(-0.04, 0.05)
				lots.pave[1].append(Color(g + chaud, g, g - chaud).srgb_to_linear())
	if a_place:
		# dalles alignées sur le dessin du sol (appareil à joints décalés)
		for j in range(int(floor(z0 / 0.9)), int(ceil((z0 + TUILE) / 0.9))):
			var decal := 0.5 if j % 2 != 0 else 0.0
			for i in range(int(floor(x0 / 1.4)) - 1, int(ceil((x0 + TUILE) / 1.4)) + 1):
				var x := (i + 0.5 - decal) * 1.4
				var z := (j + 0.5) * 0.9
				if x < x0 or x >= x0 + TUILE or z < z0 or z >= z0 + TUILE or gen.part(x, z, 3) < 0.5:
					continue
				var b := Basis(Vector3(1, 0, 0), rng.randf_range(-0.025, 0.025)) * Basis(Vector3(0, 0, 1), rng.randf_range(-0.025, 0.025))
				lots.dalle[0].append(Transform3D(b, Vector3(x, gen.hauteur(x, z) - 0.02 + rng.randf_range(-0.012, 0.012), z)))
				var g := rng.randf_range(0.6, 0.78)
				lots.dalle[1].append(Color(g + 0.04, g + 0.01, g - 0.05).srgb_to_linear())
	# cailloux : nombreux sur les routes, quelques-uns dans l'herbe
	var n := int(TUILE * TUILE * (1.6 if a_route else 0.12))
	for i in n:
		var x := x0 + rng.randf() * TUILE
		var z := z0 + rng.randf() * TUILE
		var sur_route := gen.part(x, z, 1) > 0.5
		if a_route and not sur_route and rng.randf() > 0.08:
			continue
		var m: int = gen.marque[gen.idx(x, z)]
		if m == 2 or m == 3 or m == 5 or gen.hauteur(x, z) < GenMonde.NIVEAU_EAU + 0.2:
			continue
		var s := (0.45 + pow(rng.randf(), 4.0) * 1.5) * (0.8 if sur_route else 1.4)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.6, 1.1), s * rng.randf_range(0.8, 1.2)))
		lots.caillou[0].append(Transform3D(b, Vector3(x, gen.hauteur(x, z) + (0.03 if sur_route else 0.07), z)))
		var g := rng.randf_range(0.42, 0.62)
		lots.caillou[1].append(Color(g + 0.03, g, g - 0.03).srgb_to_linear())
	var r := []
	for nom in lots:
		r.append([nom, (lots[nom][0] as Array).size(), _paquet(lots[nom][0], lots[nom][1])])
	return r
