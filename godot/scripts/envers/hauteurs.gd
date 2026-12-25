class_name Hauteurs
extends Node3D
## Autour d'un circuit de skate, là-haut : des tours suspendues violettes et bleues entre lesquelles il passe, les plates-formes de
## départ et d'arrivée, et les téléporteurs (au sol pour monter, sur les plates-formes pour redescendre).

const VIOLETS := [Color(0.56, 0.12, 1.0), Color(0.12, 0.42, 1.0), Color(0.86, 0.16, 0.92), Color(0.1, 0.72, 1.0), Color(0.34, 0.2, 1.0)]
const PORTEE := 2.4                      # on est « dans » un téléporteur

var route: RouteSkate
var piste: Piste
var montee: Array[Vector3] = []          # au sol, dans le repère de la ville
var descente: Array[Vector3] = []        # sur les plates-formes
var nombre := 0
var _disques: Array[MeshInstance3D] = []


func construire(r: RouteSkate) -> void:
	route = r
	piste = r.piste
	_tours()
	_porteurs()
	_quais()
	for p in r.c.portes:
		var q: Vector3 = p[1] + (Cite.BELVEDERE if p[0] == "belvedere" else Vector3.ZERO)
		q.y = Cite.sol(q.x, q.z)
		montee.append(q)
		_porte(q, 0.0, r.nom, true)


## Les tours : de part et d'autre, assez loin pour ne jamais gêner, sauf là où un autre bout de piste passe
func _tours() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(route.id)
	var autres: Array = Plan.pistes.values()
	var l: Array = []                    # [centre, taille, cap, couleur]
	var d := 6.0
	while d < piste.longueur - 4.0:
		for c in [-1.0, 1.0]:
			var s := minf(d + rng.randf_range(-6.0, 6.0), piste.longueur - 1.0)
			var rp := piste.repere(maxf(s, 0.0))
			var lat: Vector3 = (rp[2] as Vector3).slide(Vector3.UP).normalized() * c
			var t := Vector3(rng.randf_range(13.0, 24.0), 0, rng.randf_range(13.0, 24.0))
			var o: Vector3 = rp[0]
			var p: Vector3 = o + lat * (Piste.LARGE + rng.randf_range(5.0, 12.0) + t.x * 0.5)
			var bas := o.y - rng.randf_range(9.0, 26.0)
			var haut := o.y + (rng.randf_range(22.0, 48.0) if rng.randf() < 0.6 else rng.randf_range(55.0, 110.0))
			bas = maxf(bas, Plan.terrain(p.x, p.z) + 172.0)
			if Vector2(p.x - Cite.BELVEDERE.x, p.z - Cite.BELVEDERE.z).length() < 190.0 or Vector2(p.x - Cite.LUNE.x, p.z - Cite.LUNE.z).length() < 160.0:
				continue                 # la place du dragon et l'observatoire gardent leur ciel
			var ray := Vector2(t.x, t.z).length() * 0.5
			var libre := true
			for k in autres:
				for i in k.n:
					var q: Vector3 = k.pos[i]
					if Vector2(q.x - p.x, q.z - p.z).length() < ray + Piste.LARGE + 3.5 and q.y > bas - 16.0:
						if q.y - 18.0 > o.y + 6.0:
							haut = minf(haut, q.y - 18.0)      # un autre étage passe au-dessus : elle s'arrête dessous
						else:
							libre = false
							break
				if not libre:
					break
			for a in l:
				if Vector2(a[0].x - p.x, a[0].z - p.z).length() < ray + Vector2(a[1].x, a[1].z).length() * 0.5 - 2.0:
					libre = false
			if libre and haut - bas > 18.0:
				l.append([Vector3(p.x, (haut + bas) * 0.5, p.z), Vector3(t.x, haut - bas, t.z), atan2(-lat.z, lat.x), VIOLETS[rng.randi() % VIOLETS.size()]])
		d += 27.0
	nombre = l.size()
	var tout: Array = []
	for a in l:
		var b := Basis(Vector3.UP, a[2])
		var f := BoxShape3D.new()
		f.size = a[1]
		route._solide(f, Transform3D(b, a[0]))
		tout.append(a)
		# le dessous en pointe, le toit en retrait
		tout.append([a[0] - Vector3(0, a[1].y * 0.5 + 2.5, 0), Vector3(a[1].x * 0.62, 5.0, a[1].z * 0.62), a[2], a[3]])
		tout.append([a[0] - Vector3(0, a[1].y * 0.5 + 7.0, 0), Vector3(a[1].x * 0.28, 4.0, a[1].z * 0.28), a[2], a[3]])
		tout.append([a[0] + Vector3(0, a[1].y * 0.5 + 3.5, 0), Vector3(a[1].x * 0.6, 7.0, a[1].z * 0.55), a[2], a[3]])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = BoxMesh.new()
	mm.instance_count = tout.size()
	for i in tout.size():
		var a: Array = tout[i]
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, a[2]) * Basis.from_scale(a[1]), a[0]))
		mm.set_instance_color(i, a[3])
		mm.set_instance_custom_data(i, Color(a[1].x, a[1].y, a[1].z, fposmod(i * 0.618, 1.0)))
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/cite/tour_neon.gdshader")
	_lot(mm, m)


