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
	_cumul += degats
	if _t_chiffre <= 0.0 or degats >= 25.0:
		Vfx.nombre(get_parent(), global_position + Vector3.UP * 1.3, _cumul)
		_cumul = 0.0
		_t_chiffre = 0.3
	projeter(impulsion)
	if pantin and degats > 0.0:
		pantin.flash()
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
		if dist < 1.0 + float(ESPECES[espece][3]):
			v = Vector3.ZERO
			if _frappe <= 0.0 and joueur.has_method("subir"):
				_frappe = 1.0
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
	if global_position.distance_to(Vector3.ZERO) > 60.0 or global_position.y < -10.0:
		queue_free()
	if vers.length() > 0.1 and _gel <= 0.0:
		pantin.rotation.y = lerp_angle(pantin.rotation.y, atan2(vers.x, vers.z), 1.0 - exp(-dt * 10.0))
	if pantin.tic(dt) and _gel <= 0.0:
		_animer(Vector3(velocity.x, 0, velocity.z).length())


## La pose de chaque espèce, recalculée 12 fois par seconde
func _animer(vit: float) -> void:
	var t := _t
	var p := pantin
	var attaque := clampf((_frappe - 0.7) / 0.3, 0.0, 1.0)     # bras levé puis abattu au début de la frappe
	match espece:
		"gobelin":
			var c := t * (4.0 + vit * 1.6)
			var pas := sin(c)
			p.poser("corps", Vector3(0.15 * clampf(vit / 4.0, 0, 1), 0, pas * 0.18), Vector3(0, absf(cos(c)) * 0.06, 0))
			p.poser("tete", Vector3(-0.1 + sin(c * 2.0) * 0.08, sin(c * 0.5) * 0.2, -pas * 0.12))
			p.poser("pied_g", Vector3(pas * 0.7, 0, 0), Vector3(0, maxf(-pas, 0.0) * 0.08, 0))
			p.poser("pied_d", Vector3(-pas * 0.7, 0, 0), Vector3(0, maxf(pas, 0.0) * 0.08, 0))
			p.poser("bras_g", Vector3(-pas * 0.6, 0, -0.2))
			p.poser("bras_d", Vector3(pas * 0.5 - attaque * 2.4 + (1.0 - attaque) * (0.6 if _frappe > 0.4 else 0.0), 0, 0.2))
		"champignon":
			var s := _saut
			var tasse := clampf(1.0 - absf(s - 0.15) / 0.15, 0.0, 1.0)   # se tasse avant de sauter
			var haut := sin(clampf((s - 0.3) / 0.55, 0.0, 1.0) * PI)
			var etire := haut * 0.25
			p.poser("corps", Vector3.ZERO, Vector3(0, haut * 0.55, 0), Vector3(1.0 + tasse * 0.3 - etire * 0.3, 1.0 - tasse * 0.35 + etire, 1.0 + tasse * 0.3 - etire * 0.3))
			p.poser("tete", Vector3(sin(t * 9.0) * 0.12 * haut, 0, cos(t * 7.0) * 0.12), Vector3(0, haut * 0.55 - tasse * 0.12, 0), Vector3(1.0 + tasse * 0.15, 1.0 - tasse * 0.2, 1.0 + tasse * 0.15))
			p.poser("pied_g", Vector3(-haut * 0.6, 0, 0), Vector3(0, haut * 0.5, 0))
			p.poser("pied_d", Vector3(-haut * 0.6, 0, 0), Vector3(0, haut * 0.5, 0))
		"oeil_volant":
			var b := sin(t * 18.0)
			p.poser("corps", Vector3(0.25 * clampf(vit / 6.0, 0, 1), 0, sin(t * 2.0) * 0.15), Vector3(0, sin(t * 3.0) * 0.12 - 0.1, 0), Vector3.ONE * (1.0 + attaque * 0.25))
			p.poser("aile_g", Vector3(0, 0, -b * 0.9), Vector3(0, sin(t * 3.0) * 0.12 - 0.1, 0))
			p.poser("aile_d", Vector3(0, 0, b * 0.9), Vector3(0, sin(t * 3.0) * 0.12 - 0.1, 0))
			p.poser("queue", Vector3(sin(t * 5.0) * 0.4, sin(t * 4.0) * 0.5, 0), Vector3(0, sin(t * 3.0) * 0.12 - 0.1, 0))
		"cristallin":
			var c := t * (2.2 + vit * 0.9)
			var pas := sin(c)
			p.poser("corps", Vector3(0.12, pas * 0.12, pas * 0.12), Vector3(0, absf(cos(c)) * 0.05, 0))
			p.poser("tete", Vector3(0, -pas * 0.15, 0))
			p.poser("pied_g", Vector3(pas * 0.45, 0, 0), Vector3(0, maxf(-pas, 0.0) * 0.12, 0))
			p.poser("pied_d", Vector3(-pas * 0.45, 0, 0), Vector3(0, maxf(pas, 0.0) * 0.12, 0))
			p.poser("bras_g", Vector3(-pas * 0.5 - attaque * 2.0, 0, -0.15))
			p.poser("bras_d", Vector3(pas * 0.5 - attaque * 2.0, 0, 0.15))
