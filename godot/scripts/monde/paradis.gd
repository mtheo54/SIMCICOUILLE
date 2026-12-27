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
	_dalle(Vector3(0, 0, 118), Vector3(12, 1.2, 10), _mat_marbre)
	_dalle(Vector3(0, 0.6, 104), Vector3(6.5, 1.0, 8.0), _mat_marbre, Vector3(0, 0, 0.08))
	_dalle(Vector3(-4.2, 1.3, 94), Vector3(7.0, 1.0, 7.0), _mat_obs)
	_arche(Vector3(0, 0.5, 112), 0.0)
	_ancre(Vector3(0, 6.2, 98))
	# --- Zone 2 : Couloir des Murs Solaires (sauts muraux en chaîne, z = 90 -> 68) ---
	_dalle(Vector3(0, 1.4, 88), Vector3(8.5, 1.0, 6.5), _mat_marbre)
	# Murs jumeaux espacés de 6,4 m (parfait pour enchaîner SAUTS_MUR !)
	_mur(Vector3(-3.4, 6.5, 78), Vector3(1.2, 11.5, 16.0), _mat_marbre)
	_mur(Vector3(3.4, 6.5, 78), Vector3(1.2, 11.5, 16.0), _mat_obs)
	_dalle(Vector3(0, 4.2, 66), Vector3(9.5, 1.0, 7.5), _mat_marbre)
	_ancre(Vector3(0, 9.8, 72))
	# --- Zone 3 : Pont Éclaté (grappin + dash-sauts, z = 64 -> 44) ---
	_dalle(Vector3(-6.0, 4.6, 56), Vector3(5.2, 1.0, 5.2), _mat_obs)
	_dalle(Vector3(6.2, 5.0, 50), Vector3(5.2, 1.0, 5.2), _mat_marbre)
	_ancre(Vector3(-3.0, 10.5, 59))
	_ancre(Vector3(3.0, 11.2, 52))
	_ancre(Vector3(0.0, 11.6, 44))
	_arche(Vector3(0, 4.6, 62), 0.12)
	# --- Zone 4 : L'Arche du Dernier Jour (seuil du Panthéon, z = 44 -> 32) ---
	_dalle(Vector3(0, 0.4, 37), Vector3(16.0, 1.2, 13.0), _mat_marbre)
	_dalle(Vector3(0, 0.1, 31), Vector3(11.0, 1.0, 5.0), _mat_or)
	_arche(Vector3(0, 0.8, 32.5), 0.0)


func _dalle(p: Vector3, s: Vector3, m: Material, rot := Vector3.ZERO) -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.position = p
	sb.rotation = rot
	var mi := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = s
	mi.mesh = bx
	mi.material_override = m
	sb.add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = s
	cs.shape = sh
	sb.add_child(cs)
	# Bordure dorée fine
	var b := MeshInstance3D.new()
	var bxm := BoxMesh.new()
	bxm.size = Vector3(s.x + 0.25, 0.18, s.z + 0.25)
	b.mesh = bxm
	b.position.y = s.y * 0.5 - 0.08
	b.material_override = _mat_or
	sb.add_child(b)
	Toon.appliquer(sb, 0.015, false)
	add_child(sb)


