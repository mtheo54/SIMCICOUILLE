class_name Vigile
extends Cible
## Un combattant à pied, vif et lisible : il lève son arme, l'anneau devient doré, il fonce. Paré net, il chancelle.
## Trois corps (tools/blender/make_palais.py) : le garde au seau du premier réveil, l'archange de service, et son chef à la cloche.
## Dans le palais il reste dans sa cour (« cour », « rayon_cour ») et ses gestes sont plus calmes : ce sont de petits combats.

var cour := Vector3.INF
var rayon_cour := 0.0
var calme := false
var monde: Monde
var capitaine := false
var nom := "Garde Fantôme"
var entrainement := false            # version douce pour l'intro d'éveil
var enrage := false                  # phase ULTRAKILL : aura rouge feu + vitesse ×1,32
var _corps_glb := ""
var _rig: Node3D
var _corps: Node3D
var _jambe_g: Node3D
var _jambe_d: Node3D
var _bras_g: Node3D
var _bras_d: Node3D
var _aura: Node3D
var _mat_anneau: StandardMaterial3D
var _eclats: Array[MeshInstance3D] = []
var _t := 0.0
var _phase := 0.0
var _cote_pas := 0.0
var _vel := Vector3.ZERO
var _cd_attaque := 1.4
var _charge_t := 0.0
var _charge_dir := Vector3.FORWARD
var _alerte_t := 0.0
var _recup_t := 0.0
var _rem_t := 0.0
var _frappe_faite := false
var _ech_cur := Vector3.ONE
var _ech_cible := Vector3.ONE

func preparer(m: Monde, pos: Vector3, est_cap: bool, n: String, est_tuto := false) -> void:
	monde = m
	capitaine = est_cap
	nom = n
	entrainement = est_tuto
	var niv := maxi(m.combat.niveau_heros(), 1)
	if entrainement:
		pv_max = 180.0
	else:
		pv_max = round((1200.0 if capitaine else 680.0) * (1.0 + 0.18 * float(niv - 1)) * (0.6 if calme else 1.0))
	pv = pv_max
	collision_layer = 4
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.85 if capitaine else 0.65
	cap.height = 3.2 if capitaine else 2.5
	cs.shape = cap
	cs.position.y = cap.height * 0.5
	add_child(cs)
	_construire_rig()
	_creer_aura()
	global_position = pos
	add_to_group("cibles")
	add_to_group("menace")

func origine() -> Vector3:
	return milieu()

## [part, secondes] avant l'impact : l'anneau doré du jeu s'en sert (Alerte), du début de l'élan jusqu'au contact
func presse(h: Node3D) -> Array:
	if mort or _frappe_faite or h != monde.heros or (_alerte_t <= 0.0 and _charge_t <= 0.0):
		return []
	var mult := 1.32 if enrage else 1.0
	var vit := _vit_charge() * mult
	var loin := maxf((h.global_position - global_position).slide(Vector3.UP).length() - _portee(), 0.0) / vit
	var reste := 0.28 / mult if _alerte_t > 0.0 else _charge_t
	if loin > reste:
		return []                            # trop loin : sa fente ne l'atteindra pas
	var t := maxf(_alerte_t, 0.0) + loin
	return [1.0 - clampf(t / 0.95, 0.0, 1.0), t]

func _vit_charge() -> float:
	return 18.0 if entrainement else ((32.0 if capitaine else 27.0) * (0.72 if calme else 1.0))

## Ce qu'il met à lever son arme : c'est là qu'on lit le coup
func _elan() -> float:
	return (0.62 if capitaine else 0.72) * (1.25 if calme else 1.0)


## Il ne sort pas de sa cour
func _rester() -> void:
	if rayon_cour > 0.0:
		var p := cour + (global_position - cour).slide(Vector3.UP).limit_length(rayon_cour)
		global_position = Vector3(p.x, cour.y, p.z)


func _portee() -> float:
	return 2.9 if capitaine else 2.5

