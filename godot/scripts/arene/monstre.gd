class_name Monstre
extends Cible
## Monstre low poly du mode horde : léger (pas de squelette ni de ragdoll), animé par code selon son espèce,
## poursuit le joueur, frappe au contact, recule quand il est touché, éclate en morceaux et lâche une gemme.
## Il hérite de Cible : tous les sorts, la gravité des puits, le gel et l'expérience fonctionnent pareil.

## espèce -> [PV au niveau 1, vitesse (m/s), dégâts au contact, rayon, xp, spécialité affichée]
const ESPECES := {
	"gobelin": [40.0, 4.6, 8.0, 0.38, 6.0, "combattant"],
	"champignon": [26.0, 5.5, 6.0, 0.34, 4.0, "survivaliste"],
	"oeil_volant": [22.0, 6.2, 5.0, 0.36, 5.0, "magicien"],
	"cristallin": [140.0, 2.6, 16.0, 0.5, 18.0, "batisseur"],
}

var espece := "gobelin"
var pantin: Pantin
var _vitesse := 4.0
var _degats := 8.0
var _xp := 5.0
var _t := 0.0
var _recul := Vector3.ZERO
var _frappe := 0.0
var _armer := 0.0            # anticipation : il prend son élan avant de frapper (dessin animé)
var _coup := 0.0             # vient d'être touché (recul de la tête, grimace)
var _au_sol := true
var _saut := 0.0             # champignon : phase de bond
var _vol := 0.0
var horde: Node


func preparer(esp: String, niv: int, j: Node3D) -> void:
	espece = esp
	joueur = j
	hostile = true
	niveau = niv
	var d: Array = ESPECES[esp]
	specialite = d[5]
	pv_max = round(float(d[0]) * (1.0 + 0.25 * (niv - 1)))
	pv = pv_max
	_vitesse = float(d[1]) * randf_range(0.9, 1.1)
	_degats = float(d[2]) * (1.0 + 0.1 * (niv - 1))
	_xp = float(d[4]) * (1.0 + 0.2 * (niv - 1))
	collision_layer = COUCHE
	collision_mask = 1 | 4
	_forme = CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = float(d[3])
	_forme.shape = sp
	_forme.position.y = float(d[3]) + (0.7 if esp == "oeil_volant" else 0.0)
	add_child(_forme)
	pantin = Pantin.new()
	add_child(pantin)
	pantin.charger(esp)
	if esp == "cristallin":
		pantin.scale = Vector3.ONE * 1.25
	ragdoll = Ragdoll.new(null, self)
	_t = randf() * 10.0
	add_to_group("cibles")
	add_to_group("monstres")


func _ready() -> void:
	_depart = global_position


## Coups : recul, clignotement, petite pause ; à 0 PV il éclate et lâche sa gemme
func subir(degats: float, impulsion: Vector3, point := Vector3.INF) -> void:
	if mort:
		return
	pv -= degats
	touche.emit(self, degats)
	get_tree().call_group("joueur", "credit_degats", minf(degats, maxf(pv + degats, 0.0)))
	_cumul += degats
	if _t_chiffre <= 0.0 or degats >= 25.0:
		Vfx.nombre(get_parent(), global_position + Vector3.UP * 1.3, _cumul)
		_cumul = 0.0
		_t_chiffre = 0.3
	projeter(impulsion)
	if pantin and degats > 0.0:
		pantin.flash()
		# réaction de dessin animé : écrasé, il part en arrière, la tête suit avec retard
		pantin.impact(-clampf(degats / 30.0, 0.15, 0.6))
		var loc := pantin.global_transform.basis.inverse() * impulsion.normalized() if impulsion.length() > 0.01 else Vector3(0, 0, -1)
		pantin.secouer(Vector3(-loc.z, 0, loc.x) * clampf(degats / 10.0, 2.0, 9.0))
		_coup = 0.35
	if pv <= 0.0:
		mort = true
		vaincu.emit(self)
		pantin.eclater(get_parent(), _recul)
		Vfx.gerbe(get_parent(), global_position + Vector3.UP * 0.5, "etincelles", 14, 0.6)
		if horde and horde.has_method("gemme"):
			horde.gemme(global_position, _xp)
		queue_free()


func projeter(impulsion: Vector3) -> void:
	var p := impulsion
	p.y = 0.0
	_recul += p * (0.35 if espece == "cristallin" else 1.0)
	_etourdi = maxf(_etourdi, minf(impulsion.length() * 0.03, 0.4))


func geler(t: float) -> void:
	_gel = maxf(_gel, t)
	_etourdi = maxf(_etourdi, t)
	if pantin:
		pantin.flash(0.15)


