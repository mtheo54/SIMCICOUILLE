class_name Emotes
extends CanvasLayer
## Roue / barre d'emotes troll en jeu : touche Y pour ouvrir/fermer, puis 1 à 6 (ou clic) pour jouer l'emote !
## Emotes : T-Pose, Danse, Dab, Klaxon BB-26000, Seau FKC (soigne +15 % PV), Salut.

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
var _panneau: PanelContainer
var _seau: Node3D
var _y_tenu := false


func preparer(m: Monde) -> void:
	monde = m
	layer = 18
	_construire_ui()


func _construire_ui() -> void:
	_panneau = PanelContainer.new()
	_panneau.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panneau.offset_left = -360
	_panneau.offset_right = 360
	_panneau.offset_top = -175
	_panneau.offset_bottom = -115
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.06, 0.12, 0.88)
	sb.border_color = Color(1.0, 0.82, 0.28, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	_panneau.add_theme_stylebox_override("panel", sb)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 8)
	for i in LISTE.size():
		var e: Dictionary = LISTE[i]
		var btn := Button.new()
		btn.text = "[%d] %s" % [i + 1, e.nom]
		btn.pressed.connect(lancer.bind(i))
		hb.add_child(btn)
	_panneau.add_child(hb)
	_panneau.visible = false
	add_child(_panneau)


func _physics_process(dt: float) -> void:
	if monde == null or monde.heros == null or not is_instance_valid(monde.heros):
		return
	_cd_fkc = maxf(_cd_fkc - dt, 0.0)
	var y_now := Input.is_key_pressed(KEY_Y)
	if y_now and not _y_tenu and not get_tree().paused and monde.heros.actif:
		ouverte = not ouverte
		_panneau.visible = ouverte
		if ouverte:
			monde.ecran.message("Emotes : appuie sur 1-6 (ou Y pour fermer)", Color(1.0, 0.9, 0.45))
	_y_tenu = y_now
	if ouverte:
		for i in LISTE.size():
			if Input.is_key_pressed(KEY_1 + i):
				lancer(i)
				break
	if active != "":
		temps += dt
		# Si le héros bouge ou attaque, on annule l'emote proprement
		if monde.heros.velocity.slide(Vector3.UP).length() > 2.2 or temps >= duree:
			arreter()


func lancer(idx: int) -> void:
	if idx < 0 or idx >= LISTE.size() or monde == null or monde.heros == null:
		return
	var e: Dictionary = LISTE[idx]
	ouverte = false
	_panneau.visible = false
	arreter()
	active = String(e.id)
	temps = 0.0
	duree = float(e.duree)
	var h := monde.heros
	match active:
		"tpose":
			Vfx.onde(monde, h.global_position + Vector3.UP * 0.2, Color(1.0, 0.85, 0.35), 2.5, 0.4)
			monde.ecran.message("★ T-POSE DOMINANCE", Color(1.0, 0.88, 0.35))
		"danse":
			Vfx.gerbe(monde, h.global_position + Vector3.UP * 1.2, "etincelles", 20, 1.0, Color(1.0, 0.4, 0.8))
			Bruits.jouer(h, "sonnette", h.global_position, 1.2, 2.0)
		"dab":
			Vfx.onde(monde, h.global_position + Vector3.UP * 1.1, Color(0.35, 0.9, 1.0), 3.0, 0.35)
			Bruits.jouer(h, "dash", h.global_position, 1.35, 2.0)
		"klaxon":
			Bruits.jouer(h, "sonnette", h.global_position, 0.72, 10.0)
			Vfx.gerbe(monde, h.global_position + Vector3.UP * 2.0, "fumee", 24, 1.2)
			monde.ecran.message("★ TCHOU-TCHOU ! (BB-26000)", Color(1.0, 0.56, 0.14))
		"fkc":
			_afficher_seau(h)
			if _cd_fkc <= 0.0 and monde.combat:
				_cd_fkc = 20.0
				monde.combat.soigner(monde.combat.pv_max * 0.15)
				monde.ecran.message("★ Seau FKC dévoré (+15 % PV !)", Color(1.0, 0.82, 0.3))
				Bruits.jouer(h, "gemme", h.global_position, 1.0, 3.0)
			else:
				monde.ecran.message("★ Miam FKC (soin prêt dans %d s)" % ceili(_cd_fkc), Color(0.95, 0.78, 0.45))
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
	m.albedo_color = Color(0.92, 0.14, 0.14)
	mi.material_override = m
	n.add_child(mi)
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
