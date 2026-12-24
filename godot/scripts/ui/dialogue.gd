class_name Dialogue
extends Control
## La conversation avec un habitant : la caméra passe par-dessus l'épaule du héros, le texte s'écrit en bas lettre à lettre,
## les réponses sont à droite. Clavier (E, Entrée, flèches), souris et manette.

const NOIR := Decoupe.NOIR
const BLANC := Decoupe.BLANC
const VITESSE := 46.0                    # lettres par seconde

var monde: Node
var qui: Habitant
var _pages: Array = []
var _page := 0
var _lettres := 0.0
var _suite := Callable()
var _choix: Array = []                   # [texte, action, mis en avant]
var _note := ""                          # résumé d'une mission, au-dessus des réponses
var _bilan := []                         # récompense à montrer avec la dernière page
var _i := 0
var _t := 0.0
var _t_choix := 0.0
var _bip := 0.0
var _cam: Camera3D
var _cam_avant: Camera3D
var _jour: OmniLight3D
var _de := Transform3D.IDENTITY
var _vers := Transform3D.IDENTITY
var _fov := 60.0
var _rects: Array[Rect2] = []
var _stick := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func ouvrir(h: Habitant) -> void:
	qui = h
	qui.parle = true
	visible = true
	_t = 0.0
	_pages = []
	_choix = []
	_bilan = []
	_note = ""
	Reseau.pause(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_cadrer()


func fermer() -> void:
	if not visible:
		return
	visible = false
	qui.parle = false
	if _jour:
		_jour.visible = false
	Reseau.pause(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if _cam and is_instance_valid(_cam_avant):
		_cam_avant.make_current()
	if monde.heros.has_method("cadrer"):
		monde.heros.cadrer()


## La caméra glisse derrière l'épaule du héros ; s'il y a un mur, elle se rapproche
func _cadrer() -> void:
	if _cam == null:
		_cam = Camera3D.new()
		_cam.process_mode = Node.PROCESS_MODE_ALWAYS
		monde.add_child(_cam)
		# un peu de lumière sur le visage de celui qui parle : la nuit et en bas, on ne le verrait pas
		_jour = OmniLight3D.new()
		_jour.light_color = Color(1.0, 0.93, 0.84)
		_jour.omni_range = 5.0
		_jour.light_specular = 0.2
		_jour.shadow_enabled = false
		_jour.position = Vector3(0.7, 0.5, 0.2)
		_cam.add_child(_jour)
	_jour.visible = true
	_jour.light_energy = 1.7 if qui.bas else 0.35
	var cv := get_viewport().get_camera_3d()
	if cv != _cam:
		_cam_avant = cv
	var h: Vector3 = monde.heros.global_position
	var p := qui.global_position
	var d := Vector3(h.x - p.x, 0, h.z - p.z)
	d = d.normalized() if d.length() > 0.1 else Vector3(sin(qui.rotation.y), 0, cos(qui.rotation.y))
	var cote := d.cross(Vector3.UP)
	var yeux := p + Vector3.UP * 1.45 * qui.taille()
	var mieux := Vector3.ZERO
	var loin := -1.0
	for s in [-1.0, 1.0]:                    # le héros à gauche, les réponses à droite
		for r in [Vector2(2.35, 1.4), Vector2(1.9, 1.5)]:
			var c: Vector3 = p + d * r.x + cote * s * r.y + Vector3.UP * (1.62 if qui.taille() > 0.9 else 1.35)
			var q := PhysicsRayQueryParameters3D.create(yeux, c, 1)
			q.exclude = _corps_exclus()
			var t := qui.get_world_3d().direct_space_state.intersect_ray(q)
			var l := yeux.distance_to(c) if t.is_empty() else yeux.distance_to(t.position) - 0.25
			if l > loin + 0.3:
				loin = l
				mieux = c if t.is_empty() else yeux + (c - yeux).normalized() * maxf(l, 0.8)
	_de = _cam_avant.global_transform
	_vers = Transform3D(Basis.IDENTITY, mieux).looking_at(yeux + Vector3.DOWN * 0.22, Vector3.UP)
	_fov = _cam_avant.fov
	_cam.far = _cam_avant.far
	_cam.near = 0.05
	_cam.attributes = _cam_avant.attributes
	_cam.environment = _cam_avant.environment
	_cam.cull_mask = _cam_avant.cull_mask
	_cam.global_transform = _de
	_cam.fov = _fov
	_cam.make_current()


func _corps_exclus() -> Array[RID]:
	var l: Array[RID] = [monde.heros.get_rid()]
	for c in qui.find_children("*", "StaticBody3D", true, false):
		l.append((c as StaticBody3D).get_rid())
	return l


## Dit une ou plusieurs pages, puis appelle la suite. bilan : [[texte, couleur]…] montré avec la dernière page
func dire(pages: Array, suite: Callable, bilan := []) -> void:
	_suite = suite
	_choix = []
	_bilan = bilan
	_note = ""
	if pages.is_empty():
		suite.call()
		return
	_pages = pages
	_page = 0
	_lettres = 0.0


func choisir(l: Array, note := "") -> void:
	_choix = l
	_note = note
	_t_choix = 0.0
	_i = 0


func _texte() -> String:
	return _pages[_page] if _page < _pages.size() else ""


func _ecrit() -> bool:
	return _lettres >= _texte().length()


func _avancer() -> void:
	if _t < 0.25:
		return
	if not _ecrit():
		_lettres = _texte().length()
		return
	if not _choix.is_empty():
		if _t_choix < 0.12:
			return
		var c: Array = _choix[_i]
		ThemeOnirique.son(self, 880.0, 0.1, -14.0)
		_choix = []
		_note = ""
		(c[1] as Callable).call()
		return
	if _page < _pages.size() - 1:
		_page += 1
		_lettres = 0.0
	else:
		_bilan = []
		_suite.call()


func _bouger(d: int) -> void:
	if _choix.is_empty() or not _ecrit():
		return
	_i = posmod(_i + d, _choix.size())
	ThemeOnirique.son(self, 520.0 + 40.0 * _i, 0.05)


func _input(e: InputEvent) -> void:
	if not visible:
		return
	var pris := true
	if e is InputEventMouseMotion:
		for k in _rects.size():
			if _rects[k].has_point(e.position) and k != _i:
				_i = k
				ThemeOnirique.son(self, 520.0 + 40.0 * k, 0.05)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if _choix.is_empty() or not _ecrit():
				_avancer()
			else:
				for k in _rects.size():
					if _rects[k].has_point(e.position):
						_i = k
						_avancer()
						break
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_bouger(-1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_bouger(1)
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE or e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_B:
		_partir()
	elif Touches.appui(e, "agir") or (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]) or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_A):
		_avancer()
	elif e is InputEventKey and e.pressed and e.physical_keycode in [KEY_UP, KEY_W]:
		_bouger(-1)
	elif e is InputEventKey and e.pressed and e.physical_keycode in [KEY_DOWN, KEY_S]:
		_bouger(1)
	elif e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]:
		_bouger(-1 if e.button_index == JOY_BUTTON_DPAD_UP else 1)
	elif e is InputEventJoypadMotion and e.axis == JOY_AXIS_LEFT_Y:
		var s := 0 if absf(e.axis_value) < 0.5 else int(signf(e.axis_value))
		if s != _stick:
			_stick = s
			if s != 0:
				_bouger(s)
	else:
		pris = e is InputEventKey or e is InputEventJoypadButton
	if pris:
		get_viewport().set_input_as_handled()


