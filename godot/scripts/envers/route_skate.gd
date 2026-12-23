class_name RouteSkate
extends Node3D
## LA VRILLE : une route de skate suspendue le long de la ville du dessous, de l'esplanade de l'ascenseur aux Bas-Fonds.
## Un saut, un passage la tête en bas (la pesanteur suit la route), un demi-tube, une spirale autour d'une tour, un second saut.
## C'est un mini-jeu : quatre défis, une étoile chacun (DEFIS). Tout le tracé tient dans TRACE ; la géométrie est dans Piste.

const DEPART := Vector3(61.5, 0.18, 13.0)
const RANG := 13                         # la route débouche dans la 14e rue
const X_FIN := 207.5
const TRACE := [[42, 0, 0.05, 0.0], [96, 0, 0.24, 0.0], [75, 90, 0.17, 0.3], [90, 0, 0.24, 0.0],
	[111, 0, 0.17, 0.0, 180], [90, 0, 0.2, 0.0], [111, 0, 0.17, 0.0, 180],
	[51, 25, 0.2, 1.0], [99, -50, 0.2, 1.0], [51, 25, 0.2, 1.0],
	[252, -360, 0.13, 0.15], [192, 0, 0.2, 0.0], [39, 90, 0.1, 0.5], [21, 0, 0.02, 0.0]]
const SAUTS := [[273.0, 18.0, 3.0], [1176.0, 21.0, 3.5]]
const ELANS := [[60.0, 0.0], [234.0, 0.0], [450.0, 0.0], [630.0, 0.0], [798.0, 0.0], [954.0, 0.0], [1080.0, 0.0], [1136.0, 0.0]]
const BARRES := [[96.0, 126.0, -0.35], [402.0, 432.0, 0.3], [474.0, 498.0, -0.3], [1092.0, 1122.0, 0.35]]
const VRILLE := [303.0, 615.0]
const SPIRALE := [816.0, 1068.0]
## jetons : [distance, place en travers, hauteur]
const JETONS := [[111.0, -0.35, 1.7], [180.0, 0.2, 1.1], [282.0, 0.0, 6.0], [417.0, 0.3, 1.7], [470.0, 0.45, 1.1], [560.0, -0.5, 1.1], [690.0, 0.85, 1.1], [760.0, -0.85, 1.1], [945.0, 0.6, 1.1], [1186.0, 0.0, 6.0]]
const TEMPS := 50.0
const POINTS := 5000
const DEFIS := [["vrille_bout", "ALLER AU BOUT"], ["vrille_temps", "EN MOINS DE 50 SECONDES"], ["vrille_jetons", "LES 10 JETONS EN UNE FOIS"], ["vrille_figures", "5000 POINTS DE FIGURES"]]
const OR := Color(1.0, 0.74, 0.16)

var envers: Envers
var heros: Heros
var piste: Piste
var rails: Array = []
var etoiles := {}                        # défis réussis, gardés dans la sauvegarde
var record := 0.0

var en_route := false
var phase := "pret"                      # pret, course, fini
var s := 0.0
var chrono := 0.0
var jetons := 0
var score := 0
var bilan_t := 0.0                       # le résultat s'affiche encore
var gagnees: Array = []                  # étoiles de cette course
var nouveau := false
var _pris := {}
var _mm: MultiMesh
var _sol_s := 0.0
var _avant_s := 0.0
var _elan_libre := 0.0
var _t := 0.0
var _astres: Array = []                  # les étoiles des deux portiques : [noeud, défi]


static func arrivee() -> Vector3:
	return Vector3(X_FIN, Cite.niveaux()[RANG] + 0.18, -(RANG * Cite.PAS + Cite.RUE * 0.5))


static func tracer() -> Piste:
	return Piste.new({"depart": DEPART, "cap": -PI * 0.5, "arrivee": arrivee(), "trace": TRACE, "sauts": SAUTS, "elans": ELANS, "barres": BARRES})


