class_name Piste
extends RefCounted
## Une route de skate suspendue entre les immeubles : dessinée par ses virages, puis échantillonnée tous les 3 m. Chaque échantillon a son
## repère (avant, droite, haut) : tout le reste s'y accroche (parapets, barres, tremplins, élans). Voir RouteSkate.

const PAS := 3.0
const LARGE := 7.0                       # demi-largeur
const LIEN := 30                         # échantillons par tronçon de collision (90 m)
const APPEL := 12.0                      # longueur du tremplin avant un vide
const APPEL_H := 1.15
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
## élans : [distance, place en travers] ; barres : [début, fin, place]
var sauts: Array = []
var elans: Array = []
var barres: Array = []
var ferme := false                       # circuit : la fin rejoint le début
var eleve := 0.0                         # toute la route est montée d'autant ; le relief et les quartiers sont dessinés pour son tracé d'en bas
var ouvertures: Array = []               # [début, fin, côté (+1 : droite)] : pas de parapet, on entre par là


## d : {points, boucles, vrilles, creux, sauts, elans, barres, ferme}
## points : [quartier (−1 : repère de la ville), x, z, hauteur au-dessus du sol, rayon du virage] ; les virages sont arrondis
## boucles : [rang du point d'où part la ligne droite, part de cette ligne où elle commence, rayon, tours (+ : à gauche)]
## vrilles : [début, fin, degrés] ; creux : [début, fin, profondeur 0 à 1] ; sauts : [distance, longueur du vide, 0]
var _raides := []


func _init(d: Dictionary) -> void:
	sauts = d.sauts
	elans = d.elans
	barres = d.barres
	ferme = d.get("ferme", false)
	eleve = d.get("eleve", 0.0)
	ouvertures = d.get("ouvertures", [])
	var l := _ligne(d)                           # points à plat, avec la hauteur voulue au-dessus du sol
	n = l.size()
	var sol := PackedFloat32Array()
	var y := PackedFloat32Array()
	for q in l:
		sol.append(Plan.terrain(q.x, q.z))
		y.append(sol[-1])
	y = Plan.lisser(y, 9, 5, false)
	for i in n:
		y[i] = maxf(y[i] + l[i].y, sol[i] + l[i].y * 0.8)
	if ferme:
		# la fin rejoint le début : le même sol, la même hauteur
		y.resize(n - 1)
		y = Plan.lisser(y, 7, 3, true)
		y.append(y[0])
	else:
		y[0] = sol[0] + l[0].y
		y[n - 1] = sol[n - 1] + l[n - 1].y
		y = Plan.lisser(y, 7, 3, false)
	var plat := PackedFloat32Array()             # 0 aux deux bouts, 1 ailleurs : la route se pose à plat sur la rue
	for i in n:
		plat.append(smoothstep(27.0, 57.0, mini(i, n - 1 - i) * PAS) if ferme else smoothstep(0.0, 30.0, mini(i, n - 1 - i) * PAS))
	if ferme:
		y[0] = sol[0] + l[0].y                   # le départ est au ras du sol : on y entre de côté
		y[n - 1] = y[0]
		for i in n:
			y[i] = lerpf(y[0], y[i], plat[i])
		var k := y.slice(0, n - 1)
		k = Plan.lisser(k, 4, 2, true)
		for i in n:
			y[i] = lerpf(y[0], k[i % (n - 1)], smoothstep(9.0, 40.0, mini(i, n - 1 - i) * PAS))
	else:
		var y0 := y.duplicate()
		for i in n:
			var bout := mini(i, n - 1 - i)
			y[i] = lerpf(y0[0] if i < n / 2 else y0[n - 1], y0[i], smoothstep(0.0, 36.0, bout * PAS))
		y = Plan.lisser(y, 3, 2, false)
		# toujours en descente : une colline sur le chemin est tranchée, on ne remonte pas
		var bas := y[n - 1]
		for q in d.get("boucles", []):
			_raides.append(_boucles_s(d, l, q))
		for i in range(40, n):                    # le départ, lui, monte un peu pour quitter la place
			var mini_ := 0.035
			for q in _raides:
				if i * PAS > q[0] and i * PAS < q[1]:
					mini_ = 0.085
			y[i] = minf(y[i], y[i - 1] - mini_ * PAS * smoothstep(120.0, 170.0, i * PAS))
		for i in range(n - 2, 0, -1):
			y[i] = maxf(y[i], bas + 0.015 * minf((n - 1 - i) * PAS, 3.0) * 0.0)
		y = Plan.lisser(y, 6, 3, false)
	for i in n:
		pos.append(Vector3(l[i].x, y[i] + eleve, l[i].z))
	var caps := PackedFloat32Array()
	var c0 := PackedFloat32Array()
	for i in n - 1:
		var v := pos[i + 1] - pos[i]
		caps.append(atan2(-v.x, -v.z))
	for i in n - 1:
		var j := (i + n - 2) % (n - 1) if ferme else maxi(i - 1, 0)
		c0.append(angle_difference(caps[j], caps[i]) / PAS)
	courbe = _lisser(c0, 2, ferme)
	courbe.append(courbe[0] if ferme else 0.0)
	var h0 := PackedFloat32Array()
	var v0 := PackedFloat32Array()
	for i in n - 1:
		var h := 0.0
		for q in d.get("creux", []):
			if i * PAS >= q[0] and i * PAS < q[1]:
				h = q[2]
		h0.append(h)
		var w := 0.0
		for q in d.get("vrilles", []):
			if i * PAS >= q[0] and i * PAS < q[1]:
				w = deg_to_rad(q[2]) / roundf((q[1] - q[0]) / PAS)
		v0.append(w)
	creux = _lisser(h0, 7, ferme)
	creux.append(creux[0] if ferme else 0.0)
	v0 = _lisser(v0, 5, ferme)
	v0.append(0.0)
	var vr := 0.0
	for i in n:
		var a: Vector3
		if ferme:
			a = (pos[(i + 1) % (n - 1)] - pos[(i + n - 2) % (n - 1)]).normalized()
		else:
			a = (pos[mini(i + 1, n - 1)] - pos[maxi(i - 1, 0)]).normalized()
			if i == 0 or i == n - 1:
				a = Vector3(a.x, 0, a.z).normalized()
				creux[i] = 0.0
			creux[i] *= plat[i]
		pente.append(-a.y / maxf(Vector2(a.x, a.z).length(), 0.01))
		avant.append(a)
		var dr := a.cross(Vector3.UP).normalized()
		var h := dr.cross(a)
		var roulis := clampf(courbe[i] * 17.0, -0.3, 0.3) * (1.0 - creux[i] * 0.7) * plat[i]
		h = h.rotated(a, -roulis - vr)           # le virage est relevé vers l'extérieur
		vrille.append(vr)
		vr += v0[i]
		cote.append(dr)
		haut.append(h)
		droite.append(a.cross(h).normalized())
	longueur = (n - 1) * PAS


