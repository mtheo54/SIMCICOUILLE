class_name Skate
extends Node3D
## Le skate : utilisable partout. On pousse, on tourne, on prend de la vitesse dans les pentes, on charge un ollie,
## on enchaîne figures, rotations, grabs, barres et manuals. Un combo n'est encaissé que s'il est bien reposé au sol.
##   direction         pousser et tourner vers là où l'on regarde ; à l'opposé de la planche : freiner en travers
##   saut (tenu)       charger l'ollie, relâcher pour sauter ; contre un mur en l'air : rebond
##   dash              au sol : grand coup de pied ; en l'air + direction : figure de planche ou salto
##   glisse (tenue)    au sol : se baisser (plus vite en descente) ; en l'air + direction : grab
##   gauche / droite   en l'air : tourner (180, 360, 540…)
##   reculer (tenu)    à la réception d'une figure : manual, le combo continue

signal combo_encaisse(score: int, noms: Array)
signal combo_perdu

const POUSSE := 15.0
const VMAX := 44.0
const PESANTEUR := 23.0
const H_PLANCHE := 0.17
## [nom, points, durée, tours de vrille de la planche, tours à plat, saltos du corps]
const FIGURES := {
	"neutre": ["Kickflip", 100, 0.42, 1.0, 0.0, 0.0], "gauche": ["Heelflip", 120, 0.42, -1.0, 0.0, 0.0],
	"droite": ["360 Shove-it", 130, 0.48, 0.0, 1.0, 0.0], "avant": ["Frontflip", 350, 0.78, 0.0, 0.0, 1.0],
	"arriere": ["Backflip", 350, 0.78, 0.0, 0.0, -1.0], "double": ["360 Flip", 220, 0.55, 1.0, 1.0, 0.0],
}
const GRABS := {"neutre": "Indy", "gauche": "Melon", "droite": "Mute", "avant": "Nosegrab", "arriere": "Tailgrab"}

var h: Heros
var sur := false
var rails: Array = []                    # [Vector3 a, Vector3 b] : tout ce qui se glisse
var vmax := VMAX                         # plus haut dans la grande descente
var vit := 0.0                           # le long de la planche
var cap := 0.0
var etat := "sol"                        # sol, air, barre, chute
var vrille := 0.0                        # rotation du corps depuis le décollage
var route: RouteSkate                    # la route de skate sous la planche : elle en suit exactement la surface
var colle := false                       # sur une route sans crêtes à sauter : il reste collé, même tête en bas
var switch := false                      # il roule de l'autre pied

# combo en cours
var noms: Array[String] = []
var points := 0.0
var combo_t := 0.0                       # avant l'encaissement
var dernier := 0                         # dernier score encaissé
var dernier_t := 0.0
var record := 0

var _n := Vector3.UP
var _plie := 0.0                         # charge de l'ollie
var _air_t := 0.0
var _fig := []                           # figure en cours
var _fig_t := 0.0
var _double := false                     # figure relancée dans la fenêtre : 360 Flip
var _grab := ""
var _manual := 0.0
var _pousse_t := 0.0
var _frein := 0.0
var _penche := 0.0
var _barre := []
var _barre_s := 0.0
var _barre_sens := 1.0
var _barre_libre := 0.0                  # pas de barre juste après l'avoir quittée
var _barre_nom := ""
var _chute_t := 0.0
var _mur_libre := 0.0
var _son_t := 0.0
var _apparition := 0.0
var _vert := Vector3.ZERO                # au-dessus d'une courbe : direction du retour
var _nez := 0.0                          # assiette de la planche
var _t := 0.0

var _planche: Node3D
var _vehicule: Node3D
var _veh_classe := ""
var _roues: Array[Node3D] = []
var _etincelles := 0.0
var _wheelie_t := 0.0
var _turbo_t := 0.0


func _est_moto() -> bool:
	return _veh_classe in ["ingenieur", "hors_la_loi"]


func _est_frigo() -> bool:
	return _veh_classe == "floriste"


func _est_train() -> bool:
	return _veh_classe == "conducteur"


func _est_face() -> bool:
	return _veh_classe in ["ingenieur", "hors_la_loi", "conducteur", "policier", "medecin", "pilote"]


func _flammes_roues_train() -> void:
	var cote := Vector3.UP.cross(_av()).normalized()
	for sx: float in [-0.38, 0.38]:
		var p: Vector3 = h.global_position + cote * sx + h.grav.y * 0.14 - _av() * 0.35
		Vfx.gerbe(h.get_parent(), p, "boule", 10, 0.42, Color(1.0, 0.46, 0.08))
		Vfx.gerbe(h.get_parent(), p, "etincelles", 10, 0.55, Color(1.0, 0.88, 0.3))


func _ready() -> void:
	top_level = true
	_planche = (load("res://assets/arsenal/skate/skate.glb") as PackedScene).instantiate()
	add_child(_planche)
	Toon.appliquer(_planche, 0.008, false)
	for i in 4:
		_roues.append(_planche.find_child("roue_%d" % i, true, false))
	visible = false


func _equiper_vehicule(cl: String) -> void:
	if _veh_classe == cl:
		return
	_veh_classe = cl
	if is_instance_valid(_vehicule):
		_vehicule.queue_free()
		_vehicule = null
	_planche.visible = false
	var n := Node3D.new()
	add_child(n)
	_vehicule = n
	match cl:
		"conducteur":
			var tr: Node3D = (load("res://assets/monde/bb26000_corail.glb") as PackedScene).instantiate()
			tr.scale = Vector3.ONE * 0.20
			tr.position = Vector3(0, -0.02, 0.55)
			Toon.appliquer(tr, 0.008, false)
			n.add_child(tr)
		"ingenieur":
			var ve: Node3D = (load("res://assets/monde/vehicule_vespa.glb") as PackedScene).instantiate()
			ve.scale = Vector3.ONE * 1.08
			ve.position = Vector3(0, 0.0, 0.22)
			Toon.appliquer(ve, 0.008, false)
			n.add_child(ve)
		"hors_la_loi":
			var mo: Node3D = (load("res://assets/monde/vehicule_moto.glb") as PackedScene).instantiate()
			mo.scale = Vector3.ONE * 1.05
			mo.position = Vector3(0, 0.0, 0.20)
			Toon.appliquer(mo, 0.008, false)
			n.add_child(mo)
		"magicien":
			_planche.visible = true
			_anneau_veh(n, Color(0.68, 0.35, 1.0), 0.58, 0.06)
			_anneau_veh(n, Color(1.0, 0.85, 0.35), 0.38, 0.04)
		"furry":
			_planche.visible = true
			_anneau_veh(n, Color(1.0, 0.35, 0.65), 0.55, 0.06)
			for sx in [-0.16, 0.16]:
				_boite_veh(n, Vector3(0.11, 0.16, 0.06), Vector3(sx, 0.22, 0.44), Color(1.0, 0.35, 0.65), true)
		"scientifique":
			var hb: Node3D = (load("res://assets/monde/vehicule_hoverboard.glb") as PackedScene).instantiate()
			Toon.appliquer(hb, 0.008, false)
			n.add_child(hb)
			_anneau_veh(n, Color(0.32, 0.88, 1.0), 0.44, 0.05)
		"policier":
			var gy: Node3D = (load("res://assets/monde/vehicule_gyropode.glb") as PackedScene).instantiate()
			Toon.appliquer(gy, 0.008, false)
			n.add_child(gy)
		"samourai":
			var nu: Node3D = (load("res://assets/monde/vehicule_nuage.glb") as PackedScene).instantiate()
			Toon.appliquer(nu, 0.008, false)
			n.add_child(nu)
		"pilote":
			var jt: Node3D = (load("res://assets/monde/vehicule_jet.glb") as PackedScene).instantiate()
			Toon.appliquer(jt, 0.008, false)
			n.add_child(jt)
		"medecin":
			var br: Node3D = (load("res://assets/monde/vehicule_brancard.glb") as PackedScene).instantiate()
			Toon.appliquer(br, 0.008, false)
			n.add_child(br)
		"floriste":
			var fr: Node3D = (load("res://assets/monde/vehicule_frigo.glb") as PackedScene).instantiate()
			fr.scale = Vector3.ONE * 1.0
			fr.position = Vector3(0, 0.0, 0.0)
			Toon.appliquer(fr, 0.008, false)
			n.add_child(fr)
		_:
			_planche.visible = true
			if Specialites.LISTE.has(cl):
				_anneau_veh(n, Specialites.LISTE[cl].couleur, 0.44, 0.05)


