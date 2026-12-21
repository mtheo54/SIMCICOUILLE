class_name HudArene
extends Control
## Interface de l'arène : barre des 6 sorts (touche, niveau, contreparties), viseur, vie, jauge de surcharge,
## carte du sort choisi et messages. Tout est dessiné en code (pas de scène), lisible et sobre.

var joueur: Combattant
var _msg := ""
var _msg_col := Color.WHITE
var _msg_t := 0.0
var _police: Font


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_police = ThemeDB.fallback_font
	if ResourceLoader.exists("res://assets/fonts/bc-600.woff2"):
		_police = load("res://assets/fonts/bc-600.woff2")


func message(t: String, c := Color.WHITE) -> void:
	_msg = t
	_msg_col = c
	_msg_t = 2.2


func _process(dt: float) -> void:
	_msg_t = maxf(_msg_t - dt, 0.0)
	queue_redraw()


func _texte(p: Vector2, t: String, taille: int, c := Color.WHITE, align := HORIZONTAL_ALIGNMENT_LEFT, larg := -1.0) -> void:
	draw_string_outline(_police, p, t, align, larg, taille, 4, Color(0, 0, 0, 0.6))
	draw_string(_police, p, t, align, larg, taille, c)


func _panneau(r: Rect2, a := 0.55) -> void:
	draw_style_box(_boite(a), r)


func _boite(a: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.05, 0.06, 0.09, a)
	s.set_corner_radius_all(10)
	s.border_color = Color(1, 1, 1, 0.08)
	s.set_border_width_all(1)
	return s


