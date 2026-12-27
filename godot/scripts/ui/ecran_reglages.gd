class_name EcranReglages
extends Control
## Tous les paramètres, communs à l'accueil et à la pause : six onglets à gauche, les lignes au milieu, et à droite
## l'explication du réglage choisi avec la carte du matériel (ce que l'ordinateur accepte : FSR, MetalFX…).

signal change                     # l'image doit être réglée à nouveau
signal retour

const BLEU := Color(0.2, 0.45, 1.0)
const BLANC := Decoupe.BLANC
const NOIR := Decoupe.NOIR
const ONGLETS := [["GRAPHISMES", "image", Color(0.2, 0.45, 1.0)], ["ÉCRAN", "ecran", Color(0.55, 0.3, 1.0)], ["SON", "son", Color(1.0, 0.45, 0.15)],
	["COMMANDES", "commandes", Color(0.1, 0.72, 0.5)], ["JEU", "jeu", Color(1.0, 0.18, 0.32)], ["CONFORT", "acces", Color(0.95, 0.68, 0.1)]]

var onglet := 0
var _lignes: VBoxContainer
var _defile: ScrollContainer
var _t := 0.0
var _choisie: LigneReglage


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	Qualite.charger()
	for i in ONGLETS.size():
		var b := _onglet(i)
		add_child(b)
	_defile = ScrollContainer.new()
	_defile.position = Vector2(372, 128)
	_defile.size = Vector2(752, 660)
	_defile.follow_focus = true
	_defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_defile)
	_lignes = VBoxContainer.new()
	_lignes.add_theme_constant_override("separation", 6)
	_defile.add_child(_lignes)
	for x in [["RETOUR", 60.0, 220.0, func(): retour.emit()], ["TOUT REMETTRE PAR DÉFAUT", 372.0, 420.0, _remettre], ["RÉGLAGE CONSEILLÉ", 806.0, 318.0, _conseil]]:
		var b := BoutonPapier.new(x[0], x[3])
		b.position = Vector2(x[1], 812)
		b.size = Vector2(x[2], 54)
		add_child(b)
	_remplir()


