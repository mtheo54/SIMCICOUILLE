class_name Animal
extends Node3D
## Un animal du monde du dessus (tools/blender/make_faune.py), animé par code avec le pantin à ressorts.
## Il broute, se promène, lève la tête pour regarder, et s'enfuit quand on s'approche ; il suit le relief
## et évite l'eau. Les quadrupèdes trottent (pattes en diagonale), le lapin bondit, les oiseaux volent en nuée.

## vitesse de marche, vitesse de fuite, distance de fuite, fréquence des pas, amplitude des pattes
const ESPECES := {
	"cerf": [1.4, 9.0, 22.0, 2.2, 0.5],
	"lapin": [0.8, 7.0, 12.0, 0.0, 0.0],
	"renard": [1.6, 8.0, 16.0, 3.2, 0.6],
	"sanglier": [1.2, 6.5, 12.0, 3.4, 0.5],
	"ours": [1.1, 5.5, 9.0, 1.6, 0.4],
	"mouton": [0.7, 4.0, 8.0, 2.6, 0.4],
	"oiseau": [0.0, 0.0, 0.0, 0.0, 0.0],
	"oiseau_r": [0.0, 0.0, 0.0, 0.0, 0.0],
}

var espece := "cerf"
var gen: GenMonde
var pantin: Pantin
var observateur: Node3D            # la caméra (puis le joueur)
var etat := "broute"
var _cible := Vector2.ZERO
var _duree := 0.0
var _t := 0.0
var _phase := 0.0
var _vit := 0.0
var _saut := 0.0
var _haut_saut := 0.0
# vol (oiseaux)
var nuee_centre := Vector3.ZERO
var nuee_rayon := 20.0
var _ang := 0.0
var _vit_ang := 0.6
var maitre: Node3D                  # il suit quelqu'un, à « ecart » mètres
var ecart := 2.2
var enclos := Vector2.INF          # il ne s'éloigne pas de ce point
var pilote := false                # mené par autre chose (la charrette)
var _decal := Vector3.ZERO
const VUE := [70.0, 120.0, 190.0, 300.0]      # distance où on le voit encore, selon la qualité (oiseaux : moitié plus)
var _tour := randi() % 12
var _lent := 1
var _dette := 0.0


func preparer(esp: String, g: GenMonde, obs: Node3D, rng: RandomNumberGenerator) -> void:
	espece = esp
	gen = g
	observateur = obs
	pantin = Pantin.new()
	add_child(pantin)
	pantin.charger(esp, true, "res://assets/faune")
	add_to_group("animaux")
	Leger.souder(pantin)
	if vole():                             # de si haut, l'ombre se résume au corps et aux ailes : la petite tête et la queue ne s'y distinguent pas
		for mi: MeshInstance3D in pantin.find_children("*", "MeshInstance3D", true, false):
			if mi.get_aabb().size.length() < 0.3:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_t = rng.randf() * 10.0
	_duree = rng.randf_range(1.0, 5.0)
	rotation.y = rng.randf() * TAU
	if vole():
		_ang = rng.randf() * TAU
		_vit_ang = rng.randf_range(0.35, 0.7) * (1.0 if rng.randf() < 0.8 else -1.0)
		_decal = Vector3(rng.randf_range(-4, 4), rng.randf_range(-3, 3), rng.randf_range(-4, 4))


## Un bruit fort (sort, explosion) : il détale à l'opposé
func effrayer(ou: Vector3, portee: float) -> void:
	if vole() or etat == "fuit" or position.distance_to(ou) > portee:
		return
	etat = "fuit"
	_duree = randf_range(3.0, 5.0)
	var p := Vector2(position.x, position.z)
	_cible = p + (p - Vector2(ou.x, ou.z)).normalized().rotated(randf_range(-0.5, 0.5)) * 40.0
	pantin.impact(0.4)


