class_name Monde
extends Node3D
## Le MONDE DU DESSUS : construit à partir d'une graine (GenMonde), avec le kit low poly de tools/blender/make_monde.py.
## Terrain à facettes en tronçons de 80 m, eau, végétation par biome (MultiMesh par région de 320 m),
## ville fortifiée au centre (remparts, tours, portes, château, église, place du marché, maisons),
## hameaux le long des routes, moulins dans les champs, îles flottantes.
##
## Pour l'instant on le parcourt en caméra libre (le personnage en troisième personne viendra à l'étape suivante) :
##   souris : regarder (clic pour capturer la souris, Échap pour la libérer) · ZQSD / WASD : voler
##   Espace / Ctrl : monter / descendre · Maj : vite · R : nouveau monde (nouvelle graine) · M : carte
## Ligne de commande : -- --graine=1234 · --captures=<dossier>

const TRONCON := 20                    # facettes par côté d'un tronçon de terrain (20 × 4 m = 80 m)
const REGION := 320.0                  # côté d'une région de végétation (m)

## Végétation : [objet, probabilité par case de 4 m, échelle min, échelle max, contour, distance d'affichage]
const FLORE := {
	GenMonde.B.PRAIRIE: [["arbre_rond", 0.01, 0.8, 1.3, true, 900.0], ["arbre_haut", 0.007, 0.8, 1.2, true, 900.0], ["buisson", 0.012, 0.7, 1.3, true, 260.0],
		["fleurs", 0.035, 0.8, 1.4, false, 110.0], ["herbe", 0.09, 0.8, 1.5, false, 70.0], ["rocher", 0.004, 0.5, 1.4, true, 500.0]],
	GenMonde.B.FORET: [["arbre_rond", 0.08, 0.9, 1.5, true, 900.0], ["arbre_haut", 0.09, 0.9, 1.6, true, 900.0], ["arbre_automne", 0.04, 0.9, 1.4, true, 900.0],
		["sapin", 0.035, 0.8, 1.4, true, 900.0], ["buisson", 0.03, 0.7, 1.3, true, 260.0], ["herbe", 0.05, 0.8, 1.4, false, 70.0],
		["fleurs", 0.01, 0.8, 1.2, false, 110.0], ["rocher", 0.006, 0.5, 1.5, true, 500.0]],
	GenMonde.B.MARAIS: [["arbre_sombre", 0.04, 0.8, 1.4, true, 900.0], ["arbre_mort", 0.025, 0.8, 1.5, true, 700.0], ["herbe", 0.05, 0.8, 1.5, false, 70.0],
		["champi_geant_t", 0.003, 0.6, 1.2, true, 600.0], ["buisson", 0.015, 0.7, 1.2, true, 260.0]],
	GenMonde.B.DESERT: [["cactus", 0.02, 0.7, 1.5, true, 700.0], ["rocher_desert", 0.01, 0.6, 1.8, true, 700.0], ["arbre_mort", 0.002, 0.7, 1.2, true, 600.0]],
	GenMonde.B.TOUNDRA: [["sapin_neige", 0.05, 0.8, 1.5, true, 900.0], ["rocher_neige", 0.01, 0.6, 1.5, true, 700.0], ["arbre_mort", 0.004, 0.7, 1.2, true, 600.0]],
	GenMonde.B.MONTAGNE: [["sapin", 0.03, 0.8, 1.6, true, 900.0], ["rocher", 0.02, 0.6, 2.0, true, 700.0], ["rocher_grand", 0.006, 0.6, 1.6, true, 900.0],
		["herbe", 0.03, 0.8, 1.3, false, 70.0]],
	GenMonde.B.ENCHANTEE: [["champi_geant", 0.03, 0.7, 1.6, true, 900.0], ["champi_geant_t", 0.035, 0.7, 1.5, true, 800.0], ["cristaux", 0.025, 0.6, 1.8, true, 800.0],
		["arbre_sombre", 0.025, 0.8, 1.4, true, 900.0], ["fleurs", 0.05, 0.8, 1.5, false, 110.0], ["herbe", 0.05, 0.8, 1.4, false, 70.0]],
}
const MAISONS := ["maison_a", "maison_b", "maison_c", "maison_a", "maison_b", "maison_c", "maison_pierre"]

