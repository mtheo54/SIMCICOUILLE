class_name Combattant
extends CharacterBody3D
## Le joueur de l'arène (physique Jolt), vue à la 3e personne par-dessus l'épaule.
## ZQSD / WASD bouger, Maj courir, Espace sauter, A (Q en AZERTY) esquive, clic droit lancer le sort,
## 1 à 6 choisir le sort, + / − changer son niveau, clic gauche coup d'épée, molette zoom.

signal change

const MARCHE := 2.2
const COURSE := 6.4
const SAUT := 5.2
const COUCHE := 2
const PV_MAX := 100.0

var human: Human
var cam: Camera3D
var sorts: Sorts
var arene: Node3D
var pivot: Node3D
var bras: SpringArm3D
var yaw := 0.0
var pitch := -0.18
var actif := true

var pv := PV_MAX
var choix := 0
var niveaux: Array[int] = []
var surcharge := 0.0          # 0 à 100 : à 100, surchauffe
var bloque := 0.0             # sorts bloqués (surchauffe)
var epuise := 0.0             # après un sort de niveau 8+ : lent et sans esquive
var incante := 0.0            # temps d'incantation restant
var incante_total := 0.0
var _sort_en_cours := {}
var _etourdi := 0.0
var _esquive := 0.0
var _recharge_esquive := 0.0
var _coup := 0.0
var _air := 0.0
var _poussee := Vector3.ZERO
var _anneau: MeshInstance3D
var _epee: Node3D


func setup(look: Dictionary) -> void:
	collision_layer = COUCHE
	collision_mask = 1 | 4 | 16
	var forme := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.78
	forme.shape = cap
	forme.position.y = 0.89
	add_child(forme)
	floor_snap_length = 0.4
	human = Human.new()
	add_child(human)
	human.setup(look)
	pivot = Node3D.new()
	pivot.position.y = 1.6
	add_child(pivot)
	bras = SpringArm3D.new()
	bras.spring_length = 4.0
	bras.margin = 0.2
	bras.position.x = 0.55          # par-dessus l'épaule droite
	var sonde := SphereShape3D.new()
	sonde.radius = 0.2
	bras.shape = sonde
	bras.collision_mask = 1
	bras.add_excluded_object(get_rid())
	pivot.add_child(bras)
	cam = Camera3D.new()
	cam.fov = 64.0
	cam.near = 0.08
	cam.far = 800.0
	bras.add_child(cam)
	for s in Sorts.LISTE:
		niveaux.append(int(s.niveau))
	_anneau = _faire_anneau()
	_epee = _attacher_epee()


func _faire_anneau() -> MeshInstance3D:
	# cercle d'incantation au sol (se remplit pendant l'incantation)
	var m := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.85
	t.outer_radius = 1.0
	t.rings = 48
	m.mesh = t
	m.material_override = Vfx.mat_lumiere(Color(2, 1.2, 0.4))
	m.scale = Vector3(1, 0.02, 1)
	m.position.y = 0.05
	m.visible = false
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func _attacher_epee() -> Node3D:
	if human.skeleton == null or human.skeleton.find_bone("hand_r") < 0:
		return null
	var att := BoneAttachment3D.new()
	att.bone_name = "hand_r"
	human.skeleton.add_child(att)
	var ps := load("res://assets/weapons/epee_fournaise.glb") as PackedScene
	if ps == null:
		return null
	var e: Node3D = ps.instantiate()
	att.add_child(e)
	# l'épée est modélisée lame vers +Y : on la met dans le poing, lame vers l'avant
	e.rotation_degrees = Vector3(0, 0, -90)
	e.position = Vector3(0.0, 0.08, 0.02)
	var aabb := AABB()
	for mi in e.find_children("*", "MeshInstance3D", true, false):
		aabb = aabb.merge((mi as MeshInstance3D).get_aabb())
	var longueur := maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
	if longueur > 0.01:
		e.scale = Vector3.ONE * (1.05 / longueur)
	return e


func sort_actuel() -> Dictionary:
	return Sorts.LISTE[choix]


func niveau() -> int:
	return niveaux[choix]


## Ce que voit le viseur : rayon depuis la caméra (objets, personnages, sol).
func visee() -> Dictionary:
	var vp := get_viewport().get_visible_rect().size
	var o := cam.project_ray_origin(vp * 0.5)
	var d := cam.project_ray_normal(vp * 0.5)
	var q := PhysicsRayQueryParameters3D.create(o, o + d * 120.0, 1 | 4 | 8 | 16, [get_rid()])
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty():
		return {"point": o + d * 60.0, "normale": Vector3.UP, "collider": null, "dir": d}
	return {"point": h.position, "normale": h.normal, "collider": h.collider, "dir": d}


