class_name EcranFin
extends CanvasLayer
## La fin de l'histoire : le Réveil s'est tu, on choisit. Deux portes, et une troisième que seul voit celui qui a couché
## Monsieur Lune. Puis quelques mots, « FIN », et on retrouve le monde : on peut continuer à jouer.

signal choisi(id: String)

const NOIR := Decoupe.NOIR
const BLANC := Decoupe.BLANC
const OR := Color(1.0, 0.8, 0.16)
const PORTES := [
	{"id": "eteindre", "titre": "ÉTEINDRE LE RÊVE", "mot": "Te réveiller. La ville ouvre les yeux, le pays d'en haut s'efface.", "couleur": Color(0.55, 0.75, 1.0),
		"fin": ["Tu ouvres les yeux. La lampe est restée allumée.", "Dehors, une ville entière bâille pour la première fois depuis cent ans.", "Les gens du marché sont venus te dire au revoir. Maud a laissé une miche tiède sur la table de nuit.", "Personne ne sait d'où vient le pain. Tout le monde en reprend."]},
	{"id": "rester", "titre": "RESTER ENDORMI", "mot": "Remonter. C'est beau, là-haut. En bas, ton lit prend la poussière.", "couleur": Color(0.5, 0.95, 0.6),
		"fin": ["Tu remontes. La place du marché sent le pain et l'herbe coupée.", "Personne ne demande où tu étais. Zélie a gardé ta place sur le toit.", "En bas, quelqu'un a remonté la couverture sur tes épaules.", "Tu dors bien. Tu as bien le droit."]},
	{"id": "vraie", "titre": "BONNE NUIT À TOUS", "mot": "Il a bien dormi. Il reprend sa lanterne. Cette fois, il n'est pas tout seul.", "couleur": OR,
		"fin": ["Là-haut, un vieil œil s'ouvre. Reposé.", "Il reprend sa lanterne. Il descend rue après rue, et il raccompagne tout le monde. Tu portes l'autre moitié des clés.", "La ville réapprend à dormir la nuit. Le pays d'en haut vit pendant ce temps-là.", "Sur la porte bleue, il y a une deuxième enseigne. C'est ton nom."]},
]

var monde: Node
var complet := false
var _t := 0.0
var _k := 0
var _phase := "choix"                    # choix, mots, fin
var _i := 0
var _part := 0.0
var _d: Control
var _portes := []


func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	_portes = PORTES.filter(func(p: Dictionary) -> bool: return p.id != "vraie" or complet)
	_d = Control.new()
	_d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_d.mouse_filter = Control.MOUSE_FILTER_STOP
	_d.draw.connect(_dessiner)
	_d.gui_input.connect(_souris)
	add_child(_d)
	Reseau.pause(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _boite(i: int) -> Rect2:
	var v := _d.get_viewport_rect().size
	var l := 440.0
	var x := v.x * 0.5 + (i - (_portes.size() - 1) * 0.5) * (l + 46.0) - l * 0.5
	return Rect2(x, v.y * 0.34, l, 380)


func _souris(e: InputEvent) -> void:
	if _phase == "choix":
		for i in _portes.size():
			if e is InputEventMouse and _boite(i).has_point(e.position):
				if _k != i:
					_k = i
					ThemeOnirique.son(_d, 560.0 + 80.0 * i)
				if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
					_prendre()
				return
	elif e is InputEventMouseButton and e.pressed:
		_avancer()


func _input(e: InputEvent) -> void:
	var ok: bool = Touches.appui(e, "agir") or Touches.appui(e, "saut") or (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_ENTER, KEY_SPACE]) or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_A)
	var sens := 0
	if e is InputEventKey and e.pressed and not e.echo:
		sens = int(e.physical_keycode in [KEY_RIGHT, KEY_D]) - int(e.physical_keycode in [KEY_LEFT, KEY_A])
	elif e is InputEventJoypadButton and e.pressed:
		sens = int(e.button_index == JOY_BUTTON_DPAD_RIGHT) - int(e.button_index == JOY_BUTTON_DPAD_LEFT)
	if _phase == "choix" and sens != 0:
		_k = posmod(_k + sens, _portes.size())
		ThemeOnirique.son(_d, 560.0 + 80.0 * _k)
	elif ok:
		if _phase == "choix":
			_prendre()
		else:
			_avancer()
	if not e is InputEventMouse:
		get_viewport().set_input_as_handled()


func prendre(i: int) -> void:
	_k = i
	_t = 9.0
	_prendre()


func _prendre() -> void:
	if _t < 0.8:
		return
	_phase = "mots"
	_i = 0
	_part = 0.0
	ThemeOnirique.son(_d, 930.0, 0.2, -10.0)


func _avancer() -> void:
	var l: Array = _portes[_k].fin
	if _phase == "mots":
		if _part < String(l[_i]).length():
			_part = 999.0
			return
		_i += 1
		_part = 0.0
		if _i >= l.size():
			_phase = "fin"
			_t = 0.0
	elif _phase == "fin" and _t > 1.2:
		_phase = "clos"
		Reseau.pause(false)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		choisi.emit(String(_portes[_k].id))
		queue_free()


