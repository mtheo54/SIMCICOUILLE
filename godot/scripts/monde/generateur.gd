class_name GenMonde
extends RefCounted
## Générateur du MONDE DU DESSUS (médiéval-fantastique), entièrement déterminé par une graine :
## la même graine redonne le même monde, une nouvelle graine (création d'un monde) en donne un autre.
##
## - Relief toujours en mouvement : grandes collines, ondulations moyennes et petites bosses partout
##   (jamais de plaine parfaitement plate), plus le relief propre à chaque biome.
## - Biomes tirés de deux cartes (température, humidité) et de deux masques (montagnes, magie) :
##   prairie, forêt, marais, désert, toundra, montagnes, forêt enchantée. Ils se mélangent sur une bande
##   étroite : les frontières restent nettes (style dessin animé) sans marche dans le relief.
## - Ville médiévale fortifiée au centre, sur un plateau aplani avec une butte pour le château ; routes
##   qui partent des quatre portes ; champs cultivés autour des murs ; grandes montagnes au bord du monde.

const TAILLE := 1600.0                 # côté du monde (m), centré sur l'origine
const PAS := 4.0                       # taille d'une facette du terrain (m)
const N := int(TAILLE / PAS) + 1       # sommets par côté
const NIVEAU_EAU := -6.0
const R_VILLE := 100.0                 # rayon des remparts
const R_PLATEAU := 135.0

enum B { PRAIRIE, FORET, MARAIS, DESERT, TOUNDRA, MONTAGNE, ENCHANTEE }
const NOMS := ["Prairie", "Forêt", "Marais", "Désert", "Toundra", "Montagnes", "Forêt enchantée"]
const COULEURS := [Color(0.47, 0.76, 0.3), Color(0.26, 0.56, 0.22), Color(0.34, 0.44, 0.26), Color(0.94, 0.8, 0.5),
	Color(0.9, 0.94, 0.98), Color(0.45, 0.6, 0.32), Color(0.5, 0.42, 0.78)]
const C_ROCHE := Color(0.55, 0.53, 0.53)
const C_NEIGE := Color(0.95, 0.97, 1.0)
const C_SABLE := Color(0.93, 0.85, 0.6)
const C_ROUTE := Color(0.66, 0.5, 0.33)
const C_PAVE := Color(0.62, 0.6, 0.58)
const C_FOND := Color(0.85, 0.78, 0.55)

var graine := 0
var h := PackedFloat32Array()          # hauteurs, N × N
var couleur := PackedColorArray()      # couleur de chaque sommet
var biome := PackedByteArray()         # biome dominant de chaque sommet
var ao := PackedFloat32Array()         # occlusion des creux : < 1 dans les vallons, > 1 sur les crêtes
var marque := PackedByteArray()        # 0 rien, 1 route, 2 rue pavée, 3 place, 4 champ, 5 eau perchée (lac, bassin)
## voies à 1 m près : distance signée au bord, 3 octets par mètre carré (rue pavée, place, route) ; 0.5 = bord, 1/8 par mètre
const VOIES := int(TAILLE)
var voies := PackedByteArray()
var h_ville := 6.0
var routes: Array = []                 # polylignes (Array de Vector2) des routes de campagne
var rues: Array = []                   # segments [a, b] des rues de la ville
var portes: Array = []                 # [position Vector2, angle]
var plateaux: Array = []               # [centre Vector2, rayon, hauteur, phase1, phase2] : mesas à falaises
## chutes d'eau : {haut: Vector3, bas: Vector3, dir: Vector2, largeur, lac: [Vector3, rayon] ou [], bassin: [Vector3, rayon] ou [],
## canal: [Vector3 début, Vector3 fin] ou []}
var cascades: Array = []

var _relief := FastNoiseLite.new()
var _onde := FastNoiseLite.new()
var _bosse := FastNoiseLite.new()
var _temp := FastNoiseLite.new()
var _humi := FastNoiseLite.new()
var _mont := FastNoiseLite.new()
var _crete := FastNoiseLite.new()
var _magie := FastNoiseLite.new()
var _dune := FastNoiseLite.new()


