class_name Circulation
extends Node3D
## Les véhicules volants : deux sens par avenue, des voies qui coupent la ville au-dessus des rues, et des voies express entre
## les tours. Quelques autobus passent bas et lentement : on peut atterrir sur leur toit et se laisser porter.
## Personne ne traverse rien : une fois la ville posée, chaque voie est balayée et monte au-dessus de ce qui la coupe ;
## tous les véhicules d'une voie roulent à la même allure, et les voies qui se croisent sont étagées.

const PEINTS := ["taxi", "sport", "bus", "camion"]
const LAQUES := [Color(0.62, 0.36, 0.02), Color(0.03, 0.035, 0.045), Color(0.42, 0.44, 0.47), Color(0.34, 0.02, 0.025), Color(0.02, 0.06, 0.2), Color(0.55, 0.55, 0.53), Color(0.09, 0.02, 0.16), Color(0.01, 0.16, 0.18)]
const PAS_D := 6.0                       # un point de voie tous les 6 m
const PRES := [30.0, 60.0, 100.0, 150.0]  # au-delà, un véhicule est dessiné simplifié
const PORTEE := [380.0, 620.0, 950.0, 1500.0]   # jusqu'où on les voit, selon la qualité

var bus: Array = []                      # [corps, voie, distance]
var _voies: Array = []                   # chacune : [points, vitesse, en boucle, longueur]
var _lots: Array = []                    # par modèle : [lot détaillé, lot simplifié, véhicules, ceux des environs], chacun [voie, départ, roulis, couleur]
var _t := 0.0
var _tri := 0.0
var _tri_ici := Vector3.INF
var regle := false                       # les détours sont calculés


## Une voie à partir d'une suite de points (Vector3) : points réguliers, profil adouci
static func voie(l: Array, vit: float, boucle := false, lisse := 8) -> Array:
	var src := l.duplicate()
	if boucle:
		src.append(src[0])
	var o := PackedVector3Array([src[0]])
	var pas := PAS_D
	if boucle:
		# un nombre entier de pas : pas de saut en refermant la boucle
		var tout := 0.0
		for i in src.size() - 1:
			tout += Vector2(src[i].x - src[i + 1].x, src[i].z - src[i + 1].z).length()
		pas = tout / roundf(tout / PAS_D) + 0.0001
	var reste := pas
	for i in src.size() - 1:
		var a: Vector3 = src[i]
		var b: Vector3 = src[i + 1]
		var d := Vector2(a.x - b.x, a.z - b.z).length()
		while d >= reste:
			a = a.lerp(b, reste / d)
			d -= reste
			o.append(a)
			reste = pas
		reste -= d
	# virages arrondis
	var xs := PackedFloat32Array()
	var zs := PackedFloat32Array()
	for q in o:
		xs.append(q.x)
		zs.append(q.z)
	xs = Plan.lisser(xs, 2, 2, boucle)
	zs = Plan.lisser(zs, 2, 2, boucle)
	for i in o.size():
		o[i].x = xs[i]
		o[i].z = zs[i]
	# on ne vole pas en épousant chaque marche
	var y := PackedFloat32Array()
	for q in o:
		y.append(q.y)
	y = Plan.lisser(y, lisse, 2, boucle)
	for i in o.size():
		o[i].y = maxf(y[i], o[i].y - 2.0) if lisse < 8 else y[i]
	return [o, vit, boucle, o.size() * PAS_D if boucle else (o.size() - 1) * PAS_D]


