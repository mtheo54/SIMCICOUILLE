class_name QueteFKC
extends Node3D
## Quête secondaire décalée « FKC » :
## - Un restaurant FKC près de la place de la ville, avec un employé en uniforme rouge & blanc.
## - Un PNJ paranoïaque en doudoune noire (« Gérard ») suit discrètement le héros de loin partout dans le monde
##   en répétant « Mais c'est pas vous… mais vous savez très bien. À minuit, quand les lumières s'éteignent… ».
## - Quand l'employé FKC remet le « Seau Mystère » au héros (bouton d'action), Gérard l'accuse et déclenche un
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
var _vers_place := 0.0
var _employe: Habitant
var _gerard: Habitant
var _boss: BossFKC
var _t := 0.0
var _t_replique := 8.0
var _idx_replique := 0
var _pas_gerard := 0.0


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
	_vers_place = atan2(face.x, face.y)
	var rot := _vers_place                  # la façade du modèle regarde vers +Z : porte et enseigne côté place
	var stand: Node3D = (load("res://assets/monde/fkc_stand.glb") as PackedScene).instantiate()
	Toon.appliquer(stand, 0.012, false)
	add_child(stand)
	stand.position = pos_fkc
	stand.rotation.y = rot
	# collision solide du stand
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(9.2, 5.2, 6.6)
	cs.shape = bx
	cs.position = Vector3(0, 2.6, -0.2)
	sb.add_child(cs)
	stand.add_child(sb)
	# repère au sol devant l'entrée
	var av := Vector3(sin(rot), 0, cos(rot))
	pos_fkc = stand.position + av * 5.2
	pos_fkc.y = monde.gen.hauteur(pos_fkc.x, pos_fkc.z)


func _creer_employe() -> void:
	_employe = Habitant.new().preparer("employe_fkc", {"nom": "Employé du FKC", "modele": "employe_fkc", "fichier": "res://assets/monde/employe_fkc.glb",
		"couleur": Color(0.9, 0.2, 0.2), "posture": "seau_en_main"}, monde.gen)
	add_child(_employe)
	_employe.position = pos_fkc
	_employe.rotation.y = _vers_place


func _creer_gerard() -> void:
	_gerard = Habitant.new().preparer("gerard", {"nom": "Gérard", "modele": "gerard", "fichier": "res://assets/monde/gerard.glb",
		"couleur": Color(0.88, 0.82, 0.72), "posture": "mefiant"}, monde.gen)
	add_child(_gerard)
	var p := pos_fkc + Vector3(14.0, 0, 12.0)
	p.y = monde.gen.hauteur(p.x, p.z)
	_gerard.position = p


## Ce que propose le bouton d'action, ici
func invite() -> String:
	if etat != "suit" or a_objet or not is_instance_valid(_employe) or monde.heros.global_position.distance_to(_employe.global_position) > 4.5:
		return ""
	return "%s : PARLER À L'EMPLOYÉ" % Touches.nom("agir")


func agir() -> bool:
	if invite() == "":
		return false
	_donner_objet()
	return true


## Gérard ne suit que dans le pays du dessus, et jamais pendant un combat important
func _dehors() -> bool:
	return Arene.dedans == null and not monde.en_bas and not monde.envers.occupe and monde.heros.actif and is_nan(Danger.suspendu) and monde.heros.global_position.y < monde.gen.hauteur(monde.heros.global_position.x, monde.heros.global_position.z) + 60.0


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
				_employe.rotation.y = lerp_angle(_employe.rotation.y, atan2(v.x, v.z), 1.0 - exp(-dt * 4.0))
		_employe.visible = d_emp < 95.0
		if _employe.visible:
			_employe.animer_seul(dt, 0.0, d_emp)
	if etat == "suit" and monde.trame and monde.trame.vus.has("fkc"):
		etat = "fini"                        # déjà réglé dans cette partie
		if is_instance_valid(_gerard):
			_gerard.queue_free()
	elif etat == "suit" and is_instance_valid(_gerard):
		_gerard.visible = _dehors()
		if _gerard.visible:
			_maj_gerard_filature(dt, hp)
	elif etat == "boss":
		if not is_instance_valid(_boss) or _boss.mort:
			etat = "fini"
			monde.trame.vus["fkc"] = true
			monde.combat.sauver()
		elif _boss.global_position.distance_to(hp) > 75.0 or monde.combat.mort != null or not _dehors():
			_boss.queue_free()                 # on est tombé, ou on l'a semé : il reprend sa filature, la quête aussi
			_boss = null
			etat = "suit"
			a_objet = false
			_creer_gerard()


