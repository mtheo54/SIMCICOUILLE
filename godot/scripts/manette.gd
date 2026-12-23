extends Node
## Autoload « Manette » : sait si le joueur tient la manette ou le clavier (les écrans affichent alors les bons
## boutons), cache la souris pendant qu'on joue à la manette, et déplace le curseur des écrans dessinés (Forge, fiche).

const DELAI := 0.34                     # avant que la direction tenue se répète
const CADENCE := 0.1

var _souris_cachee := false
var _dir := Vector2i.ZERO
var _attente := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Godot ne donne aucun bouton de manette à « valider » et « annuler » : sans ça, aucun menu ne répond
	for x in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var e := InputEventJoypadButton.new()
		e.button_index = x[1]
		e.device = -1
		InputMap.action_add_event(x[0], e)
	Input.joy_connection_changed.connect(func(pad: int, la: bool):
		if la:
			return
		if pad == Touches.pad:
			Touches.manette = false)


func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.5):
		Touches.manette = true
		Touches.pad = e.device
	elif e is InputEventKey or e is InputEventMouseButton or (e is InputEventMouseMotion and e.relative.length() > 3.0):
		Touches.manette = false


func _process(_dt: float) -> void:
	if Touches.manette and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		_souris_cachee = true
	elif not Touches.manette and _souris_cachee:
		_souris_cachee = false
		if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _lire() -> Vector2i:
	var p := Touches.pad
	var v := Vector2i(int(Input.is_joy_button_pressed(p, JOY_BUTTON_DPAD_RIGHT)) - int(Input.is_joy_button_pressed(p, JOY_BUTTON_DPAD_LEFT)),
		int(Input.is_joy_button_pressed(p, JOY_BUTTON_DPAD_DOWN)) - int(Input.is_joy_button_pressed(p, JOY_BUTTON_DPAD_UP)))
	var s := Vector2(Input.get_joy_axis(p, JOY_AXIS_LEFT_X), Input.get_joy_axis(p, JOY_AXIS_LEFT_Y))
	if v == Vector2i.ZERO and s.length() > 0.55:
		v = Vector2i(int(signf(s.x)), 0) if absf(s.x) > absf(s.y) else Vector2i(0, int(signf(s.y)))
	return v


## À l'ouverture d'un écran : la direction qui l'a ouvert ne compte pas
func oublier() -> void:
	_dir = _lire()
	_attente = 1.0


## Direction demandée cette image (croix ou stick gauche), répétée si on la tient ; dt en temps réel
func pas(dt: float) -> Vector2i:
	var v := _lire()
	if v == Vector2i.ZERO:
		_dir = v
		return v
	if v != _dir:
		_dir = v
		_attente = DELAI
		return v
	_attente -= dt
	if _attente <= 0.0:
		_attente = CADENCE
		return v
	return Vector2i.ZERO


## Le point le plus proche dans une direction, parmi des cases placées librement ; -1 : aucun
func voisin(de: Vector2, dir: Vector2i, points: Array) -> int:
	var d := Vector2(dir).normalized()
	var mieux := -1
	var score := INF
	for i in points.size():
		var v: Vector2 = points[i] - de
		var long := v.dot(d)
		if long < 6.0:
			continue
		var cote := absf(v.dot(d.orthogonal()))
		var s := long + cote * 2.4
		if s < score:
			score = s
			mieux = i
	return mieux
