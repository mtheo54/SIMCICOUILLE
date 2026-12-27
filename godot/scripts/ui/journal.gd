class_name Journal
extends Control
## Le journal de quêtes (J), aussi ouvert par le tableau de la place du marché, où l'on accepte les quêtes.
## Première page : l'histoire principale (Trame), chapitre par chapitre. Puis les quêtes secondaires et les missions.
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
const PAGES := [2, 0, 1, 3]
var page := 0                            # 2 : l'histoire ; 0 : les cinq quêtes secondaires ; 1 : missions ; 3 : événements


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
	_tourner(0 if tableau else 2)
	visible = true
	_t = 0.0
	Reseau.pause(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var q := monde.quetes as Quetes
	choix = maxi(q.suivi, 0)
	if tableau:
		for i in range(Quetes.LISTE.size() - 1, -1, -1):
			if not q.acceptee(i) and q.permise(i):
				choix = i
	if page == 0:
		_avis[choix].grab_focus()


func _tourner(p: int) -> void:
	page = p
	for b in _avis + ([_carnet, _bouton] as Array[Button]):
		b.visible = p == 0
	if p == 0 and visible:
		_avis[choix].grab_focus()


func fermer() -> void:
	visible = false
	Reseau.pause(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Le bouton : [texte, possible]
func _action() -> Array:
	var q := monde.quetes as Quetes
	if q.achevee(choix):
		return ["TERMINÉE", false]
	if not q.acceptee(choix):
		if not q.permise(choix):
			return ["NIVEAU %d REQUIS" % Quetes.LISTE[choix].niveau, false]
		return ["ACCEPTER", true] if au_tableau else ["AU TABLEAU, OU CHEZ %s" % String(Paroles.GENS.values().filter(func(g): return g.get("quete", -1) == choix)[0].nom).to_upper(), false]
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
	var tourne: bool = (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_LEFT, KEY_RIGHT, KEY_TAB, KEY_A, KEY_D]) or (e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT])
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and Rect2(760, 6, 830, 62).has_point(e.position):
		tourne = true
	if tourne and not au_tableau:
		ThemeOnirique.son(self, 640.0)
		_t = 0.11
		var recule: bool = (e is InputEventKey and e.physical_keycode in [KEY_LEFT, KEY_A]) or (e is InputEventJoypadButton and e.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_DPAD_LEFT])
		_tourner(PAGES[posmod(PAGES.find(page) + (-1 if recule else 1), PAGES.size())])
		get_viewport().set_input_as_handled()
		return
	var ferme: bool = Touches.appui(e, "journal") or (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE) or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_B)
	if ferme:
		fermer()
		get_viewport().set_input_as_handled()
	elif Touches.appui(e, "agir"):
		if page != 0:
			pass
		elif _carnet.has_focus():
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


## Les onglets, en haut à droite
func _onglets(vp: Vector2) -> void:
	if au_tableau:
		return
	var x := vp.x - 50.0
	for k in [3, 1, 0, 2]:
		var on: bool = page == k
		x -= Decoupe.etiquette(self, Vector2(x, 52), ["QUÊTES SECONDAIRES", "MISSIONS", "HISTOIRE", "ÉVÉNEMENTS"][k], 25 if on else 21, NOIR if on else Color(BLANC, 0.75), BLANC if on else NOIR, 1.0, 21 + k, _pas() if on else 0, Missions.OR if on else Color.TRANSPARENT) + 16.0