func vole() -> bool:
	return espece.begins_with("oiseau")


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return                                 # le héros est dans la ville du dessous
	# trop loin pour qu'on le distingue : ni dessiné ni animé, il vit au ralenti
	_dette += dt
	_tour += 1
	if _tour % (4 if pantin.visible else 12) == 0 and not pilote:
		var cam := get_viewport().get_camera_3d()
		if cam:
			var d2 := cam.global_position.distance_squared_to(global_position)
			var vue: float = VUE[Qualite.niveau] * (1.5 if vole() else 1.0)
			pantin.visible = d2 < vue * vue
			_lent = 12 if not pantin.visible else (2 if d2 > 45.0 * 45.0 else 1)
	if _lent > 1 and _tour % _lent != 0:
		return
	dt = minf(_dette, 0.05 * _lent)
	_dette = 0.0
	_t += dt
	if pilote:
		return
	if maitre:
		_suivre(dt)
		return
	if vole():
		_voler(dt)
		return
	var p := Vector2(position.x, position.z)
	var d: Array = ESPECES[espece]
	# fuite si l'observateur approche
	if observateur and etat != "fuit":
		var o := Vector2(observateur.global_position.x, observateur.global_position.z)
		if o.distance_to(p) < float(d[2]):
			etat = "fuit"
			_duree = randf_range(2.5, 4.0)
			var loin := (p - o).normalized()
			_cible = p + loin.rotated(randf_range(-0.5, 0.5)) * 30.0
			pantin.impact(0.3)
	_duree -= dt
	if _duree <= 0.0:
		_choisir()
	var vise := 0.0
	match etat:
		"marche":
			vise = float(d[0])
		"fuit":
			vise = float(d[1])
	_vit = move_toward(_vit, vise, dt * (12.0 if etat == "fuit" else 3.0))
	if _vit > 0.05:
		var dirn := (_cible - p)
		if dirn.length() < 0.6:
			_choisir()
		else:
			dirn = dirn.normalized()
			var suiv := p + dirn * _vit * dt
			if gen.hauteur(suiv.x, suiv.y) < GenMonde.NIVEAU_EAU + 0.2 or gen.pente(suiv.x, suiv.y) > 1.1:
				_cible = p - dirn * 10.0
			else:
				p = suiv
			rotation.y = lerp_angle(rotation.y, atan2(dirn.x, dirn.y), 1.0 - exp(-dt * 6.0))
	position.x = p.x
	position.z = p.y
	var sol := gen.hauteur(p.x, p.y)
	if espece == "lapin":
		_bondir(dt, sol)
	else:
		position.y = sol
		_trotter(dt)


func _choisir() -> void:
	var p := Vector2(position.x, position.z)
	var r := randf()
	if r < 0.45:
		etat = "broute"
		_duree = randf_range(2.0, 6.0)
	elif r < 0.6:
		etat = "regarde"
		_duree = randf_range(1.0, 2.5)
	else:
		etat = "marche"
		_duree = randf_range(3.0, 8.0)
		var a := randf() * TAU
		_cible = p + Vector2(cos(a), sin(a)) * randf_range(5.0, 18.0)
		if enclos != Vector2.INF:
			_cible = enclos + Vector2(cos(a), sin(a)) * randf_range(1.0, 5.0)


## Il trottine derrière son maître ; perdu trop loin, il réapparaît dans son dos
func _suivre(dt: float) -> void:
	var v := maitre.global_position - global_position
	var d := Vector2(v.x, v.z).length()
	if d > 60.0:
		var a := maitre.global_position - Vector3(v.x, 0, v.z).normalized() * 14.0
		position.x = a.x
		position.z = a.z
		return
	var vise := 0.0 if d < ecart else clampf((d - ecart) * 2.2, 1.0, 13.0)
	_vit = move_toward(_vit, vise, dt * 22.0)
	etat = "marche" if _vit > 0.2 else "regarde"
	if _vit > 0.05:
		position.x += v.x / d * _vit * dt
		position.z += v.z / d * _vit * dt
		rotation.y = lerp_angle(rotation.y, atan2(v.x, v.z), 1.0 - exp(-dt * 7.0))
	position.y = gen.hauteur(position.x, position.z)
	_trotter(dt)


func trotter(v: float, dt: float) -> void:
	_vit = move_toward(_vit, v, dt * 4.0)
	etat = "marche" if _vit > 0.2 else "broute"
	_trotter(dt)