var gen: GenMonde
var cam: Camera3D
var hud: Label
var carte: TextureRect
var _decor: Node3D
var _scenes := {}
var _meshes := {}
var _iles: Array = []                  # [noeud, hauteur de base, phase]
var _pales: Array[Node3D] = []
var _yaw := 0.0
var _pitch := -0.3
var _t := 0.0
var _batis: Array = []                 # [position Vector2, rayon] des bâtiments déjà posés


func _ready() -> void:
	var graine := randi() % 100000
	var dossier := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--graine="):
			graine = int(a.substr(9))
		elif a.begins_with("--captures="):
			dossier = a.substr(11)
	_environnement()
	cam = Camera3D.new()
	cam.fov = 70.0
	cam.far = 3000.0
	add_child(cam)
	_interface()
	construire(graine)
	if dossier != "":
		_captures(dossier)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# ---------------------------------------------------------------------------------------------- construction

func construire(graine: int) -> void:
	if _decor:
		_decor.queue_free()
	_decor = Node3D.new()
	_decor.name = "Decor"
	add_child(_decor)
	_iles.clear()
	_pales.clear()
	_batis.clear()
	gen = GenMonde.new(graine)
	gen.generer()
	var t0 := Time.get_ticks_msec()
	_terrain()
	_eau()
	_ville()
	_campagne()
	_vegetation()
	_iles_flottantes()
	print("monde construit en %d ms" % (Time.get_ticks_msec() - t0))
	_carte()
	_placer_camera(Vector3(170, gen.h_ville + 90, 210), Vector3(0, gen.h_ville, 0))


func _terrain() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/terrain_toon.gdshader")
	var nb := (GenMonde.N - 1) / TRONCON
	var N := GenMonde.N
	var demi := GenMonde.TAILLE * 0.5
	for cj in nb:
		for ci in nb:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for j in range(cj * TRONCON, (cj + 1) * TRONCON):
				for i in range(ci * TRONCON, (ci + 1) * TRONCON):
					var k := j * N + i
					var a := Vector3(-demi + i * GenMonde.PAS, gen.h[k], -demi + j * GenMonde.PAS)
					var b := Vector3(a.x + GenMonde.PAS, gen.h[k + 1], a.z)
					var c := Vector3(a.x, gen.h[k + N], a.z + GenMonde.PAS)
					var d := Vector3(a.x + GenMonde.PAS, gen.h[k + N + 1], a.z + GenMonde.PAS)
					var ca: Color = gen.couleur[k]
					var cb: Color = gen.couleur[k + 1]
					var cc: Color = gen.couleur[k + N]
					var cd: Color = gen.couleur[k + N + 1]
					var var1 := 1.0 + ((hash(k) % 100) / 100.0 - 0.5) * 0.08
					var var2 := 1.0 + ((hash(k * 7 + 3) % 100) / 100.0 - 0.5) * 0.08
					_tri(st, a, b, d, ((ca + cb + cd) / 3.0) * var1)
					_tri(st, a, d, c, ((ca + cd + cc) / 3.0) * var2)
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.material_override = mat
			_decor.add_child(mi)
	# collision : une seule carte de hauteurs
	var corps := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var hm := HeightMapShape3D.new()
	hm.map_width = N
	hm.map_depth = N
	hm.map_data = gen.h
	cs.shape = hm
	cs.scale = Vector3(GenMonde.PAS, 1.0, GenMonde.PAS)
	corps.add_child(cs)
	_decor.add_child(corps)


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var n := (c - a).cross(b - a).normalized()
	if n.y < 0.0:
		var t := b
		b = c
		c = t
		n = -n
	st.set_normal(n)
	st.set_color(col)
	st.add_vertex(a)
	st.set_normal(n)
	st.set_color(col)
	st.add_vertex(b)
	st.set_normal(n)
	st.set_color(col)
	st.add_vertex(c)


