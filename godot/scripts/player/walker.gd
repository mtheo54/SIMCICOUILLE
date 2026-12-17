class_name Walker
extends CharacterBody3D
## Le membre joué, à pied, en vue à la 3e personne (physique Jolt) :
## ZQSD / WASD pour marcher, Maj pour courir, Espace pour sauter, souris pour regarder.

const WALK := 1.9
const RUN := 5.6
const JUMP := 4.6

var human: Human
var cam: Camera3D
var _pivot: Node3D
var _arm: SpringArm3D
var _yaw := 0.0
var _pitch := -0.25
var _air := 0.0
var active := false
var _stride := 0.0          # distance parcourue depuis le dernier pas


func setup(look: Dictionary) -> void:
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.78
	shape.shape = cap
	shape.position.y = 0.89
	add_child(shape)
	floor_snap_length = 0.4
	floor_max_angle = deg_to_rad(50.0)
	human = Human.new()
	add_child(human)
	human.setup(look)
	_pivot = Node3D.new()
	_pivot.position.y = 1.55
	add_child(_pivot)
	_arm = SpringArm3D.new()
	_arm.spring_length = 4.2
	_arm.margin = 0.2
	var probe := SphereShape3D.new()
	probe.radius = 0.25
	_arm.shape = probe
	_arm.add_excluded_object(get_rid())
	_pivot.add_child(_arm)
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.near = 0.08
	cam.far = 6000.0
	_arm.add_child(cam)


func activate(on: bool) -> void:
	active = on
	cam.current = on
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE
	if on:
		_yaw = human.rotation.y + PI


func _unhandled_input(e: InputEvent) -> void:
	if not active:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw -= e.relative.x * 0.0035
		_pitch = clampf(_pitch - e.relative.y * 0.0035, -1.2, 0.6)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_arm.spring_length = clampf(_arm.spring_length - 0.4, 1.2, 9.0)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_arm.spring_length = clampf(_arm.spring_length + 0.4, 1.2, 9.0)


func _physics_process(dt: float) -> void:
	var g := ProjectSettings.get_setting("physics/3d/default_gravity", 9.8) as float
	var input := Vector2.ZERO
	if active:
		if Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			input.y += 1
		if Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			input.y -= 1
		if Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			input.x -= 1
		if Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			input.x += 1
	var running := Input.is_key_pressed(KEY_SHIFT)
	var fwd := Vector3(-sin(_yaw), 0, -cos(_yaw))
	var right := Vector3(cos(_yaw), 0, -sin(_yaw))
	var dir := (fwd * input.y + right * input.x)
	if dir.length() > 1.0:
		dir = dir.normalized()
	var speed := RUN if running else WALK
	var target := dir * speed
	var acc := 10.0 if is_on_floor() else 2.5
	velocity.x = move_toward(velocity.x, target.x, acc * speed * dt)
	velocity.z = move_toward(velocity.z, target.z, acc * speed * dt)
	if is_on_floor():
		if _air > 0.35:
			Sfx.play_at("land", global_position, 0.1)
		_air = 0.0
		if active and Input.is_key_pressed(KEY_SPACE):
			velocity.y = JUMP
			human.play("Jump_Start", 0.1)
	else:
		_air += dt
		velocity.y -= g * dt
	move_and_slide()
	# orientation : le personnage regarde là où il va
	var flat := Vector2(velocity.x, velocity.z)
	if flat.length() > 0.3:
		var want := atan2(velocity.x, velocity.z)
		human.rotation.y = lerp_angle(human.rotation.y, want, 1.0 - exp(-dt * 12.0))
	# animation selon la vitesse
	var v := flat.length()
	# pas : un bruit de gravier à chaque foulée (plus espacés et plus forts en courant)
	if is_on_floor() and v > 0.3:
		_stride += v * dt
		var foot := 1.45 if v > 3.2 else 0.72
		if _stride >= foot:
			_stride = 0.0
			Sfx.play_at("step", global_position, 0.12, 2.0 if v > 3.2 else 0.0)
	else:
		_stride = 0.6
	if not is_on_floor() and _air > 0.15:
		human.play("Jump_Loop", 0.2)
	elif v > 3.2:
		human.play("Sprint_Loop", 0.2, clampf(v / 5.6, 0.7, 1.3))
	elif v > 0.3:
		human.play("Walk_Loop", 0.2, clampf(v / 1.9, 0.6, 1.5))
	else:
		human.play("Idle_Loop", 0.3)
	_pivot.rotation = Vector3(_pitch, _yaw, 0)
	# caméra collée au personnage (mur juste derrière) : on le cache pour ne pas voir l'intérieur de sa tête
	human.visible = _arm.get_hit_length() > 0.9
	# filet de sécurité : jamais sous le sol
	if global_position.y < -50.0:
		global_position.y = Game.CITY_H + 5.0
		velocity = Vector3.ZERO
