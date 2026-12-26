class_name BossGeant
extends Boss
## Les deux dragons à leur vraie taille : plus d'un kilomètre de corps (N anneaux espacés de ECART mètres, GROS de rayon). Toute la
## peau est un seul tube, placé par un shader (geant.gdshaderinc) à partir de la ligne d'anneaux ; seize capsules portent les pas.
##
## LE COMBAT : un bouclier couvre tout son corps. Il attaque l'île ; puis on monte sur son dos (Kokuryū vient longer le bord ;
## Tetsuryū, lui, ne se laisse prendre qu'épuisé, une fois par minute environ, au grappin). Là-haut, deux verrous (EcailleGeant) :
## brisés tous les deux, le bouclier éclate, il nous projette jusque sur l'île, et c'est le duel : quelques dizaines de secondes où
## il se débat en zigzags, crache, lance ses propres écailles, et où nos coups portent enfin. Puis le bouclier se referme.
## Pendant le duel, deux occasions sont pour les armes de mêlée : il plante son museau dans le sol (_a_plonge, MuseauGeant),
## et ses écailles plantées se renvoient d'un coup de lame (renvoyer_ecaille).
## Sa peau brûle et boit la vie. Tetsuryū ouvre des failles : son corps passe d'un bout du ciel à l'autre (_sauter, _coupe).

const N := 30
const ECART := 42.0
const GROS := 34.0
const PAS := 3.0
const DRAIN := 0.011
const ANGLES := 26
const PART_DUEL := 0.24                  # ce qu'un duel peut lui prendre au plus : même le héros le plus fort devra remonter trois ou quatre fois
const IMPACT := 2.9                      # _a_plonge : l'instant où son museau s'enfonce
const COINCE := 4.6                      # combien de temps il y reste ; COINCE_PARE si on l'a paré
const COINCE_PARE := 6.6
const NU := 24.0                         # durée du duel, en secondes

var ile := Vector3.ZERO                  # centre du dessus de l'île
var bord := 28.0                         # son rayon
var cote := Vector3.RIGHT                # de quel côté il se range
var relief: Relief                       # en ville : ce qu'il doit survoler ou contourner (null en plein ciel)
var tour := Vector3.ZERO                 # centre de sa ronde, par rapport à l'île
var tour_r := 225.0                      # son rayon
var haut_piste := 0.4                    # hauteur de son dos au-dessus de l'île quand il se range
var porte_h := false:                    # le héros est sur son dos
	set(x):
		porte_h = x
		_aerien()
var bouclier := true
var nu_t := 0.0                          # secondes de duel restantes
var _duel_t := 0.0
var _duel_pv := 0.0                      # sa vie au début du duel
var _zig := Vector3.ZERO                 # où il file pendant le duel
var _zig_n := 0
var _zig_t := 0.0
var _duel_n := 0
var _volee := []                         # le héros projeté : [d'où, vers où, temps, durée]
var _dit_t := 0.0
var _armure := 1.0
var _q := PackedVector3Array()           # à travers une faille : la ligne de ce qui n'est pas encore passé ; _q0 : à l'image d'avant
var _q0 := PackedVector3Array()
var _coupe := 1000.0                     # l'anneau où le corps est coupé
var _js := -1                            # rang dans _piste du dernier point d'avant la faille
var _passage := {}                          # faille en vue : a, da (entrée, sens), b, db (sortie, sens)
var _portes: Array = []
var _saut_t := 4.0
var _sauts := 0
var _fatigue := 0.0
var _net := false
var ecailles: Array[EcailleGeant] = []
var cassees := 0
var _u := 0.0                            # où est le héros sur le corps
var _local := Vector3.ZERO
var _brule := 0.0                        # depuis combien de temps il est sur la peau
var _drain_t := 0.0
var _piste := PackedVector3Array()       # le chemin de la tête (la ligne du dos), tous les PAS mètres
var _tete_p := Vector3.ZERO
var _cap := Vector3.FORWARD
var _allure := 0.0
var _c := PackedVector3Array()           # centres des anneaux ; _c0 : à l'image d'avant
var _c0 := PackedVector3Array()
var _r := PackedFloat32Array()
var _onde := 1.0
var _onde_but := 1.0
var _corps: Array[StaticBody3D] = []
var _tube: MeshInstance3D
var _peau: ShaderMaterial
var _epines: Array[ShaderMaterial] = []
var tete: Node3D
var _mach: Node3D
var _m0: Transform3D
var _pattes: Array = []
var _perle: Node3D
var _queue: Node3D
var _ailes: Array = []
var _gueule := 0.0
var _regard := Vector3.INF
var _collees: Array = []                 # zones d'attaque collées à son dos : [zone, u, position locale]
var _sens := 1.0
var _angle := 0.0
var _suite := 0
var _feu: Flammes.Souffle
var _faisceau: MeshInstance3D
var _balai := Vector3.ZERO
var _tir_t := 0.0
var _flash := 0.0
var _rage := 0.0
var _ordre: Array = []                   # bancs d'essai : les prochaines attaques
var _dos_t := 4.0
var museau: MuseauGeant                  # planté dans le sol, à portée de lame
var _museau_l := Vector3.ZERO            # le bout du museau, dans le repère de la tête
var _ancre := Vector3.INF                # où ce bout est tenu, et dans quel sens (_axe) ; _tenue : 0 à 1
var _axe := Vector3.DOWN
var _tenue := 0.0
var _coince := 0.0
var _parees := 0
var _conseils := 3
var _demande := false                    # il doit venir se ranger


func _monter() -> void:
	_g = 30.0
	_z = 1.0
	_l = 1.0
	for i in N:
		var u := i / float(N - 1)
		_r.append(GROS * lerpf(0.66, 1.0, smoothstep(0.0, 0.2, u)) * lerpf(1.0, 0.3, smoothstep(0.55, 1.0, u)))
		_c.append(Vector3(0, 0, i * ECART))
	_c0 = _c.duplicate()
	_q = _c.duplicate()
	_q0 = _c.duplicate()
	var noir := espece == "ryu"
	_peau = ShaderMaterial.new()
	_peau.shader = load("res://shaders/geant_peau.gdshader")
	_peau.set_shader_parameter("acier", 0.0 if noir else 1.0)
	_peau.set_shader_parameter("feu", fiche.couleur)
	_peau.set_shader_parameter("armure_c", Color(1.0, 0.55, 0.16) if noir else Color(0.55, 0.45, 1.0))
	if not noir:
		_peau.set_shader_parameter("fond", Color(0.13, 0.14, 0.18))
		_peau.set_shader_parameter("bord", Color(0.36, 0.38, 0.46))
	_tube = MeshInstance3D.new()
	_tube.mesh = _maillage()
	_tube.material_override = _peau
	_tube.custom_aabb = AABB(Vector3(-9000, -3000, -4000), Vector3(9000, 7000, 8000))
	_tube.top_level = true
	_tube.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_tube)
	# deux rangs de grandes épines de part et d'autre du dos : elles bordent le chemin ; de petites plaques entre les deux
	_herisser(150, func(i: int) -> Color: return Color(0.8 + (i / 2) * 0.375, (0.62 + 0.06 * sin(i * 1.7)) * (1.0 if i % 2 else -1.0), 8.0 + 4.0 * absf(sin(i * 0.9)), fmod(i * 0.618, 1.0)), 0.34)
	_herisser(260, func(i: int) -> Color: return Color(0.6 + i * 0.108, (0.95 + 0.5 * fmod(i * 0.37, 1.0)) * (1.0 if i % 2 else -1.0), 5.0 + 4.0 * fmod(i * 0.71, 1.0), fmod(i * 0.618, 1.0)), 0.5)
	var ech := GROS / 0.66
	var sc: PackedScene = load("res://assets/arsenal/lowpoly/boss/ryu.glb" if noir else Matieres.ROBOT % "dragon")
	var src := sc.instantiate()
	if not noir:
		Matieres.habiller(src)
		ech = GROS / 1.0
	tete = _piece(src, "tete")
	_mach = _piece(src, "machoire", tete)
	_m0 = _mach.transform
	_museau_l = _bout_du_museau()
	tete.scale = Vector3.ONE * ech * 0.92
	_queue = _piece(src, "queue")
	for x in [[4, 0.0], [17, 2.0]]:
		for c in ["g", "d"]:
			_pattes.append([_piece(src, "patte_" + c), x[0], x[1] + (PI if c == "d" else 0.0), 1.0 if c == "d" else -1.0, ech])
	if noir:
		_perle = _piece(src, "perle")
	else:
		for c in [-1.0, 1.0]:
			_ailes.append([_piece(src, "aile_g" if c < 0 else "aile_d"), c])
	src.free()
	if noir:
		_noircir()
	else:
		_armer_lumieres(ech)
	for i in (N - 1) * 2:
		var b := StaticBody3D.new()
		b.collision_layer = 1 | COUCHE | DOS
		b.collision_mask = 0
		b.top_level = true
		b.set_meta("relief", true)
		var cs := CollisionShape3D.new()
		var k := CapsuleShape3D.new()
		k.radius = (_rayon_en(i * 0.5) + _rayon_en(i * 0.5 + 0.5)) * 0.5
		k.height = ECART * 0.5 + k.radius * 2.0 + 1.0
		cs.shape = k
		b.add_child(cs)
		add_child(b)
		_corps.append(b)


## Le tour du corps, tout le long : les points sont placés par le shader
func _maillage() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var no := PackedVector3Array()
	var ix := PackedInt32Array()
	var m := (N - 1) * 6 + 1
	for i in m:
		for k in ANGLES + 1:
			v.append(Vector3(0, 0, i))
			no.append(Vector3.UP)
			uv.append(Vector2(i / 6.0, k / float(ANGLES)))
	for i in m - 1:
		for k in ANGLES:
			var a := i * (ANGLES + 1) + k
			var b := a + ANGLES + 1
			ix.append_array([a, a + 1, b, a + 1, b + 1, b])
	var l := []
	l.resize(Mesh.ARRAY_MAX)
	l[Mesh.ARRAY_VERTEX] = v
	l[Mesh.ARRAY_NORMAL] = no
	l[Mesh.ARRAY_TEX_UV] = uv
	l[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, l)
	return am


func _herisser(n: int, place: Callable, large: float) -> void:
	var st := SurfaceTool.new()                # une lame à quatre pans, haute de 1
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var b := [Vector3(-0.09, 0, 0), Vector3(0, 0, -large), Vector3(0.09, 0, 0), Vector3(0, 0, large * 0.7)]
	var mi_ := [Vector3(-0.07, 0.45, 0), Vector3(0, 0.45, -large * 0.8), Vector3(0.07, 0.45, 0), Vector3(0, 0.45, large * 0.45)]
	for k in 4:
		var s := (k + 1) % 4
		for q in [b[k], b[s], mi_[k], b[s], mi_[s], mi_[k], mi_[k], mi_[s], Vector3(0, 1, 0)]:
			st.add_vertex(q)
	st.generate_normals()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = st.commit()
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, place.call(i))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/geant_epine.gdshader")
	mat.set_shader_parameter("pointe", Color(fiche.couleur).darkened(0.25))
	if espece != "ryu":
		mat.set_shader_parameter("couleur", Color(0.2, 0.21, 0.27))
		mat.set_shader_parameter("metal", 0.7)
	mi.material_override = mat
	mi.custom_aabb = _tube.custom_aabb
	mi.top_level = true
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(mi)
	_epines.append(mat)


func _piece(src: Node, nom: String, parent: Node = null) -> Node3D:
	var o: Node3D = src.find_child(nom, true, false)
	var c := Node3D.new()
	var d := o.duplicate() as Node3D
	c.transform = o.transform if parent else Transform3D.IDENTITY
	d.transform = Transform3D.IDENTITY
	c.add_child(d)
	(parent if parent else self).add_child(c)
	if parent == null:
		c.top_level = true
		c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF     # placé à chaque image affichée, comme la peau
	return c


