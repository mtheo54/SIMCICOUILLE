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
	["sort", "Lancer le sort (sans magicien : frapper)", M_G, 100 + JOY_AXIS_TRIGGER_RIGHT], ["arme", "Coup d'arme (sans magicien : technique)", M_D, 100 + JOY_AXIS_TRIGGER_LEFT], ["parade", "Parer (tenir : garde)", KEY_R, JOY_BUTTON_LEFT_SHOULDER], ["technique", "Technique de l'arme", KEY_X, -1],
	["talent1", "Talent de la 1re classe", KEY_T, -1], ["talent2", "Talent de la 2de classe", KEY_G, -1], ["maitre", "Coup de maître (jauge pleine)", KEY_Z, -1],
	["sort_suivant", "Sort suivant", M_BAS, JOY_BUTTON_RIGHT_SHOULDER], ["sort_precedent", "Sort précédent", M_HAUT, JOY_BUTTON_DPAD_RIGHT],
	["sort1", "Sort 1", KEY_1, -1], ["sort2", "Sort 2", KEY_2, -1], ["sort3", "Sort 3", KEY_3, -1], ["sort4", "Sort 4", KEY_4, -1], ["sort5", "Sort 5", KEY_5, -1], ["sort6", "Sort 6", KEY_6, -1],
	["classes", "Échanger les deux classes", KEY_K, JOY_BUTTON_DPAD_LEFT], ["forge", "Forge de sorts", KEY_TAB, JOY_BUTTON_DPAD_UP], ["fiche", "Fiche du héros", KEY_I, -1],
	["agir", "Lire, agir", KEY_E, JOY_BUTTON_Y], ["veilleuse", "Veilleuse (lanterne)", KEY_V, -1], ["journal", "Journal de quêtes", KEY_J, JOY_BUTTON_DPAD_DOWN], ["livre", "Grand livre des formules", KEY_B, -1], ["clan", "Guilde et défis", KEY_O, -1],
	["synergie", "Fusion des deux classes", KEY_ALT, -1], ["emotes", "Emotes", KEY_Y, -1],
	["carte", "Carte", KEY_M, JOY_BUTTON_BACK], ["libre", "Caméra libre", KEY_F1, -1],
]
const SOURIS := {1: "CLIC GAUCHE", 2: "CLIC DROIT", 3: "CLIC MOLETTE", 4: "MOLETTE HAUT", 5: "MOLETTE BAS", 8: "SOURIS 4", 9: "SOURIS 5"}

static var _t := {}                     # identifiant → touche
static var _m := {}                     # identifiant → bouton de manette
static var manette := false              # le joueur tient-il la manette en ce moment ? (voir manette.gd)
static var pad := 0                      # numéro de cette manette
static var _ev := 0
static var _ev_actions := {}
static var _gachettes := {}


## Une touche se garde par sa place, sauf M, « carte » : on la cherche à la lettre. Sur un clavier français, la place du M américain est « , ».
static func defaut(a: Array) -> int:
	if a[0] == "carte" and DisplayServer.get_name() != "headless":
		for k in [KEY_M, KEY_SEMICOLON, KEY_COMMA, KEY_APOSTROPHE]:
			if DisplayServer.keyboard_get_keycode_from_physical(k) == KEY_M:
				return k
	return a[2]


static func remettre() -> void:
	for a in ACTIONS:
		_t[a[0]] = defaut(a)
		_m[a[0]] = a[3]


static func charger(cf: ConfigFile) -> void:
	remettre()
	for a in ACTIONS:
		_t[a[0]] = int(cf.get_value("touches", a[0], defaut(a)))
		_m[a[0]] = int(cf.get_value("manette", a[0], a[3]))


static func sauver(cf: ConfigFile) -> void:
	for a in ACTIONS:
		if _t.get(a[0], defaut(a)) != defaut(a):
			cf.set_value("touches", a[0], _t[a[0]])
		if _m.get(a[0], a[3]) != a[3]:
			cf.set_value("manette", a[0], _m[a[0]])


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


## Le même échange, pour les boutons de la manette
static func changer_bouton(id: String, b: int) -> String:
	de(id)
	var ancien: int = _m[id]
	var autre := ""
	for k in _m:
		if k != id and _m[k] == b:
			_m[k] = ancien
			autre = k
	_m[id] = b
	return autre


static func bouton(id: String) -> int:
	de(id)
	return _m[id]


## Se déplacer se fait toujours au stick gauche
static func au_stick(id: String) -> bool:
	return id in ["avancer", "reculer", "gauche", "droite"]


