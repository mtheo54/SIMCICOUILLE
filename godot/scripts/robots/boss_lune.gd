class_name BossLune
extends Boss
## MONSIEUR LUNE, le boss secret, chez lui : la face cachée (FaceCachee). Il se lève derrière le bord du cratère, les yeux fermés,
## puis les ouvre tous d'un coup. Soixante-dix mètres de roche morte et une bouche décousue.
##   regard      son œil s'allume et un rai de lumière brûle le sol à la poursuite du héros
##   vu          son regard entier : tout ce qu'il voit brûle ; il faut se cacher derrière une dent
##   larmes      l'orbite vide pleure noir ; les flaques brûlent
##   mains       ses mains sortent de terre et s'abattent
##   morsure     il recule, ouvre la bouche et mord le cratère : coincé, il est vulnérable
##   maree       il attire tout vers lui ; des vagues parcourent le sol, il faut sauter
##   croissants  des lames en croissant partent et reviennent
##   pose        il descend, pose son menton au bord du cratère et ferme à moitié les yeux : c'est là qu'on le frappe
## Un combat de patience : entre deux poses il a la peau dure, et le frapper ne fait que l'énerver (il se posera plus tard).
## On ne peut pas le tuer : il a la peau dure tant qu'il veille, et il ne meurt pas. Ce qu'il laisse tomber entre deux attaques (_semer)
## remplit la lanterne (Tournee) ; levée, elle l'assoupit (bercer) et il redevient fragile. Au bout, il faut l'endormir.
## À mi-vie il se fend et les yeux du sol s'ouvrent eux aussi.

const R := 37.0                          # rayon du croissant : plus de 70 m d'une corne à l'autre
const PLACE := 38.0                      # rayon du cratère où l'on se bat
const BOUCHE := Vector3(-0.6, -0.02, 0.3)  # le milieu des dents, repère du modèle
const LEVER := 7.0                       # durée de son entrée
const DUREE := {"regard": 5.6, "vu": 5.2, "larmes": 5.0, "mains": 5.4, "morsure": 7.0, "maree": 6.4, "croissants": 5.0, "pose": 9.5}
const PART_POSE := 0.13                  # ce qu'on peut lui enlever, au plus, pendant une pose
const CALME := ["« … Tu vois, il suffisait d'attendre. »", "« … Il est quelle heure ? Non. Ne me le dis pas. »", "« … Assieds-toi. On ne court pas, ici. »", "« … Mon frère, lui, ne s'assoit jamais. »", "« … C'est haut, chez toi ? On voit loin ? »"]

const BERCE := 7.5                       # secondes d'assoupissement
const PAROLES := ["« … Tom est bien rentré ? »", "« … les réverbères … ils sont tous allumés ? »", "« … la lettre … elle l'a lue ? »", "« … Baptiste dort ? »", "« … et moi, qui me raccompagne ? »"]

var berce := 0.0                         # il s'assoupit
var _paroles := 0
var _bout := false                       # plus rien ne le blesse : il faut l'endormir
var _lueurs: Array = []                  # [nœud, vie] : les souvenirs tombés
var lune: Lune
var face: FaceCachee
var _corps: Array[AnimatableBody3D] = []
var _angle := PI * 0.5                   # où il se tient autour du cratère
var _pos := Vector3.ZERO
var _penche := 0.0                       # bascule en avant
var _tangue := 0.0
var _descente := 0.0
var _faisceau: MeshInstance3D
var _balai := Vector3.ZERO
var _tir_t := 0.0
var _suite := 0
var _vagues: Array = []                  # [nœud, rayon, touché]
var _lames: Array = []                   # [nœud, temps, départ, but, côté, touché]
var _mord := Vector3.ZERO
var _lampe: OmniLight3D
var _flash_t := 0.0
var _coince := false
var _projo: SpotLight3D                  # son regard entier : l'ombre des dents protège
var _flaques: Array = []                 # [nœud, vie, place, rayon]
var _brule_t := 0.0
var _poses := 0
var _pose_pv := 0.0                      # sa vie au début de la pose
var _chut_t := 0.0
var _yeux_t := 5.0
var _peau := 0.24
var _axe := Vector3.ZERO                 # pendant la morsure, il ne tourne plus la tête


func _monter() -> void:
	collision_layer = 0
	collision_mask = 0
	_forme = CollisionShape3D.new()
	var s0 := SphereShape3D.new()
	s0.radius = 0.5
	_forme.shape = s0
	add_child(_forme)
	lune = horde.envers.lune
	face = horde.envers.face
	for k in 9:
		var t := lerpf(-1.75, 1.75, k / 8.0)
		var b := AnimatableBody3D.new()
		b.sync_to_physics = false
		b.collision_layer = COUCHE | COUCHE_CAMERA
		b.collision_mask = 0
		b.top_level = true
		b.set_meta("t", t)
		var cs := CollisionShape3D.new()
		var s := SphereShape3D.new()
		s.radius = R * (0.3 * pow(cos(PI * 0.5 * t / 2.27), 0.72)) * 0.95
		cs.shape = s
		b.add_child(cs)
		add_child(b)
		_corps.append(b)
	_faisceau = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.5
	c.bottom_radius = 0.5
	c.height = 1.0
	c.radial_segments = 14
	c.rings = 1
	_faisceau.mesh = c
	_faisceau.material_override = Vfx.mat_lumiere(Color(0.95, 0.97, 1.0), 1.0)
	var c2 := MeshInstance3D.new()
	c2.mesh = c
	c2.scale = Vector3(2.6, 1.0, 2.6)
	c2.material_override = Vfx.mat_lumiere(fiche.couleur, 0.3)
	_faisceau.add_child(c2)
	for x in [_faisceau, c2]:
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_faisceau.top_level = true
	_faisceau.visible = false
	add_child(_faisceau)
	_lampe = OmniLight3D.new()
	_lampe.light_color = Color(0.7, 0.8, 1.0)
	_lampe.omni_range = 120.0
	_lampe.omni_attenuation = 0.7
	_lampe.light_energy = 0.0
	_lampe.top_level = true
	_lampe.light_volumetric_fog_energy = 0.2
	add_child(_lampe)
	_projo = SpotLight3D.new()
	_projo.spot_range = 150.0
	_projo.spot_angle = 42.0
	_projo.spot_attenuation = 0.3
	_projo.spot_angle_attenuation = 0.4
	_projo.light_color = Color(0.92, 0.95, 1.0)
	_projo.shadow_enabled = true
	_projo.shadow_blur = 0.5
	_projo.light_energy = 0.0
	_projo.visible = false
	_projo.top_level = true
	add_child(_projo)
	_ranger()


