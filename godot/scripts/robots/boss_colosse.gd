class_name BossColosse
extends Boss
## KAITAÏ-09 : un engin de démolition de 17 m qui s'est levé. Il garde le chantier des ateliers. Poing-masse, foreuse qui fend le
## sol, fournaise ouverte, missiles, piétinement ; après quelques attaques il surchauffe et s'arrête : c'est le moment de frapper.
## Tout est calculé à sa vraie taille : bassin à 8,2 m, il doit s'accroupir pour que son poing touche terre.

const COUR := Vector2(19.0, 27.0)        # il ne sort pas de son chantier (demi-côtés)
const L_BRAS := 3.9
const L_POING := 5.6
const L_FOREUSE := 6.6

var corps: Automate
var _cap := 0.0
var _vire := 0.0
var _plie := 3.2                         # de combien le bassin descend
var _torse := Vector3(0.5, 0, 0)         # tangage, lacet, roulis
var _mg := Vector3(-4.6, -5.0, 1.5)      # mains, dans le repère du torse
var _md := Vector3(4.6, -5.0, 1.5)
var _v := Vector3.ZERO
var _tourne := 0.0
var _suite := 0
var _tete := Vector2.ZERO
var _balai := Vector3.ZERO
var _tir_t := 0.0
var _feux: Array[Light3D] = []
var _pied_leve := false


func _monter() -> void:
	collision_mask = 0
	_forme = CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = fiche.taille[0]
	c.height = fiche.taille[1]
	_forme.shape = c
	_forme.position.y = c.height * 0.5
	add_child(_forme)
	corps = Automate.new()
	add_child(corps)
	corps.charger("colosse")
	corps.portee_rayon = 7.0
	for x in [-1.0, 1.0]:
		var n := "g" if x < 0 else "d"
		corps.patte("cuisse_" + n, "tibia_" + n, Vector3(x * 1.95, -0.3, 0), Vector3(x * 2.3, 0.9, 0.0), 3.6, 3.4, Vector3(x * 0.25, 0, 1), 0 if x < 0 else 1, "pied_" + n)
	corps.pied_pose.connect(func(p: Vector3, _c: float) -> void: _choc_pas(p))
	# la lueur de la fournaise et deux projecteurs qui balaient le chantier
	var o := OmniLight3D.new()
	o.light_color = Color(1.0, 0.38, 0.1)
	o.light_energy = 5.0
	o.omni_range = 18.0
	o.position = Vector3(0, 1.6, 5.2)
	(corps.pieces["torse"] as Node3D).add_child(o)
	_feux.append(o)
	for x in [-1.7, 1.7]:
		var s := SpotLight3D.new()
		s.light_color = Color(0.9, 0.95, 1.0)
		s.light_energy = 60.0
		s.spot_range = 60.0
		s.spot_angle = 17.0
		s.light_volumetric_fog_energy = 3.0
		s.position = Vector3(x, 4.5, 2.3)
		s.rotation = Vector3(-0.42, PI, 0)
		s.shadow_enabled = false
		(corps.pieces["torse"] as Node3D).add_child(s)
		_feux.append(s)


func _choc_pas(p: Vector3) -> void:
	if etat == "dort":
		return
	Vfx.gerbe(get_parent(), p + Vector3.UP * 0.4, "poussiere", 18, 1.7)
	Bruits.jouer(self, "choc", p, 0.42, 6.0)
	Bruits.jouer(self, "metal", p, 0.45, 0.0)
	_trembler(0.45, p)


func _cri_boss(h: float) -> void:
	if is_inside_tree():
		Bruits.jouer(self, "sirene", milieu(), h)
		Bruits.jouer(self, "rugit", milieu(), 0.45 * h)
		_trembler(1.0, joueur.global_position if joueur else global_position)


func _clignoter() -> void:
	corps.flash()
	_coup = 0.2


func _fragilite() -> float:
	return 1.7 if action == "repos" else 1.0


func subir(degats: float, impulsion: Vector3, point := Vector3.INF) -> void:
	super(degats, impulsion, point)
	if degats > 8.0 and point != Vector3.INF:
		Vfx.gerbe(get_parent(), point_proche(point), "etincelles", 14, 1.0)


func _sommeil(dt: float) -> void:
	_poser(dt, Vector3.ZERO, 3.2, Vector3(0.62, 0, 0), Vector3(-4.6, -7.6, 2.2), Vector3(4.6, -7.0, 2.6), 0.0)
	for f in _feux:
		f.visible = false


