class_name Cible
extends CharacterBody3D

static var force := 1.0                  # mode développeur : multiplie les dégâts reçus
## Un mannequin ou un ennemi de l'arène : personnage Human avec capsule Jolt, points de vie,
## ragdoll physique quand il prend un gros coup, puis il se relève (ou meurt, puis revient).

signal touche(cible: Cible, degats: float)
signal vaincu(cible: Cible)

const COUCHE := 4          # couche 3 : ennemis

var human: Human
var ragdoll: Ragdoll
var specialite := "combattant"
var niveau := 1
var pv_max := 100.0
var pv := 100.0
var hostile := false
var mort := false
var joueur: Node3D
var _forme: CollisionShape3D
var _t_ragdoll := 0.0
var _t_coup := 0.0
var _t_reapparition := 0.0
var _depart := Vector3.ZERO
var _etourdi := 0.0
var _anim_coup := 0.0
var _cumul := 0.0
var _t_chiffre := 0.0
var _gel := 0.0
var _poussee := Vector3.ZERO      # traction extérieure (gravité d'un sort)
var _glacon: MeshInstance3D
var _faible := 1.0               # affaibli : dégâts reçus multipliés (talents)
var _faible_t := 0.0
var dodo := 0.0                  # secondes de sommeil restantes (rune Lune, veilleuse)
var _somnole := 0.0              # 0 à 1 : à 1 il s'endort
var _zzz: Label3D
var envol := 0.0                 # secondes qu'il lui reste en l'air
var envol_haut := 2.6
var danse := 0.0
var _envol_y := 0.0
var _suspens := false


func setup(look: Dictionary, est_hostile := false, spe := "combattant", niv := 1) -> void:
	hostile = est_hostile
	specialite = spe
	niveau = niv
	pv_max = Specialites.pv_max([spe], [niv])
	pv = pv_max
	collision_layer = COUCHE
	collision_mask = 1 | 2 | 4 | 16
	_forme = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.78
	_forme.shape = cap
	_forme.position.y = 0.89
	add_child(_forme)
	# tenue selon la spécialité (armures fabriquées dans Blender) ; le corps doit être celui sur lequel elle a été modelée
	var tenue: String = {"combattant": "guerrier", "policier": "paladin", "magicien": "magicien", "scientifique": "scientifique", "athlete": "athlete", "medecin": "scientifique"}.get(spe, "") if est_hostile else ""
	if tenue != "":
		look = look.duplicate()
		look.sex = "f" if tenue in ["scientifique", "athlete"] else "m"
		look.hair = "" if tenue in ["magicien", "guerrier", "paladin"] else look.get("hair", "")
	human = Human.new()
	add_child(human)
	human.setup(look)
	ragdoll = Ragdoll.new(human)
	if tenue != "":
		human.armure(tenue)
	human.play("Sword_Idle" if hostile else "Idle", 0.0)
	add_to_group("cibles")
## (l'étiquette métier / niveau / vie est dessinée par le HUD, voir hud.gd)
func _maj_etiquette() -> void:
	pass


func _ready() -> void:
	_depart = global_position


## Celui que ses coups peuvent toucher ici : à plusieurs, chacun juge les coups reçus par son propre héros (voir Reseau)
func victime() -> Node3D:
	return Reseau.victime(joueur)


## Le bref éclat blanc d'un coup reçu
func clignoter() -> void:
	pass


func au_sol() -> bool:
	return ragdoll.actif


## Reçoit un coup : dégâts, et ragdoll si l'impulsion est forte (ou s'il meurt).
func subir(degats: float, impulsion: Vector3, point := Vector3.INF) -> void:
	if mort and not ragdoll.actif:
		return
	degats = _reveil_coup(degats)
	pv -= degats
	touche.emit(self, degats)
	get_tree().call_group("joueur", "credit_degats", minf(degats, maxf(pv + degats, 0.0)))
	_maj_etiquette()
	_cumul += degats
	if _t_chiffre <= 0.0 or degats >= 25.0:
		var ou := ragdoll.centre() + Vector3.UP * 0.6 if ragdoll.actif else global_position + Vector3.UP * 2.1
		Vfx.nombre(get_parent(), ou, _cumul)
		_cumul = 0.0
		_t_chiffre = 0.4
	_anim_coup = 0.18
	if pv <= 0.0 and not mort:
		mort = true
		vaincu.emit(self)
		_maj_etiquette()
		_t_reapparition = 6.0
	if ragdoll.actif:
		ragdoll.pousser(impulsion, point)
		_t_ragdoll = maxf(_t_ragdoll, 2.5)
	elif impulsion.length() > 4.0 or mort:
		_tomber(impulsion, point)
	else:
		human.play("Hit_Head" if randf() < 0.5 else "Hit_Chest", 0.05)
		_etourdi = 0.45
		velocity += impulsion * 0.4