func _lot(mm: MultiMesh, m: Material) -> void:
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


## Sous la route, des plaques de lumière la portent : plus aucun poteau ne descend dans la ville
func _porteurs() -> void:
	var l: Array[Transform3D] = []
	var d := 24.0
	while d < piste.longueur - 20.0:
		if not piste.dans_vide(d, 8.0):
			var r := piste.repere(d)
			l.append(Transform3D(Basis(r[2], r[3], -r[1]) * Basis.from_scale(Vector3(5.0, 0.35, 7.0)), r[0] - r[3] * 2.3))
		d += 36.0
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = BoxMesh.new()
	mm.instance_count = l.size()
	for i in l.size():
		mm.set_instance_transform(i, l[i])
	_lot(mm, RouteSkate._lueur(Color(0.42, 0.2, 1.0), 3.2))


## Une plate-forme au bout de la route. t : son bord côté route, −Z vers le large
func _quai(t: Transform3D, larg: float, long: float, ouvert_ := -1.0) -> void:
	var corps := BoxMesh.new()
	corps.size = Vector3(larg, 0.8, long)
	var f := BoxShape3D.new()
	f.size = corps.size
	var q := t * Transform3D(Basis.IDENTITY, Vector3(0, -0.4, -long * 0.5))
	var mi := route._poser(corps, RouteSkate._acier())
	mi.transform = q
	route._solide(f, q)
	var neon := RouteSkate._lueur(Color(0.2, 0.6, 1.0), 4.0)
	# un parapet sur les trois côtés libres
	for c in [[Vector3(0, 0.55, -long + 0.15), Vector3(larg, 1.1, 0.3)], [Vector3(larg * 0.5 - 0.15, 0.55, -long * 0.5), Vector3(0.3, 1.1, long)], [Vector3(-larg * 0.5 + 0.15, 0.55, -long * 0.5), Vector3(0.3, 1.1, long)]]:
		var b := BoxMesh.new()
		b.size = c[1]
		var g := BoxShape3D.new()
		g.size = c[1]
		var w := t * Transform3D(Basis.IDENTITY, c[0])
		route._poser(b, RouteSkate._acier()).transform = w
		route._solide(g, w)
		var li := BoxMesh.new()
		li.size = Vector3(c[1].x + 0.04, 0.1, c[1].z + 0.04)
		route._poser(li, neon).transform = w * Transform3D(Basis.IDENTITY, Vector3(0, 0.56, 0))


