class_name Alerte
extends RefCounted
## On sait toujours quand on va être frappé :
## - au sol, la zone du coup, avec une bordure rouge qui grandit du centre jusqu'au trait fin : quand elle le touche, le coup part ;
## - aux bords de l'écran, du côté d'où vient le coup, un liseré rouge qui s'épaissit ;
## - tout devient doré dans le dernier instant (SIGNAL) : c'est le moment de parer.
## Tout ce qui menace le héros est dans le groupe « menace » et répond à presse(heros) : [part écoulée 0 à 1, secondes restantes], ou [].

static var SIGNAL := 0.44                 # secondes avant le coup où l'alerte devient dorée : suit la fenêtre de parade (Difficulte)

static var etage := 0.0                  # arène au sol en morceaux : hauteur sur laquelle peindre, de part et d'autre
static var _boite: BoxMesh


## Peint la zone sur le sol (shaders/alerte_sol.gdshader) : renvoie [objet à poser à la racine de la zone, sa matière]
static func peinture(couleur: Color, taille: float, large := 0.0) -> Array:
	if _boite == null:
		_boite = BoxMesh.new()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/alerte_sol.gdshader")
	m.render_priority = -2
	m.set_shader_parameter("c", Vector3(couleur.r, couleur.g, couleur.b))
	m.set_shader_parameter("taille", taille)
	m.set_shader_parameter("couloir", large > 0.0)
	m.set_shader_parameter("large", large)
	var mi := MeshInstance3D.new()
	mi.mesh = _boite
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.top_level = true
	return [mi, m]


## Pose la peinture : au centre c (sur le sol), vers d pour un couloir
static func placer(mi: MeshInstance3D, m: ShaderMaterial, c: Vector3, taille: float, d := Vector3.ZERO, large := 0.0) -> void:
	if etage > 0.0 and Arene.dedans:
		c.y = Arene.dedans.niveau()
		m.set_shader_parameter("etage", etage)
		m.set_shader_parameter("centre", c)
		m.set_shader_parameter("sens", Vector2(d.x, d.z))
		m.set_shader_parameter("pente", Vector2.ZERO)
		if d == Vector3.ZERO:
			mi.global_transform = Transform3D(Basis.from_scale(Vector3(taille * 2.0, etage * 2.0, taille * 2.0)), c)
		else:
			mi.global_transform = Transform3D(Basis(d.cross(Vector3.UP), Vector3.UP, -d).scaled_local(Vector3(large * 2.0, etage * 2.0, taille)), c + d * taille * 0.5)
		return
	var milieu := c + d * taille * 0.5
	var e := maxf(minf(taille * 0.5, 2.0), 0.5)
	var pente := Vector2((sol_pres(milieu + Vector3(e, 0, 0), c.y) - sol_pres(milieu - Vector3(e, 0, 0), c.y)) / (2.0 * e), (sol_pres(milieu + Vector3(0, 0, e), c.y) - sol_pres(milieu - Vector3(0, 0, e), c.y)) / (2.0 * e))
	if pente.length() > 1.2:
		pente = Vector2.ZERO                 # une marche, pas une pente
	m.set_shader_parameter("centre", c)
	m.set_shader_parameter("sens", Vector2(d.x, d.z))
	m.set_shader_parameter("pente", pente)
	var haut := 2.4 + pente.length() * taille * 2.0
	if d == Vector3.ZERO:
		mi.global_transform = Transform3D(Basis.from_scale(Vector3(taille * 2.0, haut, taille * 2.0)), c)
	else:
		mi.global_transform = Transform3D(Basis(d.cross(Vector3.UP), Vector3.UP, -d).scaled_local(Vector3(large * 2.0, haut, taille)), milieu)


## Le sol sous un point ; sur un toit ou un pont, la hauteur de celui qui frappe
static func sol_pres(p: Vector3, y: float) -> float:
	var s := Danger.sol(p.x, p.z)
	return s if absf(s - y) < 1.6 else y


## Annonce un coup de « qui ». o : rayon (cercle) ou longueur + large (couloir devant lui), avance (vitesse de la charge, m/s),
## reste (secondes pendant lesquelles le coup peut encore porter), sens (Callable -> direction), tient (Callable -> bool, faux : annulé),
## muet (vrai : seulement aux bords de l'écran), degats faux pour un simple avertissement
static func prevenir(qui: Node3D, duree: float, o := {}) -> Anneau:
	if not qui.is_inside_tree():
		return null
	var n := Anneau.new()
	n.qui = qui
	n.duree = maxf(duree, 0.05)
	for k in o:
		n.set(k, o[k])
	qui.get_parent().add_child(n)
	return n