func _draw() -> void:
	if joueur == null:
		return
	var vp := get_viewport_rect().size
	var c := vp * 0.5
	# viseur : au centre (3e personne) ou sous la souris (2.5D)
	var col_v := Color(1, 1, 1, 0.9)
	var vc := c
	if joueur.iso:
		vc = get_viewport().get_mouse_position()
		if joueur.vise_force != Vector3.INF and joueur.cam:
			vc = joueur.cam.unproject_position(joueur.vise_force)
	draw_arc(vc, 9.0, 0, TAU, 32, Color(0, 0, 0, 0.5), 3.0)
	draw_arc(vc, 9.0, 0, TAU, 32, col_v, 1.5)
	draw_circle(vc, 1.8, col_v)
	var rec: Dictionary = joueur.recette()
	# incantation : arc qui se remplit autour du viseur
	if joueur.incante > 0.0:
		var t := 1.0 - joueur.incante / maxf(joueur.incante_total, 0.01)
		var sc: Color = rec.couleur
		draw_arc(vc, 22.0, -PI / 2, -PI / 2 + TAU * t, 48, sc.lightened(0.3), 4.0)
		_texte(vc + Vector2(-100, 48), "Incantation…", 16, sc.lightened(0.4), HORIZONTAL_ALIGNMENT_CENTER, 200)
	# barre de sorts (les 6 sorts fabriqués dans la Forge)
	var n := joueur.recettes.size()
	var w := 118.0
	var gap := 8.0
	var x0 := c.x - (n * w + (n - 1) * gap) * 0.5
	var y0 := vp.y - 112.0
	for i in n:
		var s: Dictionary = joueur.recettes[i]
		var r := Rect2(x0 + i * (w + gap), y0, w, 92)
		var choisi := i == joueur.choix
		_panneau(r, 0.78 if choisi else 0.5)
		var sc: Color = s.couleur
		if choisi:
			draw_rect(r.grow(2), sc, false, 2.5)
		# les runes du sort, en petit, en arc
		var runes: Array = s.runes
		draw_circle(r.position + Vector2(w * 0.5, 38), 22, Color(0.06, 0.07, 0.14, 0.95))
		draw_arc(r.position + Vector2(w * 0.5, 38), 22, 0, TAU, 32, Color(sc, 0.8), 2.0)
		Runes.icone(self, String(runes[0]) if runes.size() > 0 else "arcane", r.position + Vector2(w * 0.5, 38), 15.0)
		for j in mini(runes.size() - 1, 9):
			var ang := -PI * 0.95 + j * (PI * 0.21)
			var pp := r.position + Vector2(w * 0.5, 38) + Vector2(cos(ang), sin(ang)) * 31.0
			draw_circle(pp, 3.2, Runes.couleur_de(String(runes[j + 1])))
		_texte(r.position + Vector2(8, 18), str(i + 1), 14, Color(1, 1, 1, 0.7))
		var niv: int = s.niveau
		_texte(r.position + Vector2(0, 18), "niv %d" % niv, 13, _couleur_niveau(niv), HORIZONTAL_ALIGNMENT_RIGHT, w - 8)
		_texte(r.position + Vector2(0, 84), s.nom, 12, Color(1, 1, 1, 0.95 if choisi else 0.7), HORIZONTAL_ALIGNMENT_CENTER, w)
		if joueur.bloque > 0.0:
			draw_rect(r, Color(0.6, 0.05, 0.02, 0.45))
	# fiche du sort choisi (au-dessus de la barre)
	var cp: Dictionary = rec.contreparties
	var lignes: Array = []
	if cp.incantation > 0.0:
		lignes.append("Incantation %.2f s" % cp.incantation)
	if cp.surcharge > 0.0:
		lignes.append("Surcharge +%d" % int(cp.surcharge))
	if cp.sang > 0.0:
		lignes.append("Prix du sang %d %% PV" % int(cp.sang * 100.0))
	if cp.epuisement > 0.0:
		lignes.append("Épuisement %.0f s" % cp.epuisement)
	var carte := Rect2(vp.x - 414, vp.y - 98, 390, 74)
	_panneau(carte, 0.6)
	var titre := "%s  ·  niveau %d  ·  puissance ×%.1f" % [rec.nom, rec.niveau, rec.puissance]
	if rec.combo != "":
		titre = "✦ " + titre
	_texte(carte.position + Vector2(14, 24), titre, 16, Color(rec.couleur).lightened(0.35), HORIZONTAL_ALIGNMENT_LEFT, carte.size.x - 24)
	var compo: Array[String] = []
	for id in rec.runes:
		compo.append(Runes.nom_de(String(id)))
	_texte(carte.position + Vector2(14, 45), " → ".join(compo), 12, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_LEFT, carte.size.x - 28)
	_texte(carte.position + Vector2(14, 64), "Répartie : " + (" · ".join(lignes) if lignes.size() > 0 else "aucune"), 12, Color(1, 0.55, 0.45) if lignes.size() > 0 else Color(0.6, 1, 0.6))
	# vie et surcharge (en bas à gauche)
	var bx := Rect2(24, vp.y - 98, 300, 74)
	_panneau(bx, 0.55)
	_texte(bx.position + Vector2(14, 24), "Vie", 14, Color(1, 1, 1, 0.8))
	_jauge(Rect2(bx.position + Vector2(90, 12), Vector2(196, 14)), joueur.pv / Combattant.PV_MAX, Color(0.9, 0.2, 0.25))
	_texte(bx.position + Vector2(14, 52), "Surcharge", 14, Color(1, 1, 1, 0.8))
	_jauge(Rect2(bx.position + Vector2(90, 40), Vector2(196, 14)), joueur.surcharge / 100.0, Color(1.0, 0.55, 0.1).lerp(Color(1, 0.1, 0.05), joueur.surcharge / 100.0))
	if joueur.epuise > 0.0:
		_texte(bx.position + Vector2(14, 70), "Épuisé %.1f s" % joueur.epuise, 12, Color(1, 0.7, 0.4))
	# aide (en haut à gauche)
	var aide := Rect2(24, 24, 340, 172)
	_panneau(aide, 0.45)
	var l := ["ARÈNE — Godot 4.8 · Jolt · vue " + ("2.5D" if joueur.iso else "épaule"), "Clic gauche : lancer le sort   Clic droit : épée", "1 à 6 : choisir   Tab : Forge de sorts", "ZQSD / WASD · Maj courir · Espace sauter", "A (Q en AZERTY) : esquive   V : changer de vue", "Molette : zoom   Clic molette : tourner", "F : distorsion (" + Distorsion.nom_reglage() + ")"]
	for i in l.size():
		_texte(aide.position + Vector2(14, 26 + i * 22), l[i], 15 if i == 0 else 13, Color(1, 0.85, 0.5) if i == 0 else Color(1, 1, 1, 0.8))
	# message
	if _msg_t > 0.0:
		var a := clampf(_msg_t, 0.0, 1.0)
		_texte(Vector2(0, vp.y * 0.3), _msg, 30, Color(_msg_col, a), HORIZONTAL_ALIGNMENT_CENTER, vp.x)


func _jauge(r: Rect2, t: float, c: Color) -> void:
	draw_rect(r, Color(0, 0, 0, 0.5))
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(t, 0.0, 1.0), r.size.y)), c)


func _couleur_niveau(n: int) -> Color:
	if n >= 9:
		return Color(1.0, 0.35, 0.3)
	if n >= 6:
		return Color(1.0, 0.7, 0.3)
	if n >= 4:
		return Color(0.9, 0.9, 0.5)
	return Color(0.6, 1.0, 0.6)
