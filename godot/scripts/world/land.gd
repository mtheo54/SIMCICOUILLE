class_name Land
extends RefCounted
## Le relief du monde : collines, montagnes au nord, plateau plat pour la ville, rivière et lac à l'est,
## ruisseau et étang à l'ouest. Les hauteurs sont calculées une fois puis mises en cache (user://).

const HALF := 1536.0          # le terrain couvre 3072 x 3072 m
const SPACING := 2.0          # un sommet tous les 2 m
const RES := int(HALF * 2.0 / SPACING)
const CACHE_VERSION := 9
const LAKE := Vector2(860, 760)
## Quartier d'affaires (tours) : accolé au sud de la ville, dans le prolongement de ses rues.
const DT_MIN := Vector2(-408.0, 552.0)
const DT_MAX := Vector2(408.0, 888.0)
const LAKE_R := 230.0
const LAKE_LEVEL := 12.0
const POND := Vector2(-900, 520)
const POND_R := 120.0
const POND_LEVEL := 17.0
const RIVER_W := 26.0
const CREEK_W := 11.0

# Identifiants des textures du sol (ordre de tools/prep_textures2.py)
const T_GRASS := 0
const T_ROCK := 1
const T_FOREST := 2
const T_GRAVEL := 3
const T_MEADOW := 4
const T_DARK := 5
const T_DRY := 6
const T_MOSS := 7
const T_DIRT := 8
const T_EARTH := 9
const T_FMOSS := 10
const T_ROOTS := 11
const TEXTURES := ["grass", "rock", "forest", "gravel", "meadow", "darkgrass", "drygrass", "moss", "dirt", "earth", "forestmoss", "roots"]
## Textures sur lesquelles pousse l'herbe en 3D
const GRASSY := [T_GRASS, T_MEADOW, T_DARK, T_DRY]

static var _hills: FastNoiseLite
static var _ridge: FastNoiseLite
static var _detail: FastNoiseLite
static var _forest: FastNoiseLite
static var _var: FastNoiseLite
static var _var2: FastNoiseLite
static var _patch: FastNoiseLite
static var _micro: FastNoiseLite
static var _crag: FastNoiseLite


static func _init_noise() -> void:
	if _hills:
		return
	_hills = FastNoiseLite.new()
	_hills.seed = 11
	_hills.frequency = 1.0 / 650.0
	_hills.fractal_octaves = 5
	_ridge = FastNoiseLite.new()
	_ridge.seed = 4
	_ridge.frequency = 1.0 / 520.0
	_ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_ridge.fractal_octaves = 6
	_crag = FastNoiseLite.new()
	_crag.seed = 61
	_crag.frequency = 1.0 / 120.0
	_crag.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_crag.fractal_octaves = 4
	_detail = FastNoiseLite.new()
	_detail.seed = 23
	_detail.frequency = 1.0 / 90.0
	_detail.fractal_octaves = 3
	_forest = FastNoiseLite.new()
	_forest.seed = 77
	_forest.frequency = 1.0 / 330.0
	_forest.fractal_octaves = 4
	_var = FastNoiseLite.new()
	_var.seed = 101
	_var.frequency = 1.0 / 240.0
	_var.fractal_octaves = 4
	_var2 = FastNoiseLite.new()
	_var2.seed = 202
	_var2.frequency = 1.0 / 70.0
	_var2.fractal_octaves = 3
	_patch = FastNoiseLite.new()
	_patch.seed = 303
	_patch.frequency = 1.0 / 38.0
	_patch.fractal_octaves = 4
	_micro = FastNoiseLite.new()
	_micro.seed = 404
	_micro.frequency = 1.0 / 7.0
	_micro.fractal_octaves = 2


## Abscisse de la rivière (est) et du ruisseau (ouest) en fonction de z.
static func river_x(z: float) -> float:
	return 820.0 + 95.0 * sin(z / 260.0) + 38.0 * sin(z / 97.0 + 1.3)


static func creek_x(z: float) -> float:
	return -880.0 + 60.0 * sin(z / 210.0 + 0.7) + 22.0 * sin(z / 71.0)


## Niveau de l'eau de la rivière : descend des montagnes (nord) jusqu'au lac.
static func river_level(z: float) -> float:
	return lerpf(70.0, LAKE_LEVEL, clampf((z + HALF) / (LAKE.y - LAKE_R * 0.6 + HALF), 0.0, 1.0))