## Échap : finit la phrase, puis prend la dernière réponse (« Au revoir », « Pas maintenant »)
func _partir() -> void:
	if not _ecrit():
		_lettres = _texte().length()
	elif not _choix.is_empty():
		_i = _choix.size() - 1
		_t_choix = 1.0
		_avancer()
	else:
		_avancer()



func _process(dt: float) -> void:
	if not visible:
		return
	_t += dt
	size = get_viewport_rect().size
	var u := 1.0 - pow(1.0 - clampf(_t / 0.55, 0.0, 1.0), 3.0)
	_cam.global_transform = _de.interpolate_with(_vers, u)
	_cam.fov = lerpf(_fov, 44.0, u)
	if get_tree().paused:
		qui.vivre(dt, monde.heros, 2.0)      # le monde est en pause, pas la conversation
	var avant := int(_lettres)
	if _t > 0.2 and not _ecrit():
		_lettres += VITESSE * dt
		_bip -= dt
		if int(_lettres) != avant and _bip <= 0.0 and _texte().substr(avant, 1) != " ":
			_bip = 0.055
			ThemeOnirique.son(self, float(qui.fiche.voix) * randf_range(0.94, 1.08), 0.05, -24.0)
	if _ecrit() and not _choix.is_empty():
		_t_choix += dt
	qui.parle = not _ecrit() or not _choix.is_empty()
	queue_redraw()


func _pas() -> int:
	return int(_t * 8.0) if Qualite.o.fremissement else 0