func _trotter(dt: float) -> void:
	var d: Array = ESPECES[espece]
	var k := clampf(_vit / float(d[1]) * 2.0, 0.0, 1.0)
	_phase += dt * float(d[3]) * (0.6 + _vit * 0.5)
	var s := sin(_phase)
	var amp := float(d[4]) * clampf(_vit, 0.0, 1.5)
	if etat == "fuit":
		# galop : avant et arrière en opposition, le corps se cabre et s'étire
		pantin.poser("patte_ag", Vector3(s * amp * 1.3, 0, 0))
		pantin.poser("patte_ad", Vector3(sin(_phase + 0.4) * amp * 1.3, 0, 0))
		pantin.poser("patte_arg", Vector3(-s * amp * 1.3, 0, 0))
		pantin.poser("patte_ard", Vector3(-sin(_phase + 0.4) * amp * 1.3, 0, 0))
		pantin.poser("corps", Vector3(cos(_phase) * 0.12, 0, 0), Vector3(0, absf(s) * 0.12, 0), Vector3(1.0 - k * 0.05, 1.0, 1.0 + k * 0.1))
	else:
		# trot : pattes en diagonale
		pantin.poser("patte_ag", Vector3(s * amp, 0, 0))
		pantin.poser("patte_ard", Vector3(s * amp, 0, 0))
		pantin.poser("patte_ad", Vector3(-s * amp, 0, 0))
		pantin.poser("patte_arg", Vector3(-s * amp, 0, 0))
		var respire := sin(_t * 2.2) * 0.02
		pantin.poser("corps", Vector3(0, 0, s * 0.03 * amp), Vector3(0, absf(cos(_phase)) * 0.03 * amp, 0), Vector3(1.0, 1.0 + respire, 1.0))
	match etat:
		"broute":
			# tête au sol, petits coups de mâchoire
			pantin.poser("tete", Vector3(0.9 + sin(_t * 7.0) * 0.08, sin(_t * 0.7) * 0.2, 0))
		"regarde":
			var vers := 0.0
			if observateur:
				var o := observateur.global_position - global_position
				vers = clampf(angle_difference(rotation.y, atan2(o.x, o.z)), -0.9, 0.9)
			pantin.poser("tete", Vector3(-0.25, vers, sin(_t * 2.0) * 0.08))
		_:
			pantin.poser("tete", Vector3(-0.1 + sin(_phase * 2.0) * 0.06 * amp, 0, 0))
	pantin.poser("queue", Vector3(0, sin(_t * (9.0 if etat == "fuit" else 4.0)) * 0.5, 0))


func _bondir(dt: float, sol: float) -> void:
	# lapin : avance par bonds, s'écrase à l'atterrissage, oreilles et queue qui suivent
	if _vit > 0.1:
		_saut += dt * (2.2 + _vit * 0.25)
		if _saut >= 1.0:
			_saut = 0.0
			pantin.impact(-0.35)
	else:
		_saut = 0.0
	var arc := sin(_saut * PI)
	_haut_saut = arc * (0.18 + _vit * 0.05)
	position.y = sol + _haut_saut
	pantin.poser("corps", Vector3(-arc * 0.35 + 0.15 * (1.0 - arc) * signf(_vit), 0, 0), Vector3.ZERO, Vector3(1.0, 1.0 + arc * 0.2, 1.0))
	pantin.poser("patte_arg", Vector3(arc * 1.1, 0, 0))
	pantin.poser("patte_ard", Vector3(arc * 1.1, 0, 0))
	pantin.poser("patte_ag", Vector3(-arc * 0.8, 0, 0))
	pantin.poser("patte_ad", Vector3(-arc * 0.8, 0, 0))
	if etat == "broute":
		pantin.poser("tete", Vector3(0.5 + sin(_t * 12.0) * 0.06, 0, 0))
	elif etat == "regarde":
		pantin.poser("tete", Vector3(-0.3, sin(_t * 1.5) * 0.5, 0))
	else:
		pantin.poser("tete", Vector3(arc * 0.3, 0, 0))
	pantin.poser("queue", Vector3(arc * 0.5, 0, 0))


func _voler(dt: float) -> void:
	_ang += _vit_ang * dt
	var r := nuee_rayon + sin(_t * 0.3) * 4.0
	var cible := nuee_centre + _decal + Vector3(cos(_ang) * r, sin(_t * 0.8 + _decal.x) * 2.0, sin(_ang) * r)
	var avant := position
	position = position.lerp(cible, 1.0 - exp(-dt * 2.5))
	var v := position - avant
	if v.length() > 0.001:
		rotation.y = lerp_angle(rotation.y, atan2(v.x, v.z), 1.0 - exp(-dt * 5.0))
	# battements, avec des moments de vol plané
	var plane := smoothstep(0.6, 0.9, sin(_t * 0.5 + _decal.z))
	var b := sin(_t * 16.0) * (1.0 - plane) * 1.0 + plane * 0.15
	pantin.poser("aile_g", Vector3(0, 0, -b))
	pantin.poser("aile_d", Vector3(0, 0, b))
	pantin.poser("corps", Vector3(-0.1, 0, -sign(_vit_ang) * 0.35), Vector3(0, sin(_t * 16.0) * 0.02 * (1.0 - plane), 0))
	pantin.poser("queue", Vector3(sin(_t * 3.0) * 0.2, 0, 0))
	pantin.poser("tete", Vector3(0, sin(_t * 1.3) * 0.3, 0))