## Noir laqué, un liseré froid, et l'or et le rouge d'origine pour le reste
func _noircir() -> void:
	for x in [tete, _queue, _perle] + _pattes.map(func(p: Array) -> Node3D: return p[0]):
		for mi in (x as Node).find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			for i in m.mesh.get_surface_count():
				var s := m.mesh.surface_get_material(i) as BaseMaterial3D
				var c := s.albedo_color if s else Color.BLACK
				var n := StandardMaterial3D.new()
				n.albedo_color = c.darkened(0.45) if c.v < 0.35 else c
				n.roughness = 0.45
				n.rim_enabled = true
				n.rim = 0.7
				n.rim_tint = 0.1
				if c.v > 0.5 and c.s > 0.5:
					n.emission_enabled = true
					n.emission = c
					n.emission_energy_multiplier = 0.7
				m.set_surface_override_material(i, n)


func _armer_lumieres(ech: float) -> void:
	for i in 4:
		var o := OmniLight3D.new()
		o.light_color = Color(0.7, 0.75, 1.0) if i % 2 else fiche.couleur
		o.light_energy = 60.0
		o.omni_range = 190.0
		o.position = Vector3(1.2 * (1.0 if i % 2 else -1.0), 2.4, 2.0 + i * 0.4)
		tete.add_child(o)
	_faisceau = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.5
	c.bottom_radius = 0.5
	c.height = 1.0
	c.radial_segments = 16
	c.rings = 1
	_faisceau.mesh = c
	_faisceau.material_override = Vfx.mat_lumiere(Color(0.85, 0.75, 1.0), 1.0)
	var c2 := MeshInstance3D.new()
	c2.mesh = c
	c2.scale = Vector3(2.2, 1.0, 2.2)
	c2.material_override = Vfx.mat_lumiere(fiche.couleur, 0.35)
	_faisceau.add_child(c2)
	_faisceau.top_level = true
	_faisceau.visible = false
	add_child(_faisceau)


# ---------------------------------------------------------------- le corps, comme une route

func _bout_du_museau() -> Vector3:
	var pts: Array[Vector3] = []
	var z := -INF
	for n in [tete] + tete.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi == null or mi == _mach or _mach.is_ancestor_of(mi) or mi.mesh == null:
			continue
		var t := Transform3D.IDENTITY
		var p: Node = mi
		while p != tete:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		for s in mi.mesh.get_surface_count():
			for v: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				var q := t * v
				if absf(q.x) < 0.45:                 # ni les cornes, ni les moustaches
					pts.append(q)
					z = maxf(z, q.z)
	var tot := Vector3.ZERO
	var k := 0
	for q in pts:
		if q.z > z - 0.1:
			tot += q
			k += 1
	return tot / maxi(k, 1)


func _rayon_en(u: float) -> float:
	var i := clampi(int(u), 0, N - 2)
	return lerpf(_r[i], _r[i + 1], clampf(u - i, 0.0, 1.0))


## Le même lissage que dans le shader
func _centre(l: PackedVector3Array, u: float) -> Vector3:
	u = clampf(u, 0.0, N - 1.001)
	var i := int(u)
	return l[i].cubic_interpolate(l[mini(i + 1, N - 1)], l[maxi(i - 1, 0)], l[mini(i + 2, N - 1)], u - i)


## Repère du corps à l'anneau u : x sur le côté, y vers le dos, z vers la tête
func _repere(l: PackedVector3Array, u: float) -> Transform3D:
	var z := (_centre(l, u - 0.08) - _centre(l, u + 0.08)).normalized()
	var x := Vector3.UP.cross(z).normalized()
	return Transform3D(Basis(x, z.cross(x), z), _centre(l, u))


## Un point du dos : u anneau, a angle en travers (0 : tout en haut)
func dos(u: float, a := 0.0, au_dessus := 0.0) -> Vector3:
	return _repere(_ligne(u), u) * (Vector3(sin(a), cos(a), 0) * (_rayon_en(u) + au_dessus))


## La ligne où se trouve l'anneau u (il y en a deux quand il passe dans une faille)
func _ligne(u: float) -> PackedVector3Array:
	return _c if u < _coupe else _q


## [anneau, distance à l'axe] du corps au plus près de p ; « autour » : seulement près de cet anneau
func _pres(p: Vector3, autour := -1.0) -> Array:
	var best := INF
	var bu := 0.0
	for i in N - 1:
		if autour >= 0.0 and absf(i + 0.5 - autour) > 2.0:
			continue
		var l := _ligne(i + 0.5)
		var a := l[i]
		var ab := l[i + 1] - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d := (a + ab * t).distance_squared_to(p)
		if d < best:
			best = d
			bu = i + t
	return [bu, sqrt(best)]


## Hauteur du dos à la verticale de (x, z), ou -INF
func hauteur_dos(x: float, z: float, y: float) -> float:
	var p: Array = _pres(Vector3(x, y - GROS, z))
	var c := _centre(_ligne(p[0]), p[0])
	var r := _rayon_en(p[0])
	var t := _repere(_ligne(p[0]), p[0])
	var lat := Vector2(x - c.x, z - c.z).dot(Vector2(t.basis.x.x, t.basis.x.z).normalized())
	if absf(lat) >= r or Vector2(x - c.x, z - c.z).length() > r + 6.0:
		return -INF
	# le dessus d'un cylindre penché : en pente, la peau est plus haut que le rayon au-dessus de l'axe
	var f := t.basis.z.normalized()
	var d := Vector2(x - c.x, z - c.z)
	var a := d.x * f.x + d.y * f.z
	var n := 1.0 - f.y * f.y
	var k := a * a * f.y * f.y + n * (r * r + a * a - d.length_squared())
	if n < 0.25 or k < 0.0:
		return c.y + sqrt(r * r - lat * lat)
	return c.y + (a * f.y + sqrt(k)) / n


func milieu() -> Vector3:
	if is_instance_valid(museau):
		return museau.milieu()
	for e in ecailles:
		if is_instance_valid(e) and e.vive() and joueur and e.global_position.distance_to(joueur.global_position) < 70.0:
			return e.global_position
	return point_proche(joueur.global_position) if joueur else tete.global_position


func point_proche(p: Vector3) -> Vector3:
	var q: Array = _pres(p)
	var c := _centre(_ligne(q[0]), q[0])
	return c + (p - c).limit_length(_rayon_en(q[0]))


## Là où le grappin s'accroche : le haut du dos, au plus près
func prise(p: Vector3) -> Vector3:
	var q: Array = _pres(p)
	return dos(q[0], 0.0, 1.0)


func _rayon() -> float:
	return GROS


func _fragilite() -> float:
	return 0.02 if bouclier else 1.0


func subir(degats: float, impulsion: Vector3, point := Vector3.INF) -> void:
	if etat == "combat" and degats > 0.0:
		if bouclier:
			if _dit_t <= 0.0:
				_dit_t = 9.0
				_message("Son bouclier tient ! Il faut briser les deux verrous, sur son dos")
			if point != Vector3.INF and _flash < 0.2:
				Vfx.onde(get_parent(), point_proche(point), Color(1.0, 0.6, 0.25) if espece == "ryu" else Color(0.6, 0.5, 1.0), 7.0, 0.35)
		elif point != Vector3.INF and point.distance_to(tete.global_position) < GROS * 1.7:
			degats *= 1.7                      # en pleine tête
	var avant := pv
	super(degats, impulsion, point)
	if not bouclier and not mort and etat == "combat" and _duel_pv - pv > pv_max * PART_DUEL:
		pv = minf(avant, maxf(pv, _duel_pv - pv_max * PART_DUEL))
		nu_t = minf(nu_t, 0.0)               # il en a assez pris : le bouclier revient


## Une parade nette ne fait pas chanceler un dragon : elle lui coûte un peu de vie, et il rugit
func etre_pare() -> void:
	_perdre(pv_max * 0.004)
	_flash = 1.0
	_cri_boss(1.3)


func _clignoter() -> void:
	_flash = 1.0


## Un verrou brisé : le héros respire ; au second, le bouclier éclate et le dragon l'envoie sur l'île
func briser(e: EcailleGeant) -> void:
	cassees += 1
	_collees = _collees.filter(func(z: Array) -> bool: return is_instance_valid(z[0]))
	var p := e.global_position
	Vfx.boule(get_parent(), p, fiche.couleur, 7.0, 0.5)
	Vfx.gerbe(get_parent(), p, "etincelles", 90, 3.0, fiche.couleur)
	Vfx.onde(get_parent(), p, fiche.couleur, 22.0, 0.6)
	Bruits.jouer(self, "craque", p, 0.5, 9.0)
	_cri_boss(1.3)
	joueur.get_tree().call_group("joueur", "secouer", 0.8)
	if porte_h and "combat" in joueur:
		joueur.combat.pv = minf(joueur.combat.pv + joueur.combat.pv_max * 0.16, joueur.combat.pv_max)
		_brule = 0.0
	_perdre(pv_max * 0.015)
	if mort:
		return
	if ecailles.any(func(x) -> bool: return is_instance_valid(x) and x.vive()):
		_message("Un verrou de moins ! L'autre est un peu plus loin sur son dos")
	else:
		_eclater()


## Plus de bouclier
func _eclater() -> void:
	bouclier = false
	nu_t = NU
	_duel_pv = pv
	_duel_n = 0
	_duel_t = 1.6
	_message("Son bouclier éclate !")
	for k in 9:
		Vfx.onde(get_parent(), dos(k * 1.4), Color(1.0, 0.75, 0.4) if espece == "ryu" else Color(0.7, 0.6, 1.0), 60.0, 0.8)
	Bruits.jouer(self, "boum", joueur.global_position, 0.6, 10.0)
	_vider_menaces()
	if porte_h:
		_projeter_heros()
	_nouvelle("duel")


func _vider_menaces() -> void:
	for n in get_tree().get_nodes_in_group("menace"):
		(n as Node).queue_free()
	_collees.clear()


## Un coup de reins : le héros traverse le ciel et retombe sur l'île
func _projeter_heros() -> void:
	var h := joueur as Heros
	if h == null:
		return
	h.arreter_tout()
	h.fige = true
	porte_h = false
	var de := h.global_position
	var vers := ile + (de - ile).slide(Vector3.UP).normalized() * bord * 0.35 + Vector3.UP * 0.4
	vers.y = Danger.sol(vers.x, vers.z) + 0.4 if Danger.sol(vers.x, vers.z) > ile.y - 20.0 else ile.y + 0.4
	_volee = [de, vers, 0.0, clampf(de.distance_to(vers) / 150.0, 1.1, 2.3)]
	h.combat._invuln = float(_volee[3]) + 1.2
	h.pitch_cam = -0.25
	Bruits.jouer(self, "dash", de, 0.5, 8.0)


func en_l_air() -> bool:
	return not _volee.is_empty()


func _porter_volee(dt: float) -> void:
	var h := joueur as Heros
	_volee[2] += dt
	var u := clampf(float(_volee[2]) / float(_volee[3]), 0.0, 1.0)
	var a: Vector3 = _volee[0]
	var b: Vector3 = _volee[1]
	var p := a.lerp(b, u) + Vector3.UP * sin(u * PI) * (18.0 + a.distance_to(b) * 0.16)
	var d := p - h.global_position
	h.global_position = p
	h.pivot_cam.global_position += d
	var w := _tete_p - p                    # la caméra garde le dragon dans l'image
	h.yaw_cam = lerp_angle(h.yaw_cam, atan2(-w.x, -w.z), 1.0 - exp(-dt * 3.0))
	h._cap = atan2(d.x, d.z)
	if u >= 1.0:
		_volee = []
		h.fige = false
		h.velocity = Vector3.ZERO
		h.pitch_cam = 0.12
		_choc_sol(b, 7.0)
		Vfx.gerbe(get_parent(), b, "poussiere", 60, 3.0)
		h.secouer(0.9)
		_message("Tire-lui dessus !")


