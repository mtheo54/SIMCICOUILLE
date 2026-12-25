class_name Robot
extends Monstre
## Les robots de la ville du dessous : guetteur (drone), limier (quadrupède), milicien (bipède à canon), tisseuse (araignée de
## chantier), boulet (une roue qui charge), échassier (veilleur sur trois longues pattes). Ils partagent les points de vie, le butin et la visée des monstres, mais ni leur corps ni leur façon de bouger.

## pv, vitesse, dégâts, rayon, xp, hauteur
const MODELES := {
	"guetteur": [44.0, 7.5, 6.0, 0.6, 7.0, 0.7],
	"limier": [70.0, 8.6, 10.0, 0.5, 10.0, 1.2],
	"milicien": [135.0, 3.6, 13.0, 0.5, 17.0, 2.4],
	"tisseuse": [210.0, 3.8, 16.0, 0.95, 26.0, 1.9],
	"boulet": [88.0, 7.0, 14.0, 0.62, 13.0, 1.4],
	"echassier": [175.0, 3.4, 17.0, 0.6, 28.0, 3.7],
}
const PLASMA := Color(0.55, 0.3, 1.0)
const ALERTE := Color(1.0, 0.12, 0.05)

var corps: Automate
var action := ""                         # "", vise, tire, bond, coup, decharge, repos
var _at := 0.0
var _suite := 0
var _attente := 1.0
var _cap := 0.0
var _allure := Vector3.ZERO
var _regard := Vector3.ZERO              # tête : lacet, tangage
var _bas := 0.0                          # il se ramasse
var _bouche := Vector3.ZERO              # d'où part le tir
var _rayon_vise: MeshInstance3D
var _lampe: OmniLight3D
var _fumee_t := 0.0
var _vu := false
var _vu_t := 0.0
var _penche := Vector3.ZERO
var _coince := 0.0
var _pas_ := 0.0


func preparer(esp: String, niv: int, j: Node3D) -> void:
	espece = esp
	joueur = j
	hostile = true
	niveau = niv
	specialite = "batisseur"
	var d: Array = MODELES[esp]
	pv_max = round(float(d[0]) * Difficulte.vie(niv))
	pv = pv_max
	_vitesse = float(d[1]) * randf_range(0.92, 1.08)
	_degats = float(d[2]) * Difficulte.degats(niv)
	_xp = float(d[4]) * Difficulte.xp(niv)
	rythme = float(Difficulte.d().rythme)
	collision_layer = COUCHE
	collision_mask = 1 | 4
	_forme = CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = d[3]
	c.height = maxf(d[5], c.radius * 2.0)
	_forme.shape = c
	_forme.position.y = c.height * 0.5 + (0.0 if esp != "guetteur" else -0.4)
	add_child(_forme)
	floor_max_angle = deg_to_rad(58.0)
	floor_snap_length = 0.6
	corps = Automate.new()
	add_child(corps)
	corps.charger(esp)
	_monter()
	ragdoll = Ragdoll.new(null, self)
	_t = randf() * 10.0
	_cap = randf() * TAU
	_attente = randf_range(0.8, 2.2)
	add_to_group("cibles")
	add_to_group("monstres")


func _monter() -> void:
	match espece:
		"limier":
			for z in [0.52, -0.52]:
				for x in [-1.0, 1.0]:
					var n: String = ("a" if z > 0 else "r") + ("g" if x < 0 else "d")
					corps.patte("cuisse_" + n, "tibia_" + n, Vector3(x * 0.3, 0, z), Vector3(x * 0.32, 0.0, z + (0.05 if z > 0 else -0.02)), 0.44, 0.48, Vector3(0, 0, -1.0 if z > 0 else 1.0), 0 if (z > 0) == (x > 0) else 1)
		"milicien":
			for x in [-1.0, 1.0]:
				var n := "g" if x < 0 else "d"
				corps.patte("cuisse_" + n, "tibia_" + n, Vector3(x * 0.21, -0.04, 0), Vector3(x * 0.24, 0.1, 0), 0.54, 0.52, Vector3(x * 0.12, 0, 1), 0 if x < 0 else 1, "pied_" + n)
		"echassier":
			for k in 3:
				var a := deg_to_rad(-90.0 + 60.0 + k * 120.0)
				var d := Vector3(cos(a), 0, -sin(a))        # Blender (x, y) devient (x, -z)
				var p := corps.patte("cuisse_%d" % k, "tibia_%d" % k, d * 0.5 + Vector3(0, 0.02, 0), d * 1.35, 1.5, 1.88, d, k)
				p.pole = d * 0.8 + Vector3.UP * 0.6
			corps.portee_rayon = 3.0
		"tisseuse":
			for i in 3:
				var z: float = [0.34, -0.02, -0.36][i]
				for x in [-1.0, 1.0]:
					var n := "%d%s" % [i, "g" if x < 0 else "d"]
					var p := corps.patte("cuisse_" + n, "tibia_" + n, Vector3(x * 0.56, 0, z), Vector3(x * (1.55 if i == 1 else 1.35), 0.0, [1.25, -0.05, -1.35][i]), 0.9, 1.3, Vector3.UP, (i + (0 if x < 0 else 1)) % 2)
					p.pole = Vector3(x * 0.25, 1.0, 0)
		"guetteur":
			_rayon_vise = MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = 0.012
			cy.bottom_radius = 0.012
			cy.height = 1.0
			cy.radial_segments = 5
			_rayon_vise.mesh = cy
			_rayon_vise.material_override = Vfx.mat_lumiere(ALERTE, 0.85)
			_rayon_vise.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_rayon_vise.top_level = true
			_rayon_vise.visible = false
			add_child(_rayon_vise)
	_lampe = OmniLight3D.new()
	_lampe.light_color = ALERTE if espece == "guetteur" else (Color(1.0, 0.45, 0.2) if espece == "tisseuse" else PLASMA)
	_lampe.light_energy = 0.35
	_lampe.omni_range = 5.0
	_lampe.shadow_enabled = false
	_lampe.distance_fade_enabled = true
	_lampe.distance_fade_begin = 40.0
	_lampe.distance_fade_length = 15.0
	_lampe.position = Vector3(0, float(MODELES[espece][5]) * 0.5, 1.3)
	corps.add_child(_lampe)


