class_name Danger
extends RefCounted
## Attaques à distance des monstres et des boss, toujours annoncées : zones rouges au sol qui se remplissent
## avant de frapper, projectiles lents, piques qui jaillissent du sol. Un saut ou un dash suffit à les éviter.

const ROUGE := Color(1.0, 0.12, 0.1)

static var relief: GenMonde              # sol du monde ; null dans l'arène (sol plat)
static var tireur: Tir                   # le projectile qui est en train de toucher le héros (la parade nette le renvoie)
static var _pic: Mesh


static var ville := false                # vrai dans la ville du dessous : le sol est celui des rues


static var face := false                 # vrai chez Monsieur Lune


static var suspendu := NAN               # hauteur du sol d'un lieu dans le ciel (Panthéon) : sinon les attaques tomberaient sur la ville, dessous


static func sol(x: float, z: float) -> float:
	if not is_nan(suspendu):
		return suspendu
	if Arene.dedans:
		return Arene.dedans.sol(x, z)
	if face:
		return FaceCachee.sol(x, z)
	if ville:
		return Envers.FOND + Cite.sol_net(x, z)
	return relief.hauteur(x, z) if relief else 0.0


static func au_sol(p: Vector3) -> Vector3:
	return Vector3(p.x, sol(p.x, p.z), p.z)


## Zone annoncée : elle se remplit pendant « delai » puis frappe le héros s'il y est encore (à moins de « haut » du sol)
static func zone(parent: Node, p: Vector3, rayon: float, delai: float, degats: float, joueur: Node3D, fin := Callable(), haut := 1.5, couleur := ROUGE) -> Zone:
	var z := Zone.new()
	z.rayon = rayon
	z.delai = delai
	z.degats = degats
	z.joueur = Reseau.victime(joueur)      # à plusieurs, chacun juge pour son héros
	z.fin = fin
	z.auteur = fin.get_object() if fin.is_valid() else null
	z.haut = haut
	z.couleur = couleur
	parent.add_child(z)
	z.global_position = au_sol(p)
	z.dessiner()
	return z


## La même chose en bande droite : de p, vers d, sur une longueur, large de deux fois « large »
static func bande(parent: Node, p: Vector3, d: Vector3, longueur: float, large: float, delai: float, degats: float, joueur: Node3D, fin := Callable(), haut := 1.5, couleur := ROUGE) -> Bande:
	var z := Bande.new()
	z.d = d.slide(Vector3.UP).normalized()
	z.longueur = longueur
	z.large = large
	z.rayon = longueur
	z.delai = delai
	z.degats = degats
	z.joueur = Reseau.victime(joueur)
	z.fin = fin
	z.auteur = fin.get_object() if fin.is_valid() else null
	z.haut = haut
	z.couleur = couleur
	parent.add_child(z)
	var m := p + z.d * longueur * 0.5        # elle peut partir du vide : la hauteur est celle du sol qu'elle traverse
	z.global_position = Vector3(p.x, maxf(sol(p.x, p.z), sol(m.x, m.z)), p.z)
	z.dessiner()
	return z


## Projectile. o : gravite, rayon, taille, vie, guide (rad/s vers le héros), force, fin (appelée à l'impact avec la position)
static func tir(parent: Node, p: Vector3, v: Vector3, degats: float, joueur: Node3D, couleur: Color, o := {}) -> Tir:
	var t := Tir.new()
	t.v = v
	t.degats = degats
	t.joueur = Reseau.victime(joueur)
	t.but = joueur
	t.couleur = couleur
	for k in o:
		t.set(k, o[k])
	t.auteur = t.fin.get_object() if t.fin.is_valid() else null
	parent.add_child(t)
	t.global_position = p
	return t


## Vitesse à donner pour retomber sur « but » après « t » secondes
static func cloche(p: Vector3, but: Vector3, t: float, g := 18.0) -> Vector3:
	var v := (but - p) / t
	v.y += 0.5 * g * t
	return v