## Des dégâts qui ne passent pas par la peau
func _perdre(d: float) -> void:
	if mort:
		return
	pv -= d
	touche.emit(self, d)
	get_tree().call_group("joueur", "credit_degats", d)
	if pv <= 0.0:
		succomber()
	elif not fureur and pv < pv_max * 0.5:
		fureur = true
		enrage.emit(self)
		_cri_boss(1.25)


func enrager() -> void:
	fureur = true
	enrage.emit(self)
	_cri_boss(1.25)


func succomber() -> void:
	if not _volee.is_empty():                # il meurt pendant qu'on vole : on se pose quand même
		(joueur as Heros).global_position = _volee[1]
		(joueur as Heros).fige = false
		_volee = []
	super()
	_degager_museau()
	_fermer_failles()
	_lacher_feu()
	for e in ecailles:
		if is_instance_valid(e):
			e.eteindre()


## Les deux verrous qui tiennent le bouclier
func _semer() -> void:
	for e in ecailles:
		if is_instance_valid(e):
			e.queue_free()
	ecailles.clear()
	for i in 2:
		var e := EcailleGeant.new()
		e.boss = self
		add_child(e)
		e.placer([9.5, 11.3][i], [0.14, -0.14][i])
		ecailles.append(e)


func _refermer() -> void:
	bouclier = true
	nu_t = 0.0
	_fatigue = 0.0
	_sauts = 0
	_suite = 0
	_message("Son bouclier se referme")
	Bruits.jouer(self, "charge", joueur.global_position, 0.6, 8.0)
	_nouvelle("ronde")


# ---------------------------------------------------------------- la chaîne

## Le chemin de départ : tout le corps, d'un trait, derrière la tête
func poser_le_long(p: Vector3, dir: Vector3) -> void:
	_piste.clear()
	for i in int(N * ECART / PAS) + 12:
		_piste.append(_au_dessus(p - dir * i * PAS))
	_tete_p = _piste[0]
	_cap = dir
	_enfiler()
	_c0 = _c.duplicate()
	_afficher(1.0)


func poser_sur(points: PackedVector3Array) -> void:
	_piste = points
	_tete_p = points[0]
	_cap = (points[0] - points[1]).normalized()
	_enfiler()
	_c0 = _c.duplicate()
	_afficher(1.0)


## La tête va vers « but », sans tourner plus vite que « virage » (radians par seconde) ni piquer trop fort
func _vers(dt: float, but: Vector3, vitesse: float, virage: float, pente := 0.42) -> void:
	_allure = move_toward(_allure, vitesse, dt * 110.0)
	if not _passage.is_empty():                 # il file droit dans la faille
		_avancer(_tete_p + _cap * maxf(_allure, 90.0) * dt)
		if (_tete_p - (_passage.a as Vector3)).dot(_passage.da) >= 0.0:
			_traverser()
		return
	var d := but - _tete_p
	# son corps suivra ce chemin : il contourne l'île, sauf quand il vient exprès
	if not (action in ["pose", "dessous", "bout"] or (action == "croc" and _at > 1.4) or (action == "approche" and _marques.has("ligne"))) and etat != "scene":
		var o := _tete_p - ile
		var plat := Vector2(o.x, o.z).length()
		var large := bord + GROS + 62.0
		if plat < large and (o.y > -20.0 or relief) and o.y < GROS * 2.0 + 34.0:
			var dehors := o.slide(Vector3.UP).normalized()
			d = d.normalized() + dehors * ((large - plat) / 22.0) + Vector3.UP * (0.6 if o.y > 40.0 else 0.0)
			d *= 100.0
	if relief and _libre():                    # un bâtiment devant : il prend de la hauteur avant d'y être
		var l := 130.0 if porte_h else 55.0      # le héros sur le dos : de plus loin, et en pente douce
		var devant := _tete_p + _cap * l
		var manque := relief.plancher(devant.x, devant.z, action == "croc") - _tete_p.y - d.normalized().y * l
		if manque > 0.0:
			d = d.normalized() * l + Vector3.UP * manque
			pente = maxf(pente, 0.55 if porte_h else 1.2)
	if d.length() > 1.0:
		d = d.normalized()
		d.y = clampf(d.y, -pente, pente)
		d = d.normalized()
		var a := _cap.angle_to(d)
		if a > 0.0005:
			var axe := _cap.cross(d)
			_cap = _cap.rotated(axe.normalized() if axe.length() > 0.001 else Vector3.UP, minf(virage * dt, a)).normalized()
	_avancer(_tete_p + _cap * _allure * dt)


## Suit-il la règle des bâtiments ? Le long du toit, son chemin est tracé d'avance, au mètre près
func _libre() -> bool:
	return relief != null and _passage.is_empty() and not (action in ["pose", "bout"] or (action == "approche" and _marques.has("ligne")))


func _au_dessus(p: Vector3, marge := 0.0) -> Vector3:
	return p if relief == null else Vector3(p.x, maxf(p.y, relief.plancher(p.x, p.z) + marge), p.z)


func _avancer(p: Vector3) -> void:
	# rangé le long du toit, seule la tête, loin devant, doit encore se méfier de ce qui vient
	var devant := relief != null and action in ["approche", "pose"] and _marques.has("ligne") and (p - ile).dot(_quai()[1]) > 220.0
	if _libre() or devant:
		var y := relief.plancher(p.x, p.z, devant or porte_h or action == "croc")
		if p.y < y:                            # jamais dans un mur : tout le corps passera par là
			var pas := _tete_p.distance_to(p)
			var h := (p - _tete_p).slide(Vector3.UP)
			if h.length() < pas * 0.3:             # il monte déjà tout droit : qu'il avance aussi
				h = _cap.slide(Vector3.UP).normalized() * pas * 0.3
			p = _tete_p + h + Vector3.UP * maxf(p.y - _tete_p.y, minf(y - _tete_p.y, h.length() * (0.6 if porte_h else 1.6)))
			var d := p - _tete_p
			if d.length() > 0.01:
				_cap = _cap.slerp(d.normalized(), 0.3).normalized()
	if etat == "combat" and _passage.is_empty() and not (action in ["pose", "dessous", "bout", "plonge"] or (action == "approche" and _marques.has("ligne"))):
		# l'arène non plus, il ne la traverse pas : il en fait le tour
		var o := p - ile
		var plat := o.slide(Vector3.UP)
		var mini_ := bord + GROS + 25.0
		if plat.length() < mini_ and o.y < GROS * 2.0 + 10.0 and (relief != null or o.y > -30.0):
			p += plat.normalized() * minf(mini_ - plat.length(), _tete_p.distance_to(p) * 1.5)
	_tete_p = p
	while _piste[0].distance_to(p) >= PAS:
		_piste.insert(0, _piste[0].move_toward(p, PAS))
		if _js >= 0:
			_js += 1
	var maxi_ := int(N * ECART / PAS) + 12
	if _piste.size() > maxi_:
		_piste.resize(maxi_)


## Tetsuryū déchire le ciel devant lui, et sort ailleurs : en b, dans le sens db
func _sauter(b: Vector3, db: Vector3) -> bool:
	if _js >= 0 or not _passage.is_empty() or porte_h:
		return false
	db = db.normalized()
	var a := _tete_p + _cap * maxf(_allure * 0.5, 75.0)
	if relief:                                 # il y file tout droit : rien ne doit être sur le chemin
		for k in 4:
			var q := _tete_p.lerp(a, (k + 1) / 4.0)
			if q.y < relief.plancher(q.x, q.z, true):
				return false
	_passage = {"a": a, "da": _cap, "b": b, "db": db}
	for x in [[_passage.a, _cap], [b, db]]:
		_portes.append(FailleGeante.ouvrir(get_parent(), (x[0] as Vector3) - Vector3.UP * GROS * 0.7, x[1], 62.0))
	Bruits.jouer(self, "charge", joueur.global_position, 0.45, 8.0)
	_sauts += 1
	return true


func _traverser() -> void:
	_q0 = _c.duplicate()
	_piste.insert(0, _passage.b)
	_js = 1
	_tete_p = _passage.b
	_cap = _passage.db
	_net = true
	Bruits.jouer(self, "tonnerre", _tete_p, 0.7, 10.0)
	_trembler(0.5, joueur.global_position)
	tete.global_position = _tete_p
	_faille = _passage
	_passage = {}

var _faille := {}


func _fermer_failles() -> void:
	for f in _portes:
		if is_instance_valid(f):
			(f as FailleGeante).fermer()
	_portes.clear()
	_passage = {}
	_js = -1
	_coupe = 1000.0


func _enfiler() -> void:
	var d0 := _tete_p.distance_to(_piste[0])
	if _js >= 0:
		_coupe = ((_js - 0.5) * PAS + d0) / ECART
		if _coupe > N - 1.0:
			_fermer_failles()
	for i in N:
		var s := maxf(i * ECART - d0, 0.0) / PAS
		_c[i] = _anneau(i, s, false)
		if _js >= 0:
			_q[i] = _anneau(i, s, true)
	if _net:                                 # il vient de sortir : pas de glissade d'un bout à l'autre du ciel
		_net = false
		_c0 = _c.duplicate()
	for i in _corps.size():
		var l := _ligne(i * 0.5 + 0.25)
		var a := _centre(l, i * 0.5)
		var b := _centre(l, i * 0.5 + 0.5)
		var y := (a - b).normalized()
		var x := Vector3.UP.cross(y).normalized()
		_corps[i].global_transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)
	global_position = _tete_p
	for e in ecailles:
		if is_instance_valid(e):
			e.suivre()


## Où est l'anneau i, à s pas de la tête ; suite : du côté de la faille où il entre encore. De part et d'autre, la ligne se prolonge tout droit.
func _anneau(i: int, s: float, suite: bool) -> Vector3:
	var p: Vector3
	var av: Vector3
	var k := mini(int(s), _piste.size() - 2)
	if _js >= 0 and not suite and k >= _js - 1:
		av = _faille.db
		p = (_faille.b as Vector3) - av * (s - (_js - 1)) * PAS
	elif _js >= 0 and suite and k < _js:
		av = _faille.da
		p = (_faille.a as Vector3) + av * (_js - s) * PAS
	else:
		p = _piste[k].lerp(_piste[k + 1], s - k)
		av = _piste[k] - _piste[k + 1]
	if i == 0 and not suite:
		p = _tete_p
	elif _onde > 0.01:
		var x := Vector3.UP.cross(av).normalized()
		p += (x * sin(i * 0.62 - _t * 0.9) * 15.0 + Vector3.UP * cos(i * 0.5 - _t * 0.7) * 7.0) * _onde * smoothstep(0.0, 5.0, float(i))
	return p - Vector3.UP * _r[i]


const DOS := 1 << 12                     # son dos seul : en vol, on marche dessus sans buter sur les verrous

## Quand il se tord, son dos remonte un peu sous les pieds : sans cela on s'y enfonce, et l'on ne peut plus avancer
func _sur_la_peau(p: Vector3, h: Heros) -> Vector3:
	if not h.is_on_floor() and h.velocity.y > 2.5:
		return p
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 3.5, p + Vector3.DOWN * 1.2, DOS)
	var x := get_world_3d().direct_space_state.intersect_ray(q)
	if x.is_empty() or (x.normal as Vector3).y < 0.35:
		return p
	var r_cap := 0.45
	var y: float = (x.position as Vector3).y + r_cap * (1.0 / (x.normal as Vector3).y - 1.0) + 0.06
	if not h.is_on_floor() and p.y > y + 0.45:
		return p
	return Vector3(p.x, maxf(p.y, y), p.z)