func _unhandled_input(e: InputEvent) -> void:
	if not actif:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= e.relative.x * 0.0032
		pitch = clampf(pitch - e.relative.y * 0.0032, -1.2, 0.7)
	elif e is InputEventMouseButton and e.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return
		match e.button_index:
			MOUSE_BUTTON_RIGHT:
				lancer()
			MOUSE_BUTTON_LEFT:
				frapper()
			MOUSE_BUTTON_WHEEL_UP:
				bras.spring_length = clampf(bras.spring_length - 0.4, 1.6, 9.0)
			MOUSE_BUTTON_WHEEL_DOWN:
				bras.spring_length = clampf(bras.spring_length + 0.4, 1.6, 9.0)
	elif e is InputEventKey and e.pressed and not e.echo:
		var k: int = e.physical_keycode
		if k >= KEY_1 and k <= KEY_6:
			choisir(k - KEY_1)
		elif k == KEY_EQUAL or k == KEY_KP_ADD:
			regler_niveau(1)
		elif k == KEY_MINUS or k == KEY_KP_SUBTRACT:
			regler_niveau(-1)
		elif k == KEY_Q:
			esquiver()
		elif k == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func choisir(i: int) -> void:
	choix = clampi(i, 0, Sorts.LISTE.size() - 1)
	change.emit()


func regler_niveau(d: int) -> void:
	niveaux[choix] = clampi(niveaux[choix] + d, 1, 10)
	change.emit()


## Lancer le sort choisi : incantation d'abord (sorts de niveau 3+), puis effets et contreparties.
func lancer() -> void:
	if incante > 0.0 or _etourdi > 0.0:
		return
	if bloque > 0.0:
		if arene:
			arene.message("Surchauffe : sorts bloqués", Color(1, 0.3, 0.2))
		return
	var niv := niveau()
	var c := Sorts.contreparties(niv)
	_sort_en_cours = {"id": sort_actuel().id, "niv": niv, "c": c}
	incante_total = c.incantation
	incante = c.incantation
	human.play("Spell_Simple_Enter" if incante > 0.0 else "Spell_Simple_Shoot", 0.1)
	if incante <= 0.0:
		_declencher()
	else:
		_anneau.visible = true
		_anneau.material_override.albedo_color = Color(sort_actuel().couleur * 1.3, 0.8)


func _declencher() -> void:
	var s := _sort_en_cours
	var c: Dictionary = s.c
	var v := visee()
	var main := human.skeleton.get_bone_global_pose(human.skeleton.find_bone("hand_r")) if human.skeleton else Transform3D()
	var depart := human.skeleton.global_transform * main.origin if human.skeleton else global_position + Vector3.UP * 1.4
	var dir: Vector3 = (v.point - depart).normalized()
	human.rotation.y = atan2(dir.x, dir.z)
	human.play("Spell_Simple_Shoot", 0.05, 1.3)
	sorts.lancer(s.id, s.niv, depart + dir * 0.4, dir, v.point, v.collider)
	_anneau.visible = false
	# la répartie
	surcharge += c.surcharge
	if c.sang > 0.0:
		subir(PV_MAX * c.sang, Vector3.ZERO, true)
	if c.epuisement > 0.0:
		epuise = c.epuisement
	if surcharge >= 100.0:
		surcharge = 0.0
		bloque = 3.0
		_etourdi = 1.2
		subir(15.0, Vector3.ZERO, true)
		Vfx.gerbe(sorts, global_position + Vector3.UP, "magie", 60, 1.4, Color(1, 0.2, 0.1))
		if arene:
			arene.message("SURCHAUFFE !", Color(1, 0.25, 0.15))
	change.emit()


func frapper() -> void:
	if _coup > 0.0 or _etourdi > 0.0 or incante > 0.0:
		return
	_coup = 0.6
	human.play("Sword_Attack", 0.05, 1.4)
	get_tree().create_timer(0.22).timeout.connect(func():
		var avant := Vector3(sin(human.rotation.y), 0, cos(human.rotation.y))
		var centre := global_position + Vector3.UP + avant * 1.2
		var touche := false
		for c in sorts.dans_sphere(centre, 1.0):
			if c is Cible:
				(c as Cible).subir(24.0, (avant + Vector3.UP * 0.35) * 6.5, centre)
				touche = true
			elif c is RigidBody3D:
				(c as RigidBody3D).apply_impulse(avant * 6.0 * (c as RigidBody3D).mass)
		if touche:
			Vfx.gerbe(sorts, centre, "etincelles", 30, 0.8)
			if arene:
				arene.hitstop(0.07))