# ---------------------------------------------------------------- coups reçus

func _rayon() -> float:
	return MODELES[espece][3]


func milieu() -> Vector3:
	return global_position + Vector3.UP * (0.0 if espece == "guetteur" else float(MODELES[espece][5]) * 0.55)


func subir(degats: float, impulsion: Vector3, point := Vector3.INF) -> void:
	if mort or Reseau.coup(self, degats, impulsion, point):
		return
	if not alerte and degats < pv:
		_crier()
	alerte = true
	degats = _reveil_coup(degats)
	# le bouclier du milicien arrête la moitié des coups de face, sauf quand il tire
	if espece == "milicien" and action == "" and impulsion.length() > 0.1 and impulsion.normalized().dot(corps.global_basis.z) < -0.3:
		degats *= 0.55
		Vfx.gerbe(get_parent(), milieu() + corps.global_basis.z * 0.6, "magie", 6, 0.4, Color(0.3, 0.7, 1.0))
	if elite:
		degats = elite.recevoir(degats, impulsion)
	pv -= degats
	touche.emit(self, degats)
	get_tree().call_group("joueur", "credit_degats", minf(degats, maxf(pv + degats, 0.0)))
	_cumul += degats
	if _t_chiffre <= 0.0 or degats >= 25.0:
		Vfx.nombre(get_parent(), milieu() + Vector3.UP * 0.8, _cumul)
		_cumul = 0.0
		_t_chiffre = 0.3
	projeter(impulsion)
	corps.flash()
	_coup = 0.3
	if degats > 3.0:
		Vfx.gerbe(get_parent(), milieu(), "etincelles", 8 + int(minf(degats * 0.3, 20.0)), 0.6)
		Bruits.jouer(self, "metal", milieu(), randf_range(0.9, 1.2))
	if pv <= 0.0:
		succomber()


func succomber() -> void:
	mort = true
	vaincu.emit(self)
	if elite:
		elite.mourir()
	_detruire()


func clignoter() -> void:
	corps.flash()
	_coup = 0.3


func _detruire() -> void:
	var m := milieu()
	corps.eclater(get_parent(), _recul, 1.0)
	Vfx.boule(get_parent(), m, Color(1.0, 0.5, 0.15), 1.6 + _rayon(), 0.35)
	Vfx.gerbe(get_parent(), m, "feu", 18, 0.7)
	Vfx.gerbe(get_parent(), m, "etincelles", 40, 1.0)
	Vfx.gerbe(get_parent(), m, "fumee", 10, 0.8)
	Vfx.flash(get_parent(), m, Color(1.0, 0.55, 0.2), 5.0, 9.0, 0.3)
	Bruits.jouer(get_parent(), "impact", m, 0.8, 2.0)
	if horde and horde.has_method("gemme"):
		horde.gemme(global_position, _xp)
	queue_free()


func projeter(impulsion: Vector3) -> void:
	var p := impulsion
	p.y = 0.0
	_recul += p * float({"guetteur": 0.8, "limier": 0.6, "milicien": 0.4, "tisseuse": 0.2, "boulet": 0.55, "echassier": 0.15}[espece])
	if impulsion.length() > 8.0 and action in ["vise", "bond_prep", "elan"]:
		_finir(0.8)                            # un gros coup casse sa visée
	_etourdi = maxf(_etourdi, minf(impulsion.length() * 0.02, 0.35))


func geler(t: float) -> void:
	_gel = maxf(_gel, t * 0.7)
	_finir(0.5)
	corps.flash(0.12)


func _crier() -> void:
	_cri = 0.7
	if is_inside_tree():
		Bruits.jouer(self, "bip", milieu(), 1.0 if espece != "tisseuse" else 0.6)
		# ils se préviennent par radio
		for n in get_tree().get_nodes_in_group("monstres"):
			var r := n as Robot
			if r and r != self and not r.alerte and r.global_position.distance_to(global_position) < 26.0:
				r.alerte = true
				r._cri = randf_range(0.4, 0.9)


func _finir(attente: float) -> void:
	action = ""
	_at = 0.0
	_attente = attente
	_bas = 0.0
	if _rayon_vise:
		_rayon_vise.visible = false


