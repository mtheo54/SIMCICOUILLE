extends SceneTree
## Transpose les mouvements capturés (Universal Animation Library, Quaternius, CC0, déjà dans assets/chars/male.gltf) sur le squelette
## des héros : godot --headless --path . -s tools/mouvements/cuire.gd  ->  assets/heros/mouvements.res
## Chaque os reçoit, 30 fois par seconde, la rotation (axes du personnage) qui s'ajoute à celle de son parent : la même convention
## que les poses de heros.gd.
const MouvementsC := preload("res://scripts/monde/mouvements.gd")
const LIENS := {"hanches": "pelvis", "torse": "spine_03", "tete": "Head",
	"cuisse_g": "thigh_l", "jambe_g": "calf_l", "pied_g": "foot_l", "cuisse_d": "thigh_r", "jambe_d": "calf_r", "pied_d": "foot_r",
	"bras_g": "upperarm_l", "avbras_g": "lowerarm_l", "main_g": "hand_l", "bras_d": "upperarm_r", "avbras_d": "lowerarm_r", "main_d": "hand_r"}
## os dont on aligne la direction de repos (bras en croix d'un côté, le long du corps de l'autre) : os -> enfant qui donne la direction
const SENS := {"cuisse_g": "jambe_g", "jambe_g": "pied_g", "cuisse_d": "jambe_d", "jambe_d": "pied_d",
	"bras_g": "avbras_g", "avbras_g": "main_g", "bras_d": "avbras_d", "avbras_d": "main_d"}
const IPS := 30.0

func _init() -> void:
	await process_frame
	var src: Node3D = load("res://assets/chars/male.gltf").instantiate()
	root.add_child(src)
	var ss: Skeleton3D = src.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = src.find_children("*", "AnimationPlayer", true, false)[0]
	var her: Node3D = load("res://assets/heros/heros_magicien.glb").instantiate()
	root.add_child(her)
	var hs: Skeleton3D = her.find_children("*", "Skeleton3D", true, false)[0]
	var ms := ss.global_basis.orthonormalized()
	var rs := {}
	var ps := {}
	var ph := {}
	for o in LIENS:
		var i := ss.find_bone(LIENS[o])
		rs[o] = ms * ss.get_bone_global_rest(i).basis.orthonormalized()
		ps[o] = ms * ss.get_bone_global_rest(i).origin
		ph[o] = hs.get_bone_global_rest(hs.find_bone(o)).origin
	var al := {}
	for o in LIENS:
		al[o] = Basis.IDENTITY
	for o in SENS:
		var vh: Vector3 = (ph[SENS[o]] - ph[o]).normalized()
		var vs: Vector3 = (ps[SENS[o]] - ps[o]).normalized()
		al[o] = Basis(Quaternion(vh, vs))
	al.main_g = al.avbras_g
	al.main_d = al.avbras_d
	var rapport: float = (ph.hanches.y - ph.pied_g.y) / (ps.hanches.y - ps.pied_g.y)
	var res := MouvementsC.new()
	for nom in ap.get_animation_list():
		var a := ap.get_animation(nom)
		var n := maxi(2, int(round(a.length * IPS)) + 1)
		var q := {}
		for o in LIENS:
			q[o] = PackedVector4Array()
		var bassin := PackedVector3Array()
		for f in n:
			ap.play(nom)
			ap.seek(minf(f / IPS, a.length - 0.0001), true)
			var d := {}
			for o in LIENS:
				var g := ms * ss.get_bone_global_pose(ss.find_bone(LIENS[o])).basis.orthonormalized()
				d[o] = (g * (rs[o] as Basis).inverse() * al[o]).orthonormalized()
			for o in LIENS:
				var par := hs.get_bone_parent(hs.find_bone(o))
				var p: Basis = d[hs.get_bone_name(par)] if par >= 0 else Basis.IDENTITY
				var r := (p.inverse() * (d[o] as Basis)).get_rotation_quaternion()
				var l: PackedVector4Array = q[o]
				if f > 0 and l[f - 1].dot(Vector4(r.x, r.y, r.z, r.w)) < 0.0:
					r = -r
				l.append(Vector4(r.x, r.y, r.z, r.w))
				q[o] = l
			bassin.append((ms * ss.get_bone_global_pose(ss.find_bone("pelvis")).origin - ps.hanches) * rapport)
		res.durees[nom] = a.length
		res.poses[nom] = q
		res.bassins[nom] = bassin
		print("mouvement %s : %.2f s, bassin %s" % [nom, a.length, bassin[n / 2].snapped(Vector3.ONE * 0.01)])
	ResourceSaver.save(res, "res://assets/heros/mouvements.res", ResourceSaver.FLAG_COMPRESS)
	quit()
