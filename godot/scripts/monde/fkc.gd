class_name QueteFKC
extends Node3D
## Quête secondaire décalée « FKC » :
## - Un restaurant FKC près de la place de la ville, avec un employé en uniforme rouge & blanc.
## - Un PNJ paranoïaque en doudoune noire (« Gérard ») suit discrètement le héros de loin partout dans le monde
##   en répétant « Mais c'est pas vous… mais vous savez très bien. À minuit, quand les lumières s'éteignent… ».
## - Quand l'employé FKC remet le « Seau Mystère » au héros (touche E), Gérard l'accuse et déclenche un
##   mini-combat de boss : il saute sur un skate avec une AK-47, poursuit le joueur et tire des rafales esquivables/parables !

const REPLIQUES := [
	"Gérard : « Je me suis fait voler un truc dans ma caravane… »",
	"Gérard : « Mais c'est pas vous… mais vous savez très bien. »",
	"Gérard : « Dès que les lumières s'éteignent à minuit, il va se passer quelque chose… »",
	"Gérard : « Vous m'avez regardé bizarrement devant le FKC, j'ai tout vu… »",
]

var monde: Monde
var etat := "suit"                       # suit, boss, fini
var a_objet := false
var pos_fkc := Vector3.ZERO
var _employe: Node3D
var _gerard: Node3D
var _boss: BossFKC
var _t := 0.0
var _t_replique := 8.0
var _idx_replique := 0
var _t_invite := 0.0
var _e_tenu := false


func preparer(m: Monde) -> void:
	monde = m
	_placer_stand()
	_creer_employe()
	_creer_gerard()


func _placer_stand() -> void:
	var place := Vector2(0, 12)
	var p2 := Vector2(24, 24)
	for d in [24.0, 29.0, 34.0, 39.0, 44.0]:
		var trouve := false
		for ang in [0.55, -0.55, 1.05, -1.05, 2.1, -2.1]:
			var cand := place + Vector2(sin(ang), cos(ang)) * float(d)
			if cand.length() < GenMonde.R_VILLE - 14.0 and monde._libre(cand, 5.2) and not monde._sur_voie(cand, 5.2) and monde.gen.pente(cand.x, cand.y) < 0.35:
				p2 = cand
				trouve = true
				break
		if trouve:
			break
	pos_fkc = Vector3(p2.x, monde.gen.hauteur(p2.x, p2.y), p2.y)
	var face := (place - p2).normalized()
	var rot := atan2(face.x, face.y) + PI
	var stand: Node3D = (load("res://assets/monde/fkc_stand.glb") as PackedScene).instantiate()
	add_child(stand)
	stand.position = pos_fkc
	stand.rotation.y = rot
	# collision solide du stand
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(7.2, 4.4, 5.2)
	cs.shape = bx
	cs.position = Vector3(0, 2.2, 0.2)
	sb.add_child(cs)
	stand.add_child(sb)
	# repère au sol devant le comptoir
	var av := Vector3(sin(rot + PI), 0, cos(rot + PI))
	pos_fkc = stand.position + av * 4.2
	pos_fkc.y = monde.gen.hauteur(pos_fkc.x, pos_fkc.z)


func _creer_employe() -> void:
	_employe = (load("res://assets/monde/pnj_fkc.glb") as PackedScene).instantiate()
	Toon.appliquer(_employe, 0.01, false)
	add_child(_employe)
	_employe.position = pos_fkc
	var lbl := Label3D.new()
	lbl.text = "FKC — [E] Parler"
	lbl.font_size = 42
	lbl.modulate = Color(1.0, 0.9, 0.45)
	lbl.outline_size = 8
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = Vector3(0, 2.25, 0)
	_employe.add_child(lbl)


func _creer_gerard() -> void:
	_gerard = (load("res://assets/monde/pnj_gerard.glb") as PackedScene).instantiate()
	Toon.appliquer(_gerard, 0.01, false)
	add_child(_gerard)
	var p := pos_fkc + Vector3(14.0, 0, 12.0)
	p.y = monde.gen.hauteur(p.x, p.z)
	_gerard.position = p


