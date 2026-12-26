class_name EcranGalerie
extends Control
## L'écran de la galerie : les boss à gauche, le combat et la préparation au milieu, le portrait et les conseils à droite.
## Clic ou bouton d'action pour choisir ; LB / RB (ou Page haut / Page bas) passent d'un boss à l'autre. Voir Galerie.

const BLANC := Decoupe.BLANC
const NOIR := Decoupe.NOIR
const ROUGE := Color(0.95, 0.2, 0.15)
const GRIS := Color(0.24, 0.22, 0.34)
## Ce qu'il faut savoir avant d'y aller
const CONSEILS := {
	"roi_gobelin": "Lent et lourd. Sa massue prévient longtemps : reste près de lui et pare. Quand il lève les bras, il appelle sa bande.",
	"chene": "Il ne court pas, ce sont ses racines qui viennent. Ne reste jamais au même endroit, et reviens au pied du tronc entre deux coups.",
	"hydre": "Plusieurs têtes, et celles qu'on coupe repoussent. Frappe-les ensemble plutôt qu'une par une.",
	"ver": "Il plonge et ressort sous tes pieds. Guette le sol qui tremble, écarte-toi, puis frappe pendant qu'il est dehors.",
	"yeti": "Il saute loin et souffle longtemps. Passe dans son dos pendant le souffle, et garde un dash pour les pics de glace.",
	"colosse": "Une machine de chantier : foreuse, missiles et vapeur brûlante. Ses gestes sont longs, prends ton temps.",
	"kitsune": "La plus rapide. Un seul reflet est le bon, et ses feux te suivent : change de direction au dernier moment.",
	"meduse": "Elle flotte et garde ses distances. Ses grosses bulles te suivent lentement : pare-les, elles repartent vers elle.",
	"titan": "Lent, mais il frappe partout. Quand l'orage gronde, éloigne-toi de ses pieds, puis reviens tout de suite dessous.",
	"ryu": "Il tourne loin de l'île. Casse son bouclier, monte sur son dos avec le grappin, puis renvoie ses écailles pendant le duel.",
	"dragon": "Sur le toit d'une tour. Le grappin t'emmène sur lui ; tiens-toi à l'écart des failles qu'il ouvre dans l'air.",
	"reveil": "Frappe le balancier quand il s'arrête, l'œil ouvert. Ensuite vient le duel : trois parades nettes brisent la garde.",
	"lune": "Un combat de patience. Il a la peau dure tant qu'il veille : attends qu'il pose son menton. Au bout, il faut l'endormir.",
	"soleil": "Un très long duel en cinq parties. Il pare et esquive : les parades nettes l'ouvrent, et chaque coup reçu le soigne.",
	"nuit": "Le combat le plus dur du jeu. Six mondes, des coups qui font très mal. Un seul reflet a une ombre : c'est elle.",
}

var galerie: Galerie
var choisi := "roi_gobelin"
var reglage := {"niveau": 4, "phase": 0, "difficulte": 1, "forme": 1}
var _boutons: VBoxContainer
var _defile: ScrollContainer
var _lignes: VBoxContainer
var _aide := ""
var _t := 0.0
var _vu := ""
var _portraits := {}
var _lancer_: Control
var _mes_niveaux := false                 # la page où l'on règle son propre niveau


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_defile = ScrollContainer.new()
	_defile.position = Vector2(40, 146)
	_defile.size = Vector2(364, 690)
	_defile.follow_focus = true
	_defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_defile)
	_boutons = VBoxContainer.new()
	_boutons.add_theme_constant_override("separation", 2)
	_defile.add_child(_boutons)
	_lignes = VBoxContainer.new()
	_lignes.add_theme_constant_override("separation", 6)
	_lignes.position = Vector2(440, 146)
	add_child(_lignes)
	reglage.difficulte = int(Qualite.o.difficulte)
	Reseau.change.connect(func() -> void:
		if visible:
			_actualiser())


func ouvrir() -> void:
	visible = true
	_mes_niveaux = false
	if not choisi in galerie.liste():
		choisir("roi_gobelin")
	_vu = ""
	_actualiser()
	_sur_lancer.call_deferred()


## Il faut toujours une ligne choisie : sans elle, la croix de la manette ne mène nulle part
func _sur_lancer() -> void:
	if visible and is_instance_valid(_lancer_) and _lancer_.is_inside_tree():
		_lancer_.grab_focus()