func _agir(a: String) -> void:
	if Reseau.retenir(self, "_agir", [a]):
		return
	action = a
	_at = 0.0
	_suite = 0
	_a_touche = false
	# ce qui se prépare s'annonce
	var tient := func() -> bool: return action == a
	match [espece, a]:
		["limier", "coup"]:
			Alerte.prevenir(self, 0.5, {"rayon": 2.4, "tient": tient, "reste": 0.15})
		["limier", "bond_prep"]:
			_annonce = Alerte.prevenir(self, 0.5, {"longueur": 9.5, "large": 1.3, "avance": 12.0, "reste": 0.7, "sens": func() -> Vector3: return joueur.global_position - global_position if joueur else Vector3.FORWARD,
				"tient": func() -> bool: return action in ["bond_prep", "bond"]})
		["boulet", "elan"]:
			_annonce = Alerte.prevenir(self, 0.75, {"longueur": 14.0, "large": 1.3, "avance": 15.0, "reste": 0.95, "sens": func() -> Vector3: return _dir,
				"tient": func() -> bool: return action in ["elan", "roule"]})
		["milicien", "coup"]:
			Alerte.prevenir(self, 0.55, {"rayon": 3.4, "tient": tient, "reste": 0.2})
		["milicien", "vise"]:
			Alerte.prevenir(self, 0.95, {"muet": true, "tient": tient})
		["guetteur", "vise"]:
			Alerte.prevenir(self, 0.75, {"muet": true, "tient": tient})


var _annonce: Alerte.Anneau


## Une parade nette le dérègle un instant
func etre_pare() -> void:
	_finir(1.4)
	corps.flash(0.12)
	Vfx.gerbe(get_parent(), milieu(), "etincelles", 24, 0.9)
	_etourdi = maxf(_etourdi, 1.4)


# ---------------------------------------------------------------- vie

func _physics_process(dt: float) -> void:
	if mort:
		return
	_t += dt
	_t_chiffre -= dt
	if _suspendu(dt):
		if action != "":
			_finir(0.4)
		return
	_cri = maxf(_cri - dt, 0.0)
	_coup = maxf(_coup - dt, 0.0)
	_etourdi = maxf(_etourdi - dt, 0.0)
	if _dodeliner(dt):
		_gel = maxf(_gel, 0.05)                # en veille
	if _gel > 0.0:
		_gel -= dt
		velocity = Vector3(0, velocity.y - 24.0 * dt if espece != "guetteur" else 0.0, 0)
		move_and_slide()
		return
	var e := joueur.global_position - global_position if joueur else Vector3(0, 0, 99)
	var plat := Vector3(e.x, 0, e.z)
	var dist := plat.length()
	var vers := plat / dist if dist > 0.01 else Vector3.FORWARD
	if aveugle or fumee:
		if alerte:
			alerte = false
			_finir(1.0)
	elif not alerte and dist < eveil and absf(e.y) < 9.0:
		_vu_t -= dt
		if _vu_t <= 0.0:
			_vu_t = 0.3
			if voit():
				alerte = true
				_crier()
	elif alerte and dist > maxf(eveil, 20.0) * 2.6:
		alerte = false
		_finir(1.0)
	if alerte:
		_vu_t -= dt
		if _vu_t <= 0.0:
			_vu_t = 0.25
			_vu = voit()
	var v := Vector3.ZERO
	if _cri <= 0.0 and _etourdi <= 0.0:
		if alerte:
			_at += dt
			_attente -= dt * rythme
			v = call("_" + espece, dt, vers, dist, e)
		else:
			v = _patrouille(dt)
	_deplacer(dt, v, vers if alerte else v.normalized())
	_animer(dt)
	# abîmé, il fume et crache des étincelles
	if pv < pv_max * 0.4:
		_fumee_t -= dt
		if _fumee_t <= 0.0:
			_fumee_t = randf_range(0.25, 0.6)
			Vfx.gerbe(get_parent(), milieu(), "etincelles" if randf() < 0.5 else "fumee", 4, 0.35)


## Le héros est-il en vue ? (les murs arrêtent les tirs)
func voit() -> bool:
	if joueur == null or not is_inside_tree():
		return false
	var q := PhysicsRayQueryParameters3D.create(milieu(), joueur.global_position + Vector3.UP * 0.9, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _patrouille(dt: float) -> Vector3:
	_balade_t -= dt
	if _balade_t <= 0.0:
		_balade_t = randf_range(2.0, 5.0)
		var but := maison + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9)) - global_position
		but.y = 0.0
		_balade = but.normalized() * 0.32 if randf() < 0.7 and but.length() > 1.0 else Vector3.ZERO
	return _balade * _vitesse


