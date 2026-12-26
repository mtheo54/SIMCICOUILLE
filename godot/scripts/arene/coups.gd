class_name Coups
extends RefCounted
## Les coups des boss de duel (BossDuel), tous annoncés au sol comme les autres (Alerte) et tous parables :
##   Couloir   une bande droite ; à la fin du délai, tout ce qui s'y trouve est frappé
##   Cercle    un disque, ou une couronne (trou > 0 : le milieu est sûr)
##   Onde      un anneau qui s'étend au ras du sol : on saute par-dessus
##   Balai     de grands bras qui tournent autour d'un point, au ras du sol : on saute
##   Roule     quelque chose roule dans un couloir

class Coup extends Node3D:
	var qui: BossDuel
	var k := 1.0                           # force du coup (fois les dégâts du boss)
	var delai := 0.8
	var haut := 1.6                        # au-dessus, on n'est pas touché
	var fin := Callable()                  # appelée avec la position quand le coup part
	var couleur := Danger.ROUGE
	var faux := false                      # une illusion : elle ne touche personne, et rien ne prévient au bord de l'écran
	var _t := 0.0
	var _peints: Array = []                # [objet, matière]
	var _parti := false

	func _ready() -> void:
		add_to_group("menace")
		_peindre()

	func _peindre() -> void:
		pass

	func _peinture(taille: float, large := 0.0) -> Array:
		var l := Alerte.peinture(couleur, taille, large)
		add_child(l[0])
		_peints.append(l)
		return l

	func origine() -> Vector3:
		return qui.milieu() if is_instance_valid(qui) else global_position

	func _haut_de(h: Node3D) -> float:
		return h.global_position.y - Danger.sol(h.global_position.x, h.global_position.z)

	func dessus(_h: Node3D) -> bool:
		return false

	func presse(h: Node3D) -> Array:
		if _parti or faux or not dessus(h):
			return []
		var r := maxf(delai - _t, 0.0)
		return [clampf(_t / delai, 0.0, 1.0), r]

	func _perdu() -> bool:
		if is_instance_valid(qui) and not qui.mort and not qui.is_queued_for_deletion():
			return false
		effacer()
		return true

	func _physics_process(dt: float) -> void:
		if _perdu():
			return
		_t += dt
		_suivre(dt)
		for l in _peints:
			(l[1] as ShaderMaterial).set_shader_parameter("k", minf(_t / delai, 1.0))
			(l[1] as ShaderMaterial).set_shader_parameter("vif", 1.0 if delai - _t < Alerte.SIGNAL and not faux else 0.0)
		if _t >= delai:
			_partir()

	## Le sol défile : l'alerte reste posée dessus
	func _suivre(dt: float) -> void:
		var c := Arene.courant()
		if c != Vector3.ZERO:
			global_position += c * dt
			_poser_peinture()

	func _poser_peinture() -> void:
		pass

	func _partir() -> void:
		_parti = true
		var h: Node3D = qui.victime()
		if faux:
			pass
		elif h and dessus(h) and _haut_de(h) < haut:
			qui.frapper(k, sens(h))
		elif h:
			qui.esquivee(h, global_position)
		if fin.is_valid():
			fin.call(global_position)
		effacer()

	func sens(h: Node3D) -> Vector3:
		return (h.global_position - global_position).slide(Vector3.UP).normalized()

	func effacer() -> void:
		set_physics_process(false)
		remove_from_group("menace")
		var tw := create_tween().set_parallel()
		tw.tween_interval(0.14)
		for l in _peints:
			var m: ShaderMaterial = l[1]
			tw.tween_method(func(x: float) -> void: m.set_shader_parameter("a", x), 1.0, 0.0, 0.12)
		tw.chain().tween_callback(queue_free)


class Couloir extends Coup:
	var d := Vector3.FORWARD
	var longueur := 20.0
	var large := 1.6                       # demi-largeur

	func _peindre() -> void:
		_peinture(longueur, large)
		_poser_peinture()

	func _poser_peinture() -> void:
		Alerte.placer(_peints[0][0], _peints[0][1], global_position, longueur, d, large)

	func dessus(h: Node3D) -> bool:
		var e := h.global_position - global_position
		var a := e.dot(d)
		return a > -0.5 and a < longueur + 0.5 and absf(e.dot(d.cross(Vector3.UP))) < large + 0.3

	func sens(h: Node3D) -> Vector3:
		var c := d.cross(Vector3.UP)
		return (d + c * signf((h.global_position - global_position).dot(c))).normalized()


class Cercle extends Coup:
	var rayon := 3.0
	var trou := 0.0

	func _peindre() -> void:
		var l := _peinture(rayon)
		(l[1] as ShaderMaterial).set_shader_parameter("trou", trou / rayon)
		_poser_peinture()

	func _poser_peinture() -> void:
		Alerte.placer(_peints[0][0], _peints[0][1], global_position, rayon)

	func dessus(h: Node3D) -> bool:
		var r := (h.global_position - global_position).slide(Vector3.UP).length()
		return r < rayon + 0.2 and r > trou - 0.2


