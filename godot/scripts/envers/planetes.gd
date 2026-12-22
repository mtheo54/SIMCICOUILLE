class_name Planetes
extends Node3D
## L'archipel du quai de départ : de petites planètes dont on fait le tour à pied ou en skate. Le « bas » est toujours
## vers le cœur de la planète la plus proche. Des tremplins lancent de l'une à l'autre, et le dernier ramène au quai.

const PORTEE := 24.0                     # au-delà de cette distance du sol, la planète ne retient plus
## forme : boule (rayon r), tore (anneau de rayon R, tube r), pave (demi-cœur b, arrondi r)
const LISTE := [
	{"nom": "LE JARDIN", "forme": "boule", "c": Vector3(-46, 4, 26), "r": 9.0, "cs": [Color(0.05, 0.2, 0.75), Color(0.04, 0.3, 0.8), Color(0.12, 0.13, 0.62)]},
	{"nom": "L'ANNEAU", "forme": "tore", "c": Vector3(-86, 15, -2), "R": 13.0, "r": 4.2, "rot": Vector3(0.45, 0.0, 0.35), "cs": [Color(0.3, 0.08, 0.75), Color(0.4, 0.12, 0.85), Color(0.2, 0.05, 0.6)]},
	{"nom": "LE DÉ", "forme": "pave", "c": Vector3(-62, -6, 74), "b": Vector3(4.6, 4.6, 4.6), "r": 2.8, "rot": Vector3(0.35, 0.5, 0.2), "cs": [Color(0.04, 0.42, 0.8), Color(0.05, 0.3, 0.72), Color(0.08, 0.5, 0.85)]},
	{"nom": "LE GALET", "forme": "pave", "c": Vector3(4, 12, 92), "b": Vector3(9.0, 0.01, 0.01), "r": 5.4, "rot": Vector3(0.0, 0.4, 0.25), "cs": [Color(0.45, 0.16, 0.8), Color(0.3, 0.12, 0.78), Color(0.52, 0.24, 0.88)]},
	{"nom": "LA PETITE LUNE", "forme": "boule", "c": Vector3(56, -2, 48), "r": 13.0, "cs": [Color(0.4, 0.46, 0.85), Color(0.48, 0.52, 0.92), Color(0.33, 0.38, 0.78)]},
]
const QUAI := [Vector3(-16, 0, 12.5), Vector3(16, 0, 12.5)]       # départ, retour

var envers: Envers
var heros: Heros
var ici := -1                            # planète qui retient le héros
var derniere := -1                       # la dernière touchée (pour y revenir après une chute)
var compte := PackedInt32Array()
var tremplins: Array = []                # {de, vers, a, ha, b, hb, noeud, anneaux}
var vol := {}
var _eclats: Array = []                  # [planète, position, pris]
var _mm: MultiMesh
var _vues := {}
var _reperes: Array[Basis] = []
var _t := 0.0


func preparer(e: Envers) -> void:
	envers = e
	heros = e.heros
	for d in LISTE:
		_reperes.append(Basis.from_euler(d.get("rot", Vector3.ZERO)))
	compte.resize(LISTE.size())
	for i in LISTE.size():
		_planete(i)
	_poser_tremplins()
	_decorer()
	_poser_eclats()


# ---------------------------------------------------------------- le champ de pesanteur

## Le point du « cœur » vers lequel on tombe : le centre, un cercle, ou le pavé intérieur
func coeur(i: int, p: Vector3) -> Vector3:
	var d: Dictionary = LISTE[i]
	var c: Vector3 = d.c
	match d.forme:
		"tore":
			var l := _reperes[i].transposed() * (p - c)
			l.y = 0.0
			return c + _reperes[i] * ((l.normalized() if l.length() > 0.01 else Vector3.RIGHT) * float(d.R))
		"pave":
			var l := _reperes[i].transposed() * (p - c)
			var b: Vector3 = d.b
			return c + _reperes[i] * l.clamp(-b, b)
	return c


