class_name BossReveil
extends BossDuel
## LE RÉVEIL, dernier boss de l'histoire (ArenaReveil), au pied de l'horloge géante. Deux combats en un :
##   1. son balancier pend au milieu du cadran : il fauche, les aiguilles balaient, les heures sonnent une à une, les engrenages
##      roulent, la sonnerie fait des vagues ; toutes les quelques attaques il s'arrête, l'œil grand ouvert : c'est là qu'on frappe.
##   2. le balancier casse et ce qu'il y avait dedans se lève : LA NUIT BLANCHE. Elle a ta silhouette et se bat avec les deux aiguilles.
##      Quatre parties, chacune sur un cadran plus abîmé (ArenaReveil.tableau) : elle passe par des failles, fend le sol, te fait
##      cligner des yeux et change de place pendant ce temps. Aussi dure que Monsieur Soleil ; ses coups esquivés de justesse la
##      blessent, et si elle charge à travers toi (« piege ») elle tombe dans sa propre faille.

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
var nuit := 0                            # partie de la Nuit blanche, de 1 à 4
var _passage_t := 0.0
var _piegee := false                     # elle charge : l'esquiver l'envoie dans sa faille
var _prevenu := false

const PART := 0.2                        # le balancier, puis les quatre parties de la Nuit blanche
const DUREE := 720.0                     # secondes qu'il faut, au mieux, pour venir à bout de la Nuit blanche
const RETOUR := 0.0016
const TEMPOS := [1.0, 1.24, 1.34, 1.45, 1.56]
const VIOLET := Color(0.55, 0.62, 1.0)
const PAROLES := ["", "", "« Tu ne dors toujours pas. »", "« Ferme les yeux, si tu veux. C'est pareil. »", "« Minuit. Encore. »"]
const SUITES := [
	[["fente", "fente"], ["triple"], ["derriere", "triple"], ["failles"], ["clin"], ["lames", "fente"], ["saut", "couronne"], ["piege"]],
	[["tranche", "fente"], ["tranche"], ["failles", "derriere"], ["clin", "triple"], ["pluie", "saut"], ["piege"], ["lames", "lames"], ["fente", "derriere", "triple"]],
	[["failles", "clin"], ["minuit"], ["derriere", "derriere", "couronne"], ["tranche", "derriere"], ["lames", "saut"], ["piege", "triple"], ["fente", "fente", "fente"]],
	[["minuit", "failles"], ["clin", "derriere", "triple"], ["tranche", "tranche"], ["failles", "failles"], ["saut", "couronne", "fente"], ["piege"], ["pluie", "clin"], ["fente", "derriere", "fente", "derriere"]]]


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
	if _brut <= 0.0 or _passage_t > 0.0 or _absent:
		return 0.0
	var ouvert := action == "repos"
	return _part_qui_passe(2.5 if ouvert else 1.0) * (1.7 if ouvert else 0.8)


## Le balancier se laisse casser en une minute et demie au plus vite ; elle, non
func debit() -> float:
	return pv_max * PART / 90.0 if phase == 1 else pv_max * (1.0 - PART) / DUREE


func barres() -> Array:
	var bas := PART * (4 - nuit)
	return [clampf((pv / pv_max - bas) / PART, 0.0, 1.0), 5, 5 - nuit]


func retour() -> float:
	return RETOUR if phase == 2 else 0.0


func protege() -> bool:
	return _passage_t > 0.0 or phase == 0


func subir(degats: float, impulsion: Vector3, point := Vector3.INF) -> void:
	_brut = degats
	super(degats, impulsion, point)
	_brut = 0.0
	if not mort and etat == "combat":
		_voir_la_vie()


func _voir_la_vie() -> void:
	var seuil := pv_max * PART * (4 - nuit)
	if phase == 1 and pv <= seuil:
		_casser()
	elif phase == 2 and nuit < 4 and pv <= seuil:
		pv = seuil
		_nuit(nuit + 1)
	elif phase == 2 and nuit == 4 and pv <= pv_max * PART * 0.35:
		_dernier_carre()


func frapper(k: float, d: Vector3) -> void:
	if phase == 2:
		_frapper_fort(k, d)
	else:
		super(k, d)


func _arene() -> ArenaReveil:
	return Arene.dedans as ArenaReveil


## Ce que ses coups demandent à l'endroit où l'on se bat
func _abri(p: Vector3, loin: float) -> Vector3:
	return _arene().abri(p, loin) if _arene() else maison


