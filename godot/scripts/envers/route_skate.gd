class_name RouteSkate
extends Node3D
## Les circuits de skate suspendus de la ville du dessous. Chacun tient dans CIRCUITS : tracé, sauts, jetons, défis, adversaires.
##   LA VRILLE : la grande descente, de l'esplanade de l'ascenseur au Belvédère, entre les tours du Centre, dans le canyon,
##   la tête en bas au-dessus des Ateliers, puis une boucle dans la toundra.
##   LE TOUR DES TOITS : un circuit fermé en trois tours, entre les immeubles du Centre et les collines aux cerisiers.
## Passer le portique lance le chrono, seul ; « agir » au départ lance une course contre trois adversaires (voir Rival),
## ou, en ligne, contre les amis présents (voir CourseAmis).
## Chaque défi réussi donne une étoile. La géométrie est dans Piste.

const DUREE_DECOMPTE := 3.0
## points, boucles, vrilles, creux : voir Piste ; jetons : [distance, place en travers, hauteur] ; defis : [étoile, nom affiché, sorte, valeur]
## rivaux : temps (en secondes) que visent les trois adversaires ; grille : distance du départ arrêté ; ligne : le portique
const CIRCUITS := {
	"vrille": {"nom": "LA VRILLE", "tours": 1, "ligne": 6.0, "grille": 2.0,
		"points": [[-1, 56, 13, 0.18], [-1, 136, 13, 4.0], [0, 136, -200, 11.0], [0, 0, -200, 11.0], [-1, 0, -470, 11.0], [-1, 90, -570, 10.0], [3, 225, -72, 10.0], [3, 0, -72, 11.0], [3, 0, -430, 11.0],
			[-1, 345, -985, 20.0], [-1, 290, -1200, 8.0], [-1, 262, -1298, 5.0], [-1, 150, -1298, 0.1]],
		"boucles": [[9, 0.3, 40.0, 1]], "vrilles": [[1110.0, 1194.0, 180.0], [1266.0, 1350.0, 180.0]], "creux": [[1620.0, 1860.0, 0.85]],
		"sauts": [[470.0, 18.0, 0.0], [936.0, 20.0, 0.0], [1950.0, 21.0, 0.0]],
		"elans": [[33.0, 0.0], [114.0, 0.0], [234.0, 0.0], [336.0, 0.0], [435.0, 0.0], [546.0, 0.0], [660.0, 0.0], [780.0, 0.0], [900.0, 0.0], [1014.0, 0.0], [1095.0, 0.0], [1374.0, 0.0], [1485.0, 0.0], [1599.0, 0.0], [1866.0, 0.0], [1914.0, 0.0], [2040.0, 0.0]],
		"barres": [[162.0, 198.0, -0.35], [576.0, 612.0, 0.35], [1026.0, 1056.0, -0.3], [2004.0, 2034.0, 0.3]], "anneaux": [1104.0, 1356.0],
		"jetons": [[180.0, -0.35, 1.7], [276.0, -0.5, 1.1], [480.0, 0.0, 3.4], [594.0, 0.35, 1.7], [756.0, -0.5, 1.1], [946.0, 0.0, 3.4], [1002.0, 0.4, 1.1], [1230.0, 0.3, 1.1], [1720.0, -0.5, 1.1], [1961.0, 0.0, 3.6]],
		"defis": [["vrille_bout", "ALLER AU BOUT", "finir", 0], ["vrille_temps", "EN MOINS DE 80 SECONDES", "temps", 80.0], ["vrille_jetons", "LES 10 JETONS EN UNE FOIS", "jetons", 0],
			["vrille_figures", "5000 POINTS DE FIGURES", "figures", 5000], ["vrille_course", "GAGNER LA COURSE", "gagner", 0]],
		"rivaux": [76.0, 80.0, 86.0]},
	"tour": {"nom": "LE TOUR DES TOITS", "tours": 3, "ligne": 27.0, "grille": 20.0, "ferme": true, "depart_ici": Vector2(-150, 9),
		"points": [[-1, -420, 9, 7.0], [-1, -420, -136, 12.0], [0, -71, -136, 12.0], [0, -71, 9, 6.5], [-1, -128, 9, 0.18], [-1, -205, 9, 0.18]],
		"boucles": [], "vrilles": [], "creux": [[438.0, 516.0, 0.7]],
		"sauts": [[561.0, 15.0, 0.0]],
		"elans": [[60.0, 0.0], [150.0, 0.0], [222.0, 0.0], [330.0, 0.3], [432.0, 0.0], [528.0, 0.0], [630.0, 0.0], [768.0, 0.0], [870.0, 0.0]],
		"barres": [[96.0, 132.0, -0.35], [648.0, 678.0, 0.4]], "anneaux": [0.0, -1.0], "ouvertures": [[6.0, 24.0, 1.0]],
		"jetons": [],
		"defis": [["tour_bout", "FINIR LES 3 TOURS", "finir", 0], ["tour_temps", "UN TOUR EN MOINS DE 34 SECONDES", "tour", 34.0],
			["tour_figures", "3000 POINTS DE FIGURES", "figures", 3000], ["tour_course", "GAGNER LA COURSE", "gagner", 0]],
		"rivaux": [99.0, 104.0, 110.0]},
}
const OR := Color(1.0, 0.74, 0.16)

