class_name Atelier
extends Forge
## L'atelier d'armes : le même geste que la Forge de sorts, mais le noyau est au CENTRE de la grille. Il reçoit un cœur,
## puis on pose autour des pièces et une technique. Voir armes.gd pour les règles.
## C'est un volet de la Forge (« monde.forge.visible » reste vrai) : Espace ou le clic du stick gauche passe de l'un à
## l'autre quand un magicien fait partie du duo ; sans lui il n'y a pas de sorts, et l'atelier s'ouvre tout seul.

var forge: Forge
var _vue: SubViewport
var _socle: Node3D
var _image: TextureRect
var _montree := []
var _bouton := Rect2()


func _ready() -> void:
	super._ready()
	rune_choisie = "tranchant"
	_vue = SubViewport.new()
	_vue.size = Vector2i(720, 440)
	_vue.own_world_3d = true
	_vue.transparent_bg = true
	var petite_gpu := Materiel.puissance(Materiel.info().carte) == 0 or Qualite.niveau == 0 or bool(Qualite.o.get("patate", false))
	_vue.msaa_3d = Viewport.MSAA_DISABLED if petite_gpu else Viewport.MSAA_2X
	_vue.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_vue)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_CLEAR_COLOR
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.7, 0.72, 0.95)
	we.environment.ambient_light_energy = 0.7
	_vue.add_child(we)
	var s := DirectionalLight3D.new()
	s.rotation = Vector3(-0.7, 0.6, 0)
	s.light_energy = 1.2
	_vue.add_child(s)
	var c := Camera3D.new()
	c.fov = 30.0
	c.position = Vector3(0, 0.12, 1.75)
	_vue.add_child(c)
	c.look_at(Vector3.ZERO)
	_socle = Node3D.new()
	_vue.add_child(_socle)
	_image = TextureRect.new()
	_image.texture = _vue.get_texture()
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_image)


func ouvrir() -> void:
	_curseur = Vector2.ZERO
	emplacement = joueur.choix if not joueur.avec_magie() else int(joueur.choix_arme.get(joueur.duo[0], 0))
	Manette.oublier()
	visible = true
	_choisir_place(emplacement, false)


func fermer() -> void:
	visible = false
	forge.fermer()


func _process(dt: float) -> void:
	super._process(dt)
	if not visible:
		return
	_socle.rotation.y += dt * 0.7
	var f := fiche_arme()
	var cle := [f.famille, f.forme, f.coeur, f.legende]
	if cle != _montree:
		_montree = cle
		for x in _socle.get_children():
			x.queue_free()
		var l := ModeleArme.lame(f.famille, f.forme)
		var milieu: Vector3 = (l[1] as Vector3) * (0.42 if f.genre != "poings" else 0.2)
		var paire := ModeleArme.faire(f.famille, f.forme, f.coeur, f.legende)
		for i in 2:
			if paire[i] == null:
				continue
			var n: Node3D = paire[i]
			var p := Node3D.new()
			_socle.add_child(p)
			p.add_child(n)
			n.position = -milieu
			p.rotation = Vector3(0, PI * 0.5, 0.0) if f.famille != "magicien" else Vector3(0, 0, -PI * 0.42)
			if f.famille == "survivaliste":
				n.position = Vector3(0, 0, 0.06)
			if paire[1 - i] != null:
				p.position.z = -0.17 if i == 0 else 0.17
		_socle.scale = Vector3.ONE * minf(1.15 / maxf((l[1] as Vector3).length(), 0.55), 1.7) * (1.0 if f.famille != "magicien" else 0.75)


# ---------------------------------------------------------------- l'arme en cours

func place() -> Array:
	emplacement = emplacement % nombre_places()      # la classe a pu changer entre-temps (six armes sans magicien, trois avec)
	return joueur.emplacement_arme(emplacement) if not joueur.avec_magie() else [joueur.duo[0], emplacement]


func nombre_places() -> int:
	return 3 if joueur.avec_magie() else 6


