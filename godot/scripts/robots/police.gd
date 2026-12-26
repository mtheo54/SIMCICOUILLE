class_name Police
extends Node
## La police des robots : rouler trop vite dans les rues du dessous remplit la jauge de vitesse, et une escouade arrive.
## Tant qu'on roule, elle suit la trace du héros à toute allure et jette des herses devant lui (zones annoncées, qui font tomber de
## la planche). Dès qu'on s'arrête, elle descend se battre comme les autres robots. Pas de fuite possible : il faut tous les abattre.
## Les circuits de skate, les courses et la nature restent libres. Chaque escouade battue rend la suivante plus forte.

const VITE := 25.0                       # m/s
const PATIENCE := 4.5                    # secondes d'excès avant l'alerte
const REPIT := 75.0
const ESCOUADES := [["guetteur", "guetteur", "limier"], ["guetteur", "guetteur", "limier", "limier", "milicien"], ["guetteur", "guetteur", "guetteur", "limier", "milicien", "echassier"]]
const BLEU := Color(0.2, 0.45, 1.0)
const ROUGE := Color(1.0, 0.16, 0.14)

var envers: Envers
var jauge := 0.0                         # 0 à 1
var alerte := 0                          # 0 : tout va bien ; sinon le numéro de l'escouade
var battues := 0                         # escouades de suite
var robots: Array = []
var repit := 0.0
var _trace: Array[Vector3] = []
var _herse := 0.0
var _t := 0.0
var _renfort := 0.0
var _son := 0.0


func installer(e: Envers) -> void:
	envers = e


func _heros() -> Heros:
	return envers.heros


func _permis() -> bool:
	var h := _heros()
	var l := envers.to_local(h.global_position)
	return envers.visible and envers.monde.en_bas and not envers.occupe and not Arene.dedans and not envers.chez_lune and not h.face_boss \
		and envers.phase != "course" and Reseau.dirige_zone(1) and envers.rondes.actif and Cite.zone(l.x, l.z) < 7


func _physics_process(dt: float) -> void:
	if envers == null or envers.monde == null or not envers.monde.en_bas or Arene.dedans:
		if alerte > 0:
			_finir(false)
		return
	_t += dt
	repit = maxf(repit - dt, 0.0)
	var h := _heros()
	var vit := h.velocity.slide(Vector3.UP).length() if not h.skate.sur else absf(h.skate.vit)
	var fonce := h.skate.sur and h.skate.route == null and vit > VITE
	if alerte == 0:
		if fonce and _permis() and repit <= 0.0:
			jauge = minf(jauge + dt / PATIENCE, 1.0)
			_son -= dt
			if jauge > 0.35 and _son <= 0.0:
				_son = 1.1
				Bruits.jouer(h, "servo", h.global_position + Vector3.UP * 6.0, 1.7, -4.0)
			if jauge >= 1.0:
				lancer(mini(battues, ESCOUADES.size() - 1) + 1)
		else:
			jauge = maxf(jauge - dt * 0.12, 0.0)
		_suivre_trace(h)
		return
	if envers.monde.combat.pv <= 0.0:
		envers.monde.ecran.message("ARRÊTÉ. La vitesse est limitée, même en rêve.", ROUGE)
		battues = 0
		_finir(false)
		return
	_suivre_trace(h)
	robots = robots.filter(func(r: Variant) -> bool: return is_instance_valid(r) and not r.mort)
	if robots.is_empty():
		_finir(true)
		return
	_son -= dt
	if _son <= 0.0:
		_son = 3.2
		Bruits.jouer(h, "sirene", (robots[0] as Node3D).global_position, 1.8, -6.0)
	# elle appelle du renfort si l'on continue de foncer
	if fonce:
		_renfort += dt
		if _renfort > 22.0 and robots.size() < 8:
			_renfort = 0.0
			_naitre("guetteur", 0)
			envers.monde.ecran.message("Un drone de plus. Arrête-toi, ou il en viendra d'autres.", BLEU)
	var roule := h.skate.sur and vit > 13.0
	for i in robots.size():
		_mener(robots[i], i, dt, roule, vit)
	if roule:
		_herse -= dt
		if _herse <= 0.0:
			_herse = maxf(2.6 - alerte * 0.35, 1.5)
			_jeter(h)