class Onde extends Coup:
	var vitesse := 13.0
	var portee := 26.0
	var r := 0.5
	var _mi: MeshInstance3D
	var _mat: StandardMaterial3D

	func _peindre() -> void:
		haut = 0.75
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 97:
			var a := i * TAU / 96.0
			st.set_color(Color(1, 1, 1, 0.0))
			st.add_vertex(Vector3(cos(a), 1.0, sin(a)))
			st.set_color(Color(1, 1, 1, 1.0))
			st.add_vertex(Vector3(cos(a), 0.0, sin(a)))
		_mi = MeshInstance3D.new()
		_mi.mesh = st.commit()
		_mat = Vfx.mat_lumiere(couleur, 0.95)
		_mat.vertex_color_use_as_albedo = true
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mi.material_override = _mat
		_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_mi)
		_mi.scale = Vector3(r, 1.1, r)
		var l := _peinture(portee)
		(l[1] as ShaderMaterial).set_shader_parameter("k", 1.0)

	func _dist(h: Node3D) -> float:
		return (h.global_position - global_position).slide(Vector3.UP).length()

	func presse(h: Node3D) -> Array:
		var t := (_dist(h) - r) / vitesse
		return [] if _parti or t < 0.0 or t > 1.1 else [1.0 - t / 1.1, t]

	func _physics_process(dt: float) -> void:
		if _perdu():
			return
		var h: Node3D = qui.victime()
		var avant := r
		r += vitesse * dt
		_mi.scale = Vector3(r, 1.1, r)
		var l: Array = _peints[0]
		(l[1] as ShaderMaterial).set_shader_parameter("taille", r)
		(l[1] as ShaderMaterial).set_shader_parameter("trou", maxf(r - 1.3, 0.0) / r)
		Alerte.placer(l[0], l[1], global_position, r)
		if h:
			var t := (_dist(h) - r) / vitesse
			var vif := t > 0.0 and t < Alerte.SIGNAL
			(l[1] as ShaderMaterial).set_shader_parameter("vif", 1.0 if vif else 0.0)
			var x := _dist(h)
			if not _parti and x >= avant - 0.2 and x < r + 0.2:
				_parti = true
				if _haut_de(h) < haut:
					qui.frapper(k, sens(h))
		_mat.albedo_color.a = 0.95 * clampf((portee - r) / 5.0, 0.0, 1.0)
		if r >= portee:
			effacer()


class Balai extends Coup:
	var bras: Array = [24.0, 24.0]         # longueur de chaque bras, répartis autour du centre
	var omega := 1.1                       # rad/s, signé
	var duree := 7.0
	var angle := 0.0
	var creux := 2.0                       # le centre est libre
	var modele := Callable()               # (longueur) -> Node3D couché vers +X ; sinon une barre de lumière
	var suit := false                      # le centre suit le boss
	var _bras: Array[Node3D] = []
	var _repit := 0.0

	func _peindre() -> void:
		haut = 1.0
		for i in bras.size():
			var n: Node3D
			if modele.is_valid():
				n = modele.call(bras[i])
			else:
				var b := BoxMesh.new()
				b.size = Vector3(bras[i] - creux, 0.35, 0.35)
				var mi := MeshInstance3D.new()
				mi.mesh = b
				mi.position.x = creux + b.size.x * 0.5
				mi.material_override = Vfx.mat_lumiere(couleur.lightened(0.4), 1.0)
				n = Node3D.new()
				n.add_child(mi)
			add_child(n)
			_bras.append(n)
			_peinture(bras[i], 0.7)
		_placer()

	func _placer() -> void:
		for i in _bras.size():
			var a := angle + i * TAU / _bras.size()
			_bras[i].rotation.y = -a
			_bras[i].position.y = 0.6 + (1.0 - smoothstep(0.0, delai, _t)) * 5.0
			var d := Vector3(cos(a), 0, sin(a))
			Alerte.placer(_peints[i][0], _peints[i][1], global_position, bras[i], d, 0.7)

	## secondes avant que le bras i passe sur h (l'infini s'il est hors de portée)
	func _avant(i: int, h: Node3D) -> float:
		var e := (h.global_position - global_position).slide(Vector3.UP)
		if e.length() > float(bras[i]) + 0.4 or e.length() < creux:
			return INF
		var a := angle + i * TAU / _bras.size()
		return fposmod((atan2(e.z, e.x) - a) * signf(omega), TAU) / absf(omega)

	func presse(h: Node3D) -> Array:
		if _parti:
			return []
		var t := INF
		for i in _bras.size():
			t = minf(t, _avant(i, h))
		t += maxf(delai - _t, 0.0)
		return [] if t > 1.2 else [1.0 - t / 1.2, t]

	func _physics_process(dt: float) -> void:
		if _perdu():
			return
		if suit:
			global_position = Danger.au_sol(qui.global_position)
		_t += dt
		_repit -= dt
		var h: Node3D = qui.victime()
		if _t > delai and not _parti:
			for i in _bras.size():
				if h and _repit <= 0.0 and _avant(i, h) <= absf(dt) + 0.02 and _haut_de(h) < haut:
					_repit = 0.5
					qui.frapper(k, (h.global_position - global_position).slide(Vector3.UP).normalized().cross(Vector3.UP) * -signf(omega))
			angle += omega * dt
		_placer()
		for i in _peints.size():
			var m: ShaderMaterial = _peints[i][1]
			m.set_shader_parameter("k", minf(_t / delai, 1.0))
			m.set_shader_parameter("vif", 1.0 if h and _t > delai - Alerte.SIGNAL and _avant(i, h) + maxf(delai - _t, 0.0) < Alerte.SIGNAL else 0.0)
		if _t > delai + duree and not _parti:
			_parti = true
			for b in _bras:
				b.visible = false
			effacer()