func esquiver() -> void:
	if _recharge_esquive > 0.0 or epuise > 0.0 or not is_on_floor():
		return
	var d := Vector3(velocity.x, 0, velocity.z)
	if d.length() < 0.5:
		d = Vector3(sin(human.rotation.y), 0, cos(human.rotation.y))
	_poussee = d.normalized() * 13.0
	_esquive = 0.35
	_recharge_esquive = 0.8
	human.play("Roll", 0.05, 1.5)
	Vfx.gerbe(sorts, global_position + Vector3.UP * 0.2, "poussiere", 16, 0.6)


func subir(degats: float, impulsion: Vector3, propre := false) -> void:
	if _esquive > 0.0 and not propre:
		return
	pv = maxf(pv - degats, 1.0 if propre else 0.0)
	_poussee += impulsion
	if not propre and degats > 0.0:
		human.play("Hit_Chest", 0.05)
		_etourdi = 0.3
	if pv <= 0.0:
		pv = PV_MAX
		global_position = Vector3(0, 1, 10)
		if arene:
			arene.message("K.O. — retour au départ", Color(1, 0.4, 0.3))
	change.emit()


func attirer(v: Vector3) -> void:
	_poussee += v


func _physics_process(dt: float) -> void:
	var g := 9.8
	bloque = maxf(bloque - dt, 0.0)
	epuise = maxf(epuise - dt, 0.0)
	_etourdi = maxf(_etourdi - dt, 0.0)
	_esquive = maxf(_esquive - dt, 0.0)
	_recharge_esquive = maxf(_recharge_esquive - dt, 0.0)
	_coup = maxf(_coup - dt, 0.0)
	surcharge = maxf(surcharge - dt * 6.0, 0.0)
	pv = minf(pv + dt * 2.0, PV_MAX)
	if incante > 0.0:
		incante -= dt
		var t := 1.0 - incante / maxf(incante_total, 0.01)
		_anneau.scale = Vector3(0.4 + t * 1.2, 0.02, 0.4 + t * 1.2)
		_anneau.rotation.y += dt * 4.0
		human.play("Spell_Simple_Idle", 0.15)
		if incante <= 0.0:
			_declencher()
	var entree := Vector2.ZERO
	if actif and _etourdi <= 0.0:
		if Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			entree.y += 1
		if Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			entree.y -= 1
		if Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			entree.x -= 1
		if Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			entree.x += 1
	var avant := Vector3(-sin(yaw), 0, -cos(yaw))
	var droite := Vector3(cos(yaw), 0, -sin(yaw))
	var dir := avant * entree.y + droite * entree.x
	if dir.length() > 1.0:
		dir = dir.normalized()
	var vmax := COURSE if Input.is_key_pressed(KEY_SHIFT) and epuise <= 0.0 else MARCHE
	if incante > 0.0:
		vmax *= 0.35
	if epuise > 0.0:
		vmax *= 0.6
	var but := dir * vmax + _poussee
	_poussee = _poussee.move_toward(Vector3.ZERO, dt * (30.0 if _esquive > 0.0 else 12.0))
	var acc := 10.0 if is_on_floor() else 2.5
	velocity.x = move_toward(velocity.x, but.x, acc * maxf(vmax, but.length()) * dt)
	velocity.z = move_toward(velocity.z, but.z, acc * maxf(vmax, but.length()) * dt)
	if is_on_floor():
		_air = 0.0
		if actif and Input.is_key_pressed(KEY_SPACE) and epuise <= 0.0:
			velocity.y = SAUT
			human.play("Jump_Start", 0.1)
	else:
		_air += dt
		velocity.y -= g * dt
	move_and_slide()
	var plat := Vector2(velocity.x, velocity.z)
	var vit := plat.length()
	# en incantation ou en visée, le personnage regarde où vise la caméra ; sinon là où il va
	if incante > 0.0:
		human.rotation.y = lerp_angle(human.rotation.y, yaw + PI, 1.0 - exp(-dt * 14.0))
	elif vit > 0.3 and _esquive <= 0.0:
		human.rotation.y = lerp_angle(human.rotation.y, atan2(velocity.x, velocity.z), 1.0 - exp(-dt * 12.0))
	if _esquive > 0.0 or _coup > 0.0 or incante > 0.0 or _etourdi > 0.0:
		pass
	elif not is_on_floor() and _air > 0.15:
		human.play("Jump", 0.2)
	elif vit > 3.2:
		human.play("Sprint", 0.2, clampf(vit / COURSE, 0.7, 1.3))
	elif vit > 0.3:
		human.play("Jog_Fwd" if vit > 2.0 else "Walk", 0.2, clampf(vit / MARCHE, 0.6, 1.5))
	elif _coup <= 0.0:
		human.play("Sword_Idle", 0.3)
	pivot.rotation = Vector3(pitch, yaw, 0)
	human.visible = bras.get_hit_length() > 0.9
	if global_position.y < -30.0:
		global_position = Vector3(0, 2, 10)
		velocity = Vector3.ZERO
