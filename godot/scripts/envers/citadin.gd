class_name Citadin
extends Node3D
## Une personne ordinaire de la ville du dessous : tête nue, habits de tous les jours, bien droite.
## Le corps vient de Human (modèle CC0 habillé), les poses et la marche sont les nôtres (Postures).

const LIENS := {"hanches": "pelvis", "torse": "spine_03", "tete": "Head",
	"cuisse_g": "thigh_l", "jambe_g": "calf_l", "pied_g": "foot_l", "cuisse_d": "thigh_r", "jambe_d": "calf_r", "pied_d": "foot_r",
	"bras_g": "upperarm_l", "avbras_g": "lowerarm_l", "main_g": "hand_l", "bras_d": "upperarm_r", "avbras_d": "lowerarm_r", "main_d": "hand_r"}
const SENS := {"cuisse_g": "jambe_g", "jambe_g": "pied_g", "cuisse_d": "jambe_d", "jambe_d": "pied_d",
	"bras_g": "avbras_g", "avbras_g": "main_g", "bras_d": "avbras_d", "avbras_d": "main_d"}
const PARENT := {"torse": "hanches", "tete": "torse", "cuisse_g": "hanches", "jambe_g": "cuisse_g", "pied_g": "jambe_g", "cuisse_d": "hanches", "jambe_d": "cuisse_d", "pied_d": "jambe_d",
	"bras_g": "torse", "avbras_g": "bras_g", "main_g": "avbras_g", "bras_d": "torse", "avbras_d": "bras_d", "main_d": "avbras_d"}
## entre deux os menés par la pose : os -> [avant, après, part]
const ENTRE := {"spine_01": ["hanches", "torse", 0.35], "spine_02": ["hanches", "torse", 0.7], "neck_01": ["torse", "tete", 0.45], "clavicle_l": ["torse", "torse", 1.0], "clavicle_r": ["torse", "torse", 1.0]}
## les os du squelette des héros, au repos : leur direction (le bras pend écarté, la jambe est droite)
const REPOS := {"bras_g": Vector3(0.17, -0.22, 0.0), "avbras_g": Vector3(0.09, -0.18, 0.02), "bras_d": Vector3(-0.17, -0.22, 0.0), "avbras_d": Vector3(-0.09, -0.18, 0.02),
	"cuisse_g": Vector3(0.01, -0.37, 0.0), "jambe_g": Vector3(0.0, -0.34, -0.01), "cuisse_d": Vector3(-0.01, -0.37, 0.0), "jambe_d": Vector3(0.0, -0.34, -0.01)}

static var _plans := {}                  # sexe -> [ordre des os, corrections, repos inverse…], calculé une fois

var humain: Human
var pose_tenue := "droit"
var manie := []                          # [geste, où il en est (0 à 1), part] : Manies
var k := 0.3
var vit := 0.0
var u := 0.0
var _t := 0.0
var _sq: Skeleton3D
var _plan: Array
var _pose := {}
var _accroche: BoneAttachment3D


func monter(graine: int, look := {}) -> Citadin:
	var r := RandomNumberGenerator.new()
	r.seed = graine * 7919 + 5
	k = r.randf()
	_t = r.randf() * 30.0
	humain = Human.new()
	add_child(humain)
	var l := Human.look_for("citadin-%d" % graine, Color.from_hsv(r.randf(), r.randf_range(0.15, 0.6), r.randf_range(0.25, 0.7)))
	# des habits de saison, sobres : on n'est pas en vacances, en bas
	l.top = ["sweat", "chemise", "veste", "veste", "sweat", "tshirt"][r.randi() % 6]
	l.bottom = ["jean", "jean", "jogging"][r.randi() % 3]
	l.top_col = Color.from_hsv(r.randf(), r.randf_range(0.05, 0.5), r.randf_range(0.12, 0.6))
	l.bottom_col = Color.from_hsv(r.randf_range(0.55, 0.7), r.randf_range(0.05, 0.4), r.randf_range(0.1, 0.35))
	l.hair_col = Human.HAIR_COLS[[0, 0, 1, 1, 2, 6, 3][r.randi() % 7]]
	l.shoe_col = [Color(0.42, 0.42, 0.44), Color(0.07, 0.07, 0.08), Color(0.05, 0.06, 0.1)][r.randi() % 3]
	l.merge(look, true)
	humain.setup(l)
	humain.anim.stop()
	humain.anim.process_mode = Node.PROCESS_MODE_DISABLED
	_sq = humain.skeleton
	if not _plans.has(humain.sex):
		_plans[humain.sex] = _preparer()
	_plan = _plans[humain.sex]
	_doigts()
	scale = Vector3.ONE * r.randf_range(0.95, 1.04)
	_poser(Postures.pose("droit", _t, k))
	return self