func _exit_tree() -> void:
	if lune and lune.pilote == self:
		_rendre()


## Couché sous l'horizon
func _ranger() -> void:
	_pos = _poste() + Vector3.DOWN * 80.0
	for b in _corps:
		b.global_position = maison + Vector3(0, -400, 0)


func _rendre() -> void:
	lune.reglage("rage", 0.0)
	lune.reglage("charge", 0.0)
	lune.reglage("dilate", 0.0)
	lune.pilote = null
	lune.force = false


func milieu() -> Vector3:
	return lune.to_global(Vector3(-0.68, 0.12, 0.1)) if lune and lune.pilote == self else maison + Vector3.UP * 3.0


func point_proche(p: Vector3) -> Vector3:
	var best := INF
	var q := milieu()
	for b in _corps:
		var r: float = ((b.get_child(0) as CollisionShape3D).shape as SphereShape3D).radius
		var d := b.global_position.distance_to(p) - r
		if d < best:
			best = d
			q = b.global_position + (p - b.global_position).limit_length(r)
	return q


func _fragilite() -> float:
	if _descente < 1.0:
		return 0.0                           # on ne le touche pas tant qu'il descend
	if berce > 0.0:
		return 2.6 if _coince else 1.7
	return 1.6 if _coince else 0.12


## Il ne se presse pas
func _allure() -> float:
	return 0.9 if fureur else 0.75


## Rien ne le tue
func subir(degats: float, impulsion: Vector3, point := Vector3.INF) -> void:
	if etat == "combat" and not mort:
		var f := _fragilite() * force * faiblesse() * ecart_niveau() * mult_element(espece, Sorts.element_courant)
		var seuil := _pose_pv - pv_max * PART_POSE
		if (_coince or berce > 0.0) and not _bout and seuil > 1.0 and degats * f >= pv - seuil:
			degats = maxf(pv - seuil, 0.0) / maxf(f, 0.01)      # il en a assez : il se relève
			berce = minf(berce, 0.6)
			if action == "pose":
				_at = maxf(_at, _ad - 0.7)
		if f > 0.0 and degats * f >= pv - 1.0:
			degats = maxf(pv - 1.0, 0.0) / f
			if not _bout:
				_bout = true
				magie.arene.message("RIEN NE LE TUE. IL FAUT L'ENDORMIR.", Color(1.0, 0.9, 0.6))
				Bruits.jouer(self, "murmure", joueur.global_position, 0.4, 8.0)
				horde.envers.monde.tournee.souvenirs = 2
				horde.envers.monde.tournee.ramasser()
	super(degats, impulsion, point)
	if etat == "combat" and not mort and not _bout and not _coince and berce <= 0.0 and action == "":
		_attente = minf(_attente + 0.2, 3.5)
		if _chut_t <= 0.0:
			_chut_t = 14.0
			magie.arene.message("« Pas encore. » Attends qu'il se pose.", Color(0.8, 0.87, 1.0))


## La lanterne levée : il se tait, il penche la tête, il demande des nouvelles. Faux : trop tôt.
func bercer() -> bool:
	if etat != "combat" or _descente < 1.0 or mort:
		return false
	action = ""
	_nettoyer()
	_pose_pv = pv
	for l in _lueurs:
		(l[0] as Node3D).queue_free()
	_lueurs.clear()
	Bruits.jouer(self, "sonnette", joueur.global_position, 0.35, 6.0)
	if _bout:
		pv = 0.0
		mort = true
		etat = "agonie"
		_fin_t = 0.0
		_marques.clear()
		vaincu.emit(self)
		return true
	berce = BERCE
	_attente = 1.4
	magie.arene.message(PAROLES[_paroles % PAROLES.size()], Color(0.8, 0.87, 1.0))
	_paroles += 1
	return true