func construire(rng: RandomNumberGenerator) -> void:
	for v in Plan.VILLES.size():
		var f := Plan.fond(v)
		var av: Array = Plan.VILLES[v][3]
		for i in av.size():
			var x: float = av[i][0]
			var e := 7.0 if i == av.size() / 2 else 3.4
			for sens in [1.0, -1.0]:
				var h := 13.5 if sens > 0.0 else 17.5
				var l := []
				for k in int((f + 80.0) / 8.0) + 1:
					var z := 40.0 - k * 8.0
					l.append(Plan.en(v, x + sens * e, z, h))
				if sens < 0.0:
					l.reverse()
				_voies.append(voie(l, 21.0 if sens > 0.0 else 19.0))
		# les rues en travers, chacune à son étage
		var bord := Plan.demi(v) + 45.0
		for r in Plan.rangs(v) + 1:
			var z := -r * Plan.RANG - Plan.RUE * 0.5
			var sens := 1.0 if r % 2 else -1.0
			var l := []
			for k in int(bord * 2.0 / 8.0) + 1:
				l.append(Plan.en(v, (-bord + k * 8.0) * sens, z, 25.0 + (r % 2) * 5.0))
			_voies.append(voie(l, 24.0))
	# au-dessus des routes, un sens de chaque côté
	for r in Plan.routes:
		if r.size() < 45:
			continue
		for sens in [1.0, -1.0]:
			var l := []
			for i in r.size():
				var d: Vector3 = (r[mini(i + 1, r.size() - 1)] - r[maxi(i - 1, 0)]).normalized()
				l.append(r[i] + Vector3(-d.z, 0, d.x).normalized() * sens * 2.6 + Vector3(0, 9.0 if sens > 0.0 else 12.5, 0))
			if sens < 0.0:
				l.reverse()
			_voies.append(voie(l, 26.0))
	# voies rapides : trois grandes boucles d'un quartier à l'autre, haut dans le ciel
	for b in [[[-40, -120], [-430, -330], [-640, -500], [-560, -930], [-330, -1230], [-30, -1360], [-60, -960], [-150, -640], [-20, -400]],
			[[60, -90], [470, -230], [640, -480], [720, -760], [640, -1080], [330, -1290], [40, -1330], [180, -960], [230, -640], [70, -330]],
			[[-160, -60], [-520, -140], [-760, -420], [-740, -800], [-520, -1130], [-80, -1180], [420, -1120], [780, -920], [820, -520], [600, -190], [200, -40]]]:
		var c := Curve3D.new()
		var n: int = b.size()
		for k in n + 1:
			var p := Vector2(b[k % n][0], b[k % n][1])
			var t := (Vector2(b[(k + 1) % n][0], b[(k + 1) % n][1]) - Vector2(b[(k + n - 1) % n][0], b[(k + n - 1) % n][1])) / 6.0
			c.add_point(Vector3(p.x, 0, p.y), Vector3(-t.x, 0, -t.y), Vector3(t.x, 0, t.y))
		for sens in [1.0, -1.0]:
			var l := []
			var m := int(c.get_baked_length() / 12.0)
			for k in m:
				var q := c.sample_baked(k * 12.0)
				var d := (c.sample_baked(k * 12.0 + 4.0) - q).normalized()
				q += Vector3(-d.z, 0, d.x) * sens * 5.0
				q.y = Cite.sol(q.x, q.z) + 46.0
				l.append(q)
			if sens < 0.0:
				l.reverse()
			_voies.append(voie(l, 40.0, true, 14))
	var lots := {}
	for v in _voies.size():
		var long: float = _voies[v][3]
		var n := clampi(int(long / (62.0 if _voies[v][2] else 85.0)), 3, 40)
		var d0 := rng.randf() * long
		for k in n:
			var d := d0 + long / n * (k + rng.randf_range(-0.36, 0.36))
			var h := rng.randf()
			var nom: String = "taxi" if h < 0.42 else ("sport" if h < 0.7 else ("bus" if h < 0.84 else "camion"))
			if not lots.has(nom):
				lots[nom] = []
			lots[nom].append([v, fposmod(d, long), rng.randf() * TAU])
	for nom in lots:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = Matieres.modele(nom)[0]
		var loin: MultiMesh = mm.duplicate()
		loin.mesh = Leger.maille(mm.mesh, 0.06)
		for x: MultiMesh in [mm, loin]:
			x.instance_count = lots[nom].size()
			x.visible_instance_count = 0
			var n := MultiMeshInstance3D.new()
			n.multimesh = x
			n.custom_aabb = AABB(Vector3(-1100, -450, -1800), Vector3(2200, 850, 2200))
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # le rang d'un véhicule change d'une image à l'autre
			add_child(n)
		for i in lots[nom].size():
			var q: Array = lots[nom][i]
			q.append(LAQUES[rng.randi() % LAQUES.size()] if nom != "bus" else [Color(0.02, 0.09, 0.3), Color(0.35, 0.03, 0.03), Color(0.5, 0.5, 0.5)][i % 3])
		_lots.append([mm, loin, lots[nom], []])
	# autobus que l'on peut prendre
	# en ville le long de l'avenue centrale, et trois lignes qui font la navette d'un quartier à l'autre par la route
	for k in 13:
		var c := AnimatableBody3D.new()
		c.sync_to_physics = false
		var mi := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = Matieres.modele("bus")[0]
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D.IDENTITY)
		mm.set_instance_color(0, [Color(0.02, 0.09, 0.3), Color(0.4, 0.2, 0.02)][k % 2])
		mi.multimesh = mm
		c.add_child(mi)
		var f := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(2.7, 2.9, 12.4)
		f.shape = b
		f.position.y = 1.76
		c.add_child(f)
		var o := SpotLight3D.new()
		o.position = Vector3(0, 0.9, 6.6)
		o.rotation = Vector3(-0.35, PI, 0)
		o.light_color = Color(0.85, 0.92, 1.0)
		o.light_energy = 22.0
		o.spot_range = 26.0
		o.spot_angle = 34.0
		o.distance_fade_enabled = true
		o.distance_fade_begin = 90.0
		o.distance_fade_length = 40.0
		c.add_child(o)
		add_child(c)
		var l := []
		if k < 7:
			for q in int((Plan.fond(k) + 40.0) / 8.0) + 1:
				l.append(Plan.en(k, 8.0, 20.0 - q * 8.0, 5.2))
			var retour := l.map(func(p: Vector3) -> Vector3: return p + Plan.repere(k).basis * Vector3(-16.0, 0, 0))
			retour.reverse()
			l.append_array(retour)
		else:
			var r: PackedVector3Array = Plan.routes[[0, 1, 2, 5, 7, 8][k - 7]]
			for sens in [1.0, -1.0]:
				for i in r.size():
					var j: int = i if sens > 0.0 else r.size() - 1 - i
					var d: Vector3 = (r[mini(j + 1, r.size() - 1)] - r[maxi(j - 1, 0)]).normalized()
					l.append(r[j] + Vector3(-d.z, 0, d.x).normalized() * 2.3 * sens + Vector3(0, 4.6, 0))
		var w := voie(l, 9.0, true, 4)
		bus.append([c, w, rng.randf() * float(w[3])])
	rouler(0.0)
	_regler()