var id := "vrille"
var c := {}
var nom := ""
var defis: Array = []
var liste_jetons: Array = []
var tours := 1
var envers: Envers
var heros: Heros
var piste: Piste
var rails: Array = []
var etoiles := {}                        # défis réussis (tous circuits), gardés dans la sauvegarde
var records := {}                        # circuit → meilleur temps (meilleur tour sur le circuit fermé)

var en_route := false
var phase := "pret"                      # pret, grille (on attend les amis), decompte, course, fini
var duel := false                        # contre les adversaires
var amis := false                        # contre des amis, en ligne
var rivaux: Array[Rival] = []
var s := 0.0
var chrono := 0.0
var decompte := 0.0
var avance := 0.0                        # mètres parcourus depuis le portique
var tour := 1
var tour_t := 0.0
var meilleur_tour := 0.0
var place := 0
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
var _astres: Array = []                  # les étoiles des portiques : [noeud, défi]


static func tracer(nom_: String) -> Piste:
	return Piste.new(CIRCUITS[nom_])


func depart() -> Vector3:
	return piste.point(c.grille, 0.0)


# ================================================================ construction

func construire(e: Envers, quoi: String) -> void:
	envers = e
	heros = e.heros
	id = quoi
	c = CIRCUITS[id]
	nom = c.nom
	defis = c.defis
	tours = c.tours
	liste_jetons = c.jetons
	piste = Plan.pistes[id]
	_chaussee()
	_seuils()
	_plaques()
	_barres()
	_supports()
	_portique(c.ligne, nom)
	if not piste.ferme:
		_portique(piste.longueur - 15.0, "ARRIVÉE")
	_jetons()
	_lumieres()
	allumer()
	heros.skate.combo_encaisse.connect(func(n: int, _noms: Array) -> void:
		if phase == "course" and en_route:
			score += n)


