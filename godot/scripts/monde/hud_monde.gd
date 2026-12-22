class_name HudMonde
extends Control
## Interface de combat du monde : vie et mana, six sorts, viseur, boussole, barres des monstres, épreuve en cours,
## messages, grande carte (M). Tout est dessiné par code, dans le style des menus (or, nuit, Barlow Condensed).

const OR := ThemeOnirique.OR
const NUIT := ThemeOnirique.NUIT

var monde: Node
var combat: Combat
var heros: Heros
var carte_ouverte := false
var _gras: Font
var _fin: Font
var _t := 0.0
var _pv := 1.0                          # vie affichée en retard (on voit ce qu'on vient de perdre)
var _touche := 0.0                      # croix du viseur quand un coup porte
var _choix_t := 0.0
var _choix := -1
var _biome := -1
var _biome_t := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gras = ThemeOnirique.gras()
	_fin = ThemeOnirique.normal()


func touche() -> void:
	_touche = 0.18


func message(t: String, c := Color.WHITE) -> void:
	monde.messages.dire(t, c)


func _process(dt: float) -> void:
	_t += dt
	_touche = maxf(_touche - dt, 0.0)
	_choix_t = maxf(_choix_t - dt, 0.0)
	_biome_t = maxf(_biome_t - dt, 0.0)
	if combat:
		var p := combat.pv / combat.pv_max
		_pv = maxf(p, move_toward(_pv, p, dt * 0.4))
		if combat.choix != _choix:
			_choix = combat.choix
			_choix_t = 2.5
		var b: int = monde.gen.biome_en(heros.global_position.x, heros.global_position.z)
		if b != _biome:
			_biome = b
			_biome_t = 3.5
	visible = combat != null and not monde.libre and not monde.forge.visible and not monde.fiche.visible
	queue_redraw()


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
	if combat == null:
		return
	var vp := get_viewport_rect().size
	if carte_ouverte:
		_carte(vp)
		return
	_monstres(vp)
	_viseur(vp * 0.5)
	_etat_heros(vp)
	_sorts(vp)
	_boussole(vp)
	_epreuve(vp)


# ---------------------------------------------------------------- héros

