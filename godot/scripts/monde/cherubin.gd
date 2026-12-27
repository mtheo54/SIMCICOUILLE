class_name Cherubin
extends Vigile
## Chérubin archer : une boule rose en couche-culotte qui volette au-dessus de sa cour. Il vise (une bande rouge part de lui),
## puis il tire droit. La flèche se pare. Il ne vise jamais deux fois sans reprendre son souffle.

const HAUT := 2.6
const VISE := 1.05

var _pantin: Pantin
var _vise := 0.0
var _repos := 1.5
var _tour := 0.0


func preparer(m: Monde, pos: Vector3, _est_cap: bool, n: String, _est_tuto := false) -> void:
	super(m, pos, false, n)
	pv_max = round(pv_max * 0.45)
	pv = pv_max
	remove_from_group("menace")               # c'est sa bande rouge qui prévient
	_tour = randf() * TAU


func _construire_rig() -> void:
	_pantin = Pantin.new()
	add_child(_pantin)
	_pantin.charger("cherubin", true, "res://assets/arsenal/lowpoly/palais", 0.06)
	_pantin.scale = Vector3.ONE * 1.25


func _creer_aura() -> void:
	pass


func milieu() -> Vector3:
	return global_position + Vector3.UP


func _physics_process(dt: float) -> void:
	if mort or monde == null or not is_instance_valid(monde.heros):
		return
	_t += dt
	_pantin.tic(dt)
	var bat := sin(_t * (26.0 if _vise > 0.0 else 17.0))
	_pantin.poser("aile_g", Vector3(0, 0.5 * bat, -0.35 * bat))
	_pantin.poser("aile_d", Vector3(0, -0.5 * bat, 0.35 * bat))
	_pantin.poser("bras_d", Vector3(0, 0, 0), Vector3(0, 0, -0.22 if _vise > 0.0 else 0.0))
	_pantin.leve = Vector3(0, sin(_t * 3.1) * 0.22, 0)
	var h := monde.heros.global_position
	var e := (h - global_position).slide(Vector3.UP)
	if (h - cour).slide(Vector3.UP).length() > rayon_cour + 5.0:
		return
	if e.length() > 0.5:
		_pantin.rotation.y = lerp_angle(_pantin.rotation.y, atan2(e.x, e.z), 1.0 - exp(-dt * 8.0))
	if _vise > 0.0:
		_vise -= dt
		return
	_tour += dt * 0.35
	var but := cour + Vector3(sin(_tour), 0, cos(_tour)) * rayon_cour * 0.75
	global_position = global_position.lerp(Vector3(but.x, cour.y + HAUT, but.z), 1.0 - exp(-dt * 1.3))
	_repos -= dt
	if _repos <= 0.0:
		_repos = 2.4
		_vise = VISE
		var d := e.normalized()
		var de := milieu()
		var but_h := h + Vector3.UP
		Bruits.jouer(monde.heros, "charge", de, 1.9, -4.0)
		Danger.bande(get_parent(), global_position, d, e.length() + 7.0, 0.75, VISE, 11.0 * Difficulte.degats(monde.combat.niveau_heros()), monde.heros, func(_p: Vector3) -> void:
			Danger.tir(get_parent(), de, (but_h - de).normalized() * 46.0, 0.0, null, Color(1.0, 0.45, 0.6), {"vie": 0.45, "taille": 0.4})
			Bruits.jouer(self, "lame", de, 1.7, 0.0))