static func _lueur(c_: Color, force: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c_ * 0.3
	m.emission_enabled = true
	m.emission = c_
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
	var f_ := CollisionShape3D.new()
	f_.shape = f
	b.add_child(f_)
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


## Le bord de la route descend en biseau jusqu'à la rue : on y entre et on en sort sans marche
func _seuils() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bords := []                          # [a, b, vers le dehors]
	if piste.ferme:
		for o in piste.ouvertures:
			var k := o[0] as float
			while k < o[1] - 0.1:
				bords.append([piste.point(k, o[2]), piste.point(k + 3.0, o[2]), (piste.repere(k)[2] as Vector3) * o[2]])
				k += 3.0
	else:
		bords.append([piste.point(0.0, -1.0), piste.point(0.0, 1.0), -piste.avant[0]])
		bords.append([piste.point(piste.longueur, -1.0), piste.point(piste.longueur, 1.0), piste.avant[piste.n - 1]])
	for b in bords:
		# le biseau descend jusqu'au vrai sol, d'autant plus long que la route est haute
		var dir := (b[2] as Vector3).slide(Vector3.UP).normalized()
		var bas := []
		for k in 2:
			var p: Vector3 = b[k]
			var long := clampf((p.y - Cite.sol(p.x + dir.x * 3.2, p.z + dir.z * 3.2)) * 4.5, 3.2, 9.0)
			var f := p + dir * long
			bas.append(Vector3(f.x, minf(Cite.sol(f.x, f.z) - 0.06, p.y - 0.03), f.z))
		var q := [b[0], b[1], bas[1], bas[0]]
		if (q[1] - q[0]).cross(q[2] - q[0]).y > 0.0:
			q.reverse()
		for t in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2((q[t] as Vector3).x, (q[t] as Vector3).z))
			st.add_vertex(q[t])
	var m := st.commit()
	var f := m.create_trimesh_shape()
	f.backface_collision = true
	_poser(m, _acier(), f)


func _plaques() -> void:
	var me := ShaderMaterial.new()
	me.shader = load("res://shaders/elan.gdshader")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e in piste.elans:
		piste.ruban(st, e[0] - 5.0, e[0] + 5.0, e[1] - 0.34, e[1] + 0.34, 0.05)
	_poser(st.commit(), me)
	for v in piste.sauts:
		# tremplin sur toute la largeur : le bord de la route se relève
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		piste.ruban(st, v[0] - Piste.APPEL, v[0], -1.0, 1.0, 0.03)
		var m := st.commit()
		var f := m.create_trimesh_shape()
		f.backface_collision = true
		_poser(m, me, f)
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var bout := [piste.point(v[0], -1.0), piste.point(v[0], -1.0, Piste.APPEL_H), piste.point(v[0], 1.0, Piste.APPEL_H), piste.point(v[0], 1.0)]
		for w in [0, 1, 2, 0, 2, 3, 0, 2, 1, 0, 3, 2]:
			st.add_vertex(bout[w])
		st.generate_normals()
		_poser(st.commit(), _acier())


func _tige(a: Vector3, b: Vector3, e: float, mat: Material, haut := Vector3.UP) -> void:
	var m := BoxMesh.new()
	m.size = Vector3(e, e, a.distance_to(b))
	var mi := _poser(m, mat)
	var d := (b - a).normalized()
	mi.transform = Transform3D(Basis.looking_at(d, haut if absf(d.dot(haut)) < 0.98 else Vector3.RIGHT), (a + b) * 0.5)


func _barres() -> void:
	var lum := _lueur(Color(0.85, 0.35, 1.0), 2.2)
	var acier := _acier()
	for b in piste.barres:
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


## Vrai si un mât planté en p (vers le bas) ne traverse la route nulle part
func _mat_libre(p: Vector3) -> bool:
	for i in piste.n:
		var q := piste.pos[i]
		if q.y < p.y + 1.0 and Vector2(q.x - p.x, q.z - p.z).length() < Piste.LARGE + 2.2:
			return false
	return true