func choisir(id: String) -> void:
	choisi = id
	reglage.niveau = int(Boss.fiche_de(id).niveau)
	reglage.phase = 0
	reglage.forme = 1
	_vu = ""
	_actualiser()


func _combat() -> Dictionary:
	return {"id": choisi, "niveau": int(reglage.niveau), "phase": int(reglage.phase), "difficulte": int(reglage.difficulte), "forme": int(reglage.forme)}


## On ne refait l'écran que si ce qu'il montre a changé
func _actualiser() -> void:
	var vu := str([choisi, galerie.liste(), Reseau.actif, Reseau.hote, Reseau.joueurs.keys(), galerie.en_combat(), galerie.monde.combat.duo, _mes_niveaux])
	if vu == _vu:
		return
	_vu = vu
	var ou := ""
	var f := get_viewport().gui_get_focus_owner()
	if f and is_ancestor_of(f):
		ou = str(f.get_meta("cle", ""))
	for v in [_boutons, _lignes]:
		for n in v.get_children():
			v.remove_child(n)
			n.queue_free()
	for id: String in galerie.liste():
		_boutons.add_child(_bouton_boss(id))
	_remplir()
	for v in [_boutons, _lignes]:
		for n: Control in v.get_children():
			if ou != "" and str(n.get_meta("cle", "")) == ou:
				n.grab_focus()
	f = get_viewport().gui_get_focus_owner()
	if f == null or not is_ancestor_of(f):
		_sur_lancer.call_deferred()


func _bouton_boss(id: String) -> Button:
	var b := Button.new()
	b.flat = true
	b.custom_minimum_size = Vector2(350, 50)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for e in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(e, StyleBoxEmpty.new())
	b.set_meta("cle", id)
	b.mouse_entered.connect(func() -> void: if not Touches.manette: b.grab_focus())
	b.focus_entered.connect(func() -> void: ThemeOnirique.son(self, 620.0))
	b.pressed.connect(func() -> void:
		ThemeOnirique.son(get_tree().root, 930.0, 0.14, -12.0)
		choisir(id))
	var fi := Boss.fiche_de(id)
	b.draw.connect(func() -> void:
		var on := id == choisi
		var vise := b.has_focus()
		var pts := Decoupe.froisser(Decoupe.biais(Vector2.ZERO, 338.0 if on else 312.0, 44, 10), id.length() * 3 + 2, 2.5, int(_t * 8.0) if on and Qualite.o.fremissement else 0)
		Decoupe.piece(b, pts, BLANC if on else Color(NOIR, 0.9), (fi.couleur as Color) if vise else Color.TRANSPARENT, 3.0, (fi.couleur as Color).darkened(0.1) if on else Color.TRANSPARENT, Vector2(7, 7))
		var encre := NOIR if on else BLANC
		b.draw_string(ThemeOnirique.gras(), Vector2(24, 31), String(fi.nom).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, 226, 24, encre)
		b.draw_string(ThemeOnirique.normal(), Vector2(244, 30), "NIV %d" % fi.niveau, HORIZONTAL_ALIGNMENT_RIGHT, 62, 18, Color(encre, 0.7)))
	return b


func _titre(t: String, c := ROUGE) -> void:
	var n := Control.new()
	n.custom_minimum_size = Vector2(620, 36)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.draw.connect(func() -> void: Decoupe.etiquette(n, Vector2(4, 31), t, 23, BLANC, c, 0.0, t.length()))
	_lignes.add_child(n)


func _ligne(cle: String, l: LigneReglage, aide: String, haut := 50) -> void:
	l.custom_minimum_size = Vector2(620, haut)
	l.set_meta("cle", cle)
	l.focus_entered.connect(func() -> void: _aide = aide)
	_lignes.add_child(l)


func _bouton(cle: String, nom: String, aide: String, f: Callable, haut := 48) -> Control:
	var b := EcranReglages.BoutonPapier.new(nom, f)
	b.custom_minimum_size = Vector2(620, haut)
	b.set_meta("cle", cle)
	b.focus_entered.connect(func() -> void: _aide = aide)
	_lignes.add_child(b)
	return b


func _page(oui: bool) -> void:
	_mes_niveaux = oui
	_actualiser()
	_sur_lancer.call_deferred()


