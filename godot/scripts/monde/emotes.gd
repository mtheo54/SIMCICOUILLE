class_name Emotes
extends CanvasLayer
## Barre d'emotes : une touche l'ouvre (Y ; garde tenue + croix bas à la manette), puis 1 à 6, ou la croix et A
## Emotes : T-Pose, Danse, Dab, Klaxon BB-26000, Seau FKC (rend 15 % de vie si on le finit), Salut.

const LISTE := [
	{"id": "tpose", "nom": "T-Pose", "duree": 3.5},
	{"id": "danse", "nom": "Danse", "duree": 4.2},
	{"id": "dab", "nom": "Dab", "duree": 2.2},
	{"id": "klaxon", "nom": "Klaxon Train", "duree": 2.0},
	{"id": "fkc", "nom": "Seau FKC (+PV)", "duree": 2.6},
	{"id": "salut", "nom": "Salut", "duree": 2.0},
]

var monde: Monde
var active := ""
var temps := 0.0
var duree := 0.0
var ouverte := false
var _cd_fkc := 0.0
var _toile: Control
var _seau: Node3D
var _choix := 0                          # celle que montre la manette
var _pas := 0


func preparer(m: Monde) -> void:
	monde = m
	layer = 18
	_construire_ui()


func _construire_ui() -> void:
	_toile = Control.new()
	_toile.set_anchors_preset(Control.PRESET_FULL_RECT)
	_toile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toile.draw.connect(_dessiner_roue)
	_toile.visible = false
	add_child(_toile)


func _dessiner_roue() -> void:
	var vp := _toile.get_viewport_rect().size
	var n := LISTE.size()
	var larg := 188.0
	var x0 := vp.x * 0.5 - larg * n * 0.5
	var y := vp.y * 0.5 + 40.0
	var gras := ThemeOnirique.gras()
	_toile.draw_set_transform(Vector2(x0 + 6.0, y - 26.0), -0.02)
	Decoupe.etiquette(_toile, Vector2.ZERO, "EMOTES", 40, Decoupe.NOIR, ThemeOnirique.OR, 0.0, 710, _pas, Decoupe.NOIR)
	Decoupe.etiquette(_toile, Vector2(170, 0), "%s     %s : FERMER" % ["CROIX PUIS " + Touches.nom_bouton(JOY_BUTTON_A) if Touches.manette else "1 À 6", Touches.retour() if Touches.manette else Touches.nom("emotes")], 20, Decoupe.BLANC, Decoupe.NOIR, 0.0, 709, _pas)
	for i in n:
		var choisie := Touches.manette and i == _choix
		_toile.draw_set_transform(Vector2(x0 + i * larg, y + (0.0 if i % 2 else 8.0)), -0.02 if i % 2 else 0.018)
		var carte := Decoupe.froisser(Decoupe.biais(Vector2.ZERO, larg - 16.0, 104.0, 12.0), 720 + i, 3.0)
		Decoupe.piece(_toile, carte, ThemeOnirique.OR if choisie else Decoupe.BLANC, Decoupe.NOIR, 4.0, ThemeOnirique.OR, Vector2(7, 7))
		_toile.draw_string(gras, Vector2(16, 52), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Decoupe.NOIR)
		_toile.draw_string(gras, Vector2(16, 88), String(LISTE[i].nom).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, larg - 44.0, 23, Decoupe.NOIR)
	_toile.draw_set_transform(Vector2.ZERO, 0.0)


func _ouvrir(oui: bool) -> void:
	ouverte = oui
	_toile.visible = oui
	if oui:
		_pas += 1
		_toile.queue_redraw()