## Ce qui tient la route : des mâts sur le côté, des anneaux dans la vrille, une tour au milieu de la spirale
func _supports() -> void:
	var acier := _acier()
	var lum := [_lueur(Color(0.12, 0.62, 1.0), 5.0), _lueur(Color(0.6, 0.16, 1.0), 5.0)]
	var va: Array = c.anneaux
	var vs: Array = c.get("spirale", [-100.0, -100.0])
	var d := 48.0
	while d < piste.longueur - 45.0:
		if (d < va[0] or d > va[1]) and (d < vs[0] - 6.0 or d > vs[1] + 6.0) and not piste.dans_vide(d, 8.0):
			var r := piste.repere(d)
			# du côté extérieur du virage, et sous le niveau de la route : rien ne passe devant la caméra
			var sens := 1.0 if piste.courbe[int(d / Piste.PAS)] >= 0.0 else -1.0
			for essai in [sens, -sens]:
				var lat: Vector3 = (r[2] as Vector3).slide(Vector3.UP).normalized() * essai
				var p: Vector3 = r[0] + lat * (Piste.LARGE + 3.4)
				p.y = piste.point(d, essai).y - 1.6
				if Cite.dans_ilot(p.x, p.z) and Cite.sol(p.x, p.z) < p.y:
					# entre deux immeubles : une console plantée dans la façade
					_tige(r[0] - r[3] * 1.8, p - Vector3(0, 1.2, 0), 0.5, acier)
					_tige(r[0] - r[3] * 1.8, p - Vector3(0, 5.0, 0), 0.35, acier)
					break
				var bas := Cite.sol(p.x, p.z) - 1.5
				if _mat_libre(p) and p.y > bas + 2.0 and Plan.route_en(p.x, p.z)[0] > 7.0:
					_tige(p, Vector3(p.x, bas, p.z), 0.9, acier, lat)
					_tige(r[0] - r[3] * 1.8 + lat * 2.0, p - Vector3(0, 1.2, 0), 0.5, acier)
					break
		d += 48.0
	d = va[0]
	var k := 0
	while d <= va[1]:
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
		var pied: Vector3 = r[0] - Vector3(0, 12.0, 0)
		var seul := true
		for i in piste.n:
			if absf(i * Piste.PAS - d) > 30.0 and piste.pos[i].y < pied.y + 1.0 and Vector2(piste.pos[i].x - pied.x, piste.pos[i].z - pied.z).length() < 10.5:
				seul = false
		if seul:
			_tige(pied, pied - Vector3(0, 158.0, 0), 0.9, acier, x)
		d += 26.0
		k += 1
	if not c.has("spirale"):
		return
	var centre := centre_spirale()
	var modele := Matieres.modele("tour_e")
	var haut := piste.point(vs[0], 0.0).y
	var base := Transform3D(Basis.IDENTITY, Vector3(centre.x, haut - 104.0, centre.z))
	var mt := MeshInstance3D.new()
	mt.mesh = modele[0]
	mt.transform = base
	mt.set_instance_shader_parameter("variante", Vector4(0.95, 0.95, 1.0, 0.4))
	add_child(mt)
	_solide(modele[1], base)
	for q in 8:
		var r := piste.repere(lerpf(vs[0] + 14.0, vs[1] - 14.0, q / 7.0))
		var p: Vector3 = r[0] + r[2] * 5.0 - r[3] * 1.8
		var vers := Vector3(centre.x, p.y - 5.0, centre.z)
		_tige(p, vers + (p - vers).normalized() * 7.0, 0.55, acier)


func centre_spirale() -> Vector3:
	var a := piste.point(c.spirale[0] + 60.0, 0.0)
	var b := piste.point(c.spirale[0] + 186.0, 0.0)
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


