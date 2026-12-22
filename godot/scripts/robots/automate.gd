class_name Automate
extends Node3D
## Le corps d'un robot : pièces rigides de tools/cite/robots.py, articulées par calcul. Les pattes se posent vraiment au sol
## (chaque pied reste planté puis fait un pas), genoux et coudes sont résolus, et un robot détruit tombe en morceaux (Jolt).

signal pied_pose(p: Vector3, cote: float)

static var _scenes := {}
static var _blanc: StandardMaterial3D

var pieces := {}                         # nom -> MeshInstance3D, dans le repère du corps
var pattes: Array[Patte] = []
var hauteur_sol := 0.0                   # moyenne des pieds, dans le repère du corps
var portee_rayon := 2.0                  # jusqu'où un pied cherche le sol
var masque := 1
var _flash := 0.0


class Patte:
	var haut := ""                         # nom des pièces
	var bas := ""
	var pied := ""
	var hanche := Vector3.ZERO             # articulation, repère du corps
	var repos := Vector3.ZERO              # où le pied veut être, repère du corps
	var l1 := 0.5
	var l2 := 0.5
	var pole := Vector3.BACK               # vers où plie le genou
	var groupe := 0
	var pos := Vector3.ZERO                # pied, dans le monde
	var de := Vector3.ZERO
	var vers := Vector3.ZERO
	var t := 1.0                           # 1 : posé
	var prete := false


func charger(nom: String) -> void:
	if not _scenes.has(nom):
		_scenes[nom] = load(Matieres.ROBOT % nom)
		var n0: Node = (_scenes[nom] as PackedScene).instantiate()
		Matieres.habiller(n0)
		n0.free()
	var n: Node3D = (_scenes[nom] as PackedScene).instantiate()
	add_child(n)
	for x in n.find_children("*", "MeshInstance3D", true, false):
		pieces[String(x.name)] = x


func patte(haut: String, bas: String, hanche: Vector3, repos: Vector3, l1: float, l2: float, pole: Vector3, groupe: int, pied := "") -> Patte:
	var p := Patte.new()
	p.haut = haut
	p.bas = bas
	p.pied = pied
	p.hanche = hanche
	p.repos = repos
	p.l1 = l1
	p.l2 = l2
	p.pole = pole
	p.groupe = groupe
	pattes.append(p)
	return p


## Deux os entre a et b (repère du corps) ; pole : de quel côté plie l'articulation. Un membre pend vers -Y, son devant est +Z.
func membre(haut: String, bas: String, a: Vector3, b: Vector3, l1: float, l2: float, pole: Vector3) -> void:
	var d := b - a
	var l := clampf(d.length(), absf(l1 - l2) + 0.01, (l1 + l2) * 0.999)
	d = d.normalized() if d.length() > 0.001 else Vector3.DOWN
	var axe := d.cross(pole)
	axe = axe.normalized() if axe.length() > 0.01 else d.cross(Vector3.RIGHT).normalized()
	var ang := acos(clampf((l1 * l1 + l * l - l2 * l2) / (2.0 * l1 * l), -1.0, 1.0))
	var g := a + d.rotated(axe, ang) * l1
	var fin := a + d * l
	_segment(haut, a, g, pole)
	_segment(bas, g, fin, pole)


func _segment(nom: String, a: Vector3, b: Vector3, avant: Vector3) -> void:
	var y := (a - b).normalized()
	var x := y.cross(avant)
	x = x.normalized() if x.length() > 0.01 else y.cross(Vector3.RIGHT).normalized()
	(pieces[nom] as Node3D).transform = Transform3D(Basis(x, y, x.cross(y)), a)


func placer(nom: String, t: Transform3D) -> void:
	(pieces[nom] as Node3D).transform = t


