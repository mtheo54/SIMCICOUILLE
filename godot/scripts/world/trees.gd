class_name Trees
extends RefCounted
## Arbres générés : tronc et branches en écorce, couronne en cartes de feuilles (textures CC0 ambientCG).
## Chaque espèce a trois versions : proche (détaillée), moyenne (légère) et lointaine (une poignée de cartes).
## Les arbres sont dessinés par lots (MultiMesh) découpés en secteurs, avec des distances d'affichage.

const SPECIES := ["hetre", "hetre2", "jeune", "sapin", "sapin2"]
const NAMES := {"hetre": "Hêtre", "hetre2": "Chêne", "jeune": "Jeune arbre", "sapin": "Sapin", "sapin2": "Épicéa"}
const NEAR_END := 260.0
const MID_END := 760.0         # au-delà : silhouette très légère (lod 2), noyée dans la brume
const FAR_END := 2000.0
const SHADOW_END := 520.0      # les ombres du soleil s'arrêtent à 500 m (world.gd)

static var _cache := {}
static var _bark: StandardMaterial3D
static var _leaf := {}


static func bark_material() -> StandardMaterial3D:
	if _bark == null:
		_bark = StandardMaterial3D.new()
		_bark.albedo_texture = load("res://assets/textures/bark_color.jpg")
		_bark.normal_enabled = true
		_bark.normal_texture = load("res://assets/textures/bark_normal.jpg")
		_bark.roughness_texture = load("res://assets/textures/bark_rough.jpg")
		_bark.albedo_color = Color(0.7, 0.66, 0.62)
		_bark.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		# l'écorce s'efface aussi tout près de la caméra (min > max : plus on approche, plus elle disparaît)
		_bark.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
		_bark.distance_fade_min_distance = 0.6
		_bark.distance_fade_max_distance = 2.2
	return _bark


static func leaf_material(kind: String) -> ShaderMaterial:
	if not _leaf.has(kind):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/foliage.gdshader")
		var path := "res://assets/textures/foliage/leaves_fir.png" if kind == "fir" else "res://assets/textures/foliage/leaves_beech.png"
		m.set_shader_parameter("albedo_tex", load(path))
		m.set_shader_parameter("tint", Color(0.72, 0.8, 0.66) if kind == "fir" else Color(0.8, 0.88, 0.72))
		if kind == "oak":
			m.set_shader_parameter("tint", Color(0.7, 0.78, 0.55))
		_leaf[kind] = m
	return _leaf[kind]


## Maillage d'une espèce : lod 0 = proche, 1 = moyen, 2 = lointain.
static func mesh(species: String, lod: int) -> ArrayMesh:
	var key := "%s_%d" % [species, lod]
	if not _cache.has(key):
		_cache[key] = _build(species, lod)
	return _cache[key]