func _portique(d: float, titre: String) -> void:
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
	for cote in [-1.0, 1.0]:
		var f := BoxShape3D.new()
		f.size = Vector3(0.7, 9.4, 0.7)
		_solide(f, o.transform * Transform3D(Basis.IDENTITY, Vector3(9.1 * cote, 3.6, 0)))
	var l := Label3D.new()
	l.text = titre
	l.font = ThemeOnirique.gras()
	l.font_size = 190
	l.pixel_size = 0.0078
	l.outline_size = 0
	l.modulate = Color(0.9, 0.95, 1.0) * 1.6
	l.position = Vector3(0, 7.66, 0.34)      # face à celui qui arrive
	o.add_child(l)
	for i in defis.size():
		var e := MeshInstance3D.new()
		e.mesh = etoile()
		e.scale = Vector3.ONE * 0.85
		e.position = Vector3((i - (defis.size() - 1) * 0.5) * 2.5, 10.0, 0)
		o.add_child(e)
		_astres.append([e, defis[i][0]])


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
	_mm.instance_count = liste_jetons.size()
	var n := MultiMeshInstance3D.new()
	n.multimesh = _mm
	n.material_override = _lueur(OR, 2.6)
	n.custom_aabb = AABB(Vector3(-1000, -500, -1600), Vector3(2000, 800, 2000))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	_tourner_jetons()


static func etoile_plate() -> Mesh:
	var t := TorusMesh.new()
	t.inner_radius = 0.42
	t.outer_radius = 0.72
	t.rings = 28
	t.ring_segments = 10
	return t


func place_jeton(i: int) -> Vector3:
	return piste.point(liste_jetons[i][0], liste_jetons[i][1], liste_jetons[i][2])


func _tourner_jetons() -> void:
	for i in liste_jetons.size():
		var r := piste.repere(liste_jetons[i][0])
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

## Pour la planche : [point exact, normale, envol] à l'endroit où elle roule, ou rien si elle n'est plus sur la route
func sous_la_planche(p: Vector3, vit: float) -> Array:
	var l := envers.to_local(p)
	var d := piste.proche(l, s)
	var r := piste.repere(d)
	var o: Vector3 = l - r[0]
	var u := o.dot(r[2]) / Piste.LARGE
	var bout := not piste.ferme and (d < 0.4 or d > piste.longueur - 0.4)
	if bout or absf(o.dot(r[3])) > 7.0 or (absf(u) > 1.02 and piste.ouvert(d, signf(u))) or absf(u) > 1.4:
		return []
	u = clampf(u, -0.97, 0.97) if not piste.ouvert(d, signf(u)) else u
	var q := piste.surface(d, u)
	return [envers.to_global(q[0]), q[1], piste.envol(d, u, vit, Skate.PESANTEUR)]


## Vrai tant que le héros est sur la route (ou en l'air au-dessus) : elle prend alors en main pesanteur, chutes et chrono
func vivre(dt: float, p: Vector3) -> bool:
	_t += dt
	bilan_t = maxf(bilan_t - dt, 0.0)
	_elan_libre = maxf(_elan_libre - dt, 0.0)
	if not liste_jetons.is_empty():
		_tourner_jetons()
	s = piste.proche(p, s if en_route else -1.0)
	var r := piste.repere(s)
	var o: Vector3 = p - r[0]
	if en_route and heros.au_sol and absf(o.dot(r[3])) > 6.5:
		s = piste.proche(p)                  # retombé sur un autre étage de la route
		r = piste.repere(s)
		o = p - r[0]
	var x := o.dot(r[2])
	var dessus := o.dot(r[3])
	var dedans := absf(x) < Piste.LARGE + (0.2 if piste.ouvert(s, signf(x)) else 1.4) and dessus > -1.5 and dessus < 6.5 \
		and (piste.ferme or (s > 0.6 and s < piste.longueur - 0.6))
	for rival in rivaux:
		rival.vivre(dt)
	if heros.au_sol:
		if dedans:
			if not en_route:
				_entrer()
				_avant_s = 0.0 if s < 12.0 else s
			_sol_s = s
		elif en_route:
			# en pleine course, tomber de la route ramène dessus ; à pied, ou sorti au ras du sol, on la quitte
			if phase == "course" and heros.skate.sur and dessus < -2.0 and (piste.ferme or s < piste.longueur - 12.0):
				relever()
				return true
			_quitter()
	if not en_route:
		if phase == "fini" and bilan_t <= 0.0:
			phase = "pret"                 # la course est loin : on peut reprendre un départ
			_ranger()
		if duel and phase == "pret" and rivaux.size() and _t > _fin_t:
			_ranger()
		return false
	var h := piste.haut_pesanteur(s, clampf(x, -9.0, 9.0))
	heros.haut_vise = h
	if phase == "grille":
		return true
	if phase == "decompte":
		_decompter(dt)
		return true
	if not heros.au_sol and (o.dot(h) < -13.0 or o.length() > 45.0):
		if not piste.ferme and s > piste.longueur - 12.0:
			_quitter()
			return false
		relever()
		return true
	_courir(dt, p, r)
	_avant_s = s
	return true