## La route du héros, pour le suivre sans jamais traverser un mur
func _suivre_trace(h: Heros) -> void:
	if _trace.is_empty() or _trace[-1].distance_to(h.global_position) > 1.5:
		if not _trace.is_empty() and _trace[-1].distance_to(h.global_position) > 30.0:
			_trace.clear()                     # téléporté
		_trace.append(h.global_position)
		if _trace.size() > 70:
			_trace.pop_front()


func lancer(n: int) -> void:
	alerte = n
	jauge = 1.0
	_renfort = 0.0
	_herse = 2.0
	robots.clear()
	for i in ESCOUADES[n - 1].size():
		_naitre(ESCOUADES[n - 1][i], i)
	envers.monde.interface.annoncer("POLICE !", ROUGE, "EXCÈS DE VITESSE. DESCENDS DE TA PLANCHE ET BATS-LES TOUS")
	Bruits.jouer(_heros(), "sirene", _heros().global_position, 1.6, 2.0)


func _naitre(esp: String, i: int) -> void:
	var h := _heros()
	var p: Vector3 = _trace[maxi(_trace.size() - 24 - i * 3, 0)] if not _trace.is_empty() else h.global_position
	if p.distance_to(h.global_position) < 12.0:
		p = h.global_position + Vector3(sin(i * 1.9), 0, cos(i * 1.9)) * 12.0
		p.y = envers.to_global(Vector3(0, Cite.sol(envers.to_local(p).x, envers.to_local(p).z), 0)).y
	var niv: int = envers.rondes.niveau(envers.to_local(p)) + alerte - 1
	var r: Monstre = envers.rondes.apparaitre(esp, p + Vector3.UP * (3.4 if esp == "guetteur" else 0.4), niv, 60.0, "" if alerte < 3 or i != 5 else "vif")
	r.alerte = true
	r.set_meta("police", 0.0)
	_gyrophare(r, i)
	robots.append(r)


## Deux feux qui alternent, rouge et bleu
func _gyrophare(r: Monstre, i: int) -> void:
	var haut := float(Robot.MODELES[r.espece][5]) + 0.25
	for k in 2:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.26, 0.14, 0.2)
		mi.mesh = b
		var m := StandardMaterial3D.new()
		m.albedo_color = BLEU if k else ROUGE
		m.emission_enabled = true
		m.emission = m.albedo_color
		mi.material_override = m
		mi.position = Vector3(-0.17 + 0.34 * k, haut, 0)
		mi.name = "feu%d" % k
		r.add_child(mi)
	if i == 0:
		var o := OmniLight3D.new()
		o.name = "gyro"
		o.omni_range = 13.0
		o.light_energy = 5.0
		o.position.y = haut + 0.5
		r.add_child(o)


func _mener(r: Robot, i: int, dt: float, roule: bool, vit: float) -> void:
	var tic := fmod(_t * 3.0 + i * 0.5, 1.0) < 0.5
	for k in 2:
		var f := r.get_node_or_null("feu%d" % k) as MeshInstance3D
		if f:
			(f.material_override as StandardMaterial3D).emission_energy_multiplier = 6.0 if tic == (k == 0) else 0.3
	var g := r.get_node_or_null("gyro") as OmniLight3D
	if g:
		g.light_color = ROUGE if tic else BLEU
	var h := _heros()
	var d := r.global_position.distance_to(h.global_position)
	var poursuit := d > 26.0 or (roule and d > 7.0)
	if r.is_physics_processing() == poursuit:
		r.set_physics_process(not poursuit)
		if poursuit and r.action != "":
			r._finir(0.5)
	if not poursuit or _trace.size() < 3:
		return
	# il file le long de notre trace, un peu de côté
	var but := _trace[maxi(_trace.size() - 6 - i * 2, 0)]
	var j := maxi(_trace.size() - 7 - i * 2, 0)
	var av := (but - _trace[j]).slide(Vector3.UP).normalized()
	var haut := 3.0 if r.espece == "guetteur" else 0.25
	but += av.cross(Vector3.UP) * (1.4 if i % 2 else -1.4) + Vector3.UP * haut
	# loin derrière, il coupe par la trace la plus proche de lui, sans la quitter
	var v := maxf(vit * 1.12 + 5.0, 24.0)
	var ici := r.global_position
	if ici.distance_to(but) > 16.0:
		var mieux := 0
		for k in _trace.size():
			if _trace[k].distance_squared_to(ici) < _trace[mieux].distance_squared_to(ici):
				mieux = k
		but = _trace[mini(mieux + 3, _trace.size() - 1)] + Vector3.UP * haut
	r.velocity = (but - ici).normalized() * v
	r.global_position = ici.move_toward(but, v * dt)
	r.maison = r.global_position
	if r.velocity.slide(Vector3.UP).length() > 1.0:
		r._cap = lerp_angle(r._cap, atan2(r.velocity.x, r.velocity.z), 1.0 - exp(-9.0 * dt))
	r._animer(dt)


