class_name Touches
extends RefCounted
## Toutes les commandes du jeu, modifiables dans les paramètres (clavier et souris) et jouables à la manette.
## Une touche est un entier : code physique du clavier (positif) ou bouton de souris (négatif).

const M_G := -MOUSE_BUTTON_LEFT
const M_D := -MOUSE_BUTTON_RIGHT
const M_BAS := -MOUSE_BUTTON_WHEEL_DOWN
const M_HAUT := -MOUSE_BUTTON_WHEEL_UP

## [identifiant, nom, touche, bouton de manette (100 + axe pour une gâchette, -1 : aucun)]
const ACTIONS := [
	["avancer", "Avancer", KEY_W, -1], ["reculer", "Reculer", KEY_S, -1], ["gauche", "Aller à gauche", KEY_A, -1], ["droite", "Aller à droite", KEY_D, -1],
	["saut", "Sauter, double saut", KEY_SPACE, JOY_BUTTON_A], ["dash", "Dash", KEY_SHIFT, JOY_BUTTON_X], ["glisse", "Glissade, écrasement", KEY_C, JOY_BUTTON_B],
	["skate", "Skate : monter, descendre", KEY_F, JOY_BUTTON_LEFT_STICK], ["grappin", "Grappin", KEY_Q, JOY_BUTTON_RIGHT_STICK],
	["sort", "Lancer le sort", M_G, 100 + JOY_AXIS_TRIGGER_RIGHT], ["arme", "Coup d'arme", M_D, 100 + JOY_AXIS_TRIGGER_LEFT],
	["sort_suivant", "Sort suivant", M_BAS, JOY_BUTTON_RIGHT_SHOULDER], ["sort_precedent", "Sort précédent", M_HAUT, JOY_BUTTON_LEFT_SHOULDER],
	["sort1", "Sort 1", KEY_1, -1], ["sort2", "Sort 2", KEY_2, -1], ["sort3", "Sort 3", KEY_3, -1], ["sort4", "Sort 4", KEY_4, -1], ["sort5", "Sort 5", KEY_5, -1], ["sort6", "Sort 6", KEY_6, -1],
	["classes", "Échanger les deux classes", KEY_K, JOY_BUTTON_DPAD_LEFT], ["forge", "Forge de sorts", KEY_TAB, JOY_BUTTON_DPAD_UP], ["fiche", "Fiche du héros", KEY_I, JOY_BUTTON_DPAD_RIGHT],
	["agir", "Lire, agir", KEY_E, JOY_BUTTON_Y], ["veilleuse", "Veilleuse (lanterne)", KEY_V, -1], ["journal", "Journal de quêtes", KEY_J, JOY_BUTTON_DPAD_DOWN],
	["carte", "Carte", KEY_M, JOY_BUTTON_BACK], ["libre", "Caméra libre", KEY_F1, -1],
]
const SOURIS := {1: "CLIC GAUCHE", 2: "CLIC DROIT", 3: "CLIC MOLETTE", 4: "MOLETTE HAUT", 5: "MOLETTE BAS", 8: "SOURIS 4", 9: "SOURIS 5"}

static var _t := {}                     # identifiant → touche
static var _m := {}                     # identifiant → bouton de manette
static var _ev := 0
static var _ev_actions := {}
static var _gachettes := {}


static func remettre() -> void:
	for a in ACTIONS:
		_t[a[0]] = a[2]
		_m[a[0]] = a[3]


static func charger(cf: ConfigFile) -> void:
	remettre()
	for a in ACTIONS:
		_t[a[0]] = int(cf.get_value("touches", a[0], a[2]))


static func sauver(cf: ConfigFile) -> void:
	for a in ACTIONS:
		if _t.get(a[0], a[2]) != a[2]:
			cf.set_value("touches", a[0], _t[a[0]])


static func de(id: String) -> int:
	if _t.is_empty():
		remettre()
	return _t[id]