func _init(g: int) -> void:
	graine = g
	var i := 0
	for n in [_relief, _onde, _bosse, _temp, _humi, _mont, _crete, _magie, _dune]:
		(n as FastNoiseLite).seed = g * 31 + i * 1013
		(n as FastNoiseLite).noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		i += 1
	_relief.frequency = 1.0 / 260.0
	_relief.fractal_octaves = 4
	_onde.frequency = 1.0 / 70.0
	_onde.fractal_octaves = 2
	_bosse.frequency = 1.0 / 19.0
	_bosse.fractal_octaves = 1
	_temp.frequency = 1.0 / 650.0
	_temp.fractal_octaves = 2
	_humi.frequency = 1.0 / 520.0
	_humi.fractal_octaves = 2
	_mont.frequency = 1.0 / 620.0
	_mont.fractal_octaves = 2
	_crete.frequency = 1.0 / 280.0
	_crete.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_crete.fractal_octaves = 4
	_magie.frequency = 1.0 / 430.0
	_magie.fractal_octaves = 2
	_dune.frequency = 1.0 / 90.0
	# plateaux à falaises (hors de la ville et des bords)
	var rng := RandomNumberGenerator.new()
	rng.seed = g + 77
	var essais := 0
	while plateaux.size() < 9 and essais < 500:
		essais += 1
		var c := Vector2(rng.randf_range(-560, 560), rng.randf_range(-560, 560))
		if c.length() < 330.0:
			continue
		var loin := true
		for pl in plateaux:
			if c.distance_to(pl[0]) < 190.0:
				loin = false
		if loin:
			plateaux.append([c, rng.randf_range(45.0, 85.0), rng.randf_range(20.0, 38.0), rng.randf() * TAU, rng.randf() * TAU])


## Poids des biomes en un point (somme = 1)
func poids(x: float, z: float) -> PackedFloat32Array:
	var t := clampf(_temp.get_noise_2d(x, z) * 2.0, -1.0, 1.0)
	var u := clampf(_humi.get_noise_2d(x, z) * 2.0, -1.0, 1.0)
	var m := _mont.get_noise_2d(x, z) * 2.0
	var e := _magie.get_noise_2d(x, z) * 2.0
	var w := PackedFloat32Array()
	w.resize(7)
	w[B.PRAIRIE] = 1.0 - Vector2(t, u).distance_to(Vector2(0.0, -0.1)) * 1.5
	w[B.FORET] = 1.0 - Vector2(t, u).distance_to(Vector2(-0.1, 0.6)) * 1.5
	w[B.MARAIS] = 1.0 - Vector2(t, u).distance_to(Vector2(0.55, 0.85)) * 1.8
	w[B.DESERT] = 1.0 - Vector2(t, u).distance_to(Vector2(0.8, -0.65)) * 1.6
	w[B.TOUNDRA] = 1.0 - Vector2(t, u).distance_to(Vector2(-0.85, -0.2)) * 1.6
	w[B.MONTAGNE] = (m - 0.35) * 3.0
	w[B.ENCHANTEE] = (e - 0.55) * 4.0
	# autour de la ville : prairie (on bâtit sur du plat et de l'herbe)
	var r := Vector2(x, z).length()
	w[B.PRAIRIE] += clampf(1.0 - (r - R_PLATEAU) / 220.0, 0.0, 1.0) * 6.0
	var s := 0.0
	for i in 7:
		var v := maxf(w[i], 0.0)
		v = v * v * v * v
		w[i] = v
		s += v
	if s < 1e-6:
		w[B.PRAIRIE] = 1.0
		s = 1.0
	for i in 7:
		w[i] /= s
	return w