## Tout ce qui est sur son dos avance avec lui
func _transporter() -> void:
	var h := joueur as Heros
	if h == null:
		return
	if porte_h:
		var t := _repere(_ligne(_u), _u)
		var p := _sur_la_peau(t * _local, h)
		var b0 := _repere(_c0, _u).basis
		var lacet := wrapf(atan2(t.basis.z.x, t.basis.z.z) - atan2(b0.z.x, b0.z.z), -PI, PI) if _u < _coupe else 0.0
		var d := p - h.global_position
		if d.length() < 60.0:
			h.combat.magie.emporter(_mouvement)
			h.global_position = p
			h.pivot_cam.global_position += d
			h.yaw_cam += lacet
			h._cap += lacet
			h.velocity = h.velocity.rotated(Vector3.UP, lacet)
			for n in get_tree().get_nodes_in_group("menace"):       # les projectiles tirés près de lui l'accompagnent
				if n is Danger.Tir and (n as Node3D).global_position.distance_to(p) < 70.0:
					(n as Node3D).global_position += d
	for z in _collees:
		if is_instance_valid(z[0]):
			var q := _repere(_c, z[1]) * (z[2] as Vector3)
			var n3 := z[0] as Danger.Zone
			n3.global_position = q
			Alerte.placer(n3.get_child(0) as MeshInstance3D, n3._m, q, n3.rayon)
	_collees = _collees.filter(func(z: Array) -> bool: return is_instance_valid(z[0]))


## De combien vient de bouger ce qui se trouve près de q : les sorts et les tirs du héros vivent dans le même vent que lui et
## avancent avec l'anneau le plus proche, au lieu de rester en l'air là où ils ont été lancés
func _mouvement(q: Vector3) -> Transform3D:
	var u: float = _pres(q, _u if q.distance_to(joueur.global_position) < 30.0 else -1.0)[0]
	var a := _repere(_c0 if u < _coupe else _q0, u)
	var b := _repere(_ligne(u), u)
	return b * a.affine_inverse() if a.origin.distance_to(b.origin) < 60.0 else Transform3D.IDENTITY


## Le verrou que l'on veut toucher : le plus près du viseur. Viser son dos juste à côté compte aussi
func verrou_vise(depart: Vector3, point: Vector3) -> Cible:
	if not bouclier or etat != "combat":
		return null
	var meilleur: Cible = null
	var note := 0.5
	var d := (point - depart).normalized()
	for e in ecailles:
		if is_instance_valid(e) and e.vive():
			var v := e.milieu() - depart
			var n := v.normalized().angle_to(d) - (0.6 if e.milieu().distance_to(point) < 9.0 else 0.0)
			if v.length() < 95.0 and n < note:
				note = n
				meilleur = e
	return meilleur


## On ne bute sur lui que lorsqu'on peut lui monter dessus : quand il se range, ou quand le grappin nous y mène. Le reste du temps
## il ne nous bouscule pas en passant : seules ses attaques, toutes annoncées, font mal.
func _offert() -> bool:
	var h := joueur as Heros
	if porte_h or h == null or etat == "dort":
		return true
	if espece == "ryu" and (action == "vol" or h.grappin and h.grappin.etat in ["tire", "vol"]):
		return true
	return action == "pose" or action == "approche" and _marques.has("ligne")


## Son corps arrête-t-il le héros ? (Les tirs, eux, le touchent toujours)
func _solide(oui: bool) -> void:
	var c := (1 if oui else 0) | COUCHE | DOS
	if _corps.is_empty() or _corps[0].collision_layer == c:
		return
	for b in _corps:
		b.collision_layer = c


## Le héros est-il debout sur lui, et pas sur l'arène à côté de lui ?
func _pieds_dessus(h: Heros) -> bool:
	for k in h.get_slide_collision_count():
		var x := h.get_slide_collision(k)
		if x.get_normal().y > 0.5 and x.get_collider() in _corps:
			return true
	return false


## En vol sur son dos, plus rien d'autre ne l'arrête (il frôle les gratte-ciel). Sur l'arène, le sol reste le sol
func _aerien() -> void:
	if joueur is Heros:
		(joueur as Heros).collision_mask = DOS if porte_h and action == "vol" and is_inside_tree() else 1


func _exit_tree() -> void:
	porte_h = false                          # il s'en va avec le héros sur le dos : la ville l'arrête de nouveau


## Est-il sur le dos ? À quel endroit ? (après son propre mouvement)
func _sentir(dt: float) -> void:
	var h := joueur as Heros
	if h == null or etat == "dort" or h.fige or not _volee.is_empty():
		return
	# déjà dessus : on y reste, même si sa queue ressort d'une faille juste à côté
	var q: Array = _pres(h.global_position, _u if porte_h else -1.0)
	var haut_ := float(q[1]) - _rayon_en(q[0])
	var t := _repere(_ligne(q[0]), q[0])
	var dessus := (h.global_position - t.origin).normalized().dot(Vector3.UP) > 0.45
	var touche_ := haut_ < 1.0 and dessus and h.is_on_floor() and (porte_h or _pieds_dessus(h))
	var avant := porte_h
	if touche_ and not porte_h and espece != "ryu" and action != "pose":      # tant qu'il a des forces, il ne se laisse pas monter dessus
		var d := (ile - h.global_position).slide(Vector3.UP)
		h.velocity = d.normalized() * minf(d.length() * 0.9, 34.0) + Vector3.UP * 15.0
		Vfx.onde(get_parent(), h.global_position, fiche.couleur, 6.0, 0.3)
		return
	if touche_ and (porte_h or action in ["ronde", "vol", "approche", "pose"]):      # en pleine attaque, il nous bouscule sans nous emporter
		porte_h = true
	elif porte_h and (haut_ > 26.0 or not dessus or (h.is_on_floor() and haut_ > (1.6 if action != "vol" else 6.0) and not _pieds_dessus(h)) or etat == "agonie"):
		porte_h = false
	_aerien()
	if porte_h:
		_u = q[0]
		_local = t.affine_inverse() * h.global_position
	if porte_h != avant and etat == "combat":
		_brule = 0.0
	# sa peau brûle et boit la vie : de plus en plus vite tant qu'on ne casse rien
	var ou := h.global_position
	_peau.set_shader_parameter("heros", ou)
	_peau.set_shader_parameter("douleur", 1.0 if touche_ and etat == "combat" else 0.0)
	if not touche_ or etat != "combat" or action == "eveil":
		_brule = maxf(_brule - dt * 0.5, 0.0)
		return
	_brule += dt
	_drain_t += dt
	if _drain_t < 0.25:
		return
	_drain_t = 0.0
	var co: Combat = h.combat
	if co.invincible or co._invuln > 1.0:
		return
	var v := co.pv_max * DRAIN * 0.25 * (1.0 + minf(_brule / 14.0, 1.4))
	co.pv = maxf(co.pv - v, 0.0)
	co._sans_coup = minf(co._sans_coup, 0.3)      # pas un vrai coup : « secoue » n'éjecte que s'il a touché
	pv = minf(pv + v * 1.5, pv_max)
	Vfx.gerbe(get_parent(), ou + Vector3.UP * 0.2, "magie", 5, 0.8, fiche.couleur)
	if co.pv <= 0.0:
		h.subir(co.pv_max, Vector3.ZERO, true)


## Une zone d'attaque peinte sur son dos, qui voyage avec lui
func _sur_le_dos(u: float, a: float, r: float, delai: float, k: float, fin := Callable(), haut := 1.5) -> void:
	var p := dos(u, a)
	var z := Danger.zone(get_parent(), p, r, delai / (1.12 if fureur else 1.0), _degats * k, joueur, fin, haut)
	z.global_position = p
	_collees.append([z, u, _repere(_c, u).affine_inverse() * p])


# ---------------------------------------------------------------- à l'image

func _process(_dt: float) -> void:
	if _c.is_empty():
		return
	_afficher(Engine.get_physics_interpolation_fraction())


func _afficher(f: float) -> void:
	var l1 := PackedVector3Array()
	var l2 := PackedVector3Array()
	var v := PackedVector4Array()
	var v2 := PackedVector4Array()
	for i in N:
		var p := _c0[i].lerp(_c[i], f)
		l1.append(p)
		v.append(Vector4(p.x, p.y, p.z, _r[i]))
		if _js >= 0:
			p = _q0[i].lerp(_q[i], f)
			v2.append(Vector4(p.x, p.y, p.z, _r[i]))
		l2.append(p)
	for m in [_peau] + _epines:
		(m as ShaderMaterial).set_shader_parameter("anneaux_", v)
		(m as ShaderMaterial).set_shader_parameter("coupe", _coupe)
		if _js >= 0:
			(m as ShaderMaterial).set_shader_parameter("suite_", v2)
	_armure = lerpf(_armure, (1.0 if bouclier else 0.0) if etat != "agonie" else 0.0, 0.08)
	_peau.set_shader_parameter("armure", _armure * (0.35 if action in ["pose", "bout"] and espece != "ryu" else 1.0) + _flash * 0.8 * float(bouclier))
	_peau.set_shader_parameter("nu", 1.0 - _armure)
	_rage = lerpf(_rage, 1.0 if fureur else 0.0, 0.02)
	_flash = maxf(_flash - 0.08, 0.0)
	_peau.set_shader_parameter("rage", _rage + _flash * 0.6 * float(not bouclier))
	for m in _epines:
		m.set_shader_parameter("lueur", 0.4 + _rage + _flash)
	# la tête, la mâchoire
	var t := _repere(l1, 0.0)
	var av := t.basis.z
	if _regard != Vector3.INF:
		av = (_regard - t.origin).normalized()
	if _ancre != Vector3.INF:
		av = _axe
	var x := Vector3.UP.cross(av).normalized()
	var vise := Basis(x, av.cross(x), av) * Basis.from_euler(Vector3(sin(_t * 0.9) * 0.05, sin(_t * 0.7) * 0.05, 0))
	var s := tete.scale.x
	tete.global_transform = Transform3D(Basis(tete.global_basis.get_rotation_quaternion().slerp(vise.get_rotation_quaternion(), 0.06 if _ancre == Vector3.INF else 0.16)).scaled(Vector3.ONE * s), t.origin + t.basis.z * GROS * 0.4)
	if _tenue > 0.0 and _ancre != Vector3.INF:      # le bout du museau reste exactement où il s'est planté
		tete.global_position += (_ancre - tete.global_transform * _museau_l) * _tenue
	_mach.transform = _m0 * Transform3D(Basis(Vector3.RIGHT, 0.08 + _gueule * 0.6), Vector3.ZERO)
	for p in _pattes:
		var r := _repere(l1 if p[1] < _coupe else l2, p[1])
		var k := _rayon_en(p[1])
		var bat := sin(_t * 1.1 + p[2]) * 0.3
		(p[0] as Node3D).global_transform = Transform3D((r.basis * Basis(Vector3.RIGHT, bat) * Basis(Vector3.BACK, p[3] * -0.25)).scaled(Vector3.ONE * float(p[4])), r * Vector3(p[3] * 0.75 * k, -0.35 * k, 0))
	if _perle:
		_perle.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * GROS * (0.9 + sin(_t * 3.0) * 0.05)), (_pattes[0][0] as Node3D).global_transform * Vector3(-0.95, -1.75, 0.6))
	for a in _ailes:
		var r2 := _repere(l1 if 3.4 < _coupe else l2, 3.4)
		var c: float = a[1]
		var bat2 := sin(_t * 1.3) * 0.3 + 0.25
		(a[0] as Node3D).global_transform = Transform3D((r2.basis * Basis(Vector3.BACK, c * bat2)).scaled(Vector3.ONE * GROS * 1.15), r2 * Vector3(c * 0.8 * GROS, 0.1 * GROS, 0))
	var q := _repere(l1 if N - 1.2 < _coupe else l2, N - 1.2)
	_queue.global_transform = Transform3D(q.basis.scaled(Vector3.ONE * _r[N - 1] * 1.5), q.origin)