var _fin_t := 0.0


func _entrer() -> void:
	en_route = true
	heros.skate.colle = true
	heros.skate.route = self


func _quitter() -> void:
	en_route = false
	heros.skate.colle = false
	heros.haut_vise = Vector3.UP
	_fin_t = _t + 4.0
	if phase in ["grille", "decompte"]:
		heros.fige = false
	if phase != "fini":
		phase = "pret"
		if amis:
			amis = false
			duel = false
			Reseau.course.abandonner()


## Quitte la route sans délai (trajet en ascenseur, retour en haut)
func oublier() -> void:
	if en_route:
		_quitter()
	_ranger()
	phase = "pret"
	bilan_t = 0.0


func _ranger() -> void:
	for r in rivaux:
		r.queue_free()
	rivaux.clear()
	duel = false
	amis = false


func _partir() -> void:
	phase = "course"
	chrono = 0.0
	tour = 1
	tour_t = 0.0
	meilleur_tour = 0.0
	avance = 0.0
	place = 0
	jetons = 0
	score = 0
	bilan_t = 0.0
	gagnees = []
	_pris = {}
	Bruits.jouer(heros, "depart", heros.global_position)
	if not duel:
		envers.monde.interface.annoncer(nom, Envers.CYAN, "%d TOURS" % tours if piste.ferme else "%d MÈTRES DE DESCENTE" % int(depart().y - piste.pos[piste.n - 1].y))


## Course contre les adversaires : tout le monde sur la grille, trois secondes, partez
func defier() -> void:
	_ranger()
	oublier()
	duel = true
	_placer(c.grille, 0.0, true, 0.45)
	_avant_s = s
	for i in 3:
		var r := Rival.new()
		add_child(r)
		r.preparer(self, i, [-0.6, -0.25, 0.1][i], c.rivaux[i])
		rivaux.append(r)
	phase = "decompte"
	decompte = DUREE_DECOMPTE
	heros.fige = true
	envers.monde.interface.annoncer(nom, Envers.CYAN, "TROIS ADVERSAIRES, %s" % ("%d TOURS" % tours if tours > 1 else "UNE DESCENTE"))


## En ligne : sur la grille, en attendant les autres
func attendre(rang: int) -> void:
	_ranger()
	duel = true
	amis = true
	_placer(c.grille, 0.0, true, [-0.6, -0.2, 0.2, 0.6][rang % 4])
	_avant_s = s
	phase = "grille"
	bilan_t = 0.0
	heros.fige = true


## Tout le monde est là. avance_ : ce que le message a mis à venir
func decompter(avance_: float) -> void:
	phase = "decompte"
	decompte = DUREE_DECOMPTE - avance_
	envers.monde.interface.annoncer(nom, Envers.CYAN, "%d JOUEURS, %s" % [combien(), "%d TOURS" % tours if tours > 1 else "UNE DESCENTE"])


func combien() -> int:
	return Reseau.course.inscrits.size() if amis else rivaux.size() + 1