func _eau() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(GenMonde.TAILLE, GenMonde.TAILLE)
	pm.subdivide_width = 160
	pm.subdivide_depth = 160
	mi.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/eau_toon.gdshader")
	mi.material_override = m
	mi.position.y = GenMonde.NIVEAU_EAU
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_decor.add_child(mi)


# ---------------------------------------------------------------------------------------------- kit

func _scene(nom: String) -> PackedScene:
	if not _scenes.has(nom):
		_scenes[nom] = load("res://assets/monde/%s.glb" % nom)
	return _scenes[nom]


## Pose un objet du kit (en dessin animé), base au sol ; rend le nœud
func poser(nom: String, pos: Vector3, rot_y := 0.0, echelle := 1.0, collision := true) -> Node3D:
	var n: Node3D = _scene(nom).instantiate()
	_decor.add_child(n)
	n.position = pos
	n.rotation.y = rot_y
	n.scale = Vector3.ONE * echelle
	Toon.appliquer(n, 0.02, false)
	for p in n.find_children("pales", "Node3D", true, false):
		_pales.append(p)
	if collision:
		var aabb := AABB()
		var premier := true
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var bb: AABB = (mi as MeshInstance3D).mesh.get_aabb()
			bb = (mi as Node3D).transform * bb
			aabb = bb if premier else aabb.merge(bb)
			premier = false
		var corps := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = aabb.size * Vector3(0.9, 1.0, 0.9)
		cs.shape = bx
		cs.position = aabb.get_center()
		corps.add_child(cs)
		n.add_child(corps)
	return n


## Pose orientée par une base complète (remparts, portes)
func poser_base(nom: String, pos: Vector3, base: Basis) -> Node3D:
	var n := poser(nom, pos, 0.0, 1.0, true)
	n.basis = base
	return n


func _mesh_toon(nom: String, contour: bool) -> Mesh:
	var cle := nom + (":c" if contour else "")
	if _meshes.has(cle):
		return _meshes[cle]
	var n: Node3D = _scene(nom).instantiate()
	var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	var m: Mesh = mi.mesh.duplicate()
	for i in m.get_surface_count():
		var src := mi.get_active_material(i)
		var t: Material = Toon._toon(src, mi.mesh, 0.015, false, true)
		if not contour and t is ShaderMaterial:
			t = (t as ShaderMaterial).duplicate()
			t.next_pass = null
		m.surface_set_material(i, t)
	n.free()
	_meshes[cle] = m
	return m


func _libre(p: Vector2, r: float) -> bool:
	for b in _batis:
		if p.distance_to(b[0]) < r + float(b[1]):
			return false
	return true


func _sol(p: Vector2, enfonce := 0.3) -> Vector3:
	return Vector3(p.x, gen.hauteur(p.x, p.y) - enfonce, p.y)


# ---------------------------------------------------------------------------------------------- ville

