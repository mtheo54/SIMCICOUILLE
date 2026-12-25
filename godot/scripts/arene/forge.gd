class_name Forge
extends Control
## La Forge de sorts (Tab ou G) : le jeu se met en pause, on compose ses 6 sorts sur une grille hexagonale.
## À gauche les runes (éléments, formes, modificateurs) ; au centre la grille, la case du haut reçoit le noyau ;
## à droite la fiche du sort (nom, combinaison, niveau, puissance, répartie) et les recettes toutes prêtes.
## Clic gauche : choisir une rune puis la poser sur une case qui touche le chemin (ou remplacer une rune).
## Clic droit : retirer une rune (ce qui n'est plus relié au noyau part avec). 1 à 6 : changer d'emplacement.

signal ferme

const TAILLE_HEX := 44.0
const PAS_RUNE := 48.0
const PAS_RECETTE := 19.0

var joueur: Node3D            # Combattant (arène) ou Combat (monde)
var monde := false            # dans le monde : niveaux gagnés seulement, parchemins cachés
var emplacement := 0
var rune_choisie := "feu"
var _police: Font
var _survol_case := Vector2i(99, 99)
var _survol_rune := ""
var _survol_recette := -1
var _zones_runes := {}         # id -> Rect2
var _zones_recettes := []      # [Rect2, nom]
var _zones_emplacements := []  # [Rect2, index]
var _t := 0.0
var atelier: Atelier
var _vers_atelier := Rect2()
var _curseur := Vector2.ZERO    # manette : point visé (centre d'une rune, d'une case, d'une recette)


func _ready() -> void:
	# « and_offsets » : sinon l'écran garde une taille nulle, se dessine quand même, et ne reçoit aucun clic
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	_police = ThemeDB.fallback_font
	if ResourceLoader.exists("res://assets/fonts/bc-600.woff2"):
		_police = load("res://assets/fonts/bc-600.woff2")
	visible = false
	if monde and not self is Atelier:
		atelier = Atelier.new()
		atelier.joueur = joueur
		atelier.monde = true
		atelier.forge = self
		add_child(atelier)


## Volet des armes ; les duos sans magicien n'ont pas d'autre volet
func montrer_atelier() -> void:
	atelier.ouvrir()
	queue_redraw()


func montrer_sorts() -> void:
	emplacement = joueur.choix
	_curseur = Vector2.ZERO
	queue_redraw()


func en_atelier() -> bool:
	return atelier != null and atelier.visible