static func _build(species: String, lod: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(species)
	var bark := SurfaceTool.new()
	bark.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaves := SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	if lod == 2:
		_far(rng, bark, leaves, species)
	elif species.begins_with("sapin"):
		_conifer(rng, bark, leaves, lod, 1.0 if species == "sapin" else 1.25)
	else:
		var young := species == "jeune"
		_broadleaf(rng, bark, leaves, lod, 0.55 if young else (1.0 if species == "hetre" else 1.15), young)
	var am := ArrayMesh.new()
	bark.generate_tangents()
	bark.commit(am)
	am.surface_set_material(0, bark_material())
	leaves.commit(am)
	var kind := "fir" if species.begins_with("sapin") else ("oak" if species == "hetre2" else "beech")
	am.surface_set_material(1, leaf_material(kind))
	return am


# Cylindre effilé de a à b (rayons ra, rb), avec coordonnées de texture d'écorce.
static func _limb(st: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float, sides: int) -> void:
	var axis := (b - a).normalized()
	var ref := Vector3.UP if absf(axis.y) < 0.95 else Vector3.RIGHT
	var u := axis.cross(ref).normalized()
	var v := axis.cross(u).normalized()
	var length := a.distance_to(b)
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var d0 := u * cos(a0) + v * sin(a0)
		var d1 := u * cos(a1) + v * sin(a1)
		var p := [a + d0 * ra, a + d1 * ra, b + d1 * rb, b + d0 * rb]
		var uv := [Vector2(float(i) / sides, 0), Vector2(float(i + 1) / sides, 0), Vector2(float(i + 1) / sides, length * 0.5), Vector2(float(i) / sides, length * 0.5)]
		Geo.tri(st, [p[0], p[1], p[2]], [d0, d1, d1], [uv[0], uv[1], uv[2]])
		Geo.tri(st, [p[0], p[2], p[3]], [d0, d1, d0], [uv[0], uv[2], uv[3]])


# Carte de feuilles : quad centré en c, orienté selon (right, up). La normale mêle la direction depuis le centre
# de la couronne (volume d'ensemble) et depuis le centre de la touffe (relief de chaque bouquet de feuilles).
static func _card(st: SurfaceTool, c: Vector3, right: Vector3, up: Vector3, crown: Vector3, uv_rect := Rect2(0, 0, 1, 1), soft := 1.0,
		cluster := Vector3.INF, reach := 4.0) -> void:
	var p := [c - right - up, c + right - up, c + right + up, c - right + up]
	var uv := [Vector2(uv_rect.position.x, uv_rect.end.y), uv_rect.end, Vector2(uv_rect.end.x, uv_rect.position.y), uv_rect.position]
	for k in [0, 1, 2, 0, 2, 3]:
		var n: Vector3 = (p[k] - crown).normalized()
		if cluster != Vector3.INF:
			n = (n * 0.55 + (p[k] - cluster).normalized() * 0.45).normalized()
		n = (n + Vector3.UP * 0.3).normalized()
		var outer := clampf((p[k] - crown).length() / reach, 0.0, 1.0)
		st.set_color(Color(soft, outer, 0, 1))
		st.set_normal(n)
		st.set_uv(uv[k])
		st.add_vertex(p[k])


## Feuillu : tronc courbé avec empattement, charpentières en deux tronçons, rameaux secondaires,
## et des bouquets de petites cartes de feuilles au bout de chaque rameau (silhouette découpée, couronne aérée).
static func _broadleaf(rng: RandomNumberGenerator, bark: SurfaceTool, leaves: SurfaceTool, lod: int, s: float, young: bool) -> void:
	var h := 7.5 * s
	var lean := Vector3(rng.randf_range(-0.35, 0.35), 0, rng.randf_range(-0.35, 0.35)) * s
	var sides := 10 if lod == 0 else 5
	var trunk_h := h * 0.82
	var trunk: Array[Vector3] = [Vector3.ZERO]
	for k: int in [1, 2, 3]:
		var t := k / 3.0
		var wob := Vector3(rng.randf_range(-0.18, 0.18), 0, rng.randf_range(-0.18, 0.18)) * s if k < 3 else Vector3.ZERO
		trunk.append(Vector3(0, trunk_h * t, 0) + lean * t * t + wob)
	for k in 3:
		var ra := lerpf(0.27, 0.08, k / 3.0) * s
		var rb := lerpf(0.27, 0.08, (k + 1) / 3.0) * s
		_limb(bark, trunk[k], trunk[k + 1], ra * (1.2 if k == 0 else 1.0), rb, sides)
	if not young:
		# empattement : le pied s'évase en cône (qui part sous le sol) et se fond dans le tronc vers un mètre
		_limb(bark, Vector3(0, -0.35 * s, 0), trunk[1] * 0.3, 0.62 * s, 0.31 * s, sides)
	var top := trunk[3]
	var crown := Vector3(0, h * 0.66, 0) + lean * 0.6
	var radius := 3.1 * s
	var clusters: Array[Vector3] = []
	var nb := 11 if not young else 6
	for i in nb:
		# charpentières étagées le long du tronc : longues et étalées en bas, courtes et dressées en haut (couronne ovoïde)
		var u := (i + rng.randf_range(0.0, 0.8)) / nb
		var ang := i * 2.4 + rng.randf_range(-0.3, 0.3)
		var tb := lerpf(0.42, 0.97, u)
		var base := trunk[0].lerp(trunk[3], tb) if tb > 0.0 else trunk[0]
		base = Vector3(0, trunk_h * tb, 0) + lean * tb * tb
		var dir := Vector3(cos(ang), lerpf(0.25, 1.4, u) + rng.randf_range(-0.1, 0.15), sin(ang)).normalized()
		var L := radius * lerpf(1.05, 0.55, u) * rng.randf_range(0.85, 1.15)
		var mid := base + dir * L * 0.5 + Vector3(0, L * 0.05, 0)
		var tip := mid + (dir + Vector3(0, 0.3, 0)).normalized() * L * 0.5
		if lod == 0:
			_limb(bark, base, mid, lerpf(0.11, 0.06, u) * s, 0.055 * s, 6)
			_limb(bark, mid, tip, 0.055 * s, 0.02 * s, 5)
		clusters.append(tip)
		var nsub := 3 if not young else 2
		for j in nsub:
			var t := rng.randf_range(0.3, 0.95)
			var p0 := base.lerp(mid, t * 2.0) if t < 0.5 else mid.lerp(tip, t * 2.0 - 1.0)
			var d2 := (dir + Vector3(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.2, 0.9), rng.randf_range(-0.9, 0.9))).normalized()
			var p1 := p0 + d2 * L * rng.randf_range(0.3, 0.5)
			if lod == 0:
				_limb(bark, p0, p1, 0.035 * s, 0.01 * s, 4)
			clusters.append(p1)
	clusters.append(top + Vector3(0, radius * 0.35, 0))
	clusters.append(top + Vector3(rng.randf_range(-1, 1), 0.2, rng.randf_range(-1, 1)).normalized() * radius * 0.5)
	# bouquets de feuilles
	var per := 9 if lod == 0 else 2
	var size := 0.72 * s if lod == 0 else 1.9 * s
	for c in clusters:
		for k in per:
			var p := c + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 0.8), rng.randf_range(-1, 1)) * (0.65 * s if lod == 0 else 0.6 * s)
			var out := (p - crown).normalized()
			if out.length() < 0.1:
				out = Vector3.UP
			var tilt := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.4, 1), rng.randf_range(-1, 1)).normalized()
			var right := out.cross(tilt).normalized()
			if right.length() < 0.1:
				right = Vector3.RIGHT
			var up := right.cross(out).normalized()
			var sz := size * rng.randf_range(0.75, 1.25)
			_card(leaves, p, right * sz, up * sz, crown, Rect2(0, 0, 1, 1), 1.0, c, radius * 1.1)
	# quelques cartes intérieures, plus sombres, pour remplir le coeur de la couronne vu de près
	if lod == 0:
		for k in (10 if not young else 5):
			var p := crown + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 1.0), rng.randf_range(-1, 1)) * radius * 0.45
			var right := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 0.3), rng.randf_range(-1, 1)).normalized()
			var up := right.cross(Vector3(rng.randf_range(-1, 1), 1, rng.randf_range(-1, 1)).normalized()).normalized()
			_card(leaves, p, right * size * 1.3, up * size * 1.3, crown, Rect2(0, 0, 1, 1), 0.6, Vector3.INF, radius * 1.1)