## Le tracé à plat : lignes droites, virages arrondis, boucles ; un point tous les 3 m, y = hauteur voulue au-dessus du sol
static func _ligne(d: Dictionary) -> PackedVector3Array:
	var f: bool = d.get("ferme", false)
	var p: Array = []
	for q in d.points:
		var a := Vector2(q[1], q[2])
		if q[0] >= 0:
			var w := Plan.repere(q[0]) * Vector3(q[1], 0, q[2])
			a = Vector2(w.x, w.z)
		p.append([a, float(q[3]), float(q[4]) if q.size() > 4 else 36.0])
	var fin := PackedVector3Array()
	var m := p.size()
	for i in m if f else m:
		var a: Vector2 = p[i][0]
		if not f and (i == 0 or i == m - 1):
			fin.append(Vector3(a.x, p[i][1], a.y))
		else:
			var u: Vector2 = (a - (p[(i + m - 1) % m][0] as Vector2)).normalized()
			var w: Vector2 = ((p[(i + 1) % m][0] as Vector2) - a).normalized()
			var ang := u.angle_to(w)
			var r: float = p[i][2]
			if absf(ang) < 0.02:
				fin.append(Vector3(a.x, p[i][1], a.y))
			else:
				var t := r * tan(absf(ang) * 0.5)
				var c := a - u * t + u.orthogonal() * -signf(ang) * r
				var k := maxi(int(absf(ang) * r / 1.5), 2)
				for j in k + 1:
					var b := c + (a - u * t - c).rotated(ang * j / k)
					fin.append(Vector3(b.x, p[i][1], b.y))
		for b in d.get("boucles", []):
			if b[0] == i:
				var s0: Vector3 = fin[-1]
				var e: Vector2 = p[i + 1][0]
				var dir := (e - Vector2(s0.x, s0.z)).normalized()
				var o := Vector2(s0.x, s0.z) + dir * Vector2(s0.x, s0.z).distance_to(e) * float(b[1])
				var sens := -signf(b[3])
				var c := o + dir.orthogonal() * -sens * float(b[2])
				var k := int(absf(b[3]) * TAU * b[2] / 1.5)
				for j in k + 1:
					var g := c + (o - c).rotated(sens * absf(b[3]) * TAU * j / k)
					fin.append(Vector3(g.x, lerpf(p[i][1], p[i + 1][1], float(j) / k), g.y))
	if f:
		fin.append(fin[0])
	# tours réguliers, puis lissés : les virages s'arrondissent, les lignes droites ne bougent pas
	for passe in 2:
		var long := 0.0
		for i in fin.size() - 1:
			long += _plat(fin[i], fin[i + 1])
		var nb := roundi(long / PAS)
		var pas := long / nb
		var o := PackedVector3Array([fin[0]])
		var reste := pas
		for i in fin.size() - 1:
			var a := fin[i]
			var b := fin[i + 1]
			var e := _plat(a, b)
			while e >= reste and o.size() < nb and e > 0.0001:
				a = a.lerp(b, reste / e)
				e -= reste
				o.append(a)
				reste = pas
			reste -= e
		o.append(fin[-1])
		if passe == 0:
			for k in 3:
				var g := o.duplicate()
				var q := o.size() - 1
				for i in range(0 if f else 1, q):
					var s := Vector3.ZERO
					var c := 2 if f else mini(2, mini(i, q - i))
					for j in range(-c, c + 1):
						s += o[posmod(i + j, q)] if f else o[i + j]
					g[i] = s / (2 * c + 1)
				if f:
					g[q] = g[0]
				o = g
			if f:
				# le départ reste où il est demandé : sur sa ligne droite
				pass
		fin = o
	if f:
		# le premier point de la liste est le premier virage : on fait partir la boucle du point voulu
		var dep: Vector2 = d.depart_ici
		var j := 0
		for i in fin.size() - 1:
			if Vector2(fin[i].x, fin[i].z).distance_squared_to(dep) < Vector2(fin[j].x, fin[j].z).distance_squared_to(dep):
				j = i
		fin.resize(fin.size() - 1)
		fin = fin.slice(j) + fin.slice(0, j)
		fin.append(fin[0])
	return fin