func _physics_process(dt: float) -> void:
	if mort:
		return
	_t += dt
	_t_chiffre -= dt
	_gel = maxf(_gel - dt, 0.0)
	_etourdi = maxf(_etourdi - dt, 0.0)
	_frappe = maxf(_frappe - dt, 0.0)
	var vers := Vector3.ZERO
	var dist := 99.0
	if joueur:
		vers = joueur.global_position - global_position
		vers.y = 0.0
		dist = vers.length()
		if dist > 0.01:
			vers /= dist
	var v := Vector3.ZERO
	if _etourdi <= 0.0 and _gel <= 0.0:
		match espece:
			"champignon":
				# il avance par bonds : il se tasse, décolle, retombe
				_saut += dt / 0.55
				if _saut >= 1.0:
					_saut = 0.0
				var en_l_air := _saut > 0.3 and _saut < 0.85
				v = vers * (_vitesse * 1.8 if en_l_air else 0.0)
			_:
				v = vers * _vitesse
		if dist < 1.0 + float(ESPECES[espece][3]) or _armer > 0.0:
			v = Vector3.ZERO
			if _frappe <= 0.0 and _armer <= 0.0 and joueur.has_method("subir"):
				_armer = 0.4          # anticipation : il se tasse et arme son coup…
	if _armer > 0.0:
		_armer -= dt
		if _armer <= 0.0 and _etourdi <= 0.0 and _gel <= 0.0:
			# …puis frappe (étirement vers l'avant)
			_frappe = 1.0
			pantin.impact(0.45)
			if dist < 1.6 + float(ESPECES[espece][3]) and joueur and joueur.has_method("subir"):
				joueur.subir(_degats, vers * 3.0)
	v += _recul + _poussee
	_recul = _recul.move_toward(Vector3.ZERO, 22.0 * dt)
	_poussee = _poussee.move_toward(Vector3.ZERO, 12.0 * dt)
	velocity.x = v.x
	velocity.z = v.z
	if espece == "oeil_volant":
		velocity.y = (0.0 - global_position.y) * 4.0      # il plane : le corps porte sa hauteur
	elif is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= 19.0 * dt
	move_and_slide()
	var sol := is_on_floor()
	if sol and not _au_sol and espece != "oeil_volant":
		pantin.impact(-0.35)          # atterrissage : écrasé
	_au_sol = sol
	_coup = maxf(_coup - dt, 0.0)
	if global_position.distance_to(Vector3.ZERO) > 60.0 or global_position.y < -10.0:
		queue_free()
	if vers.length() > 0.1 and _gel <= 0.0:
		pantin.rotation.y = lerp_angle(pantin.rotation.y, atan2(vers.x, vers.z), 1.0 - exp(-dt * 10.0))
	var vl := pantin.global_transform.basis.inverse() * Vector3(velocity.x, 0, velocity.z)
	pantin.penche_cible = Vector3(clampf(vl.z * 0.04, -0.25, 0.25), 0, clampf(-vl.x * 0.04, -0.2, 0.2))
	if pantin.tic(dt) and _gel <= 0.0:
		_animer(Vector3(velocity.x, 0, velocity.z).length())


