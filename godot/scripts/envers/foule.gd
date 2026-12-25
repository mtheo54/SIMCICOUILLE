class_name Foule
extends Node
## Les gens ordinaires dans les rues du dessous. Quelques-uns seulement existent (Qualite « foule ») : ils se tiennent autour du héros,
## sur les trottoirs, et ceux qu'il laisse derrière lui réapparaissent plus loin, hors de sa vue.

var hab: Habitants
var gens: Array = []                     # [habitant, genre (marche, seul, duo), quartier, avenue, côté, sens, prochain regard, décalage, peur]
var _i := 0
var _t := 0.0
var _absents := {}


func peupler(n: int) -> void:
	for i in n:
		var f := {"nom": "", "citadin": 40 + i * 3, "couleur": Color.WHITE, "voix": 240.0 + (i * 53) % 330, "mots": Paroles.CITADINS}
		var h := Habitant.new().preparer("citadin%d" % i, f, hab.monde.gen, true)
		hab.add_child(h)
		h.global_position = Vector3(0, -900, 0)
		h.mene = true
		hab.passants.append(h)
		var genre := "marche" if i % 5 in [0, 2, 3] else ("duo" if i % 10 in [1, 4] else "seul")
		gens.append([h, genre, -1, 0, 1.0, 1.0, 0.0, 0.0, 0.0])
		_absents[h] = true


## Est-il dans la rue en ce moment ?
func la(h: Habitant) -> bool:
	return not _absents.has(h)


func _ouvert() -> bool:
	return hab.monde.en_bas and not hab.monde.envers.occupe and Arene.dedans == null and not hab.monde.heros.face_boss


func vivre(dt: float) -> void:
	if gens.is_empty():
		return
	if not _ouvert():
		if _absents.size() < gens.size():
			for g in gens:
				_absents[g[0]] = true
		return
	var o: Vector3 = hab.monde.heros.global_position
	_t -= dt
	if _t <= 0.0:
		_t = 0.05
		_i = (_i + 1) % gens.size()
		var g: Array = gens[_i]
		if _absents.has(g[0]) or (g[0] as Habitant).global_position.distance_to(o) > 78.0:
			_replacer(g, o)
	for g in gens:
		if not _absents.has(g[0]) and (g[1] == "marche" or g[8] > 0.0):
			_marcher(g, dt, o)


func _sol(p: Vector3) -> Dictionary:
	return hab.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.2, p + Vector3.DOWN * 3.0, 1))


func _replacer(g: Array, o: Vector3) -> void:
	var h: Habitant = g[0]
	var e: Envers = hab.monde.envers
	var loc := e.to_local(o)
	var v := Plan.ville(loc.x, loc.z)
	_absents[h] = true
	if v < 0:
		return
	var l := Plan.local(v, loc.x, loc.z)
	var av: Array = Plan.VILLES[v][3]
	var cam := hab.get_viewport().get_camera_3d()
	for essai in 5:
		var i := randi() % av.size()
		if absf(float(av[i][0]) - l.x) > 70.0:
			continue
		var cote := 1.0 if randf() < 0.5 else -1.0
		var w: float = float(av[i][1]) * 0.5
		var t: float = av[i][2]
		var z := l.y + randf_range(-62.0, 62.0)
		if z > -2.0 or z < -Plan.fond(v) + 2.0:
			continue
		var dans := t * (randf_range(0.35, 0.65) if g[1] == "marche" else 0.2)
		var x: float = float(av[i][0]) + cote * (w - dans)
		var p := e.to_global(Plan.en(v, x, z, Secteur.BORD))
		var loin := p.distance_to(o)
		if loin < 13.0 or loin > 72.0 or (loin < 46.0 and cam and cam.is_position_in_frustum(p + Vector3.UP)):
			continue
		var s := _sol(p)
		if s.is_empty() or (s.normal as Vector3).y < 0.85 or absf(s.position.y - p.y) > 0.5 or not hab._vide(s.position, 0.4):
			continue
		p = s.position
		if gens.any(func(q: Array) -> bool: return q != g and not _absents.has(q[0]) and (q[0] as Habitant).global_position.distance_to(p) < (1.0 if q[1] == "marche" else 2.5)):
			continue
		_absents.erase(h)
		g[2] = v
		g[3] = i
		g[4] = cote
		g[5] = 1.0 if randf() < 0.5 else -1.0
		g[7] = dans
		g[8] = 0.0
		h.global_position = p
		h.duo = 0
		h._vit = 0.0
		var axe := (e.global_basis * Plan.repere(v).basis * Vector3(0, 0, 1)).normalized()
		var rue := (e.global_basis * Plan.repere(v).basis * Vector3(-cote, 0, 0)).normalized()
		h.face = atan2(rue.x, rue.z)
		h.rotation.y = atan2(axe.x * g[5], axe.z * g[5]) if g[1] == "marche" else h.face
		if g[1] == "marche":
			h.vitesse = randf_range(1.0, 1.5)
			h.posture = ["droit", "poches", "telephone"][randi() % 3]
			return
		h.posture = ["telephone", "croises", "poches", "hanche", "droit", "dos"][randi() % 6]
		# un mur juste derrière : il s'y adosse
		var mur := hab.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP, p + Vector3.UP - rue * 1.6, 1))
		if not mur.is_empty() and randf() < 0.55:
			h.global_position = _pieds(Vector3(mur.position.x, p.y, mur.position.z) + rue * 0.24, p)
			h.posture = "adosse"
		elif g[1] == "duo":
			_a_deux(g, axe, p)
		return