func fiche_arme(i := -1) -> Dictionary:
	var e: Array = place() if i < 0 else (joueur.emplacement_arme(i) if not joueur.avec_magie() else [joueur.duo[0], i])
	return joueur.fiche_arme(e[0], e[1])


func grille() -> Dictionary:
	var e := place()
	return joueur.armes_de(e[0])[e[1]]


func _choisir_place(i: int, son := true) -> void:
	emplacement = wrapi(i, 0, nombre_places())
	if joueur.avec_magie():
		joueur.choix_arme[joueur.duo[0]] = emplacement
		joueur._equiper()
	else:
		joueur.choisir(emplacement)
	if son:
		Sfx.ui()


func _changer_emplacement(i: int) -> void:
	_choisir_place(i)


func _vider() -> void:
	var g := grille()
	g.clear()
	g[Armes.CENTRE] = "acier"
	joueur.recompiler()
	Sfx.ui("erase")


func poser(c: Vector2i, id: String) -> void:
	var g := grille()
	var genre := Armes.type_de(id)
	if c == Armes.CENTRE and genre != "coeur":
		joueur.arene.message("Le noyau attend un cœur : acier, braise, givre…", Color(1, 0.6, 0.4))
		return
	if c != Armes.CENTRE and genre == "coeur":
		g[Armes.CENTRE] = id                 # un cœur va toujours au centre
	elif g.has(c) or Armes.posable(g, c):
		if genre == "art":                   # une seule technique par arme
			for k in g.keys():
				if k != c and Armes.type_de(g[k]) == "art":
					g.erase(k)
			if c != Armes.CENTRE and not g.has(c) and not Armes.posable(g, c):
				joueur.recompiler()
				return
		g[c] = id
		Armes.elaguer(g)
	else:
		return
	joueur.recompiler()
	Sfx.ui("ui_tap")


func retirer(c: Vector2i) -> void:
	var g := grille()
	if not g.has(c) or c == Armes.CENTRE:
		return
	g.erase(c)
	Armes.elaguer(g)
	joueur.recompiler()
	Sfx.ui("erase")


# ---------------------------------------------------------------- souris, clavier, manette

func _cliquer(p: Vector2, gauche: bool) -> void:
	if gauche:
		if _bouton.has_point(p):
			basculer()
			return
		for id in _zones_runes:
			if (_zones_runes[id] as Rect2).has_point(p):
				rune_choisie = id
				if Armes.COEURS.has(id):
					poser(Armes.CENTRE, id)
				else:
					Sfx.ui()
				return
		for z in _zones_recettes:
			if (z[0] as Rect2).has_point(p):
				var e := place()
				joueur.armes_de(e[0])[e[1]] = Armes.grille_de(z[1], e[0])
				joueur.recompiler()
				Sfx.ui("ui_switch")
				return
		for z in _zones_emplacements:
			if (z[0] as Rect2).has_point(p):
				_choisir_place(z[1])
				return
	var c := _case_sous(p)
	if c != Vector2i(99, 99):
		if gauche:
			poser(c, rune_choisie)
		else:
			retirer(c)


## Retour à la Forge de sorts (réservée aux duos avec un magicien)
func basculer() -> void:
	if joueur.avec_magie():
		visible = false
		forge.montrer_sorts()
		Sfx.ui("ui_switch")
	else:
		joueur.arene.message("Pas de sorts sans magicien dans ton duo", Color(1, 0.8, 0.5))


func _unhandled_key_input(e: InputEvent) -> void:
	if not visible or not (e is InputEventKey) or not e.pressed or e.echo:
		return
	var k: int = e.physical_keycode
	if k == KEY_TAB or k == Touches.de("forge") or k == KEY_ESCAPE:
		fermer()
	elif k == KEY_SPACE:
		basculer()
	elif k >= KEY_1 and k < KEY_1 + nombre_places():
		_choisir_place(k - KEY_1)
	elif k == KEY_DELETE or k == KEY_BACKSPACE:
		_vider()
	get_viewport().set_input_as_handled()