# ---------------------------------------------------------------- vie

func _physics_process(dt: float) -> void:
	if _piste.is_empty():
		return
	_t += dt
	_t_chiffre -= dt
	if joueur == null:
		return
	if _gel > 0.0:
		_gel -= dt
		dt *= 0.6
	_dit_t -= dt
	_sentir(dt)
	for i in N:
		_c0[i] = _c[i]
		_q0[i] = _q[i]
	# tant qu'il frôle le toit, il n'ondule pas : sa queue mordrait sur la tour
	_onde = move_toward(_onde, _onde_but if relief == null or _degage() else minf(_onde_but, 0.15), dt * 0.35)
	_solide(_offert())
	match etat:
		"dort":
			_sommeil(dt)
		"combat":
			_at += dt * (1.3 if fureur else 1.15)
			_agir(dt)
		"agonie":
			_agonie(dt)
	_enfiler()
	_transporter()
	if not _volee.is_empty():
		_porter_volee(dt)


func _sommeil(_dt: float) -> void:
	if porte.is_valid() and joueur.global_position.distance_to(maison) < VUE and not aveugle:
		porte.call()


func _reveil() -> void:
	super()
	_nouvelle("ronde")


func _dormir() -> void:
	pass


func _nouvelle(a: String) -> void:
	_lacher_feu()
	if action == "plonge" or is_instance_valid(museau):
		action = a
		_degager_museau()
	_ancre = Vector3.INF
	_tenue = 0.0
	action = a
	_at = 0.0
	_marques.clear()
	_regard = Vector3.INF
	_gueule = 0.0
	_onde_but = 0.0 if a in ["approche", "pose", "bout"] else (0.45 if porte_h or a == "duel" else 1.0)


## Le point du bord où il se range, et la direction de son passage
func _quai() -> Array:
	var d := cote.normalized()
	# Tetsuryū reste hors de portée d'un saut : il faut le grappin
	return [ile + d * (bord + (7.0 if espece == "ryu" else 36.0)) + Vector3.UP * (haut_piste if espece == "ryu" else 24.0), Vector3.UP.cross(d).normalized()]


func _message(t: String) -> void:
	if Arene.dedans:
		Arene.dedans.monde.ecran.message(t, fiche.couleur)


func _agir(dt: float) -> void:
	var h := joueur.global_position
	if fmod(_t, 0.25) < dt and espece == "ryu":
		var u := randf() * (14.0 if not porte_h else 5.0)
		Vfx.gerbe(get_parent(), dos(u, randf_range(-0.8, 0.8)), "fumee", 2, 9.0, Color(0.02, 0.02, 0.03))
	if bouclier:
		_fatigue += dt
	elif _volee.is_empty():
		nu_t -= dt
	_vivre_brasier(dt)
	if espece != "ryu":
		_saut_t -= dt * (1.4 if fureur else 1.0)
		if _saut_t <= 0.0 and _js < 0 and _volee.is_empty() and action in ["ronde", "duel"] and not (bouclier and _fatigue > 36.0 and _sauts >= 3):
			_saut_t = 6.5
			_faille_au_hasard()
	match action:
		"ronde", "vol":
			_tourner(dt, h)
		"approche":
			_approcher(dt)
		"pose":
			_ranger(dt)
		"duel":
			_se_debattre(dt, h)
		"bout":
			_a_bout_de_souffle(dt)
		_:
			if has_method("_a_" + action):
				call("_a_" + action, dt, h)
			else:
				_nouvelle("ronde")
	if porte_h and etat == "combat" and action in ["vol", "approche", "pose"]:
		_attaquer_le_dos(dt)


## Tout son corps est loin de l'île : il peut ressortir d'une faille le long du bord sans que sa queue y traîne encore
func _degage() -> bool:
	for p in _c:
		if (p - ile).length() < 130.0:
			return false
	return true


## Il tourne autour de l'île (le héros sur le dos ou non)
func _tourner(dt: float, _h: Vector3) -> void:
	var o := _tete_p - ile - tour
	var a := atan2(o.z, o.x) + (0.75 if relief == null else 0.5) * _sens
	var r := maxf(290.0, tour_r) if porte_h else tour_r
	var y := (40.0 if porte_h else 62.0) + sin(_t * 0.4) * (55.0 if porte_h else 45.0)
	if relief:
		y = 88.0 + sin(_t * 0.4) * 40.0        # il tourne autour des gratte-ciel, et passe au-dessus des toits
	_vers(dt, ile + tour + Vector3(cos(a) * r, y, sin(a) * r), 78.0 if porte_h else 150.0, 0.6 if porte_h else 1.0, 0.4)
	_gueule = maxf(sin(_t * 0.8), 0.0) * 0.4
	if action == "ronde":
		if porte_h:
			_nouvelle("vol")
			return
		if espece != "ryu" and _js < 0 and _at < 12.0 and (_demande or _fatigue > 36.0 and _sauts >= 3) and not _degage():
			return                           # à bout : il s'éloigne d'abord
		if _at > (1.0 if fureur else 1.7) and _passage.is_empty():
			if espece == "ryu" and (_demande or _suite >= 2):
				_suite = 0
				_demande = false
				_nouvelle("approche")
				return
			if espece != "ryu" and (_demande or _fatigue > 36.0 and _sauts >= 3) and _js < 0 and (_degage() or _at > 12.0):
				_demande = false
				_nouvelle("bout")
				return
			_suite += 1
			var l := ["souffle", "foudre", "croc", "dessous", "pics"] if espece == "ryu" else ["rayon", "failles", "failles", "croc", "salve"]
			if not _en_face(_h):
				l.erase("croc")
			_nouvelle(_ordre.pop_front() if not _ordre.is_empty() else _choisir(l))
			_derniere = action
	elif not porte_h:
		_nouvelle("ronde")
	elif _at > 24.0 and espece == "ryu":
		_nouvelle("approche")


## Est-il du même côté que le héros ? Sinon, pour le mordre, il devrait traverser l'arène
func _en_face(h: Vector3) -> bool:
	var a := (h - ile).slide(Vector3.UP)
	return a.length() < 3.0 or a.normalized().dot((_tete_p - ile).slide(Vector3.UP).normalized()) > 0.1


## Fin d'une attaque : le duel reprend, ou la ronde
func _souffler() -> void:
	if not bouclier and nu_t <= 0.0:         # le duel s'est fini pendant l'attaque
		_refermer()
		return
	_nouvelle("duel" if nu_t > 0.0 else "ronde")


## Il se met dans l'axe du bord, de loin, puis longe l'île
func _approcher(dt: float) -> void:
	var q := _quai()
	var p: Vector3 = q[0]
	var d: Vector3 = q[1]
	var s := (_tete_p - p).dot(d)                 # où en est la tête le long du quai
	var ecart := ((_tete_p - p) - d * s).length()
	if not _marques.has("ligne"):
		# d'abord revenir assez loin en amont
		_vers(dt, p - d * 520.0 + cote * 60.0 + Vector3.UP * 25.0, 185.0 if not porte_h else 85.0, 1.15 if not porte_h else 0.75, 0.4)
		if s < -330.0 and _tete_p.distance_to(p - d * 520.0) < 260.0:
			_marques["ligne"] = true
			if not porte_h:
				_semer()
				_message("Il vient longer le bord : saute sur son dos !")
				_cri_boss(0.9)
			else:
				_message("Il repasse près du bord")
		return
	var loin := s + clampf(ecart * 2.2, 60.0, 170.0) if relief == null or s < 170.0 else s + 60.0
	# en ville, une fois le toit dépassé, la tête oblique vers la rue : la falaise est au bout
	_vers(dt, p + d * loin + (cote * pow(maxf(loin - 170.0, 0.0), 2.0) / 260.0 if relief else Vector3.ZERO), clampf(180.0 - maxf(s + 40.0, 0.0) * 0.44, 28.0, 180.0) if not porte_h else clampf(80.0 - maxf(s - 100.0, 0.0) * 0.2, 28.0, 80.0), 1.6, 0.5)
	if s > -230.0 and (relief == null or s < 110.0):   # pile dans l'axe et à la bonne hauteur : c'est là-dessus qu'on va marcher
		var e := (_tete_p - p) - d * (_tete_p - p).dot(d)
		_tete_p -= e * (1.0 - exp(-dt * 3.0))
		_cap = _cap.slerp(d, 1.0 - exp(-dt * 3.0)).normalized()
	if s > 7.5 * ECART:
		_nouvelle("pose")


## Son dos est à hauteur du bord ; il avance au pas
func _ranger(dt: float) -> void:
	var q := _quai()
	var s: float = (_tete_p - (q[0] as Vector3)).dot(q[1])
	# la tête s'écarte en montant et se retourne pour regarder
	if relief:
		_vers(dt, _tete_p + (q[1] as Vector3) * 25.0 + cote * 90.0 + Vector3.UP * 20.0, 7.0, 0.35)
	else:
		_vers(dt, _tete_p + (q[1] as Vector3) * 90.0 + cote * maxf(s - 320.0, 0.0) * 0.5 + Vector3.UP * clampf(s - 330.0, 0.0, 60.0), 7.0, 0.35)
	_regard = joueur.global_position
	_gueule = 0.25 + 0.15 * sin(_t * 1.5)
	if porte_h:
		_mont_t += dt
	else:
		_mont_t = 0.0
	if espece != "ryu" and not porte_h:      # à bout : la tête pend, ça fume de partout
		_gueule = 0.5 + 0.3 * sin(_t * 6.0)
		if _passe(0.1):
			_message("Il est à bout ! GRAPPIN (%s) : accroche-toi à son dos" % Touches.nom("grappin"))
			_cri_boss(0.6)
		if fmod(_t, 0.12) < dt:
			Vfx.gerbe(get_parent(), dos(randf_range(5.0, 13.0), randf_range(-1.0, 1.0)), "fumee" if randf() < 0.7 else "etincelles", 8, 3.0, Color(0.6, 0.5, 1.0) if randf() < 0.3 else Color(0.1, 0.1, 0.12))
	if _mont_t > 2.6 or _at > (12.0 if espece == "ryu" else 18.0):
		if not porte_h:
			_fatigue = 12.0                  # occasion manquée : il ne reviendra pas tout de suite
		_mont_t = 0.0
		_nouvelle("vol" if porte_h else "ronde")
		if porte_h:
			_message("Il s'envole ! Brise les deux verrous, là où montent les lumières")
			_cri_boss(1.1)

var _mont_t := 0.0


# ---------------------------------------------------------------- attaques sur l'île

func _dans_l_ile(p: Vector3) -> Vector3:
	return Vector3(p.x, ile.y, p.z)


## Où se tient la tête pour attaquer : devant l'île, le museau au bord
func _planer(dt: float, h: Vector3, loin: float, haut_: float) -> void:
	if _passe(0.0):
		var o := (_tete_p - ile).slide(Vector3.UP).normalized()
		_dir = o if o != Vector3.ZERO else Vector3.RIGHT
		if relief:                             # face au toit, là où aucune tour ne le gêne
			for k in 13:
				var e := _dir.rotated(Vector3.UP, (k + 1) / 2 * (0.25 if k % 2 else -0.25))
				var p := ile + e * loin
				if relief.plancher(p.x, p.z) <= ile.y + haut_ + 14.0:
					_dir = e
					break
	var but := ile + _dir * loin + Vector3.UP * haut_
	var d := _tete_p.distance_to(but)
	_vers(dt, but, clampf(d * 1.1, 6.0, 190.0), 1.9, 0.9)
	_regard = h + Vector3.UP