## Y a-t-il un sol devant ? (il ne se jette pas du haut d'une terrasse)
func _sol_devant(d: Vector3) -> bool:
	var p := global_position + d * (_rayon() + 0.9)
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2, p + Vector3.DOWN * 3.2, 1)
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _deplacer(dt: float, v: Vector3, face: Vector3) -> void:
	_allure = _allure.lerp(v, 1.0 - exp(-dt * (3.0 if espece == "guetteur" else 7.0)))
	if espece != "guetteur" and action != "bond" and _allure.length() > 0.3:
		_pas_ -= dt
		if _pas_ <= 0.0:
			_pas_ = 0.12
			if not _sol_devant(_allure.normalized()):
				_allure = Vector3.ZERO
				_balade = Vector3.ZERO
				_coince = 0.5
	_coince = maxf(_coince - dt, 0.0)
	if _coince > 0.0 and action != "bond":
		_allure = Vector3.ZERO
	# contre un mur, il glisse le long
	if is_on_wall() and v.length() > 0.5:
		var n := get_wall_normal()
		var cote := n.cross(Vector3.UP) * (1.0 if get_instance_id() % 2 else -1.0)
		_allure = _allure.lerp(cote * v.length(), 1.0 - exp(-dt * 6.0))
	_recul = _recul.move_toward(Vector3.ZERO, 22.0 * dt)
	_poussee = _poussee.move_toward(Vector3.ZERO, 12.0 * dt)
	var w := _allure + _recul + _poussee
	velocity.x = w.x
	velocity.z = w.z
	if espece == "guetteur":
		velocity.y = w.y
	elif action == "bond" and _at < 0.65:
		velocity.y -= 18.0 * dt
	elif is_on_floor() and velocity.y <= 0.5:      # (sinon il est en train de bondir)
		velocity.y = -0.5
	else:
		velocity.y -= 24.0 * dt
	move_and_slide()
	if face.length() > 0.1 and action != "bond":
		_cap = lerp_angle(_cap, atan2(face.x, face.z), 1.0 - exp(-dt * (5.0 if espece != "tisseuse" else 3.0)))


func _tirer(p: Vector3, but: Vector3, vit: float, k: float, taille: float, o := {}) -> void:
	var d := (but - p).normalized()
	var q := {"taille": taille, "rayon": 0.5 + taille, "vie": 3.0, "force": 4.0}
	q.merge(o, true)
	Danger.tir(get_parent(), p, d * vit, _degats * k, joueur, o.get("teinte", PLASMA), q)
	Vfx.flash(get_parent(), p, o.get("teinte", PLASMA), 2.5, 5.0, 0.12)
	Bruits.jouer(self, "laser", p, randf_range(0.9, 1.1) * (1.0 if taille < 0.2 else 0.55))


# ---------------------------------------------------------------- chaque modèle

## Il tourne en l'air autour du héros, le désigne au laser, puis lâche une rafale
func _guetteur(dt: float, vers: Vector3, dist: float, e: Vector3) -> Vector3:
	var cote := vers.cross(Vector3.UP) * (1.0 if get_instance_id() % 2 else -1.0)
	var v := cote * _vitesse * 0.55 + vers * clampf(dist - 9.0, -3.0, 4.0) * 1.3
	v.y = clampf(e.y + 4.2 + sin(_t * 1.6) * 0.5, -4.0, 4.0) * 1.8
	match action:
		"":
			if _attente <= 0.0 and dist < 17.0 and _vu:
				_agir("vise")
				Bruits.jouer(self, "servo", milieu(), 1.3)
		"vise":
			v *= 0.35
			var but := joueur.global_position + Vector3.UP * 0.9
			_but_laser(but)
			if not _vu:
				_finir(0.6)
			elif _at > 0.75:
				_agir("tire")
				_rayon_vise.visible = false
				_dir = but
		"tire":
			v *= 0.2
			if _suite < 3 and _at > _suite * 0.13:
				_suite += 1
				var c := joueur as CharacterBody3D
				_tirer(_bouche, joueur.global_position + Vector3.UP * 0.9 + (c.velocity * 0.12 if c else Vector3.ZERO), 24.0, 0.7, 0.13, {"teinte": Color(1.0, 0.2, 0.12)})
			if _at > 0.6:
				_finir(randf_range(1.6, 3.0))
	return v


func _but_laser(but: Vector3) -> void:
	var d := but - _bouche
	_rayon_vise.visible = fmod(_at, 0.12) < 0.09 or _at < 0.5
	_rayon_vise.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(1.0 + _at * 2.0, d.length(), 1.0 + _at * 2.0)), _bouche + d * 0.5)


## Il court, tourne autour de sa proie, se ramasse et bondit
func _limier(dt: float, vers: Vector3, dist: float, _e: Vector3) -> Vector3:
	match action:
		"":
			if dist < 2.0:
				if _attente < 0.6:
					_agir("coup")
				return Vector3.ZERO
			if _attente <= 0.0 and dist > 3.5 and dist < 9.5 and _vu and is_on_floor():
				_agir("bond_prep")
				Bruits.jouer(self, "servo", milieu(), 0.8)
				return Vector3.ZERO
			if _attente <= 0.0 and dist <= 3.5:
				return vers * _vitesse             # trop près pour bondir : il vient mordre (sinon il tournait autour sans jamais attaquer)
			if dist < 7.0:
				return (vers * 0.35 + vers.cross(Vector3.UP) * (1.0 if get_instance_id() % 2 else -1.0)) * _vitesse * 0.75
			return vers * _vitesse
		"bond_prep":
			_bas = minf(_at / 0.4, 1.0)
			if _at > 0.5:
				_agir("bond")
				_bas = 0.0
				var c := joueur as CharacterBody3D
				var but := joueur.global_position + (c.velocity * 0.25 if c else Vector3.ZERO) - global_position
				but.y = 0.0
				_dir = but.normalized()
				_allure = _dir * clampf(but.length() / 0.55, 7.0, 17.0)
				velocity.y = 6.2
				if is_instance_valid(_annonce):
					_annonce.avance = _allure.length()
				Bruits.jouer(self, "dash", milieu(), 1.2)
		"bond":
			if _heurter(1.2, 1.3, 7.0):
				Bruits.jouer(self, "metal", milieu(), 0.7)
			if _at > 0.3 and is_on_floor():
				Vfx.gerbe(get_parent(), global_position, "etincelles", 14, 0.5)
				_agir("repos")
			elif _at > 1.6:
				_agir("repos")
			return _allure if _at < 0.6 else _allure * 0.9
		"repos":
			_allure = _allure.move_toward(Vector3.ZERO, dt * 26.0)
			if _at > 0.55:
				_finir(randf_range(1.0, 2.2))
			return _allure
		"coup":
			_bas = 0.5 if _at < 0.45 else 0.0
			if _at > 0.5:
				_heurter(0.9, 2.1, 5.0)
			if _at > 0.75:
				_finir(randf_range(0.9, 1.5))
	return Vector3.ZERO


