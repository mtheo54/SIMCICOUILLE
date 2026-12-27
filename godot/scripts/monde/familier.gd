class_name Familier
extends Node3D
## Compagnon 3D Blender qui suit le héros tout en douceur (sans jamais avancer/reculer brusquement) :
## Mini BB-26000 (Conducteur), Chat ailé doré (FURRY), Mini-Dragon (Samouraï/Combattant), Drone (autres).
## Ramasse automatiquement les gemmes d'XP proches (rayon 13 m) ; celui d'un ami en ligne ne fait que l'accompagner.

var monde: Monde
var maitre: Heros                        # celui qu'il suit : notre héros, ou celui d'un ami en ligne
var _classe := ""
var _corps: Node3D
var _ryu_segs: Array[Node3D] = []        # segments articulés du bébé dragon du Samouraï
var _t := 0.0
var _vel := Vector3.ZERO


func preparer(m: Monde) -> void:
	monde = m
	suivre(m.heros)


func suivre(h: Heros) -> void:
	maitre = h
	top_level = true
	_construire(h.classe if h else "aventurier")
	if h:
		global_position = h.global_position + Vector3(1.4, 1.9, 1.2)


func _construire(cl: String) -> void:
	if _classe == cl and (is_instance_valid(_corps) or not _ryu_segs.is_empty()):
		return
	_classe = cl
	if is_instance_valid(_corps):
		_corps.queue_free()
		_corps = null
	for s in _ryu_segs:
		if is_instance_valid(s):
			s.queue_free()
	_ryu_segs.clear()
	if cl == "samourai":
		# Bébé dragon serpentin articulé (inspiré de Kokuryū) : corps long, continu et sans trou autour du Samouraï !
		var pieces := [
			"familier_dragon_tete",
			"familier_dragon_seg",
			"familier_dragon_seg",
			"familier_dragon_patte",
			"familier_dragon_seg",
			"familier_dragon_seg",
			"familier_dragon_seg",
			"familier_dragon_seg",
			"familier_dragon_patte",
			"familier_dragon_seg",
			"familier_dragon_seg",
			"familier_dragon_seg",
			"familier_dragon_queue",
		]
		for i in pieces.size():
			var seg: Node3D = (load("res://assets/monde/%s.glb" % pieces[i]) as PackedScene).instantiate()
			seg.top_level = true
			if i == 0:
				seg.scale = Vector3.ONE * 0.72
			elif i == pieces.size() - 1:
				var eq := 0.44
				seg.scale = Vector3(eq, eq, eq * 1.25)
			else:
				var ech_s := maxf(0.60 - float(i - 1) * 0.022, 0.36)
				# Étire légèrement l'axe du dos (Z) pour que les écailles se fondent en un seul corps sinueux
				seg.scale = Vector3(ech_s, ech_s, ech_s * 1.48)
			Toon.appliquer(seg, 0.008, false)
			add_child(seg)
			if maitre:
				seg.global_position = maitre.global_position + Vector3(1.62, 1.6, float(i) * 0.14)
			_ryu_segs.append(seg)
		return
	var chemin := "res://assets/monde/familier_drone.glb"
	var ech := 1.0
	match cl:
		"conducteur":
			chemin = "res://assets/monde/bb26000_corail.glb"
			ech = 0.052
		"furry":
			chemin = "res://assets/monde/familier_chat.glb"
			ech = 1.15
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
	if monde:
		maitre = monde.heros
	if not is_instance_valid(maitre) or (monde == null and not maitre.visible):
		return
	var h := maitre
	if h.classe != _classe:
		_construire(h.classe)
	_t += dt
	if not _ryu_segs.is_empty():
		_maj_ryu(dt, h.global_position)
		return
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
		_ramasser_gemmes(h.global_position)


func _maj_ryu(dt: float, hp: Vector3) -> void:
	# Orbite serpentante 3D fluide autour du Samouraï (la tête mène, chaque segment suit en continu sans jamais se détacher)
	var tete := _ryu_segs[0]
	if not is_instance_valid(tete):
		return
	var ang := _t * 1.45
	var r := 1.62 + 0.22 * sin(_t * 0.85)
	var cible := hp + Vector3(cos(ang) * r, 1.55 + 0.42 * sin(_t * 2.0), sin(ang) * r)
	var prev_p := tete.global_position
	if prev_p.distance_to(hp) > 34.0:
		for i in _ryu_segs.size():
			var s := _ryu_segs[i]
			if is_instance_valid(s):
				var a0 := ang - float(i) * 0.14
				s.global_position = hp + Vector3(cos(a0) * r, 1.55, sin(a0) * r)
		prev_p = tete.global_position
	tete.global_position = prev_p.lerp(cible, 1.0 - exp(-dt * 9.0))
	var d_t := (tete.global_position - prev_p)
	if d_t.length() > 0.004:
		tete.look_at(tete.global_position + d_t.normalized(), Vector3.UP)
		tete.rotate_object_local(Vector3.UP, PI)
	# Chaque segment épouse le précédent avec léger recouvrement proportionnel à son échelle (zéro vide !)
	for i in range(1, _ryu_segs.size()):
		var seg := _ryu_segs[i]
		var avant := _ryu_segs[i - 1]
		if not is_instance_valid(seg) or not is_instance_valid(avant):
			continue
		var esp := 0.20 if i == 1 else clampf(0.24 * seg.scale.z / 0.85, 0.12, 0.21)
		var diff := avant.global_position - seg.global_position
		var dist := diff.length()
		if dist > esp:
			seg.global_position += diff.normalized() * (dist - esp)
		if dist > 0.005:
			seg.look_at(avant.global_position, Vector3.UP)
			seg.rotate_object_local(Vector3.UP, PI)
	if fmod(_t, 0.18) < dt:
		_ramasser_gemmes(hp)


func _ramasser_gemmes(hp: Vector3) -> void:
	if monde == null:                        # les gemmes d'ici sont à nous, pas à l'ami
		return
	for g in get_tree().get_nodes_in_group("gemmes"):
		if g is Node3D and is_instance_valid(g):
			var gp: Vector3 = (g as Node3D).global_position
			var d := gp.distance_to(hp)
			if d < 13.0 and d > 1.0:
				(g as Node3D).global_position = gp.lerp(hp + Vector3.UP * 0.8, 0.38)
