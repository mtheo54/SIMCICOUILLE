class_name MuseauGeant
extends Cible
## Le museau d'un dragon géant, planté dans le sol après un coup de gueule manqué (BossGeant._a_plonge) : quelques secondes où il est
## à portée de lame. Les armes de mêlée y entrent bien plus profond que les balles : c'est leur moment.

const RAYON := 5.5
const MELEE := 1.0                       # ce que valent là les coups d'une lame, d'une masse ou des poings

var boss: BossGeant
var axe := Vector3.DOWN                  # le sens du museau
var _dur: StaticBody3D
var _lum: OmniLight3D
var _t := 0.0


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	hostile = true
	joueur = boss.joueur
	niveau = boss.niveau
	pv_max = boss.pv_max
	pv = pv_max
	ragdoll = Ragdoll.new(null, self)
	collision_layer = COUCHE
	collision_mask = 0
	_forme = CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = RAYON
	_forme.shape = s
	add_child(_forme)
	add_to_group("cibles")
	# on ne le traverse pas ; mais il ne se durcit jamais sur le héros
	_dur = StaticBody3D.new()
	_dur.collision_layer = 0
	_dur.collision_mask = 0
	var c := CollisionShape3D.new()
	var k := CapsuleShape3D.new()
	k.radius = RAYON - 1.4
	k.height = 34.0
	c.shape = k
	_dur.add_child(c)
	add_child(_dur)
	_lum = OmniLight3D.new()
	_lum.light_color = Color(1.0, 0.55, 0.2)
	_lum.light_energy = 5.0
	_lum.omni_range = 20.0
	add_child(_lum)


func poser(p: Vector3, d: Vector3) -> void:
	axe = d
	global_position = p
	_lum.position = Vector3.UP * 3.0 + d * 4.0
	_dur.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, -d)), p - d * 13.0)


func milieu() -> Vector3:
	return global_position


func point_proche(p: Vector3) -> Vector3:
	return global_position + (p - global_position).limit_length(RAYON - 0.6)


func subir(degats: float, impulsion: Vector3, _point := Vector3.INF) -> void:
	if mort or degats <= 0.0 or boss.etat != "combat" or boss.bouclier:
		return
	_t = 1.0
	var h := boss.joueur as Heros
	if h and h.combat.arme().genre in ["lame", "masse", "poings"] and h.global_position.distance_to(global_position) < RAYON + 10.0:
		degats *= MELEE
	boss.subir(degats, impulsion, boss.tete.global_position)


func retirer() -> void:
	mort = true
	remove_from_group("cibles")
	queue_free()


func _physics_process(dt: float) -> void:
	_t = maxf(_t - dt * 4.0, 0.0)
	_lum.light_energy = 4.0 + sin(Time.get_ticks_msec() * 0.01) * 1.5 + _t * 8.0
	if _dur.collision_layer == 0 and is_instance_valid(joueur):
		var e := joueur.global_position + Vector3.UP * 0.9 - global_position
		if (e + axe * clampf(-e.dot(axe), 0.0, 26.0)).length() > RAYON - 0.6:
			_dur.collision_layer = 1


func projeter(_i: Vector3) -> void:
	pass


func geler(_t2: float) -> void:
	pass


func endormir(_d: float) -> void:
	pass


func attirer(_v: Vector3) -> void:
	pass