func _onglet(i: int) -> Button:
	var b := Button.new()
	b.flat = true
	b.position = Vector2(48, 196 + i * 92)
	b.size = Vector2(296, 80)
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for e in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(e, StyleBoxEmpty.new())
	b.pressed.connect(aller.bind(i))
	b.focus_entered.connect(aller.bind(i))
	b.draw.connect(func():
		var on := i == onglet
		var c: Color = ONGLETS[i][2]
		var pts := Decoupe.froisser(Decoupe.biais(Vector2(0, 0), 296.0 if on else 256.0, 72, 14), i + 2, 3.0, int(_t * 8.0) if on and Qualite.o.fremissement else 0)
		Decoupe.piece(b, pts, BLANC if on else Color(NOIR, 0.9), NOIR if on else Color.TRANSPARENT, 3.0, c if on else Color.TRANSPARENT, Vector2(9, 9))
		Picto.dessiner(b, ONGLETS[i][1], Vector2(48, 36), 34.0 if on else 27.0)
		b.draw_string(ThemeOnirique.gras(), Vector2(94, 48), ONGLETS[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 34 if on else 29, NOIR if on else BLANC))
	return b


func ouvrir() -> void:
	visible = true
	_remplir()
	(_lignes.get_child(1) as Control).grab_focus.call_deferred()


func aller(i: int) -> void:
	if i == onglet:
		return
	onglet = i
	_defile.scroll_vertical = 0
	_remplir()


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var sens := 0
	if e is InputEventJoypadButton and e.pressed:
		sens = int(e.button_index == JOY_BUTTON_RIGHT_SHOULDER) - int(e.button_index == JOY_BUTTON_LEFT_SHOULDER)
	elif e is InputEventKey and e.pressed and not e.echo and not (_choisie and is_instance_valid(_choisie) and _choisie._ecoute):
		sens = int(e.physical_keycode == KEY_PAGEDOWN) - int(e.physical_keycode == KEY_PAGEUP)
	if sens != 0:
		aller(wrapi(onglet + sens, 0, ONGLETS.size()))
		(_lignes.get_child(1) as Control).grab_focus.call_deferred()
		get_viewport().set_input_as_handled()


func _process(dt: float) -> void:
	_t += dt
	if is_visible_in_tree():
		queue_redraw()
		for c in get_children():
			if c is Button:
				c.queue_redraw()


func _fini(image := true) -> void:
	Qualite.sauver()
	Qualite.fenetre()
	if image:
		change.emit()


# ---------------------------------------------------------------- lignes

func _titre(t: String) -> void:
	var c := Control.new()
	c.custom_minimum_size = Vector2(720, 34)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var coul: Color = ONGLETS[onglet][2]
	c.draw.connect(func(): Decoupe.etiquette(c, Vector2(4, 30), t, 23, BLANC, coul, 0.0, t.length()))
	_lignes.add_child(c)


func _ajouter(l: LigneReglage) -> LigneReglage:
	_lignes.add_child(l)
	l.focus_entered.connect(func(): _choisie = l)
	return l


## Case oui / non
func _oui(nom: String, cle: String, aide: String, image := false) -> void:
	_ajouter(LigneReglage.liste(nom, ["Non", "Oui"], int(Qualite.o[cle]), func(v):
		Qualite.o[cle] = v > 0.5
		_fini(image)).avec(aide))


func _liste(nom: String, cle: String, options: Array, aide: String, cout := -1, image := false, apres := Callable()) -> LigneReglage:
	return _ajouter(LigneReglage.liste(nom, options, int(Qualite.o[cle]), func(v):
		Qualite.o[cle] = int(v)
		_fini(image)
		if apres.is_valid():
			apres.call()).avec(aide, cout))


func _curseur(nom: String, cle: String, a: float, b: float, pas: float, f: String, aide: String, image := false) -> void:
	_ajouter(LigneReglage.curseur(nom, a, b, pas, float(Qualite.o[cle]), f, func(v):
		Qualite.o[cle] = float(v)
		_fini(image)).avec(aide))


func _remplir() -> void:
	if _lignes == null:
		return
	_choisie = null
	for c in _lignes.get_children():
		_lignes.remove_child(c)
		c.queue_free()
	match onglet:
		0:
			_graphismes()
		1:
			_ecran()
		2:
			_titre("VOLUMES")
			_curseur("Général", "volume", 0.0, 1.0, 0.05, "%", "Le volume de tout le jeu.")
			_curseur("Musique", "musique", 0.0, 1.0, 0.05, "%", "Les musiques de l'accueil, des mondes et des combats.")
			_curseur("Voix", "voix", 0.0, 1.0, 0.05, "%", "Le narrateur de l'introduction.")
			_curseur("Effets", "effets", 0.0, 1.0, 0.05, "%", "Sorts, coups, pas, explosions, eau.")
			_curseur("Interface", "interface", 0.0, 1.0, 0.05, "%", "Les petits sons des menus.")
			_titre("FENÊTRE")
			_oui("Couper le son en arrière-plan", "muet_fond", "Le jeu se tait quand tu passes sur une autre fenêtre.")
		3:
			_commandes()
		4:
			_titre("CAMÉRA")
			_curseur("Distance de la caméra", "distance_cam", 3.4, 7.5, 0.1, "%.1f m", "Recul de la caméra derrière le héros.")
			_liste("Épaule", "epaule", ["Héros à gauche", "Héros à droite"], "De quel côté le héros se tient quand tu vises.")
			_oui("Champ de vision dynamique", "fov_vitesse", "La vue s'élargit quand tu cours vite.")
			_curseur("Secousses de caméra", "secousses", 0.0, 1.5, 0.1, "%", "Force des tremblements pendant les explosions. À zéro, la caméra reste stable.")
			_titre("COMBAT")
			_ajouter(LigneReglage.liste("Difficulté", Difficulte.NOMS, int(Qualite.o.difficulte), func(v):
				Difficulte.changer(int(v), get_tree())
				_fini(false)).avec("Se change à tout moment, même devant un boss. Paisible : monstres tendres, parade large, moitié moins d'expérience. Normale : l'équilibre voulu. Corsée et Cauchemar : ils tapent plus fort et la parade se resserre, mais l'expérience monte.", -1))
			_oui("Arrêt sur image des gros coups", "arret_image", "Le temps se fige un court instant quand un coup puissant porte.")
			_oui("Chiffres de dégâts", "chiffres", "Affiche les dégâts au-dessus des monstres.")
			_oui("Montrer la zone des sorts", "apercu", "Dessine au sol l'endroit où le sort va tomber.")
			_titre("INTERFACE")
			_oui("Repères de parade", "repere_parade", "Dans les arènes : un anneau se ferme sur toi, doré au moment de parer, et le nom du coup qui vient s'affiche.")
			_oui("Boussole", "boussole", "La bande des points cardinaux, en haut de l'écran.")
			_oui("Balise de l'histoire", "fil_or", "Le grand trait doré dans le ciel, là où l'histoire continue.")
			_oui("Images par seconde", "afficher_ips", "Affiche la fluidité en haut à droite.")
		5:
			_titre("LECTURE")
			_curseur("Taille de l'interface", "taille_hud", 0.8, 1.3, 0.05, "%", "Agrandit la vie, les sorts et les textes en jeu.")
			_liste("Couleurs des jauges", "couleurs", ["Rouge et bleu", "Orange et bleu", "Jaune et violet", "Blanc et cyan"], "Autres couleurs pour la vie et la mana, si tu confonds les couleurs de départ.")
			_titre("MOUVEMENTS ET LUMIÈRES")
			_oui("Flashs des gros impacts", "flashs", "Les images en noir et blanc et les éclairs blancs. À couper si les flashs te gênent.")
			_curseur("Distorsion des grands sorts", "distorsion", 0.0, 1.5, 0.1, "%", "L'espace qui se tord autour des trous noirs et des explosions.")
			_oui("Papier qui frémit", "fremissement", "Le petit tremblement dessiné de l'interface.")


func _graphismes() -> void:
	_titre("QUALITÉ GÉNÉRALE")
	_oui("Mode Patate (PC faible)", "patate", "Ultra-léger : coupe l'herbe, les ombres, les contours, les nuages et passe en résolution 50 % pour gagner un maximum d'IPS.", 3)
	var noms: Array = Qualite.NOMS.duplicate()
	if not Qualite.detail.is_empty():
		noms.append("Personnalisé")
	var pr := LigneReglage.liste("Préréglage", noms, Qualite.niveau if Qualite.detail.is_empty() else 4, func(v):
		if int(v) < 4:
			Qualite.niveau = int(v)
			Qualite.detail.clear()
		_fini()
		_refaire(1)).avec("Règle tous les détails d'un coup. " + ThemeOnirique.description(Qualite.niveau), 3)
	_ajouter(pr)
	_titre("NETTETÉ ET FLUIDITÉ")
	var bl := []
	for i in Qualite.METHODES.size():
		if i > 0 and not Materiel.verdict(Qualite.METHODES[i])[0]:
			bl.append(i)
	var me := LigneReglage.liste("Mise à l'échelle", Qualite.NOMS_METHODES, Qualite.METHODES.find(Qualite.o.methode), func(v):
		Qualite.o.methode = Qualite.METHODES[int(v)]
		_fini()
		_refaire(3)).avec("Le jeu est calculé plus petit puis agrandi proprement : beaucoup plus fluide. FSR 2.2 est plus net que FSR 1.0, un peu plus lourd. Les méthodes que ta machine refuse sont sautées.")
	me.bloques = bl
	_ajouter(me)
	if Qualite.o.methode in ["fsr1", "fsr2", "metalfx", "fsr4"]:
		_liste("Taille du rendu", "taille_rendu", Qualite.NOMS_TAILLES, "Plus c'est petit, plus c'est fluide, mais l'image perd en finesse.", 3, true)
		_curseur("Netteté", "nettete", 0.0, 1.0, 0.05, "%", "Renforce les contours après l'agrandissement.", true)
	_liste("Anticrénelage", "anticrenelage", Qualite.ANTICRENELAGE, "Lisse les bords en escalier. Avec FSR 2.2 ou MetalFX, il est déjà compris.", 2, true)
	_titre("DÉTAILS")
	for g in Qualite.GROUPES:
		var l := LigneReglage.liste(g[1], Qualite.NOMS, int(Qualite.detail.get(g[0], Qualite.niveau)), func(v):
			Qualite.detail[g[0]] = int(v)
			_fini()).avec(g[2], g[3])
		_ajouter(l)
	_titre("COULEURS")
	_curseur("Luminosité", "luminosite", 0.7, 1.4, 0.05, "%", "Éclaircit ou assombrit toute l'image.", true)
	_curseur("Contraste", "contraste", 0.8, 1.3, 0.05, "%", "Écart entre les zones claires et sombres.", true)
	_curseur("Saturation", "saturation", 0.0, 1.5, 0.05, "%", "Force des couleurs. À zéro : noir et blanc.", true)


func _ecran() -> void:
	_titre("FENÊTRE")
	_liste("Affichage", "fenetre", ["Fenêtre", "Plein écran", "Plein écran exclusif"], "Le mode exclusif réduit un peu le délai, mais passer d'une fenêtre à l'autre est plus lent.")
	var tailles := Qualite.RESOLUTIONS.map(func(r): return "%d × %d" % [r.x, r.y])
	_liste("Taille de la fenêtre", "resolution", tailles, "Seulement en mode fenêtre. En plein écran, le jeu prend la taille de l'écran ; pour l'alléger, utilise la mise à l'échelle.", -1, false, Qualite.redimensionner)
	var ecrans := []
	for i in maxi(DisplayServer.get_screen_count(), 1):
		ecrans.append("Écran %d" % (i + 1))
	Qualite.o.ecran = clampi(Qualite.o.ecran, 0, ecrans.size() - 1)
	_liste("Écran", "ecran", ecrans, "Sur quel écran afficher le jeu.")
	_titre("FLUIDITÉ")
	_liste("Synchronisation verticale", "synchro", ["Non", "Oui", "Adaptative", "Rapide"], "Évite que l'image se déchire. « Rapide » garde le délai le plus court, mais fait travailler la carte à fond.")
	_liste("Limite d'images", "ips_max", Qualite.IPS.map(func(n): return "Aucune" if n == 0 else "%d par seconde" % n), "Limiter les images fait moins chauffer l'ordinateur.")
	var ge := Materiel.generation()
	var lg := _liste("Images générées", "generation", ["Non", "Par la carte"], (("Le pilote glisse une image inventée entre deux vraies. " + ge[1] + " Utile dès 60 img/s, sur un écran de 120 Hz ou plus. Le compteur du jeu ne montre que les vraies.") if ge[0] else String(ge[1])))
	if not ge[0]:
		lg.bloques = [1]
	_titre("VUE")
	_curseur("Champ de vision", "champ_vision", 60.0, 105.0, 1.0, "%d°", "Largeur de ce que tu vois. Plus grand : plus de sensation de vitesse.", true)


func _commandes() -> void:
	_titre("SOURIS ET MANETTE")
	_curseur("Sensibilité de la souris", "sensibilite", 0.2, 3.0, 0.05, "%.2f", "Vitesse de la caméra à la souris.")
	_curseur("Sensibilité de la manette", "sens_manette", 0.3, 2.5, 0.05, "%.2f", "Vitesse de la caméra au stick droit.")
	_oui("Inverser la caméra verticale", "inverser_y", "Pousser vers le haut fait regarder vers le bas.")
	_oui("Vibrations", "vibrations", "La manette vibre pendant les chocs et les explosions.")
	for bloc in [["DÉPLACEMENT", 0, 9], ["COMBAT", 9, 23], ["MENUS ET DIVERS", 23, Touches.ACTIONS.size()]]:
		_titre(bloc[0])
		for i in range(bloc[1], bloc[2]):
			var a: Array = Touches.ACTIONS[i]
			_ajouter(LigneReglage.touche(a[1], a[0], func(_autre):
				Qualite.sauver()
				for l in _lignes.get_children():
					l.queue_redraw()).avec("Valide, puis appuie sur la nouvelle touche, le bouton de souris ou le bouton de manette. Échap annule. Si une autre action s'en servait, elles échangent."))


## Refait l'onglet sans perdre la ligne choisie
func _refaire(i: int) -> void:
	var haut := _defile.scroll_vertical
	_remplir()
	(func():
		if i < _lignes.get_child_count() and _lignes.get_child(i) is LigneReglage:
			(_lignes.get_child(i) as Control).grab_focus()
		_defile.scroll_vertical = haut).call_deferred()


func _remettre() -> void:
	Qualite.o = Qualite.DEFAUTS.duplicate()
	Qualite.detail.clear()
	Qualite.niveau = 2
	Qualite.selon_carte()
	Touches.remettre()
	_fini()
	_refaire(1)


func _conseil() -> void:
	var c := Materiel.conseil()
	Qualite.niveau = c[0]
	Qualite.detail.clear()
	Qualite.o.methode = c[1]
	Qualite.o.taille_rendu = c[2]
	_fini()
	onglet = 0
	_refaire(1)


# ---------------------------------------------------------------- dessin

func _draw() -> void:
	var pas := int(_t * 8.0) if Qualite.o.fremissement else 0
	var coul: Color = ONGLETS[onglet][2]
	# grande bande de couleur en travers, derrière tout
	draw_colored_polygon(PackedVector2Array([Vector2(300, -10), Vector2(560, -10), Vector2(330, 910), Vector2(70, 910)]), Color(coul, 0.5))
	draw_set_transform(Vector2(44, 128), -0.05)
	Decoupe.etiquette(self, Vector2.ZERO, "PARAMÈTRES", 76, NOIR, BLANC, 0.0, 7, pas, coul)
	draw_set_transform(Vector2.ZERO)
	# à droite : explication, puis matériel
	var x := 1150.0
	var l := 410.0
	var p1 := Decoupe.froisser(PackedVector2Array([Vector2(x + 16, 128), Vector2(x + l + 10, 118), Vector2(x + l, 398), Vector2(x, 404)]), 31, 4.0, pas)
	Decoupe.piece(self, p1, BLANC, NOIR, 4.0, coul, Vector2(11, 11))
	if _choisie and is_instance_valid(_choisie):
		var f := ThemeOnirique.gras()
		draw_multiline_string(f, Vector2(x + 32, 176), _choisie.nom.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, l - 56, 34, 2, NOIR)
		var bas := 176.0 + (36.0 if f.get_string_size(_choisie.nom.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x > l - 56 else 0.0)
		draw_multiline_string(ThemeOnirique.normal(), Vector2(x + 30, bas + 38), _choisie.aide, HORIZONTAL_ALIGNMENT_LEFT, l - 60, 23, 6, Color(NOIR, 0.85))
		if _choisie.cout >= 0:
			draw_string(f, Vector2(x + 26, 378), "COÛT", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, NOIR)
			for i in 3:
				draw_colored_polygon(Decoupe.biais(Vector2(x + 82 + i * 30, 360), 22, 19, 6), Color(1.0, 0.18, 0.32) if i < _choisie.cout else Color(NOIR, 0.18))
	_materiel(Vector2(x, 440), l, pas)


func _materiel(o: Vector2, l: float, pas: int) -> void:
	var i := Materiel.info()
	var h := 354.0
	Decoupe.piece(self, Decoupe.froisser(PackedVector2Array([o + Vector2(10, 0), o + Vector2(l + 6, 6), o + Vector2(l - 4, h), o + Vector2(0, h - 8)]), 33, 4.0, pas), Color(NOIR, 0.94))
	Picto.dessiner(self, "puce", o + Vector2(52, 38), 34)
	Decoupe.etiquette(self, o + Vector2(92, 50), "TA MACHINE", 28, NOIR, BLANC, 0.0, 9)
	var f := ThemeOnirique.normal()
	var y := o.y + 92.0
	for t in [i.carte, "%s, %d cœurs" % [i.processeur, i.coeurs], "%d Go de mémoire, %s" % [i.memoire, i.api]]:
		draw_string(f, Vector2(o.x + 24, y), String(t), HORIZONTAL_ALIGNMENT_LEFT, l - 46, 20, Color(BLANC, 0.9), TextServer.JUSTIFICATION_NONE)
		y += 25.0
	y += 12.0
	for m in ["fsr1", "fsr2", "fsr4", "metalfx"]:
		var v := Materiel.verdict(m)
		var c := Color(0.25, 0.9, 0.5) if v[0] else Color(0.55, 0.52, 0.62)
		draw_colored_polygon(Decoupe.biais(Vector2(o.x + 22, y - 15), 13, 17, 5), c)
		draw_string(ThemeOnirique.gras(), Vector2(o.x + 50, y), Qualite.NOMS_METHODES[Qualite.METHODES.find(m)], HORIZONTAL_ALIGNMENT_LEFT, -1, 23, BLANC if v[0] else Color(BLANC, 0.6))
		draw_string(f, Vector2(o.x + 50, y + 20), String(v[1]), HORIZONTAL_ALIGNMENT_LEFT, l - 70, 18, Color(c.lightened(0.2), 0.95))
		y += 46.0


## Petit bouton : une bande de papier
class BoutonPapier extends Button:
	var t := ""

	func _init(texte: String, action: Callable) -> void:
		t = texte
		flat = true
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for e in ["normal", "hover", "pressed", "focus", "disabled"]:
			add_theme_stylebox_override(e, StyleBoxEmpty.new())
		mouse_entered.connect(func(): if not Touches.manette: grab_focus())
		focus_entered.connect(func(): ThemeOnirique.son(self, 620.0))
		pressed.connect(func():
			ThemeOnirique.son(get_tree().root, 930.0, 0.14, -12.0)
			action.call())

	func _draw() -> void:
		var on := has_focus()
		Decoupe.piece(self, Decoupe.froisser(Decoupe.biais(Vector2.ZERO, size.x - 12, size.y - 6, 9), t.length(), 3.0), Decoupe.BLANC if on else Decoupe.NOIR, Decoupe.NOIR if on else Decoupe.BLANC, 3.0, EcranReglages.BLEU if on else Color.TRANSPARENT)
		draw_string(ThemeOnirique.gras(), Vector2(0, size.y * 0.5 + 8), t, HORIZONTAL_ALIGNMENT_CENTER, size.x - 4, 28, Decoupe.NOIR if on else Decoupe.BLANC)