func ouvrir() -> void:
	emplacement = joueur.choix
	_curseur = Vector2.ZERO
	Manette.oublier()
	visible = true
	Reseau.pause(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	queue_redraw()
	if atelier:
		atelier.visible = false
		if not joueur.avec_magie():
			montrer_atelier()


func fermer() -> void:
	visible = false
	if atelier:
		atelier.visible = false
	Reseau.pause(false)
	joueur.recompiler()
	joueur.regler_vue(joueur.iso)
	ferme.emit()


func _process(dt: float) -> void:
	if visible and not en_atelier():
		_t += dt
		queue_redraw()
		var d := Manette.pas(dt)
		if d != Vector2i.ZERO:
			var pts := _cibles()
			var i := Manette.voisin(_curseur, d, pts)
			if i >= 0:
				_viser(pts[i])
				Sfx.ui("ui_tap")


# ---------------------------------------------------------------- manette

## Tout ce que le curseur de la manette peut atteindre
func _cibles() -> Array:
	var l := []
	for id in _zones_runes:
		l.append((_zones_runes[id] as Rect2).get_center())
	for k in Runes.cases():
		l.append(_centre_grille() + Runes.vers_pixel(k, TAILLE_HEX))
	for z in _zones_recettes:
		l.append((z[0] as Rect2).get_center())
	return l


func _viser(p: Vector2) -> void:
	_curseur = p
	_survoler(p)


## La rune choisie va droit sur la première case qui peut la recevoir
func _viser_grille() -> void:
	var g := grille()
	var c := _centre_grille()
	var mieux := c + Runes.vers_pixel(Runes.SOURCE, TAILLE_HEX)
	if g.has(Runes.SOURCE):
		var bas := INF
		for k in Runes.cases():
			var p := c + Runes.vers_pixel(k, TAILLE_HEX)
			if Runes.posable(g, k) and p.distance_to(c) < bas:
				bas = p.distance_to(c)
				mieux = p
	_viser(mieux)


func _changer_emplacement(i: int) -> void:
	emplacement = wrapi(i, 0, 6)
	joueur.choisir(emplacement)
	Sfx.ui()


func _input(e: InputEvent) -> void:
	if not visible or en_atelier() or not (e is InputEventJoypadButton):
		return
	get_viewport().set_input_as_handled()
	if not e.pressed:
		return
	match e.button_index:
		JOY_BUTTON_A:
			var rune := _survol_rune
			_cliquer(_curseur, true)
			if rune != "" and rune_choisie == rune:
				_viser_grille()
		JOY_BUTTON_X:
			_cliquer(_curseur, false)
		JOY_BUTTON_Y:
			if _survol_rune != "":
				_viser_grille()
			elif _zones_runes.has(rune_choisie):
				_viser((_zones_runes[rune_choisie] as Rect2).get_center())
		JOY_BUTTON_LEFT_STICK:
			if atelier:
				montrer_atelier()
		JOY_BUTTON_LEFT_SHOULDER:
			_changer_emplacement(emplacement - 1)
		JOY_BUTTON_RIGHT_SHOULDER:
			_changer_emplacement(emplacement + 1)
		JOY_BUTTON_BACK:
			joueur.grilles[emplacement] = {}
			joueur.recompiler()
			Sfx.ui("erase")
		JOY_BUTTON_B, JOY_BUTTON_START:
			fermer()


func grille() -> Dictionary:
	return joueur.grilles[emplacement]


func _centre_grille() -> Vector2:
	var vp := get_viewport_rect().size
	return Vector2(vp.x * 0.5, vp.y * 0.5 - 20.0)


func _case_sous(p: Vector2) -> Vector2i:
	var c := _centre_grille()
	for k in Runes.cases():
		if (c + Runes.vers_pixel(k, TAILLE_HEX)).distance_to(p) < TAILLE_HEX * 0.86:
			return k
	return Vector2i(99, 99)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and not Touches.manette:
		_survoler(e.position)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			_cliquer(e.position, e.button_index == MOUSE_BUTTON_LEFT)
		accept_event()


func _survoler(p: Vector2) -> void:
	_survol_case = _case_sous(p)
	_survol_rune = ""
	for id in _zones_runes:
		if (_zones_runes[id] as Rect2).has_point(p):
			_survol_rune = id
	_survol_recette = -1
	for i in _zones_recettes.size():
		if (_zones_recettes[i][0] as Rect2).has_point(p):
			_survol_recette = i


func _cliquer(p: Vector2, gauche: bool) -> void:
	if gauche:
		if atelier and _vers_atelier.has_point(p):
			montrer_atelier()
			Sfx.ui("ui_switch")
			return
		for id in _zones_runes:
			if (_zones_runes[id] as Rect2).has_point(p):
				if _voilee(id):
					joueur.arene.message("Une rune que personne ne sait plus tracer.", Color(0.72, 0.8, 1.0))
					return
				rune_choisie = id
				Sfx.ui()
				return
		for z in _zones_recettes:
			if (z[0] as Rect2).has_point(p):
				if monde and _cache(z[1]):
					joueur.arene.message("Ce sort dort dans un sanctuaire. Une quête t'y mènera." if Runes.PARCHEMINS.has(z[1]) else "Ce sort est oublié depuis longtemps.", Color(1, 0.8, 0.5))
					return
				joueur.grilles[emplacement] = Runes.grille_de(z[1])
				joueur.recompiler()
				Sfx.ui("ui_switch")
				return
		for z in _zones_emplacements:
			if (z[0] as Rect2).has_point(p):
				emplacement = z[1]
				joueur.choisir(emplacement)
				Sfx.ui()
				return
		var c := _case_sous(p)
		if c != Vector2i(99, 99):
			poser(c, rune_choisie)
	else:
		var c := _case_sous(p)
		if c != Vector2i(99, 99):
			retirer(c)


func _unhandled_key_input(e: InputEvent) -> void:
	if not visible or en_atelier() or not (e is InputEventKey) or not e.pressed or e.echo:
		return
	var k: int = e.physical_keycode
	if k == KEY_TAB or k == Touches.de("forge") or k == KEY_ESCAPE:
		fermer()
	elif k == KEY_SPACE and atelier:
		montrer_atelier()
	elif k >= KEY_1 and k <= KEY_6:
		emplacement = k - KEY_1
		joueur.choisir(emplacement)
	elif k == KEY_DELETE or k == KEY_BACKSPACE:
		joueur.grilles[emplacement] = {}
		joueur.recompiler()
	get_viewport().set_input_as_handled()


func poser(c: Vector2i, id: String) -> void:
	var g := grille()
	if g.has(c):
		if c == Runes.SOURCE and Runes.type_de(id) != "element":
			joueur.arene.message("Le noyau doit être un élément", Color(1, 0.6, 0.4))
			return
		g[c] = id
	elif Runes.posable(g, c):
		if c == Runes.SOURCE and Runes.type_de(id) != "element":
			joueur.arene.message("Commence par un élément sur le noyau", Color(1, 0.6, 0.4))
			return
		g[c] = id
	else:
		return
	joueur.recompiler()
	Sfx.ui("ui_tap")


func retirer(c: Vector2i) -> void:
	var g := grille()
	if not g.has(c):
		return
	g.erase(c)
	Runes.elaguer(g)
	joueur.recompiler()
	Sfx.ui("erase")


# ---------------------------------------------------------------- dessin

func _texte(p: Vector2, t: String, taille: int, c := Color.WHITE, align := HORIZONTAL_ALIGNMENT_LEFT, larg := -1.0) -> void:
	draw_string_outline(_police, p, t, align, larg, taille, 4, Color(0, 0, 0, 0.55))
	draw_string(_police, p, t, align, larg, taille, c)


func _boite(r: Rect2, a := 0.7, bord := Color(1, 1, 1, 0.08)) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.04, 0.045, 0.09, a)
	s.set_corner_radius_all(12)
	s.border_color = bord
	s.set_border_width_all(1)
	draw_style_box(s, r)