func _quais() -> void:
	if piste.ferme:
		var o: Array = piste.ouvertures[0]
		var s := (float(o[0]) + float(o[1])) * 0.5
		var r := piste.repere(s)
		var lat := (r[2] as Vector3).slide(Vector3.UP).normalized() * float(o[2])
		var t := Transform3D(Basis.looking_at(lat, Vector3.UP), piste.point(s, float(o[2])) - Vector3(0, 0.02, 0))
		_quai(t, float(o[1]) - float(o[0]) + 6.0, 13.0)
		_retour(t * Vector3(0, 0, -9.0), t.basis)
	else:
		var a := piste.avant[0].slide(Vector3.UP).normalized()
		var t := Transform3D(Basis.looking_at(-a, Vector3.UP), piste.pos[0] - Vector3(0, 0.02, 0))
		_quai(t, 18.0, 15.0)
		_retour(t * Vector3(0, 0, -10.0), t.basis)
		a = piste.avant[piste.n - 1].slide(Vector3.UP).normalized()
		t = Transform3D(Basis.looking_at(a, Vector3.UP), piste.pos[piste.n - 1] - Vector3(0, 0.02, 0))
		_quai(t, 18.0, 46.0)
		_retour(t * Vector3(0, 0, -39.0), t.basis)


func _retour(p: Vector3, b: Basis) -> void:
	descente.append(p)
	_porte(p, b.get_euler().y, "REDESCENDRE EN VILLE", false)


## L'anneau d'un téléporteur, debout sur son socle ; au sol, un trait de lumière monte jusqu'au circuit
func _porte(p: Vector3, cap: float, titre: String, monte: bool) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = cap
	add_child(n)
	var c := Color(0.55, 0.25, 1.0) if monte else Color(0.15, 0.75, 1.0)
	var socle := CylinderMesh.new()
	socle.top_radius = 2.3
	socle.bottom_radius = 2.6
	socle.height = 0.12
	var t := TorusMesh.new()
	t.inner_radius = 1.72
	t.outer_radius = 1.98
	t.rings = 40
	t.ring_segments = 8
	var d := QuadMesh.new()
	d.size = Vector2(3.5, 3.5)
	var tourne := ShaderMaterial.new()
	tourne.shader = load("res://shaders/cite/teleporteur.gdshader")
	tourne.set_shader_parameter("teinte", c)
	for x in [[socle, RouteSkate._acier(), Transform3D(Basis.IDENTITY, Vector3(0, 0.06, 0))], [t, RouteSkate._lueur(c, 5.0), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 2.0, 0))], [d, tourne, Transform3D(Basis.IDENTITY, Vector3(0, 2.0, 0))]]:
		var mi := MeshInstance3D.new()
		mi.mesh = x[0]
		mi.material_override = x[1]
		mi.transform = x[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
	for cote in [0.0, PI]:
		var l := Ascenseur.texte(titre, 0.55, Color(1, 1, 1) * 1.5)
		l.position = Vector3(0, 4.6, 0)
		l.rotation.y = cote
		n.add_child(l)
	route.envers.cite.lampe(p + Vector3(0, 2.5, 0), c, 11.0, 5.0)
	if monte:
		var f := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.28
		cy.bottom_radius = 0.28
		cy.height = RouteSkate.HAUT
		cy.cap_top = false
		cy.cap_bottom = false
		cy.rings = 1
		f.mesh = cy
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(c, 0.3)
		f.material_override = m
		f.position.y = RouteSkate.HAUT * 0.5 + 4.0
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(f)


## "monter", "descendre" ou rien : le téléporteur où se tient le héros
func ici(p: Vector3) -> String:
	for q in montee:
		if q.distance_squared_to(p) < PORTEE * PORTEE:
			return "monter"
	for q in descente:
		if q.distance_squared_to(p) < PORTEE * PORTEE:
			return "descendre"
	return ""


## Le téléporteur du sol le plus proche de ce point, à côté de l'anneau
func en_bas(p: Vector3) -> Vector3:
	var mieux := montee[0]
	for q in montee:
		if Vector2(q.x - p.x, q.z - p.z).length_squared() < Vector2(mieux.x - p.x, mieux.z - p.z).length_squared():
			mieux = q
	return mieux + Vector3(0, 0.3, -3.4)