func _reveil() -> void:
	super()
	for f in _feux:
		f.visible = true
	for k in 6:
		Vfx.gerbe(get_parent(), global_position + Vector3(randf_range(-4, 4), randf_range(2, 14), randf_range(-3, 3)), "fumee", 10, 2.0)


func _vivre(dt: float, e: Vector3, plat: float) -> void:
	var vers := Vector3(e.x, 0, e.z).normalized() if plat > 0.05 else Vector3.BACK
	var but := Vector3.ZERO
	var tenir := false
	_pied_leve = false
	var ecart := angle_difference(_cap, atan2(vers.x, vers.z))
	if _cri > 0.0:
		_poser(dt, but, 0.0, Vector3(-0.22, sin(_t * 9.0) * 0.05, 0), Vector3(-7.0, 5.0, 2.0), Vector3(7.0, 4.6, 2.0), 0.4)
	elif action != "":
		_at += dt / _l * (1.2 if fureur else 1.0)
		tenir = call("_" + action, dt, vers, plat)
		if _at >= _ad:
			if action != "repos":
				_suite += 1
			action = ""
			_attente = randf_range(0.5, 1.1) * (0.6 if fureur else 1.0)
	else:
		_attente -= dt
		if plat > _rayon() + 8.0:
			but = vers * _vitesse * (1.35 if fureur else 1.0) * clampf(1.4 - absf(ecart), 0.0, 1.0)
		var bal := sin(_t * 1.6)
		_poser(dt, but, 0.35, Vector3(0.1, bal * 0.05, 0), Vector3(-5.0, -5.4, 1.6 + bal), Vector3(5.0, -5.6, 1.6 - bal), 0.6)
		if _attente <= 0.0 and absf(ecart) < 0.7:
			if _suite >= (5 if fureur else 4):
				_suite = 0
				_commencer("repos", 3.4)
				Bruits.jouer(self, "souffle_feu", milieu(), 1.3, 4.0)
			else:
				var l: Array = ["poing", "foreuse", "pietine"] if plat < _rayon() + 10.0 else ["foreuse", "fournaise", "missiles"]
				_commencer(_choisir(l))
	if not tenir:
		_vire = move_toward(_vire, clampf(ecart * 2.0, -1.0, 1.0) * (0.75 if fureur else 0.6), dt * 1.6)
		_cap += _vire * dt
	# cheminées : fumée ; en rage, flammes
	if fmod(_t, 0.35) < dt / _l:
		for x in [-1.7, 1.7]:
			Vfx.gerbe(get_parent(), (corps.pieces["torse"] as Node3D).global_transform * Vector3(x, 7.1, -2.3), "feu" if fureur and randf() < 0.5 else "fumee", 3, 1.4)