## La pose de chaque espèce, recalculée 12 fois par seconde
func _animer(vit: float) -> void:
	var t := _t
	var p := pantin
	# anticipation (0 → 1 pendant qu'il arme), frappe (1 → 0 juste après le coup)
	var arme := 1.0 - clampf(_armer / 0.4, 0.0, 1.0) if _armer > 0.0 else 0.0
	var frappe := clampf((_frappe - 0.75) / 0.25, 0.0, 1.0)
	var touche := clampf(_coup / 0.35, 0.0, 1.0)
	var respire := sin(t * 3.0)
	var marche := clampf(vit / 3.0, 0.0, 1.0)
	match espece:
		"gobelin":
			var c := t * (5.0 + vit * 1.8)
			var pas := sin(c)
			var rebond := absf(cos(c))
			# démarche sautillante : écrasé à chaque pas, étiré entre deux
			p.poser("corps", Vector3(0.2 * marche - arme * 0.35 + frappe * 0.5, 0, pas * 0.22 * marche),
				Vector3(0, rebond * 0.1 * marche - arme * 0.06, 0),
				Vector3(1.0 + (1.0 - rebond) * 0.1 * marche + arme * 0.12, 1.0 - (1.0 - rebond) * 0.12 * marche + respire * 0.03 - arme * 0.15 + frappe * 0.12, 1.0 + arme * 0.12))
			p.poser("tete", Vector3(-0.12 + sin(c * 2.0) * 0.1 * marche - touche * 0.6 + arme * 0.25, sin(t * 0.7) * 0.3 * (1.0 - marche), -pas * 0.18 * marche),
				Vector3(0, respire * 0.015, 0), Vector3.ONE * (1.0 + touche * 0.15))
			p.poser("pied_g", Vector3(pas * 0.9 * marche, 0, 0), Vector3(0, maxf(-pas, 0.0) * 0.12 * marche, 0))
			p.poser("pied_d", Vector3(-pas * 0.9 * marche, 0, 0), Vector3(0, maxf(pas, 0.0) * 0.12 * marche, 0))
			p.poser("bras_g", Vector3(-pas * 0.8 * marche + arme * 0.6, 0, -0.25 - arme * 0.3))
			# gourdin : levé très haut derrière la tête (anticipation), puis abattu avec dépassement
			p.poser("bras_d", Vector3(pas * 0.7 * marche - arme * 2.8 + frappe * 1.3, 0, 0.25 + arme * 0.2), Vector3.ZERO, Vector3(1.0, 1.0 + frappe * 0.25, 1.0))
		"champignon":
			var s2 := _saut
			var tasse := clampf(1.0 - absf(s2 - 0.15) / 0.15, 0.0, 1.0)
			var haut := sin(clampf((s2 - 0.3) / 0.55, 0.0, 1.0) * PI)
			var monte := clampf((s2 - 0.3) / 0.25, 0.0, 1.0) * (1.0 - clampf((s2 - 0.55) / 0.1, 0.0, 1.0))
			var etire := monte * 0.35
			p.poser("corps", Vector3(-arme * 0.3 + frappe * 0.4, 0, 0), Vector3(0, haut * 0.6, 0),
				Vector3(1.0 + tasse * 0.35 - etire * 0.3 + arme * 0.2, 1.0 - tasse * 0.4 + etire - arme * 0.3 + frappe * 0.3 + respire * 0.03, 1.0 + tasse * 0.35 - etire * 0.3 + arme * 0.2))
			# le chapeau traîne derrière : il s'écrase quand le corps monte, s'évase quand il retombe
			p.poser("tete", Vector3(sin(t * 9.0) * 0.1 * haut - touche * 0.5, 0, cos(t * 7.0) * 0.1), Vector3(0, haut * 0.6, 0),
				Vector3(1.0 + tasse * 0.2 + etire * 0.25 + touche * 0.2, 1.0 - tasse * 0.25 - etire * 0.2, 1.0 + tasse * 0.2 + etire * 0.25 + touche * 0.2))
			p.poser("pied_g", Vector3(-haut * 0.7, 0, -haut * 0.3), Vector3(0, haut * 0.5, 0))
			p.poser("pied_d", Vector3(-haut * 0.7, 0, haut * 0.3), Vector3(0, haut * 0.5, 0))
		"oeil_volant":
			var b := sin(t * 16.0)
			var flotte := sin(t * 3.0) * 0.15 - 0.1
			# piqué : il recule (anticipation) puis fonce en avant, ailes collées
			p.poser("corps", Vector3(0.3 * marche - arme * 0.5 + frappe * 0.6, 0, sin(t * 2.0) * 0.15),
				Vector3(0, flotte, -arme * 0.25 + frappe * 0.35), Vector3.ONE * (1.0 - arme * 0.15 + frappe * 0.3 + touche * 0.25))
			var ailes := b * (0.9 - arme * 0.5) - arme * 0.6
			p.poser("aile_g", Vector3(0, 0, -ailes), Vector3(0, flotte, -arme * 0.25 + frappe * 0.35))
			p.poser("aile_d", Vector3(0, 0, ailes), Vector3(0, flotte, -arme * 0.25 + frappe * 0.35))
			p.poser("queue", Vector3(sin(t * 5.0) * 0.5, sin(t * 4.0) * 0.6, 0), Vector3(0, flotte, -arme * 0.25 + frappe * 0.35))
		"cristallin":
			var c := t * (2.4 + vit * 1.0)
			var pas := sin(c)
			var lourd := absf(sin(c))
			# lourd : il bascule d'un pied sur l'autre, chaque pas l'écrase un peu
			p.poser("corps", Vector3(0.12 - arme * 0.3 + frappe * 0.45, pas * 0.15 * marche, pas * 0.16 * marche),
				Vector3(0, (1.0 - lourd) * 0.06 * marche - arme * 0.1, 0),
				Vector3(1.0 + arme * 0.12, 1.0 + respire * 0.02 - arme * 0.12 + frappe * 0.1 - (1.0 - lourd) * 0.05 * marche, 1.0 + arme * 0.12))
			p.poser("tete", Vector3(-touche * 0.5 + arme * 0.2, -pas * 0.2 * marche, 0))
			p.poser("pied_g", Vector3(pas * 0.5 * marche, 0, 0), Vector3(0, maxf(-pas, 0.0) * 0.16 * marche, 0))
			p.poser("pied_d", Vector3(-pas * 0.5 * marche, 0, 0), Vector3(0, maxf(pas, 0.0) * 0.16 * marche, 0))
			# les deux poings levés (anticipation), puis abattus ensemble
			p.poser("bras_g", Vector3(pas * 0.5 * marche - arme * 2.6 + frappe * 1.4, 0, -0.15 - arme * 0.2))
			p.poser("bras_d", Vector3(-pas * 0.5 * marche - arme * 2.6 + frappe * 1.4, 0, 0.15 + arme * 0.2))
