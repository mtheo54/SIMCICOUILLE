class_name ParadisRuine
extends Node3D
## Le Paradis en ruine : parcours aérien difficile d'approche vers le Panthéon du Roi Soleil (z = +118 -> +32).
## Conçu pour les mouvements rapides à la ULTRAKILL : dash-sauts, glissades-sauts, sauts muraux en chaîne et grappin.
## Peuplé de Gardes Fantômes ultra-rapides et agressifs (niveau mini-boss) avec parade au cercle doré !

const ORIGINE := Vector3(0.0, 260.0, 0.0)
const DEPART := Vector3(0.0, 261.2, 118.0)

var monde: Monde
var actif := false
var checkpoint := DEPART
var _construit := false
var _gardes: Array[GardeFantome] = []
var _ancres: Array[Node3D] = []
var _t := 0.0
var _mat_marbre: StandardMaterial3D
var _mat_obs: StandardMaterial3D
var _mat_or: StandardMaterial3D
var _mat_ancre: StandardMaterial3D


func preparer(m: Monde) -> void:
	monde = m
	top_level = true
	global_position = ORIGINE
	_mat_marbre = StandardMaterial3D.new()
	_mat_marbre.albedo_color = Color(0.86, 0.83, 0.76)
	_mat_obs = StandardMaterial3D.new()
	_mat_obs.albedo_color = Color(0.14, 0.15, 0.24)
	_mat_or = StandardMaterial3D.new()
	_mat_or.albedo_color = Color(0.92, 0.66, 0.14)
	_mat_or.metallic = 0.65
	_mat_or.roughness = 0.28
	_mat_ancre = Vfx.mat_lumiere(Color(1.0, 0.80, 0.22), 2.4)


func construire() -> void:
	if _construit:
		return
	_construit = true
	# --- Zone 1 : Le Parvis Brisé (z = 118 -> 92) ---
	Ruines.dalle(self, Vector3(0, 0, 118), Vector3(12, 1.2, 10), false)
	Ruines.dalle(self, Vector3(0, 0.6, 104), Vector3(6.5, 1.0, 8.0), false, Vector3(0, 0, 0.08))
	Ruines.dalle(self, Vector3(-4.2, 1.3, 94), Vector3(7.0, 1.0, 7.0), true)
	_arche(Vector3(0, 0.5, 112), 0.0)
	_ancre(Vector3(0, 6.2, 98))
	# --- Zone 2 : Couloir des Murs Solaires (sauts muraux en chaîne, z = 90 -> 68) ---
	Ruines.dalle(self, Vector3(0, 1.4, 88), Vector3(8.5, 1.0, 6.5), false)
	# Murs jumeaux espacés de 6,4 m (parfait pour enchaîner SAUTS_MUR !)
	Ruines.mur(self, Vector3(-3.4, 6.5, 78), Vector3(1.2, 11.5, 16.0), false)
	Ruines.mur(self, Vector3(3.4, 6.5, 78), Vector3(1.2, 11.5, 16.0), true)
	Ruines.dalle(self, Vector3(0, 4.2, 66), Vector3(9.5, 1.0, 7.5), false)
	_ancre(Vector3(0, 9.8, 72))
	# --- Zone 3 : Pont Éclaté (grappin + dash-sauts, z = 64 -> 44) ---
	Ruines.dalle(self, Vector3(-6.0, 4.6, 56), Vector3(5.2, 1.0, 5.2), true)
	Ruines.dalle(self, Vector3(6.2, 5.0, 50), Vector3(5.2, 1.0, 5.2), false)
	_ancre(Vector3(-3.0, 10.5, 59))
	_ancre(Vector3(3.0, 11.2, 52))
	_ancre(Vector3(0.0, 11.6, 44))
	_arche(Vector3(0, 4.6, 62), 0.12)
	# --- Zone 4 : L'Arche du Dernier Jour (seuil du Panthéon, z = 44 -> 32) ---
	Ruines.dalle(self, Vector3(0, 0.4, 37), Vector3(16.0, 1.2, 13.0), false)
	Ruines.dalle(self, Vector3(0, 0.1, 31), Vector3(11.0, 1.0, 5.0), false)
	_arche(Vector3(0, 0.8, 32.5), 0.0)
	# --- Décor : colonnes au bord des grandes dalles, pierres qui flottent au loin ---
	for q in [[Vector3(-5.2, 0.6, 121.8), 5.5, false], [Vector3(5.2, 0.6, 121.8), 3.6, true], [Vector3(-7.0, 1.0, 42.6), 6.0, false], [Vector3(7.0, 1.0, 42.6), 4.0, true], [Vector3(-7.0, 1.0, 31.6), 3.4, true], [Vector3(7.0, 1.0, 31.6), 6.0, false]]:
		Ruines.colonne(self, q[0], q[1], 0.5, q[2])
	Ruines.eboulis(self, 28.0, 128.0, 34)