func _hexagone(c: Vector2, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 6:
		var a := PI / 6.0 + i * PI / 3.0
		p.append(c + Vector2(cos(a), sin(a)) * r)
	return p


func _draw() -> void:
	if joueur == null or en_atelier():
		return
	var vp := get_viewport_rect().size
	# fond : nuit étoilée
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.025, 0.06, 0.88))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 160:
		var sp := Vector2(rng.randf() * vp.x, rng.randf() * vp.y)
		var b := 0.3 + 0.7 * absf(sin(_t * rng.randf_range(0.5, 2.0) + i))
		draw_circle(sp, rng.randf_range(0.6, 1.8), Color(0.7, 0.8, 1.0, 0.35 * b))
	_texte(Vector2(0, 54), "FORGE DE SORTS", 34, Color(1.0, 0.85, 0.55), HORIZONTAL_ALIGNMENT_CENTER, vp.x)
	_texte(Vector2(0, 80), "Pose un élément sur le noyau, puis étends le chemin. Chaque rune = +1 rang (1 Débutant → 10 Dieu). Un sort de rang R demande ses sorts de base à la maîtrise R − 1." + (" Rangs 9 et 10 : par parchemin." if monde else ""), 15, Color(1, 1, 1, 0.65), HORIZONTAL_ALIGNMENT_CENTER, vp.x)
	if atelier:
		_vers_atelier = Rect2(vp.x - 264, 28, 240, 40)
		_boite(_vers_atelier, 0.85, Color(1.0, 0.6, 0.3, 0.7))
		_texte(_vers_atelier.position + Vector2(0, 26), "ATELIER D'ARMES  (%s)" % (Touches.nom_bouton(JOY_BUTTON_LEFT_STICK) if Touches.manette else "Espace"), 15, Color(1.0, 0.8, 0.55), HORIZONTAL_ALIGNMENT_CENTER, 240)
	_emplacements(vp)
	_palette(vp)
	_grille_dessin()
	_fiche(vp)
	if Touches.manette:
		_curseur_dessin()
		_texte(Vector2(0, vp.y - 22), "%s : choisir / poser   ·   %s : retirer   ·   %s : runes ↔ grille   ·   %s / %s : emplacement   ·   %s : vider   ·   %s : revenir" % [JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_Y,
			JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_BACK, JOY_BUTTON_B].map(Touches.nom_bouton), 15, Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_CENTER, vp.x)
		return
	_texte(Vector2(0, vp.y - 22), "Clic gauche : choisir / poser une rune   ·   Clic droit : retirer   ·   1 à 6 : emplacement   ·   Suppr : vider   ·   Tab : revenir au combat", 15, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_CENTER, vp.x)