func _boite_veh(p: Node3D, taille: Vector3, pos: Vector3, col: Color, lumineux: bool) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = taille
	mi.mesh = bm
	mi.position = pos
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	if lumineux:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 2.2
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)


func _anneau_veh(p: Node3D, col: Color, rayon: float, y: float) -> void:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = rayon * 0.86
	tm.outer_radius = rayon
	mi.mesh = tm
	mi.position = Vector3(0, y, 0)
	mi.material_override = Vfx.mat_lumiere(col, 2.2)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)


func basculer() -> void:
	if sur:
		descendre()
	elif not h.nage and not h.pique:
		monter()


func monter() -> void:
	_equiper_vehicule(h.classe)
	sur = true
	visible = true
	etat = "sol" if h.au_sol else "air"
	var v := Vector3(h.velocity.x, 0, h.velocity.z)
	cap = atan2(v.x, v.z) if v.length() > 2.0 else h._cap
	vit = v.length()
	vrille = 0.0
	_air_t = 0.0
	_n = Vector3.UP
	_apparition = 0.35
	_fig = []
	_chute_t = 0.0
	h.glisse = false
	h._dash_t = 0.0
	h._couper_reacteur()
	h.floor_max_angle = deg_to_rad(80.0)
	h.floor_snap_length = 0.6
	h.impact(0.3)
	Bruits.jouer(h, "os", h.global_position, 1.6, -6.0)
	Vfx.gerbe(h.get_parent(), h.global_position + h.grav.y * 0.15, "magie", 14, 0.7, Color(0.4, 0.55, 1.0))


func descendre() -> void:
	if not sur:
		return
	_encaisser()
	sur = false
	visible = false
	etat = "sol"
	h.floor_max_angle = deg_to_rad(50.0)
	h.floor_snap_length = 0.4
	h.modele.position = Vector3(0, 0.07, 0)
	h.modele.rotation = Vector3(0, h.modele.rotation.y, 0)
	h._cap = cap
	Vfx.gerbe(h.get_parent(), h.global_position + h.grav.y * 0.15, "magie", 10, 0.6, Color(0.6, 0.4, 1.0))


func _av() -> Vector3:
	return Vector3(sin(cap), 0, cos(cap))


# ---------------------------------------------------------------- physique (à la place de celle du héros)

func physique(dt: float, souhait: Vector3, brut: Vector2, appui_saut: bool, tenu_saut: bool, appui_dash: bool, tenu_c: bool) -> void:
	_t += dt
	_barre_libre = maxf(_barre_libre - dt, 0.0)
	_mur_libre = maxf(_mur_libre - dt, 0.0)
	_apparition = maxf(_apparition - dt, 0.0)
	_wheelie_t = maxf(_wheelie_t - dt, 0.0)
	_turbo_t = maxf(_turbo_t - dt, 0.0)
	dernier_t = maxf(dernier_t - dt, 0.0)
	if _est_train() and _turbo_t > 0.0 and fmod(_t, 0.07) < dt:
		_flammes_roues_train()
	if _est_frigo() and etat == "sol" and vit > 1.2:
		var cadence := clampf(0.11 - vit * 0.0022, 0.032, 0.11)
		if fmod(_t, cadence) < dt:
			var av_f := _av()
			var cote_f := Vector3.UP.cross(av_f).normalized()
			var nb_et := int(clampf(3.0 + vit * 0.22, 3.0, 10.0))
			for sx: float in [-0.36, 0.36]:
				var pt_f: Vector3 = h.global_position + cote_f * sx - av_f * 0.45 + h.grav.y * 0.04
				Vfx.gerbe(h.get_parent(), pt_f, "etincelles", nb_et, 0.48 + vit * 0.02, Color(1.0, 0.56, 0.10))
			if fmod(_t, 0.24) < dt:
				Vfx.gerbe(h.get_parent(), h.global_position - av_f * 0.85 + h.grav.y * 0.16, "fumee", 2, 0.45, Color(0.75, 0.90, 1.0))
	match etat:
		"sol":
			_au_sol(dt, souhait, brut, appui_saut, tenu_saut, appui_dash, tenu_c)
		"air":
			_en_l_air(dt, souhait, brut, appui_saut, appui_dash, tenu_c)
		"barre":
			_sur_barre(dt, appui_saut)
		"chute":
			_au_tapis(dt)
	if etat != "barre":
		var avant := h.velocity
		h.bouger()
		_apres_glisse(avant)
	h.au_sol = etat == "sol" or etat == "barre"
	h._cap = cap if h._regard_t <= 0.0 and h._geste == "" else h._cap
	_sons(dt)