## Où commence et finit une boucle, en mètres
static func _boucles_s(d: Dictionary, l: PackedVector3Array, q: Array) -> Array:
	var a: Array = d.points[q[0]]
	var o := Vector2(a[1], a[2])
	var j := 0
	for i in l.size():
		if Vector2(l[i].x, l[i].z).distance_squared_to(o) < Vector2(l[j].x, l[j].z).distance_squared_to(o):
			j = i
	return [j * PAS + 20.0, j * PAS + 60.0 + absf(q[3]) * TAU * q[2]]


static func _plat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _lisser(v: PackedFloat32Array, r: int, boucle := false) -> PackedFloat32Array:
	for passe in 2:
		var o := PackedFloat32Array()
		for i in v.size():
			var s := 0.0
			for k in range(-r, r + 1):
				s += v[posmod(i + k, v.size()) if boucle else clampi(i + k, 0, v.size() - 1)]
			o.append(s / (2 * r + 1))
		v = o
	return v


## Ramène une distance sur le circuit (sans effet sur une route ouverte)
func tourne(s: float) -> float:
	return fposmod(s, longueur) if ferme else s


## Repère à la distance s : [position, avant, droite, haut]
func repere(s: float) -> Array:
	s = tourne(s)
	var f := clampf(s / PAS, 0.0, n - 1.001)
	var i := int(f)
	var u := f - i
	return [pos[i].lerp(pos[i + 1], u), avant[i].lerp(avant[i + 1], u).normalized(), droite[i].lerp(droite[i + 1], u).normalized(), haut[i].lerp(haut[i + 1], u).normalized()]


## Le « haut » de la pesanteur sur la route : le vrai haut, tourné comme la route. La pente continue donc de tirer vers
## le bas de la piste, même tête en bas. x : écart à l'axe (en vrille, les bords montent ou descendent)
func haut_pesanteur(s: float, x := 0.0) -> Vector3:
	s = tourne(s)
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


func creux_en(s: float) -> float:
	var f := clampf(tourne(s) / PAS, 0.0, n - 1.001)
	return lerpf(creux[int(f)], creux[int(f) + 1], f - int(f))


## Hauteur du tremplin d'un saut
func appel(s: float) -> float:
	for v in sauts:
		if s > v[0] - APPEL and s <= v[0] + 0.5:
			return APPEL_H * pow(minf((s - v[0] + APPEL) / APPEL, 1.0), 2.0)
	return 0.0


func point(s: float, u: float, dh := 0.0) -> Vector3:
	var r := repere(s)
	return r[0] + r[2] * u * LARGE + r[3] * (profil(u, creux_en(s)) + dh)


