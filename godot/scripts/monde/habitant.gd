class_name Habitant
extends Node3D
## Quelqu'un à qui parler. En haut : un modèle low poly sur le squelette des héros, animé par les mêmes mouvements capturés.
## En bas : un passant de la ville qui ne dort pas (Passant), reconnaissable à sa lanterne de couleur.
## Il tient son poste ou va et vient dans une rue, se tourne vers le héros qui approche, et fait des gestes quand il parle.

static var _mouv: Mouvements

var id := ""
var fiche := {}
var bas := false
var parle := false
var reve_rendu := false
var bulle := ""                          # phrase au-dessus de la tête (passants)
var bulle_t := 0.0
var poste := Vector3.ZERO
var face := 0.0                          # vers où il regarde quand personne n'est là
var trajet: Array = []                   # [a, b] : il va et vient (Vector2)
var geste := ""                          # mouvement tenu à la place du repos (assis sur la charrette)
var gen: GenMonde
var _os := {}                            # nom → [indice, repos global, repos local, inverse]
var _sq: Skeleton3D
var _passant: Passant
var _corps: Node3D
var _t := randf() * 9.0
var _vit := 0.0
var _vers := 1
var _pause := 0.0
var _tete := 0.0
var _pose := {}
var _dt := 0.0
var _lampe: StandardMaterial3D


func taille() -> float:
	return float(fiche.get("petit", 1.0))


func preparer(nom: String, f: Dictionary, g: GenMonde, dessous := false) -> Habitant:
	id = nom
	fiche = f
	gen = g
	bas = dessous
	if _mouv == null:
		_mouv = load("res://assets/heros/mouvements.res")
	_corps = Node3D.new()
	_corps.scale = Vector3.ONE * taille()
	add_child(_corps)
	if bas:
		_passant = Passant.new().monter(absi(hash(nom)) % 900)
		_passant.vif = 0.0
		_corps.add_child(_passant)
		# ceux qui ne dorment pas portent un manteau de leur couleur : les autres sont presque noirs
		for mi in _passant.find_children("*", "MeshInstance3D", true, false):
			var mt := (mi as MeshInstance3D).material_override as StandardMaterial3D
			if mt and not mt.emission_enabled and mt.albedo_color.v > 0.009 and mt.albedo_color.v < 0.3:
				mt.albedo_color = Color((f.couleur as Color) * 0.17 + Color(0.03, 0.03, 0.035), 1.0)
		_lanterne(f.couleur)
		add_to_group("gens_du_bas")
	else:
		var m: Node3D = (load("res://assets/habitants/%s.glb" % f.get("modele", nom)) as PackedScene).instantiate()
		_corps.add_child(m)
		Toon.appliquer(m, 0.012, false)
		_sq = m.find_children("*", "Skeleton3D", true, false)[0]
		for i in _sq.get_bone_count():
			var r := _sq.get_bone_global_rest(i).basis.orthonormalized()
			_os[_sq.get_bone_name(i)] = [i, r, _sq.get_bone_rest(i).basis, r.inverse(), _sq.get_bone_rest(i).origin]
		_poser(_mouv.pose("Idle", _t))
	return self


## On ne traverse pas les gens
func solide() -> void:
	var s := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var f := CapsuleShape3D.new()
	f.radius = 0.32
	f.height = 1.7 * taille()
	c.shape = f
	c.position.y = f.height * 0.5
	s.add_child(c)
	add_child(s)


