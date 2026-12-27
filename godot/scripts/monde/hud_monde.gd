class_name HudMonde
extends Control
## Interface de combat du monde : portrait, vie et mana, six cartes de sorts, viseur, boussole, barres des monstres,
## épreuve en cours, messages, grande carte (M). Tout est en papier découpé (voir decoupe.gd) : noir, blanc et
## la couleur du sort choisi, formes penchées qui frémissent.

const OR := ThemeOnirique.OR
const NUIT := ThemeOnirique.NUIT
const NOIR := Decoupe.NOIR
const BLANC := Decoupe.BLANC
const VIE := Color(1.0, 0.16, 0.3)
const MANA := Color(0.24, 0.47, 1.0)
const COULEURS_BIOME := [Color(0.3, 0.85, 0.35), Color(1.0, 0.45, 0.65), Color(0.6, 0.35, 1.0), Color(1.0, 0.6, 0.15), Color(0.35, 0.75, 1.0), Color(0.2, 0.8, 0.7)]

var monde: Node
var combat: Combat
var heros: Heros
var carte_ouverte := false
var curseur := Vector2.ZERO              # sur la carte ouverte (souris, ou stick droit)
var _cadre_carte := Rect2()              # où la carte est dessinée, et le monde qu'elle couvre
var _monde_carte := Rect2()
var _gras: Font
var _fin: Font
var _t := 0.0
var _pv_avant := 1.0
var _pv := 1.0                          # vie affichée en retard (on voit ce qu'on vient de perdre)
var _touche := 0.0                      # croix du viseur quand un coup porte
var _choix_t := 0.0
var _choix := -1
var _biome := -1
var _biome_t := 0.0
var _ech := 1.0
var _annonce := ""                      # grande bande (sanctuaire révélé)
var _annonce_c := OR
var _annonce_t := 0.0
const BLEU_SK := Color(0.32, 0.45, 1.0)
const VIOLET_SK := Color(0.68, 0.3, 1.0)
var _annonce_2 := ""
var _retard_boss := 1.0
var _vie := VIE
var _mana := MANA
var _pas := 0                           # frémissement du papier (huit découpes par seconde)
var _mal := 0.0                         # secousse quand on est blessé
var _gonfle: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]   # agrandissement de chaque carte de sort
var _elan: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
## Tout redessiner à chaque image coûtait plus cher que le monde entier (une image affichée sans être redessinée ne coûte rien).
## Ce qui ne suit pas la caméra est confié à des copies de cette interface, une par MORCEAUX, qui prennent leurs valeurs ici.
## Chacune ne se redessine que si ce qu'elle montre a changé (_signature), au plus CADENCE fois par seconde ; une
## vérification toutes les SECOURS secondes rattrape ce que la signature ne regarde pas (touches changées, réglages…).
const CADENCE := [20.0, 30.0, 30.0, 40.0]
const MORCEAUX := ["boussole", "titres", "etat", "sorts", "radar"]
const SECOURS := {"boussole": 0.2, "titres": 0.5, "etat": 0.5, "sorts": 0.5, "radar": 0.25}
const A_SOI := ["source", "morceau", "_calme", "_copies", "_sig", "_age", "_noms", "monde", "_gras", "_fin"]
var source: HudMonde                    # la copie : celle dont elle prend les valeurs
var morceau := ""                       # et ce qu'elle dessine
var _sig := []
var _age := 0.0
var _calme: Control                     # porte les copies
var _copies: Array[HudMonde] = []
static var _noms := []
var _portrait: SubViewport
var _portrait_de := ""
var _portrait_t := 0.0                    # avant de reprendre la photo


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gras = ThemeOnirique.gras()
	_fin = ThemeOnirique.normal()
	if source:
		set_process(false)
		return
	_calme = Control.new()
	_calme.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_calme)
	for m in MORCEAUX:
		var c := HudMonde.new()
		c.source = self
		c.morceau = m
		c.monde = monde
		_calme.add_child(c)
		_copies.append(c)


## Le portrait : la tête du vrai héros, photographiée une seule fois à chaque changement de classe
func _photographier(c: String) -> void:
	_portrait_de = c
	_portrait_t = 0.5
	if _portrait:
		_portrait.queue_free()
	_portrait = SubViewport.new()
	_portrait.size = Vector2i(464, 464)
	_portrait.own_world_3d = true
	_portrait.transparent_bg = true
	var petite_gpu := Materiel.puissance(Materiel.info().carte) == 0 or Qualite.niveau == 0 or bool(Qualite.o.get("patate", false))
	_portrait.msaa_3d = Viewport.MSAA_DISABLED if petite_gpu else Viewport.MSAA_2X
	_portrait.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_portrait)
	var corps: Node3D = (load(Heros.modele_de(c, Partie.skin)) as PackedScene).instantiate()
	_portrait.add_child(corps)
	Toon.appliquer(corps, 0.006 if c == "furry" else 0.012, false)
	corps.rotation.y = 0.35
	var soleil := DirectionalLight3D.new()
	soleil.rotation = Vector3(-0.6, 0.7, 0)
	soleil.light_energy = 1.1
	_portrait.add_child(soleil)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_CLEAR_COLOR
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.75, 0.72, 0.9)
	we.environment.ambient_light_energy = 0.7
	_portrait.add_child(we)
	var cam := Camera3D.new()
	cam.fov = 26.0
	_portrait.add_child(cam)
	cam.position = Vector3(0, 1.62, 2.3)
	cam.look_at(Vector3(0, 1.5, 0))


func touche() -> void:
	_touche = 0.18


func message(t: String, c := Color.WHITE) -> void:
	monde.messages.dire(t, c)


func _process(dt: float) -> void:
	_t += dt
	_touche = maxf(_touche - dt, 0.0)
	_choix_t = maxf(_choix_t - dt, 0.0)
	_biome_t = maxf(_biome_t - dt, 0.0)
	_mal = maxf(_mal - dt * 3.5, 0.0)
	_pas = int(_t * 8.0) if Qualite.o.fremissement else 0
	_ech = float(Qualite.o.taille_hud)
	scale = Vector2(_ech, _ech)
	_vie = [VIE, Color(1.0, 0.55, 0.1), Color(1.0, 0.85, 0.15), Color(0.95, 0.95, 1.0)][Qualite.o.couleurs]
	_mana = [MANA, MANA, Color(0.6, 0.3, 1.0), Color(0.15, 0.8, 0.9)][Qualite.o.couleurs]
	if combat:
		if heros.classe != _portrait_de:
			_photographier(heros.classe)
		_portrait_t -= dt
		if _portrait_t <= 0.0 and visible:      # une photo ratée (carte lente ou mémoire pleine) laissait le cadre vide pour toujours
			_portrait_t = 2.0
			_portrait.render_target_update_mode = SubViewport.UPDATE_ONCE
		for i in 6:                     # ressort : la carte choisie dépasse puis revient
			var voulu := 1.0 if i == combat.choix else 0.0
			_elan[i] += ((voulu - _gonfle[i]) * 520.0 - _elan[i] * 26.0) * minf(dt, 0.03)
			_gonfle[i] = clampf(_gonfle[i] + _elan[i] * minf(dt, 0.03), 0.0, 1.25)
		var p := combat.pv / combat.pv_max
		if p < _pv_avant - 0.005:
			_mal = clampf(0.35 + (_pv_avant - p) * 3.0, _mal, 1.0)
		_pv_avant = p
		_pv = maxf(p, move_toward(_pv, p, dt * 0.4))
		if combat.choix != _choix:
			_choix = combat.choix
			_choix_t = 2.5
		var b: int = monde.gen.biome_en(heros.global_position.x, heros.global_position.z)
		if b != _biome and not monde.en_bas:
			_biome = b
			_biome_t = 3.5
	visible = combat != null and not monde.libre and not monde.forge.visible and not monde.fiche.visible and not monde.journal.visible and not monde.carnet.visible and not monde.grimoire.visible and not monde.dialogue.visible and not monde.ecran_clan.visible
	_annonce_t = maxf(_annonce_t - dt, 0.0)
	queue_redraw()
	_calme.visible = trajet < 0.0 and not carte_ouverte and not Arene.dedans is Lice
	if not visible or combat == null:
		return
	for c in _copies:
		c._age += dt
		if c.morceau == "boussole":
			c.visible = not monde.en_bas and Qualite.o.boussole
			if not c.visible:
				continue
		if _mal > 0.0 and c.morceau in ["etat", "sorts"]:        # blessé, tout tremble : là, à chaque image
			c._sig = []
		elif c._age < 1.0 / (60.0 if c.morceau == "boussole" else CADENCE[Qualite.niveau]):
			continue
		else:
			var s := _signature(c.morceau)
			if s == c._sig and c._age < SECOURS[c.morceau]:
				continue
			c._sig = s
		c._age = 0.0
		c.queue_redraw()


## Ce que montre un morceau, arrondi à moins d'un demi-pixel : pareil, pas besoin de le redessiner. _t dedans : il bouge tout le temps.
func _signature(m: String) -> Array:
	var h := heros.global_position
	var bouge := _t if Arene.dedans else 0.0          # en combat de boss, on garde l'ancienne cadence
	match m:
		"boussole":
			return [snappedf(heros.yaw_cam, 0.003), h.snapped(Vector3.ONE * 0.2), Reseau.compagnons.size(), _t if not Reseau.compagnons.is_empty() else 0.0]
		"titres":
			var q: Quetes = monde.quetes
			var i := q.suivi
			var suit := i >= 0 and q.acceptee(i)
			return [_pas, monde.premiers_pas.ligne() if monde.premiers_pas else monde.trame.ligne(), monde.trame.niveau_requis(), Arene.dedans != null, monde.en_bas,
				i, suit, q.etape(i) if suit and not q.finie(i) else -1, q.compte(i) if suit and not q.finie(i) else -1]
		"etat":
			var k := combat.pv / combat.pv_max
			if combat.bloque > 0.0:
				bouge = _t
			return [bouge, _pas, _portrait, combat.duo.duplicate(), combat.niveaux_spe.duplicate(), snappedf(k, 0.002), snappedf(_pv, 0.002), ceili(combat.pv), int(combat.pv_max), k < 0.3 and fmod(_t * 5.0, 1.0) < 0.35,
				snappedf(combat.bouclier_pv, 1.0), int(combat.mana), snappedf(combat.mana / combat.mana_max, 0.003), int(heros.dash_charges), heros.charges_max, combat.xp.duplicate(),
				ceili(monde.synergies.cd) if monde.synergies else 0, snappedf(heros.carburant, 0.01), snappedf(combat.surcharge, 0.4), Engine.get_frames_per_second() if Qualite.o.afficher_ips else 0]
		"sorts":
			var t := combat.talents
			var x := combat.maitres
			var magie := combat.avec_magie()
			var s := [bouge, _pas, magie, combat.choix, combat.duo.duplicate(), snappedf(maxf(_choix_t - 2.2, 0.0), 0.005), combat.parade, combat.arme().nom, combat.arme().art, ceili(combat.attente(combat.cle_technique())),
				snappedf(x.fougue, 0.005), x.actif, _t if x.titre_t > 0.0 or x.pret() else 0.0, combat.mana_illimitee]
			for i in 6:
				var cle: String = String(combat.recettes[i].nom) if magie else combat.cle_technique(i)
				var a := combat.attente(cle)
				s.append_array([snappedf(_gonfle[i], 0.004), cle, snappedf(combat.part_attente(cle), 0.006), snappedf(a, 0.1) if a < 1.0 else roundf(a)])
				if magie:
					s.append(combat.mana >= combat.cout_sort(combat.recettes[i]))
			if magie:
				s.append(roundi(combat.lassitude(String(combat.recette().nom)) * 100.0))
			else:
				s.append(combat.mana >= combat.cout_technique(combat.arme()))
			for id: String in combat.duo:
				var j: Array = t.jauge(id)
				s.append_array([int(j[0]), ceili(float(j[1])), snappedf(float(j[1]) / t.recharge(id), 0.003), snappedf(t.eclat.get(id, 0.0), 0.01)])
			s.append_array([t.force > 0.0, bool(t.concentre), t.triple > 0.0, t._bobine > 0.0, t._dome > 0.0, t._double > 0.0])
			return s
	# radar
	if not Reseau.compagnons.is_empty() or _biome_t > 0.0 or monde.en_bas and monde.envers.construit and (heros.skate.sur or monde.envers.phase == "course" or monde.envers.route.en_route):
		bouge = _t
	return [bouge, h.snapped(Vector3.ONE * 0.4), snappedf(heros.rotation.y, 0.03), snappedf(heros.yaw_cam, 0.03), monde.en_bas, Arene.dedans != null, heros.face_boss]


func _copier() -> void:
	if _noms.is_empty():
		for p in get_script().get_script_property_list():
			if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not p.name in A_SOI:
				_noms.append(p.name)
	for n in _noms:
		set(n, source.get(n))


## Ce qui ne suit pas la caméra
func _dessiner_calme(vp: Vector2) -> void:
	if PoseCamp.en_cours and PoseCamp.en_cours.ciel:
		return
	match morceau:
		"boussole":
			_boussole(vp)
		"titres":
			_chapitre()
			_titre_quete()
		"etat":
			_etat_heros(vp)
		"sorts":
			_sorts(vp)
		"radar":
			_amis()
			if monde.en_bas:
				_envers(vp)
			else:
				_radar_haut(vp)
				_lieu(vp)


func _texte(p: Vector2, t: String, taille: int, c := Color.WHITE, align := HORIZONTAL_ALIGNMENT_LEFT, larg := -1.0, gras := false) -> void:
	var f := _gras if gras else _fin
	draw_string_outline(f, p, t, align, larg, taille, 6, Color(NUIT, 0.55 * c.a))
	draw_string(f, p, t, align, larg, taille, c)


## Barre penchée, comme les menus
func _barre(p: Vector2, l: float, h: float, k: float, c: Color, retard := -1.0) -> void:
	var b := h * 0.5
	var q := func(x0: float, x1: float) -> PackedVector2Array:
		return PackedVector2Array([p + Vector2(x0 + b, 0), p + Vector2(x1 + b, 0), p + Vector2(x1, h), p + Vector2(x0, h)])
	draw_colored_polygon(q.call(-3.0, l + 3.0), Color(NUIT, 0.72))
	if retard > k:
		draw_colored_polygon(q.call(0.0, maxf(l * retard, 1.0)), Color(1, 0.9, 0.75, 0.85))
	if k > 0.004:
		draw_colored_polygon(q.call(0.0, l * clampf(k, 0.0, 1.0)), c)
		draw_line(p + Vector2(b, 1.5), p + Vector2(l * clampf(k, 0.0, 1.0) + b, 1.5), Color(1, 1, 1, 0.35), 2.0)


