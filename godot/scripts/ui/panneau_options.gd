class_name PanneauOptions
extends VBoxContainer
## Les options, communes à l'accueil et à la pause : image, souris, et rappel des touches.

signal change                     # la qualité ou l'image a changé

const TOUCHES := [["Z Q S D", "Courir"], ["ESPACE", "Sauter, puis double saut de classe ; saut mural contre un mur"], ["MAJ", "Dash"], ["CLIC GAUCHE", "Lancer le sort ; tenir pour charger (maîtrise 3)"], ["CLIC DROIT", "Arme"], ["1 À 6", "Choisir un sort (ou la molette)"], ["TAB", "Forge de sorts"], ["I", "Fiche : double classe"],
	["C", "Glissade au sol, écrasement en l'air"], ["K", "Échanger les deux classes"], ["M", "Carte"], ["F1", "Caméra libre"], ["ÉCHAP", "Pause"]]

var premier: Control
var _desc: Label


func _init() -> void:
	Qualite.charger()
	add_theme_constant_override("separation", 6)
	var colonnes := HBoxContainer.new()
	colonnes.add_theme_constant_override("separation", 56)
	add_child(colonnes)
	var gauche := VBoxContainer.new()
	gauche.add_theme_constant_override("separation", 6)
	colonnes.add_child(gauche)
	var droite := VBoxContainer.new()
	droite.add_theme_constant_override("separation", 12)
	colonnes.add_child(droite)
	gauche.add_child(ThemeOnirique.texte("IMAGE ET SON", 20, ThemeOnirique.OR, true))
	premier = LigneReglage.liste("Qualité", Qualite.NOMS, Qualite.niveau, func(v):
		Qualite.niveau = int(v)
		_desc.text = ThemeOnirique.description(int(v))
		_fini())
	gauche.add_child(premier)
	_desc = ThemeOnirique.texte(ThemeOnirique.description(Qualite.niveau), 18, ThemeOnirique.DOUX)
	gauche.add_child(_desc)
	gauche.add_child(LigneReglage.liste("Plein écran", ["Non", "Oui"], int(Qualite.plein_ecran), func(v):
		Qualite.plein_ecran = v > 0.5
		_fini()))
	gauche.add_child(LigneReglage.liste("Synchronisation verticale", ["Non", "Oui"], int(Qualite.synchro), func(v):
		Qualite.synchro = v > 0.5
		_fini()))
	gauche.add_child(LigneReglage.curseur("Champ de vision", 60.0, 100.0, 1.0, Qualite.champ_vision, "%d°", func(v):
		Qualite.champ_vision = v
		_fini()))
	gauche.add_child(LigneReglage.curseur("Volume", 0.0, 1.0, 0.05, Qualite.volume, "%.2f", func(v):
		Qualite.volume = v
		_fini()))
	gauche.add_child(LigneReglage.liste("Images par seconde", ["Masquées", "Affichées"], int(Qualite.afficher_ips), func(v):
		Qualite.afficher_ips = v > 0.5
		_fini()))
	gauche.add_child(ThemeOnirique.texte("SOURIS", 20, ThemeOnirique.OR, true))
	gauche.add_child(LigneReglage.curseur("Sensibilité de la souris", 0.3, 2.5, 0.05, Qualite.sensibilite, "%.2f", func(v):
		Qualite.sensibilite = v
		_fini()))
	droite.add_child(ThemeOnirique.texte("COMMANDES", 20, ThemeOnirique.OR, true))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 9)
	for t in TOUCHES:
		var p := PanelContainer.new()
		var s := StyleBoxFlat.new()
		s.bg_color = Color(1, 1, 1, 0.1)
		s.border_color = Color(1, 1, 1, 0.35)
		s.set_border_width_all(1)
		s.border_width_bottom = 4
		s.set_corner_radius_all(6)
		s.content_margin_left = 10
		s.content_margin_right = 10
		p.add_theme_stylebox_override("panel", s)
		p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var c := ThemeOnirique.texte(t[0], 18, ThemeOnirique.TEXTE, true)
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		p.add_child(c)
		g.add_child(p)
		var l := ThemeOnirique.texte(t[1], 18, ThemeOnirique.DOUX)
		l.custom_minimum_size = Vector2(430, 0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		g.add_child(l)
	droite.add_child(g)


func _fini() -> void:
	Qualite.sauver()
	Qualite.fenetre()
	change.emit()
