class_name Familier
extends Node3D
## Compagnon flottant qui suit le héros : adapté à sa classe (Mini BB-26000, Chat doré, Mini-Dragon, Drone),
## ramasse automatiquement les gemmes d'XP proches (rayon 13 m) et éclaire autour de lui.

var monde: Monde
var _classe := ""
var _corps: Node3D
var _t := 0.0


func preparer(m: Monde) -> void:
	monde = m
	top_level = true
	_construire(m.heros.classe if m.heros else "aventurier")
	if m.heros:
		global_position = m.heros.global_position + Vector3(1.2, 1.9, -0.8)


func _construire(cl: String) -> void:
	if _classe == cl and is_instance_valid(_corps):
		return
	_classe = cl
	if is_instance_valid(_corps):
		_corps.queue_free()
	_corps = Node3D.new()
	add_child(_corps)
	var boite := func(t: Vector3, p: Vector3, col: Color, em := 0.0, rot := Vector3.ZERO) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = t
		mi.mesh = bm
		mi.position = p
		mi.rotation = rot
		var mat := StandardMaterial3D.new()
		mat.albedo_color = col
		if em > 0.0:
			mat.emission_enabled = true
			mat.emission = col
			mat.emission_energy_multiplier = em
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_corps.add_child(mi)
	var boule := func(r: float, p: Vector3, col: Color, em := 0.0) -> void:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = r
		sm.height = r * 2.0
		sm.radial_segments = 8
		sm.rings = 5
		mi.mesh = sm
		mi.position = p
		var mat := StandardMaterial3D.new()
		mat.albedo_color = col
		if em > 0.0:
			mat.emission_enabled = true
			mat.emission = col
			mat.emission_energy_multiplier = em
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_corps.add_child(mi)
	match cl:
		"conducteur":
			# Mini locomotive BB-26000 flottante !
			boite.call(Vector3(0.28, 0.24, 0.65), Vector3.ZERO, Color(0.58, 0.61, 0.66))
			boite.call(Vector3(0.30, 0.07, 0.66), Vector3(0, -0.02, 0), Color(0.98, 0.42, 0.08), 0.8)
			boite.call(Vector3(0.22, 0.09, 0.05), Vector3(0, 0.06, -0.33), Color(0.15, 0.25, 0.35))
			boite.call(Vector3(0.06, 0.06, 0.04), Vector3(-0.08, -0.06, -0.34), Color(1.0, 0.95, 0.7), 3.0)
			boite.call(Vector3(0.06, 0.06, 0.04), Vector3(0.08, -0.06, -0.34), Color(1.0, 0.95, 0.7), 3.0)
		"furry":
			# Petit chat volant doré
			boule.call(0.20, Vector3.ZERO, Color(1.0, 0.78, 0.32), 0.35)
			for sx: float in [-0.11, 0.11]:
				boite.call(Vector3(0.08, 0.14, 0.06), Vector3(sx, 0.20, 0), Color(1.0, 0.42, 0.7), 0.6, Vector3(0, 0, sx * -2.2))
				boite.call(Vector3(0.05, 0.05, 0.04), Vector3(sx * 0.6, 0.03, -0.19), Color(1.0, 0.2, 0.2), 2.5)
		"samourai", "combattant":
			# Mini-dragon flottant écarlate & or
			boite.call(Vector3(0.22, 0.18, 0.52), Vector3.ZERO, Color(0.85, 0.16, 0.16), 0.35)
			for sx: float in [-0.26, 0.26]:
				boite.call(Vector3(0.32, 0.04, 0.22), Vector3(sx, 0.06, 0), Color(1.0, 0.78, 0.24), 0.7, Vector3(0, 0, sx * 0.6))
			boite.call(Vector3(0.16, 0.14, 0.18), Vector3(0, 0.08, -0.32), Color(1.0, 0.82, 0.25), 0.5)
		_:
			# Drone lumineux aux couleurs de la classe
			var col := Color(Specialites.LISTE[cl].couleur) if Specialites.LISTE.has(cl) else Color(0.45, 0.85, 1.0)
			boule.call(0.17, Vector3.ZERO, Color(0.2, 0.22, 0.28))
			boule.call(0.09, Vector3(0, 0, -0.15), col, 2.8)
			var an := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.24
			tm.outer_radius = 0.29
			an.mesh = tm
			an.material_override = Vfx.mat_lumiere(col, 1.8)
			an.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_corps.add_child(an)


func _physics_process(dt: float) -> void:
	if monde == null or monde.heros == null or not is_instance_valid(monde.heros):
		return
	if monde.heros.classe != _classe:
		_construire(monde.heros.classe)
	_t += dt
	var h := monde.heros
	var droite := h.avant_monde().cross(Vector3.UP).normalized()
	var cible := h.global_position + droite * 1.15 - h.avant_monde() * 0.75 + Vector3.UP * (1.85 + 0.18 * sin(_t * 3.8))
	if global_position.distance_to(cible) > 35.0:
		global_position = cible
	else:
		global_position = global_position.lerp(cible, 1.0 - exp(-dt * 5.5))
	var av := h.avant_monde()
	if av.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(-av.x, -av.z), dt * 6.0)
	if is_instance_valid(_corps):
		_corps.rotation.z = sin(_t * 2.8) * 0.12
	# Aimante doucement les gemmes d'XP proches vers le héros (collecte auto !)
	if fmod(_t, 0.18) < dt:
		for g in get_tree().get_nodes_in_group("gemmes"):
			if g is Node3D and is_instance_valid(g):
				var gp: Vector3 = (g as Node3D).global_position
				var d := gp.distance_to(h.global_position)
				if d < 13.0 and d > 1.0:
					(g as Node3D).global_position = gp.lerp(h.global_position + Vector3.UP * 0.8, 0.38)