func _decompter(dt: float) -> void:
	var avant := ceili(decompte)
	decompte -= dt
	if decompte > 0.0:
		if ceili(decompte) < avant or avant == int(DUREE_DECOMPTE) and decompte + dt >= DUREE_DECOMPTE:
			Bruits.jouer(heros, "cristal", heros.global_position, 0.8)
		return
	heros.fige = false
	_partir()
	avance = s - c.ligne
	heros.skate.vit = 9.0
	heros.velocity = heros.skate._av() * 9.0
	for r in rivaux:
		r.partir()


## Distance à couvrir du portique à l'arrivée
func distance() -> float:
	return piste.longueur * tours if piste.ferme else piste.longueur - 15.0 - float(c.ligne)


func _courir(dt: float, p: Vector3, r: Array) -> void:
	var pas := wrapf(s - _avant_s, -piste.longueur * 0.5, piste.longueur * 0.5) if piste.ferme else s - _avant_s
	if phase != "course" and not duel and _avant_s <= c.ligne and s > c.ligne and s < c.ligne + 34.0:
		_partir()
		pas = s - c.ligne
	if phase == "course":
		chrono += dt
		tour_t += dt
		avance += pas
		if duel:
			place = 1
			for v in rivaux:
				place += int(v.avance > avance)
			if amis:
				place = Reseau.course.place(avance)
		var ici := p + heros.grav.y * 0.9
		for i in liste_jetons.size():
			if not _pris.has(i) and place_jeton(i).distance_to(ici) < 2.3:
				_pris[i] = true
				jetons += 1
				Bruits.jouer(heros, "gemme", heros.global_position, 0.8 + 0.07 * jetons, 2.0)
				Vfx.gerbe(envers, heros.global_position + heros.grav.y, "magie", 14, 0.7, OR)
		if avance >= (piste.longueur * tour if piste.ferme else distance()):
			if piste.ferme and (meilleur_tour <= 0.0 or tour_t < meilleur_tour):
				meilleur_tour = tour_t
			if tour < tours:
				envers.monde.interface.annoncer("DERNIER TOUR" if tour == tours - 1 else "TOUR %d" % (tour + 1), Envers.CYAN, Envers.temps(tour_t))
				Bruits.jouer(heros, "gemme", heros.global_position, 1.1)
				tour += 1
				tour_t = 0.0
			else:
				_arriver()
	if _elan_libre > 0.0 or not heros.au_sol:
		return
	for e in piste.elans:
		if absf(s - e[0]) < 5.5 and absf((p - piste.point(s, e[1])).dot(r[2])) < 3.1:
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


func _reussi(d: Array) -> bool:
	match d[2]:
		"temps":
			return chrono <= d[3]
		"tour":
			return meilleur_tour > 0.0 and meilleur_tour <= d[3]
		"jetons":
			return jetons >= liste_jetons.size()
		"figures":
			return score >= d[3]
		"gagner":
			return duel and not amis and place == 1      # l'étoile se gagne contre les trois adversaires
	return true


func _arriver() -> void:
	phase = "fini"
	if amis:
		Reseau.course.arrive(chrono)
		place = Reseau.course.place(avance)
	if heros.skate.sur:
		heros.skate._encaisser()             # le combo en cours compte
	var t := meilleur_tour if piste.ferme else chrono
	var ancien := float(records.get(id, 0.0))
	nouveau = ancien <= 0.0 or t < ancien
	if nouveau:
		records[id] = t
	gagnees = []
	for d in defis:
		if not etoiles.has(d[0]) and _reussi(d):
			etoiles[d[0]] = true
			gagnees.append(d[0])
	bilan_t = 9.0
	_fin_t = _t + 9.0
	allumer()
	Bruits.jouer(heros, "niveau", heros.global_position)
	var titre := Envers.temps(chrono)
	if duel:
		titre = ["", "PREMIER !", "DEUXIÈME", "TROISIÈME", "QUATRIÈME"][place]
	var dessous := "RECORD %s" % Envers.temps(records[id])
	if gagnees.size():
		dessous = "%d ÉTOILE%s DE PLUS !" % [gagnees.size(), "S" if gagnees.size() > 1 else ""]
	elif nouveau:
		dessous = "NOUVEAU RECORD"
	envers.monde.interface.annoncer(titre, OR if gagnees.size() else Envers.CYAN, dessous)
	envers.monde.combat.gagner_xp(15.0 + 30.0 * gagnees.size())
	envers.monde.combat.sauver()