func _paupieres() -> void:
	if _arene():
		_arene().paupieres()


func _fendre(p: Vector3, d: Vector3) -> void:
	if _arene():
		_arene().fendre(p, d)


func _dire(t: String, c := ANGE) -> void:
	if magie and t != "":
		magie.arene.message(t, c)


## La nuit avance : le cadran s'abîme, elle va plus vite
func _nuit(n: int) -> void:
	nuit = n
	tempo = TEMPOS[n]
	garde_max = 6
	garde = 0
	_passage_t = 2.6 if n > 1 else 0.0
	_piegee = false
	suite.clear()
	action = ""
	_elan_d = []
	_balayer_menaces()
	if _absent:
		reparaitre(global_position)
	_attente = _passage_t + 0.2
	if n > 1:
		corps.art("titan", 1.8, "lame")
		Vfx.onde(get_parent(), global_position + Vector3.UP * 0.4, ANGE, 30.0, 0.8)
		Bruits.jouer(self, "sonnette", milieu(), 0.3, 8.0)
		_trembler(0.7)
		_dire(PAROLES[n])
	if n == 2:
		suite = ["cadran"]
	if _arene():
		_arene().tableau(n)


## Il ne reste presque plus rien du cadran : elle non plus
func _dernier_carre() -> void:
	if _cadrans >= 2:
		return
	_cadrans = 2
	_dire("« Reste. S'il te plaît. »")
	suite = ["cadran", "saut"]
	if _arene():
		_arene().tableau(5)


## Reprendre le combat à une partie déjà atteinte
func reprendre_a(n: int) -> void:
	if n <= 0:
		return
	fureur = true
	phase = 0
	_lever()
	phase = 2
	pv = pv_max * PART * (5 - n)
	_nuit(n)
	_passage_t = 0.0
	_attente = 1.0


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
	var l: Array = SUITES[nuit - 1]
	if plat > 15.0:
		l = l.filter(func(x: Array) -> bool: return not x[0] in ["triple", "couronne"])
	var c := l.filter(func(x: Array) -> bool: return x[0] != _derniere)
	return (c[randi() % c.size()] as Array).duplicate()


func _pause() -> float:
	return super() if phase == 1 else randf_range(0.15, 0.45) / tempo


# ---------------------------------------------------------------- la vie du balancier

func _deplacer(dt: float) -> void:
	_passage_t = maxf(_passage_t - dt, 0.0)
	if phase == 2:
		super(dt)
		return
	if phase == 0:
		_tomber_balancier(dt)
		return
	_seau = maxf(_seau - debit() * dt, 0.0)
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
	fureur = true                            # pas de rage : la nuit avance, c'est tout


func _casser() -> void:
	fureur = true
	phase = 0
	pv = pv_max * (1.0 - PART)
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
		if magie:
			magie.arene.flash_ecran(0.7)
			magie.eclats_visuels(maison + Vector3.UP * 2.0, Color(0.85, 0.9, 1.0), 24, 9.0)
		_lever()
		corps.art("titan", 2.4, "lame")
	elif avant < 3.0 and _chute >= 3.0:
		var j := joueur as Heros
		if j and j.combat and j.combat.arene and Arene.dedans:
			Arene.dedans.monde.interface.annoncer("LA NUIT BLANCHE", ANGE, "CELLE QUI NE FERME JAMAIS LES YEUX")
	elif _chute >= 4.6:
		phase = 2
		_depuis = 0
		_derniere = ""
		_nuit(1)
		_attente = 0.4
	if corps.visible and phase == 0:
		corps.vivre(dt, Vector3.ZERO, _cap, true)


## Ce qu'il y avait dans le balancier prend corps
func _lever() -> void:
	_pend.visible = false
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
	_y_su = false
	corps.visible = true
	corps._anim = ""
	_dir = (joueur.global_position - maison).slide(Vector3.UP).normalized()
	_cap = atan2(_dir.x, _dir.z)
	corps.modele.rotation.y = _cap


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
		var s: float = [-1.0, 1.0][randi() % 2]
		if _cadrans < 2:
			_cadrans = 1
			balai(maison, [24.0, 15.0], 0.95 * s, 16.0, 1.4, 0.8, _bras_aiguille)
		else:
			balai(maison, [15.0], 1.05 * s, 90.0, 1.4, 0.8, _bras_aiguille)


# ---------------------------------------------------------------- ses façons à elle