## Ce qu'il laisse tomber : la peur de quelqu'un, qu'il gardait depuis des années
func _semer(k: int) -> void:
	if _lueurs.size() > 5:
		return
	for i in k:
		var h := joueur.global_position
		var p := _dans(h + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(6.0, 13.0)) + Vector3.UP * 1.1
		var n := Node3D.new()
		for d in [[0.2, Color(1.7, 1.5, 1.0), 1.0], [0.42, Color(1.0, 0.85, 0.5), 0.3]]:
			var m := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = d[0]
			s.height = float(d[0]) * 2.0
			s.radial_segments = 14
			s.rings = 7
			m.mesh = s
			m.material_override = Vfx.mat_lumiere(d[1], d[2])
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(m)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.85, 0.55)
		l.omni_range = 7.0
		l.light_energy = 3.0
		n.add_child(l)
		get_parent().add_child(n)
		n.global_position = milieu()
		n.create_tween().tween_property(n, "global_position", p, 1.3 + i * 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_lueurs.append([n, 16.0])


func _glaner(dt: float) -> void:
	for l in _lueurs.duplicate():
		l[1] -= dt
		var n: Node3D = l[0]
		var d := n.global_position.distance_to(joueur.global_position + Vector3.UP)
		n.get_child(1).scale = Vector3.ONE * (1.0 + 0.2 * sin(_t * 6.0))
		if d < 2.4:
			horde.envers.monde.tournee.ramasser()
			Vfx.gerbe(get_parent(), n.global_position, "magie", 18, 0.7, Color(1.0, 0.85, 0.5))
		if d < 2.4 or l[1] <= 0.0:
			n.queue_free()
			_lueurs.erase(l)


## Il s'assoupit : il descend, la tête penche, l'œil tombe
func _somnoler(dt: float) -> void:
	berce -= dt
	_coince = false
	face.rage = move_toward(face.rage, 0.0, dt * 0.8)
	face.noir = move_toward(face.noir, 0.0, dt * 3.0)
	face.eveil = move_toward(face.eveil, 0.0, dt)
	lune.reglage("rage", face.rage)
	lune.reglage("dilate", 0.0)
	lune.reglage("charge", 0.0)
	var u := clampf(berce / BERCE, 0.0, 1.0)
	lune.ferme = lerpf(lune.ferme, 0.62 + 0.2 * sin(_t * 1.7), 1.0 - exp(-dt * 3.0))
	lune.eveil = move_toward(lune.eveil, 0.15, dt)
	lune.gueule = lerpf(lune.gueule, 0.12, 1.0 - exp(-dt * 3.0))
	_peau = lerpf(_peau, 0.3, 1.0 - exp(-dt * 2.0))
	var k := 1.0 - exp(-dt * 1.3)
	_pos = _pos.lerp(_poste() + Vector3.DOWN * 9.0 + (maison - _poste()).slide(Vector3.UP).normalized() * 9.0, k)
	_penche = lerpf(_penche, 0.38, k)
	_tangue = lerpf(_tangue, 0.22 + 0.05 * sin(_t * 0.9), k)
	_poser()
	if berce <= 0.0 and u <= 0.0:
		_cri_boss(1.1)
		Vfx.onde(get_parent(), maison + Vector3.UP * 0.8, Color(1.0, 0.3, 0.3) if fureur else Color(0.6, 0.7, 1.0), PLACE, 0.8)


func _clignoter() -> void:
	_flash_t = 0.1


func attirer(_v: Vector3) -> void:
	pass


func _cri_boss(h: float) -> void:
	if is_inside_tree():
		Bruits.jouer(self, "rugit", milieu(), 0.36 * h, 8.0)
		Bruits.jouer(self, "hurle", milieu(), 0.4 * h, 6.0)
		Bruits.jouer(self, "crisse", milieu(), 0.5 * h, 4.0)
		_trembler(1.0, joueur.global_position if joueur else maison)


func _sommeil(_dt: float) -> void:
	pass


func _reveil() -> void:
	etat = "combat"
	alerte = true
	_attente = 1.6
	lune.pilote = self
	_descente = 0.0
	lune.sommeil = 0.0
	lune.ferme = 1.0
	lune.eveil = 0.0
	lune.gueule = 0.0
	_suite = 0
	_poses = 0
	berce = 0.0
	_bout = false
	_marques.clear()
	_ranger()


func _dormir() -> void:
	super()
	_nettoyer()
	if lune.pilote == self:
		_rendre()
	_ranger()


func _nettoyer() -> void:
	_faisceau.visible = false
	_coince = false
	_lampe.light_energy = 0.0
	_projo.visible = false
	_axe = Vector3.ZERO
	for f in _flaques:
		(f[0] as Node3D).queue_free()
	_flaques.clear()
	for l in _lueurs:
		(l[0] as Node3D).queue_free()
	_lueurs.clear()
	for v in _vagues:
		(v[0] as Node3D).queue_free()
	for l in _lames:
		(l[0] as Node3D).queue_free()
	_vagues.clear()
	_lames.clear()


func _lacher_orbes() -> void:
	super()
	if _faisceau:
		_faisceau.visible = false
		_coince = false
		_projo.visible = false
		_axe = Vector3.ZERO


# ---------------------------------------------------------------- vie

func _vivre(dt: float, _e: Vector3, _plat: float) -> void:
	var h := joueur.global_position + Vector3.UP
	_flash_t = maxf(_flash_t - dt, 0.0)
	_chut_t -= dt
	lune.regard = h
	lune.reglage("eclat", 0.24)
	lune.peau(_peau)
	lune.reglage("voile", 0.0)
	lune.reglage("coup", _flash_t * 6.0)
	lune.reglage("rage", 1.0 if fureur else 0.0)
	if _descente < 1.0:
		_se_lever(dt)
		return
	_glaner(dt)
	_vaguer(dt)
	_lancer(dt)
	_bruler(dt)
	if berce > 0.0:
		_somnoler(dt)
		return
	if fureur:
		_yeux_du_sol(dt)
	face.rage = move_toward(face.rage, 1.0 if fureur else 0.0, dt * 0.5)
	face.eveil = move_toward(face.eveil, 1.0 if fureur else 0.12, dt * 0.35)
	var but := _poste()
	var vif := 1.4
	var penche := 0.05
	var roule := sin(_t * 0.5) * 0.05
	var gueule := 0.1
	lune.ferme = move_toward(lune.ferme, 0.0, dt * 4.0)
	lune.eveil = move_toward(lune.eveil, 1.0, dt)
	if action != "regard":
		_faisceau.visible = false
		if action != "vu":
			lune.reglage("charge", 0.0)
			lune.reglage("dilate", -0.6 if fureur else 0.0)
			_projo.visible = false
	if action == "":
		_attente -= dt
		_angle += dt * 0.13 * (1.0 if fmod(_t, 40.0) < 20.0 else -1.0)
		if _attente <= 0.0:
			_choisir_coup()
	else:
		_at += dt / _l * _allure()
		match action:
			"regard":
				_regard(dt, h)
				penche = 0.16
			"vu":
				_vu(h)
				penche = 0.2
				roule = 0.0
			"larmes":
				_larmes()
				roule += 0.3
				lune.ferme = 0.55
			"mains":
				_mains(h)
				penche = 0.12
				gueule = 0.3
			"pose":
				var u := smoothstep(0.0, 1.6, _at) * (1.0 - smoothstep(_ad - 0.9, _ad, _at))
				but += Vector3.DOWN * 21.0 * u + (maison - but).slide(Vector3.UP).normalized() * 20.0 * u
				penche = 0.05 + 0.33 * u
				roule = 0.2 * u + sin(_t * 0.8) * 0.03
				gueule = 0.12 + 0.5 * maxf(sin((_at - 1.8) * 1.6), 0.0) * float(_at < 3.8)      # il bâille
				lune.ferme = (0.8 + 0.08 * sin(_t * 1.3)) * u       # ses paupières tombent
				_coince = u > 0.6
				if _passe(0.2):
					Bruits.jouer(self, "sirene", _pos, 0.3, 2.0)
				if _passe(1.3):
					magie.arene.message(CALME[(_poses - 1) % CALME.size()], Color(0.8, 0.87, 1.0))
					Vfx.gerbe(get_parent(), maison + (_pos - maison).slide(Vector3.UP).limit_length(PLACE - 4.0) + Vector3.UP, "poussiere", 50, 4.0)
					_trembler(0.5, maison)
			"morsure":
				var m := _morsure(dt, h)
				but = m[0]
				vif = m[1]
				penche = m[2]
				gueule = m[3]
			"maree":
				_maree(dt)
				gueule = 0.7
				but += Vector3.UP * 5.0
			"croissants":
				_croissants()
				roule += sin(_at * 9.0) * 0.12
				gueule = 0.25
		if action != "" and _at >= _ad:
			var action0 := action
			action = ""
			var pose := action0 in ["pose", "morsure"]
			_coince = false
			if pose or _bout:
				_semer(2 if fureur or _bout else 1)
			_attente = randf_range(1.8, 3.0) * (0.75 if fureur else 1.0)
	face.noir = move_toward(face.noir, 0.0, dt * 5.0)
	_peau = lerpf(0.24, 0.012, face.noir)
	var k := 1.0 - exp(-dt * vif)
	_pos = _pos.lerp(but + Vector3(0, sin(_t * 0.8) * 1.2, 0), k)
	_penche = lerpf(_penche, penche, k)
	_tangue = lerpf(_tangue, roule, k)
	lune.gueule = lerpf(lune.gueule, gueule, 1.0 - exp(-dt * 7.0))
	_poser()


## Sa place : derrière le bord du cratère, le menton caché par les dents
func _poste() -> Vector3:
	return maison + Vector3(cos(_angle), 0, -sin(_angle)) * (PLACE + 21.0) + Vector3.UP * 37.0


func _poser() -> void:
	var c := maison + Vector3.UP * 4.0
	var v := (joueur.global_position + Vector3.UP * 4.0).lerp(c, 0.35) - _pos
	v.y *= 0.55
	if v.length() < 4.0:
		v = c - _pos + Vector3(0.1, 0, 0)
	if _axe != Vector3.ZERO:
		v = _axe
	var b := Basis.looking_at(-v.normalized(), Vector3.UP) * Basis(Vector3.RIGHT, _penche) * Basis(Vector3.BACK, _tangue)
	# le creux du croissant fait pencher la balance : le visage reste au milieu
	lune.global_transform = Transform3D(b.scaled(Vector3.ONE * R), _pos + b * Vector3(0.35 * R, 0, 0))
	_suivre_corps()


func _suivre_corps() -> void:
	for x in _corps:
		x.global_position = lune.to_global(Lune.arc(float(x.get_meta("t"))))
	_lampe.global_position = lune.to_global(Vector3(-0.3, 0.1, 1.3))
	_lampe.light_energy = lerpf(_lampe.light_energy, 3.0 * (1.0 - face.noir) * smoothstep(0.62, 0.7, _descente), 0.08)
	_lampe.light_color = Color(0.7, 0.8, 1.0).lerp(Color(1.0, 0.25, 0.2), face.rage * 0.8)
	global_position = maison


## Son lever : d'abord rien, un murmure. Puis une masse noire monte derrière les dents et mange les étoiles. Puis il ouvre les yeux.
func _se_lever(dt: float) -> void:
	_descente = minf(_descente + dt / LEVER, 1.0)
	var t := _descente * LEVER
	var u := smoothstep(1.0, 4.4, t)
	_pos = _poste() + Vector3.DOWN * 80.0 * (1.0 - u)
	_penche = 0.1
	_poser()
	_peau = lerpf(0.0, 0.24, smoothstep(4.6, 5.0, t))
	lune.reglage("eclat", _peau)
	var ouvre := smoothstep(4.62, 4.72, t)
	lune.ferme = 1.0 - ouvre
	lune.eveil = smoothstep(4.9, 5.7, t)
	face.eveil = 0.12 * ouvre
	lune.gueule = 0.95 * smoothstep(5.2, 5.5, t) * (1.0 - smoothstep(6.4, 7.0, t))
	for k in 5:
		if t > 0.5 + k * 0.8 and not _marques.has("m%d" % k):
			_marques["m%d" % k] = true
			var d := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * 5.0
			Bruits.jouer(self, "murmure", joueur.global_position + d, randf_range(0.4, 0.7), 6.0)
	if t > 1.0 and not _marques.has("gronde"):
		_marques["gronde"] = true
		Bruits.jouer(self, "sirene", _pos, 0.4, 4.0)
	if t > 1.0 and t < 4.4 and fmod(t, 0.4) < dt:
		_trembler(0.3, joueur.global_position)
	if ouvre > 0.0 and not _marques.has("oeil"):
		_marques["oeil"] = true
		Bruits.jouer(self, "craque", _pos, 0.3, 10.0)
	if t > 5.25 and not _marques.has("cri"):
		_marques["cri"] = true
		reveille.emit(self)
		_cri_boss(1.0)
		_trembler(1.5, joueur.global_position)
		Vfx.onde(get_parent(), maison + Vector3.UP * 0.8, Color(0.6, 0.7, 1.0), PLACE, 0.9)


## Deux ou trois gestes lents, puis il vient se poser : c'est ce moment-là qu'il faut attendre
func _choisir_coup() -> void:
	_suite += 1
	if _suite >= (4 if fureur else 3):
		_suite = 0
		_poses += 1
		_pose_pv = pv
		var a := "morsure" if _poses % 3 == 0 else "pose"
		_commencer(a, DUREE[a])
		return
	var l := DUREE.keys()
	l.erase("morsure")
	l.erase("pose")
	var g := _choisir(l)
	_commencer(g, DUREE[g])


func _dans(p: Vector3) -> Vector3:
	var d := (p - maison).slide(Vector3.UP).limit_length(PLACE - 2.0)
	return Danger.au_sol(maison + d)


# ---------------------------------------------------------------- attaques

func _regard(dt: float, h: Vector3) -> void:
	var o := lune.pieces["oeil"] as Node3D
	var bouche := o.to_global(Vector3(0, 0, 0.16))
	lune.reglage("charge", smoothstep(0.1, 1.2, _at) * (1.0 if _at < 4.9 else maxf(5.4 - _at, 0.0) * 2.0))
	lune.reglage("dilate", lerpf(0.6, -1.0, smoothstep(0.2, 1.2, _at)))
	if _passe(0.1):
		Bruits.jouer(self, "charge", bouche, 0.4, 12.0)
	if _at < 1.35:
		_balai = _dans(h + (_pos - h).slide(Vector3.UP).normalized() * 9.0)
		if _at > 0.3 and fmod(_at, 0.1) < dt:
			Vfx.gerbe(get_parent(), bouche, "magie", 5, 3.0, fiche.couleur)
		return
	if _passe(1.35) or _passe(3.0):
		Bruits.jouer(self, "laser", bouche, 0.28, 10.0)
	_balai = Danger.au_sol(_balai.move_toward(h, dt * (8.5 if fureur else 7.0)))
	lune.regard = _balai
	var d := _balai - bouche
	_faisceau.visible = _at < 4.9
	var gros := (1.7 + sin(_t * 45.0) * 0.2) * clampf((_at - 1.35) * 5.0, 0.05, 1.0)
	_faisceau.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(gros, d.length(), gros)), bouche + d * 0.5)
	_tir_t -= dt
	if _tir_t <= 0.0 and _faisceau.visible:
		_tir_t = 0.2
		Vfx.gerbe(get_parent(), _balai + Vector3.UP * 0.2, "etincelles", 24, 2.2)
		Vfx.flash(get_parent(), _balai + Vector3.UP * 1.5, fiche.couleur, 5.0, 16.0, 0.25)
		var c := joueur.global_position + Vector3.UP * 0.9
		if Geometry3D.get_closest_point_to_segment(c, bouche, _balai).distance_to(c) < 2.3:
			joueur.subir(_degats * 0.35, (c - _balai).slide(Vector3.UP).normalized() * 3.0 + Vector3.UP * 2.0)
		if fureur or randf() < 0.6:
			_zone(_balai, 1.7, 0.45, 0.4, func(q: Vector3): Vfx.gerbe(get_parent(), q, "feu", 10, 1.6))