## Un rideau de feu traverse l'île ; il reste toujours une brèche
func _a_souffle(dt: float, h: Vector3) -> void:
	_planer(dt, h, 165.0, 62.0)
	_gueule = smoothstep(1.2, 2.2, _at)
	if _passe(0.8):
		Bruits.jouer(self, "incante", _tete_p, 0.4, 9.0)
		_cri_boss(1.0)
		var t := _dir.cross(Vector3.UP)
		for k in 8:
			var x := lerpf(bord, -bord, k / 7.0)
			var trou := int(randf() * 5.0) if k % 2 == 0 else -1
			for i in 6:
				var p := ile + _dir * x + t * (i - 2.5) * 10.0
				if i == trou or i == trou + 1 or (p - ile).length() > bord + 3.0:
					continue
				_zone(p, 5.6, 1.7 + k * 0.32, 1.1, func(c: Vector3) -> void: Flammes.trainee(get_parent(), c, 3.4, Color(1.0, 0.36, 0.05)))
		_balai = ile + _dir * bord
	var fin := 1.7 + 8 * 0.32
	if _at > 1.9 and _at < fin + 0.8:
		var b := tete.global_position + tete.global_basis.z.normalized() * GROS * 2.4 - tete.global_basis.y.normalized() * GROS * 0.7
		if _feu == null:
			_feu = Flammes.Souffle.new()
			add_child(_feu)
			_feu.monter(Color(1.0, 0.36, 0.05), 9.0)
			Bruits.jouer(self, "souffle_feu", _tete_p, 0.5, 12.0)
		_balai = ile + _dir * lerpf(bord, -bord, clampf((_at - 2.4) / (8 * 0.32), 0.0, 1.0))
		_feu.viser(b, _balai)
	if _at > fin + 1.0:
		_souffler()


func _lacher_feu() -> void:
	_brasier = []
	if is_instance_valid(_feu):
		_feu.couper()
	_feu = null
	if _faisceau:
		_faisceau.visible = false


## La foudre noire tombe autour du héros
func _a_foudre(dt: float, h: Vector3) -> void:
	_tourner_vite(dt)
	if _passe(0.5):
		_cri_boss(1.1)
	for k in (8 if fureur else 6):
		if _passe(1.0 + k * 0.42):
			_eclair(h)
			for i in 3:
				_eclair(h + Vector3(randf_range(-13, 13), 0, randf_range(-13, 13)))
	if _at > (5.4 if fureur else 4.6):
		_souffler()


func _tourner_vite(dt: float) -> void:
	var o := _tete_p - ile - tour
	var a := atan2(o.z, o.x) + (0.8 if relief == null else 0.5) * _sens
	var r := tour_r - 15.0
	_vers(dt, ile + tour + Vector3(cos(a) * r, 95.0, sin(a) * r), 150.0, 1.0)
	_gueule = 0.6


func _eclair(p: Vector3, sur_dos := false) -> void:
	var f := func(q: Vector3) -> void:
		var ciel := q + Vector3(randf_range(-20, 20), 150.0, randf_range(-20, 20))
		Vfx.eclair(get_parent(), ciel, q, fiche.couleur, 0.7, 0.35)
		Vfx.eclair(get_parent(), ciel, q, Color(1, 0.9, 0.9), 0.25, 0.25)
		Vfx.flash(get_parent(), q + Vector3.UP * 2.0, fiche.couleur, 5.0, 14.0, 0.25)
		Vfx.gerbe(get_parent(), q, "etincelles", 24, 2.0, fiche.couleur)
		Bruits.jouer(self, "tonnerre", q, 1.0)
		_trembler(0.3, q)
	if sur_dos:
		var q: Array = _pres(p)
		var r := _repere(_c, q[0])
		var e := r.affine_inverse() * p
		_sur_le_dos(q[0], clampf(atan2(e.x, e.y), -0.55, 0.55), 3.2, 1.0, 1.0, f, 40.0)
	else:
		_zone(p, 3.4, 1.0, 1.0, f, 40.0)


## Il referme sa gueule sur un bout de l'île, et l'emporte
func _a_croc(dt: float, h: Vector3) -> void:
	if _passe(0.0):
		var o := (h - ile).slide(Vector3.UP)
		_dir = o.normalized() if o.length() > 3.0 else (_tete_p - ile).slide(Vector3.UP).normalized()
		_marques[0.0] = true
	var bout := ile + _dir * (bord * 0.62)
	var pres := smoothstep(1.4, 2.3, _at)
	var but := bout + _dir * lerpf(250.0, GROS * 2.9, pres) + Vector3.UP * lerpf(70.0, 26.0, pres)
	_vers(dt, but, clampf(_tete_p.distance_to(but) * 2.6, 8.0, 230.0), 3.0, 1.3)
	_regard = bout
	_gueule = 1.25 if _at < 2.65 else 0.0
	if _passe(0.9):
		_cri_boss(0.85)
		_zone(bout, bord * 0.52, 1.75, 1.5, func(q: Vector3) -> void:
			_choc_sol(q, 14.0)
			Vfx.gerbe(get_parent(), q, "poussiere", 90, 6.0)
			if Arene.dedans is ArenaReve:
				(Arene.dedans as ArenaReve).effondrer_sous(q + _dir * 8.0, 0.25, 9.0), 3.0)
	if _at > 3.8:
		_souffler()


## Il se jette sur le héros du haut du ciel, gueule la première. Manqué ou paré, son museau reste planté dans le sol : on lui tombe dessus
func _a_plonge(dt: float, h: Vector3) -> void:
	if _passe(0.0):
		_dir = (_tete_p - ile).slide(Vector3.UP).normalized()
		if relief:                             # du côté où aucune tour ne gêne sa descente
			var mieux := INF
			for k in 13:
				var e := _dir.rotated(Vector3.UP, (k + 1) / 2 * (0.25 if k % 2 else -0.25))
				var gene := k * 1.5
				for r in [85.0, 125.0, 165.0, 210.0]:
					var q: Vector3 = ile + e * float(r)
					gene += maxf(relief.plancher(q.x, q.z, true) - ile.y - (float(r) - 5.0) * 1.05, 0.0)
				if gene < mieux:
					mieux = gene
					_marques["dir"] = e
			_dir = _marques["dir"]
		_axe = (-_dir * 0.66 + Vector3.DOWN * 0.75).normalized()
	if _at < 1.5:
		_vers(dt, ile + _dir * (bord + GROS + 120.0) + Vector3.UP * 175.0, 225.0, 2.8, 1.3)
		_gueule = 0.5
	if _passe(0.9):
		# juste devant le héros, du côté d'où il vient : jamais la tête par-dessus celui qui pare sans bouger
		var o := ((h - ile).slide(Vector3.UP).limit_length(bord * 0.45) + _dir * 7.0).limit_length(bord * 0.62)
		for k in 6:                            # sous lui, il faut du sol
			_ancre = Vector3(ile.x + o.x, Danger.sol(ile.x + o.x, ile.z + o.z), ile.z + o.z)
			if _ancre.y > ile.y - 3.0:
				break
			o *= 0.7
		_ancre.y = maxf(_ancre.y, ile.y - 3.0) + 1.2
		_cri_boss(0.8)
		_message("Il fond sur toi !")
		_zone(_ancre, minf(bord * 0.5, 12.0), IMPACT - 0.9 - 0.25, 1.5, _se_planter, 3.0)
	if _at < IMPACT - 0.1 and joueur is Heros:
		_parees = (joueur as Heros).combat.parades_nettes
	if _at >= 1.5 and not _marques.has("arc"):
		_marques["arc"] = [_tete_p, _tete_p + _cap * 60.0, _fin_plonge() - _axe * 130.0, _fin_plonge()]
	if _at >= 1.5 and _at < IMPACT:
		var x := (_at - 1.5) / (IMPACT - 1.5)
		_suivre_arc(x * x * (1.7 - 0.7 * x))
		_tenue = smoothstep(0.75, 1.0, x)
		_gueule = 1.2 * (1.0 - smoothstep(0.85, 1.0, x))
	elif _at >= IMPACT and _coince >= 0.0 and is_instance_valid(museau):
		_allure = 0.0
		_tenue = 1.0
		_coince -= dt
		_gueule = 0.12 + 0.1 * sin(_t * 13.0)
		if fmod(_t, 0.5) < dt:
			Vfx.gerbe(get_parent(), _ancre, "poussiere", 3, 1.0)
			_trembler(0.12, _ancre)
		if _coince <= 0.0:
			_message("Il s'arrache !")
			_choc_sol(_ancre, 5.0)
			_degager_museau()
			var cote_ := Vector3.UP.cross(_dir) * _sens
			_marques["arc"] = [_tete_p, _tete_p + (_dir + Vector3.UP * 1.4).normalized() * 70.0, _tete_p + (_dir + cote_).normalized() * 90.0 + Vector3.UP * 90.0, _tete_p + _dir * 90.0 + cote_ * 190.0 + Vector3.UP * 70.0]
			_marques["sort"] = _at
	elif _marques.has("sort"):
		_tenue = move_toward(_tenue, 0.0, dt * 2.5)
		var x2 := clampf((_at - float(_marques["sort"])) / 1.5, 0.0, 1.0)
		_suivre_arc(x2)
		if _tenue <= 0.0:
			_ancre = Vector3.INF
		if x2 >= 1.0:
			_allure = 190.0
			_souffler()
	elif _at > IMPACT + 1.0:                   # rien ne s'est planté (combat interrompu)
		_souffler()


## Où doit être le haut de sa nuque pour que le bout du museau touche _ancre
func _fin_plonge() -> Vector3:
	var x := Vector3.UP.cross(_axe).normalized()
	var o := _ancre - Basis(x, _axe.cross(x), _axe) * (_museau_l * tete.scale.x)
	return o - _axe * GROS * 0.4 + Vector3.UP * _r[0]


func _suivre_arc(x: float) -> void:
	var a: Array = _marques["arc"]
	var p := (a[0] as Vector3).bezier_interpolate(a[1], a[2], a[3], x)
	var d := p - _tete_p
	if d.length() > 0.05:
		_cap = d.normalized()
		_avancer(p)


## Le coup est tombé
func _se_planter(p: Vector3) -> void:
	if etat != "combat" or action != "plonge":
		return
	Vfx.onde(get_parent(), p + Vector3.UP * 0.3, fiche.couleur, 16.0, 0.4)      # peu de poussière : c'est là qu'il faut y voir
	Vfx.gerbe(get_parent(), p, "poussiere", 16, 3.0)
	_trembler(0.9, p)
	Bruits.jouer(self, "boum", p, 0.5, 9.0)
	var pare := joueur is Heros and (joueur as Heros).combat.parades_nettes > _parees
	_coince = COINCE_PARE if pare else COINCE
	museau = MuseauGeant.new()
	museau.boss = self
	get_parent().add_child(museau)
	museau.poser(_ancre + Vector3.UP * 1.6 - _axe * 2.0, _axe)
	_message("Paré ! Il est sonné, le museau dans le sol : frappe !" if pare else "Son museau est coincé dans le sol : frappe-le de près !")


func _degager_museau() -> void:
	if is_instance_valid(museau):
		museau.retirer()
	museau = null
	if action != "plonge" or etat != "combat":
		_ancre = Vector3.INF
		_tenue = 0.0


## Il passe sous l'île et la heurte du dos : on saute, ou l'on pare
func _a_dessous(dt: float, _h: Vector3) -> void:
	if _passe(0.0):
		_dir = (ile - _tete_p).slide(Vector3.UP).normalized()
	_vers(dt, ile + _dir * (260.0 if (_tete_p - ile).dot(_dir) > -60.0 else -20.0) + Vector3.DOWN * 34.0, 215.0, 1.5, 0.9)
	if _passe(1.0):
		_message("Il passe dessous !")
		_zone(ile, bord + 4.0, 2.0, 0.9, func(q: Vector3) -> void:
			_choc_sol(q, 20.0)
			Bruits.jouer(self, "boum", q, 0.5, 8.0)
			if Arene.dedans is ArenaReve:
				var s := (Arene.dedans as ArenaReve).sol_
				s.agite = 6.0
				get_tree().create_timer(0.8).timeout.connect(func() -> void:
					if is_instance_valid(s):
						s.agite = 0.0))
	if _at > 4.4:
		_souffler()