func _au_sol(dt: float, souhait: Vector3, brut: Vector2, appui_saut: bool, tenu_saut: bool, appui_dash: bool, tenu_c: bool) -> void:
	var av := _av()
	var pente := av.slide(_n)
	pente = pente.normalized() if pente.length() > 0.01 else av
	# la pente fait tout : on accélère en descente, on ralentit en montée
	vit += -pente.y * PESANTEUR * (1.0 if tenu_c else 0.85) * dt
	_frein = move_toward(_frein, 0.0, dt * 5.0)
	_pousse_t = maxf(_pousse_t - dt, 0.0)
	var vise := 0.0
	if souhait.length() > 0.1 and _manual <= 0.0:
		var ang := av.signed_angle_to(souhait.normalized(), Vector3.UP)
		if absf(ang) > 2.1 and vit > 2.5:
			# demande opposée : il met la planche en travers
			vit = move_toward(vit, 0.0, 26.0 * dt)
			_frein = minf(_frein + dt * 12.0, 1.0)
			if fmod(_t, 0.08) < dt:
				Vfx.gerbe(h.get_parent(), h.global_position + h.grav.y * 0.08, "poussiere", 4, 0.6)
		else:
			var rapide := lerpf(4.2, 1.7, clampf(vit / 28.0, 0.0, 1.0)) if vit > 2.5 else 9.0
			vise = clampf(ang * 1.6, -1.0, 1.0)
			cap += clampf(ang, -rapide * dt, rapide * dt)
			var vp := POUSSE * h.mult_vitesse * (h.combat.facteur_vitesse() if h.combat else 1.0)
			if (not tenu_c or vit < 6.0) and vit < vp and absf(ang) < 1.4 and _plie <= 0.0:
				if _pousse_t <= 0.0:
					_pousse_t = 0.62
					Bruits.jouer(h, "pas", h.global_position, 1.3, 2.0)
				# chaque poussée donne un élan au moment où le pied chasse le sol
				vit = minf(vit + (17.0 if _pousse_t < 0.45 and _pousse_t > 0.2 else 4.0) * dt, vp)
	_penche = lerpf(_penche, vise * clampf(vit / 14.0, 0.0, 1.0), 1.0 - exp(-dt * 7.0))
	vit -= signf(vit) * minf(absf(vit), (0.7 + 0.0042 * vit * vit * (0.45 if tenu_c else 1.0)) * dt)
	if vit < -0.4:
		# il redescend en arrière : la planche repart dans l'autre sens
		vit = -vit
		cap += PI
		switch = not switch
	vit = minf(vit, vmax)
	if appui_dash and h.dash_charges >= 1.0:
		h.dash_charges -= 1.0
		vit = maxf(vit + 8.0, 21.0 * h.mult_vitesse)
		_pousse_t = 0.0 if _est_face() else 0.5
		h.secouer(0.12)
		h.impact(0.2)
		Bruits.jouer(h, "dash", h.global_position)
		if h.combat:
			h.combat.a_dashe()
		if _est_moto():
			_wheelie_t = 0.75
			_ajouter("Wheelie !", 140)
			Vfx.gerbe(h.get_parent(), h.global_position - _av() * 0.7 + h.grav.y * 0.15, "fumee", 14, 0.65)
			Vfx.gerbe(h.get_parent(), h.global_position - _av() * 0.7 + h.grav.y * 0.15, "etincelles", 14, 0.7, Color(1.0, 0.65, 0.2))
			# Hors-la-loi sur sa moto : tire une onde d'argent devant lui en wheelie !
			if _veh_classe == "hors_la_loi" and h.combat and h.combat.sorts:
				h.combat.sorts.souffle(h.global_position + _av() * 4.5, 4.0, 9.0, 28.0, false, 0.4, true)
		elif _est_frigo():
			_turbo_t = 0.65
			_ajouter("Frigo-Glissade !", 160)
			var cote_d := Vector3.UP.cross(_av()).normalized()
			for sx: float in [-0.4, 0.4]:
				var pe: Vector3 = h.global_position + cote_d * sx - _av() * 0.55 + h.grav.y * 0.08
				Vfx.gerbe(h.get_parent(), pe, "etincelles", 22, 0.95, Color(1.0, 0.56, 0.10))
			Vfx.gerbe(h.get_parent(), h.global_position + _av() * 0.4 + h.grav.y * 0.5, "magie", 18, 0.85, Color(1.0, 0.58, 0.78))
			Bruits.jouer(h, "crisse", h.global_position, 0.95, 2.0)
			if h.combat and h.combat.sorts:
				h.combat.sorts.souffle(h.global_position + _av() * 3.2, 4.8, 13.0, 36.0, false, 0.45, true)
		elif _est_train():
			_turbo_t = 0.7
			_ajouter("Turbo Corail", 150)
			_flammes_roues_train()
			Bruits.jouer(h, "sonnette", h.global_position, 0.9, 3.0)
			# Mini BB-26000 : bouscule et renverse les monstres sur la voie !
			if h.combat and h.combat.sorts:
				h.combat.sorts.souffle(h.global_position + _av() * 3.0, 4.5, 16.0, 34.0, false, 0.5, true)
		elif _veh_classe == "scientifique":
			_turbo_t = 0.6
			_ajouter("Arc Plasma", 140)
			Vfx.gerbe(h.get_parent(), h.global_position - _av() * 0.6 + h.grav.y * 0.2, "boule", 16, 0.55, Color(0.32, 0.9, 1.0))
			if h.combat and h.combat.sorts:
				h.combat.sorts.souffle(h.global_position, 5.0, 8.0, 26.0, false, 0.3, true)
		elif _veh_classe == "samourai":
			_turbo_t = 0.6
			_ajouter("Coupe-Vent", 140)
			Vfx.onde(h.get_parent(), h.global_position + h.grav.y * 0.3, Color(1.0, 0.25, 0.35), 5.0, 0.35)
			if h.combat and h.combat.sorts:
				h.combat.sorts.souffle(h.global_position + _av() * 4.0, 4.5, 10.0, 30.0, false, 0.4, true)
		elif _veh_classe == "magicien":
			_turbo_t = 0.55
			_ajouter("Élan Arcanique", 140)
			Vfx.onde(h.get_parent(), h.global_position + h.grav.y * 0.2, Color(0.68, 0.35, 1.0), 5.5, 0.4)
			if h.combat and h.combat.sorts:
				h.combat.sorts.souffle(h.global_position, 5.2, 11.0, 22.0, false, 0.5, true)
		elif _veh_classe == "furry":
			_turbo_t = 0.55
			_ajouter("Bond Néon", 140)
			h.velocity.y = maxf(h.velocity.y, 7.5)
			Vfx.gerbe(h.get_parent(), h.global_position + h.grav.y * 0.2, "magie", 20, 0.85, Color(1.0, 0.35, 0.65))
		elif _veh_classe == "medecin":
			_turbo_t = 0.6
			_ajouter("Code Rouge (+PV)", 130)
			Vfx.gerbe(h.get_parent(), h.global_position + h.grav.y * 0.3, "magie", 18, 0.7, Color(1.0, 0.2, 0.2))
			if h.combat:
				h.combat.soigner(h.combat.pv_max * 0.05)
		else:
			var c_sk := Color(Specialites.LISTE[_veh_classe].couleur) if Specialites.LISTE.has(_veh_classe) else Color(0.4, 0.55, 1.0)
			Vfx.gerbe(h.get_parent(), h.global_position + h.grav.y * 0.1, "magie", 22, 0.8, c_sk)
	# manual : le combo vit tant que l'équilibre tient
	if _manual > 0.0:
		_manual -= dt
		points += 90.0 * dt
		combo_t = 0.7
		if brut.y > -0.3 or vit < 2.0:
			_manual = 0.0
		elif _manual <= 0.0:
			_tomber()
			return
	if combo_t > 0.0 and _manual <= 0.0:
		combo_t -= dt
		if combo_t <= 0.0:
			_encaisser()
	# lancé dans la ville du dessous, il décolle au sommet des rues au lieu d'y rester collé
	var libre := h.dessous and vit > 15.0 and not colle and _crete(pente * vit)
	h.floor_snap_length = 0.05 if libre else 0.6 + vit * 0.012
	h.velocity = pente * vit
	h.velocity.y -= 0.0 if libre else 1.5
	if appui_saut:
		_plie = maxf(_plie, 0.02)
	if _plie > 0.0:
		if tenu_saut:
			_plie = minf(_plie + dt, 0.45)
		else:
			_ollie(6.8 + 5.2 * minf(_plie / 0.38, 1.0))