## Où viser, et point du corps le plus proche de p (les boss, longs ou très grands, répondent autrement)
func milieu() -> Vector3:
	return ragdoll.centre() if ragdoll and ragdoll.actif else global_position + Vector3.UP


func point_proche(_p: Vector3) -> Vector3:
	return global_position


## À qui appartient ce corps physique ? (os de ragdoll, anneau de dragon…)
static func de(o: Object) -> Cible:
	var n: Node = o as Node
	while n and not (n is Cible):
		n = n.get_parent()
	return n as Cible


## Une force extérieure (trou noir…) l'entraîne, même debout
func attirer(v: Vector3) -> void:
	if not ragdoll.actif:
		_poussee += v


func faiblesse() -> float:
	return _faible if _faible_t > Time.get_ticks_msec() * 0.001 else 1.0


## Prend k fois les dégâts pendant t secondes
func affaiblir(k: float, t: float) -> void:
	var fin := Time.get_ticks_msec() * 0.001 + t
	_faible = maxf(k, _faible) if _faible_t > Time.get_ticks_msec() * 0.001 else k
	_faible_t = maxf(_faible_t, fin)


## Soulevé de terre pendant t secondes, à h mètres (bulles, geysers, pesanteur retournée) : il n'agit plus
func envoler(t: float, h := 2.6) -> void:
	if mort:
		return
	if envol <= 0.0:
		_envol_y = global_position.y
	envol = maxf(envol, t)
	envol_haut = h


## Il danse malgré lui (boule à facettes)
func danser(t: float) -> void:
	if not mort:
		danse = maxf(danse, t)


## À chaque image, chez ce qui peut décoller ou danser : vrai si le sort décide à sa place
func _suspendu(dt: float) -> bool:
	var c := (get("pantin") if get("pantin") else get("corps")) as Node3D
	if envol <= 0.0 and danse <= 0.0:
		if _suspens and c:
			c.rotation.z = 0.0
			c.position.y = 0.0
		_suspens = false
		return false
	_suspens = true
	var t := Time.get_ticks_msec() * 0.001 + float(get_instance_id() % 7)
	_etourdi = maxf(_etourdi, 0.2)
	if envol > 0.0:
		envol -= dt
		velocity = Vector3(0, clampf((_envol_y + envol_haut + sin(t * 2.0) * 0.2 - global_position.y) * 3.5, -5.0, 9.0), 0)
		if c:
			c.rotation.z = sin(t * 2.3) * 0.5
	else:
		danse -= dt
		velocity = Vector3(0, velocity.y - 20.0 * dt if not is_on_floor() else -0.5, 0)
		if c:
			c.rotation.y += dt * (7.0 if sin(t * 1.1) > 0.0 else -7.0)
			c.rotation.z = sin(t * 14.0) * 0.28
			c.position.y = absf(sin(t * 7.1)) * 0.35
	move_and_slide()
	return true


## Une dose de sommeil ; à 1 il s'endort. Le prochain coup le réveille, et fait le double.
func endormir(dose: float) -> void:
	if mort or dodo > 0.0:
		return
	_somnole += dose
	if _somnole >= 1.0:
		_somnole = 0.0
		dodo = 4.0
		if _zzz == null:
			_zzz = Label3D.new()
			_zzz.text = "Z z z"
			_zzz.font = load("res://assets/fonts/bc-800.woff2")
			_zzz.font_size = 72
			_zzz.outline_size = 22
			_zzz.pixel_size = 0.006
			_zzz.modulate = Color(0.8, 0.87, 1.0)
			_zzz.outline_modulate = Color(0.06, 0.07, 0.2)
			_zzz.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			_zzz.top_level = true
			add_child(_zzz)


## À chaque image, chez tous ceux qui peuvent dormir ; vrai s'il dort
func _dodeliner(dt: float) -> bool:
	_somnole = maxf(_somnole - dt * 0.08, 0.0)
	if dodo <= 0.0:
		return false
	dodo -= dt
	_etourdi = maxf(_etourdi, 0.15)
	if _zzz:
		_zzz.visible = dodo > 0.0
		_zzz.global_position = milieu() + Vector3(sin(dodo * 2.0) * 0.15, 1.3 + fmod(4.0 - dodo, 1.3) * 0.5, 0)
	return dodo > 0.0


