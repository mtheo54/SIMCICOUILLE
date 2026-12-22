class_name MenuJeu
extends CanvasLayer
## Menu du monde (Échap) : reprendre, nouveau monde (graine), qualité, champ de vision, sensibilité de la souris,
## affichage des images par seconde, banc d'essai, touches, retour à l'accueil, quitter. Le jeu est en pause.

var monde: Node
var _panneau: PanelContainer
var _touches: Label
var _graine: LineEdit
var resultat: Label


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	var fond := ColorRect.new()
	fond.color = Color(0.02, 0.02, 0.05, 0.55)
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fond)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.theme = ThemeOnirique.creer()
	add_child(centre)
	_panneau = PanelContainer.new()
	centre.add_child(_panneau)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_panneau.add_child(v)
	v.add_child(ThemeOnirique.titre("PAUSE", 38))
	v.add_child(_centrer(ThemeOnirique.bouton("Reprendre", fermer)))
	# nouveau monde
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 8)
	_graine = LineEdit.new()
	_graine.placeholder_text = "graine (vide : au hasard)"
	_graine.custom_minimum_size = Vector2(230, 44)
	h.add_child(_graine)
	h.add_child(ThemeOnirique.bouton("Nouveau monde", _nouveau_monde, 200))
	v.add_child(h)
	v.add_child(ThemeOnirique.texte("QUALITÉ", 15, ThemeOnirique.ACCENT))
	v.add_child(ThemeOnirique.choix_qualite(func(): if monde: monde.appliquer_qualite()))
	v.add_child(_curseur("Champ de vision", 60.0, 100.0, Qualite.champ_vision, func(x):
		Qualite.champ_vision = x
		Qualite.sauver()
		if monde and monde.cam:
			monde.cam.fov = x))
	v.add_child(_curseur("Sensibilité de la souris", 0.3, 2.5, Qualite.sensibilite, func(x):
		Qualite.sensibilite = x
		Qualite.sauver()))
	var ips := CheckBox.new()
	ips.text = "Afficher les images par seconde"
	ips.button_pressed = Qualite.afficher_ips
	ips.toggled.connect(func(b):
		Qualite.afficher_ips = b
		Qualite.sauver())
	v.add_child(_centrer(ips))
	var h2 := HBoxContainer.new()
	h2.alignment = BoxContainer.ALIGNMENT_CENTER
	h2.add_theme_constant_override("separation", 8)
	h2.add_child(ThemeOnirique.bouton("Banc d'essai (30 s)", _banc, 260))
	h2.add_child(ThemeOnirique.bouton("Touches", func(): _touches.visible = not _touches.visible, 160))
	v.add_child(h2)
	resultat = ThemeOnirique.texte("", 15, Color(0.6, 1.0, 0.7))
	resultat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(resultat)
	_touches = ThemeOnirique.texte("ZQSD / WASD : courir   ·   Espace : sauter (deux fois : double saut de classe ; contre un mur : saut mural)\nMaj : dash   ·   C ou Ctrl : glissade (au sol) / écrasement (en l'air)   ·   souris : caméra\nK : changer de classe   ·   F1 : caméra libre   ·   M : carte   ·   Échap : ce menu", 14)
	_touches.visible = false
	v.add_child(_touches)
	var h3 := HBoxContainer.new()
	h3.alignment = BoxContainer.ALIGNMENT_CENTER
	h3.add_theme_constant_override("separation", 8)
	h3.add_child(ThemeOnirique.bouton("Accueil", func():
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/accueil.tscn"), 200))
	h3.add_child(ThemeOnirique.bouton("Quitter", func(): get_tree().quit(), 200))
	v.add_child(h3)
	visible = false


func _centrer(c: Control) -> CenterContainer:
	var cc := CenterContainer.new()
	cc.add_child(c)
	return cc


func _curseur(nom: String, a: float, b: float, val: float, quand: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 12)
	var l := ThemeOnirique.texte(nom, 15)
	l.custom_minimum_size = Vector2(210, 0)
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = a
	s.max_value = b
	s.step = 0.05 if b < 10.0 else 1.0
	s.value = val
	s.custom_minimum_size = Vector2(260, 24)
	var lv := ThemeOnirique.texte("%.2f" % val if b < 10.0 else "%d°" % int(val), 15)
	lv.custom_minimum_size = Vector2(60, 0)
	s.value_changed.connect(func(x):
		lv.text = "%.2f" % x if b < 10.0 else "%d°" % int(x)
		quand.call(x))
	h.add_child(s)
	h.add_child(lv)
	return h


func ouvrir() -> void:
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func fermer() -> void:
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE:
		if visible:
			fermer()
		else:
			ouvrir()
		get_viewport().set_input_as_handled()


func _nouveau_monde() -> void:
	var g := randi() % 100000
	if _graine.text.strip_edges().is_valid_int():
		g = int(_graine.text.strip_edges())
	fermer()
	if monde:
		monde.construire(g)


func _banc() -> void:
	fermer()
	if monde:
		monde.banc_essai()