## Il garde ses distances derrière son bouclier, charge son canon (il se découvre), et repousse de près
func _milicien(dt: float, vers: Vector3, dist: float, _e: Vector3) -> Vector3:
	match action:
		"":
			if dist < 2.8:
				if _attente < 0.7:
					_agir("coup")
					Bruits.jouer(self, "servo", milieu(), 0.7)
				return Vector3.ZERO
			if _attente <= 0.0 and dist < 26.0 and _vu:
				_agir("vise")
				Bruits.jouer(self, "charge", milieu(), 1.0)
				return Vector3.ZERO
			if dist > 14.0 or not _vu:
				return vers * _vitesse * (1.5 if dist > 20.0 else 1.0)
			if dist < 7.0:
				return -vers * _vitesse * 0.8
			return vers.cross(Vector3.UP) * _vitesse * 0.6 * (1.0 if fmod(_t, 6.0) < 3.0 else -1.0)
		"vise":
			_lampe.light_energy = 0.35 + _at * 2.2
			if fmod(_at, 0.12) < dt:
				Vfx.gerbe(corps, _bouche, "magie", 2, 0.2 + _at * 0.2, PLASMA)
			if _at > 0.95:
				_agir("tire")
				var c := joueur as CharacterBody3D
				var but := joueur.global_position + Vector3.UP * 0.8 + (c.velocity * dist / 26.0 * 0.7 if c else Vector3.ZERO)
				_tirer(_bouche, but, 26.0, 1.1, 0.34, {"guide": 0.5, "fin": _eclat})
				_recul -= corps.global_basis.z * 3.0
				_suite = 1
		"tire":
			_lampe.light_energy = 0.35
			if _at > 0.7:
				_finir(randf_range(1.8, 3.2))
		"coup":
			# il arme son bouclier puis charge d'un pas
			if _at > 0.55 and _at < 0.85:
				_heurter(1.0, 2.6, 11.0)
				return vers * 7.0
			if _at > 1.1:
				_finir(randf_range(0.8, 1.5))
	return Vector3.ZERO


## Le plasma éclate là où il tombe
func _eclat(p: Vector3) -> void:
	Vfx.boule(get_parent(), p, PLASMA, 1.8, 0.3)
	Vfx.gerbe(get_parent(), p, "magie", 24, 1.0, PLASMA)
	Bruits.jouer(self, "impact", p, 1.3, -2.0)
	var j := victime()
	if j and j.global_position.distance_to(p) < 2.2 and j.has_method("subir"):
		j.subir(_degats * 0.5, (j.global_position - p).normalized() * 5.0 + Vector3.UP * 4.0)


## Elle avance en crabe, plante ses pattes avant, et décharge son condensateur en arcs électriques
func _tisseuse(_dt: float, vers: Vector3, dist: float, _e: Vector3) -> Vector3:
	match action:
		"":
			if _attente <= 0.0 and dist < 3.6:
				_agir("coup")
				_dir = joueur.global_position
				Danger.zone(get_parent(), _dir, 1.7, 0.7, _degats, joueur, _plante)
				Bruits.jouer(self, "servo", milieu(), 0.5)
				return Vector3.ZERO
			if _attente <= 0.0 and dist < 15.0 and _vu:
				_agir("decharge")
				Bruits.jouer(self, "charge", milieu(), 0.6)
				return Vector3.ZERO
			if dist > 3.0:
				return (vers + vers.cross(Vector3.UP) * sin(_t * 0.9) * 0.5) * _vitesse * (1.4 if dist > 12.0 else 1.0)
		"coup":
			if _at > 1.3:
				_finir(randf_range(0.8, 1.6))
		"decharge":
			_bas = minf(_at * 1.5, 1.0) * 0.6
			_lampe.light_energy = 0.8 + sin(_at * 40.0) * 0.5 + _at * 0.8
			if _suite < 4 and _at > 0.5 + _suite * 0.35:
				_suite += 1
				var c := joueur as CharacterBody3D
				var p := joueur.global_position + (Vector3(c.velocity.x, 0, c.velocity.z) * 0.55 if c else Vector3.ZERO)
				Danger.zone(get_parent(), p, 1.9, 0.75, _degats * 0.8, joueur, _arc)
			if _at > 2.6:
				_lampe.light_energy = 0.35
				_finir(randf_range(2.0, 3.4))
	return Vector3.ZERO


