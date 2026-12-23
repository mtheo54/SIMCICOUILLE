class_name Journal
extends Control
## Le journal de quêtes (J), aussi ouvert par le tableau de la place du marché, où l'on accepte les quêtes.
## Cinq avis à gauche (et le carnet de Monsieur Lune), l'avis choisi à droite : histoire, étapes, récompense.

const NOIR := Decoupe.NOIR
const BLANC := Decoupe.BLANC

var monde: Node
var choix := 0
var au_tableau := false
var _t := 0.0
var _avis: Array[Button] = []
var _bouton: Button
var _carnet: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	for i in Quetes.LISTE.size():
		var b := _vide()
		b.position = Vector2(56 + (i % 2) * 18, 172 + i * 112)
		b.size = Vector2(520, 104)
		b.focus_entered.connect(func():
			choix = i
			ThemeOnirique.son(self, 560.0 + 50.0 * i))
		b.pressed.connect(_agir)
		b.mouse_entered.connect(func(): if not Touches.manette: b.grab_focus())
		b.draw.connect(_dessiner_avis.bind(b, i))
		add_child(b)
		_avis.append(b)
	_carnet = _vide()
	_carnet.position = Vector2(56, 740)
	_carnet.size = Vector2(520, 96)
	_carnet.focus_entered.connect(func(): ThemeOnirique.son(self, 820.0))
	_carnet.mouse_entered.connect(func(): if not Touches.manette: _carnet.grab_focus())
	_carnet.pressed.connect(_ouvrir_carnet)
	_carnet.draw.connect(_dessiner_carnet)
	add_child(_carnet)
	_bouton = _vide()
	_bouton.position = Vector2(1010, 742)
	_bouton.size = Vector2(500, 74)
	_bouton.focus_mode = Control.FOCUS_NONE
	_bouton.pressed.connect(_agir)
	_bouton.draw.connect(_dessiner_bouton)
	add_child(_bouton)


## Le sixième avis n'est pas punaisé par quelqu'un du village
func _ouvrir_carnet() -> void:
	if not monde.tournee.commence:
		ThemeOnirique.son(self, 240.0)
		return
	fermer()
	monde.carnet.ouvrir()


func _dessiner_carnet() -> void:
	var t: Tournee = monde.tournee
	var on := _carnet.has_focus()
	var c := Tournee.BLEU
	var arrive := 1.0 - pow(1.0 - clampf(_t * 4.0 - 0.6, 0.0, 1.0), 3.0)
	_carnet.draw_set_transform(Vector2((1.0 - arrive) * -700.0 + (22.0 if on else 0.0), 0), 0.008)
	Decoupe.piece(_carnet, Decoupe.froisser(Decoupe.biais(Vector2.ZERO, 500, 90, 16), 47, 4.0, _pas() if on else 0), BLANC if on else Color(0.07, 0.1, 0.3), NOIR if on else c, 4.0 if on else 2.5, c if on else Color.TRANSPARENT, Vector2(12, 11))
	Logos.sort(_carnet, {"nom": "Croissant de lune", "elements": [], "forme": ""}, Vector2(64, 46), 36.0)
	_carnet.draw_string(ThemeOnirique.gras(), Vector2(130, 42), "CARNET DE MONSIEUR LUNE" if t.commence else "UN AVIS BLEU, SANS NOM", HORIZONTAL_ALIGNMENT_LEFT, 350, 29, NOIR if on else BLANC)
	var etat := "« FRAPPEZ, JE NE DORS PAS. » PORTE BLEUE, PLACE DU MARCHÉ"
	if t.commence:
		etat = "%d SERVICE%s SUR 5   (%s : LIRE)" % [t.n, "S" if t.n > 1 else "", Touches.nom("agir")] if on else "%d SERVICE%s SUR 5" % [t.n, "S" if t.n > 1 else ""]
	Decoupe.etiquette(_carnet, Vector2(124, 76), etat, 20 if t.commence else 16, BLANC if on else NOIR, NOIR if on else c, 0.0, 6)


func _vide() -> Button:
	var b := Button.new()
	b.flat = true
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for e in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(e, StyleBoxEmpty.new())
	return b


func ouvrir(tableau := false) -> void:
	au_tableau = tableau
	visible = true
	_t = 0.0
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var q := monde.quetes as Quetes
	choix = maxi(q.suivi, 0)
	if tableau:
		for i in range(Quetes.LISTE.size() - 1, -1, -1):
			if not q.acceptee(i) and q.permise(i):
				choix = i
	_avis[choix].grab_focus()