## Page 3 : Événements du monde (même DA papier découpé Decoupe que le reste du journal)
func _page_evenements(vp: Vector2) -> void:
	var c := ThemeOnirique.OR
	var gras := ThemeOnirique.gras()
	var norm := ThemeOnirique.normal()
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.04, 0.03, 0.1, 0.8))
	draw_colored_polygon(PackedVector2Array([Vector2(640, -10), Vector2(1010, -10), Vector2(780, vp.y + 10), Vector2(410, vp.y + 10)]), Color(c, 0.38))
	draw_set_transform(Vector2(50, 130), -0.045)
	Decoupe.etiquette(self, Vector2.ZERO, "ÉVÉNEMENTS", 64, NOIR, BLANC, 0.0, 7, _pas(), c)
	draw_set_transform(Vector2.ZERO)
	var prochain := ceili(monde.evenements._timer) if monde.evenements else 0
	var etat_fkc := "À DÉCOUVRIR (PLACE DU MARCHÉ)"
	if monde.fkc:
		etat_fkc = {"suit": "EN COURS — PARLE À L'EMPLOYÉ DU FKC", "boss": "EN COMBAT — GÉRARD EN SKATE !", "fini": "TERMINÉE"}.get(monde.fkc.etat, etat_fkc)
	var etat_pan := "LE LEVIER EST ROUILLÉ"
	var texte_pan := "Au milieu de la place, une vieille plaque de pierre et un levier plus haut que toi. Personne au village ne sait qui l'a posée là, ni pourquoi elle regarde le ciel."
	if monde.trame.jour or Partie.dev:
		etat_pan = "TIRE LE LEVIER" if monde.combat.pretendants == 0 else "%d PRÉTENDANT%s SUR 3" % [monde.combat.pretendants, "S" if monde.combat.pretendants > 1 else ""]
		texte_pan = "La plaque monte jusqu'au palais du ciel. Trois prétendants l'ont mis en ruine et y font la loi. Traverse ce qui reste, pousse la Porte, et va leur parler."
	var cartes := [
		["LA PLAQUE DE LA PLACE", etat_pan, texte_pan, Color(0.98, 0.76, 0.18)],
		["ÉVÉNEMENTS MONDIAUX", "PROCHAIN DANS %d S" % maxi(prochain, 0), "Hors de la ville, toutes les 3 minutes : Pluie de météores dorés, Train fou BB-26000 dans la plaine ou Prime dorée (chaque orbe vaut une part de ton prochain niveau).", Color(1.0, 0.56, 0.16)],
		["L'AFFAIRE DU FKC", etat_fkc, "Passe devant le restaurant FKC près de la place du marché, parle à l'employé et affronte Gérard en skate + AK-47.", Color(0.92, 0.22, 0.22)],
	]
	for i in cartes.size():
		var d: Array = cartes[i]
		var col: Color = d[3]
		var y := 185.0 + float(i) * 195.0
		var feuille := Decoupe.froisser(Decoupe.biais(Vector2(66, y), minf(vp.x - 140.0, 1380.0), 168.0, 16.0), 91 + i, 4.0)
		Decoupe.piece(self, feuille, BLANC, NOIR, 4.5, col, Vector2(12, 12))
		draw_string(gras, Vector2(104, y + 54), String(d[0]), HORIZONTAL_ALIGNMENT_LEFT, 720, 38, NOIR)
		Decoupe.etiquette(self, Vector2(102, y + 92), String(d[1]), 20, BLANC, NOIR, 0.0, 95 + i, 0, col)
		draw_multiline_string(norm, Vector2(104, y + 124), String(d[2]), HORIZONTAL_ALIGNMENT_LEFT, minf(vp.x - 240.0, 1240.0), 22, 2, Color(NOIR, 0.82))
	draw_string(norm, Vector2(56, vp.y - 26), "%s OU %s : FERMER     %s : CHANGER D'ONGLET" % [Touches.nom("journal"), Touches.retour(), "LB / RB" if Touches.manette else "TAB"], HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(BLANC, 0.6))
	_onglets(vp)