## Ce qui menace le héros en ce moment : [[d'où (point du monde), part, reste]…], le plus pressant d'abord
static func menaces(h: Node3D) -> Array:
	var l := []
	if h == null or not h.is_inside_tree():
		return l
	for n in h.get_tree().get_nodes_in_group("menace"):
		var r: Array = n.presse(h)
		if not r.is_empty():
			l.append([n.origine(), r[0], r[1]])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[2] < b[2])
	return l


class Anneau extends Node3D:
	var qui: Node3D
	var duree := 0.6
	var rayon := 2.0
	var longueur := 0.0
	var large := 1.2
	var avance := 0.0
	var approche := 0.0                 # un cercle qui vient vers le héros (bond) : il menace déjà ceux qu'il va rejoindre
	var onde := 0.0                     # vitesse des éclats qui partent du cercle : plus loin, on est touché un peu après
	var reste := 0.0
	var sens := Callable()
	var tient := Callable()
	var muet := false
	var _t := 0.0
	var _mi: MeshInstance3D
	var _m: ShaderMaterial
	var _d := Vector3.FORWARD

	func _ready() -> void:
		add_to_group("menace")
		top_level = true
		global_position = qui.global_position
		if muet:
			return
		var l := Alerte.peinture(Danger.ROUGE, longueur if longueur > 0.0 else rayon, large if longueur > 0.0 else 0.0)
		_mi = l[0]
		_m = l[1]
		add_child(_mi)
		_tracer()

	func _physics_process(dt: float) -> void:
		if not is_instance_valid(qui) or qui.is_queued_for_deletion() or qui.get("mort") == true or (tient.is_valid() and not tient.call()):
			_effacer()
			return
		_t += dt
		if _t >= duree + reste:
			_effacer()
			return
		if _t < duree or avance <= 0.0:          # une charge partie, son couloir ne bouge plus
			global_position = qui.global_position
			if _m:
				_tracer()
		if _m:
			_m.set_shader_parameter("k", minf(_t / duree, 1.0))
			var r := duree - _t
			if avance > 0.0:
				var p: Array = presse(qui.victime()) if qui is Cible and is_instance_valid((qui as Cible).joueur) else []
				r = 9.0 if p.is_empty() else float(p[1])
			_m.set_shader_parameter("vif", 1.0 if r < Alerte.SIGNAL else 0.0)

	func _effacer() -> void:
		set_physics_process(false)
		remove_from_group("menace")
		if _m == null:
			queue_free()
			return
		var tw := create_tween()
		tw.tween_method(func(x: float) -> void: _m.set_shader_parameter("a", x), 1.0, 0.0, 0.12)
		tw.tween_callback(queue_free)

	func _tracer() -> void:
		if longueur > 0.0 and sens.is_valid():
			var s: Vector3 = sens.call()
			s.y = 0.0
			if s.length() > 0.05:
				_d = s.normalized()
		var c := global_position
		c.y = Alerte.sol_pres(c, c.y)
		if longueur > 0.0:
			Alerte.placer(_mi, _m, c, longueur, _d, large)
		else:
			Alerte.placer(_mi, _m, c, rayon)

	func origine() -> Vector3:
		return qui.global_position if is_instance_valid(qui) else global_position

	func presse(h: Node3D) -> Array:
		if not is_instance_valid(qui):
			return []
		var e := h.global_position - global_position
		if muet:
			return [minf(_t / duree, 1.0) * 0.6, 9.0]          # un avertissement : le vrai signal viendra du projectile
		if absf(e.y) > 3.0:
			return []
		e.y = 0.0
		var r := maxf(duree - _t, 0.0)
		var total := duree
		if longueur > 0.0:
			var l := e.dot(_d)
			if l < -1.0 or l > longueur + 1.0 or absf(e.dot(_d.cross(Vector3.UP))) > large + 0.6:
				return []
			if avance > 0.0:
				var p := h.global_position - qui.global_position
				p.y = 0.0
				if _t >= duree and p.dot(_d) < -0.3:
					return []                                      # elle est passée
				r += maxf(p.dot(_d) - 1.0, 0.0) / avance
				total += maxf(e.dot(_d) - 1.0, 0.0) / avance
		elif onde > 0.0 and e.length() > rayon and e.length() < 9.0:
			r += (e.length() - rayon) / onde
			total += (e.length() - rayon) / onde
		elif e.length() > rayon + 0.6 + approche * r:
			return []
		return [clampf(1.0 - r / total, 0.0, 1.0), r]