func _a_repos(dt: float, vers: Vector3, plat: float) -> void:
	if phase == 2:
		if _absent:                          # sa garde s'est brisée alors qu'elle était dans une faille
			reparaitre(global_position)
		super(dt, vers, plat)


func _borne(p: Vector3) -> Vector3:
	return maison + (p - maison).slide(Vector3.UP).limit_length(rayon_arene - 1.5) + Vector3.UP * (joueur.global_position.y - maison.y)


func _faille(p: Vector3, d: Vector3, duree := 0.9) -> void:
	var f := FailleGeante.ouvrir(get_parent(), p + Vector3.UP * 0.95 * _g, d, 1.5 * _g, duree, VIOLET)
	EcranClair.poser(f.get_child(0) as GeometryInstance3D, 1.8 * _g, joueur)


## Des failles s'ouvrent autour de toi, l'une après l'autre ; elle sort de chacune, lame en avant, et rentre dans la suivante
func _a_failles(_dt: float, _vers: Vector3, _plat: float) -> void:
	var n := 3 + nuit
	if _passe(0.0):
		_ad = 1.7 + 0.5 * n
		_faille(global_position, _dir, 0.4)
		disparaitre()
		set_meta("a", randf() * TAU)
	for i in n:
		if _passe(0.3 + 0.5 * i):
			var a: float = float(get_meta("a")) + randf_range(1.9, 3.6)
			set_meta("a", a)
			var h := joueur.global_position
			var de := _borne(h + Vector3(cos(a), 0, sin(a)) * 10.0)
			var d := (h - de).slide(Vector3.UP)
			d = d.normalized() if d.length() > 2.0 else (maison - de).slide(Vector3.UP).normalized()
			var l := 19.0
			_faille(de, d, 0.8 / tempo + 0.2)
			Bruits.jouer(self, "charge", de, 1.5, -3.0)
			var derniere := i == n - 1
			couloir(de, d, l, 0.6 * _g + 0.3, 0.8, 1.1, func(_q: Vector3) -> void:
				if action != "failles":
					return
				reparaitre(de)
				_dir = d
				_cap = atan2(d.x, d.z)
				var b := _borne(de + d * l)
				elan(b, 0.13)
				corps.art("percee", 0.4, "lame")
				Bruits.jouer(self, "lame", b, 0.9, 4.0)
				if magie:
					magie.faisceau(de + Vector3.UP * _g, b + Vector3.UP * _g, 0.13 * _g, _eclat(), 0.3)
				if not derniere:
					_faille(b, d, 0.2)
					get_tree().create_timer(0.2, false, true).timeout.connect(func() -> void:
						if is_instance_valid(self) and action == "failles" and not _absent:
							disparaitre()))


