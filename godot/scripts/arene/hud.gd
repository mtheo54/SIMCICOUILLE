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
	_etiquettes()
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
	# charge : anneaux qui s'empilent (un tour par seconde), dans la couleur de la charge
	if joueur.charge >= 0.0:
		var ch: float = joueur.charge
		var cc := Maitrise.couleur_charge(rec.couleur, ch)
		var tours := int(ch)
		for k in mini(tours, 8):
			draw_arc(vc, 24.0 + k * 5.0, 0, TAU, 48, Color(cc, 0.55), 2.5)
		draw_arc(vc, 24.0 + mini(tours, 8) * 5.0, -PI / 2, -PI / 2 + TAU * fmod(ch, 1.0), 48, cc.lightened(0.2), 4.0)
		var mc := Maitrise.mult_charge(ch)
		_texte(vc + Vector2(-140, 78 + mini(tours, 8) * 5.0), "CHARGE %.1f s   ×%.1f puissance   masse %.2f" % [ch, mc.puissance, mc.masse], 15, cc.lightened(0.3), HORIZONTAL_ALIGNMENT_CENTER, 280)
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
		var rang: int = s.niveau
		_texte(r.position + Vector2(0, 18), "R%d" % rang, 13, Maitrise.couleur_rang(rang), HORIZONTAL_ALIGNMENT_RIGHT, w - 8)
		_texte(r.position + Vector2(0, 80), s.nom, 12, Color(1, 1, 1, 0.95 if choisi else 0.7), HORIZONTAL_ALIGNMENT_CENTER, w)
		# maîtrise du sort : niveau et barre d'expérience
		var nm: int = joueur.maitrise.niveau(String(s.nom))
		var barre := Rect2(r.position + Vector2(8, 85), Vector2(w - 16, 4))
		draw_rect(barre, Color(0, 0, 0, 0.5))
		var part := 1.0 if nm >= 10 else joueur.maitrise.xp(String(s.nom)) / Maitrise.xp_requise(nm)
		draw_rect(Rect2(barre.position, Vector2(barre.size.x * part, 4)), Color(1, 0.8, 0.3))
		_texte(r.position + Vector2(8, 68), "m%d" % nm, 12, Color(1, 0.85, 0.4))
		if not joueur.maitrise.debloque(s):
			draw_rect(r, Color(0.02, 0.02, 0.05, 0.6))
			_cadenas(r.position + Vector2(w * 0.5, 40))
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
	var carte := Rect2(vp.x - 474, vp.y - 116, 450, 92)
	_panneau(carte, 0.6)
	var nm2: int = joueur.maitrise.niveau(String(rec.nom))
	var eff := joueur.maitrise.appliquer(rec)
	var titre := "%s  ·  rang %d %s  ·  maîtrise %d/10  ·  ×%.1f" % [rec.nom, rec.niveau, Maitrise.nom_rang(int(rec.niveau)), nm2, eff.puissance]
	if rec.combo != "":
		titre = "✦ " + titre
	_texte(carte.position + Vector2(14, 24), titre, 16, Color(rec.couleur).lightened(0.35), HORIZONTAL_ALIGNMENT_LEFT, carte.size.x - 24)
	var compo: Array[String] = []
	for id in rec.runes:
		compo.append(Runes.nom_de(String(id)))
	_texte(carte.position + Vector2(14, 45), " → ".join(compo), 12, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_LEFT, carte.size.x - 170)
	var cout := joueur.cout_sort(rec)
	var aff := Specialites.affinite(joueur.duo, String(rec.element))
	_texte(carte.position + Vector2(0, 45), "%d mana%s" % [int(cout), " (affinité −30 %)" if aff else ""], 12, Color(0.55, 0.7, 1.0) if joueur.mana >= cout or joueur.mana_illimitee else Color(1, 0.4, 0.35), HORIZONTAL_ALIGNMENT_RIGHT, carte.size.x - 14)
	var manque := joueur.maitrise.manque(rec)
	if not manque.is_empty():
		_texte(carte.position + Vector2(14, 64), "Verrouillé — " + Maitrise.texte_manque(manque), 12, Color(1, 0.5, 0.4), HORIZONTAL_ALIGNMENT_LEFT, carte.size.x - 24)
	else:
		var prochain := ""
		for pal in [3, 5, 7, 10]:
			if nm2 < pal:
				prochain = "   ·   maîtrise %d : %s" % [pal, Maitrise.PALIERS[pal][0]]
				break
		_texte(carte.position + Vector2(14, 82), ("charge infinie : maintenir le clic" if nm2 >= 3 else "") + prochain, 11, Color(1, 0.85, 0.45), HORIZONTAL_ALIGNMENT_LEFT, carte.size.x - 24)
	if manque.is_empty():
		_texte(carte.position + Vector2(14, 64), "Répartie : " + (" · ".join(lignes) if lignes.size() > 0 else "aucune"), 12, Color(1, 0.55, 0.45) if lignes.size() > 0 else Color(0.6, 1, 0.6))
	# vie et surcharge (en bas à gauche)
	var bx := Rect2(24, vp.y - 150, 330, 126)
	_panneau(bx, 0.55)
	_texte(bx.position + Vector2(14, 22), Specialites.titre(joueur.duo[0], joueur.duo[1]), 15, Color(1, 0.85, 0.55))
	_texte(bx.position + Vector2(0, 22), "%s %d · %s %d" % [Specialites.nom(joueur.duo[0]), joueur.niveaux_spe[0], Specialites.nom(joueur.duo[1]), joueur.niveaux_spe[1]], 12, Color(1, 1, 1, 0.65), HORIZONTAL_ALIGNMENT_RIGHT, bx.size.x - 14)
	_texte(bx.position + Vector2(14, 50), "Vie", 14, Color(1, 1, 1, 0.8))
	_jauge(Rect2(bx.position + Vector2(90, 38), Vector2(226, 14)), joueur.pv / joueur.pv_max, Color(0.9, 0.2, 0.25))
	_texte(bx.position + Vector2(90, 50), "%d / %d" % [int(joueur.pv), int(joueur.pv_max)], 11, Color(1, 1, 1, 0.9), HORIZONTAL_ALIGNMENT_CENTER, 226)
	_texte(bx.position + Vector2(14, 76), "Mana", 14, Color(1, 1, 1, 0.8))
	_jauge(Rect2(bx.position + Vector2(90, 64), Vector2(226, 14)), 1.0 if joueur.mana_illimitee else joueur.mana / joueur.mana_max, Color(0.3, 0.5, 1.0))
	_texte(bx.position + Vector2(90, 76), "illimitée" if joueur.mana_illimitee else "%d / %d" % [int(joueur.mana), int(joueur.mana_max)], 11, Color(1, 1, 1, 0.9), HORIZONTAL_ALIGNMENT_CENTER, 226)
	_texte(bx.position + Vector2(14, 102), "Surcharge", 14, Color(1, 1, 1, 0.8))
	_jauge(Rect2(bx.position + Vector2(90, 90), Vector2(226, 14)), joueur.surcharge / 100.0, Color(1.0, 0.55, 0.1).lerp(Color(1, 0.1, 0.05), joueur.surcharge / 100.0))
	if joueur.epuise > 0.0:
		_texte(bx.position + Vector2(14, 120), "Épuisé %.1f s" % joueur.epuise, 12, Color(1, 0.7, 0.4))
	# aide (en haut à gauche)
	var aide := Rect2(24, 24, 340, 260)
	_panneau(aide, 0.45)
	var l := ["ARÈNE — Godot 4.8 · Jolt · première personne", "Clic gauche : lancer le sort   Clic droit : coup de bâton", "1 à 6 : choisir   Tab : Forge de sorts", "ZQSD / WASD · Maj courir · Espace sauter", "A (Q en AZERTY) : esquive", "F : distorsion (" + Distorsion.nom_reglage() + ")", "C : fiche   M : mana illimitée   N : tout débloquer", "Clic maintenu : charger (maîtrise 3)", "B : objet en main   H : vagues de monstres", "Ctrl : glissade   Espace maintenu : sauts enchaînés"]
	for i in l.size():
		_texte(aide.position + Vector2(14, 26 + i * 22), l[i], 15 if i == 0 else 13, Color(1, 0.85, 0.5) if i == 0 else Color(1, 1, 1, 0.8))
	# horde : temps, vague, monstres vaincus ; vitesse et élan
	var ar := joueur.arene
	if ar and ar.horde and ar.horde.actif:
		var hz: Horde = ar.horde
		var tx := "%d:%02d   vague %d   vaincus %d" % [int(hz.temps) / 60, int(hz.temps) % 60, hz.vague, hz.tues]
		_texte(Vector2(0, 44), tx, 26, Color(1, 0.85, 0.5), HORIZONTAL_ALIGNMENT_CENTER, vp.x)
	var vit := Vector2(joueur.velocity.x, joueur.velocity.z).length()
	_texte(Vector2(vp.x - 260, vp.y - 120), "%.1f m/s" % vit, 22, Color(0.6, 0.9, 1.0).lerp(Color(1, 0.5, 0.3), clampf((vit - 7.0) / 9.0, 0, 1)), HORIZONTAL_ALIGNMENT_RIGHT, 236)
	if joueur.elan > 0.3:
		_texte(Vector2(vp.x - 260, vp.y - 144), "élan +%.1f" % joueur.elan, 15, Color(1, 0.85, 0.4), HORIZONTAL_ALIGNMENT_RIGHT, 236)
	# lignes de vitesse sur les bords de l'écran au-delà de 9 m/s
	if vit > 9.0:
		var k := clampf((vit - 9.0) / 7.0, 0.0, 1.0)
		var rng := RandomNumberGenerator.new()
		rng.seed = int(Time.get_ticks_msec() / 50)
		for i in int(24 * k) + 6:
			var a := rng.randf() * TAU
			var dir := Vector2(cos(a), sin(a))
			var r0 := rng.randf_range(0.42, 0.55) * vp.y
			var p0 := c + dir * Vector2(vp.x / vp.y, 1.0) * r0
			draw_line(p0, p0 + dir * rng.randf_range(40, 140) * (0.5 + k), Color(1, 1, 1, 0.18 * k), rng.randf_range(1.0, 2.5))
	# message
	if _msg_t > 0.0:
		var a := clampf(_msg_t, 0.0, 1.0)
		_texte(Vector2(0, vp.y * 0.3), _msg, 30, Color(_msg_col, a), HORIZONTAL_ALIGNMENT_CENTER, vp.x)