## L'histoire : le fil et ses nœuds à gauche, le chapitre en cours à droite
func _page_histoire(vp: Vector2) -> void:
	var t: Trame = monde.trame
	var gras := ThemeOnirique.gras()
	var c := Trame.OR
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.04, 0.03, 0.1, 0.8))
	draw_colored_polygon(PackedVector2Array([Vector2(640, -10), Vector2(1010, -10), Vector2(780, vp.y + 10), Vector2(410, vp.y + 10)]), Color(c, 0.4))
	draw_set_transform(Vector2(50, 130), -0.045)
	Decoupe.etiquette(self, Vector2.ZERO, "LE FIL D'OR", 64, NOIR, BLANC, 0.0, 7, _pas(), c)
	draw_set_transform(Vector2.ZERO)
	var pas := minf((vp.y - 240.0) / Trame.CHAPITRES.size(), 43.0)
	var noeuds := PackedVector2Array()
	for i in Trame.CHAPITRES.size():
		noeuds.append(Vector2(86 + sin(i * 1.9) * 14.0, 190.0 + i * pas))
	draw_polyline(noeuds, Color(NOIR, 0.9), 9.0, true)
	draw_polyline(noeuds, Color(c, 0.22), 4.0, true)
	if t.n > 0:
		draw_polyline(noeuds.slice(0, mini(t.n + 1, noeuds.size())), c, 5.0, true)
	for i in Trame.CHAPITRES.size():
		var p := noeuds[i]
		var fait := i < t.n
		var ici := i == t.n
		draw_circle(p, 15.0 if ici else 10.0, NOIR)
		draw_circle(p, (11.0 + sin(_t * 4.0) * 1.5) if ici else 6.5, c if fait or ici else Color(0.4, 0.38, 0.45))
		var titre := String(Trame.CHAPITRES[i].titre) if i <= t.n else "? ? ?"
		if ici:
			Decoupe.etiquette(self, p + Vector2(34, 9), titre.to_upper(), 27, NOIR, BLANC, 0.0, 400 + i, _pas(), c)
		else:
			draw_string(gras, p + Vector2(30, 8), titre, HORIZONTAL_ALIGNMENT_LEFT, 440, 22, Color(BLANC, 0.85 if fait else 0.35))
	var x := 690.0
	var l := 850.0
	Decoupe.piece(self, Decoupe.froisser(PackedVector2Array([Vector2(x + 14, 92), Vector2(x + l + 10, 80), Vector2(x + l - 6, 840), Vector2(x - 8, 828)]), 88, 6.0), BLANC, NOIR, 5.0, c, Vector2(16, 16))
	var ch: Dictionary = Trame.CHAPITRES[mini(t.n, Trame.CHAPITRES.size() - 1)]
	Decoupe.etiquette(self, Vector2(x + 46, 142), "ACTE %d   %s" % [ch.acte, Trame.ACTES[ch.acte]], 22, BLANC, NOIR, 0.0, 420)
	draw_string(gras, Vector2(x + 48, 212), String(ch.titre).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, l - 90, 56, NOIR)
	draw_multiline_string(ThemeOnirique.normal(), Vector2(x + 48, 262), ch.texte, HORIZONTAL_ALIGNMENT_LEFT, l - 100, 28, 6, Color(NOIR, 0.85))
	if not t.finie() and ch.but != "":
		draw_string(gras, Vector2(x + 48, 470), "MAINTENANT", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(NOIR, 0.55))
		draw_multiline_string(gras, Vector2(x + 48, 508), t.consigne(), HORIZONTAL_ALIGNMENT_LEFT, l - 100, 32, 2, NOIR)
		var niv := t.niveau_requis()
		if niv > 0:
			Decoupe.etiquette(self, Vector2(x + 46, 600), "NIVEAU CONSEILLÉ %d     TOI %d" % [niv, monde.combat.niveau_heros()], 24, NOIR, c if t.manque() == "" else Color(1.0, 0.55, 0.45), 0.0, 421)
	draw_multiline_string(ThemeOnirique.normal(), Vector2(x + 48, 700), "Va où tu veux : le pays ne se ferme jamais. Un grand boss se défie quand tu veux, dans la difficulté que tu veux, et les missions des habitants sont le meilleur chemin. Le fil d'or, lui, mène toujours à la suite.", HORIZONTAL_ALIGNMENT_LEFT, l - 110, 22, 4, Color(NOIR, 0.6))
	draw_string(ThemeOnirique.normal(), Vector2(56, vp.y - 26), "%s OU %s : FERMER     %s : QUÊTES SECONDAIRES" % [Touches.nom("journal"), Touches.retour(), "LB / RB" if Touches.manette else "TAB"], HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(BLANC, 0.6))
	_onglets(vp)


