class_name Habitant
extends Node3D
## Quelqu'un à qui parler. En haut : un modèle low poly sur le squelette des héros, animé par nos propres poses (Postures).
## En bas : un passant de la ville qui ne dort pas (Passant), reconnaissable à sa lanterne de couleur, ou une personne ordinaire (Citadin).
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
var _cit: Citadin
var posture := "droit"                   # sa façon de se tenir (Postures)
var vitesse := 1.15
var charge := false                      # il porte une caisse
var allure := 1.0                        # longueur de ses pas (les jupes en font de petits)
var outil := ""                          # canne, houe, balai
var _outil: Node3D
var _ligne: MeshInstance3D
var _bouchon: Node3D
var _u := 0.0
var _k := randf()
var _sens := 1
var mene := false                        # quelqu'un d'autre le fait avancer (Foule)
var duo := 0                             # 1 ou 2 : en conversation, chacun son tour
var _corps: Node3D
var _t := randf() * 9.0
var _vit := 0.0
var _vers := 1
var _pause := 0.0
var _tete := 0.0
var _pose := {}
var _dt := 0.0
var _manies: Array = [[], ""]            # ses gestes à lui, et comment il salue (Manies)
var _manie := ""
var _manie_t := 0.0
var _manie_dans := randf_range(1.0, 7.0)  # avant le prochain geste
var _salue_t := 0.0                      # il ne salue pas deux fois de suite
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
	_k = float(absi(hash(nom)) % 1000) / 1000.0
	posture = f.get("posture", "droit" if f.has("droit") else ["droit", "hanche", "dos", "croises", "droit", "hanche"][absi(hash(nom + "p")) % 6])
	_manies = Manies.des(f.get("modele", nom), bas)
	if f.get("modele", nom) in ["maud", "odilon", "passante", "paysanne", "marchande", "fillette", "zelie"]:
		allure = 0.62
	if bas and f.has("citadin"):
		_cit = Citadin.new()
		_corps.add_child(_cit)
		_cit.monter(int(f.citadin))
		add_to_group("gens_du_bas")
	elif bas:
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
		var m: Node3D = (load(f.get("fichier", "res://assets/habitants/%s.glb" % f.get("modele", nom))) as PackedScene).instantiate()
		_corps.add_child(m)
		Toon.appliquer(m, 0.012, false)
		_sq = m.find_children("*", "Skeleton3D", true, false)[0]
		for i in _sq.get_bone_count():
			var r := _sq.get_bone_global_rest(i).basis.orthonormalized()
			_os[_sq.get_bone_name(i)] = [i, r, _sq.get_bone_rest(i).basis, r.inverse(), _sq.get_bone_rest(i).origin]
		_poser(Postures.pose(posture, _t, _k))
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
	elif not mene or pres:
		_vit = move_toward(_vit, 0.0, dt * 5.0)
	if duo > 0:
		posture = "parle" if (int(Time.get_ticks_msec() / 7000.0) % 2 == 0) == (duo == 1) else "ecoute"
	if mene and _vit > 0.05 and not pres:
		_tete = 0.0
	elif geste == "" and not posture.begins_with("peche") and posture != "adosse":
		var v := heros.global_position - global_position
		var vise := atan2(v.x, v.z) if pres else (rotation.y if not trajet.is_empty() else face)
		if absf(angle_difference(rotation.y, vise)) > (0.05 if parle else 0.5) or not pres:
			rotation.y = lerp_angle(rotation.y, vise, 1.0 - exp(-dt * 4.0))
		_tete = lerpf(_tete, clampf(angle_difference(rotation.y, atan2(v.x, v.z)), -0.9, 0.9) if d < 14.0 else 0.0, 1.0 - exp(-dt * 5.0))
	if d > 12.0:                           # derrière la caméra : il continue sa vie, mais sa pose ne se calcule plus
		var cam := get_viewport().get_camera_3d()
		if cam and (global_position - cam.global_position).normalized().dot(-cam.global_basis.z) < 0.2:
			_u += _vit * dt / allure
			return
	_choisir_manie(dt, d)
	if _cit:
		_cit.pose_tenue = "parle" if parle or bulle_t > 0.0 else posture
		_cit.manie = [_manie, _manie_t / Manies.duree(_manie), _part_manie()] if _manie != "" else []
		_cit.vit = _vit
		_cit.animer(dt)
		return
	if bas:
		_passant.vif = clampf(_vit / 1.1, 0.0, 1.0)
		_passant.phase += _vit * dt / Passant.PAS * PI
		_passant.leve = move_toward(_passant.leve, 1.0 if pres or reve_rendu else 0.0, dt * 1.6)
		_passant.regard = 1.0 + (0.5 * sin(_t * 9.0) if parle else 0.0)
		_passant.animer(dt)
		return
	_u += _vit * dt / allure
	var but := _mouv.pose(geste, _t).duplicate() if geste != "" else Postures.pose("porte" if charge else ("parle" if (parle or bulle_t > 0.0) and outil == "" else posture), _t, _k)
	but = _avec_manie(but)
	if _vit > 0.05:
		but = Mouvements.meler(but, Postures.marche(_u, _t, _k, charge, allure), clampf(_vit / 0.8, 0.0, 1.0))
	_pose = but if _pose.is_empty() else Mouvements.meler(_pose, but, 1.0 - exp(-dt * 9.0))
	_poser(_pose)
	if _outil and d < 45.0:
		_tenir()