## Tetsuryū : un rayon continu laboure le toit et poursuit le héros
func _a_rayon(dt: float, h: Vector3) -> void:
	_planer(dt, h, 175.0, 70.0)
	_gueule = smoothstep(0.8, 1.6, _at)
	var bouche := tete.global_position + tete.global_basis.z.normalized() * GROS * 1.7
	if _at < 2.0:
		_balai = _dans_l_ile(ile + _dir * (bord - 2.0))
		if _passe(0.7):
			Bruits.jouer(self, "charge", h, 0.35, 8.0)
			Alerte.prevenir(self, 1.3, {"muet": true})
		return
	if _passe(2.0) or _passe(3.6):
		Bruits.jouer(self, "laser", h, 0.25, 8.0)
	_balai = _balai.move_toward(_dans_l_ile(h), dt * (11.5 if fureur else 9.6))
	_regard = _balai
	var d := _balai - bouche
	var gros := (3.4 + sin(_t * 50.0) * 0.4) * clampf((_at - 2.0) * 5.0, 0.05, 1.0)
	_faisceau.visible = _at < 5.6
	_faisceau.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(gros, d.length(), gros)), bouche + d * 0.5)
	_tir_t -= dt
	if _tir_t <= 0.0 and _faisceau.visible:
		_tir_t = 0.2
		Vfx.gerbe(get_parent(), _balai + Vector3.UP * 0.4, "etincelles", 24, 2.6)
		Vfx.flash(get_parent(), _balai + Vector3.UP * 2.0, fiche.couleur, 5.0, 18.0, 0.25)
		_trembler(0.15, _balai)
		_zone(_balai, 3.0, 0.32, 0.5, func(q: Vector3) -> void: Vfx.gerbe(get_parent(), q, "feu", 10, 1.8))
	if _at > 6.0:
		_souffler()


## Tetsuryū : des missiles sortent de ses flancs
func _a_salve(dt: float, h: Vector3) -> void:
	_tourner_vite(dt)
	for k in (16 if fureur else 12):
		if _passe(0.6 + k * 0.17):
			var q: Array = _pres(h)
			var de := dos(clampf(float(q[0]) + (k % 5) - 2.0, 0.5, N - 2.0), 0.4 * (1.0 if k % 2 else -1.0), 2.0)
			var d := de - h
			de = h + d.normalized() * minf(d.length(), 60.0) + Vector3.UP * 12.0
			Danger.tir(get_parent(), de, (Vector3.UP * 0.8 - d.normalized() * 0.5 + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6))).normalized() * 15.0, _degats * 0.36, joueur, Color(1.0, 0.45, 0.15) if k % 2 else fiche.couleur, {"guide": 1.8, "vie": 6.0, "taille": 0.42, "rayon": 1.0, "force": 5.0, "fin": _eclate})
			Bruits.jouer(self, "dash", de, 0.7, 5.0)
	if _at > 4.6:
		_souffler()


func _eclate(p: Vector3) -> void:
	Vfx.boule(get_parent(), p, Color(1.0, 0.5, 0.2), 2.2, 0.3)
	Bruits.jouer(self, "impact", p, 1.1, -2.0)


# ---------------------------------------------------------------- le duel : il n'a plus de bouclier

## Il se débat : de haut en bas, de droite à gauche, sans jamais filer droit
func _se_debattre(dt: float, h: Vector3) -> void:
	_zig_t -= dt
	if _zig_t <= 0.0 or _tete_p.distance_to(_zig) < 50.0:
		_zig_n += 1
		_zig_t = 1.7
		if _zig_n % 5 == 0:
			_sens = -_sens
		var o := _tete_p - ile
		var a := atan2(o.z, o.x) + _sens * randf_range(0.45, 0.95)
		var bas := -8.0
		var r := bord + randf_range(95.0, 135.0)
		if relief:                             # du côté où la vue est dégagée : devant une tour, il fait demi-tour
			r += 15.0
			for k in 3:
				var p := ile + Vector3(cos(a) * r, 0, sin(a) * r)
				bas = relief.plancher(p.x, p.z) - ile.y + 4.0
				if bas < 112.0:
					break
				if k == 0:
					_sens = -_sens
				a = atan2(o.z, o.x) + _sens * randf_range(0.5, 0.95) * (k + 1)
		var y := bas + randf_range(118.0, 160.0) * (0.75 if relief else 1.0) if _zig_n % 2 else randf_range(bas, bas + 22.0)
		_zig = ile + Vector3(cos(a) * r, y, sin(a) * r)
	_vers(dt, _zig, 215.0 if fureur else 190.0, 2.5, 1.7)
	_gueule = 0.35 + 0.35 * sin(_t * 4.0)
	if _volee.is_empty():
		_duel_t -= dt
	if nu_t <= 0.0:
		_refermer()
		return
	if _duel_t > 0.0:
		return
	_duel_n += 1
	_duel_t = 1.75 if fureur else 2.35
	var l := ["ecaille", "ecaille", "plonge", "flammes" if _duel_n % 2 else "pics"] if espece == "ryu" else ["ecaille", "failles", "plonge", "orbes" if _duel_n % 2 else "ecaille"]
	var a2: String = _ordre.pop_front() if not _ordre.is_empty() else l[_duel_n % l.size()]
	match a2:
		"ecaille":
			for k in (3 if fureur else 2):
				_lancer_ecaille(h, k * 1.1)
		"flammes":
			_embraser(h)
		"pics":
			_pics(h)
		"orbes":
			_orbes_magiques(h)
		"failles":
			_petites_failles(h)
		"plonge", "croc":
			_nouvelle(a2)


static var _ecaille_m: ArrayMesh


## Une écaille de dragon, à sa taille à lui : sept mètres de haut
static func ecaille_mesh() -> ArrayMesh:
	if _ecaille_m:
		return _ecaille_m
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var c := [Vector2(0, -3.8), Vector2(1.9, -1.8), Vector2(2.4, 0.6), Vector2(1.7, 2.4), Vector2(0, 3.2), Vector2(-1.7, 2.4), Vector2(-2.4, 0.6), Vector2(-1.9, -1.8)]
	for k in 8:
		var a: Vector2 = c[k]
		var b: Vector2 = c[(k + 1) % 8]
		for q in [Vector3(a.x, a.y, 0), Vector3(b.x, b.y, 0), Vector3(0, 0.2, 0.85), Vector3(b.x, b.y, 0), Vector3(a.x, a.y, 0), Vector3(0, 0.2, 0.15)]:
			st.add_vertex(q)
	st.generate_normals()
	_ecaille_m = st.commit()
	return _ecaille_m


func _matiere_ecaille() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.09, 0.09, 0.14) if espece == "ryu" else Color(0.32, 0.34, 0.44)
	m.metallic = 0.1 if espece == "ryu" else 0.8
	m.roughness = 0.35
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.rim_enabled = true
	m.rim = 1.0
	m.emission_enabled = true
	m.emission = fiche.couleur
	m.emission_energy_multiplier = 0.35
	return m


const ECAILLE_VITE := 15.0               # mètres par seconde : on la voit venir, on a le temps de se préparer

## Il arrache une de ses écailles. Elle vient se poster en l'air, bien en vue, puis suit le héros sans se presser, un trait de lumière
## entre les deux. Aucune marque au sol : elle ne vise pas un endroit, elle vise quelqu'un. Un dash au dernier moment l'évite. Parée au bon moment, elle lui revient en pleine face ; sinon elle se plante dans le sol
func _lancer_ecaille(h: Vector3, retard: float) -> void:
	await get_tree().create_timer(0.02 + retard).timeout
	if not is_inside_tree() or etat != "combat" or porte_h or not _volee.is_empty():
		return
	h = joueur.global_position
	var de := dos(randf_range(0.6, 2.4), randf_range(-1.2, 1.2), 3.0)
	for k in 9:                              # s'il passe sous l'île, elle part de la partie du corps qui nous voit
		if de.y > h.y + 14.0:
			break
		de = dos(1.0 + k * 1.2, 0.0, 3.0)
	de.y = maxf(de.y, h.y + 14.0)
	var d := (de - h).slide(Vector3.UP).normalized()
	var poste := h + d.rotated(Vector3.UP, randf_range(-0.35, 0.35)) * 32.0 + Vector3.UP * randf_range(11.0, 15.0)
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = ecaille_mesh()
	mi.material_override = _matiere_ecaille()
	n.add_child(mi)
	var x := Danger.tir(get_parent(), de, Vector3.ZERO, _degats * 0.55, joueur, fiche.couleur, {"vie": 5.0, "taille": 0.7, "rayon": 2.2, "force": 7.0, "modele": n, "tourne": 4.0, "elan": [poste, 0.9, ECAILLE_VITE * (1.2 if fureur else 1.0), 1.5], "lien": true, "part": 0.012, "fin": _planter})
	x.trainee = true
	if _avis_ecaille > 0:
		_avis_ecaille -= 1
		_message("L'écaille te suit : pare-la (%s), ou esquive au dernier moment (%s)" % [Touches.nom("parade"), Touches.nom("dash")])
	Bruits.jouer(self, "lame", h, 0.4, 8.0)


## Plantée, elle barre le passage un moment (et l'on peut se cacher derrière)
func _planter(p: Vector3) -> void:
	_choc_sol(p, 4.5)
	Bruits.jouer(self, "choc", p, 0.5, 6.0)
	var sol_y := Danger.sol(p.x, p.z)
	if absf(p.y - sol_y) > 4.0:
		return
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	var cs := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = Vector3(3.6, 5.0, 0.8)
	cs.shape = f
	b.add_child(cs)
	var mi := MeshInstance3D.new()
	mi.mesh = ecaille_mesh()
	mi.material_override = _matiere_ecaille()
	b.add_child(mi)
	EcranClair.poser(mi, 3.4, joueur)
	b.add_to_group("ecailles_plantees")      # une arme de mêlée la lui renvoie (Maniement._porter)
	b.set_meta("renvoi", renvoyer_ecaille.bind(b))
	if _conseils > 0 and joueur is Heros and (joueur as Heros).combat.arme().genre in ["lame", "masse", "poings"]:
		_conseils -= 1
		_message("Frappe l'écaille plantée : elle repart vers lui !")
	get_parent().add_child(b)
	b.global_transform = Transform3D(Basis.from_euler(Vector3(randf_range(-0.3, 0.3), randf() * TAU, randf_range(-0.25, 0.25))), Vector3(p.x, sol_y + 1.6, p.z))
	if joueur.global_position.distance_to(b.global_position) < 3.2:       # jamais dans le héros
		cs.disabled = true
	var tw := b.create_tween()
	tw.tween_interval(7.0)
	tw.tween_property(b, "scale", Vector3.ONE * 0.05, 0.25)
	tw.tween_callback(b.queue_free)


## Un coup de lame, de masse ou de poing : l'écaille s'arrache du sol et repart vers lui
func renvoyer_ecaille(b: Node3D) -> void:
	if not is_instance_valid(b) or not b.is_in_group("ecailles_plantees") or etat != "combat" or not joueur is Heros:
		return
	b.remove_from_group("ecailles_plantees")
	var p := b.global_position + Vector3.UP * 2.0
	b.queue_free()
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = ecaille_mesh()
	mi.material_override = _matiere_ecaille()
	n.add_child(mi)
	var x := Danger.tir(get_parent(), p, (joueur.global_position - p).normalized() * 30.0, _degats * 0.6, joueur, fiche.couleur, {"taille": 0.7, "rayon": 2.8, "modele": n, "tourne": 5.0, "part": 0.004})
	x.trainee = true
	x.renvoyer(joueur)
	x.global_position = p
	Vfx.gerbe(get_parent(), p, "etincelles", 40, 1.6, fiche.couleur)
	Vfx.onde(get_parent(), p, fiche.couleur, 5.0, 0.3)
	Bruits.jouer(self, "metal", p, 0.7, 8.0)
	(joueur as Heros).secouer(0.4)