func fermer() -> void:
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Le bouton : [texte, possible]
func _action() -> Array:
	var q := monde.quetes as Quetes
	if q.achevee(choix):
		return ["TERMINÉE", false]
	if not q.acceptee(choix):
		if not q.permise(choix):
			return ["NIVEAU %d REQUIS" % Quetes.LISTE[choix].niveau, false]
		return ["ACCEPTER", true] if au_tableau else ["À PRENDRE AU TABLEAU", false]
	return ["SUIVIE", false] if q.suivi == choix else ["SUIVRE", true]


func _agir() -> void:
	var a := _action()
	if not a[1]:
		ThemeOnirique.son(self, 240.0)
		return
	ThemeOnirique.son(self, 930.0, 0.14, -12.0)
	if a[0] == "ACCEPTER":
		monde.quetes.accepter(choix)
	else:
		monde.quetes.suivre(choix)


func _input(e: InputEvent) -> void:
	if not visible or _t < 0.1:
		return
	var ferme: bool = Touches.appui(e, "journal") or (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE) or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_B)
	if ferme:
		fermer()
		get_viewport().set_input_as_handled()
	elif Touches.appui(e, "agir"):
		if _carnet.has_focus():
			_ouvrir_carnet()
		else:
			_agir()
		get_viewport().set_input_as_handled()


func _process(dt: float) -> void:
	if not visible:
		return
	_t += dt
	size = get_viewport_rect().size
	queue_redraw()
	for b in _avis:
		b.queue_redraw()
	_bouton.queue_redraw()
	_carnet.queue_redraw()


func _pas() -> int:
	return int(_t * 8.0) if Qualite.o.fremissement else 0


func _dessiner_avis(b: Button, i: int) -> void:
	var q := monde.quetes as Quetes
	var on := choix == i
	var c: Color = Quetes.COULEURS[i]
	var ferme := not q.acceptee(i) and not q.permise(i)
	var arrive := 1.0 - pow(1.0 - clampf(_t * 4.0 - i * 0.12, 0.0, 1.0), 3.0)
	b.draw_set_transform(Vector2((1.0 - arrive) * -700.0 + (22.0 if on else 0.0), 0), float([-0.012, 0.01, -0.008, 0.014, -0.01][i]))
	var pts := Decoupe.froisser(Decoupe.biais(Vector2.ZERO, 500, 104, 16), i + 40, 4.0, _pas() if on else 0)
	Decoupe.piece(b, pts, BLANC if on else Color(NOIR, 0.92), NOIR if on else Color(c, 0.9), 4.0 if on else 2.5, c if on else Color.TRANSPARENT, Vector2(12, 11))
	var encre := NOIR if on else (Color(BLANC, 0.45) if ferme else BLANC)
	# la récompense, en ombre tant que la quête n'est pas accomplie
	b.draw_colored_polygon(Decoupe.froisser(Decoupe.biais(Vector2(22, 13), 84, 78, 12), i + 60, 3.0), Color(c, 0.35 if ferme else 1.0))
	if q.finie(i):
		Logos.sort(b, {"nom": Quetes.LISTE[i].sort, "elements": [], "forme": ""}, Vector2(64, 52), 40.0)
	else:
		b.draw_string(ThemeOnirique.gras(), Vector2(20, 72), "?", HORIZONTAL_ALIGNMENT_CENTER, 90, 60, Color(NOIR, 0.4 if ferme else 0.85))
	b.draw_string(ThemeOnirique.gras(), Vector2(130, 48), String(Quetes.LISTE[i].titre).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, 350, 31, encre)
	var etat := "NIVEAU %d REQUIS" % Quetes.LISTE[i].niveau
	if q.achevee(i):
		etat = "PARCHEMIN OBTENU"
	elif q.finie(i):
		etat = "SANCTUAIRE RÉVÉLÉ"
	elif q.acceptee(i):
		etat = "ÉTAPE %d SUR %d" % [q.etape(i) + 1, Quetes.LISTE[i].etapes.size()]
	elif not ferme:
		etat = "NOUVEL AVIS"
	Decoupe.etiquette(b, Vector2(124, 88), etat, 20, BLANC if on else NOIR, NOIR if on else (Color(0.5, 0.48, 0.55) if ferme else c), 0.0, i + 3)
	if q.suivi == i:
		Decoupe.etiquette(b, Vector2(486, 16), "SUIVIE", 19, NOIR, ThemeOnirique.OR, 1.0, i + 9)