static func creek_level(z: float) -> float:
	return lerpf(78.0, POND_LEVEL, clampf((z + HALF) / (POND.y + HALF), 0.0, 1.0))


static func _smooth(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


## Hauteur « naturelle » + aménagements, en mètres.
static func height(x: float, z: float) -> float:
	_init_noise()
	var hills := (_hills.get_noise_2d(x, z) * 0.5 + 0.5) * 70.0 + _detail.get_noise_2d(x, z) * 2.2
	var mnt_mask := _smooth(-420.0, -1150.0, z) * (1.0 - 0.75 * _smooth(-1250.0, -1530.0, z))
	var ridge := (_ridge.get_noise_2d(x, z) * 0.5 + 0.5)
	var mountains := mnt_mask * (ridge * ridge * 380.0 + 40.0)
	# arêtes rocheuses et bancs de roche : côtes déchiquetées puis strates en gradins (corniches)
	var crag := _crag.get_noise_2d(x, z) * 0.5 + 0.5
	mountains += mnt_mask * ridge * crag * crag * 55.0
	var q := mountains / 15.0
	var f := q - floorf(q)
	var terraced := (floorf(q) + smoothstep(0.2, 0.8, f)) * 15.0
	mountains = lerpf(mountains, terraced, 0.42 * mnt_mask * smoothstep(0.2, 0.5, ridge))
	var bd := maxf(absf(x), absf(z))
	var edge := _smooth(1000.0, 1350.0, bd) * (1.0 - _smooth(1380.0, 1530.0, bd)) * 70.0 * (0.6 + 0.4 * ridge)
	var h := 16.0 + hills + mountains + edge
	# plateau de la ville (et du quartier d'affaires) : parfaitement plat, raccordé en douceur
	var dc := minf(maxf(absf(x), absf(z)) - (Game.CITY_HALF + 24.0), downtown_dist(x, z) - 24.0)
	h = lerpf(Game.CITY_H, h, _smooth(0.0, 190.0, dc))
	if plaza_lawn(x, z, 1.0):
		h = Game.CITY_H + LAWN_H
	# rivière (vallée + lit)
	if z < LAKE.y:
		h = _carve(h, absf(x - river_x(z)), RIVER_W, river_level(z), 0.22)
	if z < POND.y:
		h = _carve(h, absf(x - creek_x(z)), CREEK_W, creek_level(z), 0.28)
	# lac et étang
	h = _bowl(h, Vector2(x, z), LAKE, LAKE_R, LAKE_LEVEL)
	h = _bowl(h, Vector2(x, z), POND, POND_R, POND_LEVEL)
	return h


static func _carve(h: float, d: float, w: float, level: float, bank: float) -> float:
	var bed := level - 2.6 + 1.6 * _smooth(0.0, w * 0.5, d)
	var shore := level + 0.6 + maxf(0.0, d - w * 0.5) * bank
	return minf(h, bed if d < w * 0.5 else shore)


static func _bowl(h: float, p: Vector2, c: Vector2, r: float, level: float) -> float:
	var ang := atan2(p.y - c.y, p.x - c.x)
	var rr := r * (1.0 + 0.16 * sin(ang * 3.0 + 1.0) + 0.08 * sin(ang * 7.0))
	var d := p.distance_to(c)
	if d < rr:
		return minf(h, level - 1.0 - 5.0 * _smooth(rr, rr * 0.4, d))
	return minf(h, level + 0.6 + (d - rr) * 0.2)


## Distance à l'eau la plus proche (pour les berges, les forêts, l'herbe).
static func water_distance(x: float, z: float) -> float:
	var d := 1e9
	if z < LAKE.y:
		d = minf(d, absf(x - river_x(z)) - RIVER_W * 0.5)
	if z < POND.y:
		d = minf(d, absf(x - creek_x(z)) - CREEK_W * 0.5)
	d = minf(d, Vector2(x, z).distance_to(LAKE) - LAKE_R * 1.05)
	d = minf(d, Vector2(x, z).distance_to(POND) - POND_R * 1.05)
	return d


## Densité de forêt entre 0 et 1 (hors ville, hors eau, moins en altitude).
static func forest_density(x: float, z: float, h: float) -> float:
	_init_noise()
	var dc := minf(maxf(absf(x), absf(z)) - Game.CITY_HALF, downtown_dist(x, z))
	if dc < 60.0:
		return 0.0
	var f := _smooth(0.05, 0.38, _forest.get_noise_2d(x, z))
	f *= _smooth(60.0, 200.0, dc)
	f *= _smooth(4.0, 26.0, water_distance(x, z))
	f *= 1.0 - _smooth(170.0, 260.0, h)
	return f


## Ce qu'il y a dans la ville à cet endroit : 0 = hors ville, 1 = rue ou Grande Place, 2 = quartier.
## Les quatre pelouses de la Grande Place (voir City._plaza) : vraie herbe du terrain, un peu surélevée.
static func plaza_lawn(x: float, z: float, margin := 0.0) -> bool:
	var half := Game.PLOT * 0.5
	var cx := half * 0.62
	var cz := half * 0.66
	return absf(absf(x) - cx) < half * 0.28 + margin and absf(absf(z) - cz) < half * 0.25 + margin


const LAWN_H := 0.18


## Distance au rectangle du quartier d'affaires (négative dedans).
static func downtown_dist(x: float, z: float) -> float:
	var c := (DT_MIN + DT_MAX) * 0.5
	var e := (DT_MAX - DT_MIN) * 0.5
	var d := Vector2(absf(x - c.x), absf(z - c.y)) - e
	return Vector2(maxf(d.x, 0.0), maxf(d.y, 0.0)).length() + minf(maxf(d.x, d.y), 0.0)


## Vrai hors de la ville et du quartier d'affaires (avec une marge), là où la nature a le droit de pousser.
static func is_wild(x: float, z: float, margin: float) -> bool:
	return maxf(absf(x), absf(z)) >= Game.CITY_HALF + margin and downtown_dist(x, z) >= margin


static func city_kind(x: float, z: float) -> int:
	if downtown_dist(x, z) < 1.0:
		return 1         # quartier d'affaires : dalles et rues, pas d'herbe
	var lim := Game.CITY_HALF + 8.0
	if absf(x) > lim or absf(z) > lim:
		return 0
	var half := Game.PLOT * 0.5
	if absf(x) < half and absf(z) < half:
		return 3 if plaza_lawn(x, z) else 1
	for v in [x, z]:
		var k := fposmod(v + Game.PITCH * 0.5, Game.PITCH)
		if k < Game.STREET * 0.5 + 0.5 or k > Game.PITCH - Game.STREET * 0.5 - 0.5:
			return 1
	return 2


## Images de hauteur, de contrôle (2 textures mélangées par pixel) et de couleur pour Terrain3D.
## Chaque pixel reçoit un poids pour chaque sol possible ; on garde les deux plus forts et on les mélange.
static func build_maps() -> Array[Image]:
	var hp := "user://terrain_h_v%d.res" % CACHE_VERSION
	var cp := "user://terrain_c_v%d.res" % CACHE_VERSION
	var kp := "user://terrain_k_v%d.res" % CACHE_VERSION
	if ResourceLoader.exists(hp) and ResourceLoader.exists(cp) and ResourceLoader.exists(kp):
		var hi: Image = load(hp)
		var ci: Image = load(cp)
		var ki: Image = load(kp)
		if hi and ci and ki and hi.get_width() == RES:
			return [hi, ci, ki]
	_init_noise()
	var himg := Image.create_empty(RES, RES, false, Image.FORMAT_RF)
	var cimg := Image.create_empty(RES, RES, false, Image.FORMAT_RF)
	var kimg := Image.create_empty(RES, RES, false, Image.FORMAT_RGBA8)
	var hbuf := PackedFloat32Array()
	hbuf.resize(RES * RES)
	for j in RES:
		var z := -HALF + j * SPACING
		for i in RES:
			var h := height(-HALF + i * SPACING, z)
			hbuf[j * RES + i] = h
			himg.set_pixel(i, j, Color(h, 0, 0, 1))
	var grass_order := [T_DRY, T_MEADOW, T_GRASS, T_DARK]
	var w := PackedFloat32Array()
	w.resize(12)
	for j in RES:
		var z := -HALF + j * SPACING
		var j0 := maxi(j - 1, 0)
		var j1 := mini(j + 1, RES - 1)
		for i in RES:
			var x := -HALF + i * SPACING
			var h := hbuf[j * RES + i]
			var dx := hbuf[j * RES + mini(i + 1, RES - 1)] - hbuf[j * RES + maxi(i - 1, 0)]
			var dz := hbuf[j1 * RES + i] - hbuf[j0 * RES + i]
			var ny := 1.0 / sqrt(1.0 + (dx * dx + dz * dz) / (4.0 * SPACING * SPACING))
			var slope := 1.0 - ny
			w.fill(0.0)
			var v := _var.get_noise_2d(x, z)
			var v2 := _var2.get_noise_2d(x, z)
			var pt := _patch.get_noise_2d(x, z) + _micro.get_noise_2d(x, z) * 0.28
			var wd := water_distance(x, z)
			var ck := city_kind(x, z)
			var dryness := 0.0
			if ck == 1:
				w[T_EARTH] = 1.0
			else:
				# herbes : mélange continu sec -> pré -> gazon -> herbe sombre
				dryness = clampf(v * 0.75 + v2 * 0.3 + smoothstep(90.0, 220.0, h) * 0.9 - smoothstep(60.0, 5.0, wd) * 0.6, -1.0, 1.0)
				if ck == 3:
					dryness = -0.35                   # gazon de la place : vert et régulier
				elif ck == 2:
					dryness = dryness * 0.45 - 0.15   # pelouses de la ville plus vertes et plus régulières
				var t := clampf((1.0 - dryness) * 0.5 * 3.0, 0.0, 2.999)
				var gi := int(t)
				var f := smoothstep(0.25, 0.75, t - gi)
				w[grass_order[gi]] += 1.0 - f
				w[grass_order[gi + 1]] += f
				# trous de terre nue (moins nombreux dans les pelouses de la ville)
				var hole_th := 0.5 if ck == 0 else (0.68 if ck == 2 else 2.0)
				var hole := smoothstep(hole_th, hole_th + 0.14, pt)
				w[T_DIRT if v2 > -0.1 else T_EARTH] += hole * 1.6
				# mousse dans les coins humides
				if ck == 0:
					w[T_MOSS] += smoothstep(0.25, 0.6, v2) * smoothstep(90.0, 20.0, wd) * 1.2
				# forêts
				var fd := forest_density(x, z, h)
				if fd > 0.0:
					var fk := smoothstep(0.15, 0.55, fd) * 1.8
					var fv := _micro.get_noise_2d(x * 0.15, z * 0.15)
					w[T_FOREST if fv < -0.15 else (T_FMOSS if fv < 0.25 else T_ROOTS)] += fk
				# berges : graviers au bord de l'eau, terre boueuse un peu plus loin
				if wd < 14.0:
					w[T_GRAVEL] += smoothstep(5.0, 0.0, wd) * 3.0
					w[T_EARTH] += smoothstep(14.0, 4.0, wd) * 1.4 * (0.6 + 0.4 * v2)
				# rochers : pentes raides et sommets
				w[T_ROCK] += smoothstep(0.12, 0.32, slope) * 4.0 + smoothstep(240.0, 300.0, h) * 2.5
			# les deux sols les plus forts
			var a := 0
			var b := 1
			if w[b] > w[a]:
				a = 1
				b = 0
			for k in range(2, 12):
				if w[k] > w[a]:
					b = a
					a = k
				elif w[k] > w[b]:
					b = k
			var blend := w[b] / maxf(w[a] + w[b], 0.0001)
			var c := Terrain3DUtil.enc_base(a) | Terrain3DUtil.enc_overlay(b) | Terrain3DUtil.enc_blend(int(blend * 255.0))
			cimg.set_pixel(i, j, Color(Terrain3DUtil.as_float(c), 0, 0, 1))
			# couleur : variations de teinte à grande échelle, herbes plus chaudes au sec, plus sombres sous les arbres
			var lum := 0.9 + _hills.get_noise_2d(x * 3.0, z * 3.0) * 0.1 + v2 * 0.05 + _micro.get_noise_2d(x, z) * 0.025
			var warm := maxf(dryness, 0.0) * 0.08
			var shade := 1.0 - smoothstep(0.2, 0.7, forest_density(x, z, h)) * 0.18 if ck == 0 else 1.0
			kimg.set_pixel(i, j, Color(clampf(lum * shade * (1.0 + warm), 0.0, 1.0), clampf(lum * shade, 0.0, 1.0), clampf(lum * shade * (1.0 - warm * 1.6), 0.0, 1.0), 0.5))
	ResourceSaver.save(himg, hp)
	ResourceSaver.save(cimg, cp)
	ResourceSaver.save(kimg, kp)
	return [himg, cimg, kimg]
