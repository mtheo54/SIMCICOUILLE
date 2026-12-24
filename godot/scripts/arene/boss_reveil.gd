class_name BossReveil
extends BossDuel
## LE RÉVEIL, dernier boss de l'histoire (ArenaReveil), au pied de l'horloge géante. Deux combats en un :
##   1. son balancier pend au milieu du cadran : il fauche, les aiguilles balaient, les heures sonnent une à une, les engrenages
##      roulent, la sonnerie fait des vagues ; toutes les quelques attaques il s'arrête, l'œil grand ouvert : c'est là qu'on frappe.
##   2. à mi-vie le balancier casse et ce qu'il y avait dedans se lève : LA NUIT BLANCHE. Elle a ta silhouette et se bat avec les deux
##      aiguilles. Vers la fin, le cadran se remet à tourner sous elle.

const FIL := 110.0                       # longueur du balancier : il pend de tout là-haut
const BAS := 3.4                         # hauteur de son centre, à la verticale
const LENTILLE := 3.0
const ANGE := Color(0.86, 0.9, 1.0)

var phase := 1
var _pend: Node3D
var _oeil: ShaderMaterial
var _lueur: OmniLight3D
var _p := Vector3.ZERO                   # écart du balancier (plan), depuis le centre
var _p_but := Vector3.ZERO
var _p_vif := 2.0
var _passage := []                       # [départ, arrivée, temps, durée]
var _chute := 0.0
var _voile := false
var _cadrans := 0                        # fois où le cadran s'est remis à tourner (phase 2)


func _monter() -> void:
	collision_layer = COUCHE
	collision_mask = 0
	_forme = CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = LENTILLE
	_forme.shape = s
	add_child(_forme)
	_pend = Node3D.new()
	add_child(_pend)
	var laiton := Reveil._metal(Color(0.8, 0.52, 0.2), 0.55, 0.34)
	var noir := Reveil._metal(Color(0.16, 0.16, 0.2), 0.5, 0.45)
	var debout := Basis(Vector3.RIGHT, PI / 2)
	_piece(Reveil._tube(LENTILLE, 1.3, LENTILLE * 0.92, 48), laiton, Transform3D(debout, Vector3.ZERO))
	_piece(Reveil._tore(LENTILLE * 0.9, LENTILLE * 1.08), noir, Transform3D(debout, Vector3.ZERO))
	_piece(Reveil._tore(LENTILLE * 0.62, LENTILLE * 0.7), laiton, Transform3D(debout, Vector3(0, 0, 0.72)))
	_piece(Reveil._tube(0.28, FIL, -1.0, 12), noir, Transform3D(Basis.IDENTITY, Vector3(0, FIL * 0.5 + LENTILLE * 0.9, 0)))
	_piece(Reveil._tube(0.6, 2.4, 0.4, 16), laiton, Transform3D(Basis.IDENTITY, Vector3(0, LENTILLE + 0.9, 0)))
	_oeil = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = Reveil.IRIS
	_oeil.shader = sh
	_oeil.set_shader_parameter("force", 2.6)
	var b := SphereMesh.new()
	b.radius = 4.6
	b.height = 9.2
	for z in [1.0, -1.0]:
		_piece(b, _oeil, Transform3D(Basis.IDENTITY.scaled(Vector3(0.4, 0.4, 0.2)), Vector3(0, 0, 0.45 * z)))
	_lueur = OmniLight3D.new()
	_lueur.light_color = Color(1.0, 0.25, 0.1)
	_lueur.omni_range = 16.0
	_lueur.light_energy = 5.0
	_pend.add_child(_lueur)
	# celle qui attend dedans
	corps = Acteur.new()
	add_child(corps)
	corps.installer(joueur.get("classe") if joueur is Heros else "aventurier")
	corps.scale = Vector3.ONE * _g
	corps.armer("samourai")
	for t in corps._tenues:
		if t:
			(t as Node3D).visible = false
	corps.teindre({"*": Color(0.86, 0.9, 1.0, 0.86), "noir": Color(1.0, 0.1, 0.05, 0.3), "blanc": Color(0.05, 0.05, 0.1)}, 0.014)
	corps.empoigner(0, _aiguille(1.75, 0.07))
	corps.empoigner(1, _aiguille(1.05, 0.1))
	corps.visible = false