## L'aiguille des heures s'abat sur tout le cadran : ce qu'elle touche se détache
func _a_tranche(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	var n := 2 if nuit < 3 else 3
	if _passe(0.0):
		_ad = 1.5 + 0.8 * n
	for i in n:
		if _passe(0.1 + 0.8 * i):
			corps.art("seisme", 1.1 / tempo, "lame")
			var h := joueur.global_position
			var d := vers.rotated(Vector3.UP, [0.0, PI * 0.5, PI * 0.25][i])
			var a := h - d * rayon_arene * 1.2
			couloir(a, d, rayon_arene * 2.4, 1.7, 1.0, 1.2, func(_q: Vector3) -> void:
				if magie:
					magie.faisceau(a + Vector3.UP * 0.6, a + d * rayon_arene * 2.4 + Vector3.UP * 0.6, 0.7, _eclat(), 0.4)
				Bruits.jouer(self, "boum", h, 0.7, 6.0)
				_trembler(0.6, h)
				_fendre(h, d))


## Tu clignes des yeux ; elle, non. À chaque fois elle est plus près.
func _a_clin(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	if _passe(0.0):
		_ad = 3.0
		_dire("Ne la quitte pas des yeux…")
	for i in 3:
		if _passe(0.25 + 0.62 * i):
			_paupieres()
			Bruits.jouer(self, "murmure", joueur.global_position, 1.0 + 0.2 * i, 2.0)
		if _passe(0.35 + 0.62 * i):          # pendant que tout est noir
			var a := randf() * TAU
			var dir := Vector3(cos(a), 0, sin(a))
			if i == 2 and joueur is Heros:
				dir = -(joueur as Heros).avant_monde().slide(Vector3.UP).normalized()
			reparaitre(_borne(joueur.global_position + dir * [9.0, 5.5, 1.0 * _g + 1.2][i]))
			_dir = (joueur.global_position - global_position).slide(Vector3.UP).normalized()
			if i < 2 and nuit >= 2:
				cercle(joueur.global_position, 2.6, 0.95, 0.9, _tombe)
			if i == 2:
				lame(2, 0.62, 1.9 * _g + 1.6, 1.2)


## Elle charge, une faille ouverte derrière toi. Un pas de côté : elle ressort dans ton dos. Une esquive au dernier moment : elle y tombe.
func _a_piege(_dt: float, vers: Vector3, plat: float) -> void:
	if _at < 0.3:
		_dir = vers
	if _passe(0.0):
		_ad = 2.6
		_piegee = true
		corps.art("percee", 1.3 / tempo, "lame")
		Bruits.jouer(self, "charge", milieu(), 0.7, 3.0)
		if not _prevenu:
			_prevenu = true
			_dire("Esquive au tout dernier moment : elle tombera dans sa propre faille")
	if _passe(0.3):
		var a := global_position
		var d := _dir
		var l := clampf(plat + 10.0, 14.0, 28.0)      # la faille est derrière la caméra : elle ne bouche pas la vue
		_faille(a + d * l, d, 1.1 / tempo + 0.3)
		couloir(a, d, l, 0.8 * _g + 0.4, 1.05, 1.25, func(q: Vector3) -> void:
			if action != "piege":
				return
			var b := _borne(a + d * l + (q - a).slide(Vector3.UP))
			elan(b, 0.12)
			Bruits.jouer(self, "lame", b, 0.6, 5.0)
			if magie:
				magie.faisceau(a + Vector3.UP * _g, b + Vector3.UP * _g, 0.2 * _g, _eclat(), 0.35)
			get_tree().create_timer(0.16, false, true).timeout.connect(_sortir_du_piege))


func esquivee(h: Node3D, p: Vector3) -> void:
	if _piegee and action == "piege" and _at > 0.5 and _dash_vu < 0.3 and h == joueur:
		_piegee = false
		set_meta("prise", true)
		return
	super(h, p)


func _sortir_du_piege() -> void:
	if not is_instance_valid(self) or mort or etat != "combat" or action != "piege":
		return
	_piegee = false
	if get_meta("prise", false):
		set_meta("prise", false)
		se_blesser(0.008)
		if etat == "combat" and _passage_t <= 0.0:
			briser()
			_dire("ELLE EST TOMBÉE DEDANS : FRAPPE !", Color(1.0, 0.82, 0.35))
		return
	if joueur is Heros and heros_debout():
		disparaitre()
		var dos := -(joueur as Heros).avant_monde().slide(Vector3.UP).normalized()
		reparaitre(_borne(joueur.global_position + dos * (_g + 1.2)))
		_dir = (joueur.global_position - global_position).slide(Vector3.UP).normalized()
		lame(2, 0.6, 1.9 * _g + 1.6, 1.2)


func heros_debout() -> bool:
	return not (joueur is Heros and (joueur as Heros)._tapis_t > 0.0)


## Minuit sonne trois fois : tout le cadran y passe, sauf un rond de sommeil
func _a_minuit(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	var temps := [0.1, 2.2, 3.9]
	if _passe(0.0):
		_ad = 6.2
		corps.art("titan", 2.0, "lame")
		_dire("Cours vers la lumière !")
		set_meta("rond", joueur.global_position)
	for i in 3:
		if _passe(temps[i]):
			var p := _abri(get_meta("rond"), 7.0 if i == 0 else 5.0)
			set_meta("rond", p)
			var delai := 2.0 if i == 0 else 1.55
			if magie:
				magie.faisceau(p, p + Vector3.UP * 22.0, 0.5, Color(1.0, 0.9, 0.6), delai / tempo + 0.15, 1.6)
			Bruits.jouer(self, "sonnette", p, 0.5 + 0.15 * i, 7.0)
			cercle(p, 60.0, delai, 1.2, func(q: Vector3) -> void:
				_trembler(0.8, q)
				Bruits.jouer(self, "boum", q, 0.45, 8.0)
				if magie:
					magie.arene.flash_ecran(0.35), 3.4)


func _agonie(dt: float) -> void:
	super(dt)
	var h := horloge()
	if h:
		h.vie = maxf(h.vie - dt * 0.5, 0.0)
	if corps and corps.visible and fmod(_fin_t, 0.12) < dt and magie:
		magie.eclats_visuels(milieu(), ANGE, 4, 3.0)