func _donner_objet() -> void:
	a_objet = true
	Bruits.jouer(monde.heros, "gemme", monde.heros.global_position, 1.1, 2.0)
	monde.ecran.message("Employé FKC : « Tiens, garde ce Seau Mystère… fais gaffe à Gérard en doudoune noire ! »", Color(1.0, 0.88, 0.4))
	# Gérard surgit aussitôt et déclenche le mini-boss !
	get_tree().create_timer(2.4, false).timeout.connect(func() -> void:
		if not is_instance_valid(self) or etat != "suit":
			return
		if not _dehors():
			a_objet = false                    # parti entre-temps : il faudra revenir le chercher
			return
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
	_gerard.animer_seul(dt, _pas_gerard, dist)
	var avant := gp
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
	_pas_gerard = lerpf(_pas_gerard, (_gerard.global_position - avant).slide(Vector3.UP).length() / maxf(dt, 0.001), 1.0 - exp(-dt * 10.0))
	_t_replique -= dt
	if _t_replique <= 0.0 and dist < 28.0:
		_t_replique = 110.0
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
	monde.ecran.message("Gérard : « AH ! C'ÉTAIT BIEN VOUS ! RENDS-MOI MON TRUC DE CARAVANE ! »", Color(1.0, 0.35, 0.25))
	Bruits.jouer(monde.heros, "rugit", p, 1.35, 4.0)


# ============================================================================== Mini-Boss : Gérard en skate + AK-47

class BossFKC extends Cible:
	var monde: Monde
	var _visuel: Habitant
	var _skate: Node3D
	var _ak: Node3D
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
		_visuel = Habitant.new().preparer("gerard", {"nom": "Gérard", "modele": "gerard", "fichier": "res://assets/monde/gerard.glb", "couleur": Color.WHITE, "posture": "skate_tire"}, m.gen)
		_visuel._manies = [[], ""]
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
		_ak.position = Vector3(-0.12, 0.98, 0.42)
		_visuel.add_child(_ak)
		global_position = pos
		add_to_group("cibles")
		add_to_group("renvoi")                # ses balles parées lui reviennent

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
		if pv <= 0.0:
			mort = true
			Vfx.gerbe(monde, milieu(), "etincelles", 45, 2.0, Color(1.0, 0.82, 0.25))
			Vfx.onde(monde, global_position + Vector3.UP * 0.2, Color(1.0, 0.4, 0.2), 6.0, 0.45)
			Bruits.jouer(monde.heros, "victoire", milieu(), 1.0, 3.0)
			var gain := monde.evenements.part(0.35)
			monde.combat.gagner_xp(gain)
			monde.ecran.message("GÉRARD VAINCU : +%d d'expérience. Finalement, c'était juste un seau de poulet." % int(gain), Color(1.0, 0.88, 0.35))
			queue_free()

	func _physics_process(dt: float) -> void:
		if mort or monde == null or monde.heros == null or not is_instance_valid(monde.heros):
			return
		_t += dt
		_visuel.animer_seul(dt, 0.0, 99.0)
		_visuel.rotation.z = lerpf(_visuel.rotation.z, clampf(_vel.dot(global_basis.x) * -0.03, -0.3, 0.3), 1.0 - exp(-dt * 5.0))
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
		if _vel.length() > 0.5:                  # un mur : il glisse le long, sans jamais passer à travers
			var o := global_position + Vector3.UP * 1.1
			var m := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + _vel.normalized() * (0.9 + _vel.length() * dt), 1))
			if not m.is_empty() and absf((m.normal as Vector3).y) < 0.5:
				_vel = _vel.slide((m.normal as Vector3).slide(Vector3.UP).normalized())
				_sens = -_sens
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
			_t_balle = 0.5                       # il épaule d'abord : un éclat, un cliquetis, puis les trois balles
			_t_tir = 2.7
			Bruits.jouer(monde.heros, "charge", global_position, 1.7, 0.0)
			Vfx.flash(monde, global_position + Vector3.UP * 1.4, Color(1.0, 0.75, 0.2), 7.0, 6.0, 0.4)
		if _rafale > 0:
			_t_balle -= dt
			if _t_balle <= 0.0:
				_rafale -= 1
				_t_balle = 0.32
				_tirer_balle(hp + Vector3.UP * 1.0)

	func _tirer_balle(cible_p: Vector3) -> void:
		var o := global_position + Vector3.UP * 1.3 + Vector3(sin(rotation.y), 0, cos(rotation.y)) * 0.8
		var d := (cible_p - o).normalized()
		if d.length() < 0.01:
			d = Vector3.FORWARD
		Bruits.jouer(monde.heros, "tir", o, 1.15, 1.0)
		Vfx.gerbe(monde, o, "etincelles", 6, 0.35, Color(1.0, 0.8, 0.25))
		Danger.tir(monde, o, d * 19.0, 11.0 * Difficulte.degats(monde.combat.niveau_heros()), monde.heros, Color(1.0, 0.8, 0.22), {"vie": 2.2, "rayon": 0.75, "taille": 0.15})