func _larmes() -> void:
	var n := 10 if fureur else 7
	for k in n:
		if _passe(0.4 + k * 0.42):
			var h := joueur.global_position
			var p := _dans(h + joueur.velocity.slide(Vector3.UP) * 0.8 if k % 3 == 0 else h + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 15.0)
			var o := (lune.pieces["orbite"] as Node3D).global_position
			var gros := randf_range(1.2, 2.1)
			var m := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = 0.5
			s.height = 1.7
			s.radial_segments = 16
			s.rings = 8
			m.mesh = s
			m.material_override = _encre()
			m.scale = Vector3.ONE * gros
			Danger.tir(get_parent(), o, Danger.cloche(o, p, 2.1, 22.0), 0.0, joueur, Color(0.22, 0.0, 0.012), {"gravite": 22.0, "vie": 2.15, "rayon": -9.0, "modele": m, "tourne": 0.0, "taille": gros * 0.5})
			_zone(p, 1.7 * gros, 2.1, 0.8, func(q: Vector3): _flaque(q, 2.5 * gros))
			Bruits.jouer(self, "bloup", o, 0.4, 8.0)


static var _mat_encre: StandardMaterial3D


static func _encre() -> StandardMaterial3D:
	if _mat_encre == null:
		_mat_encre = StandardMaterial3D.new()
		_mat_encre.albedo_color = Color(0.004, 0.001, 0.002)
		_mat_encre.roughness = 0.04
		_mat_encre.metallic_specular = 0.9
		_mat_encre.rim_enabled = true
		_mat_encre.emission_enabled = true
		_mat_encre.emission = Color(0.1, 0.0, 0.008)
	return _mat_encre