## Pour chaque os : comment passer de la rotation voulue (axes du personnage) à celle du squelette
func _preparer() -> Array:
	var ms := (humain.global_transform.affine_inverse() * _sq.global_transform).basis.orthonormalized() if is_inside_tree() else _base_sq()
	var nom_de := {}
	for o in LIENS:
		nom_de[LIENS[o]] = o
	var corr := {}
	for o in LIENS:
		var g := ms * _sq.get_bone_global_rest(_sq.find_bone(LIENS[o])).basis.orthonormalized()
		var a := Basis.IDENTITY
		var ref: String = o if SENS.has(o) else ({"main_g": "avbras_g", "main_d": "avbras_d"}.get(o, ""))
		if ref != "":
			var p0 := ms * _sq.get_bone_global_rest(_sq.find_bone(LIENS[ref])).origin
			var p1 := ms * _sq.get_bone_global_rest(_sq.find_bone(LIENS[SENS[ref]])).origin
			a = Basis(Quaternion((p1 - p0).normalized(), (REPOS[ref] as Vector3).normalized()))
		corr[o] = a * g
	for n in ENTRE:
		corr[n] = ms * _sq.get_bone_global_rest(_sq.find_bone(n)).basis.orthonormalized()
	# du bassin vers les mains : chaque os, son nom de pose ou son mélange, son parent
	var ordre := []
	for i in _sq.get_bone_count():
		var n := _sq.get_bone_name(i)
		if nom_de.has(n) or ENTRE.has(n):
			ordre.append([i, nom_de.get(n, ""), ENTRE.get(n, []), _sq.get_bone_parent(i), corr[nom_de.get(n, n)]])
	return [ordre, ms, ms.inverse()]


func _base_sq() -> Basis:
	var b := _sq.transform.basis
	var n := _sq.get_parent()
	while n != humain and n is Node3D:
		b = (n as Node3D).transform.basis * b
		n = n.get_parent()
	return b.orthonormalized()


## Les doigts ne restent pas tendus : la main se referme un peu
func _doigts() -> void:
	var ms: Basis = _plan[1]
	for i in _sq.get_bone_count():
		var n := _sq.get_bone_name(i)
		for d in ["index", "middle", "ring", "pinky", "thumb"]:
			if n.begins_with(d + "_0"):
				var c := 1.0 if n.ends_with("_l") else -1.0
				var g := ms * _sq.get_bone_global_rest(i).basis.orthonormalized()
				var axe := Vector3(0, 0, -c) if d != "thumb" else Vector3(0, c, 0)
				var q := Basis(axe, 0.42 if d != "thumb" else 0.2)
				_sq.set_bone_pose_rotation(i, (_sq.get_bone_rest(i).basis.orthonormalized() * (g.inverse() * q * g)).get_rotation_quaternion())


func _poser(p: Dictionary) -> void:
	var abs_ := {"hanches": Basis(p.hanches as Quaternion)}
	for o in PARENT:
		abs_[o] = (abs_[PARENT[o]] as Basis) * Basis(p[o] as Quaternion)
	var inv: Basis = _plan[2]
	var glob := {}
	for x: Array in _plan[0]:
		var d: Basis
		if x[1] != "":
			d = abs_[x[1]]
		else:
			d = (abs_[x[2][0]] as Basis).slerp(abs_[x[2][1]], x[2][2])
		var g := (inv * d * (x[4] as Basis)).orthonormalized()
		glob[x[0]] = g
		var par: Basis = glob[x[3]] if glob.has(x[3]) else (_sq.get_bone_global_pose(x[3]).basis.orthonormalized() if x[3] >= 0 else Basis.IDENTITY)
		_sq.set_bone_pose_rotation(x[0], (par.inverse() * g).get_rotation_quaternion())
		if x[1] == "hanches":
			var pb: Basis = par
			_sq.set_bone_pose_position(x[0], _sq.get_bone_rest(x[0]).origin + pb.inverse() * (inv * ((p.bassin as Vector3) * 1.1)))


## Un objet tenu dans la main droite
func main() -> BoneAttachment3D:
	if _accroche == null:
		_accroche = BoneAttachment3D.new()
		_accroche.bone_name = "hand_r"
		_sq.add_child(_accroche)
	return _accroche


func animer(dt: float) -> void:
	_t += dt
	u += vit * dt
	var but := Postures.pose(pose_tenue, _t, k)
	if not manie.is_empty():
		but = Mouvements.meler(but, Manies.poser(manie[0], manie[1], _t, but.duplicate()), manie[2])
	if vit > 0.03:
		but = Mouvements.meler(but, Postures.marche(u, _t, k), clampf(vit / 0.7, 0.0, 1.0))
	_pose = but if _pose.is_empty() else Mouvements.meler(_pose, but, 1.0 - exp(-dt * 10.0))
	_poser(_pose)
