class_name Grimoire
extends Control
## Le grand livre (B, ou le menu de pause) : toutes les formules, rune par rune, les armes et ce que fait chaque pièce.
## Quatre chapitres. À gauche la liste, à droite la page choisie. Ce qu'on n'a pas trouvé reste caché, avec un indice.
## Rien de secret n'y figure : la Lune et le Soleil n'apparaissent que chez celui qui les a gagnés.

const CUIR := Color(0.3, 0.11, 0.09)
const PAPIER := Color(0.95, 0.89, 0.76)
const ENCRE := Color(0.2, 0.11, 0.07)
const ROUGE := Color(0.72, 0.13, 0.1)
const OR := Color(0.93, 0.66, 0.16)
const CHAPITRES := ["SORTS", "FORMULES OUBLIÉES", "ARMES", "RUNES ET PIÈCES"]
const PAR_PAGE := 26
const PAS := 42.0
## Où dorment les pages et les armes
const OU := {"prairie": "dans la prairie", "foret": "au fond d'une forêt", "marais": "dans les marais", "desert": "dans le désert", "toundra": "dans la neige de la toundra", "montagne": "en haut des montagnes",
	"enchantee": "sous les arbres de la forêt enchantée", "village": "tout près du village", "mine0": "au fond de la mine de cuivre, dans la montagne", "mine1": "au fond de la mine de glace, dans la toundra",
	"mine2": "au fond de la mine de braise, dans le désert", "mine3": "au fond de la mine de cristal, dans la forêt enchantée", "ville0": "quelque part dans la ville du dessous", "ville1": "quelque part dans la ville du dessous",
	"ville2": "quelque part dans la ville du dessous", "ville3": "quelque part dans la ville du dessous"}

var monde: Node
var chapitre := 0
var choisi := 0
var _liste: Array = []
var _zones: Array = []                  # [rectangle, genre, valeur] : ce qui se clique, en repère du livre
var _t := 0.0
var _tourne := 0.0
var _avant := Input.MOUSE_MODE_CAPTURED


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func ouvrir(ch := -1, nom := "") -> void:
	if ch >= 0:
		chapitre = ch
	_remplir()
	if nom != "":
		choisi = maxi(_liste.find_custom(func(x: Dictionary) -> bool: return x.nom == nom), 0)
	visible = true
	_t = 0.0
	_tourne = 0.0
	Reseau.pause(true)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if Touches.manette else Input.MOUSE_MODE_VISIBLE
	ThemeOnirique.son(self, 300.0, 0.12)


func fermer() -> void:
	visible = false
	Reseau.pause(false)
	Input.mouse_mode = _avant


func _trouve(cle: String) -> bool:
	return monde.combat.maitrise.tout_debloque or monde.combat.maitrise.trouvailles.has(cle)


func _remplir() -> void:
	_liste.clear()
	var c: Combat = monde.combat
	match chapitre:
		0:
			for x in Runes.RECETTES:
				var cache: bool = monde.forge._cache(x.nom)
				if cache and not Runes.PARCHEMINS.has(x.nom):
					continue                  # on ne dit même pas qu'ils existent
				_liste.append({"nom": x.nom, "genre": "sort", "cache": cache, "rang": x.chemin.size(), "chemin": x.chemin})
		1:
			for x in Runes.OUBLIES:
				_liste.append({"nom": x.nom, "genre": "sort", "cache": not _trouve("page:" + x.nom), "rang": x.chemin.size(), "chemin": x.chemin, "desc": x.desc, "ou": Mines.ou_page(x.nom)})
		2:
			for x in Armes.RELIQUES:
				_liste.append({"nom": x.nom, "genre": "arme", "cache": not _trouve("arme:" + x.nom), "grille": Armes.grille_relique(x), "desc": x.desc, "ou": x.ou, "relique": true, "famille": _famille()})
			for f: String in ([c.duo[0]] if c.avec_magie() else c.duo):
				for p in Armes.plans(f):
					var g := Armes.grille_de(p, f)
					_liste.append({"nom": p.nom, "genre": "arme", "cache": false, "grille": g, "desc": "Arme de la classe %s." % Specialites.nom(f).to_lower(), "famille": f})
		3:
			for t in [Runes.ELEMENTS, Runes.FORMES, Runes.MODIFS]:
				for id in t:
					if not monde.forge._voilee(id):
						_liste.append({"nom": Runes.nom_de(id), "genre": "rune", "id": id, "cache": false})
			for t in [Armes.COEURS, Armes.ARTS, Armes.PIECES]:
				for id in t:
					if not (t[id] as Dictionary).has("secret") or monde.forge.atelier._connu(id):
						_liste.append({"nom": Armes.nom_de(id), "genre": "piece", "id": id, "cache": false})
	choisi = clampi(choisi, 0, maxi(_liste.size() - 1, 0))