## Nouvelle touche ; si une autre action l'utilisait déjà, les deux s'échangent. Renvoie cette autre action.
static func changer(id: String, code: int) -> String:
	var ancien := de(id)
	var autre := ""
	for k in _t:
		if k != id and _t[k] == code:
			_t[k] = ancien
			autre = k
	_t[id] = code
	return autre


static func nom_code(code: int) -> String:
	if code < 0:
		return SOURIS.get(-code, "SOURIS %d" % -code)
	match code:
		KEY_SPACE:
			return "ESPACE"
		KEY_SHIFT:
			return "MAJ"
		KEY_CTRL:
			return "CTRL"
		KEY_ESCAPE:
			return "ÉCHAP"
	# sur un clavier français, la touche physique W s'appelle Z
	var k := code
	if DisplayServer.get_name() != "headless":
		k = DisplayServer.keyboard_get_label_from_physical(code)
		if k == 0:
			k = code
	return OS.get_keycode_string(k).to_upper()


static func nom(id: String) -> String:
	return nom_code(de(id))


## Actions déclenchées par cet événement : {identifiant: vrai si on appuie, faux si on relâche}
static func _actions(e: InputEvent) -> Dictionary:
	if e.get_instance_id() == _ev:
		return _ev_actions
	if _t.is_empty():
		remettre()
	_ev = e.get_instance_id()
	_ev_actions = {}
	if e is InputEventKey and not e.echo:
		for k in _t:
			if _t[k] == e.physical_keycode:
				_ev_actions[k] = e.pressed
	elif e is InputEventMouseButton:
		for k in _t:
			if _t[k] == -e.button_index:
				_ev_actions[k] = e.pressed
	elif e is InputEventJoypadButton:
		for k in _m:
			if _m[k] == e.button_index:
				_ev_actions[k] = e.pressed
	elif e is InputEventJoypadMotion and e.axis >= JOY_AXIS_TRIGGER_LEFT:
		var bas: bool = e.axis_value > 0.45
		if _gachettes.get(e.axis, false) != bas:
			_gachettes[e.axis] = bas
			for k in _m:
				if _m[k] == 100 + e.axis:
					_ev_actions[k] = bas
	return _ev_actions


static func appui(e: InputEvent, id: String) -> bool:
	return _actions(e).get(id, false)


static func relache(e: InputEvent, id: String) -> bool:
	return _actions(e).get(id, true) == false


static func tenu(id: String) -> bool:
	var c := de(id)
	if c > 0 and Input.is_physical_key_pressed(c):
		return true
	if c < 0 and Input.is_mouse_button_pressed(-c):
		return true
	var b: int = _m.get(id, -1)
	return b >= 0 and b < 100 and Input.is_joy_button_pressed(0, b)


static func _stick(x: int, y: int) -> Vector2:
	var v := Vector2(Input.get_joy_axis(0, x), Input.get_joy_axis(0, y))
	var l := v.length()
	return v / l * minf((l - 0.18) / 0.8, 1.0) if l > 0.18 else Vector2.ZERO


## Déplacement voulu : x à droite, y en avant (clavier, flèches ou stick gauche)
static func marche() -> Vector2:
	var s := _stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	var v := Vector2(s.x, -s.y)
	v.y += float(tenu("avancer") or Input.is_key_pressed(KEY_UP)) - float(tenu("reculer") or Input.is_key_pressed(KEY_DOWN))
	v.x += float(tenu("droite") or Input.is_key_pressed(KEY_RIGHT)) - float(tenu("gauche") or Input.is_key_pressed(KEY_LEFT))
	return v.limit_length(1.0)


static func regard() -> Vector2:
	var s := _stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
	return s * s.length()                # fin près du centre, rapide au bord


static func vibrer(fort: float, duree: float) -> void:
	if Qualite.o.vibrations and fort > 0.05 and not Input.get_connected_joypads().is_empty():
		Input.start_joy_vibration(0, clampf(fort * 0.7, 0.0, 1.0), clampf(fort, 0.0, 1.0), duree)