## Ce qui tombe reste : une mare noire qui brûle quand on marche dedans
func _flaque(p: Vector3, r: float) -> void:
	Bruits.jouer(self, "eau", p, 0.5, 4.0)
	Vfx.gerbe(get_parent(), p + Vector3.UP * 0.4, "poussiere", 16, 1.1)
	_trembler(0.3, p)
	var m := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := []
	for k in 28:
		var a := k * TAU / 28.0
		pts.append(Vector3(cos(a), 0, sin(a)) * r * (0.82 + 0.2 * sin(a * 3.0 + p.x) + 0.13 * sin(a * 7.0 + p.z)))
	for k in 28:
		for v in [Vector3.ZERO, pts[k], pts[(k + 1) % 28]]:
			var q := Danger.au_sol(p + v)
			st.set_normal(Vector3.UP)
			st.add_vertex(q - p + Vector3.UP * 0.05)
	m.mesh = st.commit()
	m.material_override = _encre()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(m)
	m.global_position = p
	m.scale = Vector3(0.2, 1, 0.2)
	m.create_tween().tween_property(m, "scale", Vector3.ONE, 0.25).set_ease(Tween.EASE_OUT)
	_flaques.append([m, 11.0, p, r])


func _bruler(dt: float) -> void:
	_brule_t -= dt
	var h := joueur.global_position
	for f in _flaques.duplicate():
		f[1] -= dt
		var m: Node3D = f[0]
		if f[1] < 1.0:
			m.scale = Vector3(maxf(f[1], 0.01), 1, maxf(f[1], 0.01))
		if f[1] <= 0.0:
			m.queue_free()
			_flaques.erase(f)
		elif _brule_t <= 0.0 and h.y - (f[2] as Vector3).y < 0.7 and Vector2(h.x - f[2].x, h.z - f[2].z).length() < float(f[3]) * 0.85:
			_brule_t = 0.6
			joueur.subir(_degats * 0.18, Vector3.UP * 1.5)
			Vfx.gerbe(get_parent(), h + Vector3.UP * 0.3, "feu", 10, 0.8)