func _arche(p: Vector3, rot_y: float) -> void:
	var a: Node3D = (load("res://assets/monde/paradis_arche.glb") as PackedScene).instantiate()
	Toon.appliquer(a, 0.02, false)
	a.position = p
	a.rotation.y = rot_y
	add_child(a)


func _ancre(p: Vector3) -> void:
	# Point d'ancrage lumineux sur layer 1 : le grappin s'accroche directement dessus !
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.position = p
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.72
	sm.height = 1.44
	mi.mesh = sm
	mi.material_override = _mat_ancre
	sb.add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 1.25  # généreux pour les grappins en pleine vitesse !
	cs.shape = sh
	sb.add_child(cs)
	add_child(sb)
	_ancres.append(sb)


func demarrer() -> void:
	construire()
	actif = true
	checkpoint = DEPART
	_nettoyer_gardes()
	# Spawn des Gardes Fantômes du Paradis en ruine !
	_spawn_garde(ORIGINE + Vector3(0, 1.4, 94), false, "Garde du Parvis")
	_spawn_garde(ORIGINE + Vector3(-5.8, 5.4, 56), false, "Sentinelle Éclatée")
	_spawn_garde(ORIGINE + Vector3(6.0, 5.8, 50), false, "Sentinelle Éclatée")
	_spawn_garde(ORIGINE + Vector3(0, 1.2, 39), true, "Capitaine du Dernier Jour")
	monde.heros.global_position = DEPART
	monde.heros.velocity = Vector3.ZERO
	monde.heros.regarder(ORIGINE + Vector3(0, 2, 30))
	monde.ecran.message("PARADIS EN RUINE : traverse jusqu'au Panthéon (%s : grappin, saut contre les murs)" % Touches.nom("grappin"), Color(0.65, 0.90, 1.0))


func arreter() -> void:
	actif = false
	_nettoyer_gardes()


func _nettoyer_gardes() -> void:
	for g in _gardes:
		if is_instance_valid(g):
			g.queue_free()
	_gardes.clear()


func _spawn_garde(pos: Vector3, capitaine: bool, nom: String) -> GardeFantome:
	var g := GardeFantome.new()
	add_child(g)
	g.preparer(monde, pos, capitaine, nom)
	_gardes.append(g)
	return g


func _physics_process(dt: float) -> void:
	_t += dt
	for i in _ancres.size():
		if is_instance_valid(_ancres[i]):
			_ancres[i].rotation.y += dt * 1.4
	if not actif or monde == null or monde.heros == null or not is_instance_valid(monde.heros):
		return
	if monde.combat.pv <= 0.0 or monde.combat.mort != null:
		arreter()                            # tombé : on se relève en ville, l'autel attend
		return
	var hp := monde.heros.global_position
	# Checkpoints progressifs le long du parcours
	if hp.z < 90.0 and hp.z > 68.0 and checkpoint.z > 88.0:
		checkpoint = ORIGINE + Vector3(0, 2.8, 88)
		monde.ecran.message("Repère : le couloir des murs solaires", Color(1.0, 0.85, 0.35))
	elif hp.z < 68.0 and hp.z > 44.0 and checkpoint.z > 66.0:
		checkpoint = ORIGINE + Vector3(0, 5.5, 66)
		monde.ecran.message("Repère : le pont éclaté", Color(1.0, 0.85, 0.35))
	elif hp.z < 43.0 and checkpoint.z > 42.0:
		checkpoint = ORIGINE + Vector3(0, 1.6, 40)
		monde.ecran.message("L'arche du dernier jour : le Capitaine la garde", Color(1.0, 0.45, 0.35))
	# Si le joueur tombe dans le vide -> retour instantané au dernier checkpoint (flow ULTRAKILL !)
	if hp.y < ORIGINE.y - 16.0:
		monde.heros.global_position = checkpoint
		monde.heros.velocity = Vector3.ZERO
		Vfx.onde(monde, checkpoint, Color(0.55, 0.85, 1.0), 4.0, 0.3)
		Bruits.jouer(monde.heros, "dash", checkpoint, 1.2, -2.0)
	# Entrée dans l'arène du Panthéon (z <= 31.0) -> lance le Boss Rush !
	if hp.z <= 31.0 and absf(hp.x) < 16.0 and monde.pantheon_rush and not monde.pantheon_rush.actif:
		arreter()
		monde.pantheon_rush.entrer_arene()


# ============================================================================== Ennemi : Garde Fantôme ultra-rapide