## Juste après l'arrivée, on peut repartir du haut
func peut_refaire() -> bool:
	return phase == "fini" and bilan_t > 0.0


func au_depart(p: Vector3) -> bool:
	return phase == "pret" and p.distance_to(depart()) < 13.0


## Touche « agir » près du départ ou à l'arrivée
func agir(p: Vector3) -> bool:
	if phase == "grille":
		Reseau.course.partir()
		return true
	if peut_refaire():
		if amis:
			Reseau.course.proposer(self)
		elif duel:
			defier()
		else:
			recommencer()
		return true
	if au_depart(p):
		if Reseau.course.possible():
			Reseau.course.proposer(self)
		else:
			defier()
		return true
	return false


func recommencer() -> void:
	oublier()
	_placer(maxf(c.ligne - 4.5, 1.5), 0.0, true)
	_avant_s = s


## Tombé : on repart un peu avant, ou avant l'élan s'il s'agit d'un saut manqué. Le chrono continue.
func relever() -> void:
	var d := _sol_s - 8.0
	if not piste.ferme:
		d = maxf(d, 1.5)
	for v in piste.sauts:
		if d > v[0] - 50.0 and d < v[0] + v[1] + 2.0:
			d = v[0] - 50.0
	_placer(piste.tourne(d), 14.0, heros.skate.sur)


func _placer(d: float, v: float, skate: bool, u := 0.0) -> void:
	if heros.skate.sur:
		heros.skate.descendre()
	heros.velocity = Vector3.ZERO
	heros.pique = false
	heros._dash_t = 0.0
	heros.gravite_nette(piste.haut_pesanteur(d))
	heros.global_position = envers.to_global(piste.surface(d, u)[0])
	var a: Vector3 = heros.grav.transposed() * (piste.repere(d)[1] as Vector3)
	heros.yaw_cam = atan2(-a.x, -a.z)
	heros.pitch_cam = -0.2
	heros._cap = heros.yaw_cam + PI
	s = d
	_sol_s = d
	_entrer()
	if skate:
		heros.au_sol = true
		heros.velocity = a * maxf(v, 2.5)
		heros.skate.monter()
	heros.pivot_cam.global_position = heros.global_position + heros.grav.y * 1.55
	heros.sans_lissage()
	envers.monde.ecran.flash_ecran(0.6)
	Bruits.jouer(heros, "cristal", heros.global_position)
	Vfx.gerbe(envers, heros.global_position + heros.grav.y, "magie", 40, 1.2, Envers.VIOLET)


func invite(p: Vector3) -> String:
	if phase == "grille":
		if Reseau.course.orga != Reseau.moi:
			return "EN ATTENTE DU DÉPART"
		return "%s : PARTIR MAINTENANT" % Touches.nom("agir") + (" CONTRE 3 ADVERSAIRES" if combien() < 2 else "")
	if peut_refaire():
		return "%s : %s" % [Touches.nom("agir"), "REVANCHE" if duel else "REFAIRE " + nom]
	if au_depart(p) and Reseau.course.possible():
		return "%s : COURSE AVEC TES AMIS     %s : SEUL, CONTRE LA MONTRE" % [Touches.nom("agir"), Touches.nom("skate")]
	if au_depart(p):
		return "%s : COURSE CONTRE 3 ADVERSAIRES     %s : SEUL, CONTRE LA MONTRE" % [Touches.nom("agir"), Touches.nom("skate")] if not heros.skate.sur \
			else "%s : COURSE CONTRE 3 ADVERSAIRES" % Touches.nom("agir")
	return ""