func _construire_rig() -> void:
	_rig = Node3D.new()
	_rig.scale = Vector3.ONE * (1.35 if capitaine else 1.0)
	add_child(_rig)
	_corps_glb = "garde_seau" if entrainement else ("archange_chef" if capitaine else "archange")
	var n := _modele()
	_rig.add_child(n)
	_corps = n.find_child("corps")
	_jambe_g = n.find_child("jambe_g")
	_jambe_d = n.find_child("jambe_d")
	_bras_g = n.find_child("bras_g")
	_bras_d = n.find_child("bras_d")
	Toon.appliquer(n, 0.014, false, true, 0.07)


func _modele() -> Node3D:
	return (load("res://assets/arsenal/lowpoly/palais/%s.glb" % _corps_glb) as PackedScene).instantiate()


func _creer_aura() -> void:
	# Aura vivante menaçante : sceau sombre + anneau runique saturé au sol + éclats en orbite large
	var col_a := Color(0.95, 0.28, 0.04) if capitaine else Color(0.08, 0.62, 0.96)
	_aura = Node3D.new()
	add_child(_aura)
	var sceau := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.48 if capitaine else 1.12
	cm.bottom_radius = cm.top_radius
	cm.height = 0.04
	sceau.mesh = cm
	sceau.position.y = 0.06
	var m_sc := StandardMaterial3D.new()
	m_sc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_sc.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_sc.albedo_color = Color(0.06, 0.04, 0.12, 0.58)
	sceau.material_override = m_sc
	sceau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aura.add_child(sceau)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.24 if capitaine else 0.94
	tm.outer_radius = 1.42 if capitaine else 1.10
	ring.mesh = tm
	ring.position.y = 0.12
	_mat_anneau = Vfx.mat_lumiere(col_a, 1.15)
	ring.material_override = _mat_anneau
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aura.add_child(ring)
	for k in (5 if capitaine else 3):
		var ec := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.20, 0.48, 0.20) * (1.2 if capitaine else 1.0)
		ec.mesh = pm
		ec.material_override = Vfx.mat_lumiere(Color(0.96, 0.62, 0.06) if k % 2 == 0 else col_a, 1.25)
		ec.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_aura.add_child(ec)
		_eclats.append(ec)

func _lancer_remanence() -> void:
	# Silhouette fantôme style ULTRAKILL laissée derrière la fente à haute vitesse
	var g := _modele()
	var col := Color(1.0, 0.24, 0.08) if enrage else (Color(0.96, 0.62, 0.12) if capitaine else Color(0.18, 0.78, 1.0))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(col.r, col.g, col.b, 0.50)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.6
	_peindre_fantome(g, mat)
	get_parent().add_child(g)
	g.global_position = global_position
	g.rotation.y = rotation.y
	g.scale = _rig.scale * _ech_cur
	var tw := g.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.24)
	tw.tween_callback(g.queue_free)