func _dessiner_bouton() -> void:
	var a := _action()
	var on := _bouton.is_hovered() and bool(a[1])
	var c: Color = Quetes.COULEURS[choix]
	Decoupe.piece(_bouton, Decoupe.froisser(Decoupe.biais(Vector2.ZERO, 488, 66, 12), 5, 3.0, _pas() if a[1] else 0), (BLANC if on else NOIR) if a[1] else Color(NOIR, 0.35), Color.TRANSPARENT, 0.0, c if a[1] else Color.TRANSPARENT, Vector2(9, 9))
	_bouton.draw_string(ThemeOnirique.gras(), Vector2(0, 45), ("%s   (%s)" % [a[0], Touches.nom("agir")]) if a[1] else a[0], HORIZONTAL_ALIGNMENT_CENTER, 484, 34, NOIR if on else Color(BLANC, 1.0 if a[1] else 0.8))


func _draw() -> void:
	var vp := get_viewport_rect().size
	var q := monde.quetes as Quetes
	var d: Dictionary = Quetes.LISTE[choix]
	var c: Color = Quetes.COULEURS[choix]
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.04, 0.03, 0.1, 0.8))
	draw_colored_polygon(PackedVector2Array([Vector2(640, -10), Vector2(1010, -10), Vector2(780, vp.y + 10), Vector2(410, vp.y + 10)]), Color(c, 0.45))
	draw_set_transform(Vector2(50, 130), -0.045)
	Decoupe.etiquette(self, Vector2.ZERO, "TABLEAU DES QUÊTES" if au_tableau else "JOURNAL", 64, NOIR, BLANC, 0.0, 7, _pas(), c)
	draw_set_transform(Vector2.ZERO)
	# l'avis
	var x := 690.0
	var l := 850.0
	var feuille := Decoupe.froisser(PackedVector2Array([Vector2(x + 14, 92), Vector2(x + l + 10, 80), Vector2(x + l - 6, 840), Vector2(x - 8, 828)]), choix + 80, 6.0)
	Decoupe.piece(self, feuille, BLANC, NOIR, 5.0, c, Vector2(16, 16))
	var gras := ThemeOnirique.gras()
	draw_string(gras, Vector2(x + 48, 168), String(d.titre).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, l - 80, 60, NOIR)
	Decoupe.etiquette(self, Vector2(x + 46, 212), String(d.qui).to_upper(), 23, BLANC, NOIR, 0.0, choix + 5)
	draw_multiline_string(ThemeOnirique.normal(), Vector2(x + 48, 256), "« %s »" % d.texte, HORIZONTAL_ALIGNMENT_LEFT, l - 100, 25, 5, Color(NOIR, 0.82))
	var y := 432.0
	for k in d.etapes.size():
		var e: Array = d.etapes[k]
		var faite: bool = q.acceptee(choix) and q.etape(choix) > k
		var en_cours: bool = q.acceptee(choix) and q.etape(choix) == k
		var a := 1.0 if en_cours or faite or not q.acceptee(choix) else 0.4
		draw_colored_polygon(Decoupe.froisser(Decoupe.biais(Vector2(x + 46, y - 27), 30, 32, 6), k + 3, 2.0), c if faite or en_cours else Color(NOIR, 0.25))
		if faite:
			draw_polyline(PackedVector2Array([Vector2(x + 53, y - 12), Vector2(x + 60, y - 4), Vector2(x + 74, y - 23)]), NOIR, 6.0, true)
		draw_string(gras, Vector2(x + 94, y), String(e[3]), HORIZONTAL_ALIGNMENT_LEFT, 560, 29, Color(NOIR, a))
		var n := int(e[2])
		var fait := n if faite else (q.compte(choix) if en_cours else 0)
		draw_string(gras, Vector2(x + 640, y), "%d / %d" % [fait, n], HORIZONTAL_ALIGNMENT_RIGHT, 150, 29, Color(NOIR, a))
		draw_colored_polygon(Decoupe.biais(Vector2(x + 94, y + 9), 696, 7, 2), Color(NOIR, 0.14))
		if fait > 0:
			draw_colored_polygon(Decoupe.biais(Vector2(x + 94, y + 9), 696.0 * fait / n, 7, 2), c)
		y += 56.0
	# récompense
	var ry := 742.0
	draw_string(gras, Vector2(x + 48, ry - 26), "RÉCOMPENSE", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(NOIR, 0.6))
	draw_string(gras, Vector2(x + 48, ry + 8), "Un sanctuaire", HORIZONTAL_ALIGNMENT_LEFT, 280, 28, NOIR)
	draw_string(gras, Vector2(x + 48, ry + 40), (String(d.sort) if q.finie(choix) else "et son parchemin secret"), HORIZONTAL_ALIGNMENT_LEFT, 270, 24, Color(NOIR, 0.75))
	draw_string(ThemeOnirique.normal(), Vector2(56, vp.y - 26), "%s OU %s : FERMER" % [Touches.nom("journal"), Touches.retour()], HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(BLANC, 0.6))