## De temps en temps, un geste à lui ; et quand le héros arrive, son salut. Jamais en marchant, en parlant ou un outil à la main.
func _choisir_manie(dt: float, d: float) -> void:
	_salue_t = maxf(_salue_t - dt, 0.0)
	var libre := _vit < 0.05 and not parle and bulle_t <= 0.0 and outil == "" and not charge and geste == "" and duo == 0 and not posture.begins_with("peche") \
		and posture not in ["assis", "adosse", "balaie", "bine"]
	if _manie != "":
		_manie_t += dt * (1.0 if libre else 4.0)
		if _manie_t >= Manies.duree(_manie):
			_manie = ""
			_manie_dans = randf_range(2.5, 8.0)
		return
	if not libre:
		return
	if d < 7.0 and _salue_t <= 0.0 and String(_manies[1]) != "":
		_manie = _manies[1]
		_manie_t = 0.0
		_salue_t = 45.0
		return
	_manie_dans -= dt
	if _manie_dans <= 0.0 and not (_manies[0] as Array).is_empty() and d < 60.0:
		_manie = (_manies[0] as Array).pick_random()
		_manie_t = 0.0


func _part_manie() -> float:
	return smoothstep(0.0, 0.3, _manie_t) * (1.0 - smoothstep(Manies.duree(_manie) - 0.35, Manies.duree(_manie), _manie_t))


func _avec_manie(but: Dictionary) -> Dictionary:
	if _manie == "":
		return but
	return Mouvements.meler(but, Manies.poser(_manie, _manie_t / Manies.duree(_manie), _t, but.duplicate()), _part_manie())


## Mené par quelqu'un d'autre (Gérard, l'employé du FKC) : il a déjà sa place et son cap, il ne reste que le corps
func animer_seul(dt: float, vit: float, d: float) -> void:
	_t += dt
	_vit = move_toward(_vit, vit, dt * 14.0)
	_u += _vit * dt / allure
	_choisir_manie(dt, d)
	var but := _avec_manie(Postures.pose(posture, _t, _k))
	if _vit > 0.05:
		var pas := Postures.marche(_u, _t, _k, false, allure)
		if posture == "mefiant":              # sur la pointe des pieds, plié en avant
			pas.torse = but.torse
			pas.tete = but.tete
			for o in ["bras_g", "avbras_g", "bras_d", "avbras_d"]:
				pas[o] = but[o]
		but = Mouvements.meler(but, pas, clampf(_vit / 0.8, 0.0, 1.0))
	_pose = but if _pose.is_empty() else Mouvements.meler(_pose, but, 1.0 - exp(-dt * 10.0))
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
		if _vers + _sens < 0 or _vers + _sens >= trajet.size():
			_sens = -_sens
			_pause = randf_range(2.0, 7.0) if vitesse < 2.0 else randf_range(0.2, 1.5)
		_vers += _sens
		return
	_vit = move_toward(_vit, vitesse, dt * 2.5)
	p += v.normalized() * _vit * dt
	rotation.y = lerp_angle(rotation.y, atan2(v.x, v.y), 1.0 - exp(-dt * 5.0))
	global_position = Vector3(p.x, gen.hauteur(p.x, p.y), p.y)


# ---------------------------------------------------------------- ce qu'il tient

func _baton(l: float, r0: float, r1: float, c: Color) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.height = l
	m.bottom_radius = r0
	m.top_radius = r1
	m.radial_segments = 5
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = _mat(c)
	mi.rotation.x = PI * 0.5                # le long de +Z
	return mi


static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	return m