## Petit personnage stylisé (employé FKC en uniforme rouge/blanc, ou Gérard en doudoune noire + barbe grise)
static func _bonhomme(haut: Color, milieu: Color, bas: Color, casquette_fkc: bool) -> Node3D:
	var n := Node3D.new()
	var boite := func(taille: Vector3, pos: Vector3, col: Color) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = taille
		mi.mesh = bm
		mi.position = pos
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		mi.material_override = m
		n.add_child(mi)
	# jambes & chaussures
	for sx in [-0.14, 0.14]:
		boite.call(Vector3(0.16, 0.72, 0.18), Vector3(sx, 0.36, 0), bas)
		boite.call(Vector3(0.18, 0.12, 0.28), Vector3(sx, 0.06, 0.05), Color(0.08, 0.08, 0.09))
	# torse (doudoune noire matelassée ou veste FKC + tablier blanc)
	boite.call(Vector3(0.54, 0.66, 0.34 if not casquette_fkc else 0.28), Vector3(0, 1.05, 0), haut)
	if casquette_fkc:
		boite.call(Vector3(0.46, 0.56, 0.30), Vector3(0, 0.92, 0.02), milieu)   # tablier blanc FKC
	else:
		# bourrelets de doudoune noire
		for dy in [0.85, 1.02, 1.19]:
			boite.call(Vector3(0.58, 0.12, 0.38), Vector3(0, dy, 0), Color(0.06, 0.06, 0.08))
	# bras
	for sx in [-0.36, 0.36]:
		boite.call(Vector3(0.16, 0.58, 0.18), Vector3(sx, 1.02, 0), haut)
	# tête
	boite.call(Vector3(0.36, 0.38, 0.34), Vector3(0, 1.58, 0), Color(0.86, 0.68, 0.56))
	for sx in [-0.08, 0.08]:
		boite.call(Vector3(0.06, 0.06, 0.04), Vector3(sx, 1.62, 0.17), Color(0.06, 0.06, 0.08))
	if casquette_fkc:
		boite.call(Vector3(0.40, 0.14, 0.38), Vector3(0, 1.80, 0), Color(0.88, 0.12, 0.14))
		boite.call(Vector3(0.38, 0.05, 0.22), Vector3(0, 1.74, 0.22), Color(0.88, 0.12, 0.14))
	else:
		# un peu chauve avec barbe grise (Gérard de la caravane)
		boite.call(Vector3(0.32, 0.16, 0.14), Vector3(0, 1.46, 0.14), Color(0.62, 0.62, 0.64))
		boite.call(Vector3(0.38, 0.10, 0.22), Vector3(0, 1.66, -0.08), Color(0.52, 0.52, 0.55))
	return n


func _physics_process(dt: float) -> void:
	if monde == null or monde.heros == null or not is_instance_valid(monde.heros):
		return
	_t += dt
	var hp := monde.heros.global_position
	# Employé FKC regarde le joueur
	if is_instance_valid(_employe):
		var d_emp := hp.distance_to(_employe.global_position)
		if d_emp < 14.0:
			var v := (hp - _employe.global_position).slide(Vector3.UP)
			if v.length() > 0.2:
				_employe.rotation.y = atan2(v.x, v.z)
		var appui_e := Input.is_key_pressed(KEY_E)
		if d_emp < 4.5 and etat == "suit" and not a_objet:
			if appui_e and not _e_tenu:
				_donner_objet()
			elif _t_invite <= 0.0:
				_t_invite = 5.0
				monde.ecran.message("Appuie sur [E] pour parler à l'employé du FKC", Color(1.0, 0.9, 0.45))
		_e_tenu = appui_e
	_t_invite = maxf(_t_invite - dt, 0.0)
	if etat == "suit" and is_instance_valid(_gerard):
		_maj_gerard_filature(dt, hp)
	elif etat == "boss":
		if _boss == null or not is_instance_valid(_boss) or _boss.mort:
			etat = "fini"