func _ollie(force: float) -> void:
	h.velocity = _av().slide(_n).normalized() * vit
	h.velocity.y = maxf(h.velocity.y, 0.0) * 0.6 + force * h.mult_saut
	_manual = 0.0
	_decoller()
	_nez = 0.75
	h.impact(0.35)
	Bruits.jouer(h, "os", h.global_position, 1.9, -5.0)
	Vfx.gerbe(h.get_parent(), h.global_position + h.grav.y * 0.1, "poussiere", 6, 0.5)


func _decoller() -> void:
	etat = "air"
	_vert = Vector3.ZERO
	_air_t = 0.0
	_plie = 0.0
	vrille = 0.0
	_fig = []
	_fig_t = 0.0
	_grab = ""
	_pousse_t = 0.0
	_frein = 0.0


func _direction(brut: Vector2) -> String:
	if brut.length() < 0.4:
		return "neutre"
	if absf(brut.x) > absf(brut.y):
		return "droite" if brut.x > 0.0 else "gauche"
	return "avant" if brut.y > 0.0 else "arriere"


func _en_l_air(dt: float, souhait: Vector3, brut: Vector2, appui_saut: bool, appui_dash: bool, tenu_c: bool) -> void:
	_air_t += dt
	h.velocity.y -= PESANTEUR * dt
	if _vert == Vector3.ZERO:
		h.velocity += souhait * 5.0 * dt
	if absf(brut.x) > 0.3 and _fig.is_empty():
		vrille -= brut.x * 7.4 * dt
	if not _fig.is_empty():
		_fig_t += dt
		if appui_dash and not _double and _fig[0] in ["Kickflip", "Heelflip"] and _fig_t < _fig[2] * 0.7:
			_fig = FIGURES.double                  # deuxième pression en plein flip : 360 Flip
			_double = true
		if _fig_t >= _fig[2]:
			_ajouter(_fig[0], _fig[1])
			_fig = []
	elif appui_dash:
		if _est_moto():
			_wheelie_t = 0.7
			_ajouter("Gros Wheelie", 180)
			Vfx.gerbe(h.get_parent(), h.global_position - _av() * 0.7 + h.grav.y * 0.15, "etincelles", 16, 0.7, Color(1.0, 0.65, 0.2))
			Bruits.jouer(h, "dash", h.global_position, 1.1)
		elif _est_train():
			_turbo_t = 0.65
			vit = maxf(vit + 6.0, 20.0)
			_ajouter("Turbo Rail", 180)
			_flammes_roues_train()
			Bruits.jouer(h, "sonnette", h.global_position, 1.0, 2.0)
		elif _veh_classe in ["policier", "medecin"]:
			_turbo_t = 0.55
			_ajouter("Saut Turbo", 150)
			Bruits.jouer(h, "dash", h.global_position, 1.2)
		else:
			_fig = FIGURES[_direction(brut)]
			_fig_t = 0.0
			_double = false
			_grab = ""
			Bruits.jouer(h, "lame", h.global_position, 1.5, -6.0)
	elif tenu_c and _air_t > 0.22:
		if _grab == "":
			_grab = GRABS[_direction(brut)]
			_ajouter(_grab, 60)
		points += 160.0 * dt
	else:
		_grab = ""
	if appui_saut and _mur_libre <= 0.0:
		var m := h._sonder_mur()
		if m != Vector3.ZERO:
			var v := Vector3(h.velocity.x, 0, h.velocity.z).bounce(m)
			v = v if v.length() > 7.0 else m * 8.0
			h.velocity = Vector3(v.x, 10.0, v.z)
			_mur_libre = 0.35
			vrille = 0.0
			cap = atan2(v.x, v.z)
			_ajouter("Wallie", 180)
			h.impact(-0.3)
			Bruits.jouer(h, "os", h.global_position, 1.5, -4.0)
	if _barre_libre <= 0.0 and h.velocity.y < 3.5:
		_chercher_barre(brut)


## Vrai au sommet d'une vraie bosse : là où l'élan l'emmène, le sol s'est dérobé d'au moins un mètre
func _crete(v: Vector3) -> bool:
	var t := 0.32
	var la := h.global_position + h.grav * (v * t + Vector3.DOWN * PESANTEUR * 0.5 * t * t)
	var q := PhysicsRayQueryParameters3D.create(la + h.grav.y * 1.5, la - h.grav.y * 1.0, 1)
	return h.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Sur une route de skate : posé exactement sur sa surface, sans crête ni accroc ; au bord d'un vide, l'envol est calculé
func _suivre_route() -> bool:
	var q := route.sous_la_planche(h.global_position, vit)
	if q.is_empty():
		return false
	h.global_position = q[0]
	var inv := h.grav.transposed()
	_n = _n.lerp(inv * (q[1] as Vector3), 0.5).normalized()
	if q[2] != Vector3.ZERO:
		h.velocity = inv * (q[2] as Vector3)
		vit = Vector2(h.velocity.x, h.velocity.z).length()
		_decoller()
	return true