func _ville() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = gen.graine + 17
	var R := GenMonde.R_VILLE
	var nt := 16
	var angles: Array[float] = []
	for k in nt:
		angles.append(k * TAU / nt + PI / nt)
	var portes_ang: Array[float] = []
	for p in gen.portes:
		portes_ang.append(float(p[1]))
	for k in nt:
		var a0 := angles[k]
		var a1 := angles[(k + 1) % nt]
		var p0 := Vector2(sin(a0), cos(a0)) * R
		var p1 := Vector2(sin(a1), cos(a1)) * R
		poser("tour", _sol(p0, 0.5), a0, 1.0)
		_batis.append([p0, 4.0])
		var milieu := (p0 + p1) * 0.5
		var porte := false
		var am := a0 + PI / nt
		for ap in portes_ang:
			if absf(angle_difference(am, ap)) < 0.05:
				porte = true
		var dirn := (p1 - p0).normalized()
		var ext := milieu.normalized()
		if porte:
			var z_ext := Vector3(ext.x, 0, ext.y)
			var b := Basis(Vector3.UP.cross(z_ext), Vector3.UP, z_ext)
			poser_base("porte_ville", _sol(milieu, 0.4), b)
			_batis.append([milieu, 7.0])
			_mur(p0 + dirn * 3.4, milieu - dirn * 6.2, ext)
			_mur(milieu + dirn * 6.2, p1 - dirn * 3.4, ext)
		else:
			_mur(p0 + dirn * 3.4, p1 - dirn * 3.4, ext)
	# château sur sa butte, église, place du marché
	poser("donjon", _sol(Vector2(0, -52), 0.6), 0.0)
	_batis.append([Vector2(0, -52), 13.0])
	var place := Vector2(0, 18)
	var pe := Vector2(40, 10)
	poser("eglise", _sol(pe, 0.4), atan2(place.x - pe.x, place.y - pe.y))
	_batis.append([pe, 12.0])
	_batis.append([place, 20.0])
	poser("puits", _sol(place, 0.1), 0.3)
	for k in 7:
		var a := k * TAU / 7 + 0.2
		var q := place + Vector2(sin(a), cos(a)) * 13.0
		poser("echoppe_r" if k % 2 == 0 else "echoppe_b", _sol(q, 0.1), a + PI)
	for k in 4:
		var a := k * TAU / 4 + 0.6
		poser("lanterne", _sol(place + Vector2(sin(a), cos(a)) * 19.0, 0.1), a, 1.0, false)
	poser("charrette", _sol(place + Vector2(-6, -15), 0.1), 1.2, 1.0, true)
	# maisons le long des rues, façade vers la rue
	for r in gen.rues:
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		var L := a.distance_to(b)
		var d := (b - a).normalized()
		var n := Vector2(-d.y, d.x)
		var s := 10.0
		while s < L - 6.0:
			for cote in [-1.0, 1.0]:
				var p: Vector2 = a + d * s + n * cote * 9.5
				if _libre(p, 4.2) and p.length() < R - 9.0:
					var face: Vector2 = -n * cote
					_maison(p, atan2(face.x, face.y) + rng.randf_range(-0.08, 0.08), rng)
			s += rng.randf_range(8.5, 10.5)
	# puis le reste de la ville, un peu de travers comme les vraies vieilles villes
	var essais := 0
	while essais < 900:
		essais += 1
		var a := rng.randf() * TAU
		var rr := sqrt(rng.randf()) * (R - 10.0)
		var p := Vector2(sin(a), cos(a)) * rr
		if gen.marque[gen.idx(p.x, p.y)] >= 2 or not _libre(p, 4.4):
			continue
		var vers := (place - p).normalized()
		_maison(p, atan2(vers.x, vers.y) + rng.randf_range(-0.5, 0.5), rng)
	print("ville : %d bâtiments" % _batis.size())


func _mur(a: Vector2, b: Vector2, ext: Vector2) -> void:
	var L := a.distance_to(b)
	if L < 1.0:
		return
	var n := int(ceil(L / 12.0))
	var d := (b - a) / n
	var x := Vector3(d.x, 0, d.y).normalized()
	var z := x.cross(Vector3.UP)
	if z.dot(Vector3(ext.x, 0, ext.y)) < 0.0:
		x = -x
		z = -z
	for i in n:
		var m := a + d * (i + 0.5)
		var bas := Basis(x * (d.length() / 12.0), Vector3.UP, z)
		poser_base("rempart", _sol(m, 0.8), bas)


func _maison(p: Vector2, rot: float, rng: RandomNumberGenerator) -> void:
	var nom: String = MAISONS[rng.randi() % MAISONS.size()]
	poser(nom, _sol(p, 0.25), rot, rng.randf_range(0.9, 1.1))
	_batis.append([p, 4.6])
	if rng.randf() < 0.35:
		var c := p + Vector2(sin(rot + 1.2), cos(rot + 1.2)) * 4.0
		poser("tonneau" if rng.randf() < 0.5 else "caisse", _sol(c, 0.05), rng.randf() * TAU, 1.0, false)


