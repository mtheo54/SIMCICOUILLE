class_name Rival
extends Node3D
## Un adversaire de course. Il ne passe pas par la physique : il avance le long de la piste à l'allure qu'il faut pour finir dans
## son temps, choisit sa place en travers, saute les vides, et ralentit ou accélère un peu selon l'écart avec le joueur.

const TENUES := [["athlete", "RAFALE", Color(0.35, 1.0, 0.75)], ["scientifique", "BOBINE", Color(1.0, 0.75, 0.25)], ["aventurier", "CLOPIN", Color(1.0, 0.42, 0.5)]]
const G := Skate.PESANTEUR

var route: RouteSkate
var corps: Heros
var nom := ""
var couleur := Color.WHITE
var avance := 0.0                        # mètres depuis le portique, comme le joueur
var fini := false
var _s := 0.0
var _u := 0.0
var _u0 := 0.0
var _vit := 0.0
var _allure := 25.0                      # vitesse moyenne pour finir dans son temps
var _court := false
var _saut: Array = []                    # [début, fin, temps, durée, hauteur]
var _t := 0.0


func preparer(r: RouteSkate, i: int, u: float, temps: float) -> void:
	route = r
	nom = TENUES[i][1]
	couleur = TENUES[i][2]
	_u = u
	_u0 = u
	_t = i * 2.1
	_s = r.c.grille
	avance = _s - float(r.c.ligne)
	_allure = r.distance() / temps
	corps = Heros.new()
	add_child(corps)
	var muette := Camera3D.new()
	add_child(muette)
	corps.preparer(null, muette)
	corps.actif = false
	corps.dessous = true
	corps._skin_nom = "defaut"
	corps.changer_classe(TENUES[i][0])
	corps.collision_layer = 0
	corps.set_physics_process(false)
	corps.set_process_unhandled_input(false)
	corps.bras_cam.set_physics_process_internal(false)
	corps.grappin.set_process(false)
	corps.skate.sur = true
	corps.skate.visible = true
	corps.skate.etat = "sol"
	var l := Label3D.new()
	l.text = nom
	l.font = ThemeOnirique.gras()
	l.font_size = 64
	l.pixel_size = 0.006
	l.outline_size = 14
	l.modulate = couleur
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = Vector3(0, 2.5, 0)
	corps.add_child(l)
	_montrer(1.0 / 60.0)
	corps.sans_lissage()


func partir() -> void:
	_court = true


func vivre(dt: float) -> void:
	_t += dt
	if _court:
		_avancer(dt)
	_montrer(dt)


func _avancer(dt: float) -> void:
	var p := route.piste
	var ecart := avance - route.avance
	var pente := -p.repere(_s)[1].y as float
	# il connaît la piste : plus vite dans les descentes, un peu moins dans les virages
	var vise := _allure * clampf(1.0 + (pente - 0.13 if not p.ferme else pente) * 1.1 - absf(p.courbe[int(_s / Piste.PAS)]) * 4.0, 0.75, 1.3)
	vise *= clampf(1.06 - ecart / 420.0, 0.92, 1.14)
	if fini:
		vise = 0.0
	_vit = move_toward(_vit, vise, dt * (13.0 if _vit < vise else (9.0 if fini else 6.0)))
	# sa ligne : elle ondule, et s'écarte de celui qui roule juste à côté
	var veut := _u0 + sin(_t * 0.37) * 0.3
	for a in route.rivaux:
		if a != self and absf(a.avance - avance) < 4.0 and absf(a._u - _u) < 0.28:
			veut += signf(_u - a._u + 0.001) * 0.4
	if absf(ecart) < 5.0:
		var moi := (route.envers.to_local(route.heros.global_position) - p.repere(route.s)[0]).dot(p.repere(route.s)[2]) / Piste.LARGE as float
		if absf(moi - _u) < 0.26:
			veut += signf(_u - moi + 0.001) * 0.45
	for b in p.barres:
		if _s > b[0] - 30.0 and _s < b[1] and absf(veut - b[2]) < 0.16:
			veut = b[2] + 0.22 * signf(veut - b[2] + 0.001)
	_u = move_toward(_u, clampf(veut, -0.78, 0.78), dt * 0.45)
	_s += _vit * dt
	avance += _vit * dt
	if _saut.is_empty():
		for v in p.sauts:
			if _s >= v[0] and _s < v[0] + v[1]:
				var fin := Piste.retombee(v, _vit)
				var duree := (fin - _s) / maxf(_vit, 12.0)
				_saut = [_s, fin, 0.0, duree, G * duree * duree / 8.0]
				corps.skate._fig = Skate.FIGURES[["neutre", "gauche", "droite"][randi() % 3]]
				corps.skate._fig_t = 0.0
	else:
		_saut[2] += dt
		if _s >= _saut[1]:
			_saut = []
			corps.skate._fig = []
			corps._atterri = 0.6
	if p.ferme:
		_s = fposmod(_s, p.longueur)
	elif _s > p.longueur - 1.0:
		_s = p.longueur - 1.0
		_vit = 0.0
	if avance >= route.distance():
		fini = true


func _montrer(dt: float) -> void:
	var p := route.piste
	var k := corps.skate
	var q := p.surface(_s, _u)
	var place: Vector3 = q[0]
	if not _saut.is_empty():
		var a := p.surface(_saut[0], _u)[0] as Vector3
		var b := p.point(_saut[1], _u)
		var w := clampf((_s - _saut[0]) / (_saut[1] - _saut[0]), 0.0, 1.0)
		place = a.lerp(b, w) + Vector3.UP * 4.0 * _saut[4] * w * (1.0 - w)
		k._fig_t = minf(k._fig_t + dt, 9.0)
		if not k._fig.is_empty() and k._fig_t >= k._fig[2]:
			k._fig = []
	corps.gravite_nette(p.haut_pesanteur(_s, _u * Piste.LARGE))
	corps.global_position = route.envers.to_global(place)
	var inv := corps.grav.transposed()
	var a_: Vector3 = inv * (p.repere(_s)[1] as Vector3)
	k.cap = atan2(a_.x, a_.z)
	corps._cap = k.cap
	k._n = inv * (q[1] as Vector3) if _saut.is_empty() else Vector3.UP
	k.etat = "sol" if _saut.is_empty() else "air"
	k._air_t = 0.0 if _saut.is_empty() else _saut[2]
	k.vit = _vit
	k._t += dt
	k._penche = lerpf(k._penche, clampf(p.courbe[int(_s / Piste.PAS)] * _vit * 1.1, -1.0, 1.0), 1.0 - exp(-dt * 6.0))
	corps.velocity = Vector3(a_.x, a_.y, a_.z) * _vit
	corps._t += dt
	corps._vitesse_plate = _vit
	corps.au_sol = _saut.is_empty()
	corps._animer(dt, Vector3.ZERO)