func _piece(m: Mesh, mat: Material, t: Transform3D) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.transform = t
	_pend.add_child(mi)


## Une aiguille d'horloge, tenue comme une lame
static func _aiguille(l: float, e: float) -> Node3D:
	var n := Node3D.new()
	var noir := Reveil._metal(Color(0.05, 0.05, 0.07), 0.6, 0.3)
	var or_ := StandardMaterial3D.new()
	or_.albedo_color = Color(1.0, 0.86, 0.6)
	or_.emission_enabled = true
	or_.emission = Color(1.0, 0.6, 0.25)
	or_.emission_energy_multiplier = 1.6
	for x in [[Vector3(e, l, e * 0.5), l * 0.5, noir], [Vector3(e * 0.4, l * 0.94, e * 0.7), l * 0.5, or_]]:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = x[0]
		mi.mesh = b
		mi.position.y = float(x[1]) + 0.1
		mi.material_override = x[2]
		n.add_child(mi)
	var t := MeshInstance3D.new()
	t.mesh = Reveil._tore(e * 1.1, e * 2.2)
	t.material_override = noir
	t.rotation.x = PI * 0.5
	t.position.y = l * 0.72
	n.add_child(t)
	return n


func horloge() -> Reveil:
	var a := Arene.dedans as ArenaReveil
	return a.horloge if a else null


# ---------------------------------------------------------------- où il est

func milieu() -> Vector3:
	if phase == 1:
		return _pend.global_position
	return super()


func point_proche(p: Vector3) -> Vector3:
	if phase == 1:
		var a := _pend.global_position
		return a + (p - a).limit_length(LENTILLE)
	return super(p)


func _rayon() -> float:
	return LENTILLE if phase == 1 else float(fiche.taille[0])


func _fragilite() -> float:
	if phase == 0:
		return 0.0
	if phase == 1:
		return 1.8 if action == "repos" else 0.75
	return super()


## Garde brisée : le balancier se bloque net
func etre_paree() -> void:
	if phase != 0:
		super()


# ---------------------------------------------------------------- choisir

func _choix(plat: float) -> Array:
	if phase == 1:
		if _depuis >= 3:
			_depuis = -1
			return ["repos"]
		return [_choisir(["balancier", "balancier", "aiguilles", "heures", "engrenages", "sonnerie"])]
	var reste := pv / pv_max
	if (reste < 0.34 and _cadrans == 0) or (reste < 0.17 and _cadrans == 1):
		_cadrans += 1
		return ["cadran", "saut"]
	var l := [["fente", "fente"], ["triple"], ["saut"], ["derriere", "triple"], ["lames", "fente"], ["pluie"], ["couronne"]]
	if plat > 13.0:
		l = [["fente", "triple"], ["lames"], ["saut", "derriere"], ["pluie"], ["fente", "fente", "fente"]]
	if reste < 0.3:
		l.append_array([["derriere", "derriere", "couronne"], ["fente", "derriere", "saut"]])
	var c := l.filter(func(x: Array) -> bool: return x[0] != _derniere)
	return (c[randi() % c.size()] as Array).duplicate()


# ---------------------------------------------------------------- la vie du balancier

func _deplacer(dt: float) -> void:
	if phase == 2:
		super(dt)
		return
	if phase == 0:
		_tomber_balancier(dt)
		return
	if not _passage.is_empty():
		_passage[2] += dt
		var u := clampf(float(_passage[2]) / float(_passage[3]), 0.0, 1.0)
		_p = (_passage[0] as Vector3).lerp(_passage[1], 0.5 - 0.5 * cos(u * PI))
		if u >= 1.0:
			_p_but = _p
			_passage = []
	elif action == "balancier":
		_p = _p.lerp(_p_but, 1.0 - exp(-dt * 6.0))
	else:
		var s := 0.0 if action == "repos" else 1.0
		_p = _p.lerp(Vector3(sin(_t * 0.9) * 5.0, 0, cos(_t * 0.63) * 2.5) * s, 1.0 - exp(-dt * 1.6))
	_poser_balancier()
	# quand elle passe sur la caméra, on voit au travers
	var cam := get_viewport().get_camera_3d()
	var pres := cam != null and cam.global_position.distance_to(_pend.global_position) < LENTILLE + 4.0
	if pres != _voile:
		_voile = pres
		for n in _pend.get_children():
			if n is MeshInstance3D:
				(n as MeshInstance3D).visible = not pres
	var e := joueur.global_position - _pend.global_position
	_pend.rotate_object_local(Vector3.UP, atan2(e.x, e.z))
	_oeil.set_shader_parameter("ouvert", lerpf(1.0, 2.2, 0.5 + 0.5 * sin(_t * 9.0)) if action == "repos" else 0.8 + 0.2 * sin(_t * 2.0))
	_oeil.set_shader_parameter("force", 4.5 if action == "repos" else (6.0 if _coup > 0.0 else 2.6))
	_lueur.light_energy = 9.0 if action == "repos" else 5.0


