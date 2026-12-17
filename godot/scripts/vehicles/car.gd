class_name Car
extends VehicleBody3D
## Voiture conduisible (modèles faits dans Blender par tools/blender/make_cars.py).
## Physique VehicleBody3D (Jolt) : 4 roues à suspension, direction à l'avant, propulsion selon le modèle.
## Peinture vernie, vitres teintées, phares qui éclairent, feux stop, feux de recul.
## Commandes (au volant) : Z/S accélérer / freiner-reculer, Q/D tourner, Espace frein à main, E sortir.

# longueur, largeur, essieux (fractions), rayon de roue, masse, puissance, transmission (0 traction, 1 propulsion, 2 intégrale)
const SPECS := {
	"citadine": {"L": 3.95, "W": 1.76, "wf": 0.16, "wr": 0.83, "r": 0.31, "mass": 1050.0, "power": 3300.0, "drive": 0, "speed": 44.0},
	"berline": {"L": 4.75, "W": 1.84, "wf": 0.17, "wr": 0.79, "r": 0.33, "mass": 1450.0, "power": 5200.0, "drive": 0, "speed": 58.0},
	"suv": {"L": 4.6, "W": 1.9, "wf": 0.17, "wr": 0.8, "r": 0.37, "mass": 1850.0, "power": 6500.0, "drive": 2, "speed": 52.0},
	"sportive": {"L": 4.45, "W": 1.92, "wf": 0.18, "wr": 0.78, "r": 0.34, "mass": 1350.0, "power": 9000.0, "drive": 1, "speed": 78.0},
	"utilitaire": {"L": 5.0, "W": 1.98, "wf": 0.15, "wr": 0.76, "r": 0.35, "mass": 2100.0, "power": 6200.0, "drive": 0, "speed": 42.0},
}
const COLORS := [Color("b3121b"), Color("0e2c5c"), Color("f2f2ee"), Color("161616"), Color("8f9499"), Color("3c4f3a"),
	Color("d9a520"), Color("2f6fb3"), Color("5a1c2e"), Color("c8c2b4"), Color("e36414"), Color("1f7a6d")]

static var _cache := {}

var kind := "berline"
var paint := Color.RED
var driving := false
var cam: Camera3D
var _cam_yaw := 0.0
var _brake_mat: StandardMaterial3D
var _reverse_lights: Array[SpotLight3D] = []
var _heads: Array[SpotLight3D] = []
var _steer := 0.0
var auto := 0.0        # accélérateur automatique (tests)


static func create(k: String, col: Color) -> Car:
	var c := Car.new()
	c.kind = k
	c.paint = col
	c._build()
	return c


static func _scene(path: String) -> PackedScene:
	if not _cache.has(path):
		_cache[path] = load(path)
	return _cache[path]