## Le coup qui réveille
func _reveil_coup(degats: float) -> float:
	degats *= force
	degats *= faiblesse()
	if dodo <= 0.0 or degats <= 0.0:
		return degats
	dodo = 0.0
	_etourdi = 0.0
	if _zzz:
		_zzz.visible = false
	Vfx.onde(get_parent(), milieu(), Color(0.75, 0.82, 1.0), 2.2, 0.3)
	return degats * 2.0


## Gelé : ne bouge plus pendant t secondes, pris dans un bloc de glace
func geler(t: float) -> void:
	_gel = maxf(_gel, t)
	_etourdi = maxf(_etourdi, t)
	if _glacon == null:
		_glacon = MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.42
		c.bottom_radius = 0.5
		c.height = 2.0
		c.radial_segments = 7
		_glacon.mesh = c
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.7, 0.9, 1.0, 0.45)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.05
		m.emission_enabled = true
		m.emission = Color(0.3, 0.6, 1.0)
		m.emission_energy_multiplier = 0.4
		_glacon.material_override = m
		_glacon.position.y = 0.95
		add_child(_glacon)
	_glacon.visible = not ragdoll.actif
	if human.anim:
		human.anim.speed_scale = 0.0


func _tomber(impulsion: Vector3, point: Vector3) -> void:
	_forme.disabled = true
	if _glacon:
		_glacon.visible = false
	ragdoll.demarrer(impulsion, point, velocity)
	_t_ragdoll = 3.5


func _relever() -> void:
	var c := ragdoll.centre()
	ragdoll.arreter()
	global_position = Vector3(c.x, maxf(c.y - 0.95, global_position.y - 4.0), c.z)
	velocity = Vector3.ZERO
	_forme.disabled = false
	human.play("Jump_Land", 0.0)
	_etourdi = 0.6


func _physics_process(dt: float) -> void:
	var g := 9.8
	_anim_coup = maxf(_anim_coup - dt, 0.0)
	_t_chiffre -= dt
	if _gel > 0.0:
		_gel -= dt
		if _gel <= 0.0 or ragdoll.actif:
			_gel = 0.0
			if _glacon:
				_glacon.visible = false
			if human.anim:
				human.anim.speed_scale = 1.0
	if ragdoll.actif:
		if mort:
			_t_reapparition -= dt
			if _t_reapparition <= 0.0:
				ragdoll.arreter()
				global_position = _depart
				_forme.disabled = false
				pv = pv_max
				_maj_etiquette()
				mort = false
				human.play("Sword_Idle" if hostile else "Idle", 0.0)
			return
		_t_ragdoll -= dt
		if _t_ragdoll <= 0.0 and ragdoll.vitesse() < 0.8:
			_relever()
		return
	if global_position.y < -30.0:
		global_position = _depart
		velocity = Vector3.ZERO
	var cible_v := Vector3.ZERO
	_etourdi = maxf(_etourdi - dt, 0.0)
	_dodeliner(dt)
	_t_coup -= dt
	if hostile and joueur and _etourdi <= 0.0:
		var d := joueur.global_position - global_position
		d.y = 0.0
		var dist := d.length()
		if dist > 1.3 and dist < 30.0:
			cible_v = d / dist * 2.6
			human.play("Jog_Fwd", 0.2)
		elif dist <= 1.3:
			human.play("Sword_Idle", 0.2)
			if _t_coup <= 0.0:
				_t_coup = 1.3
				human.play("Punch_Cross", 0.08)
				_etourdi = 0.5
				get_tree().create_timer(0.3).timeout.connect(func():
					if not ragdoll.actif and joueur.global_position.distance_to(global_position) < 1.7 and joueur.has_method("subir"):
						joueur.subir(9.0, d.normalized() * 3.0))
		else:
			human.play("Sword_Idle", 0.3)
		if dist > 0.1:
			human.rotation.y = lerp_angle(human.rotation.y, atan2(d.x, d.z), 1.0 - exp(-dt * 8.0))
	elif _etourdi <= 0.0 and not hostile:
		human.play("Idle", 0.3)
	cible_v += _poussee
	_poussee = _poussee.move_toward(Vector3.ZERO, 12.0 * dt)
	velocity.x = move_toward(velocity.x, cible_v.x, 18.0 * dt)
	velocity.z = move_toward(velocity.z, cible_v.z, 18.0 * dt)
	if is_on_floor():
		velocity.y = maxf(velocity.y, -0.5)
	else:
		velocity.y -= g * dt
	move_and_slide()