## Il crache en passant : une langue de feu traverse l'île, droit sur le héros
func _embraser(h: Vector3) -> void:
	var o := (h - _tete_p).slide(Vector3.UP).normalized().rotated(Vector3.UP, randf_range(-0.5, 0.5))
	_cri_boss(1.15)
	for k in 9:
		var p := h + o * (k - 4) * 6.4
		_zone(p, 4.2, 0.95 + k * 0.07, 1.1, func(c: Vector3) -> void: Flammes.trainee(get_parent(), c, 3.0, Color(1.0, 0.36, 0.05)))
	_brasier = [h - o * 26.0, h + o * 26.0, 0.0]

var _brasier := []
var _avis_ecaille := 2


func _vivre_brasier(dt: float) -> void:
	if _brasier.is_empty():
		return
	_brasier[2] += dt
	var t: float = _brasier[2]
	if t > 0.45 and _feu == null:
		_feu = Flammes.Souffle.new()
		add_child(_feu)
		_feu.monter(Color(1.0, 0.36, 0.05), 9.0)
		Bruits.jouer(self, "souffle_feu", joueur.global_position, 0.5, 10.0)
	var but := (_brasier[0] as Vector3).lerp(_brasier[1], clampf((t - 0.8) / 0.7, 0.0, 1.0))
	_regard = but
	_gueule = 1.0
	if _feu:
		_feu.viser(tete.global_position + tete.global_basis.z.normalized() * GROS * 2.0 - tete.global_basis.y.normalized() * GROS * 0.7, but)
	if t > 1.7:
		_brasier = []
		_regard = Vector3.INF
		_lacher_feu()


## Une pluie de ses épines
func _a_pics(dt: float, h: Vector3) -> void:
	_tourner_vite(dt)
	for k in 3:
		if _passe(0.5 + k * 0.9):
			_pics(h)
	if _at > 3.8:
		_souffler()


func _pics(h: Vector3) -> void:
	Bruits.jouer(self, "lame", h, 0.35, 9.0)
	for k in (13 if fureur else 10):
		var p := h + (Vector3.ZERO if k == 0 else Vector3(randf_range(-15, 15), 0, randf_range(-15, 15)))
		var t := 1.05 + k * 0.035
		_zone(p, 2.3, t, 0.9, func(q: Vector3) -> void:
			_piques(q, 1.5, Color(0.1, 0.09, 0.14), 4, 4.5, 1.6)
			Vfx.gerbe(get_parent(), q, "etincelles", 10, 1.6, fiche.couleur)
			Bruits.jouer(self, "craque", q, 0.8, 0.0), 2.2)


## Tetsuryū : des orbes de magie qui cherchent le héros
func _orbes_magiques(h: Vector3) -> void:
	for k in (9 if fureur else 7):
		var de := dos(0.4 + k * 0.35, randf_range(-1.0, 1.0), 4.0)
		var d := (h - de).normalized()
		Danger.tir(get_parent(), h - d * 44.0 + Vector3.UP * 6.0, (d + Vector3(randf_range(-0.35, 0.35), randf_range(-0.1, 0.35), randf_range(-0.35, 0.35))).normalized() * 16.0, _degats * 0.42, joueur, Color(0.66, 0.4, 1.0) if k % 2 else Color(0.35, 0.6, 1.0), {"guide": 1.7, "vie": 4.5, "taille": 0.6, "rayon": 1.0, "force": 6.0, "part": 0.003, "fin": _eclate})
	Bruits.jouer(self, "laser", h, 0.5, 6.0)


func _a_failles(dt: float, h: Vector3) -> void:
	_tourner_vite(dt)
	for k in 3:
		if _passe(0.4 + k * 1.15):
			_petites_failles(h)
	if _at > 4.6:
		_souffler()


## Des failles s'ouvrent autour du toit ; un rayon sort de chacune et le traverse de part en part
func _petites_failles(h: Vector3) -> void:
	var a0 := randf() * TAU
	var n := 4 if fureur else 3
	Bruits.jouer(self, "charge", h, 0.8, 7.0)
	for k in n:
		var a := a0 + k * PI / n + randf_range(-0.15, 0.15)
		var d := Vector3(cos(a), 0, sin(a))
		var de := _dans_l_ile(h + d.cross(Vector3.UP) * (0.0 if k == 0 else randf_range(-6.0, 6.0))) - d * (bord * 1.6)
		var l := bord * 3.2
		FailleGeante.ouvrir(get_parent(), de + Vector3.UP * 2.6, d, 4.6, 1.3, Color(0.62, 0.32, 1.0) if k % 2 else Color(0.35, 0.55, 1.0))
		Danger.bande(get_parent(), de, d, l, 1.7, (1.05 + k * 0.12) / (1.1 if fureur else 1.0), _degats * 1.1, joueur, func(_q3: Vector3) -> void:
			if magie:
				magie.faisceau(de + Vector3.UP * 2.0, de + d * l + Vector3.UP * 2.0, 0.85, Color(0.7, 0.45, 1.0), 0.22, 2.2)
			Bruits.jouer(self, "laser", h, 0.4, 7.0)
			_trembler(0.35, h), 4.0)


## Une faille devant lui, une autre n'importe où autour de l'île : il en sort en rasant le toit
func _faille_au_hasard() -> void:
	for k in 8:
		var a := randf() * TAU
		var o := Vector3(cos(a), 0, sin(a))
		var b := ile + o * randf_range(190.0, 250.0) + Vector3.UP * randf_range(95.0, 140.0)
		var db: Vector3 = (o.cross(Vector3.UP) * (1.0 if randi() % 2 else -1.0) - o * 0.35 + Vector3.UP * randf_range(-0.25, 0.15)).normalized()
		if relief:                             # jamais d'une faille droit dans une tour
			b = _au_dessus(b, 6.0)
			var c: Vector3 = b + db * 80.0
			if b.y > ile.y + 150.0 or relief.plancher(c.x, c.z) > c.y + 20.0:
				continue
		if _sauter(b, db):
			_zig = b
		else:
			_saut_t = 0.6
		return


## Trop d'attaques, trop de failles : la dernière le recrache contre le bord du toit, vidé
func _a_bout_de_souffle(dt: float) -> void:
	var q := _quai()
	var d: Vector3 = q[1]
	if _passe(0.0):
		_message("Ses failles vacillent…")
		_cri_boss(0.7)
		_sauter((q[0] as Vector3) - d * 340.0 + Vector3.UP * 4.0, d)
		_marques[0.0] = true
	_vers(dt, _tete_p + _cap * 100.0, 170.0, 1.0)
	if _passage.is_empty() and _js >= 0:
		_nouvelle("approche")
		_marques["ligne"] = true
		_semer()
	elif _passage.is_empty() and _at > 4.0:     # la faille ne s'est pas ouverte
		_nouvelle("ronde")


# ---------------------------------------------------------------- sur son dos

var _dos_a := 0


func _attaquer_le_dos(dt: float) -> void:
	if action == "pose" and _at < 3.0:
		return
	_dos_t -= dt
	if _dos_t > 0.0:
		return
	_dos_a += 1
	var h := joueur.global_position
	var l := ["jets", "secoue", "jets", "foudre"] if espece == "ryu" else ["decharge", "secoue", "salve", "decharge"]
	var a: String = _ordre.pop_front() if not _ordre.is_empty() else l[_dos_a % 4]
	_dos_t = 3.2 if fureur else 4.2
	match a:
		"secoue":
			_message("Il se secoue !")
			Bruits.jouer(self, "rugit", h, 0.9, 6.0)
			_onde_but = 1.0
			_sur_le_dos(_u, 0.0, 34.0, 1.6, 0.7, func(_q: Vector3) -> void:
				_trembler(0.9, joueur.global_position)
				_onde_but = 0.45
				# pas paré, pas sauté : éjecté
				var c: Combat = (joueur as Heros).combat
				if porte_h and _volee.is_empty() and c._sans_coup < 0.1 and not c.invincible:
					var t := _repere(_c, _u)
					porte_h = false
					joueur.velocity = t.basis.x * (30.0 if _local.x >= 0.0 else -30.0) + Vector3.UP * 16.0)
		"jets":
			for k in 9:
				var u := _u + randf_range(-0.42, 0.42) if k > 1 else _u - k * 0.1
				_sur_le_dos(u, randf_range(-0.42, 0.42) if k > 1 else clampf(_local.x / GROS, -0.45, 0.45), 3.4, 1.05 + (k % 3) * 0.35, 0.9, func(q: Vector3) -> void:
					Flammes.trainee(get_parent(), q, 2.6, Color(1.0, 0.36, 0.05))
					Vfx.gerbe(get_parent(), q, "feu", 30, 4.0)
					Bruits.jouer(self, "souffle_feu", q, 1.4, 2.0), 7.0)
		"foudre":
			for k in 5:
				_eclair(h + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9)) * (1.0 if k else 0.0), true)
		"decharge":
			# une onde remonte le blindage, de la queue vers la tête : on saute par-dessus
			for k in 9:
				var u2 := _u + (4 - k) * 0.24
				for i in 3:
					_sur_le_dos(u2, (i - 1) * 0.26, 4.6, 1.0 + k * 0.17, 0.8, func(q: Vector3) -> void:
						Vfx.gerbe(get_parent(), q, "etincelles", 14, 2.0, fiche.couleur)
						Vfx.flash(get_parent(), q + Vector3.UP, fiche.couleur, 3.0, 9.0, 0.2))
			Bruits.jouer(self, "charge", h, 0.7, 6.0)
		"salve":
			for k in 8:
				var de := h + _repere(_c, _u).basis * Vector3((14.0 if k % 2 else -14.0), 7.0, randf_range(-10, 10))
				Danger.tir(get_parent(), de, ((h - de).slide(Vector3.UP).normalized() * 0.6 + Vector3.UP * 0.8).normalized() * 11.0, _degats * 0.4, joueur, fiche.couleur, {"guide": 4.0, "vie": 5.0, "taille": 0.36, "rayon": 0.9, "force": 3.0, "fin": _eclate})


# ---------------------------------------------------------------- fin

## Il se défait en lumière, de la queue à la tête
func _agonie(dt: float) -> void:
	_fin_t += dt
	_gueule = 0.9
	_vers(dt, _tete_p + _cap * 100.0 + Vector3.DOWN * 40.0, 30.0, 0.4)
	if fmod(_fin_t, 0.12) < dt:
		var u := lerpf(N - 2.0, 0.0, clampf(_fin_t / 4.0, 0.0, 1.0))
		Vfx.boule(get_parent(), dos(u, randf_range(-1, 1)), fiche.couleur, 30.0, 0.5)
		Vfx.gerbe(get_parent(), dos(u), "etincelles", 60, 14.0, fiche.couleur)
		Bruits.jouer(self, "impact", joueur.global_position, randf_range(0.4, 0.7), 2.0)
	for i in N:
		_r[i] = maxf(_r[i] - dt * GROS * 1.2 * smoothstep(0.0, 1.0, _fin_t - 4.0 * (1.0 - i / float(N - 1))), 0.05)
	for x in [_queue] + _pattes.map(func(p: Array) -> Node3D: return p[0]):
		(x as Node3D).visible = _fin_t < 2.0
	if _fin_t > 4.6 and tete.visible:
		tete.visible = false
		Vfx.boule(get_parent(), _tete_p, Color.WHITE, 90.0, 0.8)
		Bruits.jouer(self, "boum", joueur.global_position, 0.4, 8.0)
	if _fin_t > 5.2:
		set_physics_process(false)
		queue_free()