## Quatre coins dorés autour de ce que la manette vise
func _curseur_dessin() -> void:
	if _curseur == Vector2.ZERO and _zones_runes.has(rune_choisie):
		_viser((_zones_runes[rune_choisie] as Rect2).get_center())
	var r := Rect2(_curseur - Vector2.ONE * TAILLE_HEX * 0.8, Vector2.ONE * TAILLE_HEX * 1.6)
	if _survol_rune != "":
		r = _zones_runes[_survol_rune]
	elif _survol_recette >= 0:
		r = _zones_recettes[_survol_recette][0]
	coins(self, r.grow(3.0 + sin(_t * 6.0) * 1.5))


static func coins(toile: CanvasItem, r: Rect2) -> void:
	var l := minf(minf(r.size.x, r.size.y) * 0.3, 16.0)
	for c in [[r.position, 1, 1], [Vector2(r.end.x, r.position.y), -1, 1], [r.end, -1, -1], [Vector2(r.position.x, r.end.y), 1, -1]]:
		var p: Vector2 = c[0]
		toile.draw_polyline(PackedVector2Array([p + Vector2(l * c[1], 0), p, p + Vector2(0, l * c[2])]), Color(1, 0.85, 0.4), 3.0)


## Les recettes, et les formules oubliées déjà retrouvées
func _recettes() -> Array:
	return Runes.RECETTES + (Runes.OUBLIES.filter(func(x: Dictionary) -> bool: return joueur.maitrise.trouvailles.has("page:" + String(x.nom))) if monde else [])


## Un sort de parchemin pas encore trouvé reste un mystère
func _cache(nom: String) -> bool:
	if not monde or joueur.maitrise.tout_debloque:
		return false
	if Runes.PARCHEMINS.has(nom) or nom == Runes.PARCHEMIN_LUNE:
		return not joueur.maitrise.parchemins.has(nom)
	return not joueur.maitrise.lune and Runes.grille_de(nom)[Runes.SOURCE] == "lune"


## La rune Lune reste un mystère tant que Monsieur Lune ne l'a pas donnée
func _voilee(id: String) -> bool:
	return monde and id == "lune" and not joueur.maitrise.lune and not joueur.maitrise.tout_debloque


func _emplacements(vp: Vector2) -> void:
	_zones_emplacements.clear()
	var w := 150.0
	var x0 := vp.x * 0.5 - (6 * w + 5 * 8) * 0.5
	for i in 6:
		var r := Rect2(x0 + i * (w + 8), 96, w, 40)
		var rec: Dictionary = joueur.recettes[i]
		var actif := i == emplacement
		_boite(r, 0.85 if actif else 0.55, rec.couleur if actif else Color(1, 1, 1, 0.08))
		Logos.sort(self, rec, r.position + Vector2(20, 20), 18.0)
		_texte(r.position + Vector2(40, 26), "%d  %s" % [i + 1, rec.nom], 14, Color(1, 1, 1, 1.0 if actif else 0.7), HORIZONTAL_ALIGNMENT_LEFT, w - 44)
		_zones_emplacements.append([r, i])