func _losange(c: Vector2, r: float, col: Color, plein := true) -> void:
	var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
	if plein:
		draw_colored_polygon(pts, col)
	else:
		pts.append(pts[0])
		draw_polyline(pts, col, 1.5, true)


func _draw() -> void:
	if source:
		_copier()
	if combat == null:
		return
	var vp := get_viewport_rect().size / _ech
	if source:
		_dessiner_calme(vp)
		return
	if trajet >= 0.0:
		_trajet(vp)
		return
	if carte_ouverte:
		if monde.en_bas:
			_carte_dessous(vp)
		else:
			_carte(vp)
		_curseur_carte(vp)
		return
	if PoseCamp.en_cours and PoseCamp.en_cours.ciel:
		HudLice.pose(self, vp, _pas)          # sur la maquette : rien que le village
		return
	if Arene.dedans is Lice:
		_viseur(vp * 0.5)
		_parade(vp)
		_etat_heros(vp)
		_sorts(vp)
		HudLice.dessiner(self, vp, monde, _ech, _pas)
		return
	_habitants(vp)
	_monstres(vp)
	_viseur(vp * 0.5)
	_parade(vp)
	_epreuve(vp)
	_trame(vp)
	_quete(vp)
	_tournee(vp)
	_mission(vp)
	_point(vp)
	_skate(vp)
	HudLice.pose(self, vp, _pas)
	if monde.rapide:
		monde.rapide.afficher(self, vp, _pas)
	if monde.en_bas and monde.envers.police:
		monde.envers.police.dessiner(self, vp, _pas)


## Parer : le rappel de la touche au moment doré (tant qu'on n'a pas pris le pli), et le mot quand c'est réussi
func _rythme(vp: Vector2) -> void:
	if not Qualite.o.repere_parade or not heros.actif_combat() or heros.fige:
		return
	var cam := get_viewport().get_camera_3d()
	var h: Vector3 = heros.global_position + Vector3.UP * 1.1
	if cam == null or cam.is_position_behind(h):
		return
	var o := cam.unproject_position(h)
	var n := 0
	for x: Array in monde.ecran.pressantes:
		var r := float(x[2])
		if r > 1.25 or r < 0.0 or n >= 3:
			continue
		var or_ := r < Alerte.SIGNAL
		var c := OR if or_ else Color(1.0, 0.3, 0.22, clampf((1.25 - r) * 2.4, 0.0, 0.85))
		var ray := 58.0 + 150.0 * r
		if n == 0:
			draw_arc(o, 58.0, 0, TAU, 40, Color(NOIR, 0.7), 9.0, true)
			draw_arc(o, 58.0, 0, TAU, 40, Color(BLANC, 0.9), 3.0, true)
		draw_arc(o, ray, 0, TAU, 48, Color(NOIR, c.a * 0.6), 11.0 if or_ else 8.0, true)
		draw_arc(o, ray, 0, TAU, 48, c, 6.0 if or_ else 4.0, true)
		var e: Vector3 = cam.global_basis.inverse() * ((x[0] as Vector3) - heros.global_position)      # d'où ça vient
		var d := Vector2(e.x, e.z)
		if d.length() > 0.6:
			d = d.normalized()
			var p := o + d * (ray + 12.0)
			draw_colored_polygon(PackedVector2Array([p + d * 30.0 + d.orthogonal() * 19.0, p + d * 30.0 - d.orthogonal() * 19.0, p]), Color(NOIR, c.a))
			draw_colored_polygon(PackedVector2Array([p + d * 26.0 + d.orthogonal() * 13.0, p + d * 26.0 - d.orthogonal() * 13.0, p + d * 5.0]), c)
		n += 1


## Le nom du coup qui vient, et quoi faire tant qu'on ne le connaît pas
func _coup_annonce(vp: Vector2, b: BossDuel) -> void:
	var l := Conseils.de(b)
	if l.is_empty() or not Qualite.o.repere_parade:
		return
	draw_set_transform(Vector2(vp.x * 0.5, 236), -0.01)
	Decoupe.etiquette(self, Vector2.ZERO, l[0], 34, BLANC, Color(0.75, 0.08, 0.1), 0.5, 661, _pas)
	if int(b.vus_coups.get(b.action, 0)) <= Conseils.VUS:
		Decoupe.etiquette(self, Vector2(0, 40), l[1], 24, NOIR, BLANC, 0.5, 662, 0)
	_droit()


func _parade(vp: Vector2) -> void:
	_rythme(vp)
	if combat.parade_eclat > 0.0:
		var k := combat.parade_eclat
		draw_set_transform(Vector2(vp.x * 0.5, vp.y * 0.36 - (1.0 - k) * 26.0), -0.05, Vector2.ONE * (1.0 + maxf(k - 0.85, 0.0) * 3.0))
		Decoupe.etiquette(self, Vector2.ZERO, "PARÉ !", 46, Color(NOIR, minf(k * 3.0, 1.0)), Color(OR, minf(k * 3.0, 1.0)), 0.5, 71, _pas)
		_droit()
		return
	var l: Array = monde.ecran.pressantes
	if combat.parades_nettes < 5 and not combat.parade and not l.is_empty() and float(l[0][2]) < Alerte.SIGNAL and not heros.skate.sur:
		draw_set_transform(Vector2(vp.x * 0.5, vp.y * 0.36), -0.04)
		Decoupe.etiquette(self, Vector2.ZERO, "%s : PARE !" % Touches.nom("parade"), 32, NOIR, OR, 0.5, 72, _pas)
		_droit()


## En ligne : le nom et la vie des autres joueurs, en haut à gauche
func _amis() -> void:
	var y := 44.0
	for id in Reseau.compagnons:
		var c: Compagnon = Reseau.compagnons[id]
		_repere(Vector2(34, y), -0.03)
		var l := Decoupe.etiquette(self, Vector2.ZERO, "%s  %d" % [c.nom.to_upper().left(16), c.niv], 22, NOIR, c.couleur, 0.0, 60 + int(id % 7), 0, NOIR)
		if c.ou != Reseau.ma_zone:
			Decoupe.etiquette(self, Vector2(l + 8, 0), ["EN HAUT", "EN BAS", "DANS UNE MINE", "DANS LA LICE", "AILLEURS", "DANS L'ARÈNE"][0 if c.ou == 0 else (1 if c.ou == 1 else (3 if c.ou == Reseau.LICE else 5 if c.ou == Reseau.SALLE else (2 if c.ou > 1 else 4)))], 18, BLANC, NOIR, 0.0, 61, 0)
		draw_colored_polygon(Decoupe.biais(Vector2(2, 9), 190, 9, 4), Color(NOIR, 0.8))
		draw_colored_polygon(Decoupe.biais(Vector2(2, 9), maxf(190.0 * clampf(c.pv, 0.0, 1.0), 1.0), 9, 4), _vie)
		y += 54.0
	_droit()


# ---------------------------------------------------------------- héros

## Repère penché : tout ce qui suit est dessiné tourné autour de p
func _repere(p: Vector2, angle := 0.0, ech := 1.0) -> void:
	draw_set_transform(p + _secousse(), angle, Vector2(ech, ech))


func _droit() -> void:
	draw_set_transform(Vector2.ZERO)


func _secousse() -> Vector2:
	return Vector2(Decoupe.hasard(int(_t * 40.0)), Decoupe.hasard(int(_t * 40.0) + 9)) * _mal * 9.0


## Jauge découpée : papier noir, liseré blanc, remplissage penché, perte récente en blanc
func _jauge(l: float, h: float, k: float, c: Color, graine: int, retard := -1.0) -> void:
	var b := h * 0.42
	Decoupe.piece(self, Decoupe.froisser(Decoupe.biais(Vector2(-8, -6), l + 16, h + 12, b * 1.2), graine, 3.0, _pas), NOIR, BLANC, 3.0)
	if retard > k + 0.002:
		draw_colored_polygon(Decoupe.biais(Vector2.ZERO, maxf(l * retard, 2.0), h, b), BLANC)
	if k > 0.004:
		draw_colored_polygon(Decoupe.biais(Vector2.ZERO, l * clampf(k, 0.0, 1.0), h, b), c)
		draw_colored_polygon(Decoupe.biais(Vector2(b * 0.62, 0), l * clampf(k, 0.0, 1.0), h * 0.34, b * 0.34), c.lightened(0.35))


func _etat_heros(vp: Vector2) -> void:
	var o := Vector2(34, vp.y - 34)
	var cl: Color = Specialites.LISTE[combat.duo[0]].couleur
	# Plaque diagonale style Persona 5 / Smash Bros derrière l'ensemble portrait + PV + Mana
	_repere(Vector2(24, vp.y - 178), -0.045)
	Decoupe.piece(self, Decoupe.froisser(Decoupe.biais(Vector2(182, 22), 372, 134, 22), 2, 3.0, _pas), Color(NOIR, 0.86), cl, 3.5, Color(1.0, 0.16, 0.3, 0.35), Vector2(8, 8))
	_droit()
	# portrait : la tête du héros sort du cadre
	_repere(o)
	var cadre := Decoupe.froisser(PackedVector2Array([Vector2(26, -172), Vector2(172, -196), Vector2(190, -22), Vector2(2, 0)]), 3, 3.0, _pas)
	Decoupe.piece(self, cadre, cl, BLANC, 5.0, NOIR, Vector2(9, 9))
	Decoupe.trame(self, cadre, cl.darkened(0.45))
	if _portrait:
		var q := PackedVector2Array([Vector2(8, -232), Vector2(200, -232), cadre[2], cadre[3]])
		var uv := PackedVector2Array()
		for p in q:
			uv.append((p - Vector2(-16, -232)) / 232.0)
		draw_polygon(q, [Color.WHITE], uv, _portrait.get_texture())
	# niveau
	_repere(o + Vector2(2, 2), -0.09)
	Decoupe.etiquette(self, Vector2(-14, -2), "NIV", 24, BLANC, NOIR, 0.0, 5, _pas)
	Decoupe.gros(self, Vector2(40, 2), str(combat.niveau_heros()), 66, BLANC, NOIR, 18)
	# vie
	var k := combat.pv / combat.pv_max
	var rouge := _vie
	if k < 0.3:
		rouge = BLANC if fmod(_t * 5.0, 1.0) < 0.35 else _vie
	_repere(Vector2(236, vp.y - 128), -0.05)
	_jauge(300, 32, k, rouge, 7, _pv)
	if combat.bouclier_pv > 0.0:
		draw_colored_polygon(Decoupe.biais(Vector2(0, -15), 300.0 * minf(combat.bouclier_pv / combat.pv_max, 1.0), 6, 3), Color(0.6, 0.92, 1.0))
	Decoupe.gros(self, Vector2(8, 34), str(ceili(combat.pv)), 54 + int(_mal * 26.0), BLANC, NOIR, 16)
	Decoupe.gros(self, Vector2(200, 27), "/ %d" % int(combat.pv_max), 24, BLANC, NOIR, 9, HORIZONTAL_ALIGNMENT_RIGHT, 96)
	# mana
	_repere(Vector2(228, vp.y - 72), -0.05)
	_jauge(236, 17, combat.mana / combat.mana_max, _mana, 11)
	Decoupe.gros(self, Vector2(8, 20), str(int(combat.mana)), 30, BLANC, NOIR, 10)
	# dash : trois coups de ciseaux
	for i in heros.charges_max:
		var plein := heros.dash_charges >= i + 1
		var p := Decoupe.biais(Vector2(266 + i * 19, -4), 11, 24, 9)
		Decoupe.piece(self, p, OR if plein else Color(NOIR, 0.55), NOIR if plein else Color(NOIR, 0.0), 3.0)
	# les deux classes et leur expérience
	_repere(Vector2(224, vp.y - 24), -0.05)
	var x := 0.0
	for i in 2:
		var s: Dictionary = Specialites.LISTE[combat.duo[i]]
		var part := float(combat.xp[i]) / Specialites.xp_requise(int(combat.niveaux_spe[i]))
		var l := Decoupe.etiquette(self, Vector2(x, 0), "%s %d" % [String(s.nom).to_upper(), int(combat.niveaux_spe[i])], 19, BLANC if i == 0 else Color(BLANC, 0.75), NOIR, 0.0, 13 + i, 0)
		draw_colored_polygon(Decoupe.biais(Vector2(x + 2, 3), maxf((l - 4) * part, 1.0), 4, 1), Color(s.couleur).lightened(0.15))
		x += l + 8
	# raccourcis rapides intuitifs (Synergie Alt + Emotes Y) posés au-dessus du bloc PV
	_repere(Vector2(236, vp.y - 166), -0.05)
	var syn_cd: float = monde.synergies.cd if monde.synergies else 0.0
	var syn_pret := syn_cd <= 0.0
	var syn_w := Decoupe.etiquette(self, Vector2(0, 0), ("%s  FUSION" % Touches.nom("synergie") if syn_pret else "%s  %d S" % [Touches.nom("synergie"), ceili(syn_cd)]), 17, NOIR if syn_pret else Color(BLANC, 0.72), OR if syn_pret else Color(NOIR, 0.88), 0.0, 18, 0)
	Decoupe.etiquette(self, Vector2(syn_w + 8.0, 0), "%s  EMOTES" % Touches.nom("emotes"), 17, BLANC, Color(NOIR, 0.88), 0.0, 19, 0)
	# réacteur du scientifique
	if heros.classe == "scientifique":
		_repere(Vector2(236, vp.y - 202), -0.05)
		_jauge(150, 10, heros.carburant / (Heros.CARBURANT * heros.mult_saut), Color(0.45, 0.95, 1.0), 17)
	_droit()
	# surcharge : elle monte avec les grands sorts ; pleine, elle bloque tout
	if combat.surcharge > 1.0 or combat.bloque > 0.0:
		var u := combat.bloque / 3.0 if combat.bloque > 0.0 else combat.surcharge / 100.0
		var c := Color(1.0, 0.75, 0.25).lerp(Color(1.0, 0.2, 0.12), 1.0 if combat.bloque > 0.0 else u)
		draw_set_transform(Vector2(vp.x * 0.5 - 110, vp.y - 74) + (Vector2(Decoupe.hasard(_pas), 0) * 5.0 if combat.bloque > 0.0 else Vector2.ZERO), 0.03)
		_jauge(220, 12, u, c, 19)
		Decoupe.etiquette(self, Vector2(0, -8), "SURCHAUFFE !" if combat.bloque > 0.0 else "SURCHARGE", 21, NOIR, c, 0.0, 21, _pas)
		_droit()
	if Qualite.o.afficher_ips:
		_texte(Vector2(vp.x - 344, 36), "%d img/s" % Engine.get_frames_per_second(), 18, ThemeOnirique.DOUX, HORIZONTAL_ALIGNMENT_RIGHT, 310)