# ---------------------------------------------------------------------------------------------- campagne

func _campagne() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = gen.graine + 29
	# moulins dans les champs
	var moulins := 0
	var essais := 0
	while moulins < 4 and essais < 400:
		essais += 1
		var a := rng.randf() * TAU
		var p := Vector2(sin(a), cos(a)) * rng.randf_range(170.0, 300.0)
		var k := gen.idx(p.x, p.y)
		if gen.marque[k] != 4 or gen.pente(p.x, p.y) > 0.25 or not _libre(p, 30.0):
			continue
		poser("moulin", _sol(p, 0.3), rng.randf() * TAU)
		_batis.append([p, 6.0])
		moulins += 1
	# hameaux le long des routes
	for route in gen.routes:
		if route.size() < 30:
			continue
		var centre: Vector2 = route[rng.randi_range(22, mini(40, route.size() - 1))]
		var prec: Vector2 = route[maxi(route.find(centre) - 1, 0)]
		var d := (centre - prec).normalized()
		var n := Vector2(-d.y, d.x)
		for k in rng.randi_range(3, 6):
			var p := centre + d * rng.randf_range(-25.0, 25.0) + n * (rng.randf_range(9.0, 16.0) * (1.0 if k % 2 == 0 else -1.0))
			if gen.hauteur(p.x, p.y) < GenMonde.NIVEAU_EAU + 1.0 or gen.pente(p.x, p.y) > 0.5 or not _libre(p, 5.0):
				continue
			var face := (centre - p).normalized()
			_maison(p, atan2(face.x, face.y), rng)
		var pp := centre + n * 5.0
		if _libre(pp, 2.0):
			poser("puits", _sol(pp, 0.1), 0.0)
			_batis.append([pp, 2.0])
	# lanternes le long des routes près de la ville
	for route in gen.routes:
		for i in range(2, mini(route.size(), 26), 4):
			var p: Vector2 = route[i]
			var q: Vector2 = route[i - 1]
			var n := (p - q).normalized()
			var l := p + Vector2(-n.y, n.x) * 4.0
			poser("lanterne", _sol(l, 0.1), atan2(n.x, n.y), 1.0, false)