## Il tourne autour de sa proie, s'arrête, fait siffler sa roue sur place, puis fonce tout droit. Un mur, et il reste sonné.
func _boulet(dt: float, vers: Vector3, dist: float, _e: Vector3) -> Vector3:
	match action:
		"":
			if _attente <= 0.0 and dist < 12.0 and _vu and is_on_floor():
				_dir = vers
				_agir("elan")
				Bruits.jouer(self, "charge", milieu(), 1.5)
				return Vector3.ZERO
			if dist < 6.0:
				return (vers.cross(Vector3.UP) * (1.0 if get_instance_id() % 2 else -1.0) - vers * 0.4) * _vitesse * 0.8
			return (vers + vers.cross(Vector3.UP) * sin(_t * 1.3) * 0.6) * _vitesse
		"elan":
			if _at < 0.4:                      # il vise encore un peu, puis sa route est tracée
				_dir = _dir.slerp(vers, 1.0 - exp(-dt * 9.0)).normalized()
			_lampe.light_energy = 0.4 + _at * 2.5
			if fmod(_at, 0.1) < dt:
				Vfx.gerbe(get_parent(), global_position + Vector3.UP * 0.1 - _dir * 0.5, "etincelles", 6, 0.6)
			if _at > 0.75:
				_agir("roule")
				_allure = _dir * 15.0
				Bruits.jouer(self, "dash", milieu(), 0.7)
		"roule":
			if _heurter(1.2, 1.35, 9.0):
				Bruits.jouer(self, "metal", milieu(), 0.6)
			if fmod(_at, 0.12) < dt:
				Vfx.gerbe(get_parent(), global_position + Vector3.UP * 0.1, "etincelles", 4, 0.4)
			if is_on_wall() and _at > 0.08 and get_wall_normal().dot(_dir) < -0.5:
				Bruits.jouer(self, "choc", milieu(), 1.2)
				Vfx.gerbe(get_parent(), milieu() + _dir * 0.6, "etincelles", 26, 1.0)
				_lampe.light_energy = 0.35
				_finir(1.6)
				_etourdi = maxf(_etourdi, 1.5)
				return Vector3.ZERO
			if _at > 0.95:
				_lampe.light_energy = 0.35
				_finir(randf_range(1.4, 2.4))
			_allure = _dir * 15.0
			return _allure
	return Vector3.ZERO


## Il garde ses distances du haut de ses pattes : un long rayon tracé au sol, ou un coup de pied quand on vient dessous
func _echassier(_dt: float, vers: Vector3, dist: float, _e: Vector3) -> Vector3:
	match action:
		"":
			if _attente <= 0.0 and dist < 3.6:
				_agir("coup")
				_dir = joueur.global_position
				Danger.zone(get_parent(), _dir, 2.0, 0.85, _degats, joueur, _plante)
				Bruits.jouer(self, "servo", milieu(), 0.45)
				return Vector3.ZERO
			if _attente <= 0.0 and dist < 17.0 and _vu:
				_agir("vise")
				_ligne(vers, 1.0)
				Bruits.jouer(self, "charge", milieu(), 0.75)
				return Vector3.ZERO
			if dist > 13.0 or not _vu:
				return vers * _vitesse * (1.5 if dist > 20.0 else 1.0)
			if dist < 7.0:
				return -vers * _vitesse
			return vers.cross(Vector3.UP) * _vitesse * 0.6 * (1.0 if fmod(_t, 9.0) < 4.5 else -1.0)
		"coup":
			if _at > 1.5:
				_finir(randf_range(0.8, 1.6))
		"vise":
			_lampe.light_energy = 0.5 + _at * 2.0
			# un deuxième trait suit le premier, là où l'on s'est réfugié
			if _suite == 0 and _at > 0.7:
				_suite = 1
				_ligne(vers, 1.0)
			if _at > 2.1:
				_lampe.light_energy = 0.35
				_finir(randf_range(1.8, 3.0))
	return Vector3.ZERO


func _ligne(vers: Vector3, delai: float) -> void:
	var o := global_position + vers * 1.2
	Danger.bande(get_parent(), o, vers, 18.0, 0.85, delai, _degats * 0.9, joueur, func(_p: Vector3) -> void:
		if mort or not is_inside_tree():
			return
		var fin := Danger.au_sol(o + vers * 17.0)
		Vfx.eclair(get_parent(), _bouche, Danger.au_sol(o) + Vector3.UP * 0.1, PLASMA, 0.1, 0.25)
		for k in 5:
			var p := Danger.au_sol(o + vers * (1.5 + k * 3.6))
			Vfx.gerbe(get_parent(), p + Vector3.UP * 0.15, "magie", 9, 0.8, PLASMA)
			Vfx.gerbe(get_parent(), p + Vector3.UP * 0.15, "etincelles", 8, 0.7)
		Vfx.eclair(get_parent(), _bouche, fin, Color(0.85, 0.8, 1.0), 0.14, 0.28)
		Vfx.flash(get_parent(), o + vers * 5.0 + Vector3.UP, PLASMA, 4.0, 10.0, 0.2)
		Bruits.jouer(self, "laser", o + vers * 5.0, 0.45, 2.0))


func _plante(p: Vector3) -> void:
	Vfx.gerbe(get_parent(), p + Vector3.UP * 0.2, "poussiere", 14, 0.6)
	Vfx.gerbe(get_parent(), p + Vector3.UP * 0.2, "etincelles", 22, 0.9)
	Bruits.jouer(self, "choc", p, 0.9, 2.0)


