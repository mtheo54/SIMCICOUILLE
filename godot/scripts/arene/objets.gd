class_name Objets
extends RefCounted
## Les objets physiques de l'arène (corps rigides Jolt) : caisses, tonneaux, tours de blocs, vitres cassables.

const COUCHE := 16      # couche 5 : objets
static var _mats := {}


static func mat_tex(nom: String, teinte := Color.WHITE, echelle := 1.0) -> StandardMaterial3D:
	var cle := "%s_%s_%s" % [nom, teinte.to_html(), echelle]
	if not _mats.has(cle):
		var m := StandardMaterial3D.new()
		var base := "res://assets/textures/ground/%s_" % nom
		if nom == "bark":
			base = "res://assets/textures/bark_"
		m.albedo_texture = load(base + "color.jpg")
		m.albedo_color = teinte
		m.normal_enabled = true
		m.normal_texture = load(base + "normal.jpg")
		m.roughness_texture = load(base + "rough.jpg")
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * echelle
		_mats[cle] = m
	return _mats[cle]


static func caisse(parent: Node, pos: Vector3, taille := 0.8, rot := 0.0) -> RigidBody3D:
	var rb := RigidBody3D.new()
	rb.collision_layer = COUCHE
	rb.collision_mask = 1 | 2 | 4 | 8 | 16
	rb.mass = 18.0 * taille * taille * taille / 0.5
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3.ONE * taille
	f.shape = b
	rb.add_child(f)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * taille
	m.mesh = bm
	m.material_override = mat_tex("bark", Color(1.0, 0.78, 0.55), 1.4)
	rb.add_child(m)
	# cerclage métallique
	for i in 2:
		var c := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(taille * 1.02, taille * 0.08, taille * 1.02)
		c.mesh = cm
		c.position.y = (i - 0.5) * taille * 0.7
		var mm := StandardMaterial3D.new()
		mm.albedo_color = Color(0.2, 0.2, 0.22)
		mm.metallic = 0.9
		mm.roughness = 0.35
		c.material_override = mm
		rb.add_child(c)
	parent.add_child(rb)
	rb.global_position = pos
	rb.rotation.y = rot
	return rb


static func tonneau(parent: Node, pos: Vector3, couleur := Color(0.7, 0.12, 0.08), explosif := false) -> RigidBody3D:
	var rb := RigidBody3D.new()
	rb.collision_layer = COUCHE
	rb.collision_mask = 1 | 2 | 4 | 8 | 16
	rb.mass = 30.0
	var f := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = 0.32
	cs.height = 0.95
	f.shape = cs
	rb.add_child(f)
	var m := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.32
	cm.bottom_radius = 0.32
	cm.height = 0.95
	m.mesh = cm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = couleur
	mm.metallic = 0.6
	mm.roughness = 0.45
	m.material_override = mm
	rb.add_child(m)
	if explosif:
		var bande := MeshInstance3D.new()
		var bc := CylinderMesh.new()
		bc.top_radius = 0.325
		bc.bottom_radius = 0.325
		bc.height = 0.16
		bande.mesh = bc
		var bm := StandardMaterial3D.new()
		bm.albedo_color = Color(1.0, 0.8, 0.1)
		bm.emission_enabled = true
		bm.emission = Color(1.0, 0.6, 0.0)
		bm.emission_energy_multiplier = 0.4
		bande.material_override = bm
		rb.add_child(bande)
		rb.set_meta("explosif", true)
	parent.add_child(rb)
	rb.global_position = pos
	return rb


static func bloc(parent: Node, pos: Vector3, taille: Vector3, mat: Material, masse := 40.0) -> RigidBody3D:
	var rb := RigidBody3D.new()
	rb.collision_layer = COUCHE
	rb.collision_mask = 1 | 2 | 4 | 8 | 16
	rb.mass = masse
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = taille
	f.shape = b
	rb.add_child(f)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = taille
	m.mesh = bm
	m.material_override = mat
	rb.add_child(m)
	parent.add_child(rb)
	rb.global_position = pos
	rb.can_sleep = true
	rb.sleeping = true
	return rb