func _poser_balancier() -> void:
	var l := FIL
	var y := l - sqrt(maxf(l * l - _p.length_squared(), 0.0))
	var avant := global_position
	global_position = maison + _p
	velocity = global_position - avant
	var haut := Vector3(-_p.x, l - y, -_p.z).normalized()
	var x := Vector3.RIGHT
	_pend.position = Vector3(0, BAS + y, 0)
	_pend.basis = Basis(x.slide(haut).normalized(), haut, x.slide(haut).normalized().cross(haut)).orthonormalized()
	_forme.position = _pend.position


func _sommeil(_dt: float) -> void:
	_oeil.set_shader_parameter("ouvert", 0.15)


func _guetter(dt: float, vers: Vector3, plat: float) -> void:
	if phase == 2:
		super(dt, vers, plat)


# ---------------------------------------------------------------- phase 1

## Trois passages, chacun par là où tu es
func _a_balancier(_dt: float, _vers: Vector3, _plat: float) -> void:
	if _passe(0.0):
		_ad = 5.4
	for i in 3:
		if _passe(0.1 + 1.6 * i):
			var h := (joueur.global_position - maison).slide(Vector3.UP)
			var d := h.normalized() if h.length() > 1.5 else Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
			if d.dot(_p) > 0.0:
				d = -d                           # il repart du côté où il se trouve déjà
			_p_but = -d * rayon_arene
			Bruits.jouer(self, "metal", milieu(), 0.35, 4.0)
			couloir(maison - d * rayon_arene, d, rayon_arene * 2.0, 3.4, 1.0, 1.25, func(_x: Vector3) -> void:
				_passage = [_p, d * rayon_arene, 0.0, 0.5]
				Bruits.jouer(self, "dash", milieu(), 0.4, 8.0)
				_trembler(0.5, maison))


## Les deux aiguilles descendent et balaient tout le cadran ; puis repartent à l'envers
func _a_aiguilles(_dt: float, _vers: Vector3, _plat: float) -> void:
	if _passe(0.0):
		_ad = 9.0
		var s: float = [-1.0, 1.0][randi() % 2]
		balai(maison, [rayon_arene, rayon_arene * 0.62], 1.25 * s, 3.2, 1.3, 0.9, _bras_aiguille)
		Bruits.jouer(self, "metal", maison, 0.5, 6.0)
		set_meta("sens", s)
	if _passe(4.4):
		balai(maison, [rayon_arene, rayon_arene * 0.62, rayon_arene], -1.45 * float(get_meta("sens")), 3.0, 1.2, 0.9, _bras_aiguille)
	if _passe(2.2) or _passe(6.0) or _passe(7.0):
		cercle(joueur.global_position, 3.0, 1.0, 0.9, _tombe)


static func _bras_aiguille(l: float) -> Node3D:
	var n := _aiguille(l - 1.5, 0.5)
	var o := Node3D.new()
	o.add_child(n)
	n.rotation.z = -PI * 0.5
	n.position.x = 1.0
	return o


## Les douze coups : une case après l'autre, dans l'ordre du cadran
func _a_heures(_dt: float, _vers: Vector3, _plat: float) -> void:
	if _passe(0.0):
		_ad = 5.6
		var h := (joueur.global_position - maison).slide(Vector3.UP)
		set_meta("h", atan2(h.z, h.x) - TAU / 6.0)
	for i in 12:
		if _passe(0.1 + 0.27 * i):
			var a := float(get_meta("h")) + i * TAU / 12.0
			cercle(maison + Vector3(cos(a), 0, sin(a)) * 16.5, 5.0, 1.05, 1.1, func(p: Vector3) -> void:
				_coup_de_cloche(p, 0.5 + 0.03 * i))
			if i % 4 == 3:
				cercle(maison, 9.0, 1.2, 1.1, _coup_de_cloche.bind(0.35))