## Ce que la planche suit exactement : point de la surface (tremplins compris) et sa normale
func surface(s: float, u: float) -> Array:
	s = tourne(s)
	var a := point(s - 0.6, u, appel(s - 0.6))
	var b := point(s + 0.6, u, appel(s + 0.6) if appel(s) == 0.0 or appel(s + 0.6) > 0.0 else appel(s) * 1.1)
	var g := point(s, maxf(u - 0.03, -1.0), appel(s))
	var d := point(s, minf(u + 0.03, 1.0), appel(s))
	return [point(s, u, appel(s)), (d - g).cross(b - a).normalized()]


## Élan qui fait franchir un vide et retomber dans l'axe de la piste, à toute vitesse (nul : pas au bord d'un vide)
func envol(s: float, u: float, vit: float, pesanteur: float) -> Vector3:
	for v in sauts:
		if s >= v[0] - 0.3 and s < v[0] + v[1] - 1.0:
			var vh := maxf(vit, 24.0)
			var d := point(retombee(v, vh), u) - point(s, u, appel(s))
			var plat := Vector3(d.x, 0, d.z)
			var t := plat.length() / vh
			return plat.normalized() * vh + Vector3.UP * (d.y / t + 0.5 * pesanteur * t)
	return Vector3.ZERO


static func retombee(v: Array, vit: float) -> float:
	return v[0] + v[1] + 8.0 + vit * 0.22


func orientation(s: float) -> Basis:
	var r := repere(s)
	return Basis(r[2], r[3], -r[1])          # -Z : l'avant


## Distance le long de la piste du point le plus proche (recherche autour de « depuis », ou partout)
func proche(p: Vector3, depuis := -1.0) -> float:
	var d2 := INF
	var j := 0
	if depuis < 0.0:
		# partout : un point sur quatre, puis on affine autour
		for i in range(0, n, 4):
			var d := pos[i].distance_squared_to(p)
			if d < d2:
				d2 = d
				j = i
		depuis = j * PAS
		d2 = INF
	var c := int(depuis / PAS)
	for k in range(c - 14, c + 23):
		var i := posmod(k, n - 1) if ferme else clampi(k, 0, n - 1)
		var d := pos[i].distance_squared_to(p)
		if d < d2:
			d2 = d
			j = i
	var s := (j + clampf((p - pos[j]).dot(avant[j]) / PAS, -0.5 if not ferme or j > 0 else -0.99, 0.5)) * PAS
	# entre deux points, l'extérieur d'un virage a un angle mort où s ne bouge plus (à faible allure, la planche y restait
	# collée) : on affine sur l'axe lissé
	var s0 := s
	for k in 3:
		var r := repere(s)
		s = clampf(s + (p - (r[0] as Vector3)).dot(r[1]) * 0.8, s0 - PAS, s0 + PAS)
		if not ferme:
			s = clampf(s, 0.0, longueur)
	return fposmod(s, longueur) if ferme else s


## Vrai si le point p (vu de dessus) est à moins de r mètres de la route
## Le même point, au niveau de la rue
func trace(i: int) -> Vector3:
	return pos[i] - Vector3(0, eleve, 0)


func gene(p: Vector3, r: float) -> bool:
	for i in range(0, n, 3):
		if Vector2(pos[i].x - p.x, pos[i].z - p.z).length_squared() < r * r:
			return true
	return false


func ouvert(s: float, c: float) -> bool:
	for o in ouvertures:
		if c == o[2] and s > o[0] and s < o[1]:
			return true
	return false


func dans_vide(s: float, marge := 0.0) -> bool:
	for v in sauts:
		if s > v[0] - marge and s < v[0] + v[1] + marge:
			return true
	return false


# ---------------------------------------------------------------- maillages

## Bande posée sur la route entre deux distances ; uv.x de 0 à 1 en travers, uv.y de 0 à 1 en long
func ruban(st: SurfaceTool, s0: float, s1: float, u0: float, u1: float, dh: float, cadre := Rect2(0, 0, 1, 1)) -> void:
	var k := maxi(int(ceil((s1 - s0) / 1.5)), 1)
	var m := maxi(int(ceil(absf(u1 - u0) * 6.0)), 1)
	for i in k:
		for j in m:
			var q := []
			for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var a: float = (i + c.y) / k
				var b: float = (j + c.x) / m
				q.append([point(lerpf(s0, s1, a), lerpf(u0, u1, b), dh + appel(lerpf(s0, s1, a))), cadre.position + cadre.size * Vector2(b, 1.0 - a)])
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
			if ouvert((i + 0.5) * PAS, c):
				continue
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
			if ouvert(s + PAS, c):
				continue
			var q := []
			for k in [i, i + 2]:
				q.append(pos[k] + droite[k] * c * (LARGE + 0.25) + haut[k] * (profil(1.0, creux[k]) + 0.67))
			r.append(q)
	return r
