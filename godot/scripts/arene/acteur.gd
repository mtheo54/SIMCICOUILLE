class_name Acteur
extends Heros
## Un corps animé comme celui du héros (mêmes gestes d'armes), mais mené par un boss : il ne lit ni clavier ni manette,
## ne pousse rien et ne bouge pas tout seul. Le boss lui donne sa vitesse et son regard ; il joue les gestes.

func installer(c: String) -> void:
	classe = c
	var muette := Camera3D.new()
	add_child(muette)
	preparer(null, muette)
	actif = false
	collision_layer = 0
	collision_mask = 0
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	set_process_unhandled_input(false)
	bras_cam.set_physics_process_internal(false)
	grappin.set_process(false)
	grappin.set_physics_process(false)
	remove_from_group("joueur")
	au_sol = true


## v : vitesse à l'échelle du héros ; cap : où il regarde
func vivre(dt: float, v: Vector3, cap: float, sol_: bool) -> void:
	_t += dt
	_anim_t += dt
	_regard_t = 0.0
	velocity = v
	_vitesse_plate = Vector2(v.x, v.z).length()
	_cap = cap
	_cap_vise = cap
	au_sol = sol_
	_animer(dt, Vector3.ZERO)


## Les tenues recolorées : couleurs = {bout de nom de matière: Color}, « * » pour le reste ; alpha < 1 : lumineux
func teindre(couleurs: Dictionary, contour := 0.0) -> void:
	for mi in corps.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(i)
			var nom := String(src.resource_name) if src else ""
			var c: Color = couleurs["*"]
			for k in couleurs:
				if k != "*" and nom.contains(k):
					c = couleurs[k]
					break
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(c, 1.0)
			mat.roughness = 0.75
			mat.rim_enabled = true
			mat.rim = 0.5
			if c.a < 1.0:
				mat.emission_enabled = true
				mat.emission = Color(c, 1.0)
				mat.emission_energy_multiplier = (1.0 - c.a) * 4.0
			if contour > 0.0:
				var b := StandardMaterial3D.new()
				b.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				b.albedo_color = Color(0.02, 0.02, 0.05)
				b.cull_mode = BaseMaterial3D.CULL_FRONT
				b.grow = true
				b.grow_amount = contour
				mat.next_pass = b
			m.set_surface_override_material(i, mat)


## Remplace ce qu'il tient par un autre objet (i : 0 main droite, 1 main gauche), pointé vers le haut quand le bras pend
func empoigner(i: int, n: Node3D) -> void:
	var os := "main_d" if i == 0 else "main_g"
	var ba := BoneAttachment3D.new()
	squelette.add_child(ba)
	ba.bone_name = os
	ba.add_child(n)
	n.transform = squelette.get_bone_global_rest(_idx[os]).affine_inverse() * Transform3D(Basis.IDENTITY, Vector3(-0.48 if i == 0 else 0.48, 0.8, 0.03))


func _process(_dt: float) -> void:
	pass


func _physics_process(_dt: float) -> void:
	pass


func _unhandled_input(_e: InputEvent) -> void:
	pass


func subir(_degats: float, _impulsion: Vector3, _propre := false) -> void:
	pass


func secouer(_f: float) -> void:
	pass


func reapparaitre() -> void:
	pass