# ================================================================ construction

func construire(e: Envers) -> void:
	envers = e
	heros = e.heros
	piste = tracer()
	_chaussee()
	_plaques()
	_barres()
	_supports()
	_portique(6.0, "LA VRILLE")
	_portique(piste.longueur - 15.0, "ARRIVÉE")
	_jetons()
	_lumieres()
	allumer()
	heros.skate.combo_encaisse.connect(func(n: int, _noms: Array) -> void:
		if phase == "course" and en_route:
			score += n)


static func _lueur(c: Color, force: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c * 0.3
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = force
	return m


static func _acier() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.045, 0.05, 0.075)
	m.metallic = 0.7
	m.roughness = 0.42
	return m


func _poser(m: Mesh, mat: Material, dur: Shape3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	if mat:
		mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	if dur:
		_solide(dur, Transform3D.IDENTITY)
	return mi


func _solide(f: Shape3D, t: Transform3D) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = f
	b.add_child(c)
	b.transform = t
	add_child(b)


func _chaussee() -> void:
	var r := ShaderMaterial.new()
	r.shader = load("res://shaders/cite/route_skate.gdshader")
	r.set_shader_parameter("coul", Matieres.tex("bitume", "c"))
	r.set_shader_parameter("orm", Matieres.tex("bitume", "orm"))
	r.set_shader_parameter("longueur", piste.longueur)
	var acier := _acier()
	var neons := [_lueur(Color(0.12, 0.62, 1.0), 4.5), _lueur(Color(0.55, 0.14, 1.0), 5.0)]
	var i := 0
	var k := 0
	while i < piste.n - 1:
		var j := mini(i + Piste.LIEN, piste.n - 1)
		var t := piste.troncon(i, j)
		var mi := _poser(t[0], null, t[1])
		mi.set_surface_override_material(0, r)
		mi.set_surface_override_material(1, acier)
		mi.set_surface_override_material(2, neons[k % 2])
		i = j
		k += 1
	rails.append_array(piste.barres_parapets())


func _plaques() -> void:
	var me := ShaderMaterial.new()
	me.shader = load("res://shaders/elan.gdshader")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e in ELANS:
		piste.ruban(st, e[0] - 5.0, e[0] + 5.0, e[1] - 0.24, e[1] + 0.24, 0.05)
	_poser(st.commit(), me)
	var joue := _acier()
	joue.cull_mode = BaseMaterial3D.CULL_DISABLED
	for v in SAUTS:
		# tremplin sur toute la largeur utile : on passe sans avoir à sauter, à condition d'aller assez vite
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		piste.ruban(st, v[0] - 10.0, v[0], -0.8, 0.8, 0.02, Rect2(0, 0, 1, 1), 2.1)
		var m := st.commit()
		var f := m.create_trimesh_shape()
		f.backface_collision = true
		_poser(m, me, f)
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for cote in [-0.8, 0.8]:
			for q in 8:
				var a := q / 8.0
				var b := (q + 1) / 8.0
				var p := [piste.point(v[0] - 10.0 + a * 10.0, cote), piste.point(v[0] - 10.0 + a * 10.0, cote, 2.1 * pow(a, 1.5)),
					piste.point(v[0] - 10.0 + b * 10.0, cote, 2.1 * pow(b, 1.5)), piste.point(v[0] - 10.0 + b * 10.0, cote)]
				for w in [0, 1, 2, 0, 2, 3]:
					st.add_vertex(p[w])
		var bout := [piste.point(v[0], -0.8), piste.point(v[0], -0.8, 2.1), piste.point(v[0], 0.8, 2.1), piste.point(v[0], 0.8)]
		for w in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(bout[w])
		st.generate_normals()
		_poser(st.commit(), joue)


func _tige(a: Vector3, b: Vector3, e: float, mat: Material, haut := Vector3.UP) -> void:
	var m := BoxMesh.new()
	m.size = Vector3(e, e, a.distance_to(b))
	var mi := _poser(m, mat)
	var d := (b - a).normalized()
	mi.transform = Transform3D(Basis.looking_at(d, haut if absf(d.dot(haut)) < 0.98 else Vector3.RIGHT), (a + b) * 0.5)


func _barres() -> void:
	var lum := _lueur(Color(0.85, 0.35, 1.0), 2.2)
	var acier := _acier()
	for b in BARRES:
		var a0: float = b[0]
		while a0 < b[1] - 0.1:
			var a1 := minf(a0 + 6.0, b[1])
			var p0 := piste.point(a0, b[2], 0.66)
			var p1 := piste.point(a1, b[2], 0.66)
			var h: Vector3 = piste.repere(a0)[3]
			rails.append([p0, p1])
			_tige(p0, p1, 0.11, lum, h)
			for p in [p0, p1]:
				_tige(p, p - h * 0.66, 0.08, acier, piste.repere(a0)[1])
			a0 = a1


## Ce qui tient la route : des mâts sur le côté, des anneaux dans la vrille, une tour au milieu de la spirale
func _supports() -> void:
	var acier := _acier()
	var lum := [_lueur(Color(0.12, 0.62, 1.0), 5.0), _lueur(Color(0.6, 0.16, 1.0), 5.0)]
	var d := 30.0
	while d < piste.longueur - 45.0:
		if (d < VRILLE[0] or d > VRILLE[1]) and (d < SPIRALE[0] - 6.0 or d > SPIRALE[1] + 6.0) and not piste.dans_vide(d, 8.0):
			var r := piste.repere(d)
			var c: Vector3 = (r[2] as Vector3).slide(Vector3.UP).normalized()
			var p: Vector3 = r[0] + c * 11.0
			_tige(p + Vector3(0, 3.0, 0), p - Vector3(0, 170.0, 0), 0.9, acier, c)
			_tige(r[0] - r[3] * 1.8 + c * 2.0, p - Vector3(0, 2.2, 0), 0.5, acier)
		d += 48.0
	d = VRILLE[0]
	var k := 0
	while d <= VRILLE[1]:
		var r := piste.repere(d)
		var t := TorusMesh.new()
		t.inner_radius = 11.6
		t.outer_radius = 12.1
		t.rings = 48
		t.ring_segments = 8
		var mi := _poser(t, lum[k % 2])
		var a: Vector3 = r[1]
		var x := a.cross(Vector3.UP).normalized()
		mi.transform = Transform3D(Basis(x, a, x.cross(a)), r[0])
		_tige(r[0] - Vector3(0, 12.0, 0), r[0] - Vector3(0, 170.0, 0), 0.9, acier, x)
		d += 26.0
		k += 1
	var centre := centre_spirale()
	var tour := Matieres.modele("tour_e")
	var haut := piste.point(SPIRALE[0], 0.0).y
	var base := Transform3D(Basis.IDENTITY, Vector3(centre.x, haut - 104.0, centre.z))
	var mt := MeshInstance3D.new()
	mt.mesh = tour[0]
	mt.transform = base
	mt.set_instance_shader_parameter("variante", Vector4(0.95, 0.95, 1.0, 0.4))
	add_child(mt)
	_solide(tour[1], base)
	for q in 8:
		var r := piste.repere(lerpf(SPIRALE[0] + 14.0, SPIRALE[1] - 14.0, q / 7.0))
		var p: Vector3 = r[0] + r[2] * 5.0 - r[3] * 1.8
		var vers := Vector3(centre.x, p.y - 5.0, centre.z)
		_tige(p, vers + (p - vers).normalized() * 7.0, 0.55, acier)


func centre_spirale() -> Vector3:
	var a := piste.point(SPIRALE[0] + 60.0, 0.0)
	var b := piste.point(SPIRALE[0] + 186.0, 0.0)
	return (a + b) * 0.5


## Un maillage d'étoile à cinq branches, bombé
static func etoile() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face in [1.0, -1.0]:
		for i in 10:
			var a := PI * 0.5 + i * PI / 5.0
			var b := a + PI / 5.0
			var ra := 1.0 if i % 2 == 0 else 0.47
			var rb := 0.47 if i % 2 == 0 else 1.0
			var p := [Vector3(0, 0, 0.34 * face), Vector3(cos(b) * rb, sin(b) * rb, 0), Vector3(cos(a) * ra, sin(a) * ra, 0)]
			if face < 0.0:
				p = [p[0], p[2], p[1]]
			for v in p:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()


func _portique(d: float, nom: String) -> void:
	var o := Node3D.new()
	add_child(o)
	o.transform = Transform3D(piste.orientation(d), piste.repere(d)[0])
	var acier := _acier()
	var lum := _lueur(Color(0.2, 0.6, 1.0), 4.0)
	for x in [[Vector3(-9.1, 3.6, 0), Vector3(0.7, 9.4, 0.7), acier], [Vector3(9.1, 3.6, 0), Vector3(0.7, 9.4, 0.7), acier], [Vector3(0, 7.7, 0), Vector3(18.9, 1.9, 0.6), acier],
			[Vector3(0, 6.68, 0.1), Vector3(17.4, 0.12, 0.5), lum], [Vector3(0, 8.72, 0.1), Vector3(18.9, 0.12, 0.5), lum]]:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = x[1]
		mi.mesh = b
		mi.material_override = x[2]
		mi.position = x[0]
		o.add_child(mi)
	for c in [-1.0, 1.0]:
		var f := BoxShape3D.new()
		f.size = Vector3(0.7, 9.4, 0.7)
		_solide(f, o.transform * Transform3D(Basis.IDENTITY, Vector3(9.1 * c, 3.6, 0)))
	var l := Label3D.new()
	l.text = nom
	l.font = ThemeOnirique.gras()
	l.font_size = 190
	l.pixel_size = 0.0078
	l.outline_size = 0
	l.modulate = Color(0.9, 0.95, 1.0) * 1.6
	l.position = Vector3(0, 7.66, 0.34)      # face à celui qui arrive
	o.add_child(l)
	for i in DEFIS.size():
		var e := MeshInstance3D.new()
		e.mesh = etoile()
		e.scale = Vector3.ONE * 0.85
		e.position = Vector3((i - 1.5) * 2.5, 10.0, 0)
		o.add_child(e)
		_astres.append([e, DEFIS[i][0]])


## Les étoiles des portiques s'allument quand le défi est réussi
func allumer() -> void:
	var vide := _acier()
	var plein := _lueur(OR, 3.2)
	for a in _astres:
		(a[0] as MeshInstance3D).material_override = plein if etoiles.has(a[1]) else vide


func _jetons() -> void:
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	var m := etoile_plate()
	_mm.mesh = m
	_mm.instance_count = JETONS.size()
	var n := MultiMeshInstance3D.new()
	n.multimesh = _mm
	n.material_override = _lueur(OR, 2.6)
	n.custom_aabb = AABB(Vector3(-100, -300, -1000), Vector3(600, 400, 1100))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	_tourner_jetons()


static func etoile_plate() -> Mesh:
	var c := TorusMesh.new()
	c.inner_radius = 0.42
	c.outer_radius = 0.72
	c.rings = 28
	c.ring_segments = 10
	return c


func place_jeton(i: int) -> Vector3:
	return piste.point(JETONS[i][0], JETONS[i][1], JETONS[i][2])


func _tourner_jetons() -> void:
	for i in JETONS.size():
		var r := piste.repere(JETONS[i][0])
		var h: Vector3 = r[3]
		var x := (r[2] as Vector3).rotated(h, _t * 2.4 + i)
		_mm.set_instance_transform(i, Transform3D(Basis(x, h.cross(x).normalized(), h).scaled_local(Vector3.ONE * (0.001 if _pris.has(i) else 1.0)), place_jeton(i)))


func _lumieres() -> void:
	var d := 24.0
	var k := 0
	while d < piste.longueur:
		envers.cite.lampe(piste.point(d, 0.0, 6.0), Color(0.3, 0.62, 1.0) if k % 2 == 0 else Color(0.62, 0.3, 1.0), 24.0, 2.6)
		d += 40.0
		k += 1


# ================================================================ jeu

## Vrai tant que le héros est sur la route (ou en l'air au-dessus) : elle prend alors en main pesanteur, chutes et chrono
func vivre(dt: float, p: Vector3) -> bool:
	_t += dt
	bilan_t = maxf(bilan_t - dt, 0.0)
	_elan_libre = maxf(_elan_libre - dt, 0.0)
	_tourner_jetons()
	s = piste.proche(p, s if en_route else -1.0)
	var r := piste.repere(s)
	var o: Vector3 = p - r[0]
	if en_route and heros.au_sol and absf(o.dot(r[3])) > 6.5:
		s = piste.proche(p)                  # retombé sur un autre étage de la spirale
		r = piste.repere(s)
		o = p - r[0]
	var x := o.dot(r[2])
	var dessus := o.dot(r[3])
	var dedans := absf(x) < Piste.LARGE + 1.4 and dessus > -1.5 and dessus < 6.5 and s > 0.6 and s < piste.longueur - 0.6
	if heros.au_sol:
		if dedans:
			if not en_route:
				en_route = true
				heros.skate.colle = true
				_avant_s = 0.0 if s < 12.0 else s
			_sol_s = s
		elif en_route:
			_quitter()
	if not en_route:
		return false
	var h := piste.haut_pesanteur(s, clampf(x, -9.0, 9.0))
	heros.haut_vise = h
	if not heros.au_sol and (o.dot(h) < -13.0 or o.length() > 45.0):
		if s > piste.longueur - 12.0:
			_quitter()
			return false
		relever()
		return true
	_courir(dt, p, r)
	_avant_s = s
	return true


func _quitter() -> void:
	en_route = false
	heros.skate.colle = false
	heros.haut_vise = Vector3.UP
	if phase == "course":
		phase = "pret"


## Quitte la route sans délai (trajet en ascenseur, retour en haut)
func oublier() -> void:
	if en_route:
		_quitter()
	phase = "pret"
	bilan_t = 0.0


func _partir() -> void:
	phase = "course"
	chrono = 0.0
	jetons = 0
	score = 0
	bilan_t = 0.0
	gagnees = []
	_pris = {}
	Bruits.jouer(heros, "depart", heros.global_position)
	envers.monde.interface.annoncer("LA VRILLE", Envers.CYAN, "%d MÈTRES DE DESCENTE" % int(DEPART.y - arrivee().y))


func _courir(dt: float, p: Vector3, r: Array) -> void:
	if phase != "course" and _avant_s <= 6.0 and s > 6.0 and s < 40.0:
		_partir()
	if phase == "course":
		chrono += dt
		var ici := p + heros.grav.y * 0.9
		for i in JETONS.size():
			if not _pris.has(i) and place_jeton(i).distance_to(ici) < 2.3:
				_pris[i] = true
				jetons += 1
				Bruits.jouer(heros, "gemme", heros.global_position, 0.8 + 0.07 * jetons, 2.0)
				Vfx.gerbe(envers, heros.global_position + heros.grav.y, "magie", 14, 0.7, OR)
		if s >= piste.longueur - 15.0:
			_arriver()
	if _elan_libre > 0.0 or not heros.au_sol:
		return
	for e in ELANS:
		if absf(s - e[0]) < 5.5 and absf((p - piste.point(s, e[1])).dot(r[2])) < 2.3:
			_elan_libre = 1.0
			if heros.skate.sur:
				heros.skate.vit = clampf(heros.skate.vit + 13.0, 34.0, heros.skate.vmax)
			else:
				var al := heros.grav.transposed() * (r[1] as Vector3)
				heros.velocity += Vector3(al.x, 0, al.z) * 22.0
			heros.secouer(0.25)
			heros.impact(0.35)
			Bruits.jouer(heros, "dash", heros.global_position, 0.7, 4.0)
			Vfx.onde(envers, heros.global_position + heros.grav.y * 0.2, Envers.CYAN, 4.0, 0.35, heros.grav.y)


func _arriver() -> void:
	phase = "fini"
	if heros.skate.sur:
		heros.skate._encaisser()             # le combo en cours compte
	nouveau = record <= 0.0 or chrono < record
	if nouveau:
		record = chrono
	gagnees = []
	for q in [["vrille_bout", true], ["vrille_temps", chrono <= TEMPS], ["vrille_jetons", jetons >= JETONS.size()], ["vrille_figures", score >= POINTS]]:
		if q[1] and not etoiles.has(q[0]):
			etoiles[q[0]] = true
			gagnees.append(q[0])
	bilan_t = 9.0
	allumer()
	Bruits.jouer(heros, "niveau", heros.global_position)
	envers.monde.interface.annoncer(Envers.temps(chrono), OR if gagnees.size() else Envers.CYAN,
		("%d ÉTOILE%s DE PLUS !" % [gagnees.size(), "S" if gagnees.size() > 1 else ""]) if gagnees.size() else ("NOUVEAU RECORD" if nouveau else "RECORD %s" % Envers.temps(record)))
	envers.monde.combat.gagner_xp(15.0 + 30.0 * gagnees.size())
	envers.monde.combat.sauver()


## Juste après l'arrivée, on peut repartir du haut
func peut_refaire() -> bool:
	return phase == "fini" and bilan_t > 0.0


func recommencer() -> void:
	oublier()
	_placer(1.5, 0.0, true)
	_avant_s = 0.0


## Tombé : on repart un peu avant, ou avant l'élan s'il s'agit d'un saut manqué. Le chrono continue.
func relever() -> void:
	var d := maxf(_sol_s - 8.0, 1.5)
	for v in SAUTS:
		if d > v[0] - 50.0 and d < v[0] + v[1] + 2.0:
			d = v[0] - 50.0
	_placer(d, 14.0, heros.skate.sur)


func _placer(d: float, v: float, skate: bool) -> void:
	if heros.skate.sur:
		heros.skate.descendre()
	heros.velocity = Vector3.ZERO
	heros.pique = false
	heros._dash_t = 0.0
	heros.gravite_nette(piste.haut_pesanteur(d))
	heros.global_position = envers.to_global(piste.point(d, 0.0, 0.3))
	var a: Vector3 = heros.grav.transposed() * (piste.repere(d)[1] as Vector3)
	heros.yaw_cam = atan2(-a.x, -a.z)
	heros.pitch_cam = -0.2
	heros._cap = heros.yaw_cam + PI
	s = d
	_sol_s = d
	en_route = true
	heros.skate.colle = true
	if skate:
		heros.velocity = a * maxf(v, 2.5)
		heros.skate.monter()
	heros.pivot_cam.global_position = heros.global_position + heros.grav.y * 1.55
	envers.monde.ecran.flash_ecran(0.6)
	Bruits.jouer(heros, "cristal", heros.global_position)
	Vfx.gerbe(envers, heros.global_position + heros.grav.y, "magie", 40, 1.2, Envers.VIOLET)


func invite(p: Vector3) -> String:
	if peut_refaire():
		return "%s : REFAIRE LA VRILLE" % Touches.nom("agir")
	if phase != "course" and not heros.skate.sur and p.distance_to(DEPART) < 13.0:
		return "%s : MONTER SUR LA PLANCHE" % Touches.nom("skate")
	return ""