static func _conifer(rng: RandomNumberGenerator, bark: SurfaceTool, leaves: SurfaceTool, lod: int, s: float) -> void:
	var h := 15.0 * s
	var sides := 8 if lod == 0 else 5
	# de loin, le tronc s'arrête sous le dernier étage (sinon sa pointe dépassait comme une antenne)
	_limb(bark, Vector3.ZERO, Vector3(0, h if lod == 0 else h * 0.8, 0), 0.3 * s, 0.04 if lod == 0 else 0.08 * s, sides)
	var crown := Vector3(0, h * 0.45, 0)
	var whorls := 13 if lod == 0 else 8
	var per := 6 if lod == 0 else 5
	for w in whorls:
		var t := float(w) / (whorls - 1)
		var y := lerpf(h * 0.16, h * 0.97, t)
		var length := lerpf(4.0, 0.7, pow(t, 0.85)) * s * rng.randf_range(0.9, 1.1)
		if lod > 0:
			# de loin : étages resserrés jusqu'au sommet, le dernier assez large pour ne pas faire de touffe claire
			y = lerpf(h * 0.16, h * 0.88, t)
			length = lerpf(4.0, 1.3, pow(t, 0.85)) * s
		var rot := rng.randf() * TAU
		for i in per:
			var ang := rot + TAU * i / per
			var dir := Vector3(cos(ang), 0, sin(ang))
			var droop := -0.28 + t * 0.2
			var along := (dir + Vector3(0, droop, 0)).normalized()
			var side := along.cross(Vector3.UP).normalized()
			var up := side.cross(along).normalized()
			# la texture du sapin est une branche horizontale (2:1) : on l'étire du tronc vers l'extérieur
			var c := Vector3(0, y, 0) + along * length * 0.5
			var flat := (side * 0.85 + up * 0.15 * (1.0 if i % 2 == 0 else -1.0)).normalized()
			if lod == 1:
				# au loin : cartes plus verticales et plus larges, pour garder du volume vu de côté
				flat = (side * 0.35 + up * 0.65).normalized()
				# cartes assez hautes pour que les étages se recouvrent : un cône plein, pas une pile d'assiettes
				_card(leaves, c, along * length * 0.55, flat * length * 0.6, crown, Rect2(0, 0, 1, 1), 1.0)
				continue
			_card(leaves, c, along * length * 0.5, flat * length * 0.26, crown, Rect2(0, 0, 1, 1), 1.0)
			if lod == 0:
				var up2 := (up * 0.8 + side * 0.2).normalized()
				_card(leaves, c, along * length * 0.5, up2 * length * 0.2, crown, Rect2(0, 0, 1, 1), 1.0)
	# flèche terminale, de près seulement : la texture de branche tournée à la verticale (la branche monte
	# au lieu d'être écrasée en rectangle clair), deux cartes croisées et étroites
	if lod == 0:
		_card(leaves, Vector3(0, h * 1.0, 0), Vector3(0, 1.3, 0) * s, Vector3(0.32, 0, 0) * s, crown, Rect2(0, 0, 1, 1), 0.8)
		_card(leaves, Vector3(0, h * 1.0, 0), Vector3(0, 1.3, 0) * s, Vector3(0, 0, 0.32) * s, crown, Rect2(0, 0, 1, 1), 0.8)


