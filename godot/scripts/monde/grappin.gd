class_name Grappin
extends Node3D
## Petit grappin, laissé par le premier gros boss vaincu. Il s'accroche au décor et tire le héros (à pied ou en skate) ;
## sur un monstre léger, c'est le monstre qui vient ; sur un boss, c'est le héros qui va au boss.

const PORTEE := 48.0
const VITESSE := 30.0
const RECHARGE := 1.1

var h: Heros
var etat := ""                           # vide, vol, tire, retour
var recharge := 0.0
var prise := Vector3.ZERO                # ce que l'on vise (pour le viseur)
var a_portee := false

var _p := Vector3.ZERO                   # crochet
var _but := Vector3.ZERO
var _cible: Node3D
var _t := 0.0
var _touche := false
var _crochet: Node3D
var _corde: MeshInstance3D


func _ready() -> void:
	top_level = true
	_crochet = (load("res://assets/arsenal/skate/crochet.glb") as PackedScene).instantiate()
	add_child(_crochet)
	Toon.appliquer(_crochet, 0.01, false)
	_corde = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.022
	c.bottom_radius = 0.022
	c.height = 1.0
	c.radial_segments = 5
	c.rings = 0
	_corde.mesh = c
	_corde.material_override = Vfx.mat_lumiere(Color(0.45, 0.5, 1.0), 0.95)
	_corde.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_corde)
	visible = false


func debloque() -> bool:
	return Partie.rapide or (h.global_position.y > 220.0) or Arene.dedans != null and Arene.dedans.grappin_prete() or h.combat != null and (not h.combat.boss_vaincus.is_empty() or not h.combat.formes.is_empty() or h.combat.maitrise.tout_debloque)


func _viser() -> Dictionary:
	if h.cam == null or not h.cam.is_inside_tree():
		return {}
	var o := h.cam.global_position
	var d := -h.cam.global_basis.z
	var esp := h.get_world_3d().direct_space_state
	# tolérance de visée : si le centre passe à côté, on essaie un petit cercle autour
	for k in 9:
		var e := d
		if k > 0:
			var a := k * TAU / 8.0
			e = (d + (h.cam.global_basis.x * cos(a) + h.cam.global_basis.y * sin(a)) * 0.05).normalized()
		var q := PhysicsRayQueryParameters3D.create(o, o + e * (PORTEE + 8.0), 1 | 4)
		q.exclude = [h.get_rid()]
		var r := esp.intersect_ray(q)
		if not r.is_empty() and h.global_position.distance_to(r.position) <= PORTEE and (r.position as Vector3 - h.global_position).dot(d) > 0.0:
			return r
	return {"libre": o + d * PORTEE}


func appuyer() -> void:
	if etat == "tire":
		lacher(true)
		return
	if etat != "" or recharge > 0.0:
		return
	var r := _viser()
	if r.is_empty():
		return
	_touche = r.has("position")
	_but = r.position if _touche else r.libre
	_cible = null
	if _touche:
		var c = Cible.de(r.collider)
		if c != null:
			_cible = c
	etat = "vol"
	_t = 0.0
	_p = _main()
	visible = true
	recharge = RECHARGE
	Bruits.jouer(h, "lame", h.global_position, 0.7, 2.0)


func _main() -> Vector3:
	return h.global_position + h.grav.y * 1.25 + h.avant_monde() * 0.3


func lacher(elan := false, instant := false) -> void:
	if etat == "":
		visible = false
		return
	if etat == "tire":
		h.velocity *= 0.85
		h.velocity.y = maxf(h.velocity.y, 0.0) + (8.5 if elan else 4.0)
		h._sauts_air = 1
		h._dash_air = 1
	_cible = null
	_t = 0.0
	if instant:
		etat = ""
		visible = false
		_p = _main()
		return
	etat = "retour"


## Vrai tant que le grappin dirige le mouvement du héros
func physique(dt: float, appui_saut: bool) -> bool:
	recharge = maxf(recharge - dt, 0.0)
	match etat:
		"vol":
			_t += dt
			if is_instance_valid(_cible):
				_but = (_cible as BossGeant).prise(h.global_position) if _cible is BossGeant else (_cible.point_proche(_p) if _cible is Boss else _cible.milieu())
			_p = _p.move_toward(_but, 170.0 * dt)
			if _p.distance_to(_but) < 0.3 or _t > 0.75:
				if not _touche or _t > 0.75:
					etat = "retour"
					_t = 0.0
				else:
					_accrocher()
		"tire":
			_t += dt
			if is_instance_valid(_cible):
				_but = (_cible as BossGeant).prise(h.global_position) + Vector3.UP * 1.5 if _cible is BossGeant else _cible.point_proche(h.global_position + h.grav.y)
			_p = _but
			var d := _but - (h.global_position + h.grav.y * 0.9)
			var l := d.length()
			if appui_saut:
				lacher(true)
			elif l < 3.0 and is_instance_valid(_cible) and _cible is BossGeant:      # on se pose sur son dos, sans passer par-dessus
				lacher()
				h.velocity = Vector3.DOWN * 2.0
			elif l < 1.9 or _t > 2.2 or (_t > 0.35 and h.velocity.length() < 3.0):
				lacher(l < 1.9)
			else:
				h.velocity = h.velocity.lerp(h.grav.transposed() * (d / l * VITESSE) + Vector3.UP * 1.5, 1.0 - exp(-dt * 9.0))
		"retour":
			_t += dt
			_p = _p.move_toward(_main(), 140.0 * dt)
			if _p.distance_to(_main()) < 0.8 or _t > 0.45:
				etat = ""
				visible = false
	return etat == "tire"


func _accrocher() -> void:
	Bruits.jouer(h, "os", _but, 1.2, 2.0)
	Vfx.gerbe(h.get_parent(), _but, "etincelles", 14, 0.8, Color(0.5, 0.6, 1.0))
	if is_instance_valid(_cible) and not (_cible is Boss):
		# un monstre ordinaire vole vers le héros
		var v := h.global_position - _cible.global_position
		_cible.subir(6.0, v.normalized() * clampf(v.length() * 1.5, 9.0, 20.0) + Vector3.UP * 5.0, _but)
		lacher()
		return
	etat = "tire"
	_t = 0.0
	h.secouer(0.12)
	if h.skate and h.skate.sur:
		h.skate.accroche()


func _process(_dt: float) -> void:
	a_portee = false
	if debloque() and etat == "" and h.actif:
		var r := _viser()
		a_portee = r.has("position")
		if a_portee:
			prise = r.position
	if not visible:
		return
	var a := _main()
	var d := _p - a
	var l := maxf(d.length(), 0.05)
	d /= l
	var x := (Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).cross(d).normalized()
	_corde.global_transform = Transform3D(Basis(x, d * l, x.cross(d)), a + d * l * 0.5)
	_crochet.global_transform = Transform3D(Basis(x, d.cross(x), d), _p)