## Tour de briques empilées : s'écroule de façon réaliste quand on la touche.
static func tour(parent: Node, base: Vector3, etages := 8) -> void:
	var mat := mat_tex("bricks", Color(1, 1, 1), 1.0)
	for e in etages:
		for i in 2:
			var tourne := e % 2 == 1
			var off := (i - 0.5) * 0.62
			var p := base + Vector3(0 if tourne else off, 0.2 + e * 0.4, off if tourne else 0)
			var t := Vector3(1.24, 0.4, 0.6) if tourne else Vector3(0.6, 0.4, 1.24)
			bloc(parent, p, t, mat, 22.0)


## Vitre : se brise en éclats physiques quand une explosion ou un projectile la touche.
class Vitre extends RigidBody3D:
	var taille := Vector3(2.0, 2.4, 0.06)
	var cassee := false

	func casser(depuis: Vector3, force: float) -> void:
		if cassee:
			return
		cassee = true
		var mat := Objets.mat_verre()
		var nx := 5
		var ny := 6
		var parent := get_parent()
		var xf := global_transform
		for ix in nx:
			for iy in ny:
				var e := RigidBody3D.new()
				e.collision_layer = Objets.COUCHE
				e.collision_mask = 1 | 16
				e.mass = 0.6
				var s := Vector3(taille.x / nx * randf_range(0.6, 1.0), taille.y / ny * randf_range(0.6, 1.0), taille.z)
				var f := CollisionShape3D.new()
				var b := BoxShape3D.new()
				b.size = s
				f.shape = b
				e.add_child(f)
				var m := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = s
				m.mesh = bm
				m.material_override = mat
				e.add_child(m)
				parent.add_child(e)
				var local := Vector3((ix + 0.5) / nx - 0.5, (iy + 0.5) / ny - 0.5, 0) * Vector3(taille.x, taille.y, 0)
				e.global_transform = Transform3D(xf.basis.rotated(Vector3(randf(), randf(), randf()).normalized(), randf_range(-0.4, 0.4)), xf * local)
				var d := (e.global_position - depuis).normalized()
				e.linear_velocity = (d + Vector3.UP * 0.3) * force * randf_range(0.5, 1.2)
				e.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
				e.get_tree().create_timer(randf_range(5.0, 8.0)).timeout.connect(e.queue_free)
		queue_free()


static func mat_verre() -> StandardMaterial3D:
	if not _mats.has("verre"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.65, 0.85, 0.95, 0.28)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.metallic = 0.2
		m.roughness = 0.04
		m.metallic_specular = 1.0
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats["verre"] = m
	return _mats["verre"]


static func vitre(parent: Node, pos: Vector3, rot := 0.0) -> Vitre:
	var v := Vitre.new()
	v.collision_layer = COUCHE
	v.collision_mask = 1 | 16
	v.freeze = true
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = v.taille
	f.shape = b
	v.add_child(f)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = v.taille
	m.mesh = bm
	m.material_override = mat_verre()
	v.add_child(m)
	# cadre en béton
	var cad := mat_tex("concrete", Color(0.75, 0.75, 0.78), 1.0)
	for sx in [-1, 1]:
		var montant := MeshInstance3D.new()
		var mb := BoxMesh.new()
		mb.size = Vector3(0.18, v.taille.y + 0.3, 0.22)
		montant.mesh = mb
		montant.material_override = cad
		parent.add_child(montant)
		montant.global_position = pos + Vector3(cos(rot), 0, -sin(rot)) * sx * (v.taille.x * 0.5 + 0.09)
		montant.rotation.y = rot
	parent.add_child(v)
	v.global_position = pos
	v.rotation.y = rot
	return v