## Son propre niveau, celui de chaque sort prêt à partir, celui de ses armes
func _remplir_niveaux(c: Combat) -> void:
	_titre("MON NIVEAU")
	for i in 2:
		var id: String = c.duo[i]
		_ligne("classe%d" % i, LigneReglage.curseur(String(Specialites.LISTE[id].nom), 1, Specialites.NIVEAU_MAX, 1, int(c.niveaux_spe[i]), "%d", func(v: float) -> void: galerie.niveau_classe(i, int(v))),
			"Ta vie, ton mana et tes talents en dépendent. Chaque classe garde le niveau que tu lui donnes.", 40)
	_titre("MES SORTS ET MES ARMES" if c.avec_magie() else "MES ARMES", Color(1.0, 0.5, 0.1))
	_ligne("tout", LigneReglage.curseur("Tout à la fois", 1, 10, 1, c.maitrise.defaut, "%d", _tout), "Remet au même niveau tous les sorts et toutes les armes, même ceux que tu n'as pas pris.", 40)
	var noms := []
	if c.avec_magie():
		for r: Dictionary in c.recettes:
			if not r.is_empty() and not String(r.get("nom", "")) in noms:
				noms.append(String(r.nom))
	for id: String in ([c.duo[0]] if c.avec_magie() else c.duo):
		noms.append(Combat.cle_arme(id))
	for nom: String in noms:
		_ligne("m:" + nom, LigneReglage.curseur(nom, 1, 10, 1, c.maitrise.niveau(nom), "%d", func(v: float) -> void: galerie.maitrise(nom, int(v))),
			"Sa maîtrise. Niveau 3 : charge infinie. 5 : un de plus. 7 : éclats. 10 : singularité." if not nom.begins_with("Arme") else "Sa maîtrise : plus elle est haute, plus l'arme frappe fort.", 40)
	_bouton("maximum", "TOUT AU MAXIMUM", "Tes deux classes, tous les sorts et toutes les armes.", func() -> void:
		for i in 2:
			galerie.niveau_classe(i, Specialites.NIVEAU_MAX)
		_tout(10.0), 44)
	_lancer_ = _bouton("retour", "C'EST BON", "Revenir au choix du combat.", _page.bind(false), 44)


func _tout(v: float) -> void:
	galerie.maitrise("", int(v))
	_vu = ""
	_actualiser.call_deferred()