## Balaye chaque voie au gabarit d'un autobus et relève celles que la ville coupe (deux voies par image : pas d'à-coup)
func _regler() -> void:
	for i in 2:
		await get_tree().physics_frame
	var q := PhysicsShapeQueryParameters3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(3.8, 4.4, 14.5)
	q.shape = b
	var corps: Array[RID] = []
	for x in bus:
		corps.append((x[0] as AnimatableBody3D).get_rid())
	q.exclude = corps
	q.collision_mask = 1
	var n := 0
	for v in _voies + bus.map(func(x: Array) -> Array: return x[1]):
		_detour(v, q)
		n += 1
		if n % 2 == 0:
			await get_tree().physics_frame
	regle = true


func _detour(v: Array, q: PhysicsShapeQueryParameters3D) -> void:
	var es := get_world_3d().direct_space_state
	var pts: PackedVector3Array = v[0]
	var n := pts.size()
	for passe in 12:                       # la rampe d'un détour peut en rencontrer un autre : on recommence jusqu'à ne plus rien toucher
		var brut := PackedFloat32Array()
		brut.resize(n)
		var touche := false
		for i in n:
			var r := _repere(v, i * PAS_D)
			var h := 0.0
			while h < 70.0:
				q.transform = global_transform * Transform3D(r.basis, r * Vector3(0, 1.8, 0) + Vector3.UP * h)
				if es.intersect_shape(q, 1).is_empty():
					break
				h += 1.5
			if h > 0.0:
				touche = true
				brut[i] = h
		if not touche:
			return
		# rampe douce avant et après l'obstacle, puis arrondie
		var haut := PackedFloat32Array()
		haut.resize(n)
		for i in n:
			if brut[i] <= 0.0:
				continue
			var loin := mini(int(brut[i] / (PAS_D * 0.22)) + 4, n / 2)      # jusqu'à revenir à la hauteur normale
			for j in range(i - loin, i + loin + 1):
				if not v[2] and (j < 0 or j >= n):
					continue
				var k := posmod(j, n)
				haut[k] = maxf(haut[k], brut[i] - maxf(absf(i - j) - 3.0, 0.0) * PAS_D * 0.22)
		haut = Plan.lisser(haut, 3, 1, v[2])
		for i in n:
			pts[i].y += haut[i]
		v[0] = pts


