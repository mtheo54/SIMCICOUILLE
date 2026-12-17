class_name CamRig
extends Node3D
## Caméra de city-builder : déplacement (ZQSD / WASD / flèches / clic molette ou bord d'écran),
## rotation (A/E ou clic droit glissé), zoom (molette), inclinaison (clic droit glissé vertical).
## Le mouvement est amorti pour rester doux.

var target := Vector3(0, Game.CITY_H, 120)
var yaw := 0.0
var pitch := deg_to_rad(-42.0)
var dist := 260.0
var world: Node3D

var _yaw := 0.0
var _pitch := pitch
var _dist := dist
var _pos := target
var _drag_rot := false
var _drag_pan := false
var cam: Camera3D

const LIMIT := 1450.0


func _ready() -> void:
	cam = Camera3D.new()
	cam.far = 7000.0
	cam.near = 0.3
	cam.fov = 50.0
	add_child(cam)
	_yaw = yaw
	_pos = target
	_apply()


func _unhandled_input(e: InputEvent) -> void:
	if not cam.current:
		return
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			dist = clampf(dist * 0.88, 12.0, 1400.0)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			dist = clampf(dist / 0.88, 12.0, 1400.0)
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_drag_rot = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			_drag_pan = mb.pressed
	elif e is InputEventMouseMotion:
		var mm := e as InputEventMouseMotion
		if _drag_rot:
			yaw -= mm.relative.x * 0.006
			pitch = clampf(pitch - mm.relative.y * 0.004, deg_to_rad(-88.0), deg_to_rad(-8.0))
		elif _drag_pan:
			var k := dist * 0.0016
			var right := Vector3(cos(yaw), 0, -sin(yaw))
			var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
			target -= right * mm.relative.x * k
			target += fwd * mm.relative.y * k


func _process(dt: float) -> void:
	if not cam.current:
		return
	var move := Vector2.ZERO
	if not _typing():
		if Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			move.y += 1
		if Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			move.y -= 1
		if Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			move.x -= 1
		if Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			move.x += 1
		if Input.is_physical_key_pressed(KEY_Q):
			yaw += dt * 1.4
		if Input.is_physical_key_pressed(KEY_E):
			yaw -= dt * 1.4
	if move != Vector2.ZERO:
		var speed := (60.0 + dist * 1.2) * (2.5 if Input.is_key_pressed(KEY_SHIFT) else 1.0)
		var right := Vector3(cos(yaw), 0, -sin(yaw))
		var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
		target += (right * move.x + fwd * move.y).normalized() * speed * dt
	target.x = clampf(target.x, -LIMIT, LIMIT)
	target.z = clampf(target.z, -LIMIT, LIMIT)
	if world and world.has_method("ground_height"):
		target.y = lerpf(target.y, maxf(world.ground_height(target.x, target.z), Game.CITY_H), 1.0 - exp(-dt * 6.0))
	var k := 1.0 - exp(-dt * 10.0)
	_pos = _pos.lerp(target, k)
	_yaw = lerp_angle(_yaw, yaw, k)
	_pitch = lerpf(_pitch, pitch, k)
	_dist = lerpf(_dist, dist, k)
	_apply()


func _apply() -> void:
	var b := Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, _pitch)
	cam.global_transform = Transform3D(b, _pos + b.z * _dist)
	# ne jamais passer sous le sol
	if world and world.has_method("ground_height"):
		var g: float = world.ground_height(cam.global_position.x, cam.global_position.z) + 3.0
		if cam.global_position.y < g:
			cam.global_position.y = g


func focus(p: Vector3, d := -1.0) -> void:
	target = p
	if d > 0.0:
		dist = d


func snap() -> void:
	_pos = target
	_yaw = yaw
	_pitch = pitch
	_dist = dist
	_apply()


func _typing() -> bool:
	var f := get_viewport().gui_get_focus_owner()
	return f is LineEdit or f is TextEdit