## Des piques jaillissent du sol (racines, glace, os…) puis se rétractent
static func piques(parent: Node, p: Vector3, rayon: float, couleur: Color, n := 7, haut := 1.6, duree := 0.7) -> void:
	if _pic == null:
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = 0.2
		c.height = 1.0
		c.radial_segments = 5
		c.rings = 0
		_pic = c
	var m := StandardMaterial3D.new()
	m.albedo_color = couleur
	m.roughness = 0.7
	for i in n:
		var a := i * TAU / n + randf() * 0.6
		var d := rayon * (0.15 + 0.75 * sqrt(randf())) if i > 0 else 0.0
		var h := haut * randf_range(0.7, 1.25) * (1.3 if i == 0 else 1.0)
		var mi := MeshInstance3D.new()
		mi.mesh = _pic
		mi.material_override = m
		parent.add_child(mi)
		var q := au_sol(p + Vector3(cos(a), 0, sin(a)) * d)
		var b := Basis(Vector3(-sin(a), 0, cos(a)), -0.35 * d / maxf(rayon, 0.1)).scaled_local(Vector3(1.0 + h * 0.25, h, 1.0 + h * 0.25))
		mi.global_transform = Transform3D(b, q + Vector3.DOWN * h * 0.6)
		var tw := mi.create_tween()
		tw.tween_property(mi, "global_position", q + b.y * 0.42, 0.09).set_ease(Tween.EASE_OUT)
		tw.tween_interval(duree + randf() * 0.15)
		tw.tween_property(mi, "global_position", q + Vector3.DOWN * h * 0.7, 0.25)
		tw.tween_callback(mi.queue_free)


static var _halos := {}


static func halo(c: Color) -> StandardMaterial3D:
	c.a = 1.0
	if not _halos.has(c):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_texture = Vfx.tex_doux()
		m.albedo_color = c
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		m.distance_fade_min_distance = 1.5
		m.distance_fade_max_distance = 5.0
		_halos[c] = m
	return _halos[c]


class Zone extends Node3D:
	var rayon := 3.0
	var delai := 0.8
	var degats := 10.0
	var haut := 1.5
	var joueur: Node3D
	var fin: Callable
	var auteur                             # celui qui a annoncé le coup : s'il disparaît, plus de suite à appeler
	var couleur := Danger.ROUGE
	var _t := 0.0
	var _m: ShaderMaterial

	func dessiner() -> void:
		var l := Alerte.peinture(couleur, rayon)
		_m = l[1]
		add_child(l[0])
		Alerte.placer(l[0], _m, global_position, rayon)
		if degats > 0.0:
			add_to_group("menace")

	func origine() -> Vector3:
		return (auteur as Node3D).global_position if is_instance_valid(auteur) and auteur is Node3D else global_position

	func presse(h: Node3D) -> Array:
		if h != joueur or _t >= delai:
			return []
		var e := h.global_position - global_position
		if e.y > haut + 1.0 or e.y < -4.0 or not dessus(e, 0.5):
			return []
		return [_t / delai, delai - _t]

	## e : du centre vers un point
	func dessus(e: Vector3, marge: float) -> bool:
		return Vector2(e.x, e.z).length() < rayon + marge

	func _physics_process(dt: float) -> void:
		_t += dt
		if _t < delai:
			_m.set_shader_parameter("k", _t / delai)
			_m.set_shader_parameter("vif", 1.0 if delai - _t < Alerte.SIGNAL and degats > 0.0 else 0.0)
			return
		set_physics_process(false)
		if is_instance_valid(joueur) and joueur.has_method("subir") and degats > 0.0:
			var e := joueur.global_position - global_position
			var h := joueur.global_position.y - Danger.sol(joueur.global_position.x, joueur.global_position.z)
			e.y = 0.0
			if dessus(e, 0.25) and h < haut:
				joueur.subir(degats, e.normalized() * 6.0 + Vector3.UP * 6.0)
				remove_from_group("menace")
		if is_instance_valid(auteur):
			fin.call(global_position)
		var tw := create_tween()
		tw.tween_method(func(x: float): _m.set_shader_parameter("a", x), 1.0, 0.0, 0.22)
		tw.tween_callback(queue_free)


class Bande extends Zone:
	var d := Vector3.FORWARD
	var longueur := 20.0
	var large := 1.6

	func dessiner() -> void:
		var l := Alerte.peinture(couleur, longueur, large)
		_m = l[1]
		add_child(l[0])
		Alerte.placer(l[0], _m, global_position, longueur, d, large)
		if degats > 0.0:
			add_to_group("menace")

	func dessus(e: Vector3, marge: float) -> bool:
		var a := e.dot(d)
		return a > -marge and a < longueur + marge and absf(e.dot(d.cross(Vector3.UP))) < large + marge