func _vegetation() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = gen.graine + 5
	var lots := {}            # "région:objet" -> Array[Transform3D]
	var N := GenMonde.N
	var demi := GenMonde.TAILLE * 0.5
	for j in N - 1:
		for i in N - 1:
			var k := j * N + i
			if gen.marque[k] != 0:
				continue
			var x := -demi + (i + rng.randf()) * GenMonde.PAS
			var z := -demi + (j + rng.randf()) * GenMonde.PAS
			var r := Vector2(x, z).length()
			if r < GenMonde.R_PLATEAU:
				continue
			var hh := gen.hauteur(x, z)
			var b: int = gen.biome[k]
			var p := -1.0
			var liste: Array = FLORE[b]
			# roseaux au bord de l'eau, partout
			if hh > GenMonde.NIVEAU_EAU - 0.3 and hh < GenMonde.NIVEAU_EAU + 0.8 and rng.randf() < 0.12:
				_ajouter(lots, "roseaux", x, z, hh, rng, 0.8, 1.3)
				continue
			if hh < GenMonde.NIVEAU_EAU + 0.4:
				continue
			for e in liste:
				if rng.randf() >= float(e[1]):
					continue
				var nom: String = e[0]
				if p < 0.0:
					p = gen.pente(x, z)
				if p > 0.9 and nom != "rocher" and nom != "rocher_grand":
					continue
				if hh > 72.0 and nom == "sapin":
					nom = "sapin_neige"
				if b == GenMonde.B.DESERT and nom == "cactus" and hh < GenMonde.NIVEAU_EAU + 2.0:
					nom = "palmier"
				_ajouter(lots, nom, x, z, hh, rng, float(e[2]), float(e[3]))
				break
	var total := 0
	for cle in lots:
		var morceaux := String(cle).split(":")
		var nom := morceaux[1]
		var contour := true
		var portee := 900.0
		for b in FLORE:
			for e in FLORE[b]:
				if e[0] == nom:
					contour = e[4]
					portee = e[5]
		if nom == "roseaux":
			contour = false
			portee = 200.0
		if nom == "palmier":
			portee = 700.0
		var ts: Array = lots[cle]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _mesh_toon(nom, contour)
		mm.instance_count = ts.size()
		for i in ts.size():
			mm.set_instance_transform(i, ts[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.visibility_range_end = portee
		mmi.visibility_range_end_margin = 20.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		if not contour:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_decor.add_child(mmi)
		total += ts.size()
	print("végétation : %d objets en %d lots" % [total, lots.size()])


func _ajouter(lots: Dictionary, nom: String, x: float, z: float, hh: float, rng: RandomNumberGenerator, e0: float, e1: float) -> void:
	var reg := "%d_%d" % [int(floor(x / REGION)), int(floor(z / REGION))]
	var cle := reg + ":" + nom
	if not lots.has(cle):
		lots[cle] = []
	var s := rng.randf_range(e0, e1)
	var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.15), s))
	# légère inclinaison (rien n'est parfaitement droit dans un dessin animé)
	b = Basis(Vector3(1, 0, 0), rng.randf_range(-0.06, 0.06)) * b
	(lots[cle] as Array).append(Transform3D(b, Vector3(x, hh - 0.15 * s, z)))


func _iles_flottantes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = gen.graine + 41
	var poses := 0
	var essais := 0
	while poses < 26 and essais < 2000:
		essais += 1
		var x := rng.randf_range(-640.0, 640.0)
		var z := rng.randf_range(-640.0, 640.0)
		if Vector2(x, z).length() < 200.0:
			continue
		var b := gen.biome_en(x, z)
		if b != GenMonde.B.ENCHANTEE and rng.randf() > 0.15:
			continue
		var s := rng.randf_range(0.7, 1.7)
		var y := maxf(gen.hauteur(x, z), GenMonde.NIVEAU_EAU) + rng.randf_range(45.0, 130.0)
		var ile := poser("ile_flottante", Vector3(x, y, z), rng.randf() * TAU, s, true)
		for k in rng.randi_range(1, 3):
			var a := rng.randf() * TAU
			var d := rng.randf_range(0.0, 4.5)
			var nom: String = ["arbre_sombre", "cristaux", "champi_geant", "arbre_rond", "champi_geant_t"][rng.randi() % 5]
			var o := poser(nom, Vector3.ZERO, rng.randf() * TAU, 1.0, false)
			o.reparent(ile, false)
			o.position = Vector3(cos(a) * d, 0.3, sin(a) * d)
		_iles.append([ile, y, rng.randf() * TAU])
		poses += 1


# ---------------------------------------------------------------------------------------------- ambiance, caméra, interface

func _environnement() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	var ciel := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.26, 0.5, 0.92)
	sm.sky_horizon_color = Color(0.72, 0.84, 0.96)
	sm.ground_horizon_color = Color(0.72, 0.84, 0.96)
	sm.ground_bottom_color = Color(0.35, 0.45, 0.55)
	sm.sun_angle_max = 8.0
	ciel.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = ciel
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.92
	e.tonemap_white = 1.6
	e.fog_enabled = true
	e.fog_light_color = Color(0.72, 0.82, 0.95)
	e.fog_density = 0.00055
	e.fog_aerial_perspective = 0.4
	e.fog_sky_affect = 0.0
	e.glow_enabled = true
	e.glow_intensity = 0.25
	e.glow_hdr_threshold = 1.2
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.12
	we.environment = e
	add_child(we)
	var soleil := DirectionalLight3D.new()
	soleil.rotation = Vector3(-0.72, 0.65, 0.0)
	soleil.light_energy = 1.1
	soleil.light_color = Color(1.0, 0.96, 0.88)
	soleil.shadow_enabled = true
	soleil.directional_shadow_max_distance = 260.0
	add_child(soleil)


