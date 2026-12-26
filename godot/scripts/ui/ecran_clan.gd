class_name EcranClan
extends Control
## Le clan et les combats entre joueurs : fonder ou rejoindre un clan, planter et bâtir son camp, y revenir, lancer un défi.
## S'ouvre avec sa touche, depuis la pause ou devant une bannière. Souris, clavier et manette.

const L := 700.0

var monde: Node
var page := ""                           # "", fonder, defi
var _gauche: VBoxContainer
var _droite: VBoxContainer
var _message: Label
var _nom: LineEdit
var _vu := ""
var _avant := Input.MOUSE_MODE_CAPTURED
var _t := 0.0
var _neuf := {"nom": "", "blason": "etoile", "teinte": 5}
var _defi := {"mode": "duel", "egal": true, "manches": 2, "contre": 0}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var fond := ColorRect.new()
	fond.color = Color(ThemeOnirique.NUIT, 0.8)
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fond.show_behind_parent = true
	add_child(fond)
	_message = ThemeOnirique.texte("", 26, ThemeOnirique.OR)
	_message.position = Vector2(114, 822)
	add_child(_message)
	_gauche = _colonne(110)
	_droite = _colonne(110 + L)
	Reseau.clans.change.connect(_revoir)
	Reseau.duel.change.connect(_revoir)
	Reseau.change.connect(_revoir)
	visible = false


func _colonne(x: float) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.position = Vector2(x, 226)
	v.custom_minimum_size.x = L - 60
	v.add_theme_constant_override("separation", 3)
	add_child(v)
	return v


func ouvrir(p := "") -> void:
	page = p
	visible = true
	_t = 0.0
	_message.text = ""
	_vu = ""
	if _neuf.nom == "":
		_hasard()
	Reseau.pause(true)
	_avant = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if Touches.manette else Input.MOUSE_MODE_VISIBLE
	ThemeOnirique.son(self, 300.0, 0.12)
	_revoir()
	_premier()


func fermer() -> void:
	visible = false
	Reseau.pause(false)
	Input.mouse_mode = _avant if _avant != Input.MOUSE_MODE_VISIBLE else Input.MOUSE_MODE_CAPTURED


func _hasard() -> void:
	var avant: String = _neuf.nom
	while _neuf.nom == avant:
		_neuf.nom = Clans.AU_HASARD.pick_random()


func _input(e: InputEvent) -> void:
	if not visible:
		return
	var rond: bool = e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_B
	var ecrit := _nom != null and is_instance_valid(_nom) and _nom.has_focus()
	if e.is_action_pressed("ui_cancel") or rond or (not ecrit and Touches.appui(e, "clan")):
		get_viewport().set_input_as_handled()
		ThemeOnirique.son(get_tree().root, 480.0)
		if page != "" and not Touches.appui(e, "clan"):
			_vers("")
		else:
			fermer()


func _vers(p: String) -> void:
	page = p
	_message.text = ""
	_vu = ""
	_revoir()
	_premier()


func _premier() -> void:
	for v in [_gauche, _droite]:
		for n in v.get_children():
			if n is ItemMenu and not n.is_queued_for_deletion():
				n.grab_focus()
				return


func _process(dt: float) -> void:
	if visible:
		_t += dt
		queue_redraw()


func _draw() -> void:
	var c: Clans = Reseau.clans
	var pas := int(_t * 8.0) if Qualite.o.fremissement else 0
	draw_set_transform(Vector2(112, 128), -0.04)
	var col := Blason.couleur(c.mien.teinte) if c.a_un_clan() else Color(1.0, 0.16, 0.3)
	Decoupe.etiquette(self, Vector2.ZERO, {"fonder": "FONDER UNE GUILDE", "defi": "LANCER UN DÉFI"}.get(page, c.mien.nom if c.a_un_clan() else "GUILDE ET DÉFIS"), 76, Decoupe.NOIR, Decoupe.BLANC, 0.0, 9, pas, col)
	draw_set_transform(Vector2.ZERO)
	var d: Dictionary = _neuf if page == "fonder" else c.mien
	if page == "fonder" or c.a_un_clan():
		_banniere(Vector2(110 + L + 420, 60) if page != "fonder" else Vector2(110 + L + 200, 240), d, 1.0 if page != "fonder" else 1.9)