func _etat_heros(vp: Vector2) -> void:
	var o := Vector2(44, vp.y - 118)
	_texte(o + Vector2(0, -14), "NIVEAU %d" % combat.niveau_heros(), 26, OR, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	_texte(o + Vector2(118, -14), Specialites.titre(combat.duo[0], combat.duo[1]), 21, ThemeOnirique.DOUX)
	var k := combat.pv / combat.pv_max
	var rouge := Color(0.93, 0.27, 0.3)
	if k < 0.3:
		rouge = rouge.lerp(Color(1, 0.75, 0.6), 0.5 + 0.5 * sin(_t * 9.0))
	_barre(o, 330, 24, k, rouge, _pv)
	_texte(o + Vector2(20, 20), "%d / %d" % [ceili(combat.pv), int(combat.pv_max)], 19, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	if combat.bouclier_pv > 0.0:
		_barre(o + Vector2(0, -8), 330, 6, minf(combat.bouclier_pv / combat.pv_max, 1.0), Color(0.6, 0.9, 1.0))
	_barre(o + Vector2(-13, 30), 290, 18, combat.mana / combat.mana_max, Color(0.36, 0.52, 1.0))
	_texte(o + Vector2(6, 45), "%d" % int(combat.mana), 16, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	# expérience des deux classes
	for i in 2:
		var s: Dictionary = Specialites.LISTE[combat.duo[i]]
		var req := Specialites.xp_requise(int(combat.niveaux_spe[i]))
		_barre(o + Vector2(-20 + i * 134, 54), 126, 6, float(combat.xp[i]) / req, Color(s.couleur).lightened(0.15))
	# dash, réacteur
	var x := o.x + 2
	for i in heros.charges_max:
		var plein := heros.dash_charges >= i + 1
		_losange(Vector2(x + i * 24, o.y + 82), 8.0, Color(1, 0.93, 0.8) if plein else Color(1, 1, 1, 0.35), plein)
	if heros.classe == "scientifique":
		_barre(Vector2(x + heros.charges_max * 24 + 10, o.y + 77), 120, 9, heros.carburant / (Heros.CARBURANT * heros.mult_saut), Color(0.45, 0.95, 1.0))
	# surcharge : elle monte avec les grands sorts ; pleine, elle bloque tout
	if combat.surcharge > 1.0 or combat.bloque > 0.0:
		var u := combat.bloque / 3.0 if combat.bloque > 0.0 else combat.surcharge / 100.0
		var c := Color(1.0, 0.75, 0.25).lerp(Color(1.0, 0.2, 0.12), 1.0 if combat.bloque > 0.0 else u)
		_barre(Vector2(vp.x * 0.5 - 130, vp.y - 146), 260, 7, u, c)
		_texte(Vector2(vp.x * 0.5 - 130, vp.y - 152), "Surchauffe" if combat.bloque > 0.0 else "Surcharge", 17, c.lightened(0.3), HORIZONTAL_ALIGNMENT_CENTER, 260)
	# arme, à droite
	var n := combat.maitrise.niveau(combat.nom_arme())
	var d := Vector2(vp.x - 344, vp.y - 58)
	_texte(d, String(combat.arme()[0]), 25, ThemeOnirique.TEXTE, HORIZONTAL_ALIGNMENT_RIGHT, 300, true)
	_texte(d + Vector2(0, 24), "Clic droit     maîtrise %d" % n, 18, ThemeOnirique.DOUX, HORIZONTAL_ALIGNMENT_RIGHT, 300)
	if Qualite.afficher_ips:
		_texte(Vector2(vp.x - 344, 40), "%d img/s" % Engine.get_frames_per_second(), 18, ThemeOnirique.DOUX, HORIZONTAL_ALIGNMENT_RIGHT, 300)


# ---------------------------------------------------------------- sorts

func _hex(c: Vector2, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 6:
		p.append(c + Vector2.from_angle(PI / 6.0 + i * PI / 3.0) * r)
	return p


func _sorts(vp: Vector2) -> void:
	var y := vp.y - 78.0
	var pas := 92.0
	var x0 := vp.x * 0.5 - pas * 2.5
	for i in combat.recettes.size():
		var r: Dictionary = combat.recettes[i]
		var vide: bool = (combat.grilles[i] as Dictionary).is_empty()
		var choisi := i == combat.choix
		var c := Vector2(x0 + i * pas, y - (8.0 if choisi else 0.0))
		var ray := 42.0 if choisi else 34.0
		var libre := not vide and combat.maitrise.debloque(r)
		var cout := combat.cout_sort(r)
		var paye := combat.mana_illimitee or combat.mana >= cout
		var col: Color = r.couleur if libre else Color(0.5, 0.5, 0.58)
		draw_colored_polygon(_hex(c, ray), Color(NUIT, 0.82))
		if choisi:
			draw_colored_polygon(_hex(c, ray - 3.0), Color(col, 0.28))
		var bord := _hex(c, ray)
		bord.append(bord[0])
		draw_polyline(bord, OR if choisi else Color(1, 1, 1, 0.28), 3.0 if choisi else 1.5, true)
		if not vide:
			Runes.icone(self, String(r.runes[0]), c, ray * 0.5, 1.0 if libre and paye else 0.35)
			# une perle par rang, dans la couleur du rang
			var rang := int(r.niveau)
			for k in rang:
				draw_circle(c + Vector2((k - (rang - 1) * 0.5) * 6.5, ray * 0.66), 2.2, Maitrise.couleur_rang(rang))
			if not libre:
				_cadenas(c + Vector2(ray * 0.55, -ray * 0.45))
		_texte(c + Vector2(-ray, -ray * 0.62), str(i + 1), 17, OR if choisi else ThemeOnirique.DOUX, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	var rec := combat.recette()
	if not (combat.grilles[combat.choix] as Dictionary).is_empty():
		var a := 0.75 + 0.25 * minf(_choix_t, 1.0)
		_texte(Vector2(vp.x * 0.5 - 300, vp.y - 14), String(rec.nom), 25, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, 600, true)
		if _choix_t > 0.0:
			var q := minf(_choix_t, 1.0)
			_texte(Vector2(vp.x * 0.5 - 300, vp.y - 168), "Rang %d, %s     maîtrise %d     %d mana" % [rec.niveau, Maitrise.nom_rang(int(rec.niveau)), combat.maitrise.niveau(String(rec.nom)), int(combat.cout_sort(rec))],
				19, Color(Maitrise.couleur_rang(int(rec.niveau)).lightened(0.25), q), HORIZONTAL_ALIGNMENT_CENTER, 600)


func _cadenas(p: Vector2) -> void:
	draw_circle(p, 11, Color(NUIT, 0.95))
	draw_arc(p + Vector2(0, -2), 4.0, PI, TAU, 10, Color(1, 0.8, 0.6), 2.0)
	draw_rect(Rect2(p + Vector2(-5, -2), Vector2(10, 7)), Color(1, 0.8, 0.6))


# ---------------------------------------------------------------- viseur

func _viseur(c: Vector2) -> void:
	var col := Color(1, 1, 1, 0.92)
	draw_circle(c, 3.6, Color(0, 0, 0, 0.4))
	draw_circle(c, 2.2, col)
	for i in 4:
		var d := Vector2.from_angle(PI * 0.25 + i * PI * 0.5)
		if _touche > 0.0:
			draw_line(c + d * 8.0, c + d * 16.0, Color(1, 0.75, 0.4), 3.0, true)
	var rec := combat.recette()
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
		if m.espece == "gardien":
			if heros.global_position.distance_to(m.global_position) > 60.0:
				continue
			var w := 620.0
			var o := Vector2(vp.x * 0.5 - w * 0.5, 126)
			_texte(o + Vector2(0, -10), "GARDIEN DU SANCTUAIRE", 26, Color(1, 0.75, 0.65), HORIZONTAL_ALIGNMENT_CENTER, w, true)
			_barre(o, w, 16, m.pv / m.pv_max, Color(0.85, 0.2, 0.32))
			_biome_t = 0.0             # la barre prend la place du nom du biome
			continue
		var d := cam.global_position.distance_to(m.global_position)
		var tete := m.global_position + Vector3.UP * (1.1 if m.petit else 1.9)
		if d > 32.0 or not (m.alerte or m.pv < m.pv_max) or cam.is_position_behind(tete):
			continue
		var p := cam.unproject_position(tete)
		var a := clampf((32.0 - d) / 8.0, 0.0, 1.0)
		_barre(p + Vector2(-34, 0), 68, 7, m.pv / m.pv_max, Color(0.93, 0.27, 0.3, a))
		if d < 18.0:
			_texte(p + Vector2(-110, -6), "%s  %d" % [Monstre.NOMS[m.espece], m.niveau], 16, Color(1, 1, 1, 0.9 * a), HORIZONTAL_ALIGNMENT_CENTER, 220)


# ---------------------------------------------------------------- boussole, épreuve, carte

func _boussole(vp: Vector2) -> void:
	var c := Vector2(vp.x * 0.5, 44)
	var demi := 270.0
	draw_line(c + Vector2(-demi, 12), c + Vector2(demi, 12), Color(1, 1, 1, 0.25), 1.5)
	_losange(c + Vector2(0, 12), 5.0, OR)
	var marque := func(ang: float, t: String, taille: int, col: Color, bas := 2.0) -> void:
		var e := angle_difference(0.0, ang + heros.yaw_cam)
		if absf(e) < 1.15:
			var a := clampf((1.15 - absf(e)) * 3.0, 0.0, 1.0)
			_texte(c + Vector2(e / 1.15 * demi - 60, bas), t, taille, Color(col, col.a * a), HORIZONTAL_ALIGNMENT_CENTER, 120, true)
	for d in [[0.0, "N"], [PI * 0.5, "E"], [PI, "S"], [-PI * 0.5, "O"]]:
		marque.call(d[0], d[1], 22, ThemeOnirique.DOUX)
	var h := heros.global_position
	if Vector2(h.x, h.z).length() > GenMonde.R_VILLE + 30.0:
		marque.call(atan2(-h.x, h.z), "VILLE", 17, OR, 32.0)
	for s in monde.sanctuaires:
		var v: Vector3 = s.global_position - h
		var dist := Vector2(v.x, v.z).length()
		if s.etat != "fini" and dist < 260.0:
			marque.call(atan2(v.x, -v.z), "?", 30, Color(0.85, 0.6, 1.0), 40.0)
	if _biome_t > 0.0 and _biome >= 0:
		var a := minf(_biome_t, 1.0) * minf((3.5 - _biome_t) * 3.0, 1.0)
		_texte(Vector2(c.x - 300, 124), String(GenMonde.NOMS[_biome]), 34, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, 600, true)


func _epreuve(vp: Vector2) -> void:
	for s in monde.sanctuaires:
		var t: String = s.texte()
		if t != "" and s.gardien == null:
			_texte(Vector2(vp.x * 0.5 - 300, 130), t, 26, OR, HORIZONTAL_ALIGNMENT_CENTER, 600, true)


func _carte(vp: Vector2) -> void:
	var c := 740.0
	draw_rect(Rect2(Vector2.ZERO, vp), Color(NUIT, 0.55))
	var r := Rect2(vp.x * 0.5 - c * 0.5, vp.y * 0.5 - c * 0.5 - 10, c, c)
	draw_rect(r.grow(14), Color(NUIT, 0.92))
	draw_texture_rect(monde.carte.texture, r, false)
	draw_rect(r.grow(4), OR, false, 2.0)
	var sur := func(p: Vector3) -> Vector2:
		return r.position + (Vector2(p.x, p.z) / GenMonde.TAILLE + Vector2(0.5, 0.5)) * c
	_texte(sur.call(Vector3.ZERO) + Vector2(-60, 6), "VILLE", 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 120, true)
	for s in monde.sanctuaires:
		var p: Vector2 = sur.call(s.global_position)
		if s.etat == "fini":
			_losange(p, 8.0, Color(0.7, 1.0, 0.75))
		else:
			# l'endroit exact reste flou : un disque, et le « ? » décalé
			draw_circle(p + s.flou, 26.0, Color(0.75, 0.45, 1.0, 0.35))
			_texte(p + s.flou + Vector2(-30, 13), "?", 38, Color(1, 0.92, 1), HORIZONTAL_ALIGNMENT_CENTER, 60, true)
	var h: Vector2 = sur.call(heros.global_position)
	var av := Vector2(-sin(heros.yaw_cam), -cos(heros.yaw_cam))
	var dr := Vector2(-av.y, av.x)
	draw_colored_polygon(PackedVector2Array([h + av * 17, h - av * 10 + dr * 11, h - av * 4, h - av * 10 - dr * 11]), Color(1, 0.3, 0.2))
	draw_polyline(PackedVector2Array([h + av * 17, h - av * 10 + dr * 11, h - av * 4, h - av * 10 - dr * 11, h + av * 17]), Color.WHITE, 2.0, true)
	_texte(Vector2(r.position.x, r.end.y + 44), "Monde n° %d     M : fermer" % monde.gen.graine, 20, ThemeOnirique.DOUX, HORIZONTAL_ALIGNMENT_CENTER, c)


# ---------------------------------------------------------------- messages (aussi par-dessus la Forge)

class Messages extends Control:
	var _file: Array = []              # [texte, couleur, temps restant]

	func _init() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func dire(t: String, c: Color) -> void:
		if not _file.is_empty() and _file[-1][0] == t:
			_file[-1][2] = 2.6
			return
		_file.append([t, c, 3.0 if t.length() < 45 else 4.5])
		if _file.size() > 3:
			_file.pop_front()

	func _process(dt: float) -> void:
		size = get_viewport_rect().size
		for m in _file:
			m[2] -= dt / maxf(Engine.time_scale, 0.01)
		_file = _file.filter(func(m): return m[2] > 0.0)
		queue_redraw()

	func _draw() -> void:
		var vp := size
		for i in _file.size():
			var m: Array = _file[_file.size() - 1 - i]
			var a := minf(float(m[2]) * 2.0, 1.0) * (1.0 - 0.3 * i)
			var y := vp.y * 0.71 - i * 34.0
			var c: Color = m[1]
			draw_string_outline(ThemeOnirique.gras(), Vector2(0, y), m[0], HORIZONTAL_ALIGNMENT_CENTER, vp.x, 27, 8, Color(ThemeOnirique.NUIT, 0.65 * a))
			draw_string(ThemeOnirique.gras(), Vector2(0, y), m[0], HORIZONTAL_ALIGNMENT_CENTER, vp.x, 27, Color(c, a))