func distance(i: int, p: Vector3) -> float:
	return p.distance_to(coeur(i, p)) - float(LISTE[i].r)


func haut(i: int, p: Vector3) -> Vector3:
	var v := p - coeur(i, p)
	return v.normalized() if v.length() > 0.05 else Vector3.UP


## Point du sol de la planète i, vu depuis son centre dans la direction v
func sol(i: int, v: Vector3) -> Vector3:
	var c: Vector3 = LISTE[i].c
	var p := c + v.normalized() * 60.0
	if LISTE[i].forme == "pave":
		# sur la face visée, pas dans le coin le plus proche
		var l := _reperes[i].transposed() * v
		var t: Vector3 = (LISTE[i].b as Vector3) + Vector3.ONE * float(LISTE[i].r)
		p = c + _reperes[i] * (l / maxf(maxf(absf(l.x) / t.x, absf(l.y) / t.y), absf(l.z) / t.z))
	return coeur(i, p) + haut(i, p) * float(LISTE[i].r)


## Planète qui attire en p, ou −1
func chercher(p: Vector3) -> int:
	var m := PORTEE
	ici = -1
	if absf(p.x) < 22.5 and p.z > -2.0 and p.z < 38.5 and p.y > -3.0 and p.y < 14.0:
		return ici                       # sur le quai, le bas est en bas
	for i in LISTE.size():
		if p.distance_squared_to(LISTE[i].c) > 2500.0:
			continue
		var d := distance(i, p)
		if d < m:
			m = d
			ici = i
	return ici


# ---------------------------------------------------------------- construction