func _arc(p: Vector3) -> void:
	var h := corps.global_transform * Vector3(0, 0.7, -0.88)
	Vfx.eclair(get_parent(), h, p, PLASMA, 0.16, 0.3)
	Vfx.eclair(get_parent(), h, p, Color(0.85, 0.85, 1.0), 0.05, 0.22)
	Vfx.gerbe(get_parent(), p, "etincelles", 20, 0.9)
	Vfx.flash(get_parent(), p + Vector3.UP, PLASMA, 4.0, 8.0, 0.2)
	Bruits.jouer(self, "tonnerre", p, 1.7, -7.0)


# ---------------------------------------------------------------- animation

func _animer(dt: float) -> void:
	corps.rotation.y = _cap
	var v := Vector3(velocity.x, 0, velocity.z)
	var inv := corps.global_basis.inverse()
	var loc := inv * v
	var secoue := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _coup * 0.12
	# la tête suit le héros
	var but := Vector3.ZERO
	if alerte and joueur:
		var d := inv * (joueur.global_position + Vector3.UP * 0.9 - milieu())
		but = Vector3(clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -0.9, 0.9), clampf(atan2(d.x, d.z), -1.1, 1.1), 0)
	else:
		but = Vector3(0, sin(_t * 0.8) * 0.7, 0)
	_regard = _regard.lerp(but, 1.0 - exp(-dt * 8.0))
	match espece:
		"guetteur":
			_penche = _penche.lerp(Vector3(loc.z, 0, -loc.x) * 0.055, 1.0 - exp(-dt * 5.0))
			var b := Basis.from_euler(_penche + secoue)
			var o := Vector3(0, sin(_t * 2.3) * 0.05, 0)
			corps.placer("corps", Transform3D(b, o))
			corps.placer("tete", Transform3D(b * Basis(Vector3.UP, _regard.y) * Basis(Vector3.RIGHT, _regard.x), o + b * Vector3(0, -0.1, 0.2)))
			_bouche = (corps.pieces["tete"] as Node3D).global_transform * Vector3(0.13 if _suite % 2 else -0.13, -0.12, 0.32)
		"limier":
			var court := clampf(v.length() / _vitesse, 0.0, 1.3)
			corps.marcher(dt, v, 0.7 + 0.5 * court, 0.14 + 0.1 * court, lerpf(0.24, 0.12, clampf(court, 0.0, 1.0)), 0.05)
			if action == "bond" and not is_on_floor():
				# en l'air : pattes tendues devant et derrière
				for p in corps.pattes:
					p.pos = corps.global_transform * Vector3(p.repos.x, 0.25, p.repos.z + signf(p.repos.z) * 0.32)
					p.t = 1.0
			_penche = _penche.lerp(Vector3(-0.22 if action == "bond" and velocity.y > 0.0 else (0.2 if action == "bond" else _bas * 0.14), 0, -loc.x * 0.02), 1.0 - exp(-dt * 10.0))
			var h := Vector3(0, 0.78 + corps.hauteur_sol * 0.7 - _bas * 0.24 + sin(_t * 14.0) * 0.02 * court, -_bas * 0.12)
			var b := Basis.from_euler(_penche + secoue)
			corps.plier(h, b)
			corps.placer("corps", Transform3D(b, h))
			var bt := b * Basis(Vector3.UP, _regard.y * 0.6) * Basis(Vector3.RIGHT, _regard.x * 0.7 + 0.1)
			var ot := h + b * Vector3(0, 0.06, 0.78)
			corps.placer("tete", Transform3D(bt, ot))
			var ouvre := 0.5 if action in ["bond", "coup"] else (0.12 + 0.06 * sin(_t * 9.0) if alerte else 0.0)
			corps.placer("machoire", Transform3D(bt * Basis(Vector3.RIGHT, ouvre), ot + bt * Vector3(0, -0.08, 0.08)))
		"milicien":
			corps.marcher(dt, v, 0.95, 0.16, 0.3, 0.1)
			var bal := sin(_t * 5.5) * clampf(v.length() / 3.0, 0.0, 1.0)
			var h := Vector3(0, 1.13 + corps.hauteur_sol * 0.6 - absf(bal) * 0.03, 0)
			_penche = _penche.lerp(Vector3(clampf(loc.z * 0.03, -0.12, 0.2) + (0.25 if action == "coup" and _at > 0.4 and _at < 0.8 else 0.0), 0, -loc.x * 0.025), 1.0 - exp(-dt * 7.0))
			corps.plier(h)
			corps.placer("bassin", Transform3D(Basis(Vector3.UP, bal * 0.08), h))
			var bt := Basis(Vector3.UP, _regard.y * 0.5 - bal * 0.1) * Basis.from_euler(_penche + secoue)
			var ot := h + bt * Vector3(0, 0.24, 0)
			corps.placer("torse", Transform3D(bt, ot))
			corps.placer("tete", Transform3D(bt * Basis(Vector3.UP, _regard.y * 0.5) * Basis(Vector3.RIGHT, _regard.x * 0.6), ot + bt * Vector3(0, 0.66, 0.01)))
			# bras gauche : bouclier levé ; bras droit : canon
			var mg := Vector3(-0.3, 0.12, 0.62)
			var md := Vector3(0.5, -0.38 + bal * 0.05, 0.2 - bal * 0.15)
			if alerte and action in ["vise", "tire"]:
				mg = Vector3(-0.62, -0.1, 0.2)
				var cible := (corps.global_transform * Transform3D(bt, ot)).affine_inverse() * (joueur.global_position + Vector3.UP * 0.9)
				md = Vector3(0.43, 0.42, 0.0) + (cible - Vector3(0.43, 0.42, 0.0)).normalized() * (0.88 - (0.25 * exp(-_at * 8.0) if action == "tire" else 0.0))
			elif not alerte:
				mg = Vector3(-0.5, -0.38 - bal * 0.05, 0.12 + bal * 0.15)
			elif action == "coup":
				mg = Vector3(-0.35, 0.2, 0.35 if _at < 0.4 else 0.85)
			_main_g = _main_g.lerp(mg, 1.0 - exp(-dt * 12.0))
			_main_d = _main_d.lerp(md, 1.0 - exp(-dt * 14.0))
			corps.membre("bras_g", "avant_g", ot + bt * Vector3(-0.43, 0.42, 0), ot + bt * _main_g, 0.38, 0.5, bt * Vector3(-0.5, -0.6, -0.8))
			corps.membre("bras_d", "avant_d", ot + bt * Vector3(0.43, 0.42, 0), ot + bt * _main_d, 0.38, 0.52, bt * Vector3(0.6, -0.7, -0.6))
			_bouche = (corps.pieces["avant_d"] as Node3D).global_transform * Vector3(0, -0.66, 0)
		"tisseuse":
			corps.marcher(dt, v, 1.1, 0.35, 0.2, 0.0)
			_penche = _penche.lerp(Vector3(-0.25 if action == "coup" and _at < 0.7 else (0.12 if action == "coup" else 0.0), 0, 0), 1.0 - exp(-dt * 9.0))
			var h := Vector3(0, 1.05 + corps.hauteur_sol * 0.8 - _bas * 0.35 + sin(_t * 3.0) * 0.03, 0)
			var b := Basis.from_euler(_penche + secoue + Vector3(0, _regard.y * 0.25, 0))
			if action == "coup" and _at < 0.95:
				# les deux pattes avant se lèvent, puis s'abattent
				var u := clampf((_at - 0.5) / 0.2, 0.0, 1.0)
				for k in 2:
					var p := corps.pattes[k]
					p.t = 1.0
					p.pos = (corps.global_transform * Vector3(p.repos.x * 0.6, 2.1, 1.6)).lerp(Danger.au_sol(_dir) + corps.global_basis.x * p.repos.x * 0.25, u * u)
			corps.plier(h, b)
			corps.placer("corps", Transform3D(b, h))
		"boulet":
			var av := loc.z if action != "elan" else 0.0
			_tour_roue += av * dt / 0.74 + (26.0 * dt * minf(_at * 2.0, 1.0) if action == "elan" else 0.0)
			_penche = _penche.lerp(Vector3(clampf(loc.z * 0.02, -0.1, 0.3) - (0.2 if action == "elan" else 0.0), 0, clampf(-loc.x * 0.05, -0.35, 0.35)), 1.0 - exp(-dt * 7.0))
			var o := Vector3(0, 0.74 + (absf(sin(_t * 31.0)) * 0.03 if action == "elan" else 0.0), 0)
			if _etourdi > 0.4:
				_penche.z += sin(_t * 9.0) * 0.08
			var b := Basis(Vector3(0, 0, 1), _penche.z)
			corps.placer("roue", Transform3D(b * Basis(Vector3.RIGHT, _tour_roue), o))
			corps.placer("corps", Transform3D(b * Basis.from_euler(Vector3(_penche.x + _regard.x * 0.6, _regard.y * 0.25, 0) + secoue), o))
		"echassier":
			corps.marcher(dt, v, 1.2, 0.5, 0.32, 0.0)
			_penche = _penche.lerp(Vector3(loc.z * 0.02, 0, -loc.x * 0.02), 1.0 - exp(-dt * 5.0))
			var h := Vector3(0, 2.65 + clampf(corps.hauteur_sol, -0.8, 0.8) * 0.8 + sin(_t * 1.7) * 0.05, 0)
			var b := Basis.from_euler(_penche + secoue)
			if action == "coup" and _at < 1.1:
				# la patte la plus proche se lève haut, puis s'abat
				var u := clampf((_at - 0.62) / 0.2, 0.0, 1.0)
				var p := corps.pattes[0]
				for q in corps.pattes:
					if (corps.global_transform * q.repos).distance_to(_dir) < (corps.global_transform * p.repos).distance_to(_dir):
						p = q
				p.t = 1.0
				p.pos = (corps.global_transform * (p.repos * 1.1 + Vector3.UP * 2.1 * minf(_at * 3.0, 1.0))).lerp(Danger.au_sol(_dir), u * u)
			corps.plier(h, b)
			corps.placer("corps", Transform3D(b, h))
			var bt := b * Basis(Vector3.UP, _regard.y * 0.8) * Basis(Vector3.RIGHT, _regard.x + 0.1)
			var ot := h + b * Vector3(0, -0.12, 0.34)
			corps.placer("tete", Transform3D(bt, ot))
			_bouche = corps.global_transform * (ot + bt * Vector3(0, -0.02, 0.5))


var _tour_roue := 0.0
var _main_g := Vector3(-0.4, -0.3, 0.2)
var _main_d := Vector3(0.4, -0.3, 0.2)