## Nom d'un bouton, comme il est écrit sur la manette branchée
static func nom_bouton(b: int) -> String:
	var n := Input.get_joy_name(pad).to_lower()
	var sony := n.contains("ps3") or n.contains("ps4") or n.contains("ps5") or n.contains("sony") or n.contains("dualshock") or n.contains("dualsense")
	var nintendo := n.contains("nintendo") or n.contains("switch") or n.contains("joy-con")
	match b:
		JOY_BUTTON_A:
			return "CROIX" if sony else ("B" if nintendo else "A")
		JOY_BUTTON_B:
			return "ROND" if sony else ("A" if nintendo else "B")
		JOY_BUTTON_X:
			return "CARRÉ" if sony else ("Y" if nintendo else "X")
		JOY_BUTTON_Y:
			return "TRIANGLE" if sony else ("X" if nintendo else "Y")
		JOY_BUTTON_LEFT_SHOULDER:
			return "L1" if sony else ("L" if nintendo else "LB")
		JOY_BUTTON_RIGHT_SHOULDER:
			return "R1" if sony else ("R" if nintendo else "RB")
		100 + JOY_AXIS_TRIGGER_LEFT:
			return "L2" if sony else ("ZL" if nintendo else "LT")
		100 + JOY_AXIS_TRIGGER_RIGHT:
			return "R2" if sony else ("ZR" if nintendo else "RT")
		JOY_BUTTON_LEFT_STICK:
			return "STICK GAUCHE (CLIC)"
		JOY_BUTTON_RIGHT_STICK:
			return "STICK DROIT (CLIC)"
		JOY_BUTTON_DPAD_UP:
			return "CROIX HAUT" if not sony else "FLÈCHE HAUT"
		JOY_BUTTON_DPAD_DOWN:
			return "CROIX BAS" if not sony else "FLÈCHE BAS"
		JOY_BUTTON_DPAD_LEFT:
			return "CROIX GAUCHE" if not sony else "FLÈCHE GAUCHE"
		JOY_BUTTON_DPAD_RIGHT:
			return "CROIX DROITE" if not sony else "FLÈCHE DROITE"
		JOY_BUTTON_BACK:
			return "SHARE" if sony else ("MOINS" if nintendo else "VUE")
		JOY_BUTTON_START:
			return "OPTIONS" if sony else ("PLUS" if nintendo else "MENU")
	return "AUCUN" if b < 0 else "BOUTON %d" % b


## La touche qui ferme un écran
static func retour() -> String:
	return nom_bouton(JOY_BUTTON_B) if manette else "ÉCHAP"


## Une direction de menu : au stick, un seul pas par poussée (sinon chaque frémissement en fait un)
static func cran(e: InputEvent, action: String) -> bool:
	if not e is InputEventJoypadMotion:
		return e.is_action_pressed(action, true)
	if not e.is_action(action):
		return false
	var bas: bool = e.get_action_strength(action) > 0.55
	var avant: bool = _gachettes.get(action, false)
	_gachettes[action] = bas
	return bas and not avant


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
	const SIGNES := {KEY_COMMA: ",", KEY_SEMICOLON: ";", KEY_PERIOD: ".", KEY_COLON: ":", KEY_EXCLAM: "!", KEY_SLASH: "/", KEY_MINUS: "-", KEY_EQUAL: "="}
	if SIGNES.has(k):
		return "« %s »" % SIGNES[k]
	return OS.get_keycode_string(k).to_upper()


static func nom(id: String) -> String:
	if manette:
		if bouton(id) >= 0:
			return nom_bouton(bouton(id))
		if id == "talent1" or id == "talent2":      # en gardant la parade tenue
			return "%s + %s" % [nom_bouton(bouton("parade")), nom_bouton(bouton("sort_suivant" if id == "talent1" else "agir"))]
		if id == "maitre":
			return "%s + %s" % [nom_bouton(bouton("parade")), nom_bouton(bouton("glisse"))]
		if id == "synergie" or id == "emotes":
			return "%s + %s" % [nom_bouton(bouton("parade")), nom_bouton(bouton("classes" if id == "synergie" else "journal"))]
		if id == "technique":
			return nom_bouton(bouton("arme")) if not Partie.duo.has("magicien") else "%s + %s" % [nom_bouton(bouton("parade")), nom_bouton(bouton("arme"))]
		if id == "veilleuse":                # sans bouton à elle : le bouton d'action quand il n'y a rien à faire
			return nom_bouton(bouton("agir"))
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
	if b >= 100:
		return Input.get_joy_axis(pad, b - 100) > 0.45
	return b >= 0 and Input.is_joy_button_pressed(pad, b)


static func _stick(x: int, y: int) -> Vector2:
	var v := Vector2(Input.get_joy_axis(pad, x), Input.get_joy_axis(pad, y))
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
	if Qualite.o.vibrations and manette and fort > 0.05 and not Input.get_connected_joypads().is_empty():
		Input.start_joy_vibration(pad, clampf(fort * 0.7, 0.0, 1.0), clampf(fort, 0.0, 1.0), duree)
