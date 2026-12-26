class_name Fiche
extends Control
## Fiche personnage (touche C) : le jeu se met en pause. On choisit ses deux spécialités
## (clic gauche = première, clic droit = seconde), on règle leur niveau (− / +) pour tester,
## et on voit ce que chacune rapporte en vie (PV) et en mana à chaque niveau, avec la courbe du duo.

var joueur: Node3D            # Combattant (arène) ou Combat (monde)
var monde := false            # dans le monde : niveaux gagnés seulement, parchemins cachés
var _police: Font
var _cartes := {}             # id -> Rect2
var _boutons := []            # [Rect2, slot, delta]
var _survol := ""
var _curseur := Vector2.ZERO    # manette : point visé


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	_police = ThemeDB.fallback_font
	if ResourceLoader.exists("res://assets/fonts/bc-600.woff2"):
		_police = load("res://assets/fonts/bc-600.woff2")
	visible = false


func ouvrir() -> void:
	_curseur = Vector2.ZERO
	Manette.oublier()
	visible = true
	Reseau.pause(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	queue_redraw()


func fermer() -> void:
	visible = false
	Reseau.pause(false)
	joueur.regler_vue(joueur.iso)


## Manette : croix ou stick pour viser, A première spécialité, X seconde, B fermer
func _input(e: InputEvent) -> void:
	if not visible or not (e is InputEventJoypadButton):
		return
	get_viewport().set_input_as_handled()
	if not e.pressed:
		return
	match e.button_index:
		JOY_BUTTON_A:
			_cliquer(_curseur, true)
		JOY_BUTTON_X:
			_cliquer(_curseur, false)
		JOY_BUTTON_B, JOY_BUTTON_START:
			fermer()


func _viser(p: Vector2) -> void:
	_curseur = p
	_survoler(p)


func _process(dt: float) -> void:
	if visible:
		var d := Manette.pas(dt)
		if d != Vector2i.ZERO:
			var pts := _cartes.values().map(func(r): return (r as Rect2).get_center()) + _boutons.map(func(b): return (b[0] as Rect2).get_center())
			var i := Manette.voisin(_curseur, d, pts)
			if i >= 0:
				_viser(pts[i])
				Sfx.ui("ui_tap")
		size = get_viewport_rect().size
		queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and not Touches.manette:
		_survoler(e.position)
	elif e is InputEventMouseButton and e.pressed:
		_cliquer(e.position, e.button_index == MOUSE_BUTTON_LEFT)
		accept_event()


func _survoler(p: Vector2) -> void:
	_survol = ""
	for id in _cartes:
		if (_cartes[id] as Rect2).has_point(p):
			_survol = id


func _cliquer(p: Vector2, gauche: bool) -> void:
	for b in _boutons:
		if (b[0] as Rect2).has_point(p):
			var i: int = b[1]
			joueur.niveaux_spe[i] = clampi(int(joueur.niveaux_spe[i]) + int(b[2]), 1, Specialites.NIVEAU_MAX)
			joueur.xp[i] = 0.0
			joueur.calculer_stats(true)
			return
	for id in _cartes:
		if (_cartes[id] as Rect2).has_point(p):
			var slot := 0 if gauche else 1
			if joueur.has_method("changer_duo"):
				joueur.changer_duo(slot, id)
				return
			var autre: String = joueur.duo[1 - slot]
			if id == autre:
				joueur.duo[1 - slot] = joueur.duo[slot]       # on échange les deux
			joueur.duo[slot] = id
			joueur.calculer_stats(true)
			return


func _unhandled_key_input(e: InputEvent) -> void:
	if not visible or not (e is InputEventKey) or not e.pressed or e.echo:
		return
	var k: int = e.physical_keycode
	if k == Touches.de("fiche") or k == KEY_C or k == KEY_ESCAPE or k == KEY_TAB:
		fermer()
	get_viewport().set_input_as_handled()


func _texte(p: Vector2, t: String, taille: int, c := Color.WHITE, align := HORIZONTAL_ALIGNMENT_LEFT, larg := -1.0) -> void:
	draw_string_outline(_police, p, t, align, larg, taille, 4, Color(0, 0, 0, 0.55))
	draw_string(_police, p, t, align, larg, taille, c)


func _boite(r: Rect2, a := 0.7, bord := Color(1, 1, 1, 0.08), epais := 1) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.04, 0.045, 0.09, a)
	s.set_corner_radius_all(12)
	s.border_color = bord
	s.set_border_width_all(epais)
	draw_style_box(s, r)