func _palette(vp: Vector2) -> void:
	_zones_runes.clear()
	var r := Rect2(24, 150, 330, vp.y - 210)
	_boite(r, 0.7)
	var y := r.position.y + 30
	for groupe in [["ÉLÉMENTS", Runes.ELEMENTS], ["FORMES", Runes.FORMES], ["MODIFICATEURS", Runes.MODIFS]]:
		_texte(Vector2(r.position.x + 16, y), groupe[0], 14, Color(1, 0.85, 0.55, 0.9))
		y += 10
		var i := 0
		for id in groupe[1]:
			var col := i % 3
			var cell := Rect2(r.position.x + 12 + col * 104, y + int(i / 3) * PAS_RUNE, 100, 47)
			var choisi: bool = id == rune_choisie
			if choisi or id == _survol_rune:
				draw_rect(cell, Color(1, 1, 1, 0.12 if choisi else 0.06))
			if choisi:
				draw_rect(cell, Runes.couleur_de(id), false, 1.5)
			draw_circle(cell.position + Vector2(50, 18), 16, Color(0.08, 0.09, 0.16, 0.95))
			if _voilee(id):
				_texte(cell.position + Vector2(0, 25), "?", 20, Color(1, 1, 1, 0.4), HORIZONTAL_ALIGNMENT_CENTER, 100)
			else:
				Runes.icone(self, id, cell.position + Vector2(50, 18), 13.0)
			_texte(cell.position + Vector2(0, 45), "? ? ?" if _voilee(id) else Runes.nom_de(id), 12, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_CENTER, 100)
			_zones_runes[id] = cell
			i += 1
		y += ceili(i / 3.0) * PAS_RUNE + 26
	# info de la rune survolée
	var info := _survol_rune if _survol_rune != "" else rune_choisie
	if _voilee(info):
		return
	_texte(Vector2(r.position.x + 16, r.end.y - 34), Runes.nom_de(info), 15, Runes.couleur_de(info))
	_texte(Vector2(r.position.x + 16, r.end.y - 14), Runes.desc_de(info), 12, Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 30)


