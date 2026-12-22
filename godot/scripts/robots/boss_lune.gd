class_name BossLune
extends Boss
## MONSIEUR LUNE descend du ciel quand on monte à son observatoire. Soixante-dix mètres de roche, un monocle, un sourire.
##   regard      son gros œil s'allume et un rai de lumière brûle le sol à la poursuite du héros
##   larmes      il pleure des morceaux de lune
##   morsure     il recule, ouvre la bouche et mord la plate-forme : coincé, il est vulnérable
##   maree       il attire tout vers lui ; des vagues parcourent le sol, il faut sauter
##   croissants  des lames en croissant partent et reviennent
## Il tourne autour de la plate-forme et ne quitte jamais le héros des yeux.

const R := 37.0                          # rayon du croissant : plus de 70 m d'une corne à l'autre
const PLACE := 33.0                      # rayon de la plate-forme
const DUREE := {"regard": 5.6, "larmes": 4.6, "morsure": 7.0, "maree": 6.4, "croissants": 5.0}

var lune: Lune
var _corps: Array[AnimatableBody3D] = []
var _angle := PI                         # où il se tient autour de la plate-forme (PI : côté vide, vers -X)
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
var _du_ciel: Transform3D
var _coince := false


func _monter() -> void:
	collision_layer = 0
	collision_mask = 0
	_forme = CollisionShape3D.new()
	var s0 := SphereShape3D.new()
	s0.radius = 0.5
	_forme.shape = s0
	add_child(_forme)
	lune = horde.envers.lune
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
	_faisceau.material_override = Vfx.mat_lumiere(Color(1.0, 0.94, 0.75), 1.0)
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
	_lampe.light_color = Color(1.0, 0.92, 0.7)
	_lampe.omni_range = 120.0
	_lampe.omni_attenuation = 0.7
	_lampe.light_energy = 0.0
	_lampe.top_level = true
	_lampe.light_volumetric_fog_energy = 0.2
	add_child(_lampe)
	_ranger()


func _exit_tree() -> void:
	if lune and lune.pilote == self:
		_rendre()


## Endormi : les corps attendent sous la plate-forme, la lune est au ciel
func _ranger() -> void:
	_pos = maison + Vector3(-R * 2.4, 14.0, 0)
	for b in _corps:
		b.global_position = maison + Vector3(0, -400, 0)


func _rendre() -> void:
	lune.reglage("rage", 0.0)
	lune.reglage("charge", 0.0)
	lune.rentrer()


func milieu() -> Vector3:
	return lune.to_global(Vector3(-0.62, 0.1, 0.1)) if lune and lune.pilote == self else maison + Vector3.UP * 3.0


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
	return 1.8 if _coince else 1.0


func _clignoter() -> void:
	_flash_t = 0.1


func attirer(_v: Vector3) -> void:
	pass


func _cri_boss(h: float) -> void:
	if is_inside_tree():
		Bruits.jouer(self, "rugit", milieu(), 0.42 * h, 6.0)
		_trembler(1.0, joueur.global_position if joueur else maison)


func _sommeil(_dt: float) -> void:
	pass


func _reveil() -> void:
	super()
	lune.pilote = self
	_du_ciel = lune.global_transform
	_descente = 0.0
	_angle = PI
	lune.sommeil = 0.0
	_attente = 1.2
	_suite = 0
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


# ---------------------------------------------------------------- vie

func _vivre(dt: float, _e: Vector3, _plat: float) -> void:
	var h := joueur.global_position + Vector3.UP
	_flash_t = maxf(_flash_t - dt, 0.0)
	lune.regard = h
	lune.reglage("eclat", 0.9 + _flash_t * 14.0)
	lune.reglage("rage", 1.0 if fureur else 0.0)
	if _descente < 1.0:
		_descendre(dt)
		return
	_vaguer(dt)
	_lancer(dt)
	var but := _poste()
	var vif := 1.4
	var penche := 0.0
	var roule := sin(_t * 0.5) * 0.05
	lune.ouvert = 0.72
	var gueule := 0.06
	if action != "regard":
		_faisceau.visible = false
		lune.reglage("charge", 0.0)
		lune.reglage("dilate", 0.0)
	if action == "":
		_attente -= dt
		_angle += dt * 0.11 * (1.0 if fmod(_t, 40.0) < 20.0 else -1.0)
		if _attente <= 0.0:
			_choisir_coup()
	else:
		_at += dt / _l * (1.2 if fureur else 1.0)
		match action:
			"regard":
				_regard(dt, h)
				lune.ouvert = 1.0
				penche = 0.16
			"larmes":
				_larmes()
				lune.ouvert = 0.3
				roule += 0.22
			"morsure":
				var m := _morsure(dt, h)
				but = m[0]
				vif = m[1]
				penche = m[2]
				gueule = m[3]
			"maree":
				_maree(dt)
				gueule = 0.5
				lune.ouvert = 1.0
				but += Vector3.UP * 5.0
			"croissants":
				_croissants()
				roule += sin(_at * 9.0) * 0.12
				gueule = 0.25
		if action != "" and _at >= _ad:
			action = ""
			_coince = false
			_attente = randf_range(0.7, 1.3) * (0.55 if fureur else 1.0)
	var k := 1.0 - exp(-dt * vif)
	_pos = _pos.lerp(but + Vector3(0, sin(_t * 0.8) * 1.2, 0), k)
	_penche = lerpf(_penche, penche, k)
	_tangue = lerpf(_tangue, roule, k)
	lune.gueule = lerpf(lune.gueule, gueule, 1.0 - exp(-dt * 7.0))
	_poser()