func _peindre_fantome(n: Node, m: Material) -> void:
	if n is MeshInstance3D:
		(n as MeshInstance3D).material_override = m
		(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ch in n.get_children():
		_peindre_fantome(ch, m)

func _lancer_tranche() -> void:
	# Croissant de vitesse ("smear slash") à la Megabonk / ULTRAKILL lors de l'impact
	var col := Color(1.0, 0.22, 0.06) if enrage else (Color(1.0, 0.72, 0.16) if capitaine else Color(0.22, 0.85, 1.0))
	var arc := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.55 if capitaine else 1.15
	tm.outer_radius = 2.65 if capitaine else 1.95
	tm.rings = 16
	tm.ring_segments = 4
	arc.mesh = tm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(col.r, col.g, col.b, 0.85)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 2.1
	arc.material_override = m
	arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(arc)
	var f := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	arc.global_position = global_position + Vector3.UP * (1.75 if capitaine else 1.35) + f * 1.4
	arc.rotation = Vector3(0.22, rotation.y + 0.45, -0.55)
	arc.scale = Vector3(0.45, 0.16, 0.45)
	var tw := arc.create_tween()
	tw.set_parallel(true)
	tw.tween_property(arc, "scale", Vector3(1.55, 0.24, 1.55), 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(arc, "rotation:y", rotation.y - 1.35, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.20)
	tw.chain().tween_callback(arc.queue_free)

func milieu() -> Vector3:
	return global_position + Vector3.UP * (1.8 if capitaine else 1.45)

func point_proche(p: Vector3) -> Vector3:
	var m := milieu()
	return m + (p - m).limit_length(0.9 if capitaine else 0.65)

func projeter(i: Vector3) -> void:
	_vel += i.slide(Vector3.UP) * (0.25 if capitaine else 0.45)

func attirer(v: Vector3) -> void:
	_vel += v.slide(Vector3.UP) * 0.2

func subir(degats: float, impulsion: Vector3, point := Vector3.INF) -> void:
	if mort or degats <= 0.0:
		return
	pv -= degats
	get_tree().call_group("joueur", "credit_degats", minf(degats, maxf(pv + degats, 0.0)))
	# Micro-écrasement d'impact (squash Megabonk !)
	_ech_cur = Vector3(1.22, 0.80, 1.22)
	if not enrage and not entrainement and not (calme and not capitaine) and pv > 0.0 and pv < pv_max * (0.45 if capitaine else 0.35):
		enrage = true
		if _mat_anneau:
			_mat_anneau.albedo_color = Color(1.0, 0.16, 0.04)
			_mat_anneau.emission = Color(1.0, 0.14, 0.04)
			_mat_anneau.emission_energy_multiplier = 1.9
		Vfx.onde(monde, global_position + Vector3.UP * 0.4, Color(1.0, 0.20, 0.06), 6.0, 0.35)
		Bruits.jouer(monde.heros, "charge", milieu(), 1.55, 3.0)
		monde.ecran.message("%s enrage" % nom, Color(1.0, 0.30, 0.14))
	Vfx.nombre(monde, (point if point != Vector3.INF else milieu()) + Vector3.UP * 0.6, degats)
	Vfx.gerbe(monde, milieu(), "etincelles", 10, 0.65, Color(0.45, 0.88, 1.0))
	projeter(impulsion)
	if pv <= 0.0:
		mort = true
		Vfx.gerbe(monde, milieu(), "magie", 32, 1.6, Color(0.48, 0.88, 1.0))
		Vfx.onde(monde, global_position + Vector3.UP * 0.3, Color(1.0, 0.82, 0.25), 5.5, 0.4)
		Bruits.jouer(monde.heros, "victoire" if capitaine else "boum", milieu(), 1.15, 2.0)
		if not entrainement:
			monde.combat.gagner_xp(monde.evenements.part((0.09 if capitaine else 0.04) * (0.4 if calme else 1.0)))
			monde.combat.soigner(monde.combat.pv_max * 0.3)
			monde.ecran.message("%s vaincu : +30 %% de vie" % nom, Color(0.65, 0.94, 1.0))
		queue_free()

func _poser_anim(dt: float, vit_rel: float, etat_anim: String, u: float) -> void:
	var base_ech := 1.35 if capitaine else 1.0
	var col_b := Color(1.0, 0.22, 0.06) if enrage else (Color(1.0, 0.45, 0.15) if capitaine else Color(0.32, 0.85, 1.0))
	match etat_anim:
		"alerte":
			# Micro-anticipation ULTRAKILL + squash Megabonk : il se tasse, lève et recule la lame derrière le heaume !
			_ech_cible = Vector3(1.24, 0.74, 1.24)
			_corps.rotation.x = lerpf(_corps.rotation.x, -0.26, 1.0 - exp(-dt * 20.0))
			_jambe_g.rotation.x = lerpf(_jambe_g.rotation.x, -0.45, 1.0 - exp(-dt * 18.0))
			_jambe_d.rotation.x = lerpf(_jambe_d.rotation.x, 0.52, 1.0 - exp(-dt * 18.0))
			_bras_d.rotation.x = lerpf(_bras_d.rotation.x, -0.82, 1.0 - exp(-dt * 22.0))
			_bras_d.rotation.z = lerpf(_bras_d.rotation.z, -0.24, 1.0 - exp(-dt * 18.0))
			_bras_g.rotation.x = lerpf(_bras_g.rotation.x, -1.05, 1.0 - exp(-dt * 18.0))
			_corps.position.y = lerpf(_corps.position.y, -0.06, 1.0 - exp(-dt * 18.0))
		"charge":
			# Fente explosive : étirement maximal + LAME projetée droit devant + jambes en grand écart aérien !
			_ech_cible = Vector3(0.76, 1.08, 1.38)
			_corps.rotation.x = 0.46
			_jambe_g.rotation.x = -0.88
			_jambe_d.rotation.x = 0.78
			_bras_d.rotation.x = lerpf(-0.78, 1.62, clampf(u * 2.4, 0.0, 1.0))
			_bras_d.rotation.z = lerpf(-0.18, 0.16, clampf(u * 2.4, 0.0, 1.0))
			_bras_g.rotation.x = 0.85
			_corps.position.y = 0.14
		"recup":
			# Rebond / fenêtre de punition claire
			_ech_cible = Vector3(1.16, 0.84, 1.16).lerp(Vector3.ONE, clampf(u, 0.0, 1.0))
			_corps.rotation.x = lerpf(0.32, 0.08, u)
			_jambe_g.rotation.x = lerpf(-0.42, 0.0, u)
			_jambe_d.rotation.x = lerpf(0.38, 0.0, u)
			_bras_d.rotation.x = lerpf(1.48, 0.22, u)
			_bras_d.rotation.z = lerpf(0.18, 0.0, u)
			_bras_g.rotation.x = lerpf(0.65, 0.0, u)
			_corps.position.y = lerpf(-0.08, 0.0, u)
		_:
			# Cycle de sprint lourd / garde respirante avec vraies jambes articulées !
			_ech_cible = Vector3.ONE + Vector3(0.03, -0.03, 0.03) * sin(_t * 4.5) * (1.0 - vit_rel)
			var pas := sin(_phase)
			var cote := signf(cos(_phase))
			if cote != _cote_pas:
				_cote_pas = cote
				if vit_rel > 0.45:
					Vfx.gerbe(monde, global_position + Vector3(cote * 0.35, 0.08, 0.0), "etincelles", 3, 0.35, col_b)
			_jambe_g.rotation.x = -pas * 0.92 * vit_rel
			_jambe_d.rotation.x = pas * 0.92 * vit_rel
			_corps.rotation.x = lerpf(_corps.rotation.x, 0.28 * vit_rel, 1.0 - exp(-dt * 12.0))
			_corps.rotation.z = pas * 0.06 * vit_rel
			_corps.position.y = absf(pas) * 0.14 * vit_rel + sin(_t * 3.8) * 0.03 * (1.0 - vit_rel)
			_bras_g.rotation.x = pas * 0.85 * vit_rel - 0.18 * (1.0 - vit_rel)
			_bras_d.rotation.x = 0.22 + pas * 0.24 * vit_rel + sin(_t * 3.2) * 0.06
			_bras_d.rotation.z = lerpf(_bras_d.rotation.z, 0.06, 1.0 - exp(-dt * 10.0))
	_ech_cur = _ech_cur.lerp(_ech_cible, 1.0 - exp(-dt * 18.0))
	_rig.scale = _ech_cur * base_ech

func _physics_process(dt: float) -> void:
	if mort or monde == null or monde.heros == null or not is_instance_valid(monde.heros):
		return
	var mult := 1.32 if enrage else 1.0
	_t += dt * mult
	if is_instance_valid(_aura):
		_aura.rotation.y += dt * (2.4 if capitaine else 1.7) * mult
		var r_ec := 1.65 if capitaine else 1.28
		for i in _eclats.size():
			var a := float(i) * TAU / float(_eclats.size())
			_eclats[i].position = Vector3(cos(a) * r_ec, 1.5 + sin(_t * 3.5 + float(i)) * 0.35, sin(a) * r_ec)
			_eclats[i].rotation.x += dt * 2.5 * mult
	if fmod(_t, 0.22 if capitaine else 0.36) < dt * mult:
		var col_b := Color(1.0, 0.22, 0.06) if enrage else (Color(1.0, 0.45, 0.15) if capitaine else Color(0.32, 0.85, 1.0))
		Vfx.gerbe(monde, global_position + Vector3.UP * 0.3, "etincelles", 3, 0.55, col_b)
	var hp := monde.heros.global_position
	var vers := (hp - global_position).slide(Vector3.UP)
	var dist := vers.length()
	var dir := vers.normalized() if dist > 0.1 else Vector3.FORWARD
	if dist > (34.0 if not entrainement else 22.0) or (rayon_cour > 0.0 and (hp - cour).slide(Vector3.UP).length() > rayon_cour + 5.0):
		_poser_anim(dt, 0.0, "idle", 0.0)
		return
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-dt * 12.0 * mult))
	# --- Phase d'alerte (micro-anticipation ULTRAKILL + cercle doré de parade !) ---
	if _alerte_t > 0.0:
		var dur_al := _elan() / mult
		_alerte_t -= dt
		var r_al := clampf(_alerte_t / dur_al, 0.0, 1.0)
		_poser_anim(dt, 0.0, "alerte", 1.0 - r_al)
		if _alerte_t <= 0.0:
			_charge_t = 0.28 / mult
			_rem_t = 0.0
			_charge_dir = dir
			_frappe_faite = false
			_ech_cur = Vector3(0.74, 1.12, 1.42)
			Vfx.onde(monde, global_position + Vector3.UP * 0.6, Color(0.45, 0.88, 1.0), 4.0, 0.25)
			Bruits.jouer(monde.heros, "dash", global_position, 1.3 * mult, 2.0)
			_lancer_tranche()
		return
	# --- Fente Solaire (dash explosif + rémanences !) ---
	if _charge_t > 0.0:
		var dur_ch := 0.28 / mult
		_charge_t -= dt
		_rem_t -= dt
		if _rem_t <= 0.0:
			_rem_t = 0.06
			_lancer_remanence()
		var vit_ch := _vit_charge() * mult
		global_position += _charge_dir * vit_ch * dt
		_rester()
		_poser_anim(dt, 1.0, "charge", 1.0 - maxf(_charge_t, 0.0) / dur_ch)
		if not _frappe_faite and dist < _portee():
			_frappe_faite = true
			var deg := (12.0 if entrainement else (26.0 if capitaine else 19.0)) * Difficulte.degats(monde.combat.niveau_heros())
			var nettes: int = monde.combat.parades_nettes
			monde.combat.subir(deg, _charge_dir * 8.5)
			if monde.combat.parades_nettes > nettes:      # paré net : il chancelle, à toi de frapper
				_charge_t = 0.0
				_recup_t = 1.3
				_ech_cur = Vector3(1.3, 0.7, 1.3)
				return
		if _charge_t <= 0.0:
			_recup_t = 0.34 / mult
			_ech_cur = Vector3(1.22, 0.78, 1.22)
		return
	# --- Récupération (overshoot + fenêtre de punition claire) ---
	if _recup_t > 0.0:
		var dur_rec := 0.34 / mult
		_recup_t -= dt
		_poser_anim(dt, 0.0, "recup", 1.0 - maxf(_recup_t, 0.0) / dur_rec)
		return
	# --- Poursuite fulgurante avec cycle de jambes ! ---
	var vit := (7.5 if entrainement else ((16.5 if capitaine else 13.5) * (0.55 if calme else 1.0))) * mult
	_vel = _vel.lerp(dir * vit, 1.0 - exp(-dt * 7.0))
	var vit_rel := clampf(_vel.length() / maxf(vit, 1.0), 0.0, 1.0)
	_phase += dt * (4.0 + _vel.length() * 1.15)
	if dist > 2.6:
		global_position += _vel * dt
	_rester()
	if rayon_cour <= 0.0:
		global_position.y = lerpf(global_position.y, hp.y, 1.0 - exp(-dt * 3.0))
	_poser_anim(dt, vit_rel, "run", 0.0)
	_cd_attaque -= dt * mult
	if _cd_attaque <= 0.0 and dist < 15.0:
		_cd_attaque = 1.85 if entrainement else ((1.12 if capitaine else 1.55) * (1.6 if calme else 1.0))
		_alerte_t = _elan() / mult
		_frappe_faite = false
		Vfx.flash(monde, milieu(), Color(1.0, 0.32, 0.12) if enrage else Color(0.55, 0.90, 1.0), 8.0, 10.0, 0.25)
		Bruits.jouer(monde.heros, "charge", global_position, 1.45, 0.0)