func _draw() -> void:
	if joueur == null:
		return
	var vp := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.025, 0.06, 0.9))
	_texte(Vector2(0, 52), "FICHE PERSONNAGE", 34, Color(1.0, 0.85, 0.55), HORIZONTAL_ALIGNMENT_CENTER, vp.x)
	_texte(Vector2(0, 80), "Deux spécialités : chacune a son niveau (1 à 20) et donne de la vie et de la mana à chaque niveau. %s : 1re spécialité · %s : 2de." % ([Touches.nom_bouton(JOY_BUTTON_A), Touches.nom_bouton(JOY_BUTTON_X)] if Touches.manette else ["Clic gauche", "clic droit"]), 15, Color(1, 1, 1, 0.65), HORIZONTAL_ALIGNMENT_CENTER, vp.x)
	_cartes_dessin(vp)
	_talent(vp)
	_duo(vp)
	if Touches.manette and not _cartes.is_empty():
		if _curseur == Vector2.ZERO:
			_viser((_cartes[joueur.duo[0]] as Rect2).get_center())
		Forge.coins(self, (_cartes[_survol] as Rect2 if _cartes.has(_survol) else Rect2(_curseur - Vector2(18, 14), Vector2(36, 28))).grow(4.0))
	_texte(Vector2(0, vp.y - 20), ("%s : revenir   ·   les niveaux montent en battant des monstres" % (Touches.retour() if Touches.manette else "%s ou Échap" % Touches.nom("fiche")) if monde else "C : revenir au combat   ·   les niveaux montent en battant des adversaires (− / + ici pour essayer)"), 15, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_CENTER, vp.x)


func _cartes_dessin(vp: Vector2) -> void:
	_cartes.clear()
	var ids := Specialites.LISTE.keys()
	var cols := 5
	var w := 192.0
	var h := 128.0
	var gap := 9.0
	var x0 := 20.0
	var y0 := 104.0
	for i in ids.size():
		var id: String = ids[i]
		var s: Dictionary = Specialites.LISTE[id]
		var r := Rect2(x0 + (i % cols) * (w + gap), y0 + int(i / cols) * (h + gap), w, h)
		var slot: int = joueur.duo.find(id)
		var c: Color = s.couleur
		_boite(r, 0.85 if slot >= 0 else 0.6, c if slot >= 0 else (Color(1, 1, 1, 0.3) if id == _survol else Color(1, 1, 1, 0.08)), 2 if slot >= 0 else 1)
		draw_rect(Rect2(r.position + Vector2(12, 14), Vector2(6, 26)), c)
		_texte(r.position + Vector2(26, 34), s.nom, 19, c.lightened(0.25))
		if slot >= 0:
			_texte(r.position + Vector2(0, 34), ["1re", "2de"][slot], 13, Color(1, 0.85, 0.55), HORIZONTAL_ALIGNMENT_RIGHT, w - 12)
		_texte(r.position + Vector2(12, 62), "+%d PV / niveau" % int(s.pv), 14, Color(1, 0.55, 0.55))
		_texte(r.position + Vector2(12, 82), "+%d mana / niveau" % int(s.mana), 14, Color(0.55, 0.7, 1.0))
		Talents.icone(self, id, r.position + Vector2(w - 26, 84), 12.0, Color(s.couleur).lightened(0.2))
		_texte(r.position + Vector2(12, 102), String(Talents.LISTE[id][0]), 13, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_LEFT, w - 20)
		var aff: Array = s.affinites
		var x := r.position.x + 12
		for el in aff:
			Runes.icone(self, String(el), Vector2(x + 7, r.position.y + h - 12), 6.0)
			x += 17
		_cartes[id] = r