func _remplir() -> void:
	var c: Combat = galerie.monde.combat
	_lancer_ = null
	if _mes_niveaux:
		_remplir_niveaux(c)
		return
	if Reseau.invite():
		_titre("L'HÔTE CHOISIT LE COMBAT")
		_bouton("attendre", "PRÊT : ATTENDRE DANS LE MONDE", "Le combat s'ouvrira tout seul quand l'hôte le lancera.", galerie.fermer)
	else:
		_titre("LE COMBAT")
		if Formes.nombre(choisi) > 1:
			_ligne("forme", LigneReglage.liste("Forme", Formes.noms(choisi), int(reglage.forme) - 1, func(v: float) -> void:
				reglage.forme = int(v) + 1
				reglage.niveau = int(Formes.fiche(choisi, reglage.forme).niveau)
				_vu = ""
				_actualiser.call_deferred()), "De plus en plus gros, avec un geste de plus à chaque fois. Dans l'aventure, une forme s'ouvre après la précédente.", 44)
		_ligne("niveau", LigneReglage.curseur("Niveau du boss", Galerie.NIVEAUX[0], Galerie.NIVEAUX[1], 1, reglage.niveau, "%d", func(v: float) -> void: reglage.niveau = int(v)),
			"Plus de vie et des coups plus lourds. Dans l'aventure, il est niveau %d." % Formes.fiche(choisi, int(reglage.forme)).niveau)
		_ligne("phase", LigneReglage.liste("Commencer", Galerie.parties(choisi), reglage.phase, func(v: float) -> void: reglage.phase = int(v)),
			"La partie du combat où il se trouve quand tu arrives. Si tu tombes, tu reprends là.")
		_ligne("difficulte", LigneReglage.liste("Difficulté", Difficulte.NOMS, reglage.difficulte, func(v: float) -> void: reglage.difficulte = int(v)),
			"Seulement pour la galerie : celle de ton aventure ne change pas.")
	_titre("SE PRÉPARER", Color(1.0, 0.5, 0.1))
	if not Reseau.actif:
		var rl := Reliques.a_soi(c)
		_ligne("relique", LigneReglage.liste("Relique", ["Aucune"] + rl.map(func(x: String) -> String: return Reliques.LISTE[x][0]), rl.find(c.relique) + 1, func(v: float) -> void:
			Reliques.porter(c, "" if int(v) == 0 else rl[int(v) - 1])
			_aide = "" if c.relique == "" else Reliques.texte(c.relique, 1)), "Une seule à la fois. Dans l'aventure, elles se gagnent contre les formes de Grosh et de Basalte, et dans les niveaux secrets.", 44)
	_bouton("niveaux", "MON NIVEAU ET CELUI DE MES SORTS", "Classes %d et %d. Règle ton niveau, et la maîtrise de chaque sort et de chaque arme." % [c.niveaux_spe[0], c.niveaux_spe[1]], _page.bind(true))
	_bouton("classes", "CHANGER DE CLASSES", "%s. Les quinze classes sont ouvertes." % Specialites.titre(c.duo[0], c.duo[1]), galerie.se_preparer.bind("classes"))
	if c.avec_magie():
		_bouton("sorts", "CHOISIR LES SORTS", "La Forge, avec toutes les formules, tous les rangs et tous les parchemins.", galerie.se_preparer.bind("sorts"))
	_bouton("armes", "CHOISIR LES ARMES", "L'atelier, avec toutes les formes, tous les cœurs et les légendaires.", galerie.se_preparer.bind("armes"))
	if not c.avec_magie():
		_aide_sorts()
	_titre("À PLUSIEURS" if Reseau.actif else "C'EST PARTI")
	if not Reseau.invite():
		_lancer_ = _bouton("lancer", "COMBATTRE" if not Reseau.actif or Reseau.joueurs.size() < 2 else "COMBATTRE À %d" % Reseau.joueurs.size(), "On arrive à l'entrée de son arène. Le combat commence quand tu sors du cercle.",
			func() -> void: galerie.combattre(_combat()), 62)
	if not Reseau.actif and not galerie.en_combat():
		var r: Dictionary = Partie.reglages.get("records", {})
		var temps := func(cle: String, jour: String) -> String:
			var x: Array = r.get(cle, ["", 0.0])
			return "" if float(x[1]) <= 0.0 or (jour != "" and x[0] != jour) else " Ton record : %d min %02d." % [int(x[1]) / 60, int(x[1]) % 60]
		_bouton("serie", "LA SÉRIE : CINQ BOSS, UNE VIE", "Cinq boss à la suite, de plus en plus forts. Un bonus au choix entre deux combats." + temps.call("serie", ""), galerie.lancer_serie.bind(false))
		_bouton("jour", "LE DÉFI DU JOUR : %s" % String(Serie.regle_du_jour()[0]).to_upper(), "Les mêmes cinq boss pour tout le monde aujourd'hui. " + String(Serie.regle_du_jour()[1]) + temps.call("jour", Serie.date()), galerie.lancer_serie.bind(true))
	_bouton("ligne", "INVITER DES AMIS" if not Reseau.actif else "VOIR LES JOUEURS", "Ouvre ta galerie à tes amis, par Steam ou par adresse IP. L'hôte choisit le boss, et tout le monde y va ensemble.", _en_ligne)
	if galerie.en_combat():
		_bouton("quitter", "QUITTER CE COMBAT", "Revenir ici sans finir le combat.", galerie.quitter_le_combat)
	if _lancer_ == null:
		_lancer_ = _lignes.get_child(1)


func _aide_sorts() -> void:
	var n := Control.new()
	n.custom_minimum_size = Vector2(620, 26)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.draw.connect(func() -> void: n.draw_string(ThemeOnirique.normal(), Vector2(14, 20), "Pour les sorts, il faut un magicien dans ton duo.", HORIZONTAL_ALIGNMENT_LEFT, 600, 20, Color(BLANC, 0.75)))
	_lignes.add_child(n)


func _en_ligne() -> void:
	galerie.fermer()
	galerie.monde.menu.ouvrir()
	galerie.monde.menu._voir_ligne()