## Une herse électrique, là où l'on sera dans un instant : on la contourne, ou on saute
func _jeter(h: Heros) -> void:
	var v := h.velocity
	var p := h.global_position + v * 1.15 + v.slide(Vector3.UP).normalized().cross(Vector3.UP) * randf_range(-1.5, 1.5)
	if absf(Danger.au_sol(p).y - h.global_position.y) > 14.0:
		return
	var r: Robot = robots[0]
	Danger.zone(envers.monde, p, 3.2, 1.05, r._degats * 0.7, h, _herse_part.bind(p), 1.2)
	Bruits.jouer(h, "servo", p, 1.4)


func _herse_part(_touche: Variant, p: Vector3) -> void:
	var h := _heros()
	Danger.piques(envers.monde, Danger.au_sol(p), 3.0, BLEU, 8, 1.4)
	Vfx.gerbe(envers.monde, Danger.au_sol(p) + Vector3.UP * 0.4, "etincelles", 24, 1.0, BLEU)
	if h.skate.sur and h.skate.route == null and h.global_position.distance_to(Danger.au_sol(p)) < 3.3:
		h.skate._tomber()


func _finir(gagne: bool) -> void:
	var n := alerte
	alerte = 0
	jauge = 0.0
	repit = REPIT if gagne else 30.0
	for r in robots:
		if is_instance_valid(r) and not r.mort:
			r.queue_free()
	robots.clear()
	if gagne:
		battues += 1
		var c: Combat = envers.monde.combat
		c.gagner_xp((60.0 + 40.0 * n) * Difficulte.xp(c.niveau_heros()))
		if Reseau.clans.a_un_clan():
			Reseau.clans.exploit(1)
		envers.monde.interface.annoncer("ESCOUADE BATTUE", BLEU, "LA VOIE EST LIBRE. LA PROCHAINE SERA PLUS FORTE" if n < ESCOUADES.size() else "ILS N'ONT PLUS RIEN DE PLUS GROS")


## En haut de l'écran : la jauge de vitesse, puis ce qu'il reste à battre
func dessiner(ci: Control, vp: Vector2, pas: int) -> void:
	if jauge < 0.04 or not envers.monde.en_bas or Arene.dedans:
		return
	var p := Vector2(vp.x * 0.5, 118)
	if alerte > 0:
		var tic := fmod(_t * 3.0, 1.0) < 0.5
		Decoupe.etiquette(ci, p, "POLICE : ENCORE %d" % robots.size(), 34, Color.WHITE, ROUGE if tic else BLEU, 0.5, 611, pas)
		return
	Decoupe.etiquette(ci, p, "TROP VITE", 28, Color.WHITE, Color(0.06, 0.06, 0.08).lerp(ROUGE, jauge), 0.5, 612, pas)
	ci.draw_rect(Rect2(p.x - 120, p.y + 16, 240, 9), Color(0, 0, 0, 0.7))
	ci.draw_rect(Rect2(p.x - 118, p.y + 18, 236 * jauge, 5), ROUGE)