# ---------------------------------------------------------------- sorts

## Six cartes découpées en bas à droite. La carte choisie saute, prend la couleur du sort et éclate.
func _sorts(vp: Vector2) -> void:
	var base := Vector2(vp.x - 74, vp.y - 118)
	var rec := combat.recette()
	var x := 0.0
	var ordre := []
	for i in range(5, -1, -1):          # de droite à gauche ; la carte choisie prend plus de place
		var g := _gonfle[i]
		x -= 38.0 * g
		ordre.append([i, base + Vector2(x, x * -0.035 - 16.0 * g)])
		x -= 84.0 + 38.0 * g
	ordre.sort_custom(func(a, b): return _gonfle[a[0]] < _gonfle[b[0]])
	for e in ordre:
		_carte_sort(e[0], e[1])
	# le nom, sur une grande bande de papier
	if not combat.avec_magie():
		_nom_arme(vp)
	elif not (combat.grilles[combat.choix] as Dictionary).is_empty():
		var rang := int(rec.niveau)
		var cr := Maitrise.couleur_rang(rang)
		var saut := pow(maxf(_choix_t - 2.2, 0.0) / 0.3, 2.0)
		draw_set_transform(Vector2(vp.x - 30 + saut * 60.0, vp.y - 214), 0.035)
		Decoupe.etiquette(self, Vector2.ZERO, String(rec.nom).to_upper(), 42, NOIR, BLANC, 1.0, 23 + combat.choix, _pas, Color(rec.couleur).darkened(0.05))
		var a := 0.0
		for t in [["%d MANA" % int(combat.cout_sort(rec)), BLANC, _mana.darkened(0.25)], ["ATTENTE %.1f S" % combat.duree_repos(rec), BLANC, NOIR], ["MAÎTRISE %d" % combat.maitrise.niveau(String(rec.nom)), BLANC, NOIR], ["RANG %d  %s" % [rang, Maitrise.nom_rang(rang).to_upper()], NOIR if cr.get_luminance() > 0.35 else BLANC, cr]]:
			a -= Decoupe.etiquette(self, Vector2(a - 6, 22), t[0], 19, t[1], t[2], 1.0, 29 + int(a), 0) + 4.0
		var las := combat.lassitude(String(rec.nom))
		if las > 0.02:                      # le même sort en boucle s'use
			Decoupe.etiquette(self, Vector2(a - 6, 22), "USÉ −%d %%" % roundi(las * 100.0), 19, NOIR, Color(1.0, 0.55, 0.15), 1.0, 33, _pas)
		_droit()
	_talents(vp)
	_maitre(vp)
	# l'arme
	draw_set_transform(Vector2(vp.x - 30, vp.y - 20), -0.035)
	var f := combat.arme()
	var att := combat.attente(combat.cle_technique())
	var l := 0.0
	var l2 := 0.0
	if combat.avec_magie():
		l = Decoupe.etiquette(self, Vector2.ZERO, String(f.nom).to_upper(), 25, BLANC, NOIR, 1.0, 37, 0)
		l2 = Decoupe.etiquette(self, Vector2(-l - 4, 0), Touches.nom("arme"), 17, NOIR, OR, 1.0, 39, 0)
		l += l2 + 14
		l += Decoupe.etiquette(self, Vector2(-l, 0), Armes.nom_de(f.art).to_upper() if att <= 0.0 else "%.0f S" % ceilf(att), 25, NOIR if att <= 0.0 else Color(BLANC, 0.6), Color(f.couleur).lightened(0.25) if att <= 0.0 else NOIR, 1.0, 38, 0) + 4
		l2 = Decoupe.etiquette(self, Vector2(-l, 0), Touches.nom("technique"), 17, NOIR, OR if att <= 0.0 else Color(0.6, 0.58, 0.62), 1.0, 39, 0)
	var l3 := Decoupe.etiquette(self, Vector2(-l - l2 - 22, 0), "PARER", 25, NOIR if combat.parade else BLANC, OR if combat.parade else NOIR, 1.0, 41, 0)
	Decoupe.etiquette(self, Vector2(-l - l2 - l3 - 26, 0), Touches.nom("parade"), 17, NOIR, OR, 1.0, 43, 0)
	_droit()


## Sans magicien : le nom de l'arme en main, sa technique et son état
func _nom_arme(vp: Vector2) -> void:
	var f := combat.arme()
	var att := combat.attente(combat.cle_technique())
	var saut := pow(maxf(_choix_t - 2.2, 0.0) / 0.3, 2.0)
	draw_set_transform(Vector2(vp.x - 30 + saut * 60.0, vp.y - 214), 0.035)
	Decoupe.etiquette(self, Vector2.ZERO, String(f.nom).to_upper(), 42, NOIR, Color(1.0, 0.85, 0.4) if f.legende else BLANC, 1.0, 23 + combat.choix, _pas, Color(f.couleur).darkened(0.05))
	var a := 0.0
	var pret := att <= 0.0 and (combat.mana_illimitee or combat.mana >= combat.cout_technique(f))
	for t in [["%s  %s" % [Touches.nom("arme"), Armes.nom_de(f.art).to_upper()], NOIR if pret else BLANC, OR if pret else NOIR], ["%d MANA" % int(combat.cout_technique(f)), BLANC, _mana.darkened(0.25)], ["MAÎTRISE %d" % f.maitrise, BLANC, NOIR]]:
		a -= Decoupe.etiquette(self, Vector2(a - 6, 22), t[0], 19, t[1], t[2], 1.0, 29 + int(a), 0) + 4.0
	_droit()


## Les talents des deux classes : deux éclats de papier alignés sur un rail diagonal avec W (Coup de maître)
func _talents(vp: Vector2) -> void:
	var t := combat.talents
	# Rail graphique discret reliant W, T et G
	draw_colored_polygon(Decoupe.biais(Vector2(vp.x - 314, vp.y - 360), 278, 58, 12), Color(NOIR, 0.55))
	for i in 2:
		var id: String = combat.duo[i]
		var col: Color = Color(Specialites.LISTE[id].couleur).lightened(0.12)
		var j: Array = t.jauge(id)
		var pret := int(j[0]) > 0
		var f: float = t.eclat.get(id, 0.0)
		var actif: bool = {"combattant": t.force, "magicien": float(t.concentre), "hors_la_loi": t.triple, "scientifique": t._bobine, "medecin": t._dome, "artiste": t._double}.get(id, 0.0) > 0.0
		draw_set_transform(Vector2(vp.x - 166 + i * 94, vp.y - 332), 0.04 - 0.08 * i, Vector2.ONE * (1.0 + 0.25 * f * f))
		if f > 0.0 or actif:
			Decoupe.piece(self, Decoupe.eclat(Vector2.ZERO, 12, 52.0 + 10.0 * maxf(f, 0.3 if actif else 0.0), 38.0, 61 + i, _pas), BLANC, NOIR, 3.0)
		var pts := Decoupe.froisser(Decoupe.eclat(Vector2.ZERO, 8, 38.0, 34.0, 51 + i), 71 + i, 2.0, _pas if pret else 0)
		Decoupe.piece(self, pts, col if pret else Color(0.16, 0.15, 0.22), BLANC if pret else Color(BLANC, 0.5), 3.0, Color(NOIR, 0.8), Vector2(5, 6))
		if not pret:
			var u := 1.0 - clampf(float(j[1]) / t.recharge(id), 0.0, 1.0)
			draw_arc(Vector2.ZERO, 30.0, -PI * 0.5, -PI * 0.5 + TAU * u, 40, col, 5.0, true)
		Talents.icone(self, id, Vector2(0, -1), 19.0, NOIR if pret else Color(BLANC, 0.35))
		if not pret:
			Decoupe.gros(self, Vector2(-30, 12), str(ceili(float(j[1]))), 32, BLANC, NOIR, 10, HORIZONTAL_ALIGNMENT_CENTER, 60)
		if t.charges_max(id) > 1:
			for k in 2:
				draw_circle(Vector2(-7 + k * 14, 31), 5.5, NOIR)
				draw_circle(Vector2(-7 + k * 14, 31), 3.6, OR if int(j[0]) > k else Color(BLANC, 0.25))
		Decoupe.etiquette(self, Vector2(0, 56), Touches.nom("talent%d" % (i + 1)), 17, NOIR, OR if pret else Color(0.6, 0.58, 0.62), 0.5, 81 + i, 0)
	_droit()


## La fougue : un soleil qui se remplit à gauche des talents, et bat quand le coup de maître est prêt. Puis son nom, en grand.
func _maitre(vp: Vector2) -> void:
	var x := combat.maitres
	var id := Maitres.de(combat.duo[0])
	var col: Color = Color(Specialites.LISTE[id].couleur).lightened(0.15)
	if x.titre_t > 0.0 and x.actif != "":
		var u := 1.5 - x.titre_t
		var dx := -700.0 * pow(1.0 - minf(u / 0.14, 1.0), 2.0) - 900.0 * smoothstep(1.25, 1.5, u)
		draw_set_transform(Vector2(60 + dx, vp.y * 0.42), -0.07)
		Decoupe.etiquette(self, Vector2.ZERO, String(Maitres.LISTE[x.actif][0]).to_upper(), 74, NOIR, BLANC, 0.0, 671, _pas, col)
		Decoupe.etiquette(self, Vector2(6, 48), "COUP DE MAÎTRE", 24, BLANC, NOIR, 0.0, 672, 0)
		_droit()
	if x.actif != "":
		return
	var pret := x.pret()
	var bat := 0.5 + 0.5 * sin(_t * 7.0) if pret else 0.0
	draw_set_transform(Vector2(vp.x - 266, vp.y - 332), -0.05, Vector2.ONE * (1.0 + 0.09 * bat))
	if pret:
		Decoupe.piece(self, Decoupe.eclat(Vector2.ZERO, 14, 58.0 + 6.0 * bat, 40.0, 675, _pas), OR, NOIR, 3.0)
	draw_circle(Vector2.ZERO, 37.0, NOIR)
	draw_arc(Vector2.ZERO, 30.0, 0.0, TAU, 48, Color(BLANC, 0.14), 8.0, true)
	if x.fougue > 0.005:
		draw_arc(Vector2.ZERO, 30.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(x.fougue, 0.01, 1.0), 48, col, 8.0, true)
	Talents.icone(self, id, Vector2.ZERO, 16.0, BLANC if pret else Color(BLANC, 0.5))
	if pret:
		Decoupe.etiquette(self, Vector2(0, 58), Touches.nom("maitre"), 19, NOIR, OR, 0.5, 676, 0)
	else:
		Decoupe.etiquette(self, Vector2(0, 58), "%s %d%%" % [Touches.nom("maitre"), int(x.fougue * 100.0)], 15, BLANC, Color(NOIR, 0.85), 0.5, 676, 0)
	_droit()


## Carte d'une arme : l'emblème de sa technique sur la couleur de son cœur
func _carte_arme(i: int, c: Vector2) -> void:
	var e := combat.emplacement_arme(i)
	var f := combat.fiche_arme(e[0], e[1])
	var g := _gonfle[i]
	var libre := combat.manque_arme(f) == ""
	var col: Color = f.couleur if libre else Color(0.45, 0.43, 0.52)
	draw_set_transform(c, Decoupe.hasard(i * 13 + 4) * 0.09 * (1.0 - g) + 0.06 * g, Vector2.ONE * (1.0 + 0.42 * g))
	if g > 0.05:
		Decoupe.piece(self, Decoupe.eclat(Vector2.ZERO, 11, 78.0 * g, 50.0 * g, 3 + i, _pas), NOIR, Color(1.0, 0.8, 0.3) if f.legende else BLANC, 3.0)
	var pts := Decoupe.froisser(PackedVector2Array([Vector2(-35, -42), Vector2(39, -46), Vector2(35, 43), Vector2(-39, 40)]), i + 41, 4.0, _pas if g > 0.5 else 0)
	Decoupe.piece(self, pts, NOIR.lerp(col.darkened(0.45), g), Color(1.0, 0.8, 0.3) if f.legende else BLANC, 2.0 + 2.0 * g, Color(NOIR, 0.8 * (1.0 - g)), Vector2(5, 6))
	Armes.icone(self, f.art, Vector2(0, -8), 24.0 + 4.0 * g, 1.0 if libre else 0.4)
	Armes.icone(self, f.coeur, Vector2(24, -30), 11.0, 1.0 if libre else 0.4)
	var cle := combat.cle_technique(i)
	var u := combat.part_attente(cle)
	if u > 0.0:
		var h := maxf(86.0 * u, 6.0)             # en dessous, le polygone se croise
		draw_colored_polygon(PackedVector2Array([Vector2(-38, 42 - h), Vector2(37, 40 - h), Vector2(35, 43), Vector2(-39, 40)]), Color(NOIR, 0.78))
		Decoupe.gros(self, Vector2(-40, 14), ("%.1f" if combat.attente(cle) < 1.0 else "%.0f") % combat.attente(cle), 34, BLANC, NOIR, 10, HORIZONTAL_ALIGNMENT_CENTER, 80)
	if not libre:
		_cadenas(Vector2(20, -24))
	for k in int(f.rang):
		draw_colored_polygon(Decoupe.biais(Vector2(-f.rang * 3.2 + k * 6.4, 37), 4.0, 9, 2.5), Maitrise.couleur_rang(f.rang) if g < 0.5 else BLANC)
	Decoupe.etiquette(self, Vector2(-44, -28), str(i + 1), 22, NOIR if g < 0.5 else BLANC, BLANC if g < 0.5 else NOIR, 0.0, 47 + i, 0)
	Decoupe.etiquette(self, Vector2(0, 58), Specialites.nom(e[0]).to_upper().left(12), 12, BLANC, Color(Specialites.LISTE[e[0]].couleur).darkened(0.35), 0.5, 57 + i, 0)
	draw_set_transform(Vector2.ZERO)