## Son regard entier : une seconde et demie pour passer derrière une dent. L'ombre au sol montre où se mettre.
func _vu(h: Vector3) -> void:
	var o := (lune.pieces["oeil"] as Node3D).to_global(Vector3(0, 0, 0.16))
	if _passe(0.0):
		magie.arene.message("NE LE LAISSE PAS TE VOIR", Color(1.0, 0.3, 0.28))
		Bruits.jouer(self, "charge", joueur.global_position, 0.35, 8.0)
		Bruits.jouer(self, "murmure", joueur.global_position, 0.4, 8.0)
	var c := smoothstep(0.2, 2.9, _at)
	lune.reglage("dilate", lerpf(0.0, 1.0, c))
	lune.reglage("charge", c * (1.0 if _at < 3.5 else maxf(4.0 - _at, 0.0) * 2.0))
	_projo.visible = _at < 3.9
	_projo.global_position = o
	_projo.look_at(maison.lerp(h, 0.5), Vector3.UP)
	_projo.light_energy = (2.0 + 5.0 * c) if _at < 3.0 else 60.0 * maxf(3.9 - _at, 0.0)
	if _passe(3.0):
		magie.arene.flash_ecran(0.5)
		_trembler(1.1, h)
		Bruits.jouer(self, "laser", h, 0.22, 10.0)
		Bruits.jouer(self, "hurle", h, 0.45, 8.0)
		if a_vue(h):
			joueur.subir(_degats * 1.9, (h - o).slide(Vector3.UP).normalized() * 9.0 + Vector3.UP * 5.0)
			Vfx.gerbe(get_parent(), h, "feu", 40, 1.4)
		for k in 12:
			var p := _dans(maison + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * PLACE)
			if a_vue(p + Vector3.UP):
				Vfx.gerbe(get_parent(), p + Vector3.UP * 0.3, "feu", 12, 1.6)