## Sous les cartes : le passif et le talent de la classe montrée (sinon ceux du duo)
func _talent(vp: Vector2) -> void:
	var ids: Array = [_survol] if _survol != "" else joueur.duo.duplicate()
	var y := 104.0 + 3 * 137.0 + 12.0
	for id in ids:
		var s: Dictionary = Specialites.LISTE[id]
		var t: Array = Talents.LISTE[id]
		var c := Color(s.couleur).lightened(0.25)
		var r := Rect2(20, y, minf(1000.0, vp.x - 600), 138)
		if r.end.y > vp.y - 44:
			break
		_boite(r, 0.75, Color(s.couleur, 0.6))
		draw_circle(r.position + Vector2(48, 58), 32, Color(s.couleur, 0.25))
		Talents.icone(self, id, r.position + Vector2(48, 58), 22.0, c)
		_texte(r.position + Vector2(96, 32), "%s : %s" % [s.nom, t[0]], 20, c)
		_texte(r.position + Vector2(0, 32), "recharge %d s" % int(t[2]), 15, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 16)
		_texte(r.position + Vector2(96, 56), String(t[1]), 15, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 110)
		_texte(r.position + Vector2(96, 79), "Passif : " + String(s.passif), 15, Color(1, 0.93, 0.75), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 110)
		_texte(r.position + Vector2(96, 101), "Geste, %s : %s" % [Gestes.LISTE[id][0], Gestes.LISTE[id][1]], 15, Color(0.8, 0.95, 1.0), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 110)
		_texte(r.position + Vector2(96, 123), "Niveau 5 : recharge plus courte     Niveau 10 : moitié plus fort     Niveau 15 : deux charges", 13, Color(1, 1, 1, 0.55))
		y += 146.0