## Sa place : dans le vide, à côté de la plate-forme
func _poste() -> Vector3:
	return maison + Vector3(cos(_angle), 0, -sin(_angle)) * (PLACE + 27.0) + Vector3.UP * 21.0


func _poser() -> void:
	var c := maison + Vector3.UP * 4.0
	var v := (joueur.global_position + Vector3.UP * 4.0).lerp(c, 0.35) - _pos
	v.y *= 0.55
	if v.length() < 4.0:
		v = c - _pos + Vector3(0.1, 0, 0)
	var b := Basis.looking_at(-v.normalized(), Vector3.UP) * Basis(Vector3.RIGHT, _penche) * Basis(Vector3.BACK, _tangue)
	# le creux du croissant fait pencher la balance : le visage reste au milieu
	lune.global_transform = Transform3D(b.scaled(Vector3.ONE * R), _pos + b * Vector3(0.35 * R, 0, 0))
	_suivre_corps()


func _suivre_corps() -> void:
	for x in _corps:
		x.global_position = lune.to_global(Lune.arc(float(x.get_meta("t"))))
	_lampe.global_position = lune.to_global(Vector3(-0.3, 0.1, 1.3))
	_lampe.light_energy = lerpf(_lampe.light_energy, 7.0, 0.05)
	_lampe.light_color = Color(1.0, 0.92, 0.7).lerp(Color(1.0, 0.35, 0.35), 0.7 if fureur else 0.0)
	global_position = maison


## Il quitte le ciel et grandit derrière la plate-forme
func _descendre(dt: float) -> void:
	_descente = minf(_descente + dt / 4.2, 1.0)
	var u := _descente * _descente * (3.0 - 2.0 * _descente)
	lune.au_ciel = 1.0 - u
	_pos = _poste()
	_poser()
	var fin := lune.global_transform
	lune.global_transform = Lune.entre(_du_ciel, fin, u)
	lune.ouvert = lerpf(0.72, 1.0, u)
	lune.gueule = 0.5 * smoothstep(0.7, 0.95, _descente) * (1.0 - smoothstep(0.97, 1.0, _descente))
	_suivre_corps()
	if _descente >= 1.0:
		_trembler(1.4, joueur.global_position)
		_cri_boss(0.9)
		Vfx.onde(get_parent(), maison + Vector3.UP * 0.6, fiche.couleur, PLACE, 0.9)


func _choisir_coup() -> void:
	_suite += 1
	var l := DUREE.keys()
	if _suite % 4 == 0:
		_commencer("morsure", DUREE.morsure)     # toutes les quatre attaques, l'occasion de frapper
		return
	l.erase("morsure")
	var a := _choisir(l)
	_commencer(a, DUREE[a])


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
	_balai = Danger.au_sol(_balai.move_toward(h, dt * (12.0 if fureur else 9.2)))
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
	var n := 15 if fureur else 11
	for k in n:
		if _passe(0.3 + k * 0.27):
			var h := joueur.global_position
			var p := _dans(h + joueur.velocity.slide(Vector3.UP) * 0.8 if k % 3 == 0 else h + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 15.0)
			var o := (lune.pieces["oeil" if k % 2 else "oeil2"] as Node3D).global_position
			var gros := randf_range(1.3, 2.4)
			var m := MeshInstance3D.new()
			m.mesh = Cite._prop("roche_mousse_%d" % (1 + randi() % 13))
			m.material_override = lune._peau
			var tb := m.mesh.get_aabb().size
			m.scale = Vector3.ONE * gros * 2.0 / maxf(maxf(tb.x, tb.y), tb.z)
			Danger.tir(get_parent(), o, Danger.cloche(o, p, 1.5, 22.0), 0.0, joueur, fiche.couleur, {"gravite": 22.0, "vie": 1.55, "rayon": -9.0, "modele": m, "tourne": 4.0, "taille": gros * 0.5})
			_zone(p, 2.9 * gros * 0.62, 1.5, 0.9, _impact)
			Bruits.jouer(self, "dash", o, 0.5, 6.0)


func _impact(p: Vector3) -> void:
	Vfx.gerbe(get_parent(), p + Vector3.UP * 0.4, "poussiere", 26, 2.4)
	Vfx.gerbe(get_parent(), p + Vector3.UP * 0.4, "etincelles", 14, 1.6)
	Bruits.jouer(self, "impact", p, 0.7, 4.0)
	_trembler(0.4, p)


