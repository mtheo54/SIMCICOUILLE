class_name Ragdoll
extends RefCounted
## Ragdoll physique (Jolt) d'un personnage Human : 11 os physiques (PhysicalBone3D) sous un PhysicalBoneSimulator3D,
## avec de vraies limites d'articulation (coudes et genoux en charnière, épaules, hanches et cou en cône).

## [os, os enfant (pour la longueur), rayon, masse, type d'articulation, limite (degrés)]
const PARTIES := [
	["pelvis", "spine_02", 0.13, 12.0, "cone", 15.0],
	["spine_02", "neck_01", 0.15, 14.0, "cone", 25.0],
	["Head", "", 0.11, 5.0, "cone", 35.0],
	["upperarm_l", "lowerarm_l", 0.055, 2.5, "cone", 75.0],
	["lowerarm_l", "hand_l", 0.045, 1.8, "charniere", 130.0],
	["upperarm_r", "lowerarm_r", 0.055, 2.5, "cone", 75.0],
	["lowerarm_r", "hand_r", 0.045, 1.8, "charniere", 130.0],
	["thigh_l", "calf_l", 0.08, 8.0, "cone", 55.0],
	["calf_l", "foot_l", 0.06, 4.0, "charniere", 130.0],
	["thigh_r", "calf_r", 0.08, 8.0, "cone", 55.0],
	["calf_r", "foot_r", 0.06, 4.0, "charniere", 130.0],
]
const COUCHE_RAGDOLL := 8      # couche 4
const MASQUE := 1 | 16          # décor et objets

var human: Human
var sim: PhysicalBoneSimulator3D
var os: Array[PhysicalBone3D] = []
var actif := false
var proprio: Node3D          # pour un monstre sans squelette (pas de ragdoll) : le nœud qui le porte


## h = null : « faux » ragdoll d'un monstre low poly (jamais actif, centre = son corps)
func _init(h: Human, p: Node3D = null) -> void:
	human = h
	proprio = p
	if h == null:
		return
	var sk := h.skeleton
	sim = PhysicalBoneSimulator3D.new()
	sim.name = "Ragdoll"
	sk.add_child(sim)
	for d in PARTIES:
		var nom: String = d[0]
		var bi := sk.find_bone(nom)
		if bi < 0:
			continue
		var pb := PhysicalBone3D.new()
		pb.name = "PB_" + nom
		pb.bone_name = nom
		pb.mass = d[3]
		pb.friction = 0.9
		pb.linear_damp = 0.15
		pb.angular_damp = 2.0
		pb.collision_layer = COUCHE_RAGDOLL
		pb.collision_mask = MASQUE
		var a := sk.get_bone_global_rest(bi)
		var fin: Vector3
		var enfant: String = d[1]
		if enfant != "" and sk.find_bone(enfant) >= 0:
			fin = sk.get_bone_global_rest(sk.find_bone(enfant)).origin
		else:
			fin = a.origin + a.basis.y.normalized() * 0.25
		var dir_global := fin - a.origin
		var longueur := dir_global.length()
		var dir_local := (a.basis.inverse() * dir_global).normalized()
		var forme := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = d[2]
		cap.height = maxf(longueur + float(d[2]), float(d[2]) * 2.1)
		forme.shape = cap
		var base := Basis(Quaternion(Vector3.UP, dir_local)) if absf(dir_local.dot(Vector3.UP)) < 0.999 else Basis()
		forme.transform = Transform3D(base, dir_local * longueur * 0.5)
		pb.add_child(forme)
		sim.add_child(pb)
		# articulations : charnière (coudes, genoux) ou cône (le reste), avec limites
		if d[4] == "charniere":
			pb.joint_type = PhysicalBone3D.JOINT_TYPE_HINGE
			pb.set("joint_constraints/angular_limit_enabled", true)
			pb.set("joint_constraints/angular_limit_upper", 0.0)
			pb.set("joint_constraints/angular_limit_lower", -float(d[5]))
		else:
			pb.joint_type = PhysicalBone3D.JOINT_TYPE_CONE
			pb.set("joint_constraints/swing_span", float(d[5]))
			pb.set("joint_constraints/twist_span", float(d[5]) * 0.6)
		os.append(pb)


## Démarre le ragdoll. impulsion = changement de vitesse voulu (m/s), plus fort près du point d'impact.
func demarrer(impulsion: Vector3, point := Vector3.INF, vitesse := Vector3.ZERO) -> void:
	if human == null:
		return
	if human.anim:
		human.anim.pause()
	sim.physical_bones_start_simulation()
	actif = true
	for pb in os:
		pb.linear_velocity = vitesse
	pousser(impulsion, point)


func pousser(impulsion: Vector3, point := Vector3.INF) -> void:
	if human == null:
		if proprio and proprio.has_method("projeter"):
			proprio.projeter(impulsion * 0.05)
		return
	for pb in os:
		var w := 1.0
		if point != Vector3.INF:
			w = clampf(1.5 - pb.global_position.distance_to(point) * 0.5, 0.6, 1.3)
		pb.apply_central_impulse(impulsion * w * pb.mass)
		pb.angular_velocity += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * minf(impulsion.length() * 0.5, 8.0)


func arreter() -> void:
	if human == null:
		return
	sim.physical_bones_stop_simulation()
	actif = false
	if human.anim:
		human.anim.play()


func centre() -> Vector3:
	if human == null:
		return proprio.global_position + Vector3.UP * 0.5
	return os[0].global_position if os.size() > 0 else human.global_position


func vitesse() -> float:
	return os[1].linear_velocity.length() if os.size() > 1 else 0.0