func _page_missions(vp: Vector2) -> void:
	var m: Missions = monde.missions
	var gras := ThemeOnirique.gras()
	var c := Missions.OR
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.04, 0.03, 0.1, 0.8))
	draw_colored_polygon(PackedVector2Array([Vector2(640, -10), Vector2(1010, -10), Vector2(780, vp.y + 10), Vector2(410, vp.y + 10)]), Color(c, 0.4))
	draw_set_transform(Vector2(50, 130), -0.045)
	Decoupe.etiquette(self, Vector2.ZERO, "RENOMMÉE", 64, NOIR, BLANC, 0.0, 7, _pas(), c)
	draw_set_transform(Vector2.ZERO)
	# à gauche : les rangs et ce qu'ils donnent
	var r := m.rang()
	for i in Missions.RANGS.size():
		var g: Array = Missions.RANGS[i]
		var y := 176.0 + i * 80.0
		var on := i == r
		var a := 1.0 - pow(1.0 - clampf(_t * 4.0 - i * 0.1, 0.0, 1.0), 3.0)
		var p := Vector2(56 + (18 if on else 0) - (1.0 - a) * 700.0, y)
		Decoupe.piece(self, Decoupe.froisser(Decoupe.biais(p, 500, 70, 12), 60 + i, 3.0, _pas() if on else 0), BLANC if on else Color(NOIR, 0.92 if i < r else 0.7), NOIR if on else Color(c, 0.8 if i < r else 0.25), 3.0, c if on else Color.TRANSPARENT, Vector2(10, 9))
		var encre := NOIR if on else Color(BLANC, 1.0 if i < r else 0.45)
		draw_string(gras, p + Vector2(84, 32), String(g[1]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, 390, 26, encre)
		draw_string(ThemeOnirique.normal(), p + Vector2(84, 57), String(g[2]) if g[2] != "" else "Personne ne connaît encore ton nom", HORIZONTAL_ALIGNMENT_LEFT, 390, 20, Color(encre, encre.a * 0.8))
		draw_string(gras, p + Vector2(12, 46), str(g[0]), HORIZONTAL_ALIGNMENT_CENTER, 62, 32, c if not on else NOIR)
	var x := 690.0
	var l := 850.0
	Decoupe.piece(self, Decoupe.froisser(PackedVector2Array([Vector2(x + 14, 92), Vector2(x + l + 10, 80), Vector2(x + l - 6, 840), Vector2(x - 8, 828)]), 88, 6.0), BLANC, NOIR, 5.0, c, Vector2(16, 16))
	# la mission en cours
	var li := m.ligne()
	if li.is_empty():
		draw_string(gras, Vector2(x + 48, 158), "PAS DE MISSION EN COURS", HORIZONTAL_ALIGNMENT_LEFT, l - 90, 44, NOIR)
		draw_multiline_string(ThemeOnirique.normal(), Vector2(x + 48, 200), "Un losange doré flotte au-dessus de ceux qui ont quelque chose à demander.", HORIZONTAL_ALIGNMENT_LEFT, l - 100, 24, 3, Color(NOIR, 0.75))
	else:
		draw_string(gras, Vector2(x + 48, 158), String(li[0]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, l - 90, 46, NOIR)
		Decoupe.etiquette(self, Vector2(x + 46, 200), "POUR %s" % String(Paroles.GENS[m.active.qui].nom).to_upper(), 22, BLANC, NOIR, 0.0, 45)
		draw_multiline_string(ThemeOnirique.normal(), Vector2(x + 48, 240), "%s%s" % [li[1], "   (%d sur %d)" % [li[2], li[3]] if int(li[3]) > 1 else ""], HORIZONTAL_ALIGNMENT_LEFT, l - 100, 26, 2, Color(NOIR, 0.85))
	# les gens : missions faites, rêves rendus
	draw_string(gras, Vector2(x + 48, 318), "CEUX QUI COMPTENT SUR TOI", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(NOIR, 0.6))
	var k := 0
	for id in Paroles.GENS:
		var f: Dictionary = Paroles.GENS[id]
		var n := 0
		var fait := 0
		for q in Paroles.MISSIONS:
			if q.qui == id:
				n += 1
				fait += int(m.faites.has(q.id))
		if n == 0:
			continue
		var p := Vector2(x + 48 + (k % 3) * 256.0, 340.0 + (k / 3) * 60.0)
		draw_colored_polygon(Decoupe.froisser(Decoupe.biais(p, 240, 50, 8), 70 + k, 2.0), Color(f.couleur, 0.3 if fait < n else 0.75))
		draw_string(gras, p + Vector2(18, 24), String(f.nom).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, 160, 21, NOIR)
		draw_string(ThemeOnirique.normal(), p + Vector2(16, 43), String(f.metier), HORIZONTAL_ALIGNMENT_LEFT, 170, 16, Color(NOIR, 0.65))
		draw_string(gras, p + Vector2(160, 34), "%d/%d" % [fait, n], HORIZONTAL_ALIGNMENT_RIGHT, 66, 26, NOIR)
		k += 1
	var y2 := 340.0 + ceilf(k / 3.0) * 60.0 + 34.0
	draw_string(gras, Vector2(x + 48, y2), "RÊVES RENDUS EN BAS   %d / %d     (vie +%d %%)" % [m.reves.size(), Paroles.REVES.size(), 3 * m.reves.size()], HORIZONTAL_ALIGNMENT_LEFT, l - 100, 26, Color(NOIR, 0.6))
	k = 0
	for id in Paroles.GENS:
		var f: Dictionary = Paroles.GENS[id]
		if not f.has("reve"):
			continue
		var rendu: bool = m.reves.has(f.reve)
		var battu: bool = monde.combat.boss_vaincus.has(f.reve)
		var p := Vector2(x + 48 + (k % 3) * 256.0, y2 + 16.0 + (k / 3) * 50.0)
		draw_colored_polygon(Decoupe.froisser(Decoupe.biais(p, 240, 42, 8), 90 + k, 2.0), Color(f.couleur, 0.75) if rendu else Color(NOIR, 0.2 if battu else 0.1))
		draw_string(gras, p + Vector2(18, 28), (Paroles.REVES[f.reve].titre as String).to_upper() if battu else "???", HORIZONTAL_ALIGNMENT_LEFT, 214, 17, Color(NOIR, 1.0 if battu else 0.5))
		k += 1
	if m.contrat > 0:
		Decoupe.etiquette(self, Vector2(x + l - 60, 822), "CONTRATS DE BERTHE : %d" % m.contrat, 20, BLANC, NOIR, 1.0, 99)
	draw_string(ThemeOnirique.normal(), Vector2(56, vp.y - 26), "%s OU %s : FERMER     %s : HISTOIRE" % [Touches.nom("journal"), Touches.retour(), "LB / RB" if Touches.manette else "TAB"], HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(BLANC, 0.6))
	_onglets(vp)


func _draw() -> void:
	var vp := get_viewport_rect().size
	if page == 1:
		_page_missions(vp)
		return
	if page == 2:
		_page_histoire(vp)
		return
	if page == 3:
		_page_evenements(vp)
		return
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
	draw_string(ThemeOnirique.normal(), Vector2(56, vp.y - 26), "%s OU %s : FERMER%s" % [Touches.nom("journal"), Touches.retour(), "" if au_tableau else "     %s : MISSIONS" % ("LB / RB" if Touches.manette else "TAB")], HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(BLANC, 0.6))
	_onglets(vp)