func _grille_dessin() -> void:
	var c := _centre_grille()
	var g := grille()
	var rec: Dictionary = joueur.recettes[emplacement]
	# grand hexagone de fond
	draw_colored_polygon(_hexagone(c, TAILLE_HEX * 5.4), Color(0.05, 0.06, 0.13, 0.85))
	draw_polyline(_hexagone(c, TAILLE_HEX * 5.4) + PackedVector2Array([_hexagone(c, TAILLE_HEX * 5.4)[0]]), Color(0.5, 0.6, 1.0, 0.25), 2.0)
	# liens entre runes posées (chemin lumineux)
	for k in g:
		for n in Runes.voisins(k):
			if g.has(n) and (n.x > k.x or (n.x == k.x and n.y > k.y)):
				var a := c + Runes.vers_pixel(k, TAILLE_HEX)
				var b := c + Runes.vers_pixel(n, TAILLE_HEX)
				draw_line(a, b, Color(rec.couleur, 0.35), 9.0)
				draw_line(a, b, Color(1, 1, 1, 0.85), 2.5)
	# cases
	for k in Runes.cases():
		var p := c + Runes.vers_pixel(k, TAILLE_HEX)
		var pleine := g.has(k)
		var posable := Runes.posable(g, k)
		var survol := k == _survol_case
		var fond := Color(0.09, 0.1, 0.18, 0.95)
		if k == Runes.SOURCE:
			fond = Color(0.16, 0.12, 0.22, 0.95)
		draw_colored_polygon(_hexagone(p, TAILLE_HEX * 0.8), fond)
		var bord := Color(1, 1, 1, 0.12)
		if posable:
			bord = Color(1, 0.85, 0.5, 0.45 + 0.35 * absf(sin(_t * 3.0)))
		if survol and (posable or pleine):
			bord = Color(1, 1, 1, 0.9)
		var hx := _hexagone(p, TAILLE_HEX * 0.8)
		draw_polyline(hx + PackedVector2Array([hx[0]]), bord, 2.0)
		if pleine:
			var id: String = g[k]
			draw_circle(p, TAILLE_HEX * 0.52, Color(Runes.couleur_de(id), 0.22))
			Runes.icone(self, id, p, TAILLE_HEX * 0.42)
		elif survol and posable:
			Runes.icone(self, rune_choisie, p, TAILLE_HEX * 0.42, 0.45)
		elif k == Runes.SOURCE:
			_texte(p + Vector2(-40, 5), "noyau", 13, Color(1, 0.85, 0.55, 0.8), HORIZONTAL_ALIGNMENT_CENTER, 80)
	# niveau sous la grille
	var n := g.size()
	var y := c.y + TAILLE_HEX * 5.2 + 26
	for i in Runes.MAX_RUNES:
		var x := c.x + (i - (Runes.MAX_RUNES - 1) * 0.5) * 22
		draw_circle(Vector2(x, y), 6, Color(rec.couleur, 1.0) if i < n else Color(1, 1, 1, 0.15))
	_texte(Vector2(0, y + 26), "Rang %d / 10 · %s" % [rec.niveau, Maitrise.nom_rang(int(rec.niveau))], 15, Maitrise.couleur_rang(int(rec.niveau)), HORIZONTAL_ALIGNMENT_CENTER, get_viewport_rect().size.x)