## Relief d'un biome (avant la ville et les bords)
func _h_biome(b: int, x: float, z: float, base: float) -> float:
	match b:
		B.PRAIRIE:
			return base
		B.FORET:
			return base * 1.25 + 2.0
		B.MARAIS:
			return base * 0.25 + NIVEAU_EAU + 0.6
		B.DESERT:
			var d := absf(sin((x * 0.6 + z * 0.35) / 28.0 + _dune.get_noise_2d(x, z) * 3.0))
			return base * 0.45 + 1.5 + d * d * 4.0
		B.TOUNDRA:
			return base * 1.1 + 4.0
		B.MONTAGNE:
			var c := maxf(_crete.get_noise_2d(x, z), 0.0)
			var hm := pow(c, 1.6) * 105.0
			# marches de falaise : le relief monte par paliers (plus lisible, plus spectaculaire)
			hm = lerpf(hm, floor(hm / 9.0) * 9.0 + 9.0 * smoothstep(0.6, 1.0, fmod(hm / 9.0, 1.0)), 0.45)
			return base + 8.0 + hm
		B.ENCHANTEE:
			return base * 1.4 + 3.0 + absf(_bosse.get_noise_2d(x * 0.4, z * 0.4)) * 10.0
	return base


func hauteur_brute(x: float, z: float, w: PackedFloat32Array) -> float:
	# relief permanent : grandes collines + ondulations + petites bosses
	var base := _relief.get_noise_2d(x, z) * 30.0 + _onde.get_noise_2d(x, z) * 6.0 + _bosse.get_noise_2d(x, z) * 1.2
	var hh := 0.0
	for i in 7:
		if w[i] > 0.001:
			hh += w[i] * _h_biome(i, x, z, base)
	# plateaux : bord découpé, falaise presque verticale sur deux facettes
	for pl in plateaux:
		var c: Vector2 = pl[0]
		var d := Vector2(x, z).distance_to(c)
		if d > float(pl[1]) * 1.5 + 10.0:
			continue
		hh += float(pl[2]) * _plateau_k(pl, x, z) * (1.0 + _bosse.get_noise_2d(x, z) * 0.04)
	# bord du monde : une couronne de grandes montagnes
	var bord := maxf(absf(x), absf(z))
	var kb := smoothstep(TAILLE * 0.5 - 140.0, TAILLE * 0.5 - 10.0, bord)
	hh += kb * (90.0 + maxf(_crete.get_noise_2d(x * 1.7, z * 1.7), 0.0) * 120.0)
	return hh


func rayon_plateau(pl: Array, ang: float) -> float:
	return float(pl[1]) * (1.0 + 0.2 * sin(3.0 * ang + float(pl[3])) + 0.1 * sin(5.0 * ang + float(pl[4])))


func _plateau_k(pl: Array, x: float, z: float) -> float:
	var v := Vector2(x, z) - (pl[0] as Vector2)
	var r := rayon_plateau(pl, v.angle())
	return smoothstep(r + 5.0, r - 2.0, v.length())


func _creuser(c: Vector2, rayon: float, niveau_fond: float, m := 5) -> void:
	var r := int(ceil(rayon / PAS)) + 1
	for dj in range(-r, r + 1):
		for di in range(-r, r + 1):
			var q := c + Vector2(di, dj) * PAS
			var d := q.distance_to(c)
			if d > rayon:
				continue
			var k := idx(q.x, q.y)
			var f := lerpf(niveau_fond, h[k], smoothstep(rayon * 0.45, rayon, d))
			h[k] = minf(h[k], f)
			if d < rayon * 0.8:
				marque[k] = m


## Hauteurs min et max autour du périmètre d'un bassin (empêche tout lac flottant sur une pente ou falaise)
func _bord_bassin(centre: Vector2, rayon: float) -> Vector2:
	var h_min := 1e9
	var h_max := -1e9
	for i in 16:
		var a := float(i) * TAU / 16.0
		var q := centre + Vector2(cos(a), sin(a)) * (rayon * 1.05)
		var hh := hauteur(q.x, q.y)
		h_min = minf(h_min, hh)
		h_max = maxf(h_max, hh)
	return Vector2(h_min, h_max)