## Point d'une voie
func _point(v: Array, d: float) -> Vector3:
	var pts: PackedVector3Array = v[0]
	var n := pts.size()
	var u := d / PAS_D
	if v[2]:
		var i := floori(u)
		return pts[posmod(i, n)].lerp(pts[posmod(i + 1, n)], u - i)
	u = clampf(u, 0.0, n - 1.001)
	return pts[int(u)].lerp(pts[int(u) + 1], u - int(u))


## Repère d'un véhicule sur sa voie ; l'avant du modèle est +Z
func _repere(v: Array, d: float) -> Transform3D:
	var av := _point(v, d + 7.0) - _point(v, d - 7.0)
	if av.length_squared() < 0.01:
		av = Vector3(0, 0, 1)
	av = av.normalized()
	var x := Vector3.UP.cross(av).normalized()
	return Transform3D(Basis(x, av.cross(x), av), _point(v, d))


## Seuls les véhicules devant la caméra et assez proches sont placés et dessinés ; loin, en version simplifiée
func rouler(dt: float) -> void:
	_t += dt
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return
	var vue := global_transform.affine_inverse() * cam.get_camera_transform()
	var ici := vue.origin
	var av := -vue.basis.z
	var portee: float = PORTEE[Qualite.niveau]
	# demi-ouverture de l'image dans sa diagonale : hors de ce cône, rien ne se voit
	var t := tan(deg_to_rad(cam.fov) * 0.5)
	var r := get_viewport().get_visible_rect().size
	var bord := cos(atan(t * sqrt(1.0 + pow(r.x / maxf(r.y, 1.0), 2.0))))
	# les candidats : une fois par seconde, ou quand la caméra saute ailleurs
	_tri -= dt
	var refaire := _tri <= 0.0 or ici.distance_squared_to(_tri_ici) > 1600.0
	if refaire:
		_tri = 1.0
		_tri_ici = ici
	for l in _lots:
		var n := 0
		var m := 0
		if refaire:
			l[3] = l[2].filter(func(q: Array) -> bool:
				var w: Array = _voies[q[0]]
				var a: PackedVector3Array = w[0]
				return a[mini(int(fposmod(q[1] + w[1] * _t, w[3]) / PAS_D), a.size() - 1)].distance_squared_to(ici) < pow(portee + 60.0, 2.0))
		for q in l[3]:
			var v: Array = _voies[q[0]]
			var long: float = v[3]
			var d := fposmod(q[1] + v[1] * _t, long)
			var pts: PackedVector3Array = v[0]
			var vers := pts[mini(int(d / PAS_D), pts.size() - 1)] - ici
			var loin := vers.length()
			if loin > portee or (loin > 30.0 and vers.dot(av) < loin * bord - 14.0):
				continue
			var x := _repere(v, d)
			x.origin.y += sin(_t * 0.9 + q[2]) * 0.2
			# au bout de sa voie ou de la vue, un véhicule s'efface au lieu de disparaître d'un coup
			var e := (1.0 if v[2] else smoothstep(0.0, 40.0, minf(d, long - d))) * smoothstep(portee, portee * 0.88, loin)
			x.basis = x.basis * Basis(Vector3(0, 0, 1), sin(_t * 0.7 + q[2] * 2.0) * 0.025) * Basis.from_scale(Vector3.ONE * maxf(e, 0.001))
			var pres: bool = loin < PRES[Qualite.niveau]
			var mm: MultiMesh = l[0] if pres else l[1]
			var k := n if pres else m
			mm.set_instance_transform(k, x)
			mm.set_instance_color(k, q[3])
			if pres:
				n += 1
			else:
				m += 1
		(l[0] as MultiMesh).visible_instance_count = n
		(l[1] as MultiMesh).visible_instance_count = m


## Les autobus que l'on peut prendre bougent au rythme de la physique : ils emportent qui se tient dessus
func porter(dt: float) -> void:
	for b in bus:
		b[2] = fposmod(b[2] + 9.0 * dt, b[1][3])
		(b[0] as AnimatableBody3D).transform = _repere(b[1], b[2])