func _planete(i: int) -> void:
	var d: Dictionary = LISTE[i]
	var r := float(d.r)
	var grille: Array = []               # quadrilatères [a, b, c, d], centrés sur la planète
	if d.forme == "tore":
		var nu := 40
		var nv := 16
		var f := func(u: int, v: int) -> Vector3:
			var a := u * TAU / nu
			var b := v * TAU / nv
			var e := Vector3(cos(a), 0, sin(a))
			return e * (float(d.R) + cos(b) * r) + Vector3.UP * sin(b) * r
		for u in nu:
			for v in nv:
				grille.append([f.call(u, v), f.call(u, v + 1), f.call(u + 1, v + 1), f.call(u + 1, v)])
	else:
		var b: Vector3 = d.get("b", Vector3.ZERO)
		var n := 12
		for axe in 3:
			for sens in [-1.0, 1.0]:
				var x := Vector3.ZERO
				x[axe] = sens
				var y := Vector3.ZERO
				y[(axe + 1) % 3] = 1.0
				var z := x.cross(y)
				var f := func(u: int, v: int) -> Vector3:
					# les mailles suivent l'arrondi : tan() les répartit également
					var a := tan((float(u) / n - 0.5) * PI * 0.5)
					var c := tan((float(v) / n - 0.5) * PI * 0.5)
					var p: Vector3 = (x + y * a + z * c) * (b + Vector3.ONE * r)
					var q := p.clamp(-b, b)
					return q + (p - q).normalized() * r
				for u in n:
					for v in n:
						grille.append([f.call(u, v), f.call(u + 1, v), f.call(u + 1, v + 1), f.call(u, v + 1)])
	var br := FastNoiseLite.new()
	br.seed = 40 + i
	br.frequency = 0.09
	var rng := RandomNumberGenerator.new()
	rng.seed = i + 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var faces := PackedVector3Array()
	for q in grille:
		for t in [[0, 1, 2], [0, 2, 3]]:
			var a: Vector3 = q[t[0]]
			var b: Vector3 = q[t[1]]
			var c: Vector3 = q[t[2]]
			if (b - a).cross(c - a).length() < 0.0001:
				continue
			var m := (a + b + c) / 3.0
			# la face doit regarder dehors (sens des aiguilles d'une montre)
			var dehors := m - (_reperes[i].transposed() * (coeur(i, (d.c as Vector3) + _reperes[i] * m) - (d.c as Vector3)))
			if (b - a).cross(c - a).dot(dehors) > 0.0:
				var tmp := b
				b = c
				c = tmp
			var k := br.get_noise_3dv(m)
			var co: Color = d.cs[0 if k < -0.08 else (1 if k < 0.16 else 2)]
			co = co.lightened(rng.randf_range(0.0, 0.07))
			for v in [a, b, c]:
				st.set_color(co)
				st.add_vertex(v)
				faces.append(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/planete.gdshader")
	mat.set_shader_parameter("halo", Envers.CYAN if i % 2 == 0 else Envers.MAUVE)
	mi.material_override = mat
	mi.transform = Transform3D(_reperes[i], d.c)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	if d.forme == "boule":
		var s := SphereShape3D.new()
		s.radius = r
		cs.shape = s
	else:
		var s := ConcavePolygonShape3D.new()
		s.backface_collision = true
		s.set_faces(faces)
		cs.shape = s
	sb.add_child(cs)
	mi.add_child(sb)


static func _debout(h: Vector3, vers: Vector3) -> Basis:
	var z := vers.slide(h)
	z = z.normalized() if z.length() > 0.01 else h.cross(Vector3.RIGHT).normalized()
	return Basis(h.cross(z).normalized(), h, z)


func _planter(i: int, nom: String, v: Vector3, face := Vector3(0.3, 0.2, 1.0), ech := 1.0, dur := true) -> void:
	var p := sol(i, _reperes[i] * v)
	for t in tremplins:
		if p.distance_to(t.a) < 3.6 or p.distance_to(t.b) < 3.6:
			return                       # on n'encombre ni les départs ni les arrivées
	var n := envers._objet(self, nom, Vector3.ZERO, 0.0, dur)
	n.transform = Transform3D(_debout(haut(i, p), face).scaled(Vector3.ONE * ech), p - haut(i, p) * 0.06)


func _decorer() -> void:
	# le jardin : un bois tout autour
	for v in [Vector3(1, 0.5, 0.9), Vector3(-0.6, 1, 0.5), Vector3(0.2, -1, 0.4), Vector3(-1, -0.4, 0.6), Vector3(0.3, 0.2, -1), Vector3(0.9, -0.7, -0.5), Vector3(-0.3, 0.6, -0.8), Vector3(-0.2, -0.5, 1)]:
		_planter(0, "arbre_lune", v, Vector3(v.z, 0.3, v.x), 0.85 + 0.35 * absf(v.x))
	_planter(0, "lampadaire", Vector3(0.6, 1, -0.2), Vector3.RIGHT, 0.7)
	# l'anneau : réverbères sur la tranche, cristaux dessous
	for k in 6:
		var a := k * TAU / 6.0 + 0.3
		_planter(1, "cristal", Vector3(cos(a), 0, sin(a)), Vector3.UP, 0.8)
	# le dé : un objet par face
	_planter(2, "distributeur", Vector3(0.12, 1, 0.12), Vector3(0, 0, 1))
	_planter(2, "distributeur", Vector3(-0.15, -1, 0.0), Vector3(1, 0, 0))
	_planter(2, "lampadaire", Vector3(0.1, 0.12, 1), Vector3(1, 0, 0), 0.7)
	_planter(2, "cristal", Vector3(0.2, -0.15, -1), Vector3(1, 0, 0))
	_planter(2, "arbre_lune", Vector3(-1, 0.15, 0.1), Vector3(0, 1, 0))
	# le galet : une allée d'arbres et de cristaux
	for k in 5:
		_planter(3, "cristal" if k % 2 else "arbre_lune", Vector3((k - 2) * 0.6, sin(k * 1.9), cos(k * 1.9)), Vector3.RIGHT, 0.9)
	# la petite lune : une seule maison
	_planter(4, "maisonnette", Vector3(-0.15, 1, 0.1), Vector3(-1, 0, -0.4))
	_planter(4, "lampadaire", Vector3(-0.5, 1, -0.15), Vector3(1, 0, 0.3), 0.8)
	_planter(4, "arbre_lune", Vector3(0.22, 1, 0.25), Vector3(1, 0, 0))
	_planter(4, "yatai", Vector3(0.3, -1, 0.2), Vector3(0, 0, 1))
	for v in [Vector3(1, 0.1, 0.4), Vector3(0.2, -0.2, 1), Vector3(-0.3, -0.5, -1), Vector3(0.8, -0.6, -0.6)]:
		_planter(4, "cristal", v, Vector3.UP, 1.1)
	# ceinture de la petite lune
	for k in 2:
		var mi := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 19.0 + k * 2.2
		t.outer_radius = 20.2 + k * 2.6
		t.rings = 48
		t.ring_segments = 6
		mi.mesh = t
		mi.material_override = envers._toon(Envers.BLEU if k else Envers.MAUVE, 0.9)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.transform = Transform3D(Basis.from_euler(Vector3(0.5, 0, 0.35)) * Basis.from_scale(Vector3(1, 0.12, 1)), LISTE[4].c)
		add_child(mi)


func _poser_tremplins() -> void:
	var n := LISTE.size()
	var points := PackedVector3Array()
	for k in n + 1:
		var de := k - 1
		var vers := k if k < n else -1
		var ca: Vector3 = QUAI[0] if de < 0 else LISTE[de].c
		var cb: Vector3 = QUAI[1] if vers < 0 else LISTE[vers].c
		# on part du côté tourné vers la suivante, on arrive un peu à côté du prochain départ
		var a: Vector3 = QUAI[0] if de < 0 else sol(de, cb - ca)
		var ha := Vector3.UP if de < 0 else haut(de, a)
		var b: Vector3 = QUAI[1] + Vector3(-5, 0, 0) if vers < 0 else sol(vers, ca - cb + Vector3.UP * 14.0)
		var hb := Vector3.UP if vers < 0 else haut(vers, b)
		var noeud := Node3D.new()
		noeud.transform = Transform3D(_debout(ha, cb - ca), a)
		add_child(noeud)
		var socle := CylinderMesh.new()
		socle.top_radius = 1.7
		socle.bottom_radius = 2.0
		socle.height = 0.5
		socle.radial_segments = 8
		socle.rings = 0
		var ms := MeshInstance3D.new()
		ms.mesh = socle
		ms.material_override = envers._toon(Color(0.09, 0.08, 0.28))
		ms.position.y = -0.17
		noeud.add_child(ms)
		var anneaux := []
		for j in 4:
			var t := TorusMesh.new()
			t.inner_radius = 1.32
			t.outer_radius = 1.5
			t.rings = 8
			t.ring_segments = 4
			var mt := MeshInstance3D.new()
			mt.mesh = t
			mt.material_override = envers._toon([Envers.CYAN, Envers.BLEU, Envers.VIOLET, Envers.CYAN][j], 2.0)
			mt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mt.position.y = 0.1
			noeud.add_child(mt)
			if j > 0:
				anneaux.append(mt)
		var tr := {"de": de, "vers": vers, "a": a, "ha": ha, "b": b, "hb": hb, "anneaux": anneaux}
		tremplins.append(tr)
		# pointillé de lumières le long de la trajectoire
		for j in range(2, 19):
			points.append(_courbe(tr, j / 20.0))
	var m := SphereMesh.new()
	m.radius = 0.13
	m.height = 0.26
	m.radial_segments = 6
	m.rings = 3
	m.material = envers._toon(Envers.CYAN, 1.6)
	var ts := []
	for p in points:
		ts.append(Transform3D(Basis.IDENTITY, p))
	envers._multi(m, ts, [], [], 260.0)


func _courbe(t: Dictionary, u: float) -> Vector3:
	var h: float = (t.a as Vector3).distance_to(t.b) * 0.55
	return (t.a as Vector3).bezier_interpolate(t.a + t.ha * h, t.b + t.hb * h, t.b, u)


func _poser_eclats() -> void:
	for i in LISTE.size():
		for k in 8:
			var v: Vector3
			if LISTE[i].forme == "tore":
				# une spirale qui passe dessus, dehors, dessous et dedans
				var a := k * TAU / 8.0
				var e := Vector3(cos(a), 0, sin(a))
				var c: Vector3 = (LISTE[i].c as Vector3) + _reperes[i] * (e * float(LISTE[i].R))
				var h := (_reperes[i] * (e * cos(a * 2.0) + Vector3.UP * sin(a * 2.0))).normalized()
				_eclats.append([i, c + h * (float(LISTE[i].r) + 1.0), false, h])
				continue
			elif LISTE[i].forme == "pave" and LISTE[i].b.y > 1.0:
				v = [Vector3(0.45, 1, -0.4), Vector3(-0.45, 1, 0.4), Vector3(1, 0.1, 0), Vector3(-1, -0.4, -0.4), Vector3(0.4, -0.4, 1), Vector3(-0.4, 0.4, 1), Vector3(-0.35, 0.4, -1), Vector3(0.5, -1, 0.3)][k]
				var p0: Vector3 = (LISTE[i].c as Vector3) + _reperes[i] * (v * 7.4)
				var h0 := haut(i, p0)
				_eclats.append([i, coeur(i, p0) + h0 * (float(LISTE[i].r) + 1.0), false, h0])
				continue
			elif LISTE[i].forme == "pave":
				v = Vector3(0, sin(k * 1.4), cos(k * 1.4))
				var p1: Vector3 = (LISTE[i].c as Vector3) + _reperes[i] * (v * 10.0 + Vector3((k - 3.5) * 3.0, 0, 0))
				var h1 := haut(i, p1)
				_eclats.append([i, coeur(i, p1) + h1 * (float(LISTE[i].r) + 1.0), false, h1])
				continue
			var y := 0.9 - 1.8 * (k + 0.5) / 8.0
			var r := sqrt(1.0 - y * y)
			var s := sol(i, Vector3(cos(k * 2.4) * r, y, sin(k * 2.4) * r))
			_eclats.append([i, s + haut(i, s), false, haut(i, s)])
	var ts := []
	for e in _eclats:
		ts.append(Transform3D(_debout(e[3], Vector3(0.3, 0.5, 0.8)), e[1]))
	_mm = envers._multi(envers.mesh_eclat, ts).multimesh


func remettre() -> void:
	compte.fill(0)
	derniere = -1
	for k in _eclats.size():
		_eclats[k][2] = false
		_mm.set_instance_transform(k, Transform3D(_debout(_eclats[k][3], Vector3(0.3, 0.5, 0.8)), _eclats[k][1]))


# ---------------------------------------------------------------- jeu

func _process(dt: float) -> void:
	_t += dt
	for t in tremplins:
		for j in 3:
			var u := fposmod(_t * 0.55 + j / 3.0, 1.0)
			var n: MeshInstance3D = t.anneaux[j]
			n.position.y = 0.1 + u * 2.6
			n.scale = Vector3.ONE * (1.0 - u * u)


## Tremplin sous les pieds du héros, ou {}
func _dessus() -> Dictionary:
	if not heros.au_sol or not vol.is_empty():
		return {}
	var p := envers.to_local(heros.global_position)
	for t in tremplins:
		if p.distance_to(t.a) < 2.3:
			return t
	return {}


func invite() -> String:
	var t := _dessus()
	if t.is_empty():
		return ""
	return "S'ENVOLER VERS %s" % ("LE QUAI" if t.vers < 0 else LISTE[t.vers].nom)


func decoller() -> bool:
	var t := _dessus()
	if t.is_empty():
		return false
	vol = {"t": 0.0, "d": clampf((t.a as Vector3).distance_to(t.b) / 26.0, 1.3, 2.6), "tr": t, "skate": heros.skate.sur}
	if heros.skate.sur:
		heros.skate.descendre()
	envers.monde.interface.invite = ""
	heros.fige = true
	heros.en_vol = true
	heros.pique = false
	heros.glisse = false
	heros._dash_t = 0.0
	heros._salto_t = 0.0
	heros._salto_duree = vol.d * 0.8
	heros._salto_tours = 3.0
	heros._anim_en("salto")
	heros.secouer(0.3)
	Bruits.jouer(heros, "depart", heros.global_position)
	Vfx.onde(envers, heros.global_position + heros.grav.y * 0.3, Envers.CYAN, 6.0, 0.5, heros.grav.y)
	Vfx.gerbe(envers, heros.global_position, "magie", 40, 1.3, Envers.CYAN)
	return true


## Le vol : une courbe, et le haut du départ qui devient celui de l'arrivée
func voler(dt: float) -> void:
	vol.t += dt
	var t: Dictionary = vol.tr
	var u := clampf(vol.t / vol.d, 0.0, 1.0)
	var e := lerpf(u, u * u * (3.0 - 2.0 * u), 0.55)
	heros.global_position = envers.to_global(_courbe(t, e) + (t.hb as Vector3) * 0.3 * e)
	var ha: Vector3 = t.ha
	var hb: Vector3 = t.hb
	var k := smoothstep(0.15, 0.85, u)
	var axe := ha.cross(hb)
	if axe.length() < 0.01:
		axe = ha.cross(Vector3(0.31, 0.2, 0.9))
	heros.gravite_nette(hb if k >= 1.0 else ha.rotated(axe.normalized(), ha.angle_to(hb) * k), false)
	if fmod(vol.t, 0.06) < dt:
		Vfx.gerbe(envers, heros.global_position + heros.grav.y * 0.9, "magie", 7, 0.6, Envers.CYAN if randf() < 0.5 else Envers.MAUVE)
	if u < 1.0:
		return
	var reprendre: bool = vol.skate
	vol = {}
	heros.en_vol = false
	heros.fige = false
	heros.velocity = Vector3(0, -4, 0)
	heros._salto_t = -1.0
	heros.salto.rotation = Vector3.ZERO
	if reprendre:
		heros.skate.monter()
	derniere = t.vers
	if derniere >= 0 and not _vues.has(derniere):
		_vues[derniere] = true
		envers.monde.interface.annoncer(LISTE[derniere].nom, Envers.CYAN if derniere % 2 == 0 else Envers.MAUVE, "FAIS-EN LE TOUR : TU NE TOMBERAS PAS")


func ramasser(p: Vector3) -> void:
	if ici < 0:
		return
	if heros.au_sol:
		derniere = ici
	for k in _eclats.size():
		var e: Array = _eclats[k]
		if e[0] != ici or e[2] or (e[1] as Vector3).distance_to(p + heros.grav.y * 0.9) > 1.9:
			continue
		e[2] = true
		compte[ici] += 1
		_mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), e[1]))
		Bruits.jouer(heros, "gemme", heros.global_position, 0.9 + 0.08 * compte[ici], 0.0)
		Vfx.gerbe(envers, heros.global_position + heros.grav.y, "magie", 12, 0.7, Envers.MAUVE)
		if compte[ici] == 8:
			Bruits.jouer(heros, "niveau", heros.global_position)
			envers.monde.combat.gagner_xp(12.0)
			envers.monde.interface.annoncer("TOUS LES ÉCLATS", Envers.MAUVE, LISTE[ici].nom)