## En bas : une petite lanterne de couleur à la ceinture, pour les repérer dans la foule
func _lanterne(c: Color) -> void:
	_lampe = StandardMaterial3D.new()
	_lampe.albedo_color = c * 0.3
	_lampe.emission_enabled = true
	_lampe.emission = c
	_lampe.emission_energy_multiplier = 3.5
	var noir := StandardMaterial3D.new()
	noir.albedo_color = Color(0.03, 0.03, 0.04)
	noir.metallic = 0.7
	noir.roughness = 0.4
	for l in [[Vector3(0.075, 0.12, 0.075), Vector3(0.27, 0.93, 0.13), _lampe], [Vector3(0.1, 0.02, 0.1), Vector3(0.27, 1.0, 0.13), noir], [Vector3(0.1, 0.02, 0.1), Vector3(0.27, 0.86, 0.13), noir], [Vector3(0.012, 0.09, 0.012), Vector3(0.27, 1.05, 0.13), noir]]:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = l[0]
		mi.mesh = b
		mi.position = l[1]
		mi.material_override = l[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_corps.add_child(mi)
	var o := OmniLight3D.new()
	o.light_color = c
	o.light_energy = 1.1
	o.omni_range = 4.5
	o.shadow_enabled = false
	o.position = Vector3(0.32, 1.0, 0.4)
	o.distance_fade_enabled = true
	o.distance_fade_begin = 40.0
	o.distance_fade_length = 10.0
	_corps.add_child(o)


func tete() -> Vector3:
	return global_position + Vector3.UP * (1.72 * taille() + 0.12)


## Appelé par Habitants : d = distance au héros
func vivre(dt: float, heros: Node3D, d: float) -> void:
	bulle_t = maxf(bulle_t - dt, 0.0)
	visible = d < (120.0 if bas else 95.0)
	if not visible:
		return
	_dt += dt
	if d > 28.0 and (Engine.get_process_frames() + get_index()) % 3 != 0:
		return
	dt = minf(_dt, 0.1)
	_dt = 0.0
	_t += dt
	var pres := d < 6.0 or parle or bulle_t > 0.0
	var marche := not trajet.is_empty() and not pres
	if marche:
		_marcher(dt)
	else:
		_vit = move_toward(_vit, 0.0, dt * 5.0)
	if geste == "":
		var v := heros.global_position - global_position
		var vise := atan2(v.x, v.z) if pres else (rotation.y if not trajet.is_empty() else face)
		if absf(angle_difference(rotation.y, vise)) > (0.05 if parle else 0.5) or not pres:
			rotation.y = lerp_angle(rotation.y, vise, 1.0 - exp(-dt * 4.0))
		_tete = lerpf(_tete, clampf(angle_difference(rotation.y, atan2(v.x, v.z)), -0.9, 0.9) if d < 14.0 else 0.0, 1.0 - exp(-dt * 5.0))
	if bas:
		_passant.vif = clampf(_vit / 1.1, 0.0, 1.0)
		_passant.phase += _vit * dt / Passant.PAS * PI
		_passant.leve = move_toward(_passant.leve, 1.0 if pres or reve_rendu else 0.0, dt * 1.6)
		_passant.regard = 1.0 + (0.5 * sin(_t * 9.0) if parle else 0.0)
		_passant.animer(dt)
		return
	var but := _mouv.pose(geste if geste != "" else ("Idle_Talking" if parle or bulle_t > 0.0 else "Idle"), _t)
	if _vit > 0.05:
		but = Mouvements.meler(but, _mouv.pose("Walk", _t * 1.15), clampf(_vit / 1.1, 0.0, 1.0))
	but = but.duplicate()
	_pose = but if _pose.is_empty() else Mouvements.meler(_pose, but, 1.0 - exp(-dt * 9.0))
	_poser(_pose)


func _poser(p: Dictionary) -> void:
	# la lance de Berthe reste debout et le panier d'Ysolde à plat, quoi que fassent les bras
	for d in fiche.get("droit", []):
		var bras := "_" + String(d).right(1)
		p["main" + bras] = ((p.hanches as Quaternion) * (p.torse as Quaternion) * (p["bras" + bras] as Quaternion) * (p["avbras" + bras] as Quaternion)).inverse()
	for n in _os:
		if not p.has(n):
			continue
		var o: Array = _os[n]
		var q := Basis(p[n] as Quaternion)
		if n == "tete":
			q = Basis(Vector3.UP, _tete) * q
		_sq.set_bone_pose_rotation(o[0], ((o[2] as Basis) * ((o[3] as Basis) * q * (o[1] as Basis))).get_rotation_quaternion())
	if _os.has("hanches"):
		_sq.set_bone_pose_position(_os.hanches[0], (_os.hanches[4] as Vector3) + (p.bassin as Vector3))


func _marcher(dt: float) -> void:
	if _pause > 0.0:
		_pause -= dt
		_vit = move_toward(_vit, 0.0, dt * 3.0)
		return
	var p := Vector2(global_position.x, global_position.z)
	var v: Vector2 = (trajet[_vers] as Vector2) - p
	if v.length() < 0.5:
		_vers = 1 - _vers
		_pause = randf_range(2.0, 7.0)
		return
	_vit = move_toward(_vit, 1.15, dt * 2.5)
	p += v.normalized() * _vit * dt
	rotation.y = lerp_angle(rotation.y, atan2(v.x, v.y), 1.0 - exp(-dt * 5.0))
	global_position = Vector3(p.x, gen.hauteur(p.x, p.y), p.y)


## Une phrase, sans ouvrir la fenêtre de dialogue
func dire(t: String) -> void:
	bulle = t
	bulle_t = 4.0