## Version lointaine (au-delà de MID_END) : quelques grandes cartes en étoile qui gardent la silhouette
## (cône pour les sapins, boule pour les feuillus), sans branches ; 16 à 30 triangles au lieu de 75 à 1 500.
static func _far(rng: RandomNumberGenerator, bark: SurfaceTool, leaves: SurfaceTool, species: String) -> void:
	if species.begins_with("sapin"):
		var s := 1.0 if species == "sapin" else 1.25
		var h := 15.0 * s
		_limb(bark, Vector3.ZERO, Vector3(0, h * 0.3, 0), 0.3 * s, 0.2 * s, 3)
		var crown := Vector3(0, h * 0.45, 0)
		for w in 5:
			var t := float(w) / 4.0
			var y := lerpf(h * 0.28, h * 0.86, t)
			var length := lerpf(3.8, 1.5, t) * s
			for i in 4:
				var ang := TAU * i / 4 + w * 0.7
				var dir := Vector3(cos(ang), -0.25, sin(ang)).normalized()
				var side := dir.cross(Vector3.UP).normalized()
				var up := side.cross(dir).normalized()
				var flat := (side * 0.2 + up * 0.8).normalized()
				_card(leaves, Vector3(0, y, 0) + dir * length * 0.5, dir * length * 0.6, flat * length * 0.8, crown, Rect2(0, 0, 1, 1), 1.0)
		return
	var young := species == "jeune"
	var s := 0.55 if young else (1.0 if species == "hetre" else 1.15)
	var h := 7.5 * s
	_limb(bark, Vector3.ZERO, Vector3(0, h * 0.5, 0), 0.3 * s, 0.15 * s, 3)
	var crown := Vector3(0, h * 0.66, 0)
	var radius := 3.1 * s
	for i in 9:
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.5, 0.9), rng.randf_range(-1, 1)).normalized()
		var c := crown + dir * radius * 0.55
		var right := dir.cross(Vector3.UP).normalized()
		if right.length() < 0.1:
			right = Vector3.RIGHT
		var up := right.cross(dir).normalized()
		_card(leaves, c, right * radius * 0.8, up * radius * 0.8, crown, Rect2(0, 0, 1, 1), 1.0, Vector3.INF, radius * 1.1)