func _coup_de_cloche(p: Vector3, ton: float) -> void:
	Vfx.onde(get_parent(), p + Vector3.UP * 0.3, Color(1.0, 0.55, 0.2), 6.0, 0.35)
	Vfx.gerbe(get_parent(), p + Vector3.UP * 0.4, "etincelles", 22, 1.6, Color(1.0, 0.6, 0.2))
	Bruits.jouer(self, "sonnette", p, ton, 6.0)
	Bruits.jouer(self, "choc", p, 0.7, 2.0)
	_trembler(0.3, p)


## Des roues dentées traversent le cadran ; il reste des couloirs libres
func _a_engrenages(_dt: float, _vers: Vector3, _plat: float) -> void:
	if _passe(0.0):
		_ad = 5.2
	for i in 3:
		if _passe(0.1 + 1.45 * i):
			var d := Vector3.BACK if i != 1 else Vector3.RIGHT
			if i == 2:
				d = Vector3.FORWARD
			var c := d.cross(Vector3.UP)
			var h := (joueur.global_position - maison).dot(c)
			for q in [-15.0, 0.0, 15.0]:
				var x := fposmod(h + float(q) + 22.5, 45.0) - 22.5        # il y en a toujours une pour toi
				roule(maison - d * rayon_arene + c * x, d, _roue_dentee(2.8), 2.8, 2.5, 25.0, 1.05, 1.1)
			Bruits.jouer(self, "metal", maison - d * rayon_arene, 0.4, 6.0)


static var _m_roue: Array = []


static func _roue_dentee(r: float) -> Node3D:
	var o := Node3D.new()
	var n := Node3D.new()
	o.add_child(n)
	var mat := Reveil._metal(Color(0.78, 0.5, 0.2), 0.55, 0.36)
	var ajoute := func(m: Mesh, t: Transform3D) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = mat
		mi.transform = t
		n.add_child(mi)
	var couche := Basis(Vector3.BACK, PI * 0.5)       # l'axe le long de X
	ajoute.call(Reveil._tore(r * 0.74, r * 0.95), Transform3D(couche, Vector3.ZERO))
	ajoute.call(Reveil._tube(r * 0.22, 0.9, -1.0, 16), Transform3D(couche, Vector3.ZERO))
	for i in 3:
		ajoute.call(Reveil._boite(0.4, r * 1.7, r * 0.14), Transform3D(Basis(Vector3.RIGHT, i * PI / 3.0), Vector3.ZERO))
	for i in 14:
		var a := i * TAU / 14.0
		ajoute.call(Reveil._boite(0.6, r * 0.2, r * 0.2), Transform3D(Basis(Vector3.RIGHT, a), Vector3(0, cos(a), sin(a)) * r * 0.97))
	return o


## La sonnerie : des vagues au ras du sol, il faut sauter chacune
func _a_sonnerie(_dt: float, _vers: Vector3, _plat: float) -> void:
	var h := horloge()
	if _passe(0.0):
		_ad = 5.4
		Bruits.jouer(self, "sirene", maison, 1.5, 4.0)
		cercle(maison, 7.0, 1.0, 1.2)
	if h:
		h.marteau = 1.0 if _at < 4.0 else 0.0
	for i in 4:
		if _passe(1.0 + [0.0, 0.95, 1.6, 2.6][i]):
			onde(maison, 0.95, 15.0)
			Bruits.jouer(self, "sonnette", maison, 0.7, 8.0)
			_trembler(0.4, maison)


# ---------------------------------------------------------------- le balancier casse

func enrager() -> void:
	if phase != 1:
		return
	fureur = true
	phase = 0
	pv = pv_max * 0.5
	action = ""
	suite.clear()
	garde = 0
	_passage = []
	_chute = 0.0
	_balayer_menaces()
	var h := horloge()
	if h:
		h.marteau = 0.0
	Bruits.jouer(self, "craque", milieu(), 0.4, 8.0)
	Bruits.jouer(self, "metal", milieu(), 0.3, 10.0)
	_trembler(1.0, maison)
	if magie:
		magie.arene.message("Le balancier casse…", Color(1.0, 0.8, 0.5))