func _input(e: InputEvent) -> void:
	if monde == null or not is_instance_valid(monde.heros) or monde.libre or not monde.heros.actif or get_viewport().gui_get_focus_owner() is LineEdit:
		return
	var bouton := (e as InputEventJoypadButton).button_index if e is InputEventJoypadButton and e.pressed else -1
	if Touches.appui(e, "emotes") or (bouton >= 0 and monde.combat.parade and Touches.appui(e, "journal")):
		_ouvrir(not ouverte)
		get_viewport().set_input_as_handled()
		return
	if not ouverte:
		return
	if e is InputEventKey and e.pressed and not e.echo:
		var k := (e as InputEventKey).physical_keycode - KEY_1        # la place de la touche : 1 à 6 sur tous les claviers
		if k >= 0 and k < LISTE.size():
			lancer(k)
		elif e.physical_keycode == KEY_ESCAPE:
			_ouvrir(false)
		else:
			return
	elif bouton in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
		_choix = posmod(_choix + (1 if bouton == JOY_BUTTON_DPAD_RIGHT else -1), LISTE.size())
		_toile.queue_redraw()
	elif bouton == JOY_BUTTON_A:
		lancer(_choix)
	elif bouton == JOY_BUTTON_B:
		_ouvrir(false)
	else:
		return
	get_viewport().set_input_as_handled()


func _physics_process(dt: float) -> void:
	if monde == null or monde.heros == null or not is_instance_valid(monde.heros):
		return
	_cd_fkc = maxf(_cd_fkc - dt, 0.0)
	if ouverte and not monde.heros.actif:
		_ouvrir(false)
	if active != "":
		temps += dt
		# Si le héros bouge ou attaque, on annule l'emote proprement
		if monde.heros.velocity.slide(Vector3.UP).length() > 2.2 or temps >= duree:
			if active == "fkc" and temps >= duree and _cd_fkc <= 0.0:      # on ne se soigne qu'en finissant son seau, sans bouger
				_cd_fkc = 45.0
				monde.combat.soigner(monde.combat.pv_max * 0.15)
				monde.ecran.message("Seau dévoré : +15 % de vie", Color(1.0, 0.82, 0.3))
				Bruits.jouer(monde.heros, "gemme", monde.heros.global_position, 1.0, 3.0)
			arreter()


func lancer(idx: int) -> void:
	if idx < 0 or idx >= LISTE.size() or monde == null or monde.heros == null:
		return
	var e: Dictionary = LISTE[idx]
	_ouvrir(false)
	arreter()
	active = String(e.id)
	temps = 0.0
	duree = float(e.duree)
	var h := monde.heros
	match active:
		"tpose":
			Vfx.onde(monde, h.global_position + Vector3.UP * 0.2, Color(1.0, 0.85, 0.35), 2.5, 0.4)
			monde.ecran.message("T-POSE DOMINANCE", Color(1.0, 0.88, 0.35))
		"danse":
			Vfx.gerbe(monde, h.global_position + Vector3.UP * 1.2, "etincelles", 20, 1.0, Color(1.0, 0.4, 0.8))
			Bruits.jouer(h, "sonnette", h.global_position, 1.2, 2.0)
		"dab":
			Vfx.onde(monde, h.global_position + Vector3.UP * 1.1, Color(0.35, 0.9, 1.0), 3.0, 0.35)
			Bruits.jouer(h, "dash", h.global_position, 1.35, 2.0)
		"klaxon":
			Bruits.jouer(h, "sonnette", h.global_position, 0.72, 10.0)
			Vfx.gerbe(monde, h.global_position + Vector3.UP * 2.0, "fumee", 24, 1.2)
			monde.ecran.message("TCHOU-TCHOU ! (BB-26000)", Color(1.0, 0.56, 0.14))
		"fkc":
			_afficher_seau(h)
			if _cd_fkc > 0.0:
				monde.ecran.message("Miam. Il rendra de la vie dans %d s" % ceili(_cd_fkc), Color(0.95, 0.78, 0.45))
		"salut":
			Bruits.jouer(h, "sonnette", h.global_position, 1.4, 0.0)