## [but, vivacité, bascule, bouche]
func _morsure(_dt: float, h: Vector3) -> Array:
	var ici := maison + Vector3(cos(_angle), 0, -sin(_angle)) * (PLACE + 44.0) + Vector3.UP * 32.0
	if _at < 1.5:
		if _passe(0.0):
			_cri_boss(1.2)
			_angle = atan2(-(h.z - maison.z), h.x - maison.x) + PI if (h - maison).slide(Vector3.UP).length() > 4.0 else _angle
		_mord = _dans(h)
		return [ici, 2.2, -0.2, smoothstep(0.2, 1.2, _at)]
	if _passe(1.5):
		_zone(_mord, 7.6, 1.25, 1.7, _croque, 7.0)
		Bruits.jouer(self, "charge", _pos, 0.5, 10.0)
	# la bouche est au tiers bas du croissant : le centre s'arrête au-dessus de la proie
	var dir := (_mord - _pos).slide(Vector3.UP).normalized()
	var but := _mord - dir * R * 0.18 + Vector3.UP * R * 0.42
	if _at < 2.1:
		return [ici, 2.0, -0.3, 1.0]
	if _at < 2.75:
		return [but, 13.0, 0.5, 1.0]
	if _at < 5.9:
		# les dents plantées dans le béton : il tire, il s'énerve
		_coince = true
		lune.ouvert = 0.45 + 0.4 * absf(sin(_t * 6.0))
		return [but + Vector3(sin(_t * 13.0), 0, cos(_t * 11.0)) * 0.5, 9.0, 0.5 + sin(_t * 9.0) * 0.03, 0.12]
	_coince = false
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
		joueur.velocity += v.normalized() * dt * (15.0 if bord < PLACE - 5.0 else 4.0)
		if fmod(_at, 0.16) < dt:
			Vfx.gerbe(get_parent(), _dans(joueur.global_position + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9))) + Vector3.UP * 0.3, "magie", 5, 1.2, Color(0.5, 0.7, 1.0))
	for k in (5 if fureur else 4):
		if _passe(1.2 + k * 1.0):
			_vague()


func _vague() -> void:
	var m := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.955
	t.outer_radius = 1.0
	t.rings = 72
	t.ring_segments = 8
	m.mesh = t
	m.material_override = Vfx.mat_lumiere(Color(0.55, 0.75, 1.0) if not fureur else Color(1.0, 0.4, 0.45), 0.85)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(m)
	m.global_position = maison + Vector3.UP * 0.35
	_vagues.append([m, 1.0, false])
	Bruits.jouer(self, "souffle_feu", maison, 0.8, 2.0)


func _vaguer(dt: float) -> void:
	for v in _vagues.duplicate():
		v[1] += dt * (17.0 if fureur else 13.5)
		var m: MeshInstance3D = v[0]
		m.scale = Vector3(v[1], 14.0, v[1])
		var e := joueur.global_position - maison
		var d := Vector2(e.x, e.z).length()
		if not v[2] and absf(d - float(v[1])) < 0.9 and e.y < 1.25 and e.y > -2.0:
			v[2] = true
			joueur.subir(_degats * 0.75, Vector3(e.x, 0, e.z).normalized() * 7.0 + Vector3.UP * 7.0)
		if v[1] > PLACE:
			m.queue_free()
			_vagues.erase(v)


func _croissants() -> void:
	var n := 6 if fureur else 4
	for k in n:
		if _passe(0.5 + k * 0.55):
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
		l[1] += dt / (2.9 if fureur else 3.4)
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

func _agonie(dt: float) -> void:
	_fin_t += dt
	if _fin_t < 0.1:
		_nettoyer()
	lune.reglage("rage", clampf(1.0 - (_fin_t - 2.2) * 0.8, 0.0, 1.0))
	lune.reglage("charge", 0.0)
	lune.ouvert = lerpf(1.0, 0.0, smoothstep(0.6, 2.4, _fin_t))
	lune.gueule = 0.9 * (1.0 - smoothstep(1.0, 2.6, _fin_t))
	if _fin_t < 2.8:
		_pos += Vector3(sin(_fin_t * 40.0), -1.5, cos(_fin_t * 33.0)) * dt * 5.0
		_tangue = lerpf(_tangue, 0.5, dt)
		_poser()
		if fmod(_fin_t, 0.24) < dt:
			var p := lune.to_global(Lune.arc(randf_range(-1.8, 1.8)))
			Vfx.gerbe(get_parent(), p, "etincelles", 30, 3.5)
			Vfx.flash(get_parent(), p, fiche.couleur, 8.0, 30.0, 0.3)
			Bruits.jouer(self, "boum", p, 1.2, 2.0)
		return
	# il remonte se coucher, les yeux fermés, jusqu'à la nuit prochaine
	lune.sommeil = Rondes.RETOUR_BOSS
	_rendre()
	queue_free()