func a_vue(p: Vector3) -> bool:
	var o := (lune.pieces["oeil"] as Node3D).to_global(Vector3(0, 0, 0.16))
	var q := PhysicsRayQueryParameters3D.create(o, p, 1)
	q.exclude = [joueur.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Ses mains sortent du sol
func _mains(h: Vector3) -> void:
	for k in (4 if fureur else 2):
		if _passe(0.2 + k * (0.85 if fureur else 1.5)):
			var but := _dans(h + joueur.velocity.slide(Vector3.UP) * 0.7)
			var d := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
			# elle ne sort pas du bord du cratère
			if (but - d * MainLune.PORTEE - maison).slide(Vector3.UP).length() > PLACE:
				d = -d
			var m := MainLune.new()
			get_parent().add_child(m)
			var t := m.lancer(but, d, 0.9 if fureur else 0.72, func() -> void: _claque(but))
			Danger.zone(get_parent(), but, 5.6, t, _degats, joueur, Callable(), 3.0)


func _claque(p: Vector3) -> void:
	Bruits.jouer(self, "boum", p, 0.75, 6.0)
	_trembler(0.9, p)
	Vfx.onde(get_parent(), p + Vector3.UP * 0.4, Color(0.6, 0.65, 0.8), 11.0, 0.45)
	for k in 4:
		Vfx.gerbe(get_parent(), p + Vector3(randf_range(-4, 4), 0.4, randf_range(-4, 4)), "poussiere", 26, 2.6)


## Enragé, le sol aussi le regarde : les yeux les plus proches crachent
func _yeux_du_sol(dt: float) -> void:
	_yeux_t -= dt
	if _yeux_t > 0.0 or action in ["vu", "pose", "morsure"]:
		return
	_yeux_t = 7.0
	var l := face.yeux_proches(joueur.global_position, 7)
	l.shuffle()
	for p in l.slice(0, 4):
		_zone(p, 1.25, 1.7, 0.55, func(q: Vector3) -> void:
			Vfx.gerbe(get_parent(), q + Vector3.UP * 0.5, "feu", 34, 2.4)
			Vfx.flash(get_parent(), q + Vector3.UP * 1.5, Color(1.0, 0.15, 0.1), 5.0, 12.0, 0.4)
			Bruits.jouer(self, "souffle_feu", q, 1.4, 2.0), 5.0)


func _impact(p: Vector3) -> void:
	Vfx.gerbe(get_parent(), p + Vector3.UP * 0.4, "poussiere", 26, 2.4)
	Vfx.gerbe(get_parent(), p + Vector3.UP * 0.4, "etincelles", 14, 1.6)
	Bruits.jouer(self, "impact", p, 0.7, 4.0)
	_trembler(0.4, p)


## [but, vivacité, bascule, bouche]
func _morsure(_dt: float, h: Vector3) -> Array:
	var ici := maison + Vector3(cos(_angle), 0, -sin(_angle)) * (PLACE + 36.0) + Vector3.UP * 44.0
	if _at < 1.5:
		if _passe(0.0):
			_cri_boss(1.2)
			_angle = atan2(-(h.z - maison.z), h.x - maison.x) + PI if (h - maison).slide(Vector3.UP).length() > 4.0 else _angle
		_mord = _dans(h)
		return [ici, 2.2, -0.2, smoothstep(0.2, 1.2, _at)]
	if _passe(1.5):
		_zone(_mord, 7.6, 1.25 / _allure(), 1.7, _croque, 7.0)
		Bruits.jouer(self, "charge", _pos, 0.5, 10.0)
	if _passe(1.95):
		_axe = (_mord - _pos).slide(Vector3.UP).normalized() + Vector3.DOWN * 0.35
	# les dents se referment au sol, sur la proie : on part de la bouche pour placer le reste
	var but := _mord + Vector3.UP * 2.5 - lune.global_basis.orthonormalized() * (BOUCHE + Vector3(0.35, 0, 0)) * R
	if _at < 2.1:
		but = ici
		return [ici, 2.0, -0.3, 1.0]
	if _at < 2.75:
		return [but, 13.0, 0.3, 1.15]
	if _at < 5.9:
		# les dents plantées dans le béton : il tire, il s'énerve
		_coince = true
		lune.reglage("dilate", sin(_t * 9.0))
		return [but + Vector3(sin(_t * 13.0), 0, cos(_t * 11.0)) * 0.5, 9.0, 0.3 + sin(_t * 9.0) * 0.03, 0.12]
	_coince = false
	_axe = Vector3.ZERO
	if _passe(5.9):
		_trembler(0.8, _mord)
		Vfx.gerbe(get_parent(), _mord + Vector3.UP, "poussiere", 40, 4.0)
	return [_poste(), 2.4, 0.0, 0.3]


func _croque(p: Vector3) -> void:
	Bruits.jouer(self, "boum", p, 0.55, 8.0)
	_trembler(1.6, p)
	Vfx.onde(get_parent(), p + Vector3.UP * 0.5, fiche.couleur, 18.0, 0.6)
	for k in 5:
		Vfx.gerbe(get_parent(), p + Vector3(randf_range(-7, 7), 0.4, randf_range(-7, 7)), "poussiere", 34, 3.2)


## Tout glisse vers lui ; des vagues de lumière rasent le sol
func _maree(dt: float) -> void:
	if _passe(0.0):
		Bruits.jouer(self, "incante", _pos, 0.4, 10.0)
	if _at > 0.6 and _at < 5.6:
		var v := (_pos - joueur.global_position).slide(Vector3.UP)
		var bord := (joueur.global_position - maison).slide(Vector3.UP).length()
		joueur.velocity += v.normalized() * dt * (7.0 if bord < PLACE - 5.0 else 2.0)
		if fmod(_at, 0.16) < dt:
			Vfx.gerbe(get_parent(), _dans(joueur.global_position + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9))) + Vector3.UP * 0.3, "magie", 5, 1.2, Color(0.5, 0.7, 1.0))
	for k in (4 if fureur else 3):
		if _passe(1.2 + k * 1.3):
			_vague()


func _vague() -> void:
	var m := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.955
	t.outer_radius = 1.0
	t.rings = 72
	t.ring_segments = 8
	m.mesh = t
	m.material_override = Vfx.mat_lumiere(Color(0.6, 0.7, 0.9) if not fureur else Color(1.0, 0.4, 0.45), 0.85)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(m)
	m.global_position = maison + Vector3.UP * 0.35
	_vagues.append([m, 1.0, false])
	Bruits.jouer(self, "souffle_feu", maison, 0.8, 2.0)


