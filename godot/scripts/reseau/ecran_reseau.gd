class_name EcranReseau
extends Control
## L'écran « En ligne », ouvert depuis l'accueil et depuis la pause : ouvrir son monde aux amis Steam, rejoindre le leur,
## inviter, ou passer par une adresse IP. Tout se choisit à la souris, au clavier ou à la manette.

signal retour
signal heberger(mode: String)             # à l'accueil : il faut d'abord charger son monde

const LARGEUR := 760.0

var _en_jeu := false
var _gauche: VBoxContainer
var _droite: VBoxContainer
var _titre: Label
var _message: Label
var _adresse: LineEdit
var _quitter: ItemMenu
var _t := 0.0
var _vu := ""                             # ce que montre l'écran ; on ne le refait que si cela change
var _invites := {}                        # amis déjà invités


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	var fond := ColorRect.new()
	fond.color = Color(ThemeOnirique.NUIT, 0.55)
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fond)
	_titre = ThemeOnirique.texte("EN LIGNE", 92, ThemeOnirique.TEXTE, true)
	_titre.position = Vector2(110, 60)
	add_child(_titre)
	_message = ThemeOnirique.texte("", 26, ThemeOnirique.OR)
	_message.position = Vector2(114, 176)
	add_child(_message)
	_gauche = _colonne(110)
	_droite = _colonne(110 + LARGEUR)
	Reseau.change.connect(_revoir)
	Reseau.echec.connect(func(t: String):
		if visible:
			_message.text = t)
	visible = false


func _colonne(x: float) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.position = Vector2(x, 240)
	v.custom_minimum_size.x = LARGEUR - 60
	v.add_theme_constant_override("separation", 4)
	add_child(v)
	return v


func ouvrir(en_jeu: bool) -> void:
	_en_jeu = en_jeu
	visible = true
	_message.text = ""
	_vu = ""
	Reseau.salon.reveiller()
	_revoir()
	_premier()


func _premier() -> void:
	for n in _gauche.get_children():
		if n is ItemMenu and not n.is_queued_for_deletion():
			n.grab_focus()
			return


func _input(e: InputEvent) -> void:
	if visible and (e.is_action_pressed("ui_cancel") or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_B)):
		ThemeOnirique.son(get_tree().root, 480.0)
		get_viewport().set_input_as_handled()
		if Reseau.etat != "" and not Reseau.actif:
			Reseau.quitter()                  # on renonce à la connexion en cours
		retour.emit()


func _process(dt: float) -> void:
	if not visible:
		return
	_t -= dt
	if _t <= 0.0:
		_t = 2.0                              # les amis vont et viennent
		_revoir()


func _revoir() -> void:
	if not visible or not is_inside_tree():
		return
	var s := Reseau.salon
	var amis := s.amis()
	var vu := str([Reseau.actif, Reseau.hote, Reseau.etat, Reseau.joueurs, s.pret, s.raison, s.numero, s.invitation, amis, _invites])
	if vu == _vu:
		return
	_vu = vu
	var choisi := ""
	var f := get_viewport().gui_get_focus_owner()
	if f is ItemMenu and is_ancestor_of(f):
		choisi = f.libelle
	var saisie := _adresse.text if _adresse and is_instance_valid(_adresse) else ""
	var ecrit := _adresse != null and is_instance_valid(_adresse) and _adresse.has_focus()
	for v in [_gauche, _droite]:
		for n in v.get_children():
			v.remove_child(n)
			n.queue_free()
	_adresse = null
	if Reseau.etat != "":
		_message.text = Reseau.etat
	elif _message.text.ends_with("…"):
		_message.text = ""
	if Reseau.actif:
		_partie(s, amis)
	else:
		_choix(s, amis, saisie)
	_gauche.add_child(_espace(18))
	_gauche.add_child(ItemMenu.new("RETOUR", func(): retour.emit(), 38))
	if ecrit and _adresse:
		_adresse.grab_focus()
		_adresse.caret_column = _adresse.text.length()
		return
	for v in [_gauche, _droite]:
		for n in v.get_children():
			if n is ItemMenu and n.libelle == choisi:
				n.grab_focus()
				return
	_premier()