func _apres_glisse(avant: Vector3) -> void:
	if colle and etat == "sol" and route and _suivre_route():
		return
	var sol := h.is_on_floor()
	if sol:
		_n = _n.lerp(h.n_sol(), 0.6).normalized() if etat == "sol" else h.n_sol()
	if etat == "sol":
		if not sol:
			# petite bosse : on reste collé ; vraie rampe : on s'envole avec l'élan de la pente
			var d := h._haut_du_sol()
			if _n.y > 0.7 and d < 0.5 + vit * 0.02 and not _crete(avant):
				# creux, joint, plaque ou trottoir : il reste sur ses roues
				h.move_and_collide(-h.grav.y * d)
				return
			if d > 0.35 or avant.y > 3.0:
				h.velocity = _av().slide(_n).normalized() * vit
				_decoller()
				if _n.y < 0.6 and h.velocity.y > 1.0:
					# sortie de courbe verticale : on monte droit et on retombe dans la courbe
					var dedans := Vector3(_n.x, 0, _n.z).normalized()
					h.velocity = Vector3.UP * h.velocity.length() * 0.95 + dedans * 0.9
					_vert = dedans
			return
		# un mur ou un arbre : on perd la vitesse perdue par le choc
		var reel := h.velocity.length()
		var prevu := avant.length()
		var face := h.n_mur() if h.is_on_wall() else Vector3.ZERO
		if prevu > 5.0 and reel < prevu * 0.5 and face != Vector3.ZERO and face.y < 0.15 and _n.y > 0.8:
			if prevu > 17.0:
				_tomber()
			else:
				vit = reel * 0.6
				h.impact(-0.3)
				Bruits.jouer(h, "choc", h.global_position, 1.2, -6.0)
	elif etat == "air" and sol and h.velocity.y <= 0.5:
		_reposer(avant)


func _reposer(avant: Vector3) -> void:
	# il faut avoir fini sa figure, et la planche dans l'axe (droite ou inversée)
	var demi := roundf(vrille / PI)
	var ecart := absf(vrille - demi * PI)
	if (not _fig.is_empty() and _fig_t < _fig[2] * 0.72) or ecart > 0.95:
		etat = "sol"
		_tomber()
		return
	if not _fig.is_empty():
		_ajouter(_fig[0], _fig[1])
		_fig = []
	if absf(demi) >= 1.0:
		_ajouter(str(int(absf(demi)) * 180), int(80 * absf(demi) * absf(demi)))
		if int(absf(demi)) % 2 == 1:
			switch = not switch
	if _air_t > 1.5 and not noms.is_empty():
		_ajouter("Grand saut", int(120 * _air_t))
	vrille = 0.0
	_grab = ""
	etat = "sol"
	_n = h.n_sol()
	# la chute dans le sens de la pente devient de la vitesse
	var plan := avant.slide(_n)
	if _vert != Vector3.ZERO:
		cap = atan2(_vert.x, _vert.z)
		if int(absf(demi)) % 2 == 0:
			switch = not switch                # sans demi-tour, il redescend en arrière
	elif Vector2(avant.x, avant.z).length() > 1.5:
		cap = atan2(avant.x, avant.z)
	_vert = Vector3.ZERO
	vit = clampf(plan.dot(_av().slide(_n).normalized()), 0.0, vmax)
	_nez = 0.0
	h.impact(-minf(0.45, -avant.y * 0.022))
	h._atterri = clampf(-avant.y / 20.0, 0.2, 1.0)
	Bruits.jouer(h, "os", h.global_position, 1.3, -3.0)
	Vfx.gerbe(h.get_parent(), h.global_position + h.grav.y * 0.08, "poussiere", 8, 0.7)
	if _est_frigo():
		# Atterrissage ultra lourd du frigo en métal : pluie d'étincelles + onde !
		h.secouer(0.28)
		Bruits.jouer(h, "crisse", h.global_position, 0.85, 3.0)
		Vfx.gerbe(h.get_parent(), h.global_position + h.grav.y * 0.08, "etincelles", 32, 1.15, Color(1.0, 0.56, 0.10))
		Vfx.onde(h.get_parent(), h.global_position + h.grav.y * 0.12, Color(1.0, 0.76, 0.35), 4.2, 0.35)
	if not noms.is_empty():
		combo_t = 0.9
		vit = minf(vit + 1.5, vmax)               # une figure propre relance
		if h.force_entree.y + (Touches.marche().y if h.actif else 0.0) < -0.3 and vit > 3.0:
			_ajouter("Manual", 60)
			_manual = 2.6


# ---------------------------------------------------------------- barres

func _chercher_barre(brut: Vector2) -> void:
	var o := h.global_position
	var inv := h.grav.transposed()
	for r in rails:
		if (r[0] as Vector3).distance_squared_to(o) > 900.0:
			continue
		# tout se compare dans le repère de la pesanteur du héros
		var p := Vector3.ZERO
		var a: Vector3 = inv * ((r[0] as Vector3) - o)
		var b: Vector3 = inv * ((r[1] as Vector3) - o)
		var ab := b - a
		var u := (p - a).dot(ab) / ab.length_squared()
		if u < 0.0 or u > 1.0:
			continue
		var q := a + ab * u
		var dy := p.y - q.y
		if dy < -0.55 or dy > 0.45 or Vector2(p.x - q.x, p.z - q.z).length() > 0.85:
			continue
		var d := ab.normalized()
		var v := Vector3(h.velocity.x, 0, h.velocity.z)
		if v.length() > 2.0 and absf(v.normalized().dot(d)) < 0.35:
			continue
		_barre = [r[0], r[1]]
		_barre_sens = 1.0 if h.velocity.dot(d) >= 0.0 else -1.0
		_barre_s = u * ab.length()
		vit = maxf(v.length(), 8.0)
		if not _fig.is_empty() and _fig_t > _fig[2] * 0.6:
			_ajouter(_fig[0], _fig[1])
		_fig = []
		var demi := roundf(vrille / PI)
		if absf(demi) >= 1.0:
			_ajouter(str(int(absf(demi)) * 180), int(80 * absf(demi) * absf(demi)))
		var travers := absf(vrille - demi * PI) > 0.6 or absf(brut.x) > 0.5
		_barre_nom = "Boardslide" if travers else ("Nosegrind" if brut.y > 0.4 and _air_t > 0.45 else ("5-0" if brut.y < -0.4 else "50-50"))
		vrille = 0.0
		_grab = ""
		cap = atan2(d.x * _barre_sens, d.z * _barre_sens)
		_ajouter(_barre_nom, 150)
		etat = "barre"
		_nez = 0.0
		h.secouer(0.1)
		Bruits.jouer(h, "lame", o, 0.8, 0.0)
		return