## Lot d'arbres : crée les MultiMesh (proche + lointain) pour une liste de [espèce, Transform3D].
static func make_batch(parent: Node3D, items: Array, sector := 320.0, shadows := true) -> Array[Node3D]:
	var groups := {}
	for it in items:
		var t: Transform3D = it[1]
		var key := "%s|%d|%d" % [it[0], int(floor(t.origin.x / sector)), int(floor(t.origin.z / sector))]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(t)
	var made: Array[Node3D] = []
	for key in groups:
		var sp: String = key.split("|")[0]
		# la version lointaine sert d'« ombreur » invisible (ombre seulement) jusqu'à la limite des ombres du soleil :
		# ses quelques grandes cartes ajourées donnent une ombre tachetée crédible pour une fraction du coût. Projeter l'ombre de l'arbre détaillé
		# coûtait ~28 ms en forêt dense (des milliers de cartes de feuillage à découper dans la carte d'ombre) ;
		# la silhouette simplifiée donne une ombre tachetée presque identique pour un coût bien moindre.
		# 0 proche, 1 moyen (projette son ombre), 2 lointain, 3 « ombreur » proche
		for lod in (4 if shadows else 3):
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mesh(sp, 2 if lod == 3 else lod)
			var list: Array = groups[key]
			mm.instance_count = list.size()
			for i in list.size():
				mm.set_instance_transform(i, list[i])
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			# le feuillage n'entre pas dans le champ de distance de SDFGI : des cartes ajourées y deviennent des murs
			# pleins, et le sous-bois tombait dans le noir complet
			mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			if lod == 0:
				mmi.visibility_range_end = NEAR_END
				mmi.visibility_range_end_margin = 30.0
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif lod == 3:
				mmi.visibility_range_end = SHADOW_END
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			elif lod == 1:
				mmi.visibility_range_begin = NEAR_END
				mmi.visibility_range_begin_margin = 30.0
				mmi.visibility_range_end = MID_END
				mmi.visibility_range_end_margin = 60.0
				mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else:
				mmi.visibility_range_begin = MID_END
				mmi.visibility_range_begin_margin = 60.0
				mmi.visibility_range_end = FAR_END
				mmi.visibility_range_end_margin = 150.0
				mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(mmi)
			made.append(mmi)
	return made


## Forêts de la campagne, d'après la densité de Land.
static func plant_forests(parent: Node3D, world) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var items := []
	var step := 5.5
	# taches de sapins sur la montagne (là où Land ne met pas de forêt : altitude, rochers)
	var patches := FastNoiseLite.new()
	patches.seed = 77
	patches.frequency = 1.0 / 110.0
	patches.fractal_octaves = 3
	var z := -Land.HALF + 10.0
	while z < Land.HALF - 10.0:
		var x := -Land.HALF + 10.0
		while x < Land.HALF - 10.0:
			var px := x + rng.randf_range(-3.0, 3.0)
			var pz := z + rng.randf_range(-3.0, 3.0)
			var h: float = world.ground_height(px, pz)
			var dens := Land.forest_density(px, pz, h)
			# arbres isolés dans les prés, forêts denses ailleurs
			var p := minf(dens * 1.15, 0.97) + 0.012
			var mountain := false
			var mnt := smoothstep(-450.0, -850.0, pz)
			if mnt > 0.0 and h > 60.0 and h < 268.0:
				# montagne : sapins en taches et en lisières sur les pentes praticables, falaises nues
				var gx: float = world.ground_height(px + 3.0, pz) - h
				var gz: float = world.ground_height(px, pz + 3.0) - h
				var slope := Vector2(gx, gz).length() / 3.0
				var patch := smoothstep(-0.15, 0.35, patches.get_noise_2d(px, pz))
				var pm := mnt * patch * smoothstep(1.1, 0.45, slope) * smoothstep(268.0, 215.0, h) * 0.85
				if pm > p:
					p = pm
					mountain = true
			if Land.water_distance(px, pz) < 6.0 or not Land.is_wild(px, pz, 30.0):
				p = 0.0
			if rng.randf() < p:
				var conifer := mountain or h > 95.0 or rng.randf() < 0.3
				var sp: String = ("sapin" if rng.randf() < 0.6 else "sapin2") if conifer else ("hetre" if rng.randf() < 0.55 else ("hetre2" if rng.randf() < 0.7 else "jeune"))
				var sc := rng.randf_range(0.8, 1.25)
				var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.9, 1.1), sc))
				items.append([sp, Transform3D(b, Vector3(px, h - 0.15, pz))])
			x += step
		z += step
	make_batch(parent, items)
	return items.size()