func _build() -> void:
	var s: Dictionary = SPECS[kind]
	mass = s.mass
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 0.45, 0.05)
	can_sleep = true
	# carrosserie
	var src := _scene("res://assets/vehicles/car_%s.glb" % kind).instantiate()
	var mesh: Mesh
	for mi in src.find_children("*", "MeshInstance3D", true, false):
		mesh = (mi as MeshInstance3D).mesh
	src.free()
	var body := MeshInstance3D.new()
	body.mesh = mesh
	add_child(body)
	for i in mesh.get_surface_count():
		var m := mesh.surface_get_material(i)
		var nm := m.resource_name if m else ""
		body.set_surface_override_material(i, _material(nm))
	# collision : enveloppe convexe de la carrosserie
	var shape := CollisionShape3D.new()
	if not _cache.has("shape:" + kind):
		_cache["shape:" + kind] = mesh.create_convex_shape(true, true)
	shape.shape = _cache["shape:" + kind]
	add_child(shape)
	body.visibility_range_end = 320.0
	body.visibility_range_end_margin = 20.0
	body.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	# roues
	var wsrc := _scene("res://assets/vehicles/wheel_%s.glb" % kind).instantiate()
	var wmesh: Mesh
	for mi in wsrc.find_children("*", "MeshInstance3D", true, false):
		wmesh = (mi as MeshInstance3D).mesh
	wsrc.free()
	var r: float = s.r
	var track: float = s.W * 0.5 - 0.13
	for front: bool in [true, false]:
		for side: float in [-1.0, 1.0]:
			var w := VehicleWheel3D.new()
			var u: float = s.wf if front else s.wr
			w.position = Vector3(side * track, r + 0.12, (0.5 - u) * float(s.L))
			w.wheel_radius = r
			w.wheel_rest_length = 0.14
			w.suspension_travel = 0.18
			w.suspension_stiffness = 38.0
			w.suspension_max_force = mass * 12.0
			w.damping_compression = 2.2
			w.damping_relaxation = 2.8
			w.wheel_friction_slip = 2.6 if front else 2.4
			w.wheel_roll_influence = 0.08
			w.use_as_steering = front
			var drv: int = s.drive
			w.use_as_traction = drv == 2 or (drv == 0 and front) or (drv == 1 and not front)
			var wm := MeshInstance3D.new()
			wm.mesh = wmesh
			for i in wmesh.get_surface_count():
				var m := wmesh.surface_get_material(i)
				wm.set_surface_override_material(i, _material(m.resource_name if m else ""))
			if side < 0:
				wm.rotation.y = PI       # la jante regarde vers l'extérieur
			wm.visibility_range_end = 160.0
			w.add_child(wm)
			add_child(w)
	# phares (éteints tant qu'on ne conduit pas)
	for side: float in [-1.0, 1.0]:
		var sl := SpotLight3D.new()
		sl.position = Vector3(side * float(s.W) * 0.33, 0.75, float(s.L) * 0.5 + 0.05)
		sl.rotation = Vector3(-0.06, 0, 0)
		sl.rotation.y = PI          # SpotLight éclaire vers -Z : on le retourne vers l'avant
		sl.spot_range = 45.0
		sl.spot_angle = 28.0
		sl.light_energy = 6.0
		sl.light_color = Color(1.0, 0.96, 0.88)
		sl.shadow_enabled = false
		sl.visible = false
		add_child(sl)
		_heads.append(sl)
		var rl := SpotLight3D.new()
		rl.position = Vector3(side * float(s.W) * 0.3, 0.7, -float(s.L) * 0.5 - 0.05)
		rl.spot_range = 8.0
		rl.spot_angle = 45.0
		rl.light_energy = 1.5
		rl.visible = false
		add_child(rl)
		_reverse_lights.append(rl)


func _material(nm: String) -> Material:
	var key := nm + "|" + paint.to_html() if nm == "paint" else nm
	if _cache.has("mat:" + key) and nm != "light_rear":
		return _cache["mat:" + key]
	var m := StandardMaterial3D.new()
	match nm:
		"paint":
			# peinture métallisée + vernis : reflets nets par-dessus une couleur pailletée
			m.albedo_color = paint
			m.metallic = 0.55
			m.roughness = 0.38
			m.clearcoat_enabled = true
			m.clearcoat = 1.0
			m.clearcoat_roughness = 0.04
			m.metallic_specular = 0.6
		"glass":
			m.albedo_color = Color(0.03, 0.045, 0.05, 0.55)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
			m.metallic = 0.0
			m.roughness = 0.02
			m.metallic_specular = 1.0
		"chrome":
			m.albedo_color = Color(0.92, 0.92, 0.93)
			m.metallic = 1.0
			m.roughness = 0.1
		"plastic", "interior":
			m.albedo_color = Color(0.035, 0.035, 0.04)
			m.roughness = 0.7
		"grille":
			m.albedo_color = Color(0.02, 0.02, 0.025)
			m.metallic = 0.4
			m.roughness = 0.35
		"seat":
			m.albedo_color = Color(0.09, 0.08, 0.075)
			m.roughness = 0.8
		"light_front":
			m.albedo_color = Color(0.9, 0.92, 0.95)
			m.metallic = 0.6
			m.roughness = 0.05
			m.emission_enabled = true
			m.emission = Color(1.0, 0.95, 0.85)
			m.emission_energy_multiplier = 0.4
		"light_rear":
			m.albedo_color = Color(0.45, 0.02, 0.02)
			m.roughness = 0.1
			m.emission_enabled = true
			m.emission = Color(1.0, 0.04, 0.02)
			m.emission_energy_multiplier = 0.6
			_brake_mat = m
			return m
		"light_amber":
			m.albedo_color = Color(0.95, 0.5, 0.05)
			m.roughness = 0.08
			m.emission_enabled = true
			m.emission = Color(1.0, 0.45, 0.0)
			m.emission_energy_multiplier = 0.15
		"plate":
			m.albedo_color = Color(0.93, 0.93, 0.9)
			m.roughness = 0.35
		"tire":
			m.albedo_color = Color(0.03, 0.03, 0.03)
			m.roughness = 0.88
		"rim":
			m.albedo_color = Color(0.72, 0.73, 0.75)
			m.metallic = 0.95
			m.roughness = 0.22
		"disc":
			m.albedo_color = Color(0.38, 0.37, 0.36)
			m.metallic = 0.9
			m.roughness = 0.5
		"caliper":
			m.albedo_color = Color(0.65, 0.06, 0.03)
			m.roughness = 0.35
		_:
			m.albedo_color = Color(0.5, 0.5, 0.5)
	_cache["mat:" + key] = m
	return m