## Lacs perchés et chutes d'eau des plateaux, sources des montagnes (après le relief, avant les couleurs)
func _cascades(rng: RandomNumberGenerator) -> void:
	cascades.clear()
	for pl in plateaux:
		var c: Vector2 = pl[0]
		var haut := hauteur(c.x, c.y)
		var ang := rng.randf() * TAU
		var dirn := Vector2(cos(ang), sin(ang))
		# bord de la falaise dans cette direction
		var bord := c
		for s in 200:
			var q := c + dirn * float(s)
			if hauteur(q.x, q.y) < haut - float(pl[2]) * 0.5:
				break
			bord = q
		var pl_lac := c + dirn * (c.distance_to(bord) * 0.42)
		var b_lac := _bord_bassin(pl_lac, 13.0)
		var niveau := minf(haut - 1.0, b_lac.x - 0.35)
		_creuser(pl_lac, 14.0, niveau - 3.2)
		# canal du lac jusqu'au bord
		var debut := pl_lac + dirn * 10.0
		var fin := bord - dirn * 1.0
		var L := debut.distance_to(fin)
		for s in int(L / 2.0) + 1:
			var q := debut.lerp(fin, float(s) * 2.0 / maxf(L, 1.0))
			for o in [-2.0, 0.0, 2.0]:
				var qq: Vector2 = q + Vector2(-dirn.y, dirn.x) * float(o)
				var k := idx(qq.x, qq.y)
				h[k] = minf(h[k], niveau - 1.0)
				marque[k] = 5
		# on descend vraiment jusqu'au pied plat de la falaise
		var pied := bord + dirn * 6.0
		for s in 7:
			var suiv := pied + dirn * 3.0
			if hauteur(pied.x, pied.y) - hauteur(suiv.x, suiv.y) < 1.2:
				break
			pied = suiv
		var hb := hauteur(pied.x, pied.y)
		var bassin := []
		var niveau_bas := hb - 0.15
		if hb < NIVEAU_EAU + 1.5:
			niveau_bas = NIVEAU_EAU
		else:
			var c_bas := pied + dirn * 3.0
			var b_bas := _bord_bassin(c_bas, 10.0)
			if b_bas.y - b_bas.x <= 4.5 and b_bas.x > NIVEAU_EAU + 0.6:
				niveau_bas = b_bas.x - 0.35
				_creuser(c_bas, 11.0, niveau_bas - 2.4)
				bassin = [Vector3(c_bas.x, niveau_bas, c_bas.y), 10.0]
		cascades.append({"haut": Vector3(bord.x, niveau - 0.2, bord.y), "bas": Vector3(pied.x, niveau_bas, pied.y), "dir": dirn,
			"largeur": rng.randf_range(5.0, 8.0), "lac": [Vector3(pl_lac.x, niveau - 0.3, pl_lac.y), 13.0], "bassin": bassin,
			"canal": [Vector3(debut.x, niveau - 0.3, debut.y), Vector3(fin.x, niveau - 0.3, fin.y)]})
	# sources des montagnes : là où la roche tombe de plus de 18 m en quelques mètres
	var trouvees: Array[Vector2] = []
	for j in range(-60, 61, 2):
		for i in range(-60, 61, 2):
			if trouvees.size() >= 7:
				break
			var p := Vector2(i, j) * 12.0 + Vector2(rng.randf_range(-5, 5), rng.randf_range(-5, 5))
			if absf(p.x) > TAILLE * 0.5 - 170.0 or absf(p.y) > TAILLE * 0.5 - 170.0 or p.length() < 300.0:
				continue
			if biome_en(p.x, p.y) != B.MONTAGNE:
				continue
			var hp := hauteur(p.x, p.y)
			var g := Vector2(hauteur(p.x + 3, p.y) - hauteur(p.x - 3, p.y), hauteur(p.x, p.y + 3) - hauteur(p.x, p.y - 3))
			if g.length() < 0.01:
				continue
			var dirn := -g.normalized()
			var q := p + dirn * 10.0
			if hp - hauteur(q.x, q.y) < 18.0 or hp > 70.0:
				continue
			var proche := false
			for t in trouvees:
				if t.distance_to(p) < 180.0:
					proche = true
			if proche:
				continue
			# on descend la pente jusqu'au pied
			var pied := q
			for s in 15:
				var r := pied + dirn * 4.0
				if hauteur(pied.x, pied.y) - hauteur(r.x, r.y) < 1.0:
					break
				pied = r
			var hb := hauteur(pied.x, pied.y)
			var bassin := []
			var niveau_bas := hb - 0.15
			if hb < NIVEAU_EAU + 1.5:
				niveau_bas = NIVEAU_EAU
			else:
				var c_bas := pied + dirn * 2.0
				var b_bas := _bord_bassin(c_bas, 8.0)
				if b_bas.y - b_bas.x <= 4.0 and b_bas.x > NIVEAU_EAU + 0.6:
					niveau_bas = b_bas.x - 0.35
					_creuser(c_bas, 9.0, niveau_bas - 2.2)
					bassin = [Vector3(c_bas.x, niveau_bas, c_bas.y), 8.0]
			trouvees.append(p)
			cascades.append({"haut": Vector3(p.x, hp - 0.3, p.y), "bas": Vector3(pied.x, niveau_bas, pied.y), "dir": dirn,
				"largeur": rng.randf_range(3.0, 5.0), "lac": [], "bassin": bassin, "canal": []})