func _input(e: InputEvent) -> void:
	if not visible or _t < 0.1:
		return
	if e.is_action_pressed("ui_cancel") or (e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_B, JOY_BUTTON_START]):
		if _mes_niveaux:
			_page(false)
		else:
			galerie.fermer()
		get_viewport().set_input_as_handled()
		return
	var sens := 0
	if e is InputEventJoypadButton and e.pressed:
		sens = int(e.button_index == JOY_BUTTON_RIGHT_SHOULDER) - int(e.button_index == JOY_BUTTON_LEFT_SHOULDER)
	elif e is InputEventKey and e.pressed and not e.echo:
		sens = int(e.physical_keycode == KEY_PAGEDOWN) - int(e.physical_keycode == KEY_PAGEUP)
	if sens != 0 and not Reseau.invite():
		var l := galerie.liste()
		choisir(l[wrapi(l.find(choisi) + sens, 0, l.size())])
		ThemeOnirique.son(self, 780.0)
		get_viewport().set_input_as_handled()


func _process(dt: float) -> void:
	_t += dt
	if visible:
		queue_redraw()
		for b: Control in _boutons.get_children():
			b.queue_redraw()


## Son portrait (res://assets/galerie), pris dans son arène par tools/essais/galerie.gd
func _portrait(id: String) -> Texture2D:
	return EcranDefi.portrait(id, int(reglage.forme), _portraits)


func _draw() -> void:
	var vp := get_viewport_rect().size
	var fi := Formes.fiche(choisi, int(reglage.forme))
	var c: Color = fi.couleur
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.03, 0.025, 0.08, 0.9))
	draw_colored_polygon(PackedVector2Array([Vector2(vp.x - 560, -10), Vector2(vp.x - 200, -10), Vector2(vp.x - 440, vp.y + 10), Vector2(vp.x - 800, vp.y + 10)]), Color(c, 0.3))
	draw_set_transform(Vector2(50, 104), -0.045)
	Decoupe.etiquette(self, Vector2.ZERO, "GALERIE DES BOSS", 54, NOIR, BLANC, 0.0, 7, 0, ROUGE)
	draw_set_transform(Vector2.ZERO)
	if galerie.resultat != "":
		Decoupe.etiquette(self, Vector2(vp.x - 40, 100), galerie.resultat, 28, NOIR, Color(1.0, 0.82, 0.35), 1.0, 5)
	var x := 1098.0
	var l := vp.x - x - 44.0
	if l > 200.0:
		var h := l * 0.62
		var cadre := Decoupe.froisser(Decoupe.biais(Vector2(x, 150), l, h, 14), choisi.length(), 4.0)
		Decoupe.piece(self, cadre, NOIR, BLANC, 5.0, c, Vector2(12, 12))
		var im := _portrait(choisi)
		if im:
			var uv := PackedVector2Array()
			for p in cadre:
				uv.append(((p - Vector2(x, 150)) / Vector2(l + 14.0, h)).clamp(Vector2.ZERO, Vector2.ONE))
			draw_colored_polygon(cadre, Color.WHITE, uv, im)
		Decoupe.etiquette(self, Vector2(x + 6, 150 + h + 22), String(fi.nom).to_upper(), 34, NOIR, BLANC, 0.0, 9, 0, c)
		draw_string(ThemeOnirique.normal(), Vector2(x + 14, 150 + h + 60), String(fi.titre), HORIZONTAL_ALIGNMENT_LEFT, l, 22, Color(BLANC, 0.8))
		draw_multiline_string(ThemeOnirique.gras(), Vector2(x + 14, 150 + h + 100), fi.get("conseil", CONSEILS[choisi]), HORIZONTAL_ALIGNMENT_LEFT, l - 10.0, 21, 7, BLANC)
	draw_colored_polygon(PackedVector2Array([Vector2(-10, vp.y - 54), Vector2(vp.x + 10, vp.y - 60), Vector2(vp.x + 10, vp.y + 10), Vector2(-10, vp.y + 10)]), Color(NOIR, 0.95))
	draw_string(ThemeOnirique.gras(), Vector2(56, vp.y - 19), _aide, HORIZONTAL_ALIGNMENT_LEFT, vp.x - 420, 22, BLANC)
	draw_string(ThemeOnirique.normal(), Vector2(vp.x - 340, vp.y - 19), "%s ou F2 : FERMER" % Touches.retour(), HORIZONTAL_ALIGNMENT_RIGHT, 300, 20, Color(BLANC, 0.65))