func _jauge(r: Rect2, t: float, c: Color) -> void:
	draw_rect(r, Color(0, 0, 0, 0.5))
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(t, 0.0, 1.0), r.size.y)), c)


## petit cadenas (sort verrouillé)
func _cadenas(p: Vector2) -> void:
	draw_arc(p + Vector2(0, -6), 8, PI, TAU, 16, Color(1, 0.8, 0.5), 3.0)
	draw_rect(Rect2(p + Vector2(-11, -6), Vector2(22, 17)), Color(1, 0.8, 0.5))
	draw_circle(p + Vector2(0, 2), 3, Color(0.1, 0.1, 0.1))


func _couleur_niveau(n: int) -> Color:
	if n >= 9:
		return Color(1.0, 0.35, 0.3)
	if n >= 6:
		return Color(1.0, 0.7, 0.3)
	if n >= 4:
		return Color(0.9, 0.9, 0.5)
	return Color(0.6, 1.0, 0.6)


## Au-dessus de chaque adversaire : spécialité, niveau et barre de vie (masquée si plein et loin, pour ne pas encombrer)
func _etiquettes() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for n in get_tree().get_nodes_in_group("cibles"):
		var c := n as Cible
		if c.mort or not c.visible:
			continue
		if c is Monstre:
			# monstres de horde : seulement une petite barre, et seulement s'ils sont blessés
			if c.pv >= c.pv_max:
				continue
			var cm := get_viewport().get_camera_3d()
			var pm := cm.unproject_position(c.global_position + Vector3.UP * 1.4)
			draw_rect(Rect2(pm - Vector2(18, 0), Vector2(36, 4)), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(pm - Vector2(18, 0), Vector2(36 * clampf(c.pv / c.pv_max, 0, 1), 4)), Color(0.95, 0.25, 0.2))
			continue
		var tete := c.ragdoll.centre() + Vector3.UP * 0.9 if c.ragdoll.actif else c.global_position + Vector3.UP * 2.15
		if cam.is_position_behind(tete):
			continue
		var d := cam.global_position.distance_to(tete)
		if d > 40.0:
			continue
		var p := cam.unproject_position(tete)
		var w := 70.0
		var coul: Color = Specialites.LISTE[c.specialite].couleur
		var r := Rect2(p - Vector2(w * 0.5, 0), Vector2(w, 6))
		draw_rect(r.grow(1), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(r.position, Vector2(w * clampf(c.pv / c.pv_max, 0.0, 1.0), 6)), Color(0.9, 0.2, 0.22) if c.hostile else Color(0.75, 0.75, 0.75))
		_texte(p + Vector2(-80, -5), "%s · %d" % [Specialites.nom(c.specialite), c.niveau], 12, coul.lightened(0.35) if c.hostile else Color(0.85, 0.85, 0.85), HORIZONTAL_ALIGNMENT_CENTER, 160)