func _donner_objet() -> void:
	a_objet = true
	Bruits.jouer(monde.heros, "gemme", monde.heros.global_position, 1.1, 2.0)
	monde.ecran.message("Employé FKC : « Tiens, garde ce Seau Mystère… fais gaffe à Gérard en doudoune noire ! »", Color(1.0, 0.88, 0.4))
	# Gérard surgit aussitôt et déclenche le mini-boss !
	get_tree().create_timer(2.4).timeout.connect(func() -> void:
		if is_instance_valid(self) and etat == "suit":
			_lancer_mini_boss())


func _maj_gerard_filature(dt: float, hp: Vector3) -> void:
	var gp := _gerard.global_position
	var diff := hp - gp
	var dist := diff.slide(Vector3.UP).length()
	# S'il est trop loin (ex: téléportation), il réapparaît discrètement à 24 m derrière le joueur
	if dist > 48.0:
		var dos := -monde.heros.avant_monde()
		var p := hp + dos * 24.0 + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))
		p.y = monde.gen.hauteur(p.x, p.z)
		_gerard.global_position = p
		return
	var dir_vers_j := diff.slide(Vector3.UP).normalized()
	var regarde_gerard := monde.heros.avant_monde().dot(-dir_vers_j) > 0.65
	# Il suit discrètement tant qu'il est à plus de 16 m et que le joueur ne le fixe pas droit dans les yeux
	if dist > 17.5 and not regarde_gerard:
		var pas := gp + dir_vers_j * minf(5.8 * dt, dist - 16.5)
		pas.y = monde.gen.hauteur(pas.x, pas.z)
		_gerard.global_position = pas
	elif dist < 11.0 and regarde_gerard:
		# Si on s'approche trop en le regardant, il recule un peu l'air de rien
		var pas := gp - dir_vers_j * 2.5 * dt
		pas.y = monde.gen.hauteur(pas.x, pas.z)
		_gerard.global_position = pas
	if dir_vers_j.length() > 0.01:
		_gerard.rotation.y = lerp_angle(_gerard.rotation.y, atan2(dir_vers_j.x, dir_vers_j.z), dt * 6.0)
	_t_replique -= dt
	if _t_replique <= 0.0 and dist < 32.0:
		_t_replique = 18.0
		monde.ecran.message(REPLIQUES[_idx_replique % REPLIQUES.size()], Color(0.88, 0.82, 0.72))
		_idx_replique += 1


func _lancer_mini_boss() -> void:
	etat = "boss"
	var p := monde.heros.global_position + monde.heros.avant_monde() * 14.0
	p.y = monde.gen.hauteur(p.x, p.z)
	if is_instance_valid(_gerard):
		p = _gerard.global_position
		if p.distance_to(monde.heros.global_position) > 22.0:
			p = monde.heros.global_position + monde.heros.avant_monde() * 14.0
			p.y = monde.gen.hauteur(p.x, p.z)
		_gerard.queue_free()
		_gerard = null
	_boss = BossFKC.new()
	add_child(_boss)
	_boss.preparer(monde, p)
	monde.ecran.message("★ MINI-BOSS : GÉRARD EN SKATE — « AH ! C'ÉTAIT BIEN VOUS ! RENDS-MOI MON TRUC DE CARAVANE ! »", Color(1.0, 0.35, 0.25))
	Bruits.jouer(monde.heros, "rugit", p, 1.35, 4.0)


class BalleFKC extends MeshInstance3D:
	var monde: Monde
	var dir := Vector3.FORWARD
	var deg := 10.0
	var vie := 1.4

	func _physics_process(dt: float) -> void:
		if not is_instance_valid(monde) or not is_instance_valid(monde.heros):
			queue_free()
			return
		global_position += dir * 26.0 * dt
		vie -= dt
		if global_position.distance_to(monde.heros.global_position + Vector3.UP * 0.95) < 1.15:
			monde.combat.subir(deg, dir * 5.0)
			queue_free()
			return
		if vie <= 0.0:
			queue_free()