func _carte_sort(i: int, c: Vector2) -> void:
	if not combat.avec_magie():
		_carte_arme(i, c)
		return
	var r: Dictionary = combat.recettes[i]
	var vide: bool = (combat.grilles[i] as Dictionary).is_empty()
	var g := _gonfle[i]
	var libre := not vide and combat.maitrise.debloque(r)
	var paye := combat.mana_illimitee or combat.mana >= combat.cout_sort(r)
	var col: Color = r.couleur if libre else Color(0.45, 0.43, 0.52)
	var angle := Decoupe.hasard(i * 13 + 4) * 0.09 * (1.0 - g) + 0.06 * g
	draw_set_transform(c, angle, Vector2.ONE * (1.0 + 0.42 * g))
	if g > 0.05:
		var ec := Decoupe.eclat(Vector2.ZERO, 11, 78.0 * g, 50.0 * g, 3 + i, _pas)
		Decoupe.piece(self, ec, NOIR, BLANC, 3.0)
	var pts := Decoupe.froisser(PackedVector2Array([Vector2(-35, -42), Vector2(39, -46), Vector2(35, 43), Vector2(-39, 40)]), i + 41, 4.0, _pas if g > 0.5 else 0)
	Decoupe.piece(self, pts, NOIR.lerp(col, g), BLANC, 2.0 + 2.0 * g, Color(NOIR, 0.8 * (1.0 - g)), Vector2(5, 6))
	if g > 0.5:
		Decoupe.trame(self, pts, col.darkened(0.35))
	if not vide:
		var teinte := Color.WHITE if libre and paye else Color(0.42, 0.42, 0.55, 0.8)
		Logos.sort(self, r, Vector2(0, -1), 37.0 + 9.0 * g, teinte)
		var u := combat.part_attente(String(r.nom))
		if u > 0.0:                          # le papier noir recouvre la carte, et se retire de haut en bas
			var h := 86.0 * u
			if h > 4.0:                        # plus fin, ses bords se croisent
				draw_colored_polygon(PackedVector2Array([Vector2(-38, 42 - h), Vector2(37, 40 - h), Vector2(35, 43), Vector2(-39, 40)]), Color(NOIR, 0.78))
			Decoupe.gros(self, Vector2(-40, 14), ("%.1f" if combat.attente(String(r.nom)) < 1.0 else "%.0f") % combat.attente(String(r.nom)), 34, BLANC, NOIR, 10, HORIZONTAL_ALIGNMENT_CENTER, 80)
		if not libre:
			_cadenas(Vector2(20, -24))
		elif not paye:
			Decoupe.etiquette(self, Vector2(2, 14), "MANA", 17, BLANC, MANA.darkened(0.2), 0.5, 43, 0)
		# rang : petits coups de ciseaux dans la couleur du rang
		var rang := int(r.niveau)
		for k in rang:
			draw_colored_polygon(Decoupe.biais(Vector2(-rang * 3.2 + k * 6.4, 37), 4.0, 9, 2.5), Maitrise.couleur_rang(rang) if g < 0.5 else BLANC)
	Decoupe.etiquette(self, Vector2(-44, -28), str(i + 1), 22, NOIR if g < 0.5 else BLANC, BLANC if g < 0.5 else NOIR, 0.0, 47 + i, 0)
	draw_set_transform(Vector2.ZERO)


func _cadenas(p: Vector2) -> void:
	draw_circle(p, 13, BLANC)
	draw_circle(p, 11, NOIR)
	draw_arc(p + Vector2(0, -2), 4.0, PI, TAU, 10, OR, 2.5)
	draw_rect(Rect2(p + Vector2(-5.5, -2), Vector2(11, 7.5)), OR)


# ---------------------------------------------------------------- viseur

func _viseur(c: Vector2) -> void:
	var col := Color(1, 1, 1, 0.92)
	draw_circle(c, 3.6, Color(0, 0, 0, 0.4))
	draw_circle(c, 2.2, col)
	var rec := combat.recette()
	for i in 4:
		var d := Vector2.from_angle(PI * 0.25 + i * PI * 0.5)
		if _touche > 0.0:                # touché : quatre éclats effilés qui s'écartent
			var e := 9.0 + (0.18 - _touche) * 50.0
			var n := d.orthogonal() * 3.6
			var pts := PackedVector2Array([c + d * e - n, c + d * (e + 17.0), c + d * e + n])
			Decoupe.piece(self, pts, BLANC, NOIR, 2.5)
	if combat.incante > 0.0:
		var t := 1.0 - combat.incante / maxf(combat.incante_total, 0.01)
		draw_arc(c, 24.0, -PI / 2, -PI / 2 + TAU * t, 48, Color(rec.couleur).lightened(0.3), 4.0, true)
	elif combat.charge >= 0.0:
		var ch := combat.charge
		var cc := Maitrise.couleur_charge(rec.couleur, ch).lightened(0.2)
		var tours := mini(int(ch), 8)
		for k in tours:
			draw_arc(c, 24.0 + k * 5.0, 0, TAU, 48, Color(cc, 0.55), 2.5, true)
		draw_arc(c, 24.0 + tours * 5.0, -PI / 2, -PI / 2 + TAU * fmod(ch, 1.0), 48, cc, 4.0, true)
		_texte(c + Vector2(-100, 62 + tours * 5.0), "×%.1f" % float(Maitrise.mult_charge(ch).puissance), 24, cc, HORIZONTAL_ALIGNMENT_CENTER, 200, true)


# ---------------------------------------------------------------- monstres

func _monstres(vp: Vector2) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for n in get_tree().get_nodes_in_group("monstres"):
		var m := n as Monstre
		if m.mort or m.is_queued_for_deletion():
			continue
		if m is Boss:
			if (m as Boss).etat == "combat":
				_barre_boss(vp, m as Boss)
			continue
		if m.espece == "gardien":
			if heros.global_position.distance_to(m.global_position) > 60.0:
				continue
			var w := 640.0
			draw_set_transform(Vector2(vp.x * 0.5 - w * 0.5, 134), -0.012)
			_jauge(w, 22, m.pv / m.pv_max, VIE, 53)
			Decoupe.etiquette(self, Vector2(-6, 0), "GARDIEN DU SANCTUAIRE", 34, NOIR, BLANC, 0.0, 55, _pas, VIE)
			_droit()
			_biome_t = 0.0             # la barre prend la place du nom du biome
			continue
		var d := cam.global_position.distance_to(m.global_position)
		var tete := m.global_position + Vector3.UP * (1.1 if m.petit else 1.9)
		if d > (48.0 if m.elite else 32.0) or not (m.alerte or m.pv < m.pv_max or m.elite) or cam.is_position_behind(tete):
			continue
		var p := cam.unproject_position(tete) / _ech
		if not Rect2(Vector2.ZERO, vp).grow(120.0).has_point(p):
			continue                    # hors écran : près du plan de la caméra, la projection part à l'infini
		var a := clampf(((48.0 if m.elite else 32.0) - d) / 8.0, 0.0, 1.0)
		if m._cri > 0.0 and m.espece != "epouvantail":
			Decoupe.gros(self, p + Vector2(-9, -34), "!", 58, Color(1.0, 0.85, 0.1), NOIR, 16)      # il t'a vu
		draw_colored_polygon(Decoupe.biais(p + Vector2(-40, -3), 80, 15, 5), Color(BLANC, a))
		draw_colored_polygon(Decoupe.biais(p + Vector2(-37, -1), 75, 11, 4), Color(NOIR, a))
		draw_colored_polygon(Decoupe.biais(p + Vector2(-36, 0), 73.0 * clampf(m.pv / m.pv_max, 0.02, 1.0), 9, 3), Color(VIE, a))
		if m.elite and m.elite.blindage > 0.0:
			draw_colored_polygon(Decoupe.biais(p + Vector2(-36, 0), 73.0 * clampf(m.elite.blindage / m.elite.blindage_max, 0.02, 1.0), 9, 3), Color(0.8, 0.86, 0.95, a))
		if d < (30.0 if m.elite else 18.0):
			Decoupe.etiquette(self, p + Vector2(0, -7), "%s  %d" % [Elite.nom(m).to_upper(), m.niveau], 21 if m.elite else 17, NOIR if m.elite else BLANC, m.elite.couleur if m.elite else NOIR, 0.5, int(m.get_instance_id() % 97), 0, Color.TRANSPARENT, a)


# ---------------------------------------------------------------- boussole, épreuve, carte

## Grande barre d'un boss : son nom, son titre, un repère à mi-vie (il s'enrage)
func _barre_boss(vp: Vector2, b: Boss) -> void:
	var w := 860.0
	var c: Color = b.fiche.couleur
	var bar := b.barres()
	var part: float = bar[0]
	_retard_boss = maxf(part, _retard_boss - get_process_delta_time() * 0.35) if _retard_boss >= part else part
	draw_set_transform(Vector2(vp.x * 0.5 - w * 0.5, 138) + (Vector2(randf_range(-3, 3), randf_range(-3, 3)) if b._coup > 0.0 else Vector2.ZERO), -0.01)
	_jauge(w, 24, part, c, 53, _retard_boss)
	if int(bar[1]) == 1:
		draw_colored_polygon(Decoupe.biais(Vector2(w * 0.5 - 2, -5), 5, 34, 6), NOIR)
	else:                                    # plusieurs barres : une pastille par barre, pleine tant qu'elle reste à vider
		for i in int(bar[1]):
			var o := Vector2(24 + i * 34, 62)
			draw_circle(o, 13.0, NOIR)
			draw_circle(o, 9.0, c if i < int(bar[2]) else Color(1, 1, 1, 0.15))
	var l := Decoupe.etiquette(self, Vector2(-8, -2), String(b.fiche.nom).to_upper(), 46, NOIR, BLANC, 0.0, 55, _pas, c)
	Decoupe.etiquette(self, Vector2(l + 4, -6), String(b.fiche.titre).to_upper(), 23, BLANC, NOIR, 0.0, 57, 0)
	Decoupe.etiquette(self, Vector2(w + 6, -6), "NIV %d" % b.niveau, 24, NOIR, c, 1.0, 59, 0)
	if b is BossLune and (b as BossLune).berce > 0.0:
		Decoupe.etiquette(self, Vector2(w * 0.5, 62), "IL S'ASSOUPIT : FRAPPE !", 26, NOIR, OR, 0.5, 58, _pas)
	if b is BossDuel:
		_coup_annonce(vp, b)
		draw_set_transform(Vector2(vp.x * 0.5 - w * 0.5, 138), -0.01)
	if b is BossDuel:                        # sa garde : une pastille s'éteint à chaque parade nette
		for i in (b as BossDuel).garde_max:
			var o := Vector2(w - 14 - i * 26, 60)
			var plein := i >= (b as BossDuel).garde
			draw_colored_polygon(PackedVector2Array([o + Vector2(0, -11), o + Vector2(11, 0), o + Vector2(0, 11), o + Vector2(-11, 0)]), NOIR)
			draw_colored_polygon(PackedVector2Array([o + Vector2(0, -7), o + Vector2(7, 0), o + Vector2(0, 7), o + Vector2(-7, 0)]), OR if plein else Color(1, 1, 1, 0.15))
	if b.action == "repos":
		Decoupe.etiquette(self, Vector2(w * 0.5, 62), "ÉPUISÉ : FRAPPE !", 26, NOIR, OR, 0.5, 58, _pas)
	_droit()
	_biome_t = 0.0


## Tête de mort découpée
## Une pioche : une mine
func _pioche(p: Vector2, r: float, c: Color) -> void:
	draw_circle(p, r * 1.25, NOIR)
	draw_line(p + Vector2(-0.6, 0.75) * r, p + Vector2(0.35, -0.45) * r, BLANC, r * 0.24)
	draw_arc(p + Vector2(-0.35, 0.35) * r, r * 1.02, -1.45, -0.12, 10, c, r * 0.32)


func _crane(p: Vector2, r: float, col: Color, fond := NOIR) -> void:
	for k in 2:
		var g := 1.3 if k == 0 else 1.0
		var c := fond if k == 0 else col
		draw_circle(p + Vector2(0, -r * 0.15), r * g, c)
		draw_rect(Rect2(p + Vector2(-r * 0.55 * g, r * 0.4), Vector2(r * 1.1 * g, r * 0.75 * g)), c)
	draw_circle(p + Vector2(-r * 0.4, -r * 0.05), r * 0.28, fond)
	draw_circle(p + Vector2(r * 0.4, -r * 0.05), r * 0.28, fond)
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, r * 0.25), p + Vector2(r * 0.16, r * 0.55), p + Vector2(-r * 0.16, r * 0.55)]), fond)
	for k in 2:
		draw_line(p + Vector2(r * (-0.2 + 0.4 * k), r * 0.75), p + Vector2(r * (-0.2 + 0.4 * k), r * 1.12), fond, maxf(r * 0.12, 1.0))