func _banniere(p: Vector2, d: Dictionary, k: float) -> void:
	var t := sin(_t * 1.6) * 5.0 * k
	var l := 74.0 * k
	var h := 128.0 * k
	draw_line(p + Vector2(-l * 0.72, 0), p + Vector2(l * 0.72, 0), Decoupe.NOIR, 9.0 * k)
	var f := PackedVector2Array([p + Vector2(-l * 0.5, 0), p + Vector2(l * 0.5, 0), p + Vector2(l * 0.5 + t * 0.6, h * 0.6), p + Vector2(l * 0.5 + t, h), p + Vector2(t, h * 0.82), p + Vector2(-l * 0.5 + t, h), p + Vector2(-l * 0.5 + t * 0.6, h * 0.6)])
	draw_colored_polygon(Decoupe.agrandir(f, 5.0 * k), Decoupe.NOIR)
	draw_colored_polygon(f, Blason.couleur(d.teinte))
	Blason.dessiner(self, d.blason, p + Vector2(t * 0.4, h * 0.42), l * 0.33, Blason.encre(d.teinte), Blason.couleur(d.teinte))


# ================================================================ remplir

func _revoir() -> void:
	if not visible or not is_inside_tree() or monde == null or not is_instance_valid(monde):
		return
	var c: Clans = Reseau.clans
	var du: Duel = Reseau.duel
	var vu := str([page, c.mien, c.camps, c.duels, Reseau.joueurs, Reseau.actif, du.etat, du.orga, du.inscrits, _neuf.blason, _neuf.teinte, _defi])
	if vu == _vu:
		return
	_vu = vu
	var choisi := ""
	var f := get_viewport().gui_get_focus_owner()
	if f is ItemMenu and is_ancestor_of(f):
		choisi = f.get_meta("cle", f.libelle)
	for v in [_gauche, _droite]:
		for n in v.get_children():
			v.remove_child(n)
			n.queue_free()
	_nom = null
	match page:
		"fonder": _page_fonder()
		"defi": _page_defi()
		_: _accueil(c, du)
	for v in [_gauche, _droite]:
		for n in v.get_children():
			if n is ItemMenu and n.get_meta("cle", n.libelle) == choisi:
				n.grab_focus()
				return
	_premier()


func _item(v: VBoxContainer, t: String, a: Callable, taille := 40, cle := "") -> void:
	var i := ItemMenu.new(t, a, taille)
	if cle != "":
		i.set_meta("cle", cle)
	v.add_child(i)


func _texte(v: VBoxContainer, t: String, c := ThemeOnirique.DOUX, taille := 24) -> void:
	var l := ThemeOnirique.texte(t, taille, c)
	l.custom_minimum_size.x = L - 80
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)


func _espace(v: VBoxContainer, h: float) -> void:
	var x := Control.new()
	x.custom_minimum_size.y = h
	v.add_child(x)


func _dire(t: String) -> void:
	_message.text = t