class Tir extends Node3D:
	var v := Vector3.ZERO
	var part := 0.0                        # renvoyé, il enlève en plus cette part de la vie de l'ennemi (les écailles des dragons géants)
	var degats := 5.0
	var joueur: Node3D
	var couleur := Color.WHITE
	var gravite := 0.0
	var rayon := 0.7                       # portée du contact
	var taille := 0.22
	var vie := 5.0
	var guide := 0.0
	var tenace := false                    # il fait demi-tour quand on lui échappe
	var elan: Array = []                   # [point, durée, vitesse, guide] : il va d'abord se poster là, s'y montre, puis part à cette vitesse
	var lien := false                      # un trait de lumière le relie à celui qu'il suit : on voit qu'il suit, et qui
	var _fil: MeshInstance3D
	var _t_elan := 0.0
	var _depart := Vector3.INF
	var but: Node3D                        # celui qu'il suit (à plusieurs, pas forcément notre héros)
	var force := 4.0
	var modele: Node3D                     # sinon une bille lumineuse
	var tourne := 9.0
	var trainee := true
	var fin: Callable
	var auteur
	var coeur := Color(0, 0, 0, 0)         # teinte du centre (sinon : presque blanc)
	var _p := 0.0
	var _retour: Cible                     # renvoyé par une parade nette : il file vers cet ennemi
	var _renvoye := false

	func origine() -> Vector3:
		return global_position

	## Va-t-il toucher ce héros, et dans combien de temps ?
	func presse(h: Node3D) -> Array:
		if h != joueur or degats <= 0.0 or _renvoye or not elan.is_empty():
			return []
		var e := h.global_position + Vector3.UP * 0.9 - global_position
		var vit := v.length()
		if gravite > 0.0:
			e.y = 0.0
			vit = Vector2(v.x, v.z).length()
		if vit < 0.5:
			return []
		var d := Vector3(v.x, 0.0 if gravite > 0.0 else v.y, v.z).normalized()
		var t := maxf(e.length() - rayon, 0.0) / vit
		if t > 1.0 or (e - d * e.dot(d)).length() > rayon + 1.2 or e.dot(d) < 0.0:
			return []
		return [1.0 - t, t]

	## Parade nette : il repart vers celui qui l'a tiré (ou l'ennemi le plus proche de cette direction), deux fois plus fort
	func renvoyer(h: Node3D) -> void:
		_renvoye = true
		joueur = null
		but = null
		gravite = 0.0
		guide = 0.0
		vie = 2.5
		var recul := -v.normalized()
		var note := -1.0
		for n in get_tree().get_nodes_in_group("monstres") + get_tree().get_nodes_in_group("renvoi"):
			var c := n as Cible
			var geant := c is BossGeant
			if c and not c.mort and (geant or c.global_position.distance_to(global_position) < 45.0):
				var e := (c.point_proche(global_position) if geant else c.milieu()) - global_position
				if geant:
					vie = 5.0
					e = e.limit_length(20.0)
				var k := 2.0 if geant else e.normalized().dot(recul) - e.length() * 0.01      # un géant a filé ailleurs entre-temps : elle le retrouve
				if k > note:
					note = k
					_retour = c
		if note < 0.2:
			_retour = null
		v = recul * maxf(v.length() * 1.5, 18.0)
		global_position = h.global_position + Vector3.UP * 1.0 + recul * 0.9

	func _revenir(dt: float) -> void:
		var c: Cible = _retour if is_instance_valid(_retour) and not _retour.mort else null
		if c == null:
			return
		var e := (c.point_proche(global_position) if c is BossGeant else c.milieu()) - global_position
		if c is BossGeant:                      # il file à cent quatre-vingt-dix mètres par seconde : elle va toujours plus vite que lui
			v = v.normalized().lerp(e.normalized(), minf(dt * 14.0, 1.0)).normalized() * minf(v.length() + dt * 500.0, 700.0)
		else:
			v = v.normalized().slerp(e.normalized(), minf(dt * 14.0, 1.0)).normalized() * v.length()
		if e.length() < 1.0 + v.length() * dt or global_position.distance_to(c.point_proche(global_position)) < 0.8:
			if c.has_method("rejouer") and c.call("rejouer", self):
				return                          # il l'a renvoyé à son tour
			c.subir(degats * 2.0 + part * c.pv_max, v.normalized() * 6.0 + Vector3.UP * 2.0, global_position)
			_finir()

	func _ready() -> void:
		add_to_group("menace")
		if modele:
			add_child(modele)
			return
		if Danger.ville:
			# en bas, pas de bille dessinée : un halo de lumière brûlant
			for k in 2:
				var mi := MeshInstance3D.new()
				var q := QuadMesh.new()
				q.size = Vector2.ONE * taille * (3.0 if k == 0 else 8.0)
				mi.mesh = q
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var mat := Danger.halo(couleur.lerp(coeur, 0.6 if coeur.a > 0.0 else 0.0).lightened(0.35) * 3.0 if k == 0 else couleur * 0.9)
				mi.material_override = mat
				add_child(mi)
			return
		for k in 2:
			var mi := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = taille * (1.0 if k == 0 else 1.75)
			s.height = s.radius * 2.0
			s.radial_segments = 10
			s.rings = 5
			mi.mesh = s
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var mat := Vfx.mat_lumiere((coeur if coeur.a > 0.0 else couleur.lightened(0.55)) if k == 0 else couleur, 1.0 if k == 0 else 0.4)
			mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA   # jamais d'écran blanc quand une bille frôle la caméra
			mat.distance_fade_min_distance = 2.5
			mat.distance_fade_max_distance = 7.0
			mi.material_override = mat
			add_child(mi)

	## Il se poste : vite d'abord, puis il s'arrête en l'air, bien en vue, tourné vers sa proie
	func _se_poster(dt: float) -> void:
		if _depart == Vector3.INF:
			_depart = global_position
		_t_elan += dt
		var k := clampf(_t_elan / float(elan[1]), 0.0, 1.0)
		global_position = _depart.lerp(elan[0], 1.0 - pow(1.0 - k, 3.0))
		if modele:
			modele.rotation += Vector3(tourne, tourne * 0.4, 0) * dt * (1.4 - k)
		if k >= 1.0:
			var c := but if is_instance_valid(but) else joueur
			v = ((c.global_position + Vector3.UP * 0.9 - global_position).normalized() if is_instance_valid(c) else Vector3.DOWN) * float(elan[2])
			guide = elan[3]
			elan = []

	func _relier() -> void:
		var c := but if is_instance_valid(but) else null
		if c == null or _renvoye:
			if _fil:
				_fil.visible = false
			return
		if _fil == null:
			_fil = MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = 0.05
			cy.bottom_radius = 0.05
			cy.height = 1.0
			cy.radial_segments = 5
			cy.rings = 0
			_fil.mesh = cy
			_fil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_fil.material_override = Vfx.mat_lumiere(Danger.ROUGE, 0.45)
			_fil.top_level = true
			add_child(_fil)
		var a := c.global_position + Vector3.UP * 1.1
		var d := global_position - a
		var l := maxf(d.length(), 0.1)
		var proche := elan.is_empty() and v.length() > 0.5 and (l - rayon) / v.length() < Alerte.SIGNAL
		_fil.visible = l > rayon
		var gros := 1.0 + (1.2 if proche else 0.35 * sin(vie * 14.0))
		_fil.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d / l)) * Basis.from_scale(Vector3(gros, l, gros)), a + d * 0.5)
		(_fil.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.8, 0.25, 0.8) if proche else Color(Danger.ROUGE, 0.45)

	func _physics_process(dt: float) -> void:
		if lien:
			_relier()
		if not elan.is_empty():
			_se_poster(dt)
			return
		vie -= dt
		var ici := is_instance_valid(joueur)
		var c := joueur.global_position + Vector3.UP * 0.9 if ici else Vector3.INF
		if guide > 0.0 and is_instance_valid(but):
			var d := (but.global_position + Vector3.UP * 0.9 - global_position).normalized()
			var u := v.normalized()
			if tenace or u.dot(d) > -0.2:
				v = u.slerp(d, minf(guide * dt / maxf(u.angle_to(d), 0.01), 1.0)) * v.length()
		v.y -= gravite * dt
		if not _renvoye:
			for r in get_tree().get_nodes_in_group("remparts"):
				if (r as Talents.Rempart).arrete(global_position, global_position + v * dt):
					_finir()
					return
		global_position += (v + Arene.courant()) * dt
		if _renvoye:
			_revenir(dt)
			if not is_physics_processing():
				return
		if modele:
			modele.rotation += Vector3(tourne, tourne * 0.4, 0) * dt
		_p -= dt
		if trainee and _p <= 0.0:
			_p = 0.09
			Vfx.gerbe(get_parent(), global_position, "magie", 3, taille * 0.9, couleur)
		if ici and joueur.has_method("subir") and global_position.distance_to(c) < rayon + 0.35:
			Danger.tireur = self
			joueur.subir(degats, v.normalized() * force + Vector3.UP * force * 0.4)
			Danger.tireur = null
			if not _renvoye:
				_finir()
		elif vie <= 0.0 or _au_sol():
			_finir()

	## Au ras du sol ? Contre un dragon géant, seul compte le sol où l'on se bat : lui aussi est un sol pour le jeu,
	## et il passe sans cesse au-dessus de ses propres tirs. Une écaille renvoyée le suit jusque sous l'île
	func _au_sol() -> bool:
		var s := Danger.sol(global_position.x, global_position.z) + taille * 0.5
		if global_position.y >= s:
			return false
		if not Arene.dedans is ArenaDragon:
			return true
		return not (_renvoye and part > 0.0) and (not is_instance_valid(joueur) or s < joueur.global_position.y + 4.0)

	func _finir() -> void:
		set_physics_process(false)
		Vfx.gerbe(get_parent(), global_position, "magie", 12, taille * 2.5, couleur)
		if is_instance_valid(auteur):
			fin.call(global_position)
		queue_free()