func _boussole(vp: Vector2) -> void:
	var c := Vector2(vp.x * 0.5, 36)
	var demi := 210.0
	Decoupe.piece(self, Decoupe.froisser(PackedVector2Array([c + Vector2(-demi - 34, -16), c + Vector2(demi + 22, -21), c + Vector2(demi + 36, 13), c + Vector2(-demi - 18, 17)]), 61, 3.0, 0), Color(NOIR, 0.86))
	draw_colored_polygon(PackedVector2Array([c + Vector2(-9, 24), c + Vector2(0, 12), c + Vector2(9, 24)]), OR)
	var marque := func(ang: float, t: String, taille: int, col: Color, bas := 2.0) -> void:
		var e := angle_difference(0.0, ang + heros.yaw_cam)
		if absf(e) < 1.15:
			var a := clampf((1.15 - absf(e)) * 3.0, 0.0, 1.0)
			_texte(c + Vector2(e / 1.15 * demi - 60, bas), t, taille, Color(col, col.a * a), HORIZONTAL_ALIGNMENT_CENTER, 120, true)
	for d in [[0.0, "N"], [PI * 0.5, "E"], [PI, "S"], [-PI * 0.5, "O"]]:
		marque.call(d[0], d[1], 27 if d[1] == "N" else 23, OR if d[1] == "N" else BLANC, 8.0)
	var h := heros.global_position
	if Vector2(h.x, h.z).length() > GenMonde.R_VILLE + 30.0:
		var e := angle_difference(0.0, atan2(-h.x, h.z) + heros.yaw_cam)
		if absf(e) < 1.15:
			Decoupe.etiquette(self, c + Vector2(e / 1.15 * demi, 48), "VILLE", 18, BLANC, NOIR, 0.5, 79, 0)
	else:
		# en ville : l'ascenseur du monde à l'envers
		var g: Vector3 = monde.envers.gare.global_position
		if g.distance_to(h) > 14.0:
			var ea := angle_difference(0.0, atan2(g.x - h.x, h.z - g.z) + heros.yaw_cam)
			if absf(ea) < 1.15:
				Decoupe.etiquette(self, c + Vector2(ea / 1.15 * demi, 48), "ASCENSEUR", 18, NOIR, BLEU_SK, 0.5, 80, 0)
	# notre camp
	var cl: Vector3 = Reseau.clans.lieu()
	if cl != Vector3.INF and cl.distance_to(h) > 40.0:
		var ec := angle_difference(0.0, atan2(cl.x - h.x, h.z - cl.z) + heros.yaw_cam)
		if absf(ec) < 1.15:
			Blason.fanion(self, Reseau.clans.mien, c + Vector2(ec / 1.15 * demi, 14), 30.0)
	# les autres joueurs
	for ami in Reseau.compagnons.values():
		if ami.visible:
			var am: Vector3 = ami.global_position
			var aa := angle_difference(0.0, atan2(am.x - h.x, h.z - am.z) + heros.yaw_cam)
			if absf(aa) < 1.15:
				draw_circle(c + Vector2(aa / 1.15 * demi, -3), 9, NOIR)
				draw_circle(c + Vector2(aa / 1.15 * demi, -3), 6, ami.couleur)
	# un repaire de boss tout proche
	for id in monde.repaires.lieux:
		var r: Vector3 = monde.repaires.lieux[id]
		var db := r.distance_to(h)
		if db < 260.0 and monde.repaires.present(id):
			var eb := angle_difference(0.0, atan2(r.x - h.x, h.z - r.z) + heros.yaw_cam)
			if absf(eb) < 1.15:
				_crane(c + Vector2(eb / 1.15 * demi, -3), 9.0, Boss.FICHES[id].couleur)
	_boussole_trame(c, demi, h)
	# où mène la quête suivie : une flèche au bord si c'est derrière soi
	var v: Vector3 = monde.quetes.cible()
	if v != Vector3.INF:
		var col: Color = OR if monde.quetes.suivi < 0 else Quetes.COULEURS[monde.quetes.suivi]
		var ang := angle_difference(0.0, atan2(v.x - h.x, h.z - v.z) + heros.yaw_cam)
		var x := clampf(ang / 1.15, -1.0, 1.0) * demi
		var bord := absf(ang) > 1.15
		var p := c + Vector2(x, -3)
		if bord:
			var s := signf(ang)
			p.x += s * 44.0
			draw_colored_polygon(PackedVector2Array([p + Vector2(s * 15, 0), p + Vector2(-s * 7, -13), p + Vector2(-s * 7, 13)]), col)
		else:
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -15), p + Vector2(12, 0), p + Vector2(0, 15), p + Vector2(-12, 0)]), NOIR)
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -11), p + Vector2(8, 0), p + Vector2(0, 11), p + Vector2(-8, 0)]), col)
			var ville := absf(angle_difference(ang, angle_difference(0.0, atan2(-h.x, h.z) + heros.yaw_cam))) < 0.35 and Vector2(h.x, h.z).length() > GenMonde.R_VILLE + 30.0
			Decoupe.etiquette(self, c + Vector2(x, 74 if ville else 48), "%d M" % roundi(h.distance_to(v)), 18, NOIR, col, 0.5, 78, 0)

	var tn: Vector3 = monde.tournee.cible()
	if tn != Vector3.INF:
		var at := angle_difference(0.0, atan2(tn.x - h.x, h.z - tn.z) + heros.yaw_cam)
		var pt := c + Vector2(clampf(at / 1.15, -1.0, 1.0) * demi, -3)
		if absf(at) > 1.15:
			var st := signf(at)
			pt.x += st * 66.0
			draw_colored_polygon(PackedVector2Array([pt + Vector2(st * 15, 0), pt + Vector2(-st * 7, -13), pt + Vector2(-st * 7, 13)]), Tournee.BLEU)
		else:
			draw_circle(pt, 12, NOIR)
			draw_circle(pt, 9, Tournee.BLEU)
			draw_circle(pt + Vector2(4, -2), 6.5, NOIR)
			Decoupe.etiquette(self, c + Vector2(at / 1.15 * demi, 74 if v == Vector3.INF else 100), "%d M" % roundi(h.distance_to(tn)), 18, NOIR, Tournee.BLEU, 0.5, 107, 0)


## Nouveau lieu : une grande bande traverse l'écran
func _lieu(vp: Vector2) -> void:
	if _biome_t > 0.0 and _biome >= 0:
		var e := 1.0 - minf((3.5 - _biome_t) / 0.28, 1.0)
		var z := pow(maxf(1.0 - _biome_t / 0.3, 0.0), 2.0)
		draw_set_transform(Vector2(vp.x * 0.5 - e * e * 900.0 + z * 1200.0, 190), -0.045)
		Decoupe.etiquette(self, Vector2.ZERO, String(GenMonde.NOMS[_biome]).to_upper(), 62, NOIR, BLANC, 0.5, 67 + _biome, _pas, COULEURS_BIOME[_biome % COULEURS_BIOME.size()])
		_droit()


func annoncer(t: String, c: Color, sous := "") -> void:
	_annonce = t
	_annonce_2 = sous
	_annonce_c = c
	_annonce_t = 4.0


## La quête suivie, en haut à gauche : titre, étape, compte ; et ce qu'on peut faire ici
func _quete(vp: Vector2) -> void:
	var q: Quetes = monde.quetes
	if _annonce_t > 0.0:
		_biome_t = 0.0
		var e := 1.0 - minf((4.0 - _annonce_t) / 0.28, 1.0)
		var z := pow(maxf(1.0 - _annonce_t / 0.3, 0.0), 2.0)
		draw_set_transform(Vector2(vp.x * 0.5 - e * e * 1200.0 + z * 1400.0, 300), -0.05)
		Decoupe.etiquette(self, Vector2.ZERO, _annonce, 84, NOIR, BLANC, 0.5, 91, _pas, _annonce_c)
		if _annonce_2 != "":
			Decoupe.etiquette(self, Vector2(30, 52), _annonce_2, 34, BLANC, NOIR, 0.5, 92, _pas)
		_droit()
	if q.pres_du_tableau() and not Arene.dedans:
		draw_set_transform(Vector2(vp.x * 0.5, vp.y * 0.64), -0.02)
		Decoupe.etiquette(self, Vector2.ZERO, "%s : LIRE LES AVIS" % Touches.nom("agir"), 32, NOIR, BLANC, 0.5, 93, _pas, OR)
		_droit()
	if invite != "":
		draw_set_transform(Vector2(vp.x * 0.5, vp.y * 0.64), -0.02)
		Decoupe.etiquette(self, Vector2.ZERO, invite, 36, NOIR, BLANC, 0.5, 94, _pas, BLEU_SK)
		_droit()


## La quête suivie : titre, étape, compte
func _titre_quete() -> void:
	var q: Quetes = monde.quetes
	var i := q.suivi
	if monde.en_bas or i < 0 or not q.acceptee(i):
		return
	var c: Color = Quetes.COULEURS[i]
	var d: Dictionary = Quetes.LISTE[i]
	draw_set_transform(Vector2(30, 62 + _sous_trame()), -0.03)
	Decoupe.etiquette(self, Vector2.ZERO, String(d.titre).to_upper(), 31, NOIR, BLANC, 0.0, 95 + i, _pas, c)
	var t := "Le sceau est brisé : trouve le sanctuaire"
	var n := 0
	if not q.finie(i):
		var et: Array = d.etapes[q.etape(i)]
		t = et[3]
		n = int(et[2])
	var l := Decoupe.etiquette(self, Vector2(6, 36), t, 21, BLANC, Color(NOIR, 0.9), 0.0, 97 + i, 0)
	if n > 1:
		Decoupe.etiquette(self, Vector2(6 + l + 4, 36), "%d/%d" % [q.compte(i), n], 21, NOIR, c, 0.0, 99 + i, 0)
	_droit()


## Le nœud du fil d'or : le signe de l'histoire principale, partout le même
func _noeud(p: Vector2, r: float, c: Color) -> void:
	draw_arc(p + Vector2(-r * 0.42, 0), r * 0.52, 0, TAU, 20, c, r * 0.3, true)
	draw_arc(p + Vector2(r * 0.42, 0), r * 0.52, 0, TAU, 20, c, r * 0.3, true)


func _sous_trame() -> float:
	return 0.0 if monde.trame.ligne().is_empty() or Arene.dedans else 86.0


## L'histoire : chapitre en cours, consigne, niveau conseillé ; et le but à l'écran
func _chapitre() -> void:
	if monde.premiers_pas:
		_lecon(monde.premiers_pas.ligne())
		return
	var t: Trame = monde.trame
	var l := t.ligne()
	if l.is_empty() or Arene.dedans or (monde.en_bas and (monde.envers.chez_lune or monde.envers.occupe)):
		return
	draw_set_transform(Vector2(30, 62), -0.03)
	draw_colored_polygon(Decoupe.froisser(Decoupe.biais(Vector2(0, -27), 44, 36, 7), 330, 2.0), NOIR)
	_noeud(Vector2(24, -9), 12.0, Trame.OR)
	Decoupe.etiquette(self, Vector2(56, 0), String(l[0]).to_upper(), 31, NOIR, Trame.OR, 0.0, 331, _pas, BLANC)
	var w := Decoupe.etiquette(self, Vector2(6, 36), l[1], 21, BLANC, Color(NOIR, 0.9), 0.0, 332, 0)
	var n := t.niveau_requis()
	if n > 0:
		Decoupe.etiquette(self, Vector2(10 + w, 36), "NIV %d" % n, 21, NOIR, Trame.OR if t.manque() == "" else Color(1.0, 0.5, 0.4), 0.0, 333, 0)
	_droit()


## Le but du chapitre, posé dans le monde
func _trame(vp: Vector2) -> void:
	var t: Trame = monde.trame
	if monde.premiers_pas or t.ligne().is_empty() or Arene.dedans or (monde.en_bas and (monde.envers.chez_lune or monde.envers.occupe)):
		return
	var v := t.cible()
	var cam := get_viewport().get_camera_3d()
	if v == Vector3.INF or cam == null or heros.face_boss:
		return
	var d := v.distance_to(heros.global_position)
	var haut := v + Vector3.UP * 3.4
	if d < 9.0 or cam.is_position_behind(haut):
		return                                 # derrière soi : c'est la boussole qui le dit
	var p := (cam.unproject_position(haut) / _ech).clamp(Vector2(70, 130), vp - Vector2(70, 220))
	_losange(p, 20, NOIR)
	_losange(p, 15.5, Trame.OR)
	_noeud(p, 8.0, NOIR)
	Decoupe.etiquette(self, p + Vector2(0, 44), "%d M" % roundi(d), 19, NOIR, Trame.OR, 0.5, 334, 0)


## La consigne des premières minutes (PremiersPas), à la place du chapitre
func _lecon(l: Array) -> void:
	draw_set_transform(Vector2(30, 62), -0.03)
	Decoupe.etiquette(self, Vector2.ZERO, String(l[0]).to_upper(), 34, NOIR, Trame.OR, 0.0, 335, _pas, BLANC)
	var w := Decoupe.etiquette(self, Vector2(6, 40), l[1], 24, BLANC, Color(NOIR, 0.9), 0.0, 336, 0)
	if float(l[2]) >= 0.0:
		_barre(Vector2(8, 58), w - 10.0, 7.0, clampf(l[2], 0.0, 1.0), Trame.OR)
	_droit()


func _boussole_trame(c: Vector2, demi: float, h: Vector3) -> void:
	var v: Vector3 = monde.trame.cible()
	if v == Vector3.INF:
		return
	var a := angle_difference(0.0, atan2(v.x - h.x, h.z - v.z) + heros.yaw_cam)
	var p := c + Vector2(clampf(a / 1.15, -1.0, 1.0) * demi, -3)
	if absf(a) > 1.15:
		var s := signf(a)
		p.x += s * 22.0
		draw_colored_polygon(PackedVector2Array([p + Vector2(s * 19, 0), p + Vector2(-s * 10, -17), p + Vector2(-s * 10, 17)]), NOIR)
		draw_colored_polygon(PackedVector2Array([p + Vector2(s * 14, 0), p + Vector2(-s * 7, -12), p + Vector2(-s * 7, 12)]), Trame.OR)
	else:
		_losange(p, 17, NOIR)
		_losange(p, 13, Trame.OR)
		_noeud(p, 6.5, NOIR)


## La balise posée par le joueur : à l'écran, avec sa distance
func _point(vp: Vector2) -> void:
	var v: Vector3 = monde.trame.fil.point()
	var cam := get_viewport().get_camera_3d()
	if v == Vector3.INF or cam == null or heros.face_boss or Arene.dedans:
		return
	var haut := v + Vector3.UP * 3.0
	var p: Vector2
	if cam.is_position_behind(haut):
		p = Vector2(vp.x - 70.0 if cam.global_basis.x.dot(haut - cam.global_position) >= 0.0 else 70.0, vp.y * 0.5)
	else:
		p = (cam.unproject_position(haut) / _ech).clamp(Vector2(70, 130), vp - Vector2(70, 220))
	_goutte(p, 1.0)
	Decoupe.etiquette(self, p + Vector2(0, 40), "%d M" % roundi(v.distance_to(heros.global_position)), 19, NOIR, Balises.POINT, 0.5, 335, 0)


## Le repère du joueur : une goutte, la pointe là où il est
func _goutte(p: Vector2, k: float) -> void:
	for x in [[17.0, NOIR], [12.0, Balises.POINT]]:
		var r: float = float(x[0]) * k
		draw_circle(p + Vector2(0, -r * 1.1), r * 0.8, x[1])
		draw_colored_polygon(PackedVector2Array([p + Vector2(-r * 0.7, -r * 0.75), p + Vector2(r * 0.7, -r * 0.75), p + Vector2(0, r * 0.55)]), x[1])
	draw_circle(p + Vector2(0, -13.0 * k), 4.5 * k, NOIR)


## Clic (ou A) sur la carte ouverte : la balise se pose là, ou s'enlève
func poser_point() -> void:
	if not _cadre_carte.has_point(curseur):
		return
	var u := (curseur - _cadre_carte.position) / _cadre_carte.size
	var p := _monde_carte.position + u * _monde_carte.size
	if monde.en_bas:
		var g: Vector3 = monde.envers.to_global(Vector3(p.x, 0, p.y))
		p = Vector2(g.x, g.z)
	monde.trame.fil.poser(p, 16.0 * _monde_carte.size.x / _cadre_carte.size.x)