func _draw() -> void:
	if qui == null:
		return
	var vp := get_viewport_rect().size
	var c: Color = qui.fiche.couleur
	var k := 1.0 - pow(1.0 - clampf(_t * 3.5, 0.0, 1.0), 3.0)
	# bandes de cinéma
	draw_rect(Rect2(0, 0, vp.x, 58.0 * k), NOIR)
	var y := vp.y - 236.0 * k
	draw_rect(Rect2(0, vp.y - 40.0 * k, vp.x, 40), NOIR)
	var x := 90.0
	var l := vp.x - 180.0
	Decoupe.piece(self, Decoupe.froisser(PackedVector2Array([Vector2(x + 10, y), Vector2(x + l + 8, y - 8), Vector2(x + l - 6, y + 190), Vector2(x - 8, y + 184)]), 33, 5.0), Color(NOIR, 0.94), c, 3.5, Color(c, 0.55), Vector2(12, 12))
	draw_set_transform(Vector2(x + 34, y + 10), -0.03)
	var w := Decoupe.etiquette(self, Vector2.ZERO, String(qui.fiche.nom).to_upper(), 42, NOIR, BLANC, 0.0, 34, _pas(), c)
	Decoupe.etiquette(self, Vector2(w + 12, -2), String(qui.fiche.metier).to_upper(), 20, BLANC, NOIR, 0.0, 35)
	draw_set_transform(Vector2.ZERO)
	var t := _texte().left(int(_lettres))
	draw_multiline_string(ThemeOnirique.normal(), Vector2(x + 52, y + 72), t, HORIZONTAL_ALIGNMENT_LEFT, l - 130, 31, 4, BLANC)
	if _ecrit() and _choix.is_empty():
		var p := Vector2(x + l - 44, y + 158 + sin(_t * 6.0) * 4.0)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-13, -8), p + Vector2(13, -8), p + Vector2(0, 9)]), c)
	if _page == _pages.size() - 1 and _ecrit() and not _bilan.is_empty():
		_dessiner_bilan(vp, y)
	_rects.clear()
	if _ecrit() and not _choix.is_empty():
		_reponses(vp, y, c)


func _reponses(vp: Vector2, y: float, c: Color) -> void:
	var n := _choix.size()
	var h := 50.0
	var y0 := y - 26.0 - n * h
	var larg := 560.0
	if _note != "":
		var lignes := _note.split("\n")
		for i in lignes.size():
			Decoupe.etiquette(self, Vector2(vp.x - 78, y0 - 22.0 - (lignes.size() - 1 - i) * 36.0), lignes[i], 23, NOIR if i > 0 else BLANC, BLANC if i > 0 else NOIR, 1.0, 40 + i)
	for i in n:
		var a := 1.0 - pow(1.0 - clampf(_t_choix * 5.0 - i * 0.18, 0.0, 1.0), 3.0)
		var on := i == _i
		var p := Vector2(vp.x - 90 - larg + (1.0 - a) * 700.0 - (20.0 if on else 0.0), y0 + i * h)
		var r := Rect2(p, Vector2(larg, h - 7))
		_rects.append(r)
		var fort: bool = _choix[i].size() > 2 and _choix[i][2]
		Decoupe.piece(self, Decoupe.froisser(Decoupe.biais(p, larg, h - 7, 10), 50 + i, 2.5, _pas() if on else 0), BLANC if on else Color(NOIR, 0.92), c if fort and not on else (NOIR if on else Color.TRANSPARENT), 2.5, c if on else Color.TRANSPARENT, Vector2(8, 8))
		if fort:
			var q := p + Vector2(28, (h - 7) * 0.5)
			draw_colored_polygon(PackedVector2Array([q + Vector2(0, -11), q + Vector2(9, 0), q + Vector2(0, 11), q + Vector2(-9, 0)]), ThemeOnirique.OR if not on else c.darkened(0.2))
		draw_string(ThemeOnirique.gras(), p + Vector2(50 if fort else 26, 31), _choix[i][0], HORIZONTAL_ALIGNMENT_LEFT, larg - 70, 25, NOIR if on else BLANC)


func _dessiner_bilan(vp: Vector2, y: float) -> void:
	for i in _bilan.size():
		var b: Array = _bilan[i]
		draw_set_transform(Vector2(vp.x - 100, y - 40.0 - (_bilan.size() - 1 - i) * 52.0), -0.025)
		Decoupe.etiquette(self, Vector2.ZERO, b[0], 30 if i > 0 else 40, NOIR, b[1], 1.0, 60 + i, _pas(), NOIR)
	draw_set_transform(Vector2.ZERO)