## Pas encore en ligne : ouvrir son monde, ou aller dans celui d'un autre
func _choix(s: Salon, amis: Array, saisie: String) -> void:
	if not s.invitation.is_empty():
		_gauche.add_child(ItemMenu.new("REJOINDRE %s" % String(s.invitation.nom).to_upper().left(20), s.rejoindre.bind(int(s.invitation.salon)), 50))
	if s.pret:
		_gauche.add_child(ItemMenu.new("OUVRIR MON MONDE À MES AMIS", _ouvrir.bind("steam"), 46))
		_texte(_gauche, "Huit joueurs au plus. Tes amis arrivent dans ton monde avec leur propre héros.")
	else:
		_texte(_gauche, "Steam : %s" % s.raison, ThemeOnirique.OR)
		_gauche.add_child(ItemMenu.new("RÉESSAYER STEAM", func():
			s.reveiller()
			_message.text = s.raison
			_vu = ""
			_revoir(), 38))
	_gauche.add_child(_espace(26))
	_texte(_gauche, "Sans Steam, par adresse IP (même maison, ou port %d ouvert)" % Reseau.PORT)
	var l := HBoxContainer.new()
	l.add_theme_constant_override("separation", 20)
	_adresse = LineEdit.new()
	_adresse.text = saisie
	_adresse.placeholder_text = "192.168.1.20"
	_adresse.max_length = 60
	_adresse.custom_minimum_size = Vector2(290, 50)
	_adresse.add_theme_font_override("font", ThemeOnirique.normal())
	_adresse.add_theme_font_size_override("font_size", 26)
	for e in [["normal", 0.3], ["focus", 1.0]]:
		var b := StyleBoxFlat.new()
		b.bg_color = Color(1, 1, 1, 0.07)
		b.border_color = Color(ThemeOnirique.OR, e[1])
		b.border_width_bottom = 3
		b.content_margin_left = 12
		_adresse.add_theme_stylebox_override(e[0], b)
	_adresse.text_submitted.connect(func(_x): _par_adresse())
	l.add_child(_adresse)
	var r := ItemMenu.new("REJOINDRE", _par_adresse, 36)
	r.custom_minimum_size.x = 260
	l.add_child(r)
	_gauche.add_child(l)
	_gauche.add_child(ItemMenu.new("OUVRIR MON MONDE PAR ADRESSE", _ouvrir.bind("ip"), 36))
	if s.pret:
		_droite.add_child(ThemeOnirique.texte("LES MONDES DE TES AMIS", 34, ThemeOnirique.TEXTE, true))
		var ouverts := amis.filter(func(a): return a.salon != 0)
		for a in ouverts.slice(0, 8):
			_droite.add_child(ItemMenu.new("REJOINDRE %s" % String(a.nom).to_upper().left(20), s.rejoindre.bind(int(a.salon)), 38))
		if ouverts.is_empty():
			_texte(_droite, "Aucun ami n'a ouvert son monde pour l'instant. Il apparaîtra ici dès qu'il le fera.")


## En ligne : qui est là, qui inviter
func _partie(s: Salon, amis: Array) -> void:
	_gauche.add_child(ThemeOnirique.texte("%d JOUEUR%s SUR %d" % [Reseau.joueurs.size(), "S" if Reseau.joueurs.size() > 1 else "", Reseau.PLACES], 34, ThemeOnirique.TEXTE, true))
	for id in Reseau.joueurs:
		var j: Dictionary = Reseau.joueurs[id]
		_texte(_gauche, "%s  ·  niveau %d%s%s" % [j.nom, j.niveau, "  ·  hôte" if id == 1 else "", "  ·  toi" if id == Reseau.moi else ""], Reseau.COULEURS[int(j.teinte) % Reseau.PLACES])
	_gauche.add_child(_espace(18))
	if Reseau.hote and s.numero == 0:
		_texte(_gauche, "Tes amis entrent ton adresse IP (port %d)." % Reseau.PORT)
	_gauche.add_child(ItemMenu.new("FERMER MON MONDE" if Reseau.hote else "QUITTER CE MONDE", _partir, 44))
	if s.numero != 0:
		_droite.add_child(ThemeOnirique.texte("INVITER UN AMI", 34, ThemeOnirique.TEXTE, true))
		for a in amis.slice(0, 10):
			var fait: bool = _invites.has(a.id)
			_droite.add_child(ItemMenu.new(("INVITÉ : %s" if fait else "%s") % String(a.nom).left(22), func():
				if s.inviter(a.id):
					_invites[a.id] = true
					_message.text = "Invitation envoyée à %s." % a.nom
				_revoir(), 32))
		if amis.is_empty():
			_texte(_droite, "Aucun ami connecté à Steam.")


func _ouvrir(mode: String) -> void:
	if _en_jeu:
		Reseau.heberger(mode)
	else:
		heberger.emit(mode)


func _par_adresse() -> void:
	var a := _adresse.text.strip_edges()
	if a == "":
		_message.text = "Écris d'abord l'adresse de ton ami."
		_adresse.grab_focus()
	else:
		Reseau.rejoindre_ip(a)


func _partir() -> void:
	if Reseau.hote:
		Reseau.quitter()
	else:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/accueil.tscn")      # Monde se retire et enregistre


func _espace(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	return c


func _texte(v: VBoxContainer, t: String, c := ThemeOnirique.DOUX) -> void:
	var l := ThemeOnirique.texte(t, 25, c)
	l.custom_minimum_size.x = LARGEUR - 80
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