func _accueil(c: Clans, du: Duel) -> void:
	if du.dans_la_lice():
		_texte(_gauche, "Un combat est en cours.")
		_item(_gauche, "ABANDONNER LE COMBAT", func():
			fermer()
			du.abandonner(), 46)
		_item(_gauche, "RETOUR", fermer, 38)
		return
	if du.etat == "appel":
		if du.orga == Reseau.moi:
			_texte(_gauche, "Ton défi est lancé : %s. %d joueur%s prêt%s." % [du.titre().to_lower(), du.inscrits.size(), "s" if du.inscrits.size() > 1 else "", "s" if du.inscrits.size() > 1 else ""], ThemeOnirique.OR)
			if du.complet():
				_item(_gauche, "COMMENCER TOUT DE SUITE", func():
					fermer()
					du.commencer())
			_item(_gauche, "ANNULER LE DÉFI", du.annuler)
		else:
			_texte(_gauche, "%s te défie : %s." % [Reseau.joueurs.get(du.orga, {"nom": "?"}).nom, du.titre().to_lower()], ThemeOnirique.OR)
			if not du.inscrits.has(Reseau.moi):
				_item(_gauche, "RELEVER LE DÉFI", func():
					fermer()
					du.accepter())
			_item(_gauche, "REFUSER", du.refuser)
	if c.a_un_clan():
		var n := c.niveau()
		var g := int(c.camp().get("gloire", 0))
		_texte(_gauche, "Guilde niveau %d   ·   gloire %d%s" % [n, g, " sur %d" % Clans.GLOIRE[n] if n < Clans.GLOIRE.size() else ""], ThemeOnirique.TEXTE, 28)
		var l := c.membres(c.mien.nom).map(func(i): return Reseau.joueurs[i].nom if Reseau.joueurs.has(i) else "Toi")
		_texte(_gauche, "Ici : %s" % ", ".join(l))
		if c.plante():
			var bil := Clans.bilan(c.camp())
			_texte(_gauche, "Caisse : %d pièces, +%d par minute   ·   %d habitants" % [c.camp().get("tresor", Clans.TRESOR), bil.rend, bil.hab], ThemeOnirique.OR)
		_espace(_gauche, 10)
		if c.plante():
			if c.festin > 0.0:
				_texte(_gauche, "Le festin tient encore %d minutes : vie +12 %%, dégâts +10 %%." % ceili(c.festin / 60.0))
			elif (c.camp().batis as Array).any(func(b: Array) -> bool: return b[0] == "taverne"):
				_item(_gauche, "FESTIN À LA TAVERNE (%d PIÈCES)" % Clans.FESTIN, func():
					var r := c.festoyer()
					_dire(r if r != "" else "Tout le monde a chanté. Vie +12 %, dégâts +10 %, un quart d'heure."), 34)
			if c.nuit:
				_item(_gauche, "SONNER LE JOUR (VAGUE %d)" % c.nuit.vague, func():
					c.demander("jour", [])
					fermer(), 34)
			else:
				_item(_gauche, "NUIT DES CAUCHEMARS (RECORD : %d)" % Cauchemars.record(c.camp()), func():
					var r := c.veiller()
					if r == "":
						fermer()
					else:
						_dire(r), 34)
			_item(_gauche, "BÂTIR LE VILLAGE", _construire)
			_item(_gauche, "REVENIR AU VILLAGE", func():
				var r := c.rentrer()
				if r == "":
					fermer()
				else:
					_dire(r))
			_item(_gauche, "DÉPLACER LE VILLAGE", _planter)
		else:
			_item(_gauche, "PLANTER LA BANNIÈRE", _planter, 46)
	else:
		_texte(_gauche, "Une guilde, c'est un nom, une bannière et un village à bâtir où tu veux dans le monde du dessus : des chemins, des maisons, des champs, des gens. Tes amis peuvent te rejoindre.")
		_espace(_gauche, 8)
		_item(_gauche, "FONDER UNE GUILDE", _vers.bind("fonder"), 46)
	_espace(_gauche, 6)
	_item(_gauche, "LANCER UN DÉFI", _vers.bind("defi"), 46 if Reseau.actif else 40)
	if not Reseau.actif:
		_texte(_gauche, "Les combats entre joueurs se jouent en ligne (pause, EN LIGNE).")
	_espace(_gauche, 6)
	_item(_gauche, "RETOUR", fermer, 38)
	# à droite : les clans d'ici
	_espace(_droite, 40)
	var autres := c.connus().values().filter(func(x): return x.nom != c.mien.nom)
	if not autres.is_empty():
		_droite.add_child(ThemeOnirique.texte("LES AUTRES GUILDES", 32, ThemeOnirique.TEXTE, true))
		for x in autres.slice(0, 6):
			_texte(_droite, "%s   ·   niveau %d%s" % [x.nom, c.niveau(x.nom), "   ·   un village ici" if c.plante(x.nom) else ""], Blason.couleur(x.teinte).lightened(0.3))
			_item(_droite, "REJOINDRE %s" % x.nom, func():
				c.rejoindre(x.nom)
				_dire("Te voilà chez %s." % x.nom), 30)
		_espace(_droite, 12)
	_droite.add_child(ThemeOnirique.texte("TES COMBATS", 32, ThemeOnirique.TEXTE, true))
	_texte(_droite, "%d gagné%s, %d perdu%s" % [c.duels[0], "s" if c.duels[0] > 1 else "", c.duels[1], "s" if c.duels[1] > 1 else ""])
	_texte(_droite, "La gloire de la guilde se gagne en battant un boss (3), en finissant une mine (2), en gagnant un défi contre une autre guilde (1 à 6). Chaque point rapporte aussi 15 pièces.")
	if c.a_un_clan():
		_espace(_droite, 14)
		_item(_droite, "QUITTER LA GUILDE", func():
			c.quitter()
			_dire("Tu n'as plus de guilde. Son village reste là."), 30)


func _planter() -> void:
	if monde.en_bas or Arene.dedans:
		_dire("Un village se bâtit dans le monde du dessus.")
		return
	fermer()
	PoseCamp.ouvrir(monde, true)


func _construire() -> void:
	var l: Array = Reseau.clans.ici(Reseau.clans.rayon() + 8.0)
	if monde.en_bas or Arene.dedans or l.is_empty() or l[0] != Reseau.clans.mien.nom:
		_dire("Va d'abord à ton village.")
		return
	fermer()
	PoseCamp.ouvrir(monde, false)