func _tomber_balancier(dt: float) -> void:
	var avant := _chute
	_chute += dt
	if _chute < 1.1:
		_p = _p.lerp(Vector3.ZERO, 1.0 - exp(-dt * 5.0))
		_poser_balancier()
		_pend.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.12
	elif avant < 1.1:
		var tw := create_tween()
		tw.tween_property(_pend, "position:y", 1.6, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(_pend, "rotation:x", PI * 0.42, 0.22)
		tw.tween_callback(func() -> void:
			_choc_sol(maison, 7.0)
			Bruits.jouer(self, "boum", maison, 0.5, 10.0)
			Vfx.gerbe(get_parent(), maison + Vector3.UP, "etincelles", 120, 4.0, Color(1.0, 0.6, 0.2))
			_lueur.light_energy = 0.0
			_oeil.set_shader_parameter("force", 0.0))
	elif avant < 2.4 and _chute >= 2.4:
		var h := horloge()
		if h:
			create_tween().tween_property(h, "vie", 0.25, 0.8)
		Bruits.jouer(self, "murmure", maison, 0.8, 8.0)
		Vfx.flash(get_parent(), maison + Vector3.UP * 3.0, Color(0.8, 0.88, 1.0), 14.0, 40.0, 1.4)
		Vfx.onde(get_parent(), maison + Vector3.UP * 0.4, Color(0.85, 0.92, 1.0), 26.0, 0.9)
		_pend.visible = false
		if magie:
			magie.arene.flash_ecran(0.7)
			magie.eclats_visuels(maison + Vector3.UP * 2.0, Color(0.85, 0.9, 1.0), 24, 9.0)
		var cap := CapsuleShape3D.new()
		cap.radius = 0.4 * _g
		cap.height = 1.8 * _g
		_forme.shape = cap
		_forme.position = Vector3.UP * 0.9 * _g
		fiche.taille = [0.4 * _g, 1.8 * _g]
		fiche.nom = "La Nuit blanche"
		fiche.titre = "Celle qui ne ferme jamais les yeux"
		fiche.couleur = ANGE
		global_position = maison
		corps.visible = true
		corps._anim = ""
		_dir = (joueur.global_position - maison).slide(Vector3.UP).normalized()
		_cap = atan2(_dir.x, _dir.z)
		corps.modele.rotation.y = _cap
		corps.art("titan", 2.4, "lame")
	elif avant < 3.0 and _chute >= 3.0:
		var j := joueur as Heros
		if j and j.combat and j.combat.arene and Arene.dedans:
			Arene.dedans.monde.interface.annoncer("LA NUIT BLANCHE", ANGE, "CELLE QUI NE FERME JAMAIS LES YEUX")
	elif _chute >= 4.6:
		phase = 2
		_attente = 0.4
		_depuis = 0
		_derniere = ""
		tempo = 1.1
	if corps.visible and phase == 0:
		corps.vivre(dt, Vector3.ZERO, _cap, true)


func _eclat() -> Color:
	return Color(0.82, 0.9, 1.0) if phase == 2 else Color(1.0, 0.6, 0.25)


# ---------------------------------------------------------------- phase 2 : le cadran se remet à tourner sous elle

func _a_cadran(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	if _passe(0.0):
		_ad = 2.0
		disparaitre()
	if _passe(0.4):
		reparaitre(maison)
		corps.art("titan", 1.6, "lame")
		var h := horloge()
		if h:
			h.vie = 0.8
		balai(maison, [rayon_arene, rayon_arene * 0.62], (0.95 if _cadrans == 1 else 1.15) * [-1.0, 1.0][randi() % 2], 16.0 if _cadrans == 1 else 60.0, 1.4, 0.8, _bras_aiguille)
		tempo = 1.18 if _cadrans == 1 else 1.28


func _agonie(dt: float) -> void:
	super(dt)
	var h := horloge()
	if h:
		h.vie = maxf(h.vie - dt * 0.5, 0.0)
	if corps and corps.visible and fmod(_fin_t, 0.12) < dt and magie:
		magie.eclats_visuels(milieu(), ANGE, 4, 3.0)