func _interface() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	hud = Label.new()
	hud.position = Vector2(20, 16)
	hud.add_theme_font_size_override("font_size", 16)
	hud.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	hud.add_theme_constant_override("outline_size", 5)
	cl.add_child(hud)
	carte = TextureRect.new()
	carte.position = Vector2(20, 80)
	carte.size = Vector2(300, 300)
	carte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	carte.visible = false
	cl.add_child(carte)


## Carte vue de dessus (couleurs du terrain, eau, ville) ; touche M
func _carte() -> void:
	var N := GenMonde.N
	var img := Image.create(N, N, false, Image.FORMAT_RGB8)
	for j in N:
		for i in N:
			var k := j * N + i
			var c: Color = gen.couleur[k]
			if gen.h[k] < GenMonde.NIVEAU_EAU:
				c = Color(0.25, 0.55, 0.88)
			# ombrage du relief
			if i > 0:
				c = c.darkened(clampf((gen.h[k - 1] - gen.h[k]) * 0.08, -0.15, 0.3))
			img.set_pixel(i, j, c)
	for b in _batis:
		var p: Vector2 = b[0]
		var ii := int((p.x + GenMonde.TAILLE * 0.5) / GenMonde.PAS)
		var jj := int((p.y + GenMonde.TAILLE * 0.5) / GenMonde.PAS)
		img.fill_rect(Rect2i(ii - 1, jj - 1, 2, 2), Color(0.55, 0.25, 0.18))
	carte.texture = ImageTexture.create_from_image(img)
	_image_carte = img


var _image_carte: Image


func _placer_camera(pos: Vector3, cible: Vector3) -> void:
	cam.position = pos
	var d := cible - pos
	_yaw = atan2(-d.x, -d.z)
	_pitch = atan2(d.y, Vector2(d.x, d.z).length())
	cam.rotation = Vector3(_pitch, _yaw, 0)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw -= e.relative.x * 0.0025
		_pitch = clampf(_pitch - e.relative.y * 0.0025, -1.5, 1.5)
	elif e is InputEventMouseButton and e.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_ESCAPE:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			KEY_R:
				construire(randi() % 100000)
			KEY_M:
				carte.visible = not carte.visible


func _process(dt: float) -> void:
	_t += dt
	for il in _iles:
		var n: Node3D = il[0]
		if is_instance_valid(n):
			n.position.y = float(il[1]) + sin(_t * 0.35 + float(il[2])) * 1.8
			n.rotation.y += dt * 0.02
	for p in _pales:
		if is_instance_valid(p):
			p.rotate_object_local(Vector3(0, 0, 1), dt * 0.9)
	var v := Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W):
		v.z -= 1
	if Input.is_physical_key_pressed(KEY_S):
		v.z += 1
	if Input.is_physical_key_pressed(KEY_A):
		v.x -= 1
	if Input.is_physical_key_pressed(KEY_D):
		v.x += 1
	if Input.is_physical_key_pressed(KEY_SPACE):
		v.y += 1
	if Input.is_physical_key_pressed(KEY_CTRL):
		v.y -= 1
	var vit := 120.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 30.0
	cam.rotation = Vector3(_pitch, _yaw, 0)
	var dep := (cam.global_basis * Vector3(v.x, 0, v.z)) + Vector3.UP * v.y
	cam.position += dep * vit * dt
	if gen:
		var sol := gen.hauteur(cam.position.x, cam.position.z)
		cam.position.y = maxf(cam.position.y, maxf(sol, GenMonde.NIVEAU_EAU) + 1.7)
		var b := gen.biome_en(cam.position.x, cam.position.z)
		hud.text = "MONDE DU DESSUS · graine %d · %s · %d m d'altitude · %d img/s\nSouris regarder · ZQSD voler · Espace/Ctrl monter/descendre · Maj vite · R nouveau monde · M carte" % [
			gen.graine, GenMonde.NOMS[b], int(cam.position.y), Engine.get_frames_per_second()]