func _flatten_ville(x: float, z: float, hh: float) -> float:
	var r := Vector2(x, z).length()
	var k := smoothstep(R_PLATEAU + 70.0, R_PLATEAU, r)
	var hv := h_ville + _bosse.get_noise_2d(x, z) * 0.25
	# butte du château (au nord de la ville)
	var dc := Vector2(x, z).distance_to(Vector2(0, -52))
	hv += smoothstep(32.0, 14.0, dc) * 7.0
	return lerpf(hh, hv, k)


func generer() -> void:
	var t0 := Time.get_ticks_msec()
	h.resize(N * N)
	couleur.resize(N * N)
	biome.resize(N * N)
	marque.resize(N * N)
	marque.fill(0)
	voies.resize(VOIES * VOIES * 3)
	voies.fill(0)
	var wc := poids(0, 0)
	h_ville = maxf(hauteur_brute(0, 0, wc), NIVEAU_EAU + 7.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = graine
	for j in N:
		var z := -TAILLE * 0.5 + j * PAS
		for i in N:
			var x := -TAILLE * 0.5 + i * PAS
			var w := poids(x, z)
			var hh := _flatten_ville(x, z, hauteur_brute(x, z, w))
			var k := j * N + i
			h[k] = hh
			var best := 0
			var c := Color(0, 0, 0)
			for b in 7:
				c += COULEURS[b] * w[b]
				if w[b] > w[best]:
					best = b
			biome[k] = best
			couleur[k] = c
	_cascades(rng)
	_tracer_ville()
	_tracer_routes(rng)
	_colorier(rng)
	_occlusion()
	print("monde : graine %d, %d × %d sommets, %d ms" % [graine, N, N, Time.get_ticks_msec() - t0])


## Ombre des creux : on compare chaque sommet à la moyenne du relief autour (8 m et 24 m)
func _occlusion() -> void:
	ao.resize(N * N)
	for j in N:
		for i in N:
			var k := j * N + i
			var s1 := 0.0
			var s2 := 0.0
			var n1 := 0
			var n2 := 0
			for d in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
				var a: Vector2i = Vector2i(i, j) + d
				var b: Vector2i = Vector2i(i, j) + d * 3
				if a.x >= 0 and a.x < N and a.y >= 0 and a.y < N:
					s1 += h[a.y * N + a.x]
					n1 += 1
				if b.x >= 0 and b.x < N and b.y >= 0 and b.y < N:
					s2 += h[b.y * N + b.x]
					n2 += 1
			var creux := (h[k] - s1 / maxf(n1, 1)) * 0.06 + (h[k] - s2 / maxf(n2, 1)) * 0.02
			ao[k] = clampf(1.0 + creux, 0.62, 1.12)


## Normale lissée du relief en un sommet
func normale(i: int, j: int) -> Vector3:
	var a := h[j * N + clampi(i - 1, 0, N - 1)]
	var b := h[j * N + clampi(i + 1, 0, N - 1)]
	var c := h[clampi(j - 1, 0, N - 1) * N + i]
	var d := h[clampi(j + 1, 0, N - 1) * N + i]
	return Vector3(a - b, 2.0 * PAS, c - d).normalized()


## Part d'une matière (1 route, 2 rue, 3 place) : 0.5 au bord, plus de 0.5 dedans
func part(x: float, z: float, m: int) -> float:
	var canal: int = [2, 2, 0, 1][m]
	var fx := clampf(x + TAILLE * 0.5 - 0.5, 0.0, VOIES - 1.001)
	var fz := clampf(z + TAILLE * 0.5 - 0.5, 0.0, VOIES - 1.001)
	var i := int(fx)
	var j := int(fz)
	var k := (j * VOIES + i) * 3 + canal
	var l := VOIES * 3
	return lerpf(lerpf(voies[k], voies[k + 3], fx - i), lerpf(voies[k + l], voies[k + l + 3], fx - i), fz - j) / 255.0


## Trace une voie (segment, demi-largeur) dans la carte à 1 m ; a = b donne un disque
func _voie(a: Vector2, b: Vector2, largeur: float, canal: int) -> void:
	var marge := largeur + 5.0
	var d := TAILLE * 0.5
	for j in range(maxi(int(minf(a.y, b.y) - marge + d), 0), mini(int(maxf(a.y, b.y) + marge + d), VOIES)):
		for i in range(maxi(int(minf(a.x, b.x) - marge + d), 0), mini(int(maxf(a.x, b.x) + marge + d), VOIES)):
			var q := Vector2(i + 0.5 - d, j + 0.5 - d)
			var v := 0.5 + (largeur - q.distance_to(Geometry2D.get_closest_point_to_segment(q, a, b))) / 8.0
			if v <= 0.0:
				continue
			var k := (j * VOIES + i) * 3 + canal
			voies[k] = maxi(voies[k], int(minf(v, 1.0) * 255.0))


## Cartes lues par les shaders du sol : hauteurs, couleur + occlusion, champs, voies
func textures() -> Dictionary:
	var coul := PackedByteArray()
	coul.resize(N * N * 4)
	var champ := PackedByteArray()
	champ.resize(N * N)
	for k in N * N:
		var c := couleur[k]
		coul[k * 4] = int(clampf(c.r, 0.0, 1.0) * 255.0)
		coul[k * 4 + 1] = int(clampf(c.g, 0.0, 1.0) * 255.0)
		coul[k * 4 + 2] = int(clampf(c.b, 0.0, 1.0) * 255.0)
		coul[k * 4 + 3] = int(ao[k] / 1.25 * 255.0)
		champ[k] = 255 if marque[k] == 4 else 0
	return {
		"t_hauteur": ImageTexture.create_from_image(Image.create_from_data(N, N, false, Image.FORMAT_RF, h.to_byte_array())),
		"t_couleur": ImageTexture.create_from_image(Image.create_from_data(N, N, false, Image.FORMAT_RGBA8, coul)),
		"t_champ": ImageTexture.create_from_image(Image.create_from_data(N, N, false, Image.FORMAT_R8, champ)),
		"t_voies": ImageTexture.create_from_image(Image.create_from_data(VOIES, VOIES, false, Image.FORMAT_RGB8, voies)),
	}


func idx(x: float, z: float) -> int:
	var i := clampi(int(round((x + TAILLE * 0.5) / PAS)), 0, N - 1)
	var j := clampi(int(round((z + TAILLE * 0.5) / PAS)), 0, N - 1)
	return j * N + i


## Hauteur interpolée du terrain (comme la surface affichée)
func hauteur(x: float, z: float) -> float:
	var fx := clampf((x + TAILLE * 0.5) / PAS, 0.0, N - 1.001)
	var fz := clampf((z + TAILLE * 0.5) / PAS, 0.0, N - 1.001)
	var i := int(fx)
	var j := int(fz)
	var u := fx - i
	var v := fz - j
	var a := h[j * N + i]
	var b := h[j * N + i + 1]
	var c := h[(j + 1) * N + i]
	var d := h[(j + 1) * N + i + 1]
	# même découpe en triangles que le maillage (diagonale de a vers d)
	if u > v:
		return a + (b - a) * u + (d - b) * v
	return a + (d - c) * u + (c - a) * v


func biome_en(x: float, z: float) -> int:
	return biome[idx(x, z)]


## Niveau de la surface d'eau en (x, z) : mer globale, ou lac perché / bassin de cascade
func niveau_eau(x: float, z: float) -> float:
	var niv := NIVEAU_EAU
	for c in cascades:
		for cle in ["lac", "bassin"]:
			var eau: Array = c.get(cle, [])
			if eau.is_empty():
				continue
			var ce: Vector3 = eau[0]
			var r: float = float(eau[1])
			if Vector2(x - ce.x, z - ce.z).length_squared() <= r * r:
				niv = maxf(niv, ce.y)
	return niv


func pente(x: float, z: float) -> float:
	var dx := hauteur(x + 2.0, z) - hauteur(x - 2.0, z)
	var dz := hauteur(x, z + 2.0) - hauteur(x, z - 2.0)
	return Vector2(dx, dz).length() / 4.0


func _peindre_segment(a: Vector2, b: Vector2, largeur: float, m: int, aplanir := 0.0) -> void:
	_voie(a, b, largeur, 0 if m == 2 else 2)
	var L := a.distance_to(b)
	var n := int(ceil(L / (PAS * 0.5))) + 1
	for s in n:
		var p := a.lerp(b, float(s) / maxf(n - 1, 1))
		var r := int(ceil(largeur / PAS))
		for dj in range(-r, r + 1):
			for di in range(-r, r + 1):
				var q := p + Vector2(di, dj) * PAS
				if q.distance_to(p) > largeur:
					continue
				var k := idx(q.x, q.y)
				if marque[k] < m or marque[k] == 4:
					marque[k] = m
				if aplanir > 0.0:
					h[k] = lerpf(h[k], hauteur(p.x, p.y), aplanir)


func _tracer_ville() -> void:
	rues.clear()
	portes.clear()
	var place := Vector2(0, 18)
	for g in 4:
		var a := g * PI * 0.5 + PI * 0.25       # portes en diagonale ; le château tient le nord
		var p := Vector2(sin(a), cos(a)) * R_VILLE
		portes.append([p, a])
		var vers := place + (p - place).normalized() * 16.0
		rues.append([p, vers])
		_peindre_segment(p * 1.15, vers, 3.5, 2)
	# place du marché
	_voie(place, place, 20.0, 1)
	for dj in range(-6, 7):
		for di in range(-6, 7):
			var q := place + Vector2(di, dj) * PAS
			if q.distance_to(place) < 20.0:
				marque[idx(q.x, q.y)] = 3
	# rue vers le château
	rues.append([place, Vector2(0, -30)])
	_peindre_segment(place, Vector2(0, -30), 3.0, 2)


func _sur_plateau(p: Vector2, marge := 0.0) -> bool:
	for pl in plateaux:
		var v := p - (pl[0] as Vector2)
		if v.length() < rayon_plateau(pl, v.angle()) + marge:
			return true
	return false


func _cout_route(pos: Vector2, hp: float, ang: float, dir_base: float, ligne: Array) -> float:
	var dir := Vector2(cos(ang), sin(ang))
	var q1 := pos + dir * 10.0
	var q2 := pos + dir * 24.0
	var q3 := pos + dir * 42.0
	var h1 := hauteur(q1.x, q1.y)
	var h2 := hauteur(q2.x, q2.y)
	var h3 := hauteur(q3.x, q3.y)
	var p1 := pente(q1.x, q1.y)
	var p2 := pente(q2.x, q2.y)
	var c := absf(h1 - hp) * 3.5 + absf(h2 - hp) * 1.5 + absf(h3 - hp) * 0.6
	c += p1 * 18.0 + p2 * 10.0
	if p1 > 0.42:
		c += 120.0 + (p1 - 0.42) * 200.0
	if p2 > 0.5:
		c += 80.0
	if biome_en(q1.x, q1.y) == B.MONTAGNE:
		c += 90.0
	if biome_en(q2.x, q2.y) == B.MONTAGNE:
		c += 55.0
	if biome_en(q3.x, q3.y) == B.MONTAGNE:
		c += 30.0
	if h1 > 26.0:
		c += (h1 - 26.0) * 4.5
	if _sur_plateau(q1, 14.0):
		c += 160.0
	elif _sur_plateau(q2, 16.0):
		c += 90.0
	if h1 < NIVEAU_EAU + 1.0:
		c += 140.0
	if h2 < NIVEAU_EAU + 1.0:
		c += 70.0
	if q1.length() < R_PLATEAU - 5.0:
		c += 120.0
	for k in range(maxi(ligne.size() - 3, 0)):
		if q1.distance_squared_to(ligne[k]) < 24.0 * 24.0:
			c += 100.0
			break
	c += absf(angle_difference(ang, dir_base)) * 1.8
	return c


func _tracer_routes(rng: RandomNumberGenerator) -> void:
	routes.clear()
	for p in portes:
		var pos: Vector2 = (p[0] as Vector2) * 1.12
		var dirn: Vector2 = (p[0] as Vector2).normalized()
		var ligne: Array = [pos]
		var ang := dirn.angle()
		var dir_base := ang
		for s in 70:
			ang += rng.randf_range(-0.14, 0.14) + _onde.get_noise_2d(pos.x, pos.y) * 0.1
			# la route anticipe l'eau, les montagnes, les falaises et les pentes raides
			var hp := hauteur(pos.x, pos.y)
			var meilleur := ang
			var cout_min := INF
			for essai in [-1.0, -0.7, -0.45, -0.22, 0.0, 0.22, 0.45, 0.7, 1.0]:
				var a2: float = ang + essai
				var c := _cout_route(pos, hp, a2, dir_base, ligne) + absf(essai) * 4.0
				if c < cout_min:
					cout_min = c
					meilleur = a2
			ang = meilleur
			var suiv := pos + Vector2(cos(ang), sin(ang)) * 10.0
			if absf(suiv.x) > TAILLE * 0.5 - 170.0 or absf(suiv.y) > TAILLE * 0.5 - 170.0:
				break
			var hs := hauteur(suiv.x, suiv.y)
			if hs < NIVEAU_EAU + 0.6 or suiv.length() < R_VILLE + 6.0:
				break
			if absf(hs - hp) > 5.5 or pente(suiv.x, suiv.y) > 0.62 or _sur_plateau(suiv, 8.0):
				break
			if biome_en(suiv.x, suiv.y) == B.MONTAGNE and hs > 26.0:
				break
			_peindre_segment(pos, suiv, 2.6, 1, 0.65)
			ligne.append(suiv)
			pos = suiv
		routes.append(ligne)


func _colorier(rng: RandomNumberGenerator) -> void:
	for j in N:
		var z := -TAILLE * 0.5 + j * PAS
		for i in N:
			var x := -TAILLE * 0.5 + i * PAS
			var k := j * N + i
			var c: Color = couleur[k]
			var hh: float = h[k]
			var b := biome[k]
			# pente forte : roche ; altitude : neige ; bord de l'eau : sable
			var p := 0.0
			if i > 0 and i < N - 1 and j > 0 and j < N - 1:
				p = Vector2(h[k + 1] - h[k - 1], h[k + N] - h[k - N]).length() / (2.0 * PAS)
			c = c.lerp(C_ROCHE, smoothstep(0.75, 1.1, p))
			c = c.lerp(C_NEIGE, smoothstep(62.0, 74.0, hh) * (1.0 - smoothstep(1.3, 1.8, p) * 0.6))
			if b != B.DESERT and b != B.TOUNDRA:
				c = c.lerp(C_SABLE, smoothstep(NIVEAU_EAU + 1.2, NIVEAU_EAU + 0.3, hh))
			if hh < NIVEAU_EAU - 0.5:
				c = c.lerp(C_FOND, 0.6)
			# champs cultivés autour de la ville : parcelles de 24 m en bandes de labour
			var r := Vector2(x, z).length()
			if marque[k] == 0 and r > R_PLATEAU - 15.0 and r < 330.0 and b == B.PRAIRIE and hh > NIVEAU_EAU + 1.0:
				var cx := int(floor(x / 24.0))
				var cz := int(floor(z / 24.0))
				var hs := hash(Vector2i(cx, cz) + Vector2i(graine, graine)) % 100
				if hs < 45:
					var sorte := hs % 3
					var bande := int(floor(x / 4.0)) % 2 == 0
					var cc: Color = [Color(0.95, 0.8, 0.3), Color(0.55, 0.78, 0.25), Color(0.6, 0.42, 0.25)][sorte]
					c = cc.darkened(0.12 if bande else 0.0)
					marque[k] = 4
			match marque[k]:
				5:
					c = C_FOND.lerp(C_SABLE, 0.5)
			couleur[k] = c