func _curseur_carte(vp: Vector2) -> void:
	var st := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)) + Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if st.length() > 0.2:
		curseur += st.limit_length(1.0) * 620.0 * get_process_delta_time()
	curseur = curseur.clamp(Vector2.ZERO, vp)
	var v: Vector3 = monde.trame.fil.point()
	if v != Vector3.INF:
		var l: Vector3 = monde.envers.to_local(v) if monde.en_bas else v
		_goutte(_cadre_carte.position + (Vector2(l.x, l.z) - _monde_carte.position) / _monde_carte.size * _cadre_carte.size, 1.0 + 0.08 * sin(_t * 4.0))
	for x in [[7.0, NOIR], [3.0, BLANC]]:
		for d in [Vector2.RIGHT, Vector2.UP]:
			draw_line(curseur - d * 15.0, curseur - d * 5.0, x[1], x[0])
			draw_line(curseur + d * 5.0, curseur + d * 15.0, x[1], x[0])
	Decoupe.etiquette(self, Vector2(vp.x * 0.5, _cadre_carte.end.y + 62), "%s : POSER UNE BALISE" % ("A" if Touches.manette else "CLIC"), 21, NOIR, Balises.POINT, 0.5, 84, 0)


## En haut aussi, une petite carte autour du héros, avec la touche de la grande
func _radar_haut(vp: Vector2) -> void:
	if Arene.dedans or heros.face_boss or monde.carte.texture == null:
		return
	var c := 176.0
	var r := Rect2(vp.x - 40.0 - c, 62.0, c, c)
	var g := r.grow(7)
	Decoupe.piece(self, Decoupe.froisser(PackedVector2Array([g.position, Vector2(g.end.x, g.position.y), g.end, Vector2(g.position.x, g.end.y)]), 74, 4.0, 0), NOIR, BLANC, 3.0, OR, Vector2(4, 4))
	var h := heros.global_position
	var vue := 300.0
	var o := Vector2(h.x, h.z)
	var n := float(monde.carte.texture.get_width())
	draw_texture_rect_region(monde.carte.texture, r, Rect2((o / GenMonde.TAILLE + Vector2(0.5, 0.5) - Vector2.ONE * vue * 0.5 / GenMonde.TAILLE) * n, Vector2.ONE * vue / GenMonde.TAILLE * n))
	var sur := func(p: Vector3) -> Vector2:
		return r.get_center() + ((Vector2(p.x, p.z) - o) / vue * c).clamp(Vector2.ONE * -(c * 0.5 - 9.0), Vector2.ONE * (c * 0.5 - 9.0))
	for id in monde.repaires.lieux:
		if (monde.repaires.lieux[id] as Vector3).distance_to(h) < 260.0:
			_crane(sur.call(monde.repaires.lieux[id]), 7.0, Boss.FICHES[id].couleur if monde.repaires.present(id) else Color(0.6, 0.6, 0.62))
	for id in monde.mines.lieux:
		if (monde.mines.lieux[id][0] as Vector3).distance_to(h) < 210.0:
			_pioche(sur.call(monde.mines.lieux[id][0]), 8.0, Mines.fiche_de(id).couleur)
	for nom in monde.mines.plantees:
		if not monde.mines.prise(nom) and not monde.mines._en_bas(nom) and (monde.mines.plantees[nom][0] as Vector3).distance_to(h) < 90.0:
			Decoupe.etiquette(self, sur.call(monde.mines.plantees[nom][0]) + Vector2(0, 8), "?", 20, NOIR, OR, 0.5, 91, 0)
	_camps(sur, 17.0, 240.0, false)
	for x: Habitant in monde.habitants.gens.values():
		if not x.bas and monde.habitants.signe(x.id) != "" and x.global_position.distance_to(h) < vue * 0.6:
			draw_circle(sur.call(x.global_position), 6.0, NOIR)
			draw_circle(sur.call(x.global_position), 4.0, OR)
	for ami in Reseau.compagnons.values():
		if ami.visible:
			draw_circle(sur.call(ami.global_position), 7.0, NOIR)
			draw_circle(sur.call(ami.global_position), 5.0, ami.couleur)
	_reperes_buts(sur, false, 0.6)
	_fleche_moi(r.get_center(), 0.7)
	Decoupe.etiquette(self, Vector2(vp.x - 40, r.end.y + 34), "%s : CARTE" % Touches.nom("carte"), 19, NOIR, OR, 1.0, 151, 0)


## Les buts du moment sur une carte : histoire, mission, balise du joueur
func _reperes_buts(sur: Callable, bas: bool, k: float) -> void:
	var l: Dictionary = monde.trame.fil.montrees()
	for x in l:
		var p: Vector2 = sur.call(monde.envers.to_local(l[x]) if bas else l[x])
		if x == "point":
			_goutte(p, k * 0.9)
		else:
			_losange(p, 14.0 * k, NOIR)
			_losange(p, 10.0 * k, {"histoire": Trame.OR, "mission": Missions.OR, "service": Tournee.BLEU}[x])


func _but_trame(sur: Callable, bas: bool) -> void:
	var v: Vector3 = monde.trame.cible()
	if v == Vector3.INF:
		return
	var p: Vector2 = sur.call(monde.envers.to_local(v) if bas else v)
	var b := sin(_t * 4.0) * 2.0
	_losange(p, 18.0 + b, NOIR)
	_losange(p, 14.0 + b, Trame.OR)
	_noeud(p, 7.5, NOIR)


## Les habitants : leur nom de près, et de plus loin un signe s'ils ont quelque chose à dire
func _habitants(vp: Vector2) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or monde.habitants == null:
		return
	var o := heros.global_position
	for h: Habitant in monde.habitants.gens.values() + monde.habitants.passants:
		if not h.visible or h.bas != monde.en_bas:
			continue
		var d := h.global_position.distance_to(o)
		var t := h.tete()
		if d > 70.0 or cam.is_position_behind(t):
			continue
		var p := cam.unproject_position(t) / _ech
		if not Rect2(Vector2.ZERO, vp).grow(60.0).has_point(p):
			continue
		if h.fiche.nom == "":
			if h.bulle_t > 0.0:
				Decoupe.etiquette(self, p + Vector2(0, -10), h.bulle, 21, NOIR, BLANC, 0.5, 301, 0, Color(NOIR, 0.5))
			continue
		var c: Color = h.fiche.couleur
		if d < 13.0:
			Decoupe.etiquette(self, p + Vector2(0, -4), String(h.fiche.nom).to_upper(), 21, NOIR, c, 0.5, 302, 0, NOIR)
		var s: String = monde.habitants.signe(h.id)
		if s != "":
			var q := p + Vector2(0, (-46.0 if d < 13.0 else -14.0) + sin(_t * 3.0) * 3.0)
			var k := clampf(1.25 - d / 90.0, 0.55, 1.0)
			var fond: Color = {"!": OR, "?": Color(0.55, 1.0, 0.65), "R": Color(0.75, 0.65, 1.0), "F": Trame.OR}[s]
			_losange(q, 21.0 * k, NOIR)
			_losange(q, 16.5 * k, fond)
			if s == "F":
				_noeud(q, 11.0 * k, NOIR)
			elif s == "R":
				draw_circle(q + Vector2(-1, 0) * k, 7.5 * k, NOIR)
				draw_circle(q + Vector2(2.5, -2) * k, 6.0 * k, fond)
			else:
				draw_string(_gras, q + Vector2(-20, 9.0 * k), s, HORIZONTAL_ALIGNMENT_CENTER, 40, int(27 * k), NOIR)


## La mission en cours : titre, consigne, compte, temps qui reste ; et où aller
func _mission(vp: Vector2) -> void:
	var m: Missions = monde.missions
	var l := m.ligne()
	if l.is_empty() or (monde.en_bas and monde.envers.chez_lune) or Arene.dedans:
		return
	var y := 62.0 + _sous_trame()
	if not monde.en_bas and monde.quetes.suivi >= 0 and monde.quetes.acceptee(monde.quetes.suivi):
		y += 86.0
	if not monde.tournee.ligne().is_empty():
		y += 86.0
	var c := Missions.OR
	draw_set_transform(Vector2(30, y), -0.03)
	Decoupe.etiquette(self, Vector2.ZERO, String(l[0]).to_upper(), 31, NOIR, BLANC, 0.0, 310, _pas, c)
	var w := Decoupe.etiquette(self, Vector2(6, 36), l[1], 21, BLANC, Color(NOIR, 0.9), 0.0, 311, 0)
	if int(l[3]) > 1:
		Decoupe.etiquette(self, Vector2(6 + w + 4, 36), "%d %%" % l[2] if int(l[3]) == 100 else "%d/%d" % [l[2], l[3]], 21, NOIR, c, 0.0, 312, 0)
	_droit()
	if float(l[4]) >= 0.0:
		var presse: bool = float(l[4]) < 12.0
		draw_set_transform(Vector2(vp.x * 0.5, 118 if not monde.en_bas else 84), -0.03, Vector2.ONE * (1.0 + (0.08 * maxf(sin(_t * 9.0), 0.0) if presse else 0.0)))
		Decoupe.etiquette(self, Vector2.ZERO, "%d" % ceili(l[4]), 54, NOIR, Color(1.0, 0.45, 0.35) if presse else BLANC, 0.5, 313, _pas, c)
		_droit()
	var v := m.cible()
	var cam := get_viewport().get_camera_3d()
	if v == Vector3.INF or cam == null:
		return
	var dist := v.distance_to(heros.global_position)
	if dist < 5.0:
		return
	var haut := v + Vector3.UP * 2.6
	var p: Vector2
	if cam.is_position_behind(haut):
		var cote := signf(cam.global_basis.x.dot(haut - cam.global_position))
		p = Vector2(vp.x - 70.0 if cote >= 0.0 else 70.0, vp.y * 0.5)
	else:
		p = (cam.unproject_position(haut) / _ech).clamp(Vector2(70, 130), vp - Vector2(70, 220))
	_losange(p, 16, NOIR)
	_losange(p, 12, c)
	_losange(p, 5, NOIR)
	Decoupe.etiquette(self, p + Vector2(0, 40), "%d M" % roundi(dist), 19, NOIR, c, 0.5, 314, 0)


## La tournée de Monsieur Lune, sous la quête suivie ; la lanterne, à côté de la vie ; où aller, dans la ville du dessous
func _tournee(vp: Vector2) -> void:
	var t: Tournee = monde.tournee
	var c := Tournee.BLEU
	var l := t.ligne()
	if not l.is_empty() and not Arene.dedans:
		var q: Quetes = monde.quetes
		var bas: bool = not monde.en_bas and q.suivi >= 0 and q.acceptee(q.suivi)
		draw_set_transform(Vector2(30, (148 if bas else 62) + _sous_trame()), -0.03)
		Decoupe.etiquette(self, Vector2.ZERO, String(l[0]).to_upper(), 31, BLANC, Color(0.1, 0.15, 0.42), 0.0, 101, _pas, c)
		var w := Decoupe.etiquette(self, Vector2(6, 36), l[1], 21, BLANC, Color(NOIR, 0.9), 0.0, 102, 0)
		if l[2] != "":
			Decoupe.etiquette(self, Vector2(10 + w, 36), l[2], 21, NOIR, c, 0.0, 103, 0)
		if l[3] >= 0.0:
			var urgent: bool = t.n == 2 and float(l[3]) < 0.25 and fmod(_t * 4.0, 1.0) < 0.5
			draw_set_transform(Vector2(36, (208 if bas else 122) + _sous_trame()), -0.03)
			_jauge(300, 14, l[3], BLANC if urgent else Tournee.OR, 104)
		_droit()
	if combat.dons.has("veilleuse"):
		_lanterne(Vector2(600, vp.y - 88), t)
	if combat.dons.has("reste") and combat.reste_t <= 0.0:
		draw_circle(Vector2(560, vp.y - 128), 6.0, NOIR)
		draw_circle(Vector2(560, vp.y - 128), 4.0, c)
	if monde.en_bas and not monde.envers.chez_lune and not Arene.dedans:
		var v := t.cible()
		var cam := get_viewport().get_camera_3d()
		if v != Vector3.INF and cam and not cam.is_position_behind(v):
			var p := (cam.unproject_position(v) / _ech).clamp(Vector2(60, 120), vp - Vector2(60, 200))
			_losange(p, 15, NOIR)
			_losange(p, 11, c)
			Decoupe.etiquette(self, p + Vector2(0, 40), "%d M" % roundi(v.distance_to(heros.global_position)), 19, NOIR, c, 0.5, 105, 0)