func _afficher_seau(h: Heros) -> void:
	if is_instance_valid(_seau):
		_seau.queue_free()
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = 0.14
	cm.top_radius = 0.20
	cm.height = 0.28
	mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.86, 0.12, 0.14)
	mi.material_override = m
	n.add_child(mi)
	var bande := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.bottom_radius = 0.175
	bm.top_radius = 0.19
	bm.height = 0.08
	bande.mesh = bm
	bande.position.y = 0.02
	var mb := StandardMaterial3D.new()
	mb.albedo_color = Color(0.95, 0.93, 0.88)
	bande.material_override = mb
	n.add_child(bande)
	Toon.appliquer(n, 0.008, false)
	h.modele.add_child(n)
	n.position = Vector3(0.0, 1.15, 0.42)
	_seau = n


func arreter() -> void:
	active = ""
	temps = 0.0
	if is_instance_valid(_seau):
		_seau.queue_free()
		_seau = null


## Applique la pose 3D de l'emote en cours sur le squelette du héros (appelé depuis Heros._poser)
func poser(h: Heros) -> bool:
	if active == "":
		return false
	match active:
		"tpose":
			h._p("hanches", Vector3.ZERO)
			h._p("torse", Vector3.ZERO)
			h._p("tete", Vector3.ZERO)
			h._p("bras_g", Vector3(0, 0, -1.55))
			h._p("bras_d", Vector3(0, 0, 1.55))
			h._p("avbras_g", Vector3.ZERO)
			h._p("avbras_d", Vector3.ZERO)
			h._bassin_cible = 0.18 + 0.08 * sin(temps * 4.0)
		"danse":
			var s := sin(temps * 9.0)
			var c := cos(temps * 9.0)
			h._p("hanches", Vector3(0, s * 0.28, c * 0.15))
			h._p("torse", Vector3(0.1 * c, -s * 0.25, s * 0.18))
			h._p("bras_g", Vector3(-1.4 + 0.6 * s, 0, -0.5 + 0.3 * c))
			h._p("bras_d", Vector3(-1.4 - 0.6 * s, 0, 0.5 - 0.3 * c))
			h._p("avbras_g", Vector3(-0.9, 0, 0))
			h._p("avbras_d", Vector3(-0.9, 0, 0))
			h._p("cuisse_g", Vector3(-0.4 * maxf(s, 0.0), 0, 0.15))
			h._p("cuisse_d", Vector3(-0.4 * maxf(-s, 0.0), 0, -0.15))
			h._bassin_cible = -0.06 * absf(s)
		"dab":
			h._p("torse", Vector3(0.25, -0.35, 0.15))
			h._p("tete", Vector3(0.45, -0.4, 0.1))
			h._p("bras_g", Vector3(-2.1, 0, -0.85))
			h._p("avbras_g", Vector3(-0.1, 0, 0))
			h._p("bras_d", Vector3(-1.35, 0.6, 0.65))
			h._p("avbras_d", Vector3(-1.65, 0, 0))
		"klaxon":
			var p := sin(temps * 12.0)
			h._p("torse", Vector3(-0.1, 0, 0))
			h._p("bras_d", Vector3(-2.5 + 0.45 * p, 0, 0.15))
			h._p("avbras_d", Vector3(-0.6 - 0.4 * p, 0, 0))
		"fkc":
			var m := sin(temps * 10.0)
			h._p("torse", Vector3(0.1, 0, 0))
			h._p("bras_g", Vector3(-0.9, 0.35, -0.2))
			h._p("avbras_g", Vector3(-1.1, 0, 0))
			h._p("bras_d", Vector3(-1.25 + 0.35 * m, -0.35, 0.2))
			h._p("avbras_d", Vector3(-1.4 + 0.3 * m, 0, 0))
		"salut":
			var w := sin(temps * 11.0)
			h._p("bras_d", Vector3(-2.3, 0, 0.45 + 0.3 * w))
			h._p("avbras_d", Vector3(-0.4 + 0.25 * w, 0, 0))
	return true