## Déplace et pose tout le corps ; les cibles sont approchées en douceur (masse), plus vite si « vif » est grand
func _poser(dt: float, v: Vector3, plie: float, torse: Vector3, mg: Vector3, md: Vector3, regard: float, vif := 3.0) -> void:
	_v = _v.move_toward(v, dt * 5.0)
	_poussee = _poussee.move_toward(Vector3.ZERO, 12.0 * dt)
	var p := global_position + (_v + _poussee * 0.3) * dt
	p.x = clampf(p.x, maison.x - COUR.x, maison.x + COUR.x)
	p.z = clampf(p.z, maison.z - COUR.y, maison.z + COUR.y)
	p.y = maison.y
	velocity = (p - global_position) / maxf(dt, 0.001)
	global_position = p
	var k := 1.0 - exp(-dt * vif)
	_plie = lerpf(_plie, plie, k)
	_torse = _torse.lerp(torse, k)
	_mg = _mg.lerp(mg, k)
	_md = _md.lerp(md, k)
	corps.rotation.y = _cap
	corps.marcher(dt, velocity, 5.0, 1.5, 0.85 * (0.8 if fureur else 1.0), 0.9)
	var secoue := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _coup * 0.05
	# le poids passe d'un pied sur l'autre
	var cote := 0.0
	for q in corps.pattes:
		if q.t < 1.0:
			cote = -signf(q.hanche.x) * sin(q.t * PI) * 0.7
	var h := Vector3(cote, 8.05 + corps.hauteur_sol * 0.5 - _plie, -_plie * 0.28)
	corps.plier(h)
	corps.placer("bassin", Transform3D(Basis(Vector3.BACK, cote * -0.05), h))
	var b := Basis(Vector3.UP, _torse.y) * Basis(Vector3.RIGHT, _torse.x) * Basis(Vector3.BACK, _torse.z - cote * 0.04) * Basis.from_euler(secoue)
	var o := h + b * Vector3(0, 1.7, 0)
	corps.placer("torse", Transform3D(b, o))
	var vise := Vector2.ZERO
	if joueur and etat == "combat":
		var d := (corps.global_transform * Transform3D(b, o)).basis.inverse() * (joueur.global_position - (corps.global_transform * (o + b * Vector3(0, 4.6, 0.7))))
		vise = Vector2(clampf(atan2(d.x, d.z), -1.0, 1.0), clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -0.4, 0.8)) * regard
	elif etat == "dort":
		vise = Vector2(0, 0.6)
	_tete = _tete.lerp(vise, 1.0 - exp(-dt * 4.0))
	corps.placer("tete", Transform3D(b * Basis(Vector3.UP, _tete.x) * Basis(Vector3.RIGHT, _tete.y), o + b * Vector3(0, 4.4, 0.7)))
	corps.membre("bras_g", "avant_g", o + b * Vector3(-4.2, 3.0, 0), o + b * _mg, L_BRAS, L_POING, b * Vector3(-0.7, -0.2, -1.0))
	corps.membre("bras_d", "avant_d", o + b * Vector3(4.2, 3.0, 0), o + b * _md, L_BRAS, L_FOREUSE, b * Vector3(0.7, -0.2, -1.0))
	_tourne += dt * (22.0 if action == "foreuse" else (2.5 if etat == "combat" else 0.0))
	corps.placer("foreuse", (corps.pieces["avant_d"] as Node3D).transform * Transform3D(Basis(Vector3.UP, _tourne), Vector3(0, -3.7, 0)))


## Un point du monde dans le repère du torse
func _loc(p: Vector3) -> Vector3:
	return (corps.global_transform * (corps.pieces["torse"] as Node3D).transform).affine_inverse() * p


## Point au sol, à portée de bras devant lui
func _portee(p: Vector3, lmin: float, lmax: float) -> Vector3:
	var d := p - global_position
	d.y = 0.0
	return Danger.au_sol(global_position + d.normalized() * clampf(d.length(), lmin, lmax))


# ---------------------------------------------------------------- attaques (vrai : il ne tourne plus)

func _poing(dt: float, _vers: Vector3, _plat: float) -> bool:
	if _passe(0.0):
		_but = _portee(joueur.global_position, 6.5, 9.5)
		Bruits.jouer(self, "servo", milieu(), 0.35, 8.0)
	if _at < 0.55:
		_but = _portee(joueur.global_position, 6.5, 9.5)
	if _passe(0.55):
		_zone(_but, 3.0, 0.75, 1.5, _ecrase, 2.4)
	if _at < 1.2:
		_poser(dt, Vector3.ZERO, 0.6, Vector3(-0.25, -0.5, 0), Vector3(-3.4, 10.5, 1.0), Vector3(5.4, -4.6, 0.5), 1.0, 4.5)
	else:
		_poser(dt, Vector3.ZERO, 3.0 if _at < 1.9 else 1.5, Vector3(1.02 if _at < 1.9 else 0.5, 0.28, 0), _loc(_but + Vector3.UP * 0.3), Vector3(5.6, -3.0, -1.5), 1.0, 20.0 if _at < 1.45 else 4.0)
	return _at > 0.55


func _ecrase(p: Vector3) -> void:
	_choc_sol(p, 3.4)
	Vfx.gerbe(get_parent(), p + Vector3.UP * 0.5, "etincelles", 50, 2.0)
	_gravats(p, 9)
	if fureur:
		# l'onde se propage : trois anneaux de dalles qui sautent
		for k in 8:
			var a := k * TAU / 8.0
			_zone(p + Vector3(cos(a), 0, sin(a)) * 10.0, 1.5, 0.55, 0.7, func(q: Vector3) -> void: _piques(q, 1.4, Color(0.3, 0.3, 0.32), 6, 1.3))


## Morceaux de béton qui volent
func _gravats(p: Vector3, n: int) -> void:
	for k in n:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(randf_range(0.3, 1.1), randf_range(0.2, 0.6), randf_range(0.3, 1.0))
		m.mesh = b
		m.material_override = Matieres.mat("beton_use")
		get_parent().add_child(m)
		m.global_position = p + Vector3(randf_range(-2, 2), 0.6, randf_range(-2, 2))
		m.rotation = Vector3(randf() * TAU, randf() * TAU, 0)
		Automate.debris(get_parent(), m, p + Vector3.DOWN, Vector3.UP * 14.0, 3.0, 2.5)
		m.queue_free()