func _duo(vp: Vector2) -> void:
	_boutons.clear()
	var r := Rect2(vp.x - 560, 104, 536, vp.y - 160)
	_boite(r, 0.75, Color(1, 0.85, 0.55, 0.3))
	var x := r.position.x + 20
	var y := r.position.y + 40
	_texte(Vector2(x, y), Specialites.titre(joueur.duo[0], joueur.duo[1]), 28, Color(1, 0.85, 0.55))
	y += 34
	var cle := Specialites.synergie(joueur.duo)
	if monde and Specialites.SYNERGIES.has(cle):
		_texte(Vector2(x, y - 6), "Avantage du duo : " + Specialites.SYNERGIES[cle][0], 17, Color(1, 0.93, 0.75))
		_texte(Vector2(x, y + 14), Specialites.SYNERGIES[cle][1], 14, Color(1, 1, 1, 0.75))
		y += 30
	for i in 2:
		var id: String = joueur.duo[i]
		var s: Dictionary = Specialites.LISTE[id]
		var ligne := Rect2(x, y, r.size.x - 40, 40)
		_boite(ligne, 0.6, Color(s.couleur, 0.5))
		_texte(ligne.position + Vector2(12, 26), "%s  niveau %d" % [s.nom, joueur.niveaux_spe[i]], 18, Color(s.couleur).lightened(0.3))
		var moins := Rect2(ligne.end.x - 92, ligne.position.y + 6, 36, 28)
		var plus := Rect2(ligne.end.x - 48, ligne.position.y + 6, 36, 28)
		for b in ([] if monde else [[moins, -1, "−"], [plus, 1, "+"]]):
			draw_rect(b[0], Color(1, 1, 1, 0.1))
			draw_rect(b[0], Color(1, 1, 1, 0.3), false, 1.0)
			_texte((b[0] as Rect2).position + Vector2(0, 21), b[2], 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 36)
			_boutons.append([b[0], i, b[1]])
		var req := Specialites.xp_requise(int(joueur.niveaux_spe[i]))
		var xr := Rect2(ligne.position.x + 220, ligne.position.y + 17, 150, 6)
		draw_rect(xr, Color(0, 0, 0, 0.5))
		draw_rect(Rect2(xr.position, Vector2(xr.size.x * clampf(float(joueur.xp[i]) / req, 0.0, 1.0), xr.size.y)), Color(1, 0.85, 0.4))
		y += 50
	y += 6
	_texte(Vector2(x, y + 14), "Vie maximale", 16, Color(1, 1, 1, 0.8))
	_texte(Vector2(x, y + 14), "%d PV" % int(joueur.pv_max), 22, Color(1, 0.5, 0.5), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 40)
	y += 32
	_texte(Vector2(x, y + 14), "Mana maximale", 16, Color(1, 1, 1, 0.8))
	_texte(Vector2(x, y + 14), "%d (+%.0f / s)" % [int(joueur.mana_max), Specialites.regen_mana(joueur.mana_max)], 22, Color(0.55, 0.7, 1.0), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 40)
	y += 30
	# courbes : vie et mana du duo si les deux spécialités montent ensemble du niveau 1 au niveau 20
	var g := Rect2(x + 34, y + 20, r.size.x - 94, r.end.y - y - 92)
	_texte(Vector2(x, y + 12), "Si les deux spécialités montent ensemble (niveau 1 → 20)", 13, Color(1, 1, 1, 0.6))
	draw_rect(g, Color(0, 0, 0, 0.35))
	var maxi := 0.0
	var pts_pv := PackedVector2Array()
	var pts_mana := PackedVector2Array()
	var vals := []
	for n in range(1, 21):
		var pv := Specialites.pv_max(joueur.duo, [n, n])
		var mn := Specialites.mana_max(joueur.duo, [n, n])
		vals.append([pv, mn])
		maxi = maxf(maxi, maxf(pv, mn))
	maxi = ceil(maxi / 100.0) * 100.0
	for n in 20:
		var px := g.position.x + g.size.x * n / 19.0
		pts_pv.append(Vector2(px, g.end.y - g.size.y * vals[n][0] / maxi))
		pts_mana.append(Vector2(px, g.end.y - g.size.y * vals[n][1] / maxi))
	for k in 5:
		var gy := g.end.y - g.size.y * k / 4.0
		draw_line(Vector2(g.position.x, gy), Vector2(g.end.x, gy), Color(1, 1, 1, 0.07), 1.0)
		_texte(Vector2(g.position.x - 40, gy + 4), str(int(maxi * k / 4.0)), 11, Color(1, 1, 1, 0.5))
	draw_polyline(pts_pv, Color(1, 0.4, 0.4), 3.0, true)
	draw_polyline(pts_mana, Color(0.45, 0.6, 1.0), 3.0, true)
	# position actuelle du joueur
	var moy := (int(joueur.niveaux_spe[0]) + int(joueur.niveaux_spe[1])) * 0.5
	var mx := g.position.x + g.size.x * (moy - 1.0) / 19.0
	draw_line(Vector2(mx, g.position.y), Vector2(mx, g.end.y), Color(1, 0.85, 0.5, 0.5), 1.5)
	_texte(Vector2(g.position.x, g.end.y + 18), "niv 1", 11, Color(1, 1, 1, 0.5))
	_texte(Vector2(g.position.x, g.end.y + 18), "niv 20", 11, Color(1, 1, 1, 0.5), HORIZONTAL_ALIGNMENT_RIGHT, g.size.x)
	_texte(Vector2(g.position.x, g.end.y + 40), "— vie (PV)", 14, Color(1, 0.5, 0.5))
	_texte(Vector2(g.position.x + 120, g.end.y + 40), "— mana", 14, Color(0.55, 0.7, 1.0))
	_texte(Vector2(g.position.x + 220, g.end.y + 40), "Sort niv 10 : %d mana" % int(Specialites.cout_sort(10, joueur.duo, "")), 13, Color(1, 1, 1, 0.6))