class Roule extends Coup:
	var d := Vector3.FORWARD
	var longueur := 50.0
	var large := 2.6
	var vitesse := 24.0
	var modele: Node3D                     # une roue posée debout, son axe le long de X
	var rayon := 3.0
	var _fait := false

	func _peindre() -> void:
		haut = rayon * 1.6
		_peinture(longueur, large)
		_poser_peinture()
		if modele:
			add_child(modele)
			modele.position = Vector3(0, rayon, 0)
			modele.rotation.y = atan2(d.x, d.z)

	func _poser_peinture() -> void:
		Alerte.placer(_peints[0][0], _peints[0][1], global_position, longueur, d, large)

	func dessus(h: Node3D) -> bool:
		return absf((h.global_position - global_position).dot(d.cross(Vector3.UP))) < large + 0.3

	func _x() -> float:
		return maxf(_t - delai, 0.0) * vitesse

	func presse(h: Node3D) -> Array:
		if _fait or not dessus(h):
			return []
		var e := (h.global_position - global_position).dot(d) - _x()
		if e < -1.0:
			return []
		var r := maxf(delai - _t, 0.0) + maxf(e - rayon * 0.6, 0.0) / vitesse
		return [clampf(1.0 - r / (delai + longueur / vitesse), 0.0, 1.0), r]

	func _physics_process(dt: float) -> void:
		if _perdu():
			return
		_t += dt
		_suivre(dt)
		var x := _x()
		if modele:
			modele.position = d * x + Vector3.UP * (rayon - (1.0 - smoothstep(0.0, delai * 0.6, _t)) * rayon * 2.0)
			(modele.get_child(0) as Node3D).rotation.x += dt * vitesse / rayon * (1.0 if _t > delai else -0.25)
		var h: Node3D = qui.victime()
		var p := presse(h) if h else []
		var m: ShaderMaterial = _peints[0][1]
		m.set_shader_parameter("k", minf(_t / delai, 1.0))
		m.set_shader_parameter("vif", 1.0 if not p.is_empty() and float(p[1]) < Alerte.SIGNAL else 0.0)
		if h and not _fait and dessus(h) and _t > delai and absf((h.global_position - global_position).dot(d) - x) < rayon * 0.7 and _haut_de(h) < haut:
			_fait = true
			qui.frapper(k, (d + d.cross(Vector3.UP) * signf((h.global_position - global_position).dot(d.cross(Vector3.UP)))).normalized())
		if x > longueur:
			if modele:
				modele.visible = false
			effacer()


## Tout le sol brûle, sauf derrière les abris ([position, rayon]) : l'ombre portée par une lumière au centre
class Fournaise extends Cercle:
	const OMBRE := 9.0                     # longueur de l'ombre
	var abris: Array = []

	func _peindre() -> void:
		super()
		haut = 99.0
		var l := PackedVector3Array()
		for a in abris:
			var p := (a[0] as Vector3) - global_position
			l.append(Vector3(p.x, p.z, float(a[1])))
		l.resize(6)
		var m: ShaderMaterial = _peints[0][1]
		m.set_shader_parameter("abris", l)
		m.set_shader_parameter("n_abris", abris.size())
		m.set_shader_parameter("ombre", OMBRE)

	var toits := Callable()                # vrai s'il y a un toit au-dessus de ce point

	func a_l_abri(p: Vector3) -> bool:
		if toits.is_valid() and toits.call(p):
			return true
		var e := (p - global_position).slide(Vector3.UP)
		for a in abris:
			var c := ((a[0] as Vector3) - global_position).slide(Vector3.UP)
			var u := c.normalized()
			var x := e.dot(u) - c.length()
			if x > 0.0 and x < OMBRE and absf(e.dot(u.cross(Vector3.UP))) < float(a[1]) * (e.dot(u) / c.length()) + 0.15:
				return true
		return false

	func dessus(h: Node3D) -> bool:
		return super(h) and not a_l_abri(h.global_position)