func _pieds(p: Vector3, repli: Vector3) -> Vector3:
	var s := _sol(p)
	return s.position if not s.is_empty() and absf(s.position.y - repli.y) < 0.4 else repli


## Il a de la compagnie : un autre « duo » disponible vient se mettre en face
func _a_deux(g: Array, axe: Vector3, p: Vector3) -> void:
	for q in gens:
		if q != g and q[1] == "duo" and _absents.has(q[0]):
			var a: Habitant = g[0]
			var b: Habitant = q[0]
			var pb := _pieds(p + axe * 1.15, Vector3.INF)
			if pb == Vector3.INF or not hab._vide(pb, 0.3):
				return
			_absents.erase(b)
			for k in [2, 3, 4]:
				q[k] = g[k]
			q[8] = 0.0
			b.global_position = pb
			a.face = atan2(axe.x, axe.z)
			b.face = a.face + PI
			a.rotation.y = a.face
			b.rotation.y = b.face
			b._vit = 0.0
			a.duo = 1
			b.duo = 2
			return


func _marcher(g: Array, dt: float, o: Vector3) -> void:
	var h: Habitant = g[0]
	var d := h.global_position.distance_to(o)
	g[8] = maxf(float(g[8]) - dt, 0.0)
	if (d < 5.0 or h.bulle_t > 0.0) and g[8] <= 0.0:
		return                               # il s'arrête et te regarde (Habitant.vivre)
	var e: Envers = hab.monde.envers
	var rep := e.global_transform * Plan.repere(g[2])
	var axe := (rep.basis * Vector3(0, 0, g[5])).normalized()
	h._vit = move_toward(h._vit, 3.3 if g[8] > 0.0 else h.vitesse, dt * 3.0)
	var p := h.global_position
	# il garde sa place sur le trottoir
	var av: Array = Plan.VILLES[g[2]][3][g[3]]
	var vise: float = float(av[0]) + float(g[4]) * (float(av[1]) * 0.5 - float(g[7]))
	var l := rep.affine_inverse() * p
	var cote := clampf(vise - l.x, -1.0, 1.0)
	var dir := (axe + rep.basis * Vector3(cote * 0.6, 0, 0)).normalized()
	h.rotation.y = lerp_angle(h.rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-dt * 5.0))
	p += dir * h._vit * dt
	g[6] = float(g[6]) - dt
	if g[6] <= 0.0:
		g[6] = 0.3
		if l.z > -1.5 or l.z < -Plan.fond(g[2]) + 1.5:
			g[5] = -float(g[5])
		elif not hab._vide(p + dir * 0.9, 0.3):
			# un banc, un lampadaire : il passe à côté, ou fait demi-tour
			var t: float = av[2]
			g[7] = t * 0.75 if float(g[7]) < t * 0.5 else t * 0.25
			g[9 - 3] = 0.8
			if not hab._vide(p + (axe + rep.basis * Vector3((float(av[0]) + float(g[4]) * (float(av[1]) * 0.5 - float(g[7])) - l.x) * 0.6, 0, 0)).normalized() * 0.9, 0.3):
				g[5] = -float(g[5])
		# une machine en colère dans le coin : il file
		if g[8] <= 0.0:
			for m in hab.get_tree().get_nodes_in_group("monstres"):
				if m.get("alerte") and (m as Node3D).global_position.distance_to(p) < 13.0:
					g[8] = 4.0
					if axe.dot((m as Node3D).global_position - p) > 0.0:
						g[5] = -float(g[5])
					break
	if d < 40.0 or Engine.get_physics_frames() % 4 == 0:
		var s := _sol(p)
		if not s.is_empty() and s.position.y < p.y + 0.9:
			p.y = lerpf(p.y, s.position.y, 1.0 - exp(-dt * 12.0))
	h.global_position = p