func _mur(p: Vector3, s: Vector3, m: Material) -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.position = p
	var mi := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = s
	mi.mesh = bx
	mi.material_override = m
	sb.add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = s
	cs.shape = sh
	sb.add_child(cs)
	Toon.appliquer(sb, 0.018, false)
	add_child(sb)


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
	monde.ecran.message("★ PARADIS EN RUINE — Traversée vers le Panthéon ! (Grappin + Sauts muraux débloqués)", Color(0.65, 0.90, 1.0))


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
	var hp := monde.heros.global_position
	# Checkpoints progressifs le long du parcours
	if hp.z < 90.0 and hp.z > 68.0 and checkpoint.z > 88.0:
		checkpoint = ORIGINE + Vector3(0, 2.8, 88)
		monde.ecran.message("Checkpoint : Couloir des Murs Solaires", Color(1.0, 0.85, 0.35))
	elif hp.z < 68.0 and hp.z > 44.0 and checkpoint.z > 66.0:
		checkpoint = ORIGINE + Vector3(0, 5.5, 66)
		monde.ecran.message("Checkpoint : Pont Éclaté (Grappin + Dash !)", Color(1.0, 0.85, 0.35))
	elif hp.z < 43.0 and checkpoint.z > 42.0:
		checkpoint = ORIGINE + Vector3(0, 1.6, 40)
		monde.ecran.message("★ L'ARCHE DU DERNIER JOUR — Garde-toi du Capitaine Spectral !", Color(1.0, 0.45, 0.35))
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
	var _vis: Node3D
	var _aura: Node3D
	var _eclats: Array[MeshInstance3D] = []
	var _t := 0.0
	var _vel := Vector3.ZERO
	var _cd_attaque := 1.6
	var _charge_t := 0.0
	var _charge_dir := Vector3.FORWARD
	var _alerte_t := 0.0
	var _frappe_faite := false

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
		_vis = (load("res://assets/monde/garde_fantome.glb") as PackedScene).instantiate()
		_vis.scale = Vector3.ONE * (1.35 if capitaine else 1.0)
		Toon.appliquer(_vis, 0.012, false)
		add_child(_vis)
		_creer_aura()
		global_position = pos
		add_to_group("cibles")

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
		ring.material_override = Vfx.mat_lumiere(col_a, 1.15)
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
		Vfx.nombre(monde, (point if point != Vector3.INF else milieu()) + Vector3.UP * 0.6, degats)
		Vfx.gerbe(monde, milieu(), "etincelles", 10, 0.65, Color(0.45, 0.88, 1.0))
		projeter(impulsion)
		if pv <= 0.0:
			mort = true
			Vfx.gerbe(monde, milieu(), "magie", 32, 1.6, Color(0.48, 0.88, 1.0))
			Vfx.onde(monde, global_position + Vector3.UP * 0.3, Color(1.0, 0.82, 0.25), 5.5, 0.4)
			Bruits.jouer(monde.heros, "victoire" if capitaine else "boum", milieu(), 1.15, 2.0)
			if not entrainement:
				monde.combat.gagner_xp(1200.0 if capitaine else 550.0)
				monde.combat.soigner(monde.combat.pv_max * 0.3)
				monde.ecran.message("★ %s vaincu ! (+30 %% PV)" % nom, Color(0.65, 0.94, 1.0))
			queue_free()

	func _physics_process(dt: float) -> void:
		if mort or monde == null or monde.heros == null or not is_instance_valid(monde.heros):
			return
		_t += dt
		if is_instance_valid(_vis):
			_vis.position.y = sin(_t * 4.5) * 0.14
		if is_instance_valid(_aura):
			_aura.rotation.y += dt * (2.4 if capitaine else 1.7)
			var r_ec := 1.65 if capitaine else 1.28
			for i in _eclats.size():
				var a := float(i) * TAU / float(_eclats.size())
				_eclats[i].position = Vector3(cos(a) * r_ec, 1.5 + sin(_t * 3.5 + float(i)) * 0.35, sin(a) * r_ec)
				_eclats[i].rotation.x += dt * 2.5
		if fmod(_t, 0.22 if capitaine else 0.36) < dt:
			var col_b := Color(1.0, 0.45, 0.15) if capitaine else Color(0.32, 0.85, 1.0)
			Vfx.gerbe(monde, global_position + Vector3.UP * 0.3, "etincelles", 3, 0.55, col_b)
		var hp := monde.heros.global_position
		var vers := (hp - global_position).slide(Vector3.UP)
		var dist := vers.length()
		var dir := vers.normalized() if dist > 0.1 else Vector3.FORWARD
		# Ne réagit que si le joueur s'approche de sa zone
		if dist > (34.0 if not entrainement else 22.0):
			return
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-dt * 12.0))
		# --- Phase d'alerte (télégraphie + cercle doré de parade !) ---
		if _alerte_t > 0.0:
			_alerte_t -= dt
			var r_al := clampf(_alerte_t / (0.65 if capitaine else 0.78), 0.0, 1.0)
			monde.ecran.pressantes.append([global_position + Vector3.UP, global_position + Vector3.UP, r_al])
			if _alerte_t <= 0.0:
				_charge_t = 0.28
				_charge_dir = dir
				_frappe_faite = false
				Vfx.onde(monde, global_position + Vector3.UP * 0.6, Color(0.45, 0.88, 1.0), 4.0, 0.25)
				Bruits.jouer(monde.heros, "dash", global_position, 1.3, 2.0)
			return
		# --- Fente Solaire (charge ultra-rapide !) ---
		if _charge_t > 0.0:
			_charge_t -= dt
			var vit_ch := 18.0 if entrainement else (31.0 if capitaine else 26.0)
			global_position += _charge_dir * vit_ch * dt
			if not _frappe_faite and dist < (2.8 if capitaine else 2.4):
				_frappe_faite = true
				var deg := (12.0 if entrainement else (26.0 if capitaine else 19.0)) * Difficulte.degats(monde.combat.niveau_heros())
				monde.combat.subir(deg, _charge_dir * 8.5)
			return
		# --- Poursuite fulgurante ! ---
		var vit := 7.0 if entrainement else (16.5 if capitaine else 13.5)
		_vel = _vel.lerp(dir * vit, 1.0 - exp(-dt * 6.5))
		if dist > 2.6:
			global_position += _vel * dt
		# Hauteur suivie doucement pour les combats aériens/dalles
		global_position.y = lerpf(global_position.y, hp.y, 1.0 - exp(-dt * 3.0))
		_cd_attaque -= dt
		if _cd_attaque <= 0.0 and dist < 15.0:
			_cd_attaque = 1.9 if entrainement else (1.15 if capitaine else 1.65)
			_alerte_t = 0.65 if capitaine else 0.78
			Vfx.flash(monde, milieu(), Color(0.55, 0.90, 1.0), 8.0, 10.0, 0.25)
			Bruits.jouer(monde.heros, "charge", global_position, 1.4, 0.0)