# ============================================================================== Mini-Boss : Gérard en skate + AK-47

class BossFKC extends Cible:
	var monde: Monde
	var _visuel: Node3D
	var _skate: Node3D
	var _ak: Node3D
	var _lbl: Label3D
	var _t := 0.0
	var _t_tir := 1.4
	var _rafale := 0
	var _t_balle := 0.0
	var _vel := Vector3.ZERO
	var _saut_y := 0.0
	var _saut_vy := 0.0
	var _sens := 1.0

	func preparer(m: Monde, pos: Vector3) -> void:
		monde = m
		var niv := m.combat.niveau_heros()
		pv_max = round(750.0 * (1.0 + 0.2 * float(niv - 1)))
		pv = pv_max
		collision_layer = 4
		collision_mask = 1
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.65
		cap.height = 2.0
		cs.shape = cap
		cs.position.y = 1.0
		add_child(cs)
		_visuel = (load("res://assets/monde/pnj_gerard.glb") as PackedScene).instantiate()
		Toon.appliquer(_visuel, 0.01, false)
		_visuel.position.y = 0.20
		add_child(_visuel)
		# Son skate sous les pieds
		_skate = (load("res://assets/arsenal/skate/skate.glb") as PackedScene).instantiate()
		Toon.appliquer(_skate, 0.008, false)
		_skate.scale = Vector3.ONE * 1.18
		add_child(_skate)
		# Son AK-47 Blender dans les mains
		_ak = (load("res://assets/monde/arme_ak47.glb") as PackedScene).instantiate()
		Toon.appliquer(_ak, 0.008, false)
		_ak.position = Vector3(0.26, 1.02, 0.34)
		_visuel.add_child(_ak)
		_lbl = Label3D.new()
		_lbl.text = "GÉRARD (SKATE + AK-47)"
		_lbl.font_size = 44
		_lbl.modulate = Color(1.0, 0.35, 0.25)
		_lbl.outline_size = 10
		_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_lbl.position = Vector3(0, 2.55, 0)
		add_child(_lbl)
		global_position = pos
		add_to_group("cibles")

	func _faire_ak47() -> Node3D:
		var g := Node3D.new()
		var b := func(taille: Vector3, pos: Vector3, col: Color, rot := Vector3.ZERO) -> void:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = taille
			mi.mesh = bm
			mi.position = pos
			mi.rotation = rot
			var mat := StandardMaterial3D.new()
			mat.albedo_color = col
			mi.material_override = mat
			g.add_child(mi)
		var bois := Color(0.52, 0.28, 0.12)
		var acier := Color(0.14, 0.15, 0.18)
		b.call(Vector3(0.07, 0.11, 0.34), Vector3(0, -0.02, -0.22), bois)          # crosse bois
		b.call(Vector3(0.08, 0.12, 0.36), Vector3(0, 0.0, 0.08), acier)            # boîtier
		b.call(Vector3(0.07, 0.10, 0.26), Vector3(0, 0.0, 0.36), bois)             # garde-main bois
		b.call(Vector3(0.04, 0.04, 0.42), Vector3(0, 0.02, 0.62), acier)           # canon
		b.call(Vector3(0.06, 0.26, 0.10), Vector3(0, -0.15, 0.20), acier, Vector3(0.28, 0, 0))  # chargeur banane
		return g

	func milieu() -> Vector3:
		return global_position + Vector3.UP * 1.15

	func point_proche(p: Vector3) -> Vector3:
		var m := milieu()
		return m + (p - m).limit_length(0.75)

	func projeter(i: Vector3) -> void:
		_vel += i.slide(Vector3.UP) * 0.45

	func attirer(v: Vector3) -> void:
		_vel += v.slide(Vector3.UP) * 0.25

	func subir(degats: float, impulsion: Vector3, point := Vector3.INF) -> void:
		if mort or degats <= 0.0:
			return
		pv -= degats
		_cumul += degats
		if _t_chiffre <= 0.0 or degats >= 50.0:
			Vfx.nombre(monde, (point if point != Vector3.INF else milieu()) + Vector3.UP * 0.6, _cumul)
			_cumul = 0.0
			_t_chiffre = 0.25
		projeter(impulsion)
		if _lbl:
			_lbl.text = "GÉRARD — %d / %d PV" % [maxi(int(pv), 0), int(pv_max)]
		if pv <= 0.0:
			mort = true
			Vfx.gerbe(monde, milieu(), "etincelles", 45, 2.0, Color(1.0, 0.82, 0.25))
			Vfx.onde(monde, global_position + Vector3.UP * 0.2, Color(1.0, 0.4, 0.2), 6.0, 0.45)
			Bruits.jouer(monde.heros, "victoire", milieu(), 1.0, 3.0)
			monde.combat.gagner_xp(1200.0)
			monde.ecran.message("★ GÉRARD VAINCU ! (+1200 XP) — Finalement c'était juste un seau de tenders FKC.", Color(1.0, 0.88, 0.35))
			queue_free()

	func _physics_process(dt: float) -> void:
		if mort or monde == null or monde.heros == null or not is_instance_valid(monde.heros):
			return
		_t += dt
		_t_chiffre = maxf(_t_chiffre - dt, 0.0)
		var hp := monde.heros.global_position
		var vers := (hp - global_position).slide(Vector3.UP)
		var dist := vers.length()
		var dir := vers.normalized() if dist > 0.1 else Vector3.FORWARD
		if int(_t) % 5 == 0 and randf() < dt * 0.5:
			_sens = -_sens
		# Il glisse en skate : fonce vers le joueur puis tourne autour en tirant
		var tang := Vector3(-dir.z, 0, dir.x) * _sens
		var cible_v := (dir * (1.0 if dist > 11.0 else (-0.4 if dist < 6.0 else 0.2)) + tang * 0.85).normalized() * 9.5
		_vel = _vel.lerp(cible_v, 1.0 - exp(-dt * 4.5))
		var np := global_position + _vel * dt
		np.y = monde.gen.hauteur(np.x, np.z)
		# Petit ollie de temps en temps sur son skate
		if _saut_y <= 0.0 and randf() < dt * 0.35:
			_saut_vy = 5.5
		if _saut_y > 0.0 or _saut_vy > 0.0:
			_saut_vy -= 18.0 * dt
			_saut_y = maxf(_saut_y + _saut_vy * dt, 0.0)
			if _saut_y <= 0.0:
				_saut_vy = 0.0
		global_position = np + Vector3.UP * _saut_y
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), dt * 9.0)
		# Rafales d'AK-47 (3 balles traçantes esquivables et parables)
		_t_tir -= dt
		if _t_tir <= 0.0 and dist < 34.0 and _rafale <= 0:
			_rafale = 3
			_t_balle = 0.0
			_t_tir = 2.2
		if _rafale > 0:
			_t_balle -= dt
			if _t_balle <= 0.0:
				_rafale -= 1
				_t_balle = 0.14
				_tirer_balle(hp + Vector3.UP * 1.0)

	func _tirer_balle(cible_p: Vector3) -> void:
		var o := global_position + Vector3.UP * 1.3 + Vector3(sin(rotation.y), 0, cos(rotation.y)) * 0.8
		var d := (cible_p - o).normalized()
		if d.length() < 0.01:
			d = Vector3.FORWARD
		Bruits.jouer(monde.heros, "tir", o, 1.15, 1.0)
		Vfx.gerbe(monde, o, "etincelles", 6, 0.35, Color(1.0, 0.8, 0.25))
		var proj := BalleFKC.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.10, 0.10, 0.65)
		proj.mesh = bm
		proj.material_override = Vfx.mat_lumiere(Color(1.0, 0.82, 0.22), 4.0)
		proj.monde = monde
		proj.dir = d
		proj.deg = 11.0 * Difficulte.degats(monde.combat.niveau_heros())
		monde.add_child(proj)
		proj.global_position = o
		if absf(d.y) < 0.98:
			proj.look_at(o + d, Vector3.UP)