## La lanterne se remplit : avec le temps, ou contre lui avec ce qu'il laisse tomber
func _lanterne(p: Vector2, t: Tournee) -> void:
	var lui: bool = monde.envers.chez_lune
	var k := t.souvenirs / 3.0 if lui else 1.0 - t.recharge / Tournee.REPOS_LANTERNE
	var plein := t.pleine()
	var r := 30.0 + (3.0 * sin(_t * 7.0) if plein and lui else 0.0)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-12, -r), p + Vector2(-7, -r - 15), p + Vector2(7, -r - 15), p + Vector2(12, -r)]), NOIR)
	draw_arc(p + Vector2(0, -r - 20), 7, 0, TAU, 16, NOIR, 4.0, true)
	draw_circle(p, r + 5, NOIR)
	draw_circle(p, r, Color(0.16, 0.2, 0.42))
	if k > 0.02:
		var pts := PackedVector2Array()
		var h := 1.0 - 2.0 * minf(k, 0.999)
		var a0 := asin(h)
		for i in 25:
			var a := lerpf(a0, PI - a0, i / 24.0)
			pts.append(p + Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(pts, Color(1.0, 0.9, 0.6) if plein else Color(0.75, 0.62, 0.4))
	if lui:
		for i in 2:
			var y := r * (1.0 - 2.0 * (i + 1) / 3.0)
			var x := sqrt(r * r - y * y)
			draw_line(p + Vector2(-x, y), p + Vector2(x, y), NOIR, 3.0)
	if plein:
		Decoupe.etiquette(self, p + Vector2(0, 62), Touches.nom("veilleuse"), 24, NOIR, Tournee.OR, 0.5, 106, _pas if lui else 0)


var invite := ""                       # ce que l'on peut faire ici (ascenseur)
var trajet := -1.0                     # avancement de la descente en ascenseur, −1 hors trajet


## Pendant le trajet : la profondeur défile en grand, comme sur l'écran d'une cabine
func _trajet(vp: Vector2) -> void:
	var m := int(1500.0 * smoothstep(0.0, 1.0, trajet))
	draw_set_transform(Vector2(vp.x - 90, vp.y * 0.36), -0.05)
	Decoupe.etiquette(self, Vector2.ZERO, "%d M" % -m, 118, NOIR, BLANC, 1.0, 141, _pas, BLEU_SK)
	var t := "TERRE" if trajet < 0.1 else ("ROCHE" if trajet < 0.2 else ("CRISTAL" if trajet < 0.31 else ("ACIER" if trajet < 0.385 else "SAKASA")))
	Decoupe.etiquette(self, Vector2(-10, 62), t, 44, BLANC, NOIR if trajet < 0.385 else VIOLET_SK, 1.0, 142, _pas)
	draw_set_transform(Vector2(vp.x - 40, vp.y - 46))
	Decoupe.etiquette(self, Vector2.ZERO, "%s : PASSER" % Touches.nom("agir"), 24, BLANC, NOIR, 1.0, 143, 0)
	_droit()


## Le monde à l'envers : la pente dessinée sur la droite avec ses quartiers, éclats ramassés, chrono de descente, vitesse
func _envers(vp: Vector2) -> void:
	var e: Envers = monde.envers
	if not e.construit or e.occupe or e.chez_lune or Arene.dedans:
		return
	_radar(vp, e)
	Decoupe.etiquette(self, Vector2(vp.x - 40, vp.y * 0.2 + 226), Plan.LIEUX[e.quartier][1], 19, NOIR, BLANC, 1.0, 150, 0)
	Decoupe.etiquette(self, Vector2(vp.x - 40, vp.y * 0.2 + 258), "-%d M     ÉCLATS %d/%d" % [int(1500.0 + e.profondeur), e.pris.size(), e.total_eclats()], 19, BLANC, NOIR, 1.0, 146, 0)
	Decoupe.etiquette(self, Vector2(vp.x - 40, vp.y * 0.2 + 290), "%s : CARTE" % Touches.nom("carte"), 19, NOIR, OR, 1.0, 151, 0)
	_route(vp, e.route)
	if e.phase == "course" and heros.skate.sur and not e.route.en_route:
		draw_set_transform(Vector2(vp.x * 0.5, 80), -0.03)
		Decoupe.etiquette(self, Vector2.ZERO, Envers.temps(e.chrono), 50, NOIR, BLANC, 0.5, 145, _pas, BLEU_SK)
		if e.record > 0.0:
			Decoupe.etiquette(self, Vector2(0, 36), "RECORD %s" % Envers.temps(e.record), 20, BLANC, NOIR, 0.5, 147, 0)
		_droit()
	if heros.skate.sur:
		var v := int(heros.velocity.length() * 3.6)
		draw_set_transform(Vector2(vp.x * 0.5 + 6, vp.y - 40), -0.05)
		Decoupe.etiquette(self, Vector2.ZERO, str(v), 66 + mini(v / 8, 20), NOIR, BLANC, 1.0, 148, _pas if v > 120 else 0, VIOLET_SK if v > 140 else BLEU_SK)
		Decoupe.etiquette(self, Vector2(8, 0), "KM/H", 22, BLANC, NOIR, 0.0, 149, 0)
		_droit()


static var _plan_tex: Texture2D


static func plan_dessous() -> Texture2D:
	if _plan_tex == null and Plan.fait:
		_plan_tex = ImageTexture.create_from_image(Plan.image_carte())
	return _plan_tex


## Le plan autour du héros : le bas de la ville en haut de l'image, comme sur la carte
func _radar(vp: Vector2, e: Envers) -> void:
	var c := 196.0
	var r := Rect2(vp.x - 40.0 - c, vp.y * 0.2, c, c)
	var g := r.grow(7)
	Decoupe.piece(self, Decoupe.froisser(PackedVector2Array([g.position, Vector2(g.end.x, g.position.y), g.end, Vector2(g.position.x, g.end.y)]), 74, 4.0, 0), NOIR, BLANC, 3.0, BLEU_SK, Vector2(6, 6))
	var h := e.to_local(heros.global_position)
	var vue := 460.0                      # mètres d'un bord à l'autre
	var o := Vector2(h.x, h.z)
	draw_texture_rect_region(plan_dessous(), r, Rect2((o - Vector2.ONE * vue * 0.5 - Plan.COIN) / Plan.PAS, Vector2.ONE * vue / Plan.PAS))
	var sur := func(p: Vector3) -> Vector2:
		var q := (Vector2(p.x, p.z) - o) / vue * c
		return r.get_center() + q.clamp(Vector2.ONE * -(c * 0.5 - 9.0), Vector2.ONE * (c * 0.5 - 9.0))
	_reperes(e, sur, 0.72)
	_reperes_buts(sur, true, 0.7)
	_fleche_moi(r.get_center(), 0.72)


## Ce qui compte sur le plan de la ville du dessous : ascenseurs, circuits, boss, amis, service en cours
func _reperes(e: Envers, sur: Callable, k: float) -> void:
	for a in [e.cab_depart, e.cab_retour]:
		var p: Vector2 = sur.call(e.to_local(a.global_position))
		draw_rect(Rect2(p - Vector2(8, 8) * k, Vector2(16, 16) * k), NOIR)
		draw_rect(Rect2(p - Vector2(5, 5) * k, Vector2(10, 10) * k), BLANC)
	for c in e.circuits:
		var p: Vector2 = sur.call(c.hauteurs.montee[0])
		draw_circle(p, 10.0 * k, NOIR)
		_etoile(p, 8.0 * k, OR)
	for id in e.rondes.repaires:
		_crane(sur.call(e.to_local(e.rondes.repaires[id])), 9.0 * k, Boss.fiche_de(id).couleur if e.rondes.present(id) else Color(0.55, 0.55, 0.6))
	for ami in Reseau.compagnons.values():
		if ami.visible:
			var p: Vector2 = sur.call(e.to_local(ami.global_position))
			draw_circle(p, 9.0 * k, NOIR)
			draw_circle(p, 6.0 * k, ami.couleur)
	var tn: Vector3 = monde.tournee.cible()
	if tn != Vector3.INF and tn.y < -700.0:
		var p: Vector2 = sur.call(e.to_local(tn))
		draw_circle(p, 12.0 * k, NOIR)
		draw_circle(p, 9.0 * k, Tournee.BLEU)
		draw_circle(p + Vector2(4, -3) * k, 6.5 * k, NOIR)


func _fleche_moi(h: Vector2, k: float) -> void:
	var av := Vector2(-sin(heros.yaw_cam), -cos(heros.yaw_cam)) * k
	var dr := Vector2(-av.y, av.x)
	draw_colored_polygon(PackedVector2Array([h + av * 17, h - av * 10 + dr * 11, h - av * 4, h - av * 10 - dr * 11]), Color(1, 0.3, 0.2))
	draw_polyline(PackedVector2Array([h + av * 17, h - av * 10 + dr * 11, h - av * 4, h - av * 10 - dr * 11, h + av * 17]), Color.WHITE, 2.0, true)


## La carte entière de la ville du dessous ; un lieu où l'on n'est jamais allé garde son nom pour lui
func _carte_dessous(vp: Vector2) -> void:
	var e: Envers = monde.envers
	draw_rect(Rect2(Vector2.ZERO, vp), Color(NUIT, 0.55))
	var t := Vector2(2000.0, 1860.0) * (760.0 / 1860.0)
	var r := Rect2(vp * 0.5 - t * 0.5 - Vector2(0, 10), t)
	var g := r.grow(16)
	Decoupe.piece(self, Decoupe.froisser(PackedVector2Array([g.position, Vector2(g.end.x, g.position.y), g.end, Vector2(g.position.x, g.end.y)]), 73, 9.0, _pas), NOIR, BLANC, 6.0, BLEU_SK, Vector2(14, 14))
	draw_texture_rect(plan_dessous(), r, false)
	_cadre_carte = r
	_monde_carte = Rect2(Plan.COIN, Vector2(2000.0, 1860.0))
	draw_set_transform(r.position + Vector2(-34, 44), -0.09)
	Decoupe.etiquette(self, Vector2.ZERO, "SAKASA", 64, NOIR, BLANC, 0.0, 75, _pas, VIOLET_SK)
	_droit()
	var sur := func(p: Vector3) -> Vector2:
		return r.position + (Vector2(p.x, p.z) - Plan.COIN) / Vector2(2000.0, 1860.0) * t
	for k in Plan.LIEUX.size():
		var p := Plan.en(k, 0.0, -Plan.fond(k) * 0.5) if k < 7 else Vector3([400, -560, -760, -190, 700, 660][k - 7], 0, [-640, -40, -760, -1180, -1380, -150][k - 7])
		var vu: bool = e.visites.has(k)
		Decoupe.etiquette(self, sur.call(p), Plan.LIEUX[k][1] if vu else "???", 17 if vu else 15, BLANC if k < 7 else NOIR, NOIR if k < 7 else Color(Plan.LIEUX[k][3], 0.9) if vu else Color(BLANC, 0.6), 0.5, 200 + k, 0)
	_reperes(e, sur, 1.15)
	for i in e.circuits.size():
		var c: RouteSkate = e.circuits[i]
		Decoupe.etiquette(self, sur.call(c.hauteurs.montee[0]) + Vector2(24 if i == 0 else -24, 34), c.nom, 14, NOIR, OR, 0.0 if i == 0 else 1.0, 220, 0)
	_but_trame(sur, true)
	for h: Habitant in monde.habitants.gens.values():
		if h.bas and (e.visites.has(int(h.fiche.zone)) or int(h.fiche.zone) == 0):
			var pg: Vector2 = sur.call(e.to_local(h.global_position))
			draw_circle(pg, 7, NOIR)
			draw_circle(pg, 5, h.fiche.couleur)
	var vm: Vector3 = monde.missions.cible()
	if vm != Vector3.INF:
		_losange(sur.call(e.to_local(vm)), 13.0, NOIR)
		_losange(sur.call(e.to_local(vm)), 9.0, Missions.OR)
	_fleche_moi(sur.call(e.to_local(heros.global_position)), 1.0)
	Decoupe.etiquette(self, Vector2(r.position.x, r.end.y + 62), "%s : FERMER" % Touches.nom("carte"), 21, NOIR, OR, 0.0, 83, 0)


func _etoile(p: Vector2, r: float, c: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		pts.append(p + Vector2.from_angle(-PI * 0.5 + i * PI / 5.0) * (r if i % 2 == 0 else r * 0.47))
	draw_colored_polygon(pts, c)


## Course entre amis : l'attente sur la grille, puis qui est où, puis les temps
func _classement(vp: Vector2, r: RouteSkate) -> void:
	var k: CourseAmis = Reseau.course
	if r.phase == "grille":
		draw_set_transform(Vector2(vp.x * 0.5, vp.y * 0.29), -0.03)
		Decoupe.etiquette(self, Vector2.ZERO, "DÉPART DANS %d S" % ceili(k.t), 46, NOIR, BLANC, 0.5, 170, _pas, BLEU_SK)
	# à gauche sous la place ; à l'arrivée les défis sont là : à droite, avant la jauge de profondeur
	var fini := r.phase == "fini"
	draw_set_transform(Vector2(vp.x - 240, vp.y * 0.3) if fini else Vector2(80, vp.y * 0.24 + 66), 0.02 if fini else -0.03)
	var l := k.classement()
	for i in l.size():
		var d: Dictionary = l[i]
		var fin := Envers.temps(d.temps) if d.temps > 0.0 else ("ABANDON" if d.parti else "")
		if fin == "" and r.phase == "course" and d.id != Reseau.moi:
			fin = "%+d M" % roundi(d.avance - r.avance)
		var y := i * 44.0
		var qui := String(d.nom).to_upper().left(16)
		if r.phase != "grille":
			qui = "%d  %s" % [i + 1, qui]
		if fini:
			var w := Decoupe.etiquette(self, Vector2(0, y), fin, 22, BLANC, NOIR, 1.0, 171 + i, 0) + 6.0 if fin != "" else 0.0
			Decoupe.etiquette(self, Vector2(-w, y), qui, 26, NOIR, d.couleur, 1.0, 175 + i, 0, NOIR)
		else:
			var w := Decoupe.etiquette(self, Vector2(0, y), qui, 26, NOIR, d.couleur, 0.0, 175 + i, 0, NOIR)
			if fin != "":
				Decoupe.etiquette(self, Vector2(w + 6.0, y), fin, 22, BLANC, NOIR, 0.0, 171 + i, 0)
	_droit()


## Circuit de skate : décompte, chrono, tour et place ; au départ et à l'arrivée, les défis et leurs étoiles
func _route(vp: Vector2, r: RouteSkate) -> void:
	if r.phase == "decompte" and r.decompte < RouteSkate.DUREE_DECOMPTE - 0.2:
		var f := fposmod(r.decompte, 1.0)
		draw_set_transform(Vector2(vp.x * 0.5, vp.y * 0.4), -0.05, Vector2.ONE * (1.0 + pow(f, 3.0) * 0.8))
		Decoupe.etiquette(self, Vector2.ZERO, str(ceili(r.decompte)), 150, NOIR, BLANC, 0.5, 158, _pas, BLEU_SK)
		_droit()
	if r.phase == "course" and r.en_route:
		draw_set_transform(Vector2(vp.x * 0.5, 80), -0.03)
		Decoupe.etiquette(self, Vector2.ZERO, Envers.temps(r.chrono), 50, NOIR, BLANC, 0.5, 145, _pas, BLEU_SK)
		var l := "FIGURES %d" % r.score
		if r.liste_jetons.size():
			l = "JETONS %d/%d      %s" % [r.jetons, r.liste_jetons.size(), l]
		if r.tours > 1:
			l = "TOUR %d/%d      %s      %s" % [r.tour, r.tours, Envers.temps(r.tour_t), l]
		Decoupe.etiquette(self, Vector2(0, 36), l, 20, BLANC, NOIR, 0.5, 147, 0)
		_droit()
		if r.duel and r.place > 0:
			draw_set_transform(Vector2(80, vp.y * 0.24), -0.05)
			var w := Decoupe.etiquette(self, Vector2.ZERO, "%d" % r.place, 104, NOIR, OR if r.place == 1 else BLANC, 0.0, 159, _pas, BLEU_SK)
			Decoupe.etiquette(self, Vector2(w + 12, 0), "%s / %d" % ["ER" if r.place == 1 else "E", r.combien()], 30, BLANC, NOIR, 0.0, 160, 0)
			_droit()
	if r.amis and (r.phase != "fini" or r.bilan_t > 0.0):
		_classement(vp, r)
	if r.bilan_t <= 0.0 and not r.au_depart(monde.envers.to_local(heros.global_position)):
		return
	draw_set_transform(Vector2(66, vp.y * 0.26), -0.02)
	var faits := r.defis.filter(func(d: Array) -> bool: return r.etoiles.has(d[0])).size()
	Decoupe.etiquette(self, Vector2.ZERO, "%s   %d/%d" % [r.nom, faits, r.defis.size()], 34, NOIR, BLANC, 0.0, 151, _pas, BLEU_SK)
	for i in r.defis.size():
		var d: Array = r.defis[i]
		var y := 48.0 + i * 38.0
		var neuve: bool = d[0] in r.gagnees and r.bilan_t > 0.0
		Decoupe.etiquette(self, Vector2(34, y), d[1], 22, NOIR if neuve else BLANC, OR if neuve else NOIR, 0.0, 152 + i, 0)
		var bat := 1.0 + (0.18 * sin(_t * 9.0) if neuve else 0.0)
		_etoile(Vector2(12, y - 8), 19.0 * bat, NOIR)
		_etoile(Vector2(12, y - 8), 14.0 * bat, OR if r.etoiles.has(d[0]) else Color(0.4, 0.4, 0.46))
	if r.records.has(r.id):
		Decoupe.etiquette(self, Vector2(34, 48.0 + r.defis.size() * 38.0), "%s %s" % ["MEILLEUR TOUR" if r.tours > 1 else "RECORD", Envers.temps(r.records[r.id])], 20, BLANC, VIOLET_SK, 0.0, 157, 0)
	_droit()


## Skate : figures du combo en cours, points et multiplicateur, puis le score encaissé ; grappin à portée
func _skate(vp: Vector2) -> void:
	var g: Grappin = heros.grappin
	if g.a_portee and g.recharge <= 0.0:
		# quatre coins qui se referment autour du viseur : on peut s'accrocher ici
		var c0 := vp * 0.5
		for k in 4:
			var d := Vector2.from_angle(k * TAU / 4.0 + TAU / 8.0)
			var o := c0 + d * (21.0 + sin(_t * 6.0) * 2.0)
			var pts := PackedVector2Array([o + d * 7.0, o + d.rotated(2.2) * 6.0, o + d.rotated(-2.2) * 6.0])
			draw_colored_polygon(pts, BLEU_SK)
	var s: Skate = heros.skate
	if not s.sur:
		return
	if s.record == 0 and s.noms.is_empty():
		draw_set_transform(Vector2(vp.x * 0.5, 164 if monde.en_bas else 112), -0.012)
		Decoupe.etiquette(self, Vector2.ZERO, "%s (TENIR) : OLLIE     EN L'AIR  %s : FIGURE     %s : GRAB     GAUCHE / DROITE : TOURNER" % [Touches.nom("saut"), Touches.nom("dash"), Touches.nom("glisse")], 22, NOIR, BLANC, 0.5, 120, 0, BLEU_SK)
	if s.noms.is_empty():
		if s.dernier_t > 0.0:
			var z := pow(clampf((s.dernier_t - 1.95) / 0.25, 0.0, 1.0), 2.0)
			draw_set_transform(Vector2(vp.x * 0.5, vp.y * 0.24), -0.05, Vector2.ONE * (1.0 + z * 1.2))
			Decoupe.etiquette(self, Vector2.ZERO, "+%d" % s.dernier, 74, NOIR, BLANC, 0.5, 121, _pas, BLEU_SK)
			if s.dernier == s.record and s.dernier > 500:
				Decoupe.etiquette(self, Vector2(20, 46), "NOUVEAU RECORD", 30, BLANC, VIOLET_SK, 0.5, 122, _pas)
		_droit()
		return
	var n := s.noms.size()
	draw_set_transform(Vector2(vp.x - 70, vp.y * 0.33), 0.035)
	var l := Decoupe.etiquette(self, Vector2.ZERO, "x%d" % n, 62, NOIR, BLANC, 1.0, 123 + n, _pas, VIOLET_SK)
	Decoupe.etiquette(self, Vector2(-l - 8, 2), str(int(s.points)), 50, BLANC, NOIR, 1.0, 124, _pas, BLEU_SK)
	draw_rect(Rect2(-260, 34, 260, 9), NOIR)
	draw_rect(Rect2(-258, 36, 256 * clampf((s._manual / 2.6 if s._manual > 0.0 else s.combo_t / 0.9), 0.0, 1.0), 5), OR if s._manual > 0.0 else BLEU_SK)
	for i in mini(n, 5):
		var nom: String = s.noms[n - 1 - i]
		Decoupe.etiquette(self, Vector2(-i * 9, 72 + i * 38), nom.to_upper(), 30 if i == 0 else 23, NOIR if i == 0 else BLANC, OR if i == 0 else Color(NOIR, 0.85), 1.0, 125 + n - i, _pas if i == 0 else 0)
	_droit()


func _epreuve(vp: Vector2) -> void:
	var nuit: Cauchemars = Reseau.clans.nuit
	if nuit and is_instance_valid(nuit) and not monde.en_bas and Arene.dedans == null:
		var y := 122.0 if not get_tree().get_nodes_in_group("monstres").any(func(x: Node) -> bool: return x is Monstre and x.espece == "gardien" and not x.mort) else 218.0
		draw_set_transform(Vector2(vp.x * 0.5, y), -0.015)
		Decoupe.etiquette(self, Vector2.ZERO, nuit.texte(), 34, BLANC, Color(0.3, 0.12, 0.5), 0.5, 681, _pas, NOIR)
		var part := clampf(nuit.coeur / nuit.coeur_max, 0.0, 1.0)
		draw_set_transform(Vector2(vp.x * 0.5 - 230, y + 28), -0.015)
		_jauge(460, 15, part, Color(1.0, 0.3, 0.3) if part < 0.35 else Cauchemars.COULEUR, 682)
		Decoupe.etiquette(self, Vector2(230, 36), "LA BANNIÈRE", 18, NOIR, BLANC, 0.5, 683, 0)
		_droit()
	for s in monde.sanctuaires:
		var t: String = s.texte()
		if t != "" and s.gardien == null:
			draw_set_transform(Vector2(vp.x * 0.5, 122), -0.02)
			Decoupe.etiquette(self, Vector2.ZERO, t.to_upper(), 32, NOIR, OR, 0.5, 71, _pas, NOIR)
			_droit()


func _carte(vp: Vector2) -> void:
	var c := 740.0
	draw_rect(Rect2(Vector2.ZERO, vp), Color(NUIT, 0.55))
	var r := Rect2(vp.x * 0.5 - c * 0.5, vp.y * 0.5 - c * 0.5 - 10, c, c)
	var g := r.grow(16)
	Decoupe.piece(self, Decoupe.froisser(PackedVector2Array([g.position, Vector2(g.end.x, g.position.y), g.end, Vector2(g.position.x, g.end.y)]), 73, 9.0, _pas), NOIR, BLANC, 6.0, OR, Vector2(14, 14))
	draw_texture_rect(monde.carte.texture, r, false)
	_cadre_carte = r
	_monde_carte = Rect2(Vector2.ONE * -GenMonde.TAILLE * 0.5, Vector2.ONE * GenMonde.TAILLE)
	draw_set_transform(r.position + Vector2(-34, 44), -0.09)
	Decoupe.etiquette(self, Vector2.ZERO, "CARTE", 64, NOIR, BLANC, 0.0, 75, _pas, OR)
	_droit()
	var sur := func(p: Vector3) -> Vector2:
		return r.position + (Vector2(p.x, p.z) / GenMonde.TAILLE + Vector2(0.5, 0.5)) * c
	Decoupe.etiquette(self, sur.call(Vector3.ZERO) + Vector2(0, 12), "VILLE", 22, BLANC, NOIR, 0.5, 77, 0)
	# seulement ce que les quêtes ont révélé
	var q: Quetes = monde.quetes
	for i in Quetes.LISTE.size():
		if q.finie(i):
			var ps: Vector2 = sur.call(monde.sanctuaires[i].global_position)
			_losange(ps, 13, NOIR)
			_losange(ps, 9, Color(Quetes.COULEURS[i], 0.4) if q.achevee(i) else Quetes.COULEURS[i])
			if not q.achevee(i):
				Decoupe.etiquette(self, ps + Vector2(0, 36), "SANCTUAIRE", 18, BLANC, NOIR, 0.5, 85 + i, 0)
	for id in monde.repaires.lieux:
		var f: Dictionary = Boss.FICHES[id]
		var pb: Vector2 = sur.call(monde.repaires.lieux[id])
		var la: bool = monde.repaires.present(id)
		_crane(pb, 10.0, f.couleur if la else Color(0.6, 0.6, 0.62))
		var battu: bool = monde.repaires.vaincu(id)
		Decoupe.etiquette(self, pb + Vector2(0, 34), String(f.nom).to_upper() if battu else "??? NIV %d" % f.niveau, 16, NOIR if battu else BLANC, OR if battu else NOIR, 0.5, 60 + int(f.niveau), 0)
	for id in monde.mines.lieux:
		var fm := Mines.fiche_de(id)
		var pm: Vector2 = sur.call(monde.mines.lieux[id][0])
		_pioche(pm, 11.0, fm.couleur)
		Decoupe.etiquette(self, pm + Vector2(0, 34), "MINE  NIV %d" % fm.niveau, 16, BLANC, NOIR, 0.5, 66 + int(fm.niveau), 0)
	var tn: Vector3 = monde.tournee.cible()
	if tn != Vector3.INF:
		var pt: Vector2 = sur.call(tn)
		draw_circle(pt, 14, NOIR)
		draw_circle(pt, 10, Tournee.BLEU)
		draw_circle(pt + Vector2(5, -3), 7.5, NOIR)
	for h: Habitant in monde.habitants.gens.values():
		if not h.bas:
			var s: String = monde.habitants.signe(h.id)
			var pg: Vector2 = sur.call(h.global_position)
			draw_circle(pg, 5.5 if s == "" else 8.0, NOIR)
			draw_circle(pg, 3.5 if s == "" else 6.0, h.fiche.couleur if s == "" else OR)
	var vm: Vector3 = monde.missions.cible()
	if vm != Vector3.INF:
		_losange(sur.call(vm), 13.0 + sin(_t * 4.0) * 2.0, NOIR)
		_losange(sur.call(vm), 9.0 + sin(_t * 4.0) * 2.0, Missions.OR)
	var v := q.cible()
	if v != Vector3.INF and not (q.suivi >= 0 and q.finie(q.suivi)):
		var pv: Vector2 = sur.call(v)
		draw_circle(pv, 9.0 + absf(sin(_t * 3.0)) * 5.0, NOIR)
		draw_circle(pv, 6.0 + absf(sin(_t * 3.0)) * 5.0, OR if q.suivi < 0 else Quetes.COULEURS[q.suivi])
	_camps(sur, 26.0, INF, true)
	_but_trame(sur, false)
	for ami in Reseau.compagnons.values():
		if ami.visible:
			var pa: Vector2 = sur.call(ami.global_position)
			draw_circle(pa, 11, NOIR)
			draw_circle(pa, 7, ami.couleur)
			Decoupe.etiquette(self, pa + Vector2(0, 32), ami.nom.to_upper().left(16), 17, NOIR, ami.couleur, 0.5, 86, 0)
	var h: Vector2 = sur.call(heros.global_position)
	var av := Vector2(-sin(heros.yaw_cam), -cos(heros.yaw_cam))
	var dr := Vector2(-av.y, av.x)
	draw_colored_polygon(PackedVector2Array([h + av * 17, h - av * 10 + dr * 11, h - av * 4, h - av * 10 - dr * 11]), Color(1, 0.3, 0.2))
	draw_polyline(PackedVector2Array([h + av * 17, h - av * 10 + dr * 11, h - av * 4, h - av * 10 - dr * 11, h + av * 17]), Color.WHITE, 2.0, true)
	Decoupe.etiquette(self, Vector2(r.end.x, r.end.y + 62), "MONDE N° %d" % monde.gen.graine, 21, BLANC, NOIR, 1.0, 81, 0)
	Decoupe.etiquette(self, Vector2(r.position.x, r.end.y + 62), "%s : FERMER" % Touches.nom("carte"), 21, NOIR, OR, 0.0, 83, 0)


## Les camps des clans sur une carte
func _camps(sur: Callable, h: float, loin: float, noms: bool) -> void:
	for n in Reseau.clans.camps:
		var c: Dictionary = Reseau.clans.camps[n]
		if (c.p as Array).is_empty():
			continue                           # un clan connu, sans camp dans ce monde
		var p := Vector3(c.p[0], heros.global_position.y, c.p[1])
		if p.distance_to(heros.global_position) < loin:
			Blason.fanion(self, c, sur.call(p), h)
			if noms:
				Decoupe.etiquette(self, (sur.call(p) as Vector2) + Vector2(0, 24), n, 16, NOIR, BLANC, 0.5, 340, 0, Blason.couleur(int(c.teinte)))


# ---------------------------------------------------------------- messages (aussi par-dessus la Forge)

class Messages extends Control:
	var _file: Array = []              # [texte, couleur, temps restant, âge]

	func _init() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func dire(t: String, c: Color) -> void:
		if not _file.is_empty() and _file[-1][0] == t:
			_file[-1][2] = 2.2
			return
		_file.append([t, c, 2.4 if t.length() < 45 else 3.4, 0.0])
		if _file.size() > 2:
			_file.pop_front()

	func _process(dt: float) -> void:
		size = get_viewport_rect().size
		for m in _file:
			m[2] -= dt / maxf(Engine.time_scale, 0.01)
			m[3] += dt / maxf(Engine.time_scale, 0.01)
		_file = _file.filter(func(m): return m[2] > 0.0)
		queue_redraw()

	func _draw() -> void:
		var vp := size
		# Affichés proprement en petit juste au-dessus du portrait du héros (bas gauche), sans encombrer le centre
		for i in _file.size():
			var m: Array = _file[_file.size() - 1 - i]
			var a := minf(float(m[2]) * 2.2, 1.0) * (1.0 - 0.25 * i)
			var e := maxf(0.16 - float(m[3]), 0.0) / 0.16
			draw_set_transform(Vector2(34.0 - e * e * 320.0, vp.y - 258.0 - i * 34.0), -0.015 if i % 2 == 0 else 0.01)
			Decoupe.etiquette(self, Vector2.ZERO, m[0], 18, Decoupe.BLANC, Decoupe.NOIR, 0.0, String(m[0]).length(), 0, m[1], a)
		draw_set_transform(Vector2.ZERO)