func _input(e: InputEvent) -> void:
	if visible and e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_LEFT_STICK, JOY_BUTTON_BACK]:
		get_viewport().set_input_as_handled()
		if e.button_index == JOY_BUTTON_BACK:
			_vider()
		else:
			basculer()
		return
	super._input(e)


func _viser_grille() -> void:
	var g := grille()
	var c := _centre_grille()
	var mieux := c
	var bas := INF
	if not Armes.COEURS.has(rune_choisie):
		for k in Runes.cases():
			var p := c + Runes.vers_pixel(k, TAILLE_HEX)
			if Armes.posable(g, k) and p.distance_to(c) < bas:
				bas = p.distance_to(c)
				mieux = p
	_viser(mieux)


# ---------------------------------------------------------------- dessin

func _draw() -> void:
	if joueur == null:
		return
	var vp := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.05, 0.028, 0.02, 1.0))
	var foyer := _centre_grille()            # la lueur du foyer, et ses braises
	for i in 7:
		draw_circle(foyer, 330.0 - i * 34.0 + sin(_t * 1.7 + i) * 6.0, Color(1.0, 0.38, 0.08, 0.022))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 90:
		var h := fposmod(rng.randf() + _t * rng.randf_range(0.02, 0.07), 1.0)
		draw_circle(Vector2(rng.randf() * vp.x + sin(_t + i) * 14.0, vp.y * (1.0 - h)), rng.randf_range(0.8, 2.2), Color(1.0, 0.55, 0.15, 0.5 * (1.0 - h)))
	var f := fiche_arme()
	_texte(Vector2(0, 54), "ATELIER D'ARMES", 34, Color(1.0, 0.72, 0.35), HORIZONTAL_ALIGNMENT_CENTER, vp.x)
	_texte(Vector2(0, 80), "Le cœur va au centre, puis tu poses autour des pièces et une technique. Chaque pièce = +1 rang. Deux pièces identiques face à face s'équilibrent : +6 % de dégâts.", 15, Color(1, 1, 1, 0.65), HORIZONTAL_ALIGNMENT_CENTER, vp.x)
	_places_dessin(vp)
	_palette_armes(vp)
	_grille_armes(f)
	_fiche_dessin(vp, f)
	_bouton = Rect2()
	if joueur.avec_magie():
		_bouton = Rect2(vp.x - 264, 28, 240, 40)
		_boite(_bouton, 0.85, Color(0.7, 0.55, 1.0, 0.7))
		_texte(_bouton.position + Vector2(0, 26), "FORGE DE SORTS  (%s)" % (Touches.nom_bouton(JOY_BUTTON_LEFT_STICK) if Touches.manette else "Espace"), 15, Color(0.85, 0.78, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 240)
	if Touches.manette:
		_curseur_dessin()
		_texte(Vector2(0, vp.y - 22), "%s : choisir / poser   ·   %s : retirer   ·   %s : pièces ↔ grille   ·   %s / %s : arme   ·   %s : vider   ·   %s : revenir" % [JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_Y,
			JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_BACK, JOY_BUTTON_B].map(Touches.nom_bouton), 15, Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_CENTER, vp.x)
	else:
		_texte(Vector2(0, vp.y - 22), "Clic gauche : choisir / poser une pièce   ·   Clic droit : retirer   ·   1 à %d : arme   ·   Suppr : vider   ·   Tab : revenir au combat" % nombre_places(), 15, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_CENTER, vp.x)


func _places_dessin(vp: Vector2) -> void:
	_zones_emplacements.clear()
	var n := nombre_places()
	var w := 172.0
	var x0 := vp.x * 0.5 - (n * w + (n - 1) * 8 + (22 if n == 6 else 0)) * 0.5
	for i in n:
		var a := fiche_arme(i)
		var r := Rect2(x0 + i * (w + 8) + (22 if i >= 3 else 0), 96, w, 46)
		var actif := i == emplacement
		_boite(r, 0.9 if actif else 0.55, a.couleur if actif else Color(1, 1, 1, 0.08))
		Armes.icone(self, a.art, r.position + Vector2(22, 23), 13.0)
		_texte(r.position + Vector2(42, 20), "%d  %s" % [i + 1, a.nom], 13, Color(1, 1, 1, 1.0 if actif else 0.7), HORIZONTAL_ALIGNMENT_LEFT, w - 46)
		_texte(r.position + Vector2(42, 38), Specialites.nom(a.famille), 12, Color(Specialites.LISTE[a.famille].couleur).lightened(0.3), HORIZONTAL_ALIGNMENT_LEFT, w - 46)
		_zones_emplacements.append([r, i])


## Un cœur secret n'apparaît que chez celui qui l'a gagné
func _connu(id: String) -> bool:
	if id == "soleil":
		return joueur.boss_vaincus.has("soleil")
	return joueur.maitrise.tout_debloque or Armes.RELIQUES.any(func(x: Dictionary) -> bool: return (x.coeur == id or x.art == id) and joueur.maitrise.trouvailles.has("arme:" + String(x.nom)))


func _palette_armes(vp: Vector2) -> void:
	_zones_runes.clear()
	var r := Rect2(24, 150, 330, vp.y - 210)
	_boite(r, 0.75)
	var y := r.position.y + 30
	for groupe in [["CŒURS  (au centre)", Armes.COEURS], ["TECHNIQUES  (une par arme)", Armes.ARTS], ["PIÈCES", Armes.PIECES]]:
		_texte(Vector2(r.position.x + 16, y), groupe[0], 14, Color(1, 0.75, 0.4, 0.95))
		y += 10
		var i := 0
		for id in groupe[1]:
			if (groupe[1][id] as Dictionary).has("secret") and not _connu(id):
				continue
			var cell := Rect2(r.position.x + 12 + (i % 3) * 104, y + int(i / 3) * PAS_RUNE, 100, 47)
			var choisi: bool = id == rune_choisie
			if choisi or id == _survol_rune:
				draw_rect(cell, Color(1, 1, 1, 0.12 if choisi else 0.06))
			if choisi:
				draw_rect(cell, Armes.couleur_de(id), false, 1.5)
			draw_circle(cell.position + Vector2(50, 18), 16, Color(0.13, 0.08, 0.06, 0.95))
			Armes.icone(self, id, cell.position + Vector2(50, 18), 13.0)
			_texte(cell.position + Vector2(0, 45), Armes.nom_de(id), 12, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_CENTER, 100)
			_zones_runes[id] = cell
			i += 1
		y += ceili(i / 3.0) * PAS_RUNE + 26
	var info := _survol_rune if _survol_rune != "" else rune_choisie
	_texte(Vector2(r.position.x + 16, r.end.y - 34), Armes.nom_de(info), 15, Armes.couleur_de(info).lightened(0.2))
	draw_multiline_string(_police, Vector2(r.position.x + 16, r.end.y - 18), Armes.desc_de(info), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 30, 12, 2, Color(1, 1, 1, 0.75))


func _grille_armes(f: Dictionary) -> void:
	var c := _centre_grille()
	var g := grille()
	var col: Color = f.couleur
	var grand := _hexagone(c, TAILLE_HEX * 5.4)
	draw_colored_polygon(grand, Color(0.09, 0.055, 0.04, 0.88))
	draw_polyline(grand + PackedVector2Array([grand[0]]), Color(1.0, 0.6, 0.3, 0.3), 2.0)
	for k in g:
		for n in Runes.voisins(k):
			if g.has(n) and (n.x > k.x or (n.x == k.x and n.y > k.y)):
				var a := c + Runes.vers_pixel(k, TAILLE_HEX)
				var b := c + Runes.vers_pixel(n, TAILLE_HEX)
				draw_line(a, b, Color(col, 0.35), 9.0)
				draw_line(a, b, Color(1, 1, 1, 0.85), 2.5)
		# équilibre : un trait d'or relie les deux pièces jumelles
		if k != Armes.CENTRE and Armes.PIECES.has(g[k]) and g.get(-k, "") == g[k]:
			draw_line(c, c + Runes.vers_pixel(k, TAILLE_HEX), Color(1.0, 0.8, 0.3, 0.55 + 0.25 * sin(_t * 4.0)), 5.0)
	for k in Runes.cases():
		var p := c + Runes.vers_pixel(k, TAILLE_HEX)
		var pleine := g.has(k)
		var posable := Armes.posable(g, k)
		var centre: bool = k == Armes.CENTRE
		var t := TAILLE_HEX * (0.94 if centre else 0.8)
		var hx := _hexagone(p, t)
		draw_colored_polygon(hx, Color(0.24, 0.12, 0.06, 0.97) if centre else Color(0.14, 0.095, 0.075, 0.95))
		var bord := Color(col, 0.9) if centre else (Color(1, 0.75, 0.4, 0.35 + 0.3 * absf(sin(_t * 3.0))) if posable else Color(1, 1, 1, 0.12))
		if k == _survol_case and (posable or pleine):
			bord = Color(1, 1, 1, 0.9)
		draw_polyline(hx + PackedVector2Array([hx[0]]), bord, 3.0 if centre else 2.0)
		if pleine:
			draw_circle(p, t * 0.65, Color(Armes.couleur_de(g[k]), 0.2 + (0.1 * sin(_t * 3.0) if centre else 0.0)))
			Armes.icone(self, g[k], p, t * (0.62 if centre else 0.5))
		elif k == _survol_case and posable and not Armes.COEURS.has(rune_choisie):
			Armes.icone(self, rune_choisie, p, t * 0.5, 0.45)
	var y := c.y + TAILLE_HEX * 5.2 + 26
	for i in Armes.MAX:
		draw_circle(Vector2(c.x + (i - (Armes.MAX - 1) * 0.5) * 22, y), 6, col if i < g.size() else Color(1, 1, 1, 0.15))
	_texte(Vector2(0, y + 26), "Rang %d / 10%s" % [f.rang, "  ·  ARME LÉGENDAIRE" if f.legende else ""], 15, Color(1.0, 0.8, 0.3) if f.legende else Maitrise.couleur_rang(int(f.rang)), HORIZONTAL_ALIGNMENT_CENTER, get_viewport_rect().size.x)


func _fiche_dessin(vp: Vector2, f: Dictionary) -> void:
	var r := Rect2(vp.x - 384, 150, 360, vp.y - 210)
	_boite(r, 0.78, Color(f.couleur, 0.45))
	_image.position = r.position + Vector2(10, 6)
	_image.size = Vector2(r.size.x - 20, 168)
	var x := r.position.x + 18
	var l := r.size.x - 36
	var y := r.position.y + 192
	_texte(Vector2(x, y), f.nom, 22, (Color(1.0, 0.8, 0.3) if f.legende else (f.couleur as Color).lightened(0.35)), HORIZONTAL_ALIGNMENT_LEFT, l)
	y += 22
	# les cinq formes : celles passées, celle d'aujourd'hui, la prochaine
	var noms: Array = Armes.FAMILLES[f.famille].noms
	for i in 5:
		var px := x + 8 + i * (l - 16) / 4.0
		if i < 4:
			draw_line(Vector2(px, y), Vector2(px + (l - 16) / 4.0, y), Color(1, 0.8, 0.4, 0.8 if i < f.forme else 0.2), 2.0)
		draw_circle(Vector2(px, y), 7.0 if i == f.forme else 5.0, Color(1, 0.8, 0.35) if i <= f.forme else Color(0.35, 0.3, 0.28))
	y += 24
	var m: Maitrise = joueur.maitrise
	var cle := Combat.cle_arme(f.famille)
	_texte(Vector2(x, y), "Maîtrise %d / 10" % f.maitrise + ("   ·   à %d : %s" % [Armes.FORMES[f.forme + 1], noms[f.forme + 1]] if f.forme < 4 else "   ·   forme ultime"), 14, Color(1, 0.9, 0.7), HORIZONTAL_ALIGNMENT_LEFT, l)
	y += 8
	draw_rect(Rect2(x, y, l, 5), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(x, y, l * (1.0 if f.maitrise >= 10 else m.xp(cle) / Maitrise.xp_requise(f.maitrise)), 5), Color(1, 0.7, 0.25))
	y += 26
	var deg: float = float(f.degats) * Maitrise.mult_maitrise(int(f.maitrise)) * (1.0 + 0.06 * (joueur.niveau_heros() - 1))
	_texte(Vector2(x, y), "Dégâts %d   ·   %.1f coups / s   ·   portée %d m" % [roundi(deg), 1.0 / float(f.duree), roundi(f.portee)], 14, Color(1, 1, 1, 0.9))
	y += 24
	Armes.icone(self, f.art, Vector2(x + 14, y + 6), 14.0)
	_texte(Vector2(x + 38, y), "%s : %d dégâts" % [Armes.nom_de(f.art), roundi(deg * float(f.force_art))], 15, Color(1.0, 0.82, 0.4))
	_texte(Vector2(x + 38, y + 18), "%d mana   ·   attente %.1f s   ·   %s" % [joueur.cout_technique(f), joueur.repos_technique(f), Touches.nom("technique") if joueur.avec_magie() else Touches.nom("arme")], 13, Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_LEFT, l - 38)
	y += 42
	var bonus := []
	if f.critique > 0.0:
		bonus.append("critique %d %%" % roundi(f.critique * 100.0))
	if f.siphon > 0.0:
		bonus.append("vie rendue %.1f %%" % (f.siphon * 100.0))
	if f.zone > 1.0:
		bonus.append("taille ×%.2f" % f.zone)
	if f.equilibre > 0:
		bonus.append("équilibre +%d %%" % (6 * f.equilibre))
	if joueur.a("scientifique"):
		bonus.append("pièces du scientifique +25 %")
	if not bonus.is_empty():
		draw_multiline_string(_police, Vector2(x, y), "   ·   ".join(bonus), HORIZONTAL_ALIGNMENT_LEFT, l, 13, 2, Color(0.75, 1.0, 0.75, 0.9))
		y += 36
	var manque: String = joueur.manque_arme(f)
	if manque != "":
		_texte(Vector2(x, y), "VERROUILLÉE : il faut %s" % manque, 14, Color(1, 0.5, 0.4), HORIZONTAL_ALIGNMENT_LEFT, l)
	# les plans, au bas de la fiche
	var plans := Armes.plans(f.famille)
	y = r.end.y - 14.0 - plans.size() * 25.0
	_texte(Vector2(x, y - 10), "PLANS (%s pour charger)" % (Touches.nom_bouton(JOY_BUTTON_A) if Touches.manette else "clic"), 14, Color(1, 0.75, 0.4, 0.95))
	_zones_recettes.clear()
	for i in plans.size():
		var pl: Dictionary = plans[i]
		var cell := Rect2(x, y + i * 25.0, l, 23)
		var rang: int = 1 + pl.chemin.size()
		var libre: bool = joueur.maitrise.tout_debloque or Armes.manque(rang, joueur.niveau_heros(), joueur.a("scientifique"), joueur.maitrise.parchemins.size()) == ""
		if pl.has("legende"):
			draw_rect(cell, Color(1.0, 0.75, 0.2, 0.13 + 0.05 * sin(_t * 3.0)))
		if i == _survol_recette:
			draw_rect(cell, Color(1, 1, 1, 0.1))
		Armes.icone(self, pl.coeur, cell.position + Vector2(12, 11), 9.0, 1.0 if libre else 0.5)
		_texte(cell.position + Vector2(28, 17), pl.nom, 14, Color(Color(1.0, 0.82, 0.4) if pl.has("legende") else Color.WHITE, 0.95 if libre else 0.5), HORIZONTAL_ALIGNMENT_LEFT, l - 70)
		_texte(cell.position + Vector2(0, 17), "R%d" % rang, 12, Maitrise.couleur_rang(rang) if libre else Color(1, 1, 1, 0.35), HORIZONTAL_ALIGNMENT_RIGHT, l - 6)
		_zones_recettes.append([cell, pl])