func set_driving(on: bool) -> void:
	driving = on
	if cam == null:
		# caméra de poursuite, créée seulement au volant (une caméra ajoutée devient sinon la caméra active)
		cam = Camera3D.new()
		cam.fov = 68.0
		cam.near = 0.1
		cam.far = 6000.0
		cam.top_level = true
		add_child(cam)
	cam.current = on
	for h in _heads:
		h.visible = on
	if on:
		freeze = false
		sleeping = false
		_cam_yaw = rotation.y
		cam.global_position = global_position + global_basis.z * -7.0 + Vector3.UP * 2.6
	else:
		engine_force = 0.0
		brake = 8.0


func _physics_process(dt: float) -> void:
	if not driving:
		return
	var s: Dictionary = SPECS[kind]
	var throttle := 0.0
	var steer_in := 0.0
	throttle = auto
	if Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		throttle += 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		throttle -= 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		steer_in += 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		steer_in -= 1.0
	var fwd_speed := linear_velocity.dot(global_basis.z)
	var speed := linear_velocity.length()
	# direction : moins de braquage à haute vitesse, retour progressif
	var max_steer := lerpf(0.6, 0.14, clampf(speed / 40.0, 0.0, 1.0))
	_steer = move_toward(_steer, steer_in * max_steer, dt * 2.2)
	steering = _steer
	var braking := false
	if throttle > 0.0:
		if fwd_speed < -0.5:
			brake = 30.0
			engine_force = 0.0
			braking = true
		else:
			brake = 0.0
			engine_force = float(s.power) * throttle * clampf(1.0 - fwd_speed / float(s.speed), 0.0, 1.0)
	elif throttle < 0.0:
		if fwd_speed > 0.5:
			brake = 30.0
			engine_force = 0.0
			braking = true
		else:
			brake = 0.0
			engine_force = -float(s.power) * 0.5 * clampf(1.0 + fwd_speed / 12.0, 0.0, 1.0)
	else:
		engine_force = 0.0
		brake = 1.2
	if Input.is_key_pressed(KEY_SPACE):
		brake = 45.0
		braking = true
	if _brake_mat:
		_brake_mat.emission_energy_multiplier = 4.0 if braking else 0.6
	for rl in _reverse_lights:
		rl.visible = fwd_speed < -0.3 and throttle < 0.0
	# caméra : derrière la voiture, s'écarte avec la vitesse
	_cam_yaw = lerp_angle(_cam_yaw, rotation.y, 1.0 - exp(-dt * 3.0))
	var back := Vector3(sin(_cam_yaw), 0, cos(_cam_yaw))
	var dist := 5.4 + speed * 0.04
	var want := global_position - back * dist + Vector3.UP * (1.85 + speed * 0.008)
	cam.global_position = cam.global_position.lerp(want, 1.0 - exp(-dt * 8.0))
	cam.look_at(global_position + Vector3.UP * 1.1 + back * 2.0)
	cam.fov = lerpf(cam.fov, 66.0 + speed * 0.25, 1.0 - exp(-dt * 2.0))