func _vaguer(dt: float) -> void:
	for v in _vagues.duplicate():
		v[1] += dt * (12.5 if fureur else 10.0)
		var m: MeshInstance3D = v[0]
		m.scale = Vector3(v[1], 11.0, v[1])
		var e := joueur.global_position - maison
		var d := Vector2(e.x, e.z).length()
		if not v[2] and absf(d - float(v[1])) < 0.9 and e.y < 1.25 and e.y > -2.0:
			v[2] = true
			joueur.subir(_degats * 0.75, Vector3(e.x, 0, e.z).normalized() * 7.0 + Vector3.UP * 7.0)
		if v[1] > PLACE:
			m.queue_free()
			_vagues.erase(v)


func _croissants() -> void:
	var n := 4 if fureur else 3
	for k in n:
		if _passe(0.5 + k * 0.85):
			var m := MeshInstance3D.new()
			m.mesh = (lune.pieces["lame"] as MeshInstance3D).mesh
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			get_parent().add_child(m)
			var o := lune.to_global(Vector3(-0.3, -0.2, 0.3))
			var h := joueur.global_position
			var au_dela := h + (h - o).slide(Vector3.UP).normalized() * 9.0
			m.global_position = o
			_lames.append([m, 0.0, o, Vector3(au_dela.x, maison.y + 1.15, au_dela.z), 1.0 if k % 2 else -1.0, false])
			Bruits.jouer(self, "laser", o, 0.8, 4.0)


## Aller en courbe, retour de l'autre côté ; elles passent à hauteur de taille
func _lancer(dt: float) -> void:
	for l in _lames.duplicate():
		l[1] += dt / (3.8 if fureur else 4.6)
		var m: MeshInstance3D = l[0]
		var u: float = l[1]
		if u >= 1.0:
			m.queue_free()
			_lames.erase(l)
			continue
		var a: Vector3 = l[2]
		var b: Vector3 = l[3]
		var k := sin(u * PI)
		var cote := (b - a).slide(Vector3.UP).normalized().cross(Vector3.UP)
		var p := a.lerp(b, k) + cote * sin(u * TAU) * 9.0 * float(l[4])
		if p.y < b.y + 5.0 and k > 0.55:
			p.y = lerpf(p.y, b.y, smoothstep(0.55, 0.85, k))
		m.global_transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.15).rotated(Vector3.UP, _t * 19.0).scaled(Vector3.ONE * 2.3), p)
		var c := joueur.global_position + Vector3.UP * 0.8
		if absf(p.y - c.y) < 1.1 and Vector2(p.x - c.x, p.z - c.z).length() < 2.5:
			if not l[5]:
				l[5] = true
				joueur.subir(_degats * 0.6, (c - p).slide(Vector3.UP).normalized() * 7.0 + Vector3.UP * 5.0)
		if fmod(_t, 0.08) < dt:
			Vfx.gerbe(get_parent(), p, "etincelles", 3, 0.6, fiche.couleur)


# ---------------------------------------------------------------- fin

## On ne le tue pas. La lanterne est levée une dernière fois : les yeux se ferment un par un, il descend, et il redevient quelqu'un.
func _agonie(dt: float) -> void:
	if _fin_t == 0.0:
		_nettoyer()
		joueur.velocity = Vector3.ZERO
		Bruits.jouer(self, "sonnette", joueur.global_position, 0.4, 6.0)
	_fin_t += dt
	var t := _fin_t
	face.noir = move_toward(face.noir, 0.0, dt * 3.0)
	face.rage = move_toward(face.rage, 0.0, dt * 0.6)
	face.eveil = move_toward(face.eveil, 0.0, dt * 0.3)
	lune.reglage("rage", face.rage)
	lune.reglage("charge", 0.0)
	lune.reglage("coup", 0.0)
	lune.reglage("dilate", 0.0)
	lune.regard = joueur.global_position + Vector3.UP
	lune.eveil = 1.0 - smoothstep(0.6, 3.6, t)
	# l'œil lutte encore deux fois, puis cède
	lune.ferme = clampf(smoothstep(1.0, 5.6, t) + 0.25 * sin(t * 2.4) * (1.0 - smoothstep(3.0, 5.6, t)), 0.0, 1.0)
	lune.gueule = lerpf(lune.gueule, 0.0, 1.0 - exp(-dt * 1.5))
	_peau = lerpf(_peau, 0.16, 1.0 - exp(-dt))
	lune.peau(_peau)
	lune.reglage("eclat", _peau)
	_pos = _pos.lerp(_poste() + Vector3.DOWN * 13.0, 1.0 - exp(-dt * 0.5))
	_penche = lerpf(_penche, 0.42, 1.0 - exp(-dt * 0.5))
	_tangue = lerpf(_tangue, 0.24, 1.0 - exp(-dt * 0.4))
	_poser()
	if t < 6.4 or _marques.has("adieu"):
		return
	_marques["adieu"] = true
	_adieu()


func _adieu() -> void:
	var tour: Tournee = horde.envers.monde.tournee
	var env: Envers = horde.envers
	var h := joueur.global_position
	var v := (h - _pos).slide(Vector3.UP).normalized()
	var p := Danger.au_sol(h - v * 1.2)
	await tour.montrer("DERNIER SERVICE", 5, p, atan2(v.x, v.z), ["Tu as fait ma tournée ? Toute ma tournée ?", "Alors… je peux dormir ?", "Bonne nuit."], false)
	if not is_instance_valid(env) or not is_inside_tree():
		return
	lune.sommeil = Rondes.RETOUR_BOSS
	_rendre()
	env.lune_vaincue()
	queue_free()