func _fiche(vp: Vector2) -> void:
	var rec: Dictionary = joueur.recettes[emplacement]
	var r := Rect2(vp.x - 384, 150, 360, vp.y - 210)
	_boite(r, 0.75, Color(rec.couleur, 0.4))
	var x := r.position.x + 18
	var y := r.position.y + 36
	Logos.sort(self, rec, Vector2(r.end.x - 48, r.position.y + 46), 40.0)
	_texte(Vector2(x, y), rec.nom, 26, rec.couleur.lightened(0.3))
	y += 24
	if rec.combo != "":
		_texte(Vector2(x, y), "✦ combinaison", 14, Color(1, 0.85, 0.5))
		y += 20
	var ma: Maitrise = joueur.maitrise
	var nm: int = ma.niveau(String(rec.nom))
	var eff := ma.appliquer(rec)
	_texte(Vector2(x, y), "Rang %d · %s" % [rec.niveau, Maitrise.nom_rang(int(rec.niveau))] + ("   ·   attente %.1f s" % joueur.duree_repos(rec) if monde else ""), 15, Maitrise.couleur_rang(int(rec.niveau)))
	y += 22
	_texte(Vector2(x, y), "Maîtrise %d / 10   ·   puissance ×%.1f   ·   zone ×%.1f" % [nm, eff.puissance, eff.zone], 14, Color(1, 1, 1, 0.85))
	y += 10
	var bar := Rect2(x, y, r.size.x - 36, 5)
	draw_rect(bar, Color(0, 0, 0, 0.5))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * (1.0 if nm >= 10 else ma.xp(String(rec.nom)) / Maitrise.xp_requise(nm)), 5)), Color(1, 0.8, 0.3))
	y += 22
	# paliers de maîtrise
	for pal in [3, 5, 7, 10]:
		var ok: bool = nm >= int(pal)
		var droite: bool = pal in [5, 10]
		_texte(Vector2(x + (162 if droite else 0), y), ("✓ " if ok else "· ") + "m%d %s" % [pal, Maitrise.PALIERS[pal][0]], 13, Color(1, 0.85, 0.4) if ok else Color(1, 1, 1, 0.5), HORIZONTAL_ALIGNMENT_LEFT, 158)
		y += 17 if droite else 0
	var manque := ma.manque(rec)
	if not manque.is_empty():
		y += 4
		_texte(Vector2(x, y), "VERROUILLÉ — " + Maitrise.texte_manque(manque), 13, Color(1, 0.5, 0.4), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 36)
		y += 18
	y += 8
	var cp: Dictionary = rec.contreparties
	var rep: Array[String] = []
	if cp.incantation > 0.0:
		rep.append("incantation %.2f s" % cp.incantation)
	if cp.surcharge > 0.0:
		rep.append("surcharge +%d" % int(cp.surcharge))
	if cp.sang > 0.0:
		rep.append("prix du sang %d %%" % int(cp.sang * 100.0))
	if cp.epuisement > 0.0:
		rep.append("épuisement %.0f s" % cp.epuisement)
	var rouge := Color(1, 0.55, 0.45) if rep.size() > 0 else Color(0.6, 1, 0.6)
	_texte(Vector2(x, y), "Répartie : " + (", ".join(rep.slice(0, 2)) if rep.size() > 0 else "aucune"), 14, rouge, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 36)
	if rep.size() > 2:
		y += 17
		_texte(Vector2(x, y), ", ".join(rep.slice(2)), 14, rouge, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 36)
	y += 22
	# recettes toutes prêtes : toujours en entier au bas de la fiche, c'est la description qui se serre
	var recettes := _recettes()
	var haut_recettes := ceili(recettes.size() / 2.0) * PAS_RECETTE + 18.0
	var y_recettes := r.end.y - haut_recettes
	var courts: Array[String] = []         # « Ampleur ×2 »… : sur une seule ligne
	var longs: Array[String] = []
	for l in String(rec.desc).split("\n"):
		if l.contains(" ×") and l.length() < 18:
			courts.append(l)
		else:
			longs.append(l)
	if courts.size() > 0:
		longs.append("   ".join(courts))
	var pas := clampf((y_recettes - 12.0 - y) / maxf(longs.size(), 1.0), 12.0, 19.0)
	for l in longs:
		_texte(Vector2(x, y), "• " + l, 13 if pas > 15.0 else 12, Color(1, 1, 1, 0.78), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 36)
		y += pas
	y = y_recettes
	_texte(Vector2(x, y), "RECETTES (%s pour charger)" % (Touches.nom_bouton(JOY_BUTTON_A) if Touches.manette else "clic"), 14, Color(1, 0.85, 0.55, 0.9))
	y += 10
	_zones_recettes.clear()
	var col_w := (r.size.x - 36) * 0.5
	for i in recettes.size():
		var rr: Dictionary = recettes[i]
		var cell := Rect2(x + (i % 2) * col_w, y + int(i / 2) * PAS_RECETTE, col_w - 6, PAS_RECETTE - 1)
		if cell.end.y > r.end.y - 6:
			break
		if i == _survol_recette:
			draw_rect(cell, Color(1, 1, 1, 0.1))
		var rg: int = rr.chemin.size()
		var rc := Runes.compiler(Runes.grille_de(rr.nom))
		var libre: bool = joueur.maitrise.debloque(rc)
		if _cache(rr.nom):
			draw_circle(cell.position + Vector2(8, 11), 5, Color(0.35, 0.35, 0.4))
		else:
			Logos.sort(self, rc, cell.position + Vector2(7, 11), 10.0, Color.WHITE if libre else Color(0.5, 0.5, 0.55, 0.6))
		_texte(cell.position + Vector2(21, 16), "? ? ?" if _cache(rr.nom) else String(rr.nom), 13, Color(1, 1, 1, 0.85 if libre else 0.4), HORIZONTAL_ALIGNMENT_LEFT, col_w - 50)
		_texte(cell.position + Vector2(0, 16), "R%d" % rg, 11, Maitrise.couleur_rang(rg) if libre else Color(1, 1, 1, 0.3), HORIZONTAL_ALIGNMENT_RIGHT, col_w - 10)
		_zones_recettes.append([cell, rr.nom])