func _foreuse(dt: float, vers: Vector3, _plat: float) -> bool:
	if _passe(0.0):
		Bruits.jouer(self, "charge", milieu(), 0.5, 8.0)
	if _at < 0.9:
		_dir = vers
		_but = global_position + vers * 8.0
		_poser(dt, Vector3.ZERO, 0.8, Vector3(-0.1, 0.45, 0), Vector3(-5.4, -4.0, 0.5), Vector3(4.4, 8.6, 1.5), 1.0, 4.0)
		return false
	_poser(dt, Vector3.ZERO, 3.0, Vector3(0.98, -0.25, 0), Vector3(-6.0, -3.0, -1.0), _loc(Danger.au_sol(_but) + Vector3.UP * (0.4 + sin(_t * 60.0) * 0.1)), 1.0, 14.0)
	if _passe(1.15):
		_choc_sol(Danger.au_sol(_but), 2.2)
		_gravats(Danger.au_sol(_but), 6)
	if _at > 1.15 and fmod(_at, 0.09) < dt / _l:
		Vfx.gerbe(get_parent(), Danger.au_sol(_but) + Vector3.UP * 0.4, "etincelles", 12, 1.6)
	# la fissure court vers le héros, en éventail quand il enrage
	for k in 8:
		if _passe(1.2 + k * 0.13):
			for a in ([0.0] if not fureur else [-0.42, 0.0, 0.42]):
				var q := _but + _dir.rotated(Vector3.UP, a) * (3.2 + k * 3.4)
				_zone(q, 1.35, 0.5, 1.0, func(z: Vector3) -> void:
					_piques(z, 1.3, Color(0.32, 0.31, 0.32), 7, 1.9)
					Vfx.gerbe(get_parent(), z, "poussiere", 10, 1.3)
					Bruits.jouer(self, "craque", z, 0.6, 4.0))
	return true


## La fournaise s'ouvre : un jet de métal en fusion balaie le sol
func _fournaise(dt: float, _vers: Vector3, _plat: float) -> bool:
	_poser(dt, Vector3.ZERO, 1.6, Vector3(0.12 if _at < 0.9 else 0.3, 0, 0), Vector3(-7.4, 0.5, -1.0), Vector3(7.4, 0.0, -1.0), 1.0, 3.5)
	var bouche := (corps.pieces["torse"] as Node3D).global_transform * Vector3(0, 2.1, 2.8)
	_feux[0].light_energy = 5.0 + 14.0 * smoothstep(0.0, 1.0, _at)
	if _passe(0.0):
		Bruits.jouer(self, "charge", bouche, 0.4, 10.0)
	if _at < 1.1:
		_balai = _portee(joueur.global_position, 9.0, 12.0)
		if fmod(_at, 0.1) < dt / _l:
			Vfx.gerbe(get_parent(), bouche, "feu", 5, 1.2)
		return false
	if _passe(1.1) or _passe(2.3):
		Bruits.jouer(self, "souffle_feu", bouche, 0.7, 6.0)
	_balai = Danger.au_sol(_balai.move_toward(joueur.global_position, dt * (8.6 if fureur else 7.0)))
	_tir_t -= dt
	if _tir_t <= 0.0:
		_tir_t = 0.05
		var d := _balai - bouche
		Danger.tir(get_parent(), bouche, (d.normalized() + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.035) * 46.0, _degats * 0.28, joueur, Color(1.0, 0.36, 0.06),
			{"vie": d.length() / 46.0 + 0.04, "taille": randf_range(0.4, 0.8), "rayon": 1.2, "force": 2.0, "trainee": false, "coeur": Color(1.0, 0.75, 0.3)})
	if fmod(_at, 0.28) < dt / _l * 1.2:
		_zone(_balai, 1.5, 0.35, 0.5, func(q: Vector3) -> void: Vfx.gerbe(get_parent(), q, "feu", 14, 1.6))
	if _at > _ad - 0.15:
		_feux[0].light_energy = 5.0
	return false