## La classe dont on tient l'arme
func _famille() -> String:
	return monde.combat.emplacement_arme()[0]


func _chapitre(i: int) -> void:
	chapitre = posmod(i, CHAPITRES.size())
	choisi = 0
	_tourne = 0.0
	_remplir()
	ThemeOnirique.son(self, 360.0 + 50.0 * chapitre)


func _aller(d: int) -> void:
	var q := clampi(choisi + d, 0, _liste.size() - 1)
	if q != choisi:
		if q / PAR_PAGE != choisi / PAR_PAGE:
			_tourne = 0.0
		choisi = q
		ThemeOnirique.son(self, 520.0, 0.05)


## Peut-on se servir de la page ouverte ? "" si oui, sinon pourquoi
func _refus(x: Dictionary) -> String:
	var c: Combat = monde.combat
	if x.cache:
		return "À DÉCOUVRIR"
	if x.genre == "sort":
		if not c.avec_magie():
			return "IL FAUT UN MAGICIEN DANS TON DUO"
		var m: Array = c.maitrise.manque(Runes.compiler(Runes.grille_de(x.nom)))
		return "" if m.is_empty() else ("IL FAUT " + Maitrise.texte_manque(m)).to_upper()
	if x.genre == "arme":
		var m: String = c.manque_arme(Armes.compiler(x.famille, x.grille))
		return "" if m == "" else ("IL FAUT " + m).to_upper()
	return "—"


func _prendre() -> void:
	if _liste.is_empty():
		return
	var x: Dictionary = _liste[choisi]
	if _refus(x) != "":
		ThemeOnirique.son(self, 140.0, 0.15)
		return
	var c: Combat = monde.combat
	if x.genre == "sort":
		var i: int = clampi(c.choix, 0, c.grilles.size() - 1)
		c.grilles[i] = Runes.grille_de(x.nom)
		c.recompiler()
		c.choisir(i)
		c.arene.message("%s, à l'emplacement %d." % [x.nom, i + 1], Color(1.0, 0.85, 0.4))
	else:
		c.armes_de(x.famille)[2] = (x.grille as Dictionary).duplicate()
		c.choix_arme[x.famille] = 2
		c.recompiler()
		c.choisir(c.choix if c.avec_magie() else c.duo.find(x.famille) * 3 + 2)
		c.arene.message("%s en main (troisième arme : %s)." % [x.nom, Specialites.nom(x.famille)], Color(1.0, 0.85, 0.4))
	c.sauver()
	ThemeOnirique.son(self, 880.0, 0.16)
	fermer()