## canne : le bouchon flotte à « loin » mètres devant, sur une eau à l'altitude « eau » (repère du monde)
func prendre(quoi: String, eau := 0.0, loin := 5.5) -> void:
	outil = quoi
	_outil = Node3D.new()
	add_child(_outil)
	var bois := Color(0.45, 0.28, 0.15)
	match quoi:
		"canne":
			var b := _baton(2.7, 0.022, 0.006, Color(0.62, 0.42, 0.2))
			b.position.z = 1.15
			_outil.add_child(b)
			var mo := _baton(0.07, 0.05, 0.05, Color(0.7, 0.16, 0.12))
			mo.rotation = Vector3(0, 0, PI * 0.5)
			mo.position = Vector3(0, -0.05, 0.12)
			_outil.add_child(mo)
			_ligne = MeshInstance3D.new()
			var c := CylinderMesh.new()
			c.height = 1.0
			c.top_radius = 0.004
			c.bottom_radius = 0.004
			c.radial_segments = 3
			_ligne.mesh = c
			_ligne.material_override = _mat(Color(0.92, 0.95, 1.0))
			_ligne.top_level = true
			_ligne.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(_ligne)
			_bouchon = Node3D.new()
			_bouchon.top_level = true
			add_child(_bouchon)
			for x in [[0.09, Color(0.9, 0.12, 0.1), 0.03], [0.07, Color(0.95, 0.95, 0.92), -0.04]]:
				var s := SphereMesh.new()
				s.radius = x[0]
				s.height = x[0] * 1.6
				s.radial_segments = 7
				s.rings = 3
				var mi := MeshInstance3D.new()
				mi.mesh = s
				mi.material_override = _mat(x[1])
				mi.position.y = x[2]
				_bouchon.add_child(mi)
			set_meta("eau", eau)
			set_meta("loin", loin)
			# le seau, et la caisse sur laquelle on s'assoit
			var seau := _baton(0.3, 0.13, 0.17, Color(0.5, 0.53, 0.58))
			seau.rotation = Vector3.ZERO
			seau.position = Vector3(-0.62, 0.15, 0.15)
			add_child(seau)
			if posture == "peche_assis":
				var bm := BoxMesh.new()
				bm.size = Vector3(0.46, 0.4, 0.36)
				var bo := MeshInstance3D.new()
				bo.mesh = bm
				bo.material_override = _mat(bois)
				bo.position = Vector3(0, 0.2, -0.08)
				add_child(bo)
		"houe":
			var b := _baton(1.45, 0.022, 0.02, bois)
			b.position.z = 0.45
			_outil.add_child(b)
			var bm := BoxMesh.new()
			bm.size = Vector3(0.2, 0.26, 0.03)
			var t := MeshInstance3D.new()
			t.mesh = bm
			t.material_override = _mat(Color(0.5, 0.52, 0.56))
			t.position = Vector3(0, -0.12, 1.15)
			_outil.add_child(t)
		"balai":
			var b := _baton(1.5, 0.02, 0.02, bois)
			b.position.z = 0.35
			_outil.add_child(b)
			var p := _baton(0.34, 0.06, 0.15, Color(0.86, 0.7, 0.32))
			p.position.z = 1.2
			_outil.add_child(p)
		"caisse":
			var bm := BoxMesh.new()
			bm.size = Vector3(0.46, 0.32, 0.34)
			var t := MeshInstance3D.new()
			t.mesh = bm
			t.material_override = _mat(bois)
			_outil.add_child(t)


func _main_en(c: String) -> Vector3:
	return _sq.global_transform * (_sq.get_bone_global_pose(_os["main_" + c][0]).origin)


## L'outil suit les mains ; la ligne va du bout de la canne au bouchon, qui danse sur l'eau
func _tenir() -> void:
	var d := _main_en("d")
	var g := _main_en("g")
	var av := global_basis.z.normalized()
	match outil:
		"canne":
			var f := fmod(_t + _k * (11.0 if posture == "peche" else 13.0), 11.0 if posture == "peche" else 13.0)
			var ta := 8.2 if posture == "peche" else 9.2
			var ferre := smoothstep(ta, ta + 0.2, f) * (1.0 - smoothstep(ta + 0.4, ta + 1.4, f))
			var dir := (av + Vector3.UP * (0.42 + 0.75 * ferre)).normalized()
			_outil.global_transform = Transform3D(Basis.looking_at(-dir), d)
			var bout := d + dir * 2.5
			var mord := smoothstep(ta - 1.2, ta - 0.8, f) * (1.0 - smoothstep(ta, ta + 0.1, f))
			var b := global_position + av * float(get_meta("loin"))
			b.y = float(get_meta("eau")) + sin(_t * 2.1) * 0.03 - mord * 0.12 * absf(sin(_t * 11.0)) + ferre * 1.1
			b -= av * ferre * 1.2
			_bouchon.global_transform = Transform3D(Basis(Vector3.RIGHT, sin(_t * 1.7) * 0.2), b)
			_ligne.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, (bout - b).normalized())).scaled_local(Vector3(1, bout.distance_to(b), 1)), (bout + b) * 0.5)
		"caisse":
			_outil.global_transform = Transform3D(global_basis.orthonormalized(), (d + g) * 0.5 + av * 0.1 + Vector3.UP * 0.1)
		"balai":
			var bas_ := g.lerp(d, 0.5) + av * 0.55
			bas_.y = global_position.y + 0.1
			_outil.global_transform = Transform3D(Basis.looking_at(-(bas_ - d).normalized()), d)
		_:
			var v := (g - d)
			if v.length() > 0.05:
				_outil.global_transform = Transform3D(Basis.looking_at(-v.normalized(), global_basis.y if absf(v.normalized().y) < 0.95 else av), d)


## Une phrase, sans ouvrir la fenêtre de dialogue
func dire(t: String) -> void:
	bulle = t
	bulle_t = 4.0