func _missiles(dt: float, _vers: Vector3, _plat: float) -> bool:
	_poser(dt, Vector3.ZERO, 1.2, Vector3(0.55, 0, 0), Vector3(-5.6, -4.8, 2.5), Vector3(5.6, -4.8, 2.5), 0.6, 4.0)
	if _passe(0.0):
		Bruits.jouer(self, "servo", milieu(), 0.4, 8.0)
	var n := 12 if fureur else 8
	for k in n:
		if _passe(0.7 + k * 0.13):
			var dep := (corps.pieces["torse"] as Node3D).global_transform * Vector3(2.3 if k % 2 else -2.3, 3.8, -2.3)
			var c := joueur as CharacterBody3D
			var but := joueur.global_position + (Vector3(c.velocity.x, 0, c.velocity.z) * 0.8 if c and k % 3 == 0 else Vector3.ZERO)
			if k % 3:
				but += Vector3(randf_range(-7, 7), 0, randf_range(-7, 7))
			but = Danger.au_sol(but)
			var t := 1.5 * _l / (1.15 if fureur else 1.0)
			_zone(but, 1.5, 1.5, 0.9, func(q: Vector3) -> void:
				Vfx.boule(get_parent(), q + Vector3.UP * 0.5, Color(1.0, 0.45, 0.1), 3.4, 0.35)
				Vfx.gerbe(get_parent(), q, "feu", 14, 1.2)
				Vfx.gerbe(get_parent(), q, "fumee", 6, 1.4)
				Bruits.jouer(self, "impact", q, 0.8, 4.0)
				_trembler(0.25, q))
			Danger.tir(get_parent(), dep, Danger.cloche(dep, but, t, 26.0), 0.0, joueur, Color(1.0, 0.5, 0.15), {"gravite": 26.0, "vie": t, "taille": 0.28, "rayon": 0.01})
			Vfx.gerbe(get_parent(), dep, "fumee", 5, 1.0)
			Bruits.jouer(self, "dash", dep, 0.7, 6.0)
	return false


func _pietine(dt: float, _vers: Vector3, _plat: float) -> bool:
	var leve := smoothstep(0.1, 0.8, _at) * (1.0 - smoothstep(1.05, 1.15, _at))
	_poser(dt, Vector3.ZERO, 0.2 + (1.6 if _at > 1.1 and _at < 1.6 else 0.0), Vector3(-0.12 * leve, 0, 0.1 * leve), Vector3(-7.0, 1.0, 1.0), Vector3(7.0, 0.0, 1.0), 1.0, 8.0)
	if _passe(0.0):
		_zone(global_position, 5.2, 1.1, 1.4, func(q: Vector3) -> void:
			_choc_sol(q, 5.6)
			_gravats(q + corps.global_basis.x * 2.3, 8), 1.6)
	var p := corps.pattes[1]
	if leve > 0.0:
		p.t = 1.0
		var q := corps.global_transform * p.repos
		p.pos = Vector3(q.x, Danger.sol(q.x, q.z) + 0.9 + leve * 4.2, q.z) + corps.global_basis.z * leve * 1.2
	return true


## Surchauffe : il s'affaisse, la vapeur s'échappe de partout
func _repos(dt: float, _vers: Vector3, _plat: float) -> bool:
	_poser(dt, Vector3.ZERO, 3.3, Vector3(0.7, 0, 0.08), Vector3(-4.4, -7.4, 2.4), Vector3(4.6, -6.8, 2.6), 0.2, 2.2)
	if fmod(_at, 0.12) < dt / _l:
		Vfx.gerbe(get_parent(), global_position + Vector3(randf_range(-4, 4), randf_range(5, 13), randf_range(-3, 3)), "fumee", 5, 1.6)
	return true


func _agonie(dt: float) -> void:
	_fin_t += dt
	_poser(dt, Vector3.ZERO, 3.4, Vector3(0.9, 0.2, 0.2), Vector3(-5.0, -7.0, 2.4), Vector3(5.0, -7.0, 2.6), 0.0, 1.6)
	if fmod(_fin_t, 0.22) < dt:
		var q := global_position + Vector3(randf_range(-4, 4), randf_range(1, 13), randf_range(-3, 3))
		Vfx.boule(get_parent(), q, Color(1.0, 0.5, 0.15), 3.6, 0.35)
		Vfx.gerbe(get_parent(), q, "etincelles", 26, 1.8)
		Bruits.jouer(self, "impact", q, randf_range(0.6, 1.1), 4.0)
	if _fin_t > 2.6:
		set_physics_process(false)
		corps.eclater(get_parent(), Vector3.UP * 3.0, 7.0)
		_butin()
		queue_free()


func _dormir() -> void:
	super()
	_suite = 0