func _input(e: InputEvent) -> void:
	if not visible or _t < 0.2:
		return
	var o := _origine()
	if Touches.cran(e, "ui_left"):
		_aller(-PAR_PAGE / 2)
	elif Touches.cran(e, "ui_right"):
		_aller(PAR_PAGE / 2)
	elif Touches.cran(e, "ui_up"):
		_aller(-1)
	elif Touches.cran(e, "ui_down"):
		_aller(1)
	elif e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		_chapitre(chapitre + (1 if e.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1))
	elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_TAB:
		_chapitre(chapitre + (-1 if e.shift_pressed else 1))
	elif e is InputEventKey and e.pressed and Touches.appui(e, "livre") or e.is_action_pressed("ui_cancel"):
		fermer()
	elif e.is_action_pressed("ui_accept"):
		_prendre()
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_aller(1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_aller(-1)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			for z in _zones:
				if (z[0] as Rect2).has_point(e.position - o):
					match z[1]:
						"chapitre": _chapitre(z[2])
						"ligne": _aller(z[2] - choisi)
						"page": _aller(z[2] * PAR_PAGE - choisi)
						"prendre": _prendre()
					break
	else:
		return
	get_viewport().set_input_as_handled()


func _process(dt: float) -> void:
	if not visible:
		return
	_t += dt
	_tourne += dt
	size = get_viewport_rect().size
	queue_redraw()


func _origine() -> Vector2:
	var arrive := 1.0 - pow(1.0 - clampf(_t * 3.5, 0.0, 1.0), 3.0)
	return Vector2(size.x * 0.5, size.y * 0.5 + 6.0 + (1.0 - arrive) * 600.0)


func _dire(p: Vector2, t: String, taille: int, c: Color, l := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT, gras := false) -> void:
	draw_string(ThemeOnirique.gras() if gras else ThemeOnirique.normal(), p, t, align, l, taille, c)


func _logo(x: Dictionary, p: Vector2, r: float, a := 1.0) -> void:
	match x.genre:
		"sort":
			Logos.sort(self, Runes.compiler(Runes.grille_de(x.nom)), p, r, Color(1, 1, 1, a))
		"arme":
			var g: Dictionary = x.grille
			var art: String = g.values().filter(func(id: String) -> bool: return Armes.ARTS.has(id))[0] if g.values().any(func(id: String) -> bool: return Armes.ARTS.has(id)) else g[Armes.CENTRE]
			draw_circle(p, r, Color(ENCRE, a))
			draw_set_transform(_origine())
			Armes.icone(self, art, p, r * 0.68, a)
		"rune":
			draw_circle(p, r, Color(ENCRE, a))
			Runes.icone(self, x.id, p, r * 0.66, a)
		"piece":
			draw_circle(p, r, Color(ENCRE, a))
			Armes.icone(self, x.id, p, r * 0.68, a)


func _draw() -> void:
	var vp := size
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.05, 0.02, 0.015, 0.88))
	var o := _origine()
	draw_set_transform(o)
	_zones.clear()
	# les signets des chapitres, derrière la couverture
	var x := -640.0
	for i in CHAPITRES.size():
		var l := ThemeOnirique.gras().get_string_size(CHAPITRES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x + 46.0
		var on := i == chapitre
		var haut := -452.0 if on else -438.0
		draw_colored_polygon(PackedVector2Array([Vector2(x + 8, haut), Vector2(x + l - 4, haut - 3), Vector2(x + l, -372), Vector2(x, -372)]), OR if on else Color(0.55, 0.2, 0.15))
		_dire(Vector2(x + 23, haut + 38), CHAPITRES[i], 27, ENCRE if on else PAPIER, -1, HORIZONTAL_ALIGNMENT_LEFT, true)
		_zones.append([Rect2(x, -456, l, 80), "chapitre", i])
		x += l + 12.0
	Decoupe.piece(self, Decoupe.froisser(PackedVector2Array([Vector2(-704, -388), Vector2(700, -394), Vector2(708, 396), Vector2(-698, 402)]), 5, 4.0), CUIR, OR, 4.0, Color(0, 0, 0, 0.5), Vector2(18, 18))
	draw_set_transform(o)
	for s in [-1.0, 1.0]:
		for k in 4:
			draw_colored_polygon(PackedVector2Array([Vector2(0, -366 + k * 2), Vector2(s * (682 - k * 5), -362 + k * 3), Vector2(s * (676 - k * 5), 368 - k * 2), Vector2(0, 374 - k * 2)]), PAPIER.darkened(0.2 - 0.065 * k))
	for k in 16:
		for s in [-1.0, 1.0]:
			draw_line(Vector2(s * k * 3.0, -360), Vector2(s * k * 3.0, 366), Color(0.35, 0.2, 0.1, 0.16 * (1.0 - k / 16.0)), 3.0)
	if _liste.is_empty():
		return
	_page_liste(o)
	_page_detail(_liste[choisi])
	draw_set_transform(Vector2.ZERO)
	var bas := "FLÈCHES : CHOISIR     LB / RB : CHAPITRE     A : PRENDRE     B : FERMER" if Touches.manette else "FLÈCHES OU SOURIS : CHOISIR     TAB : CHAPITRE     ENTRÉE : PRENDRE     %s : FERMER" % Touches.nom("livre")
	Decoupe.etiquette(self, Vector2(vp.x * 0.5, vp.y - 26.0), bas, 22, Decoupe.NOIR, Decoupe.BLANC, 0.5, 12, 0, OR)


func _page_liste(o: Vector2) -> void:
	var a := clampf(_tourne * 4.0, 0.0, 1.0)
	var trouves := _liste.filter(func(z: Dictionary) -> bool: return not z.cache).size()
	_dire(Vector2(-640, -314), CHAPITRES[chapitre], 40, ENCRE, 420, HORIZONTAL_ALIGNMENT_LEFT, true)
	_dire(Vector2(-240, -316), "%d / %d" % [trouves, _liste.size()] if trouves < _liste.size() else "COMPLET" if chapitre in [1] else "", 25, Color(ROUGE, 0.9), 200, HORIZONTAL_ALIGNMENT_RIGHT, true)
	draw_line(Vector2(-640, -296), Vector2(-40, -298), Color(ENCRE, 0.5), 2.0)
	var pg: int = choisi / PAR_PAGE
	for k in PAR_PAGE:
		var i := pg * PAR_PAGE + k
		if i >= _liste.size():
			break
		var x: Dictionary = _liste[i]
		var col: int = k / (PAR_PAGE / 2)
		var r := Rect2(-644 + col * 304, -284 + (k % (PAR_PAGE / 2)) * PAS, 298, PAS - 2)
		var on := i == choisi
		if on:
			Decoupe.piece(self, Decoupe.froisser(Decoupe.biais(r.position, r.size.x - 6, r.size.y, 8), i + 3, 2.5), ENCRE)
			draw_set_transform(o)
		if x.cache:
			draw_circle(r.position + Vector2(22, 20), 15, Color(ENCRE, 0.18 * a))
			_dire(r.position + Vector2(17, 28), "?", 22, Color(PAPIER if on else ENCRE, 0.7 * a), -1, HORIZONTAL_ALIGNMENT_LEFT, true)
		else:
			_logo(x, r.position + Vector2(22, 20), 17.0, a)
		_dire(r.position + Vector2(46, 28), "? ? ?" if x.cache else String(x.nom), 21, Color(PAPIER if on else ENCRE, (0.55 if x.cache else 1.0) * a), 206)
		if x.has("rang"):
			_dire(r.position + Vector2(250, 27), "R%d" % x.rang, 16, Color(OR if on else ROUGE, 0.8 * a), 38, HORIZONTAL_ALIGNMENT_RIGHT)
		_zones.append([r, "ligne", i])
	var n: int = ceili(float(_liste.size()) / PAR_PAGE)
	for i in n if n > 1 else 0:
		var c := Vector2(-340 + (i - (n - 1) * 0.5) * 40.0, 316)
		draw_circle(c, 9, Color(ENCRE, 1.0 if i == pg else 0.3))
		_zones.append([Rect2(c - Vector2(18, 18), Vector2(36, 36)), "page", i])


## Une petite grille d'hexagones, à l'encre : les runes à leur place, numérotées dans l'ordre où on les pose
func _croquis(c: Vector2, cases_: Array, armes: bool, montre: int, t: float) -> void:
	var occupe := {}
	for k in cases_:
		occupe[k[0]] = true
	for k in Runes.cases():
		if occupe.has(k) or maxi(maxi(absi(k.x), absi(k.y)), absi(k.x + k.y)) > 2:
			continue
		var h := _hexa(c + Runes.vers_pixel(k, t), t * 0.84)
		draw_polyline(h, Color(ENCRE, 0.13), 1.5, true)
	for i in cases_.size() - 1:
		for j in range(i + 1, cases_.size()):
			if Runes.voisins(cases_[i][0]).has(cases_[j][0]):
				draw_line(c + Runes.vers_pixel(cases_[i][0], t), c + Runes.vers_pixel(cases_[j][0], t), Color(ROUGE, 0.55), 5.0)
	for i in cases_.size():
		var p := c + Runes.vers_pixel(cases_[i][0], t)
		var id: String = cases_[i][1]
		var h := _hexa(p, t * 0.86)
		draw_colored_polygon(h.slice(0, 6), Color(0.13, 0.075, 0.06))
		if i >= montre:
			_dire(p + Vector2(-t, t * 0.3), "?", int(t * 0.9), Color(PAPIER, 0.5), t * 2.0, HORIZONTAL_ALIGNMENT_CENTER, true)
			continue
		draw_polyline(h, Armes.couleur_de(id) if armes else Runes.couleur_de(id), 2.5, true)
		if armes:
			Armes.icone(self, id, p, t * 0.46)
		else:
			Runes.icone(self, id, p, t * 0.44)
		var q := p + Vector2(t * 0.56, -t * 0.6)
		draw_circle(q, 12, PAPIER)
		draw_arc(q, 12, 0, TAU, 20, ENCRE, 1.5, true)
		_dire(q + Vector2(-12, 7), str(i + 1), 18, ENCRE, 24, HORIZONTAL_ALIGNMENT_CENTER, true)


func _hexa(p: Vector2, r: float) -> PackedVector2Array:
	var l := PackedVector2Array()
	for i in 7:
		l.append(p + Vector2.from_angle(PI / 6.0 + i * PI / 3.0) * r)
	return l


func _page_detail(x: Dictionary) -> void:
	var g := 48.0
	var l := 588.0
	var c: Combat = monde.combat
	if x.genre in ["rune", "piece"]:
		_logo(x, Vector2(g + l * 0.5, -150), 96.0)
		var armes: bool = x.genre == "piece"
		_dire(Vector2(g, 10), String(x.nom).to_upper(), 48, ENCRE, l, HORIZONTAL_ALIGNMENT_CENTER, true)
		var genre: String = {"element": "Élément : la matière du sort", "forme": "Forme : comment il part", "modif": "Modificateur : il s'ajoute, plusieurs fois si tu veux"}.get(Runes.type_de(x.id), "") if not armes else \
			("Cœur : une seule par arme, au centre" if Armes.COEURS.has(x.id) else ("Technique : une seule par arme" if Armes.ARTS.has(x.id) else "Pièce : à mettre par deux, de part et d'autre du cœur"))
		_dire(Vector2(g, 46), genre, 22, ROUGE, l, HORIZONTAL_ALIGNMENT_CENTER)
		draw_multiline_string(ThemeOnirique.normal(), Vector2(g + 20, 100), Armes.desc_de(x.id) if armes else Runes.desc_de(x.id), HORIZONTAL_ALIGNMENT_CENTER, l - 40, 27, 5, ENCRE)
		_dire(Vector2(g, 330), "À poser %s (%s)" % ["à l'atelier" if armes else "à la Forge", Touches.nom("forge")], 20, Color(ENCRE, 0.6), l, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var nom: String = "FORMULE INCONNUE" if x.cache and x.genre == "sort" else ("ARME INCONNUE" if x.cache else String(x.nom).to_upper())
	var t := 46
	while ThemeOnirique.gras().get_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x > l - 76 and t > 24:
		t -= 2
	if not x.cache:
		_logo(x, Vector2(g + 32, -318), 34.0)
	_dire(Vector2(g + (76 if not x.cache else 0), -302), nom, t, ENCRE, l, HORIZONTAL_ALIGNMENT_LEFT, true)
	var cases_: Array = []
	var ligne := ""
	var desc: String = x.get("desc", "")
	if x.genre == "sort":
		cases_ = x.chemin
		var r := Runes.compiler(Runes.grille_de(x.nom))
		ligne = "Rang %d, %s" % [r.niveau, Maitrise.nom_rang(int(r.niveau)).to_lower()]
		if not x.cache:
			ligne += "   ·   %d de mana   ·   attente %.1f s" % [roundi(c.cout_sort(r)), c.duree_repos(r)]
			if desc == "":
				desc = " + ".join(r.elements.map(func(id: String) -> String: return Runes.nom_de(id))) + ". " + " ".join(Array(String(r.desc).split("\n")).map(func(q: String) -> String: return q.trim_suffix(".") + "."))
	else:
		var gr: Dictionary = x.grille
		cases_ = [[Armes.CENTRE, gr[Armes.CENTRE]]]
		for k in gr:
			if k != Armes.CENTRE:
				cases_.append([k, gr[k]])
		ligne = "Rang %d   ·   %s" % [gr.size(), "sert à toutes les classes" if x.has("relique") else Specialites.nom(x.famille)]
	_dire(Vector2(g, -254), ligne, 21, ROUGE, l)
	var montre: int = 2 if x.cache and x.genre == "sort" else (1 if x.cache else cases_.size())
	_croquis(Vector2(g + l * 0.5, -72 if x.genre == "arme" else -44), cases_, x.genre == "arme", montre, 42.0)
	# l'ordre, en toutes lettres
	var y := 146.0
	var suite := []
	for i in cases_.size():
		suite.append(("?" if i >= montre else (Armes.nom_de(cases_[i][1]) if x.genre == "arme" else Runes.nom_de(cases_[i][1]))))
	draw_multiline_string(ThemeOnirique.gras(), Vector2(g, y), "  >  ".join(suite), HORIZONTAL_ALIGNMENT_CENTER, l, 22, 2, ENCRE)
	y += 66.0
	if x.cache:
		if x.has("ou"):
			desc = ("Sa page dort %s. Ou retrouve-la toi-même : deux runes se lisent encore." if x.genre == "sort" else "Elle attend %s.") % OU.get(x.ou, "quelque part")
		else:
			desc = "Sa page dort dans un sanctuaire. Une quête t'y mènera."
	draw_multiline_string(ThemeOnirique.normal(), Vector2(g, y), desc, HORIZONTAL_ALIGNMENT_CENTER, l, 23, 3, Color(ENCRE, 0.85))
	# le bouton
	var refus := _refus(x)
	var b := Rect2(g + 60, 300, l - 120, 48)
	var libre := refus == ""
	Decoupe.piece(self, Decoupe.froisser(Decoupe.biais(b.position, b.size.x, b.size.y, 10), 9, 3.0), ROUGE if libre else Color(ENCRE, 0.16))
	draw_set_transform(_origine())
	var texte := ("METTRE À L'EMPLACEMENT %d" % (clampi(c.choix, 0, 5) + 1) if x.genre == "sort" else "PRENDRE EN MAIN") if libre else refus
	_dire(b.position + Vector2(12, 33), texte, 26 if libre else 19, PAPIER if libre else Color(ENCRE, 0.65), b.size.x - 14, HORIZONTAL_ALIGNMENT_CENTER, true)
	_zones.append([b, "prendre", 0])