## Marche : v = vitesse dans le monde, pas = longueur d'un pas, haut = hauteur du pied levé, duree d'un pas
func marcher(dt: float, v: Vector3, pas: float, haut: float, duree: float, garde := 0.0) -> void:
	var esp := get_world_3d().direct_space_state if is_inside_tree() else null
	if esp == null or pattes.is_empty():
		return
	var g := global_transform
	var inv := g.affine_inverse()
	var en_l_air := [false, false, false]
	for p in pattes:
		if p.t < 1.0:
			en_l_air[p.groupe] = true
	var libre := -1                        # un seul groupe lève les pieds à la fois
	for i in 3:
		if en_l_air[i]:
			libre = i
	var somme := 0.0
	for p in pattes:
		var ideal := g * p.repos
		if not p.prete:
			p.prete = true
			p.pos = _sol(esp, ideal, garde)
			p.vers = p.pos
		if p.t < 1.0:
			# le but suit le corps pendant que le pied vole
			p.t = minf(p.t + dt / duree, 1.0)
			p.vers = p.vers.lerp(_sol(esp, ideal + v * duree * (0.5 + 0.5 * (1.0 - p.t)), garde), 1.0 - exp(-dt * 14.0))
			var u := p.t * p.t * (3.0 - 2.0 * p.t)
			p.pos = p.de.lerp(p.vers, u) + g.basis.y.normalized() * sin(u * PI) * haut
			if p.t >= 1.0:
				p.pos = p.vers
				pied_pose.emit(p.pos, signf(p.hanche.x))
		else:
			var e := (ideal - p.pos)
			var loin := Vector2(e.x, e.z).length()
			if loin > pas * 3.0 or absf(e.y) > portee_rayon * 2.0:
				p.pos = _sol(esp, ideal, garde)      # déplacé d'un coup : on replante
			elif (libre == -1 or libre == p.groupe) and loin > pas * (0.55 if v.length() > 0.2 else 0.25):
				libre = p.groupe
				p.t = 0.0
				p.de = p.pos
				p.vers = _sol(esp, ideal + v * duree * 0.9, garde)
		somme += (inv * p.pos).y - p.repos.y
	hauteur_sol = somme / pattes.size()


func _sol(esp: PhysicsDirectSpaceState3D, p: Vector3, garde: float) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * portee_rayon * 0.7, p + Vector3.DOWN * portee_rayon, masque)
	var r := esp.intersect_ray(q)
	return (r.position as Vector3 if not r.is_empty() else p) + Vector3.UP * garde


## Pose des jambes ; h : déplacement du bassin (repère du corps), rot : son orientation
func plier(h: Vector3, rot := Basis.IDENTITY) -> void:
	var inv := global_transform.affine_inverse()
	for p in pattes:
		var a := h + rot * p.hanche
		var b := inv * p.pos
		membre(p.haut, p.bas, a, b, p.l1, p.l2, rot * p.pole)
		if p.pied != "":
			var leve := sin(p.t * PI) * 0.35 if p.t < 1.0 else 0.0
			placer(p.pied, Transform3D(Basis(Vector3.RIGHT, leve), b))


func flash(d := 0.05) -> void:
	if _blanc == null:
		_blanc = StandardMaterial3D.new()
		_blanc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_blanc.albedo_color = Color(1.0, 0.85, 0.7, 0.45)
		_blanc.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_blanc.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	if _flash <= 0.0:
		for n in pieces:
			(pieces[n] as MeshInstance3D).material_overlay = _blanc
	_flash = d


func _process(dt: float) -> void:
	if _flash > 0.0:
		_flash -= dt
		if _flash <= 0.0:
			for n in pieces:
				(pieces[n] as MeshInstance3D).material_overlay = null


## Détruit : chaque pièce devient un débris qui tombe, roule et fume, puis disparaît
func eclater(parent: Node, force: Vector3, ech := 1.0) -> void:
	var c := global_position + Vector3.UP * ech
	for n in pieces:
		debris(parent, pieces[n], c, force, ech)


static func debris(parent: Node, m: MeshInstance3D, c: Vector3, force: Vector3, ech := 1.0, vie := 5.0) -> void:
	if not m.is_visible_in_tree():
		return
	var b := RigidBody3D.new()
	b.collision_layer = 0
	b.collision_mask = 1
	b.continuous_cd = true
	var t := m.global_transform
	var bb := m.mesh.get_aabb()
	var s := t.basis.get_scale()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = (bb.size * s * 0.75).max(Vector3.ONE * 0.05)
	cs.shape = bx
	var centre := t * bb.get_center()
	b.mass = clampf(bx.size.x * bx.size.y * bx.size.z * 300.0, 1.0, 5000.0)
	b.add_child(cs)
	var v := m.duplicate() as MeshInstance3D
	v.material_overlay = null
	b.add_child(v)
	parent.add_child(b)
	b.global_transform = Transform3D(t.basis.orthonormalized(), centre)
	v.global_transform = t
	var d := (centre - c)
	b.linear_velocity = (d.normalized() * randf_range(2.5, 6.0) + Vector3.UP * randf_range(2.0, 5.0)) * sqrt(ech) + force * 0.35
	b.angular_velocity = Vector3(randf_range(-7, 7), randf_range(-7, 7), randf_range(-7, 7)) / sqrt(ech)
	var tw := b.create_tween()
	tw.tween_interval(vie * randf_range(0.8, 1.2))
	tw.tween_property(v, "scale", v.scale * 0.01, 0.4)
	tw.tween_callback(b.queue_free)