class GardeFantome extends Cible:
	var monde: Monde
	var capitaine := false
	var nom := "Garde Fantôme"
	var entrainement := false            # version douce pour l'intro d'éveil
	var enrage := false                  # phase ULTRAKILL : aura rouge feu + vitesse ×1,32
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
			pv_max = round((1200.0 if capitaine else 680.0) * (1.0 + 0.18 * float(niv - 1)))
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
		return 18.0 if entrainement else (32.0 if capitaine else 27.0)

	func _portee() -> float:
		return 2.9 if capitaine else 2.5

	func _construire_rig() -> void:
		_rig = Node3D.new()
		_rig.scale = Vector3.ONE * (1.35 if capitaine else 1.0)
		add_child(_rig)
		_corps = _charger_piece("garde_corps", Vector3.ZERO)
		_jambe_g = _charger_piece("garde_jambe_g", Vector3(0.24, 1.18, 0.0))
		_jambe_d = _charger_piece("garde_jambe_d", Vector3(-0.24, 1.18, 0.0))
		_bras_g = _charger_piece("garde_bras_g", Vector3(0.48, 1.88, 0.0))
		_bras_d = _charger_piece("garde_bras_d", Vector3(-0.48, 1.88, 0.0))

	func _charger_piece(id: String, pivot: Vector3) -> Node3D:
		var n: Node3D = (load("res://assets/monde/%s.glb" % id) as PackedScene).instantiate()
		_texturer_armure(n)
		# pixels = 0.032 active aussi la quantification pixel-art 3D / crasse native du shader toon !
		Toon.appliquer(n, 0.012, false, true, 0.032, ["pr_obs", "pr_obs_c", "pr_acier", "pr_or", "pr_or_f"])
		n.position = pivot
		_rig.add_child(n)
		return n

	static func _texturer_armure(racine: Node) -> void:
		var t_fer: Texture2D = load("res://assets/textures/pantheon/chevalier_fer_alb.png")
		var t_or: Texture2D = load("res://assets/textures/pantheon/chevalier_or_alb.png")
		var t_fer_n: Texture2D = load("res://assets/textures/pantheon/chevalier_fer_nrm.png")
		for ch in racine.find_children("*", "MeshInstance3D", true, false):
			var mi := ch as MeshInstance3D
			if mi.mesh == null:
				continue
			for i in mi.mesh.get_surface_count():
				var m := mi.get_active_material(i)
				if m is StandardMaterial3D:
					var sm := (m as StandardMaterial3D).duplicate() as StandardMaterial3D
					if sm.resource_name in ["pr_obs", "pr_obs_c", "pr_acier"]:
						sm.albedo_texture = t_fer
						sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
						sm.uv1_triplanar = true
						sm.uv1_scale = Vector3.ONE * 1.15
						sm.normal_enabled = true
						sm.normal_texture = t_fer_n
						sm.normal_scale = 1.4
						mi.set_surface_override_material(i, sm)
					elif sm.resource_name in ["pr_or", "pr_or_f"]:
						sm.albedo_texture = t_or
						sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
						sm.uv1_triplanar = true
						sm.uv1_scale = Vector3.ONE * 1.35
						mi.set_surface_override_material(i, sm)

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
		var g := (load("res://assets/monde/garde_fantome.glb") as PackedScene).instantiate() as Node3D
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
		# Micro-écrasement d'impact (squash Megabonk !)
		_ech_cur = Vector3(1.22, 0.80, 1.22)
		if not enrage and not entrainement and pv > 0.0 and pv < pv_max * (0.45 if capitaine else 0.35):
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
				monde.combat.gagner_xp(monde.evenements.part(0.09 if capitaine else 0.04))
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
		if dist > (34.0 if not entrainement else 22.0):
			_poser_anim(dt, 0.0, "idle", 0.0)
			return
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-dt * 12.0 * mult))
		# --- Phase d'alerte (micro-anticipation ULTRAKILL + cercle doré de parade !) ---
		if _alerte_t > 0.0:
			var dur_al := (0.62 if capitaine else 0.72) / mult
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
		var vit := (7.5 if entrainement else (16.5 if capitaine else 13.5)) * mult
		_vel = _vel.lerp(dir * vit, 1.0 - exp(-dt * 7.0))
		var vit_rel := clampf(_vel.length() / maxf(vit, 1.0), 0.0, 1.0)
		_phase += dt * (4.0 + _vel.length() * 1.15)
		if dist > 2.6:
			global_position += _vel * dt
		global_position.y = lerpf(global_position.y, hp.y, 1.0 - exp(-dt * 3.0))
		_poser_anim(dt, vit_rel, "run", 0.0)
		_cd_attaque -= dt * mult
		if _cd_attaque <= 0.0 and dist < 15.0:
			_cd_attaque = 1.85 if entrainement else (1.12 if capitaine else 1.55)
			_alerte_t = (0.62 if capitaine else 0.72) / mult
			_frappe_faite = false
			Vfx.flash(monde, milieu(), Color(1.0, 0.32, 0.12) if enrage else Color(0.55, 0.90, 1.0), 8.0, 10.0, 0.25)
			Bruits.jouer(monde.heros, "charge", global_position, 1.45, 0.0)