func _sur_barre(dt: float, appui_saut: bool) -> void:
	var a: Vector3 = _barre[0]
	var ab: Vector3 = _barre[1] - a
	var L := ab.length()
	var d := h.grav.transposed() * (ab / L) * _barre_sens
	vit = clampf(vit - d.y * PESANTEUR * dt - 0.8 * dt, 5.0, vmax)
	_barre_s += _barre_sens * vit * dt
	points += 220.0 * dt
	combo_t = 0.9
	h.velocity = d * vit
	h.global_position = a + ab / L * clampf(_barre_s, 0.0, L)
	_n = Vector3.UP
	_etincelles -= dt
	if _etincelles <= 0.0:
		_etincelles = 0.05
		Vfx.gerbe(h.get_parent(), h.global_position, "etincelles", 5, 0.6, Color(0.6, 0.75, 1.0))
	var fini := _barre_s < 0.0 or _barre_s > L
	if fini:
		# une autre barre dans le prolongement ?
		for r in rails:
			for k in 2:
				if (r[k] as Vector3).distance_to(h.global_position) > 0.5 or r == _barre:
					continue
				var dr: Vector3 = h.grav.transposed() * ((r[1 - k] as Vector3) - (r[k] as Vector3))
				if dr.normalized().dot(d) > 0.5:
					_barre = [r[0], r[1]]
					_barre_sens = 1.0 if k == 0 else -1.0
					_barre_s = 0.0 if k == 0 else (r[1] - r[0]).length()
					cap = atan2(dr.x, dr.z)
					return
	if appui_saut or fini:
		_decoller()
		_barre_libre = 0.35
		h.velocity = d * vit + Vector3.UP * (9.0 * h.mult_saut if appui_saut else 2.5)
		_nez = 0.6 if appui_saut else 0.0


# ---------------------------------------------------------------- combo

func _ajouter(nom: String, pts: float) -> void:
	# répéter la même figure rapporte de moins en moins
	var deja := noms.count(nom)
	noms.append(nom)
	points += pts / (1.0 + deja)
	combo_t = 0.9
	if h.combat:
		h.combat.mana = minf(h.combat.mana_max, h.combat.mana + 1.5)


func multiplicateur() -> int:
	return maxi(noms.size(), 1)


func score() -> int:
	return int(points) * multiplicateur()


func _encaisser() -> void:
	if noms.is_empty():
		return
	dernier = score()
	dernier_t = 2.2
	record = maxi(record, dernier)
	combo_encaisse.emit(dernier, noms.duplicate())
	if h.combat:
		# un beau combo nourrit aussi le héros : du mana et un peu d'expérience
		h.combat.mana = minf(h.combat.mana_max, h.combat.mana + minf(dernier / 60.0, h.combat.mana_max * 0.5))
		h.combat.gagner_xp(minf(sqrt(float(dernier)) * 0.35, 40.0))
	if dernier >= 2500:
		Bruits.jouer(h, "gemme", h.global_position, 1.0, 4.0)
	noms.clear()
	points = 0.0
	combo_t = 0.0


func _tomber() -> void:
	if not noms.is_empty():
		combo_perdu.emit()
	noms.clear()
	points = 0.0
	combo_t = 0.0
	_manual = 0.0
	_plie = 0.0
	_fig = []
	_grab = ""
	vrille = 0.0
	etat = "chute"
	_chute_t = 0.95
	vit = minf(vit, 16.0) * 0.6
	h.secouer(0.35)
	h.impact(-0.5)
	Bruits.jouer(h, "choc", h.global_position, 1.0, -2.0)
	Vfx.gerbe(h.get_parent(), h.global_position + h.grav.y * 0.2, "poussiere", 22, 1.1)


## Il roule par terre, puis remonte aussitôt sur sa planche
func _au_tapis(dt: float) -> void:
	_chute_t -= dt
	vit = move_toward(vit, 0.0, 9.0 * dt)
	h.velocity = Vector3(sin(cap) * vit, h.velocity.y - PESANTEUR * dt, cos(cap) * vit)
	if _chute_t <= 0.0:
		etat = "sol" if h.is_on_floor() else "air"
		_apparition = 0.3
		_air_t = 0.0
		_n = Vector3.UP


func _sons(dt: float) -> void:
	_son_t -= dt
	if _son_t > 0.0:
		return
	if etat == "sol" and vit > 2.0:
		_son_t = 0.26 if _est_frigo() else 0.3
		if _est_frigo():
			Bruits.jouer(h, "crisse", h.global_position, 0.85 + minf(vit * 0.015, 0.4), -13.0 + minf(vit * 0.28, 7.0))
		else:
			Bruits.jouer(h, "roule", h.global_position, 1.5 + vit * 0.03, -17.0 + minf(vit * 0.35, 9.0))
	elif etat == "barre":
		_son_t = 0.18
		Bruits.jouer(h, "crisse", h.global_position, 1.7, -8.0)
	if etat == "sol" and _frein > 0.4:
		Bruits.jouer(h, "crisse", h.global_position, 1.1, -8.0)


# ---------------------------------------------------------------- posture et planche

