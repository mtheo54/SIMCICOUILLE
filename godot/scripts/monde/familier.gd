class_name Familier
extends Node3D
## Compagnon 3D Blender qui suit le héros tout en douceur (sans jamais avancer/reculer brusquement) :
## Mini BB-26000 (Conducteur), Chat ailé doré (FURRY), Mini-Dragon (Samouraï/Combattant), Drone (autres).
## Ramasse automatiquement les gemmes d'XP proches (rayon 13 m).

var monde: Monde
var _classe := ""
var _corps: Node3D
var _t := 0.0
var _vel := Vector3.ZERO


func preparer(m: Monde) -> void:
	monde = m
	top_level = true
	_construire(m.heros.classe if m.heros else "aventurier")
	if m.heros:
		global_position = m.heros.global_position + Vector3(1.4, 1.9, 1.2)


func _construire(cl: String) -> void:
	if _classe == cl and is_instance_valid(_corps):
		return
	_classe = cl
	if is_instance_valid(_corps):
		_corps.queue_free()
	var chemin := "res://assets/monde/familier_drone.glb"
	var ech := 1.0
	match cl:
		"conducteur":
			chemin = "res://assets/monde/bb26000_corail.glb"
			ech = 0.052
		"furry":
			chemin = "res://assets/monde/familier_chat.glb"
			ech = 1.15
		"samourai":
			chemin = "res://assets/monde/familier_dragon.glb"
			ech = 1.25
		"combattant":
			chemin = "res://assets/monde/familier_lion.glb"
			ech = 1.18
		"floriste":
			chemin = "res://assets/monde/familier_abeille.glb"
			ech = 1.22
		"magicien":
			chemin = "res://assets/monde/familier_chouette.glb"
			ech = 1.15
		"hors_la_loi":
			chemin = "res://assets/monde/familier_corbeau.glb"
			ech = 1.20
	_corps = (load(chemin) as PackedScene).instantiate()
	_corps.scale = Vector3.ONE * ech
	Toon.appliquer(_corps, 0.008, false)
	add_child(_corps)


func _physics_process(dt: float) -> void:
	if monde == null or monde.heros == null or not is_instance_valid(monde.heros):
		return
	if monde.heros.classe != _classe:
		_construire(monde.heros.classe)
	_t += dt
	var h := monde.heros
	var hp := h.global_position + Vector3.UP * (1.85 + 0.14 * sin(_t * 3.2))
	var diff := hp - global_position
	var d_horiz := Vector2(diff.x, diff.z).length()
	if d_horiz > 38.0:
		global_position = hp + Vector3(1.6, 0.0, 1.4)
		_vel = Vector3.ZERO
		return
	# Suivi en laisse souple avec zone morte (1,6 m -> 2,4 m) : ne fait JAMAIS d'allers-retours quand le joueur tourne !
	var cible_v := Vector3.ZERO
	if d_horiz > 2.3:
		var dir_h := Vector3(diff.x, 0.0, diff.z) / d_horiz
		var vit := clampf((d_horiz - 1.8) * 3.8, 0.0, 26.0)
		cible_v = dir_h * vit
	elif d_horiz < 1.25 and d_horiz > 0.05:
		var dir_h := Vector3(diff.x, 0.0, diff.z) / d_horiz
		cible_v = -dir_h * 1.5
	cible_v.y = clampf((hp.y - global_position.y) * 4.5, -10.0, 10.0)
	_vel = _vel.lerp(cible_v, 1.0 - exp(-dt * 6.5))
	global_position += _vel * dt
	# Orientation fluide vers sa propre direction de vol (ou vers le joueur à l'arrêt)
	var v_h := Vector2(_vel.x, _vel.z)
	if v_h.length() > 0.45:
		rotation.y = lerp_angle(rotation.y, atan2(_vel.x, _vel.z), 1.0 - exp(-dt * 6.0))
	elif d_horiz > 0.2:
		rotation.y = lerp_angle(rotation.y, atan2(diff.x, diff.z), 1.0 - exp(-dt * 3.0))
	if is_instance_valid(_corps):
		_corps.rotation.z = sin(_t * 2.6) * 0.09
	# Collecte automatique des gemmes d'XP dans un rayon de 13 m
	if fmod(_t, 0.18) < dt:
		for g in get_tree().get_nodes_in_group("gemmes"):
			if g is Node3D and is_instance_valid(g):
				var gp: Vector3 = (g as Node3D).global_position
				var d := gp.distance_to(h.global_position)
				if d < 13.0 and d > 1.0:
					(g as Node3D).global_position = gp.lerp(h.global_position + Vector3.UP * 0.8, 0.38)