# ---------------------------------------------------------------------------------------------- captures

func _photo(dossier: String, nom: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dossier.path_join(nom + ".png"))
	print("capture : ", nom)


## Trouve un endroit bien typé d'un biome (loin de la ville, au-dessus de l'eau)
func _trouver(b: int) -> Vector2:
	var meilleur := Vector2.INF
	var score_max := -1
	for j in range(-17, 18):
		for i in range(-17, 18):
			var p := Vector2(i, j) * 40.0
			if p.length() < 260.0 or gen.hauteur(p.x, p.y) < GenMonde.NIVEAU_EAU + 1.0:
				continue
			var s := 0
			for dj in [-1, 0, 1]:
				for di in [-1, 0, 1]:
					if gen.biome_en(p.x + di * 30.0, p.y + dj * 30.0) == b:
						s += 1
			if s > score_max:
				score_max = s
				meilleur = p
	return meilleur if score_max >= 5 else Vector2.INF


func _captures(dossier: String) -> void:
	DirAccess.make_dir_recursive_absolute(dossier)
	_image_carte.resize(800, 800, Image.INTERPOLATE_NEAREST)
	_image_carte.save_png(dossier.path_join("carte.png"))
	var hv := gen.h_ville
	await get_tree().create_timer(0.5).timeout
	_placer_camera(Vector3(170, hv + 95, 200), Vector3(0, hv, -5))
	await _photo(dossier, "v1_ville")
	var porte: Vector2 = gen.portes[0][0]
	var dehors := porte * 1.6
	_placer_camera(Vector3(dehors.x, gen.hauteur(dehors.x, dehors.y) + 4.0, dehors.y), Vector3(porte.x, hv + 6.0, porte.y))
	await _photo(dossier, "v2_porte")
	_placer_camera(Vector3(8, hv + 5.5, 50), Vector3(0, hv + 3.0, 10))
	await _photo(dossier, "v3_place")
	_placer_camera(Vector3(30, hv + 14, -6), Vector3(0, hv + 14, -52))
	await _photo(dossier, "v4_chateau")
	var c := Vector2(1, 1).normalized() * 230.0
	_placer_camera(Vector3(c.x * 0.6, hv + 45, c.y * 0.6), Vector3(c.x * 1.3, hv, c.y * 1.3))
	await _photo(dossier, "v5_campagne")
	var noms := ["foret", "marais", "desert", "toundra", "montagne", "enchantee"]
	var bs := [GenMonde.B.FORET, GenMonde.B.MARAIS, GenMonde.B.DESERT, GenMonde.B.TOUNDRA, GenMonde.B.MONTAGNE, GenMonde.B.ENCHANTEE]
	for i in bs.size():
		var p := _trouver(bs[i])
		if p == Vector2.INF:
			print("pas de biome ", noms[i], " dans ce monde")
			continue
		var dirn := (p - Vector2.ZERO).normalized()
		var o := p - dirn * 70.0
		var ho := maxf(gen.hauteur(o.x, o.y), GenMonde.NIVEAU_EAU) + 22.0
		_placer_camera(Vector3(o.x, ho, o.y), Vector3(p.x, gen.hauteur(p.x, p.y) + 4.0, p.y))
		await _photo(dossier, "b_" + noms[i])
	if _iles.size() > 0:
		var il: Node3D = _iles[0][0]
		var ip := il.global_position
		_placer_camera(ip + Vector3(45, 5, 45), ip + Vector3(0, -4, 0))
		await _photo(dossier, "v6_ile")
	_placer_camera(Vector3(0, 620, 820), Vector3(0, 0, 0))
	await _photo(dossier, "v7_ensemble")
	get_tree().quit()