## Os du héros : adapté au véhicule (assis au guidon sur Vespa/Moto, fier sur BB-26000, de profil sur skate)
func poser(dt: float) -> void:
	if _est_moto():
		var cabre := sin(clampf(_wheelie_t / 0.75, 0.0, 1.0) * PI)
		h._p("hanches", Vector3(-0.18 - 0.22 * cabre, 0, 0))
		h._p("torse", Vector3(0.28 - 0.35 * cabre, 0, _penche * -0.25))
		h._p("tete", Vector3(-0.15 + 0.15 * cabre, _penche * 0.25, 0))
		for k in ["g", "d"]:
			var s := 1.0 if k == "g" else -1.0
			h._p("cuisse_" + k, Vector3(-1.25, 0, s * 0.24))
			h._p("jambe_" + k, Vector3(1.35, 0, 0))
			h._p("pied_" + k, Vector3(-0.2, 0, 0))
			h._p("bras_" + k, Vector3(-1.12 - 0.18 * cabre, 0, s * -0.14))
			h._p("avbras_" + k, Vector3(-0.45, 0, 0))
		h._p("echarpe", Vector3(-minf(vit * 0.06, 1.35) + sin(_t * 14.0) * 0.14, 0, 0))
		h._bassin_cible = -0.34
		h._incliner_arme(-1.0)
		return
	if _est_train():
		var t_boost := sin(clampf(_turbo_t / 0.7, 0.0, 1.0) * PI)
		h._p("hanches", Vector3(0.05, 0, 0))
		h._p("torse", Vector3(0.14 - 0.18 * t_boost, 0, _penche * -0.2))
		h._p("tete", Vector3(-0.08, _penche * 0.2, 0))
		for k in ["g", "d"]:
			var s := 1.0 if k == "g" else -1.0
			h._p("cuisse_" + k, Vector3(-0.25, 0, s * 0.18))
			h._p("jambe_" + k, Vector3(0.42, 0, 0))
			h._p("pied_" + k, Vector3(-0.17, 0, 0))
		h._p("bras_g", Vector3(-0.35, 0, -0.35))
		h._p("avbras_g", Vector3(-0.6, 0, 0))
		h._p("bras_d", Vector3(-0.55 - 1.9 * t_boost, 0, 0.25))
		h._p("avbras_d", Vector3(-0.4 * (1.0 - t_boost), 0, 0))
		h._p("echarpe", Vector3(-minf(vit * 0.07, 1.45) + sin(_t * 16.0) * 0.15, 0, 0))
		h._bassin_cible = -0.06
		h._incliner_arme(-1.0)
		return
	if _veh_classe == "policier":
		h._p("hanches", Vector3(0.06, 0, 0))
		h._p("torse", Vector3(0.18, 0, _penche * -0.2))
		h._p("tete", Vector3(-0.1, _penche * 0.2, 0))
		for k in ["g", "d"]:
			var s := 1.0 if k == "g" else -1.0
			h._p("cuisse_" + k, Vector3(-0.18, 0, s * 0.12))
			h._p("jambe_" + k, Vector3(0.32, 0, 0))
			h._p("pied_" + k, Vector3(-0.14, 0, 0))
			h._p("bras_" + k, Vector3(-0.95, 0, s * -0.15))
			h._p("avbras_" + k, Vector3(-0.55, 0, 0))
		h._bassin_cible = -0.04
		h._incliner_arme(-1.0)
		return
	if _veh_classe == "medecin":
		# posture accroupie aérodynamique sur le brancard turbo
		h._p("hanches", Vector3(0.32, 0, 0))
		h._p("torse", Vector3(0.68, 0, _penche * -0.3))
		h._p("tete", Vector3(-0.55, _penche * 0.25, 0))
		for k in ["g", "d"]:
			var s := 1.0 if k == "g" else -1.0
			h._p("cuisse_" + k, Vector3(-1.35, 0, s * 0.18))
			h._p("jambe_" + k, Vector3(1.65, 0, 0))
			h._p("pied_" + k, Vector3(-0.35, 0, 0))
			h._p("bras_" + k, Vector3(-1.25, 0, s * -0.22))
			h._p("avbras_" + k, Vector3(-0.4, 0, 0))
		h._bassin_cible = -0.38
		h._incliner_arme(-1.0)
		return
	if _veh_classe == "pilote":
		# posture aile delta : penché en avant, bras écartés comme des ailes
		h._p("hanches", Vector3(0.18, 0, 0))
		h._p("torse", Vector3(0.52, 0, _penche * -0.45))
		h._p("tete", Vector3(-0.42, _penche * 0.3, 0))
		for k in ["g", "d"]:
			var s := 1.0 if k == "g" else -1.0
			h._p("cuisse_" + k, Vector3(-0.45, 0, s * 0.22))
			h._p("jambe_" + k, Vector3(0.75, 0, 0))
			h._p("pied_" + k, Vector3(-0.3, 0, 0))
			h._p("bras_" + k, Vector3(0.35, 0, s * -1.15))
			h._p("avbras_" + k, Vector3(-0.2, 0, 0))
		h._p("echarpe", Vector3(-1.35 + sin(_t * 16.0) * 0.15, 0, 0))
		h._bassin_cible = -0.16
		h._incliner_arme(-1.0)
		return
	var c := -1.0 if switch else 1.0               # +1 : pied gauche devant
	var av := "g" if c > 0.0 else "d"
	var ar := "d" if c > 0.0 else "g"
	var sa := 1.0 if av == "g" else -1.0           # côté de la jambe avant
	var plie := 0.32 + 0.06 * sin(_t * 3.0) + minf(_plie * 2.6, 1.0) * 0.75 + h._atterri * 0.5
	h._atterri = move_toward(h._atterri, 0.0, dt * 2.5)
	var torse := Vector3(0.18, sa * 0.35, 0)
	# bras bas et décalés : l'un devant, l'autre qui traîne, coudes cassés (jamais en croix)
	var bras_av := Vector3(-0.55 + sin(_t * 2.1) * 0.06, 0, sa * -0.3)
	var bras_ar := Vector3(0.45 - sin(_t * 2.1 + 0.8) * 0.06, 0, sa * 0.38)
	var avb := -0.8
	var bas := h._tenu_c() and etat == "sol"
	if bas:
		plie = 1.15
		torse.x = 0.75
		bras_av = Vector3(-1.0, 0, sa * -0.25)
		bras_ar = Vector3(0.7, 0, sa * 0.35)
	var ecarte := 0.3
	if etat == "air":
		# ollie : les genoux remontent sur la planche ; descente : jambes prêtes à amortir
		plie = lerpf(1.15, 0.45, smoothstep(0.1, 0.6, _air_t)) if h.velocity.y > -4.0 else 0.5
		bras_av = Vector3(-0.9, 0, sa * -0.55)
		bras_ar = Vector3(0.25, 0, sa * 0.75)
		avb = -0.6
		if not _fig.is_empty():
			plie = 1.25
			if _fig[5] != 0.0:
				plie = 1.6
				torse.x = 0.7
		if _grab != "":
			plie = 1.5
			torse = Vector3(1.15, sa * 0.2, sa * (0.3 if _grab == "Nosegrab" else (-0.3 if _grab == "Tailgrab" else 0.0)))
			bras_ar = Vector3(-0.55, 0, sa * 0.05)
			h._bassin_cible = -0.4
			bras_av = Vector3(0.4, 0, sa * -1.5)
			avb = -0.1
	elif etat == "barre":
		plie = 0.7
		torse.z = sin(_t * 5.0) * 0.1
		bras_av = Vector3(-0.5, 0, sa * (-0.7 + sin(_t * 6.0) * 0.25))
		bras_ar = Vector3(0.2, 0, sa * (0.9 + sin(_t * 6.0 + 1.0) * 0.25))
	elif _manual > 0.0:
		plie = 0.6
		torse.z = sa * -0.25
		bras_av = Vector3(-0.7, 0, sa * (-0.8 + sin(_t * 9.0) * 0.25))
		bras_ar = Vector3(0.3, 0, sa * (0.7 + sin(_t * 9.0) * 0.25))
	elif _frein > 0.2:
		plie = 0.85
		torse = Vector3(0.1, 0, sa * 0.3 * _frein)
		bras_av = Vector3(-0.8, 0, sa * -0.8)
		bras_ar = Vector3(0.3, 0, sa * 1.0)
	h._p("hanches", Vector3(0.05, 0, 0))
	h._p("torse", torse)
	h._p("tete", Vector3(-torse.x * 0.6 - 0.05, sa * 1.0, -torse.z * 0.7))
	h._p("cuisse_" + av, Vector3(-plie * 0.95, 0, sa * ecarte))
	h._p("cuisse_" + ar, Vector3(-plie * 0.95, 0, sa * -ecarte))
	for k in ["g", "d"]:
		h._p("jambe_" + k, Vector3(plie * 1.75, 0, 0))
		h._p("pied_" + k, Vector3(-plie * 0.75, 0, 0))
		h._p("avbras_" + k, Vector3(avb, 0, 0))
	h._p("bras_" + av, Vector3(bras_av.x, 0, -bras_av.z))
	h._p("bras_" + ar, Vector3(bras_ar.x, 0, -bras_ar.z))
	h._p("echarpe", Vector3(-minf(vit * 0.06, 1.3) + sin(_t * 13.0) * 0.12, 0, sin(_t * 8.0) * 0.15))
	h._bassin_cible = -0.27 * minf(plie, 1.4) - 0.02
	if _pousse_t > 0.0 and etat == "sol" and not bas:
		# la jambe arrière quitte la planche, chasse le sol et revient
		var u := 1.0 - _pousse_t / 0.62
		var k := sin(clampf(u, 0.0, 1.0) * PI)
		var f := cos(clampf(u * 1.15, 0.0, 1.0) * PI)
		h._p("torse", Vector3(0.38, sa * 0.1, 0))
		h._p("cuisse_" + av, Vector3(-0.75, 0, sa * 0.08))
		h._p("jambe_" + av, Vector3(0.95, 0, 0))
		h._p("cuisse_" + ar, Vector3(-0.75 * f * k, 0, sa * -0.42 * k - sa * ecarte * (1.0 - k)))
		h._p("jambe_" + ar, Vector3(0.12 + 0.85 * (1.0 - k), 0, 0))
		h._p("bras_" + av, Vector3(0.7 * f, 0, sa * 0.35))
		h._p("bras_" + ar, Vector3(-0.7 * f, 0, sa * -0.35))
		h._bassin_cible = -0.3
	h._incliner_arme(-1.0)                        # l'arme couchée vers l'arrière, le long du corps