func _page_fonder() -> void:
	_texte(_gauche, "Son nom")
	_nom = LineEdit.new()
	_nom.text = _neuf.nom
	_nom.max_length = 18
	_nom.custom_minimum_size = Vector2(460, 52)
	_nom.add_theme_font_override("font", ThemeOnirique.gras())
	_nom.add_theme_font_size_override("font_size", 30)
	for e in [["normal", 0.3], ["focus", 1.0]]:
		var b := StyleBoxFlat.new()
		b.bg_color = Color(1, 1, 1, 0.07)
		b.border_color = Color(ThemeOnirique.OR, e[1])
		b.border_width_bottom = 3
		b.content_margin_left = 12
		_nom.add_theme_stylebox_override(e[0], b)
	_nom.text_changed.connect(func(t: String): _neuf.nom = t)
	_gauche.add_child(_nom)
	_item(_gauche, "UN AUTRE NOM AU HASARD", func():
		_hasard()
		_nom.text = _neuf.nom, 32)
	_espace(_gauche, 10)
	_item(_gauche, "SIGNE : %s" % Blason.TITRES[Blason.NOMS.find(_neuf.blason)], func():
		_neuf.blason = Blason.NOMS[(Blason.NOMS.find(_neuf.blason) + 1) % Blason.NOMS.size()]
		_revoir(), 38, "signe")
	_item(_gauche, "COULEUR : %s" % Blason.NOMS_COULEURS[_neuf.teinte], func():
		_neuf.teinte = (int(_neuf.teinte) + 1) % Blason.COULEURS.size()
		_revoir(), 38, "couleur")
	_espace(_gauche, 16)
	_item(_gauche, "FONDER CETTE GUILDE", func():
		if Reseau.clans.fonder(_neuf.nom, _neuf.blason, _neuf.teinte):
			_vers("")
			_dire("La guilde existe. Plante maintenant son village où tu veux.")
		else:
			_dire("Il lui faut un nom."), 48)
	_item(_gauche, "RETOUR", _vers.bind(""), 38)


## Les adversaires possibles pour ce genre de combat : [valeur, nom]
func _adversaires() -> Array:
	var c: Clans = Reseau.clans
	if _defi.mode == "duel":
		return Reseau.joueurs.keys().filter(func(i): return i != Reseau.moi).map(func(i): return [i, "%s, niveau %d" % [Reseau.joueurs[i].nom, Reseau.joueurs[i].niveau]])
	if _defi.mode in ["clans", "assaut"]:
		return c.connus().keys().filter(func(n): return n != c.mien.nom and not c.membres(n).is_empty() and (_defi.mode == "clans" or c.plante(n))).map(func(n): return [n, n])
	return []


func _page_defi() -> void:
	var l := _adversaires()
	var qui := ""
	if not l.is_empty():
		var i := l.find_custom(func(x): return typeof(x[0]) == typeof(_defi.contre) and x[0] == _defi.contre)
		if i < 0:
			i = 0
			_defi.contre = l[0][0]
		qui = l[i][1]
	var modes := Duel.MODES.keys()
	_item(_gauche, "COMBAT : %s" % Duel.MODES[_defi.mode], func():
		_defi.mode = modes[(modes.find(_defi.mode) + 1) % modes.size()]
		_defi.contre = 0
		_revoir(), 44, "mode")
	_texte(_gauche, {"duel": "Un contre un.", "equipes": "Tous ceux qui acceptent, en deux équipes équilibrées.", "clans": "Les membres présents de deux guildes, face à face.",
		"assaut": "Quatre minutes pour abattre la bannière d'une autre guilde, dans une copie de son village. Ses tours tirent. À terre, on revient. Le vrai village ne craint rien."}[_defi.mode])
	_espace(_gauche, 8)
	if _defi.mode != "equipes":
		_item(_gauche, "CONTRE : %s" % (qui.to_upper() if qui != "" else "PERSONNE"), func():
			if not l.is_empty():
				_defi.contre = l[(l.find_custom(func(x): return typeof(x[0]) == typeof(_defi.contre) and x[0] == _defi.contre) + 1) % l.size()][0]
			_revoir(), 38, "contre")
	_item(_gauche, "NIVEAUX : %s" % ("TOUS ÉGAUX" if _defi.egal else "LES VRAIS"), func():
		_defi.egal = not _defi.egal
		_revoir(), 38, "egal")
	_texte(_gauche, "Chacun frappe comme si tout le monde avait le même niveau." if _defi.egal else "Le niveau de chacun compte : un héros plus fort fait plus mal.")
	if _defi.mode != "assaut":
		_item(_gauche, "MANCHES À GAGNER : %d" % _defi.manches, func():
			_defi.manches = int(_defi.manches) % 3 + 1
			_revoir(), 38, "manches")
	_espace(_gauche, 14)
	_item(_gauche, "LANCER LE DÉFI", func():
		var r: String = Reseau.duel.proposer(_defi.duplicate())
		if r == "":
			fermer()
		else:
			_dire(r), 50, "lancer")
	_item(_gauche, "RETOUR", _vers.bind(""), 38)
	_texte(_droite, "On ne perd rien dans un défi : ni expérience, ni objets. On revient ensuite là où l'on était.")
	_texte(_droite, "Les coups des joueurs se parent (%s) et s'esquivent (%s), comme ceux des monstres. Une parade juste à temps sonne celui qui a frappé." % [Touches.nom("parade"), Touches.nom("dash")])