func _process(dt: float) -> void:
	_t += dt
	_part += dt * 34.0
	_d.queue_redraw()


func _dessiner() -> void:
	var v := _d.get_viewport_rect().size
	var gras := ThemeOnirique.gras()
	var fin := ThemeOnirique.normal()
	var pas := int(_t * 8.0) if Qualite.o.fremissement else 0
	var c: Color = _portes[_k].couleur
	_d.draw_rect(Rect2(Vector2.ZERO, v), Color(0.02, 0.02, 0.06, minf(_t * 1.6, 1.0) if _phase == "choix" else 1.0))
	if _phase == "choix":
		_d.draw_set_transform(Vector2(v.x * 0.5, v.y * 0.2), -0.03)
		Decoupe.etiquette(_d, Vector2.ZERO, "LE RÉVEIL S'EST TU", 74, NOIR, BLANC, 0.5, 7, pas, OR)
		Decoupe.etiquette(_d, Vector2(20, 54), "ET MAINTENANT ?", 32, BLANC, NOIR, 0.5, 8, 0)
		_d.draw_set_transform(Vector2.ZERO)
		for i in _portes.size():
			var p: Dictionary = _portes[i]
			var on := i == _k
			var r := _boite(i)
			r.position.y += (1.0 - minf(maxf(_t - 0.2 * i, 0.0) * 2.0, 1.0)) * 700.0 - (12.0 if on else 0.0)
			Decoupe.piece(_d, Decoupe.froisser(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y + 10), r.end, Vector2(r.position.x + 6, r.end.y - 8)]), 20 + i, 6.0, pas if on else 0), BLANC if on else Color(0.1, 0.1, 0.17), NOIR if on else Color(p.couleur, 0.7), 5.0, p.couleur if on else Color.TRANSPARENT, Vector2(14, 14))
			# une porte entrouverte, la lumière de l'autre côté
			var o := Vector2(r.get_center().x, r.position.y + 118)
			_d.draw_rect(Rect2(o - Vector2(42, 74), Vector2(84, 148)), NOIR)
			_d.draw_colored_polygon(PackedVector2Array([o + Vector2(-36, -68), o + Vector2(36, -68), o + Vector2(36, 68), o + Vector2(-36, 68)]), p.couleur)
			_d.draw_colored_polygon(PackedVector2Array([o + Vector2(-36, -68), o + Vector2(10 if on else 26, -58), o + Vector2(10 if on else 26, 78), o + Vector2(-36, 68)]), Color(0.18, 0.14, 0.2))
			_d.draw_circle(o + Vector2(2 if on else 17, 8), 4, p.couleur)
			_d.draw_string(gras, Vector2(r.position.x, r.position.y + 238), p.titre, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 36, NOIR if on else BLANC)
			_d.draw_multiline_string(fin, Vector2(r.position.x + 34, r.position.y + 280), p.mot, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 68, 24, 4, Color(NOIR if on else BLANC, 0.8))
		_d.draw_string(fin, Vector2(0, v.y - 40), "GAUCHE / DROITE : CHOISIR     %s : POUSSER LA PORTE     Le monde reste ouvert après." % Touches.nom("agir"), HORIZONTAL_ALIGNMENT_CENTER, v.x, 22, Color(BLANC, 0.6))
	elif _phase == "mots":
		var m: String = _portes[_k].fin[_i]
		for k in 14:
			_d.draw_circle(v * 0.5, 620.0 - k * 40.0, Color(c, 0.012))
		_d.draw_multiline_string(fin, Vector2(v.x * 0.15, v.y * 0.46), m.substr(0, int(_part)), HORIZONTAL_ALIGNMENT_CENTER, v.x * 0.7, 44, 4, Color(0.97, 0.96, 0.9))
		if _part > m.length():
			_d.draw_string(fin, Vector2(0, v.y - 60), "%s : SUITE" % Touches.nom("agir"), HORIZONTAL_ALIGNMENT_CENTER, v.x, 22, Color(BLANC, 0.5))
	else:
		_d.draw_set_transform(v * 0.5, -0.04)
		Decoupe.etiquette(_d, Vector2(0, 30), "FIN", 190, NOIR, BLANC, 0.5, 9, pas, c)
		Decoupe.etiquette(_d, Vector2(30, 100), _portes[_k].titre, 40, BLANC, NOIR, 0.5, 10, 0)
		_d.draw_set_transform(Vector2.ZERO)
		_d.draw_string(fin, Vector2(0, v.y - 60), "Merci d'avoir joué à ONIRIQUE.   %s : retrouver le monde" % Touches.nom("agir"), HORIZONTAL_ALIGNMENT_CENTER, v.x, 26, Color(BLANC, minf(_t, 1.0) * 0.8))