## Place le corps et la planche dans l'espace (pente, rotation, salto, figures)
func placer(dt: float) -> void:
	var base_sol := _base_pente(cap)
	var sa := -1.0 if switch else 1.0
	# le corps est de profil sur skate ; de face sur Vespa, Moto, BB-26000, Gyropode, Brancard
	var profil := 0.0 if _est_face() else PI * 0.42 * -sa
	if etat == "sol" and _pousse_t > 0.0:
		profil *= 0.3
	var yaw := cap + vrille + profil
	if h._regard_t > 0.0 or (h._geste != "" and not h._geste_lache):
		yaw = h._cap
	h.modele.rotation.y = lerp_angle(h.modele.rotation.y, yaw, 1.0 - exp(-dt * (30.0 if etat == "air" else 13.0)))
	var corps := Basis(Vector3.UP, h.modele.rotation.y)
	var av := _av()
	var cote := Vector3.UP.cross(av)
	var redresse := Quaternion(Vector3.UP, Vector3.UP.lerp(_n, 0.7).normalized() if etat != "air" else Vector3.UP)
	corps = Basis(redresse) * Basis(av, _penche * -0.42) * corps
	var pivot := Vector3(0, 0.95, 0)
	var salto := 0.0
	if not _fig.is_empty() and _fig[5] != 0.0:
		var u := clampf(_fig_t / float(_fig[2]), 0.0, 1.0)
		salto = float(_fig[5]) * TAU * (u * u * (3.0 - 2.0 * u))
	if etat == "chute":
		salto = (1.0 - clampf(_chute_t / 0.95, 0.0, 1.0)) * TAU
	var tourne := Basis(cote, salto)
	var haut := H_PLANCHE + (0.07 if etat != "chute" else 0.0)
	if _est_train():
		haut = 0.68
	elif _est_moto():
		haut = 0.34
	elif _est_frigo():
		haut = 0.56
	h.modele.basis = tourne * corps
	h.modele.position = pivot + tourne * (Vector3.UP * haut - pivot)
	# planche / véhicule
	visible = _apparition < 0.3
	var pb := Basis(Vector3.UP, cap + vrille)
	if etat != "air":
		pb = base_sol
	if etat == "sol" and _frein > 0.0 and not _est_face():
		pb = pb * Basis(Vector3.UP, 1.35 * _frein)
	if etat == "barre" and _barre_nom == "Boardslide":
		pb = pb * Basis(Vector3.UP, PI * 0.5)
	_nez = move_toward(_nez, 0.0, dt * 2.2)
	var pique_ := -_nez * 0.9
	if _est_moto() and _wheelie_t > 0.0:
		pique_ = -0.52 * sin(clampf(_wheelie_t / 0.75, 0.0, 1.0) * PI)
	elif _manual > 0.0 or (etat == "barre" and _barre_nom == "5-0"):
		pique_ = -0.32 + sin(_t * 9.0) * 0.04
	elif etat == "barre" and _barre_nom == "Nosegrind":
		pique_ = 0.32
	elif _pousse_t <= 0.0 and etat == "sol" and _plie > 0.0:
		pique_ = -0.06
	pb = pb * Basis(Vector3.RIGHT, pique_) * Basis(Vector3.BACK, _penche * -0.3)
	var leve := 0.0
	if _veh_classe in ["scientifique", "pilote"]:
		leve += 0.08 + 0.04 * sin(_t * 6.0)
	var p := Vector3.ZERO
	if not _fig.is_empty() and _fig[5] == 0.0:
		var u := clampf(_fig_t / float(_fig[2]), 0.0, 1.0)
		pb = pb * Basis(Vector3.UP, float(_fig[4]) * TAU * u) * Basis(Vector3.BACK, float(_fig[3]) * TAU * u)
		leve = -0.12 * sin(u * PI)
	if etat == "air":
		leve += 0.1
	if salto != 0.0 and etat == "air":
		pb = tourne * pb
		p += pivot + tourne * (Vector3.UP * 0.3 - pivot)
	if etat == "chute":
		# la planche roule à côté de lui
		p = -av * 0.9 + cote * 0.7 + Vector3.UP * (0.25 + 0.3 * sin(_chute_t * 7.0))
		pb = Basis(Vector3.UP, cap + _chute_t * 9.0) * Basis(Vector3.BACK, _chute_t * 11.0)
		visible = true
	var ech := 1.12 * (1.0 - clampf(_apparition / 0.3, 0.0, 1.0) * 0.7)
	global_transform = Transform3D(h.grav, h.global_position) * Transform3D(pb.orthonormalized().scaled(Vector3.ONE * ech), p + Vector3.UP * (0.03 + leve))
	if _planche.visible:
		for r in _roues:
			if is_instance_valid(r):
				r.rotate_object_local(Vector3.RIGHT, vit * dt / 0.065 if etat != "barre" else 0.0)


func _base_pente(yaw: float) -> Basis:
	var av := Vector3(sin(yaw), 0, cos(yaw)).slide(_n)
	av = av.normalized() if av.length() > 0.01 else Vector3(sin(yaw), 0, cos(yaw))
	return Basis(_n.cross(av).normalized(), _n, av)


## Le grappin emporte le skateur : il quitte le sol, son combo continue
func accroche() -> void:
	if etat != "air":
		_decoller()
	_ajouter("Grappin", 200)
	_barre_libre = 0.1


## Après la traction, la planche suit la nouvelle trajectoire
func recaler() -> void:
	etat = "air"
	var v := Vector2(h.velocity.x, h.velocity.z)
	vit = v.length()
	if vit > 2.0:
		cap = lerp_angle(cap, atan2(v.x, v.y), 0.2)
	vrille = 0.0
