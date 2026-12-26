class_name Sorts
extends Node3D
## Les sorts de l'arène et leurs effets physiques (Jolt) : explosions qui projettent caisses, tonneaux
## et personnages en ragdoll, éclair en chaîne, pilier de roche, trou noir (vraie gravité ponctuelle),
## pluie de météores et bombe atomique. Plus le niveau est haut, plus c'est puissant, et plus ça coûte.

const MASQUE_TOUT := 1 | 4 | 8 | 16

## id, nom, touche, couleur, niveau de départ, description
const LISTE := [
	{"id": "boule_feu", "nom": "Boule de feu", "couleur": Color(1.0, 0.45, 0.1), "niveau": 4, "desc": "Projectile qui explose et projette tout autour."},
	{"id": "eclair", "nom": "Éclair en chaîne", "couleur": Color(0.55, 0.75, 1.0), "niveau": 4, "desc": "Frappe la cible visée puis saute de victime en victime."},
	{"id": "pilier", "nom": "Pilier de roche", "couleur": Color(0.75, 0.6, 0.4), "niveau": 3, "desc": "Une colonne jaillit du sol et catapulte ce qui est dessus."},
	{"id": "trou_noir", "nom": "Trou noir", "couleur": Color(0.6, 0.3, 1.0), "niveau": 7, "desc": "Gravité ponctuelle : aspire objets et ennemis, puis implose."},
	{"id": "meteores", "nom": "Pluie de météores", "couleur": Color(1.0, 0.3, 0.05), "niveau": 8, "desc": "Des rochers en feu tombent du ciel sur la zone visée."},
	{"id": "bombe", "nom": "Bombe atomique", "couleur": Color(1.0, 0.95, 0.7), "niveau": 10, "desc": "Rase toute l'arène. Coût énorme."},
]

var arene: Node3D            # la scène de l'arène (impact frames, secousse caméra)
var lanceur: Node3D          # le joueur (exclu des explosions de ses propres sorts proches)
var amplifie: Callable       # talents et passifs du héros (Talents.amplifie)
var fantome := false         # sorts d'un autre joueur, rejoués pour l'image : ses dégâts sont comptés chez lui
static var element_courant := ""    # élément actif pendant un coup/sort (faiblesses et résistances des boss)


## Tout ce qu'un sort blesse passe par ici
func toucher(c: Cible, degats: float, impulsion: Vector3, point := Vector3.INF, element := "") -> void:
	if not fantome:
		var prev := element_courant
		if element != "":
			element_courant = element
		c.subir(amplifie.call(c, degats) if amplifie.is_valid() else degats, impulsion, point)
		element_courant = prev



static func mult(niv: int) -> float:
	return 1.0 + 0.3 * (niv - 1)


## La « répartie » : ce que coûte un sort puissant (même règles que la version web).
static func contreparties(niv: int) -> Dictionary:
	return {
		"incantation": 0.25 * (niv - 2) if niv >= 3 else 0.0,
		"surcharge": (niv - 3) * 9.0 if niv >= 4 else 0.0,
		"sang": (niv - 5) * 0.04 if niv >= 6 else 0.0,
		"epuisement": 2.0 + (niv - 8) if niv >= 8 else 0.0,
	}


func lancer(id: String, niv: int, origine: Vector3, dir: Vector3, point: Vector3, collider: Object) -> void:
	var k := mult(niv)
	match id:
		"boule_feu":
			_projectile(origine, dir * 30.0, 0.32 * sqrt(k), Color(1.0, 0.45, 0.1), 0.0,
				func(p: Vector3): explosion(p, 3.0 + 0.35 * niv, 9.0 * k, 22.0 * k, Color(1.0, 0.45, 0.1)))
		"eclair":
			_eclair(origine, point, collider, niv, k)
		"pilier":
			_pilier(point, niv, k)
		"trou_noir":
			_trou_noir(point + Vector3.UP * 2.6, niv, k)
		"meteores":
			_meteores(point, niv, k)
		"bombe":
			_bombe(point, k)


# ---------------------------------------------------------------- explosion physique

## Projette tout ce qui est dans le rayon : objets (Jolt), personnages (ragdoll), vitres (cassent).
func explosion(pos: Vector3, rayon: float, force: float, degats: float, couleur: Color, gros := false) -> void:
	Vfx.boule(self, pos, couleur, rayon * 0.55, 0.4)
	Vfx.gerbe(self, pos, "boule", 50, rayon * 0.35, couleur)
	Vfx.gerbe(self, pos, "fumee", 24, rayon * 0.3)
	Vfx.gerbe(self, pos, "etincelles", 60, rayon * 0.4)
	Vfx.flash(self, pos + Vector3.UP, couleur, 12.0, rayon * 4.0, 0.6)
	Vfx.onde(self, pos + Vector3.UP * 0.15, couleur, rayon * 1.3, 0.45)
	Distorsion.choc(self, pos, rayon, 1.0 if gros else clampf((force - 10.0) / 30.0, 0.0, 0.8))
	souffle(pos, rayon, force, degats, gros)


## La partie physique d'une explosion, sans visuel : projette, blesse, casse. Rend le total des dégâts infligés.
## leve : part du souffle vers le haut (0,55 par défaut) ; ami_epargne : le lanceur n'est pas touché.
func souffle(pos: Vector3, rayon: float, force: float, degats: float, gros := false, leve := 0.55, ami_epargne := false) -> float:
	var touches := 0
	var total := 0.0
	for c in dans_sphere(pos, rayon):
		var d: Vector3 = (c as Cible).point_proche(pos) - pos if c is Cible else c.global_position - pos
		var dist := d.length()
		var chute := clampf(1.0 - dist / rayon, 0.15, 1.0)
		var dirn := (d.normalized() + Vector3.UP * leve).normalized() if force >= 0.0 else (-d.normalized() + Vector3.UP * leve).normalized()
		var f := absf(force)
		if c is Cible:
			toucher(c, degats * chute, dirn * f * chute, pos)
			touches += 1
			total += degats * chute
		elif c is RigidBody3D:
			var rb := c as RigidBody3D
			if rb.has_method("casser"):
				rb.casser(pos, f * chute)
			elif rb.has_meta("explosif") and not rb.has_meta("parti"):
				# tonneau explosif : il saute à son tour, juste après (réaction en chaîne)
				rb.set_meta("parti", true)
				rb.apply_central_impulse(dirn * f * chute * rb.mass * 0.5)
				get_tree().create_timer(0.15 + randf() * 0.1).timeout.connect(func():
					if is_instance_valid(rb):
						var p := rb.global_position
						rb.queue_free()
						explosion(p, 4.5, 11.0, 30.0, Color(1.0, 0.5, 0.1)))
			else:
				rb.apply_impulse(dirn * f * chute * rb.mass, (pos - rb.global_position) * 0.15)
				rb.apply_torque_impulse(Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * rb.mass * f * 0.06)
		elif c == lanceur and not ami_epargne and lanceur.has_method("subir") and dist < rayon * 0.6:
			lanceur.subir(degats * chute * 0.25, dirn * f * chute * 0.5)
	if arene:
		arene.secousse(clampf(absf(force) * 0.02, 0.05, 1.0), pos)
		if touches > 0 and (absf(force) > 14.0 or gros):
			arene.impact(pos, 2 if gros else 1)
	return total


## Relief du monde : dans l'arène le sol est à 0, dans le monde du dessus il monte et il descend.
## « releve » : hauteur des mottes d'herbe au-dessus du sol physique (les cercles de runes passent au-dessus)
var releve := 0.0


func _rayon_sol(p: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 5.0, p + Vector3.DOWN * 60.0, 1)
	return get_world_3d().direct_space_state.intersect_ray(q)


## Le point au sol, à la verticale de p
func sol(p: Vector3) -> Vector3:
	var h := _rayon_sol(p)
	return h.position if not h.is_empty() else p


func normale(p: Vector3) -> Vector3:
	var h := _rayon_sol(p)
	return h.normal if not h.is_empty() and (h.normal as Vector3).y > 0.5 else Vector3.UP


## Tout ce qui touche une sphère (les os de ragdoll sont ramenés à leur personnage, sans doublons).
func dans_sphere(pos: Vector3, rayon: float) -> Array:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = rayon
	q.shape = s
	q.transform = Transform3D(Basis(), pos)
	q.collision_mask = MASQUE_TOUT | 2
	var vus := {}
	var res := []
	for h in get_world_3d().direct_space_state.intersect_shape(q, 128):
		var c: Object = h.collider
		if c is PhysicalBone3D or c is AnimatableBody3D or (c is StaticBody3D and c.has_meta("relief")):
			c = Cible.de(c)                # un os ou un anneau de boss : ramené à son propriétaire
		if c == null or vus.has(c.get_instance_id()):
			continue
		if c is StaticBody3D:
			continue
		vus[c.get_instance_id()] = true
		res.append(c)
	return res


# ---------------------------------------------------------------- puits de gravité

## Gravité qui grandit de façon exponentielle en approchant du centre :
## g(d) = g_bord · exp((R − d) / λ), avec λ choisi pour atteindre g_max au centre.
## Tire objets, ragdolls, personnages (et le joueur, sauf si c'est son sort).
class Puits extends Node3D:
	var fantome := false
	var sorts: Sorts
	var rayon := 6.0
	var g_bord := 2.0
	var g_max := 40.0
	var vie := 3.0
	var suivi: Node3D
	var epargne: Node3D
	var _montee := 0.0

	func g(d: float) -> float:
		var lam := rayon / maxf(log(g_max / maxf(g_bord, 0.01)), 0.1)
		return minf(g_bord * exp((rayon - d) / lam), g_max)

	func _physics_process(dt: float) -> void:
		vie -= dt
		if vie <= 0.0 or (suivi != null and not is_instance_valid(suivi)):
			queue_free()
			return
		if suivi:
			global_position = suivi.global_position
		_montee = minf(_montee + dt / 0.3, 1.0)
		var c := global_position
		for o in sorts.dans_sphere(c, rayon):
			if o == epargne:
				continue
			var p: Vector3 = (o as Node3D).global_position
			if o is Cible and (o as Cible).ragdoll.actif:
				p = (o as Cible).ragdoll.centre()
			var v := c - p
			var d := maxf(v.length(), 0.25)
			var dir := v / d
			var a := g(d) * _montee
			if o is RigidBody3D:
				var rb := o as RigidBody3D
				rb.sleeping = false
				rb.apply_central_force(dir * a * rb.mass)
				if d < rayon * 0.12:
					rb.linear_velocity *= 0.9          # capturé au cœur : il ne repart pas en fronde
			elif o is Cible:
				var ci := o as Cible
				if ci.ragdoll.actif:
					ci.ragdoll.pousser(dir * a * dt)
					ci._t_ragdoll = maxf(ci._t_ragdoll, 1.0)
				else:
					# traction continue (même loi) : au bord on s'échappe en courant, près du cœur on n'y arrive plus
					ci.attirer(dir * a * dt * 1.6)
					if a > 14.0 and not fantome:
						ci.subir(0.0, dir * minf(a * 0.3, 9.0) + Vector3.UP * 2.0, p)
			elif o.has_method("attirer") and not fantome:
				# joueurs : vitesse de traction ≈ 0,13 × g (0,4 m/s au bord, 8 m/s au cœur ; course = 6,4 m/s)
				o.attirer(dir * a * dt * 1.6)


func puits(centre: Vector3, rayon_: float, g_bord: float, g_max: float, duree: float, suivi: Node3D = null, epargne := true) -> Puits:
	var p := Puits.new()
	p.fantome = fantome
	p.sorts = self
	p.rayon = rayon_
	p.g_bord = g_bord
	p.g_max = g_max
	p.vie = duree
	p.suivi = suivi
	p.epargne = lanceur if epargne else null
	add_child(p)
	p.global_position = centre
	return p


# ---------------------------------------------------------------- projectiles

class Projectile extends Node3D:
	var vitesse := Vector3.ZERO
	var gravite := 0.0
	var vie := 5.0
	var exclu: Array[RID] = []
	var sur_impact: Callable
	var but: Cible                         # la créature qu'il poursuit
	var virage := 7.0                      # à quelle vitesse il tourne vers elle (rad/s)
	var _loin := false

	## Face à un géant lointain : il va plus vite que lui, et s'infléchit s'il a été tiré à peu près dans sa direction
	func _allonger(e: float) -> void:
		_loin = true
		var g := Arene.geant()
		if e <= 1.0 or g == null or vitesse.length() < 5.0:
			return
		vitesse *= clampf(260.0 / vitesse.length(), 1.0, 9.0)
		gravite = 0.0
		vie = maxf(vie, 1.6)
		var d := vitesse.normalized()
		var p := g.point_proche(global_position + d * 75.0)
		if (p - global_position).normalized().dot(d) > 0.9:
			but = g
			virage = 6.0

	func _physics_process(dt: float) -> void:
		if not _loin:
			_allonger(Arene.porte_loin())
		vitesse.y -= gravite * dt
		if but != null and is_instance_valid(but) and not but.mort:
			var l := vitesse.length()
			var u := vitesse / maxf(l, 0.01)
			var d := ((but.point_proche(global_position) if but is Boss else but.milieu()) - global_position).normalized()
			if u.dot(d) > -0.4:                # dépassée : il ne fait pas demi-tour
				vitesse = u.slerp(d, minf(virage * dt / maxf(u.angle_to(d), 0.01), 1.0)).normalized() * l
		var a := global_position
		var b := a + vitesse * dt
		var q := PhysicsRayQueryParameters3D.create(a, b, Sorts.MASQUE_TOUT, exclu)
		var h := get_world_3d().direct_space_state.intersect_ray(q)
		vie -= dt
		if not h.is_empty() or vie <= 0.0:
			var p: Vector3 = h.position if not h.is_empty() else b
			sur_impact.call(p)
			queue_free()
			return
		global_position = b
		if vitesse.length() > 0.1:
			look_at(b + vitesse, Vector3.UP if absf(vitesse.normalized().y) < 0.99 else Vector3.FORWARD)


func _projectile(pos: Vector3, v: Vector3, rayon: float, couleur: Color, gravite: float, sur_impact: Callable) -> Projectile:
	var p := Projectile.new()
	p.vitesse = v
	p.gravite = gravite
	p.sur_impact = sur_impact
	if lanceur is CollisionObject3D:
		p.exclu = [(lanceur as CollisionObject3D).get_rid()]
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = rayon
	s.height = rayon * 2.0
	m.mesh = s
	m.material_override = Vfx.mat_lumiere(Color(couleur.r * 5.0, couleur.g * 4.0, couleur.b * 3.0))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(m)
	var l := OmniLight3D.new()
	l.light_color = couleur
	l.light_energy = 3.0
	l.omni_range = 6.0
	p.add_child(l)
	add_child(p)
	p.global_position = pos
	Vfx.feu_continu(p, rayon * 3.0, couleur)
	return p


# ---------------------------------------------------------------- éclair en chaîne

func _eclair(origine: Vector3, point: Vector3, collider: Object, niv: int, k: float) -> void:
	var col := Color(0.55, 0.75, 1.0)
	var deja := {}
	var depuis := origine
	var cible: Cible = _cible_de(collider)
	if cible == null:
		cible = _pres_du_rayon(origine, point, 2.2)
	if cible == null:
		cible = _plus_proche(point, 3.5, deja)
	if cible == null:
		Vfx.eclair(self, origine, point, col, 0.07, 0.3)
		Vfx.gerbe(self, point, "etincelles", 30, 1.0, col)
		Vfx.flash(self, point, col, 6.0, 10.0, 0.25)
		for c in dans_sphere(point, 1.5):
			if c is RigidBody3D:
				(c as RigidBody3D).apply_central_impulse(((c as Node3D).global_position - origine).normalized() * 4.0 * k * (c as RigidBody3D).mass)
		return
	var sauts := 2 + niv / 2
	for i in sauts:
		if cible == null:
			break
		deja[cible.get_instance_id()] = true
		var vise := cible.global_position + Vector3.UP * 1.2
		if cible.ragdoll.actif:
			vise = cible.ragdoll.centre()
		Vfx.eclair(self, depuis, vise, col, 0.09 if i == 0 else 0.06, 0.35)
		Vfx.eclair(self, depuis, vise, Color(0.9, 0.95, 1.0), 0.03, 0.2)
		Vfx.gerbe(self, vise, "etincelles", 40, 1.2, col)
		Vfx.flash(self, vise, col, 8.0, 12.0, 0.3)
		var dirn := (vise - depuis).normalized()
		var plat := Vector3(dirn.x, 0, dirn.z).normalized()
		toucher(cible, 16.0 * k, (plat * 3.5 + Vector3.UP * 2.5) * (0.8 + 0.05 * niv), vise)
		depuis = vise
		cible = _plus_proche(vise, 9.0, deja)
	if arene and niv >= 6:
		arene.impact(depuis, 1)


func _cible_de(o: Object) -> Cible:
	return Cible.de(o)


## aide à la visée : le personnage le plus proche de la ligne de tir (à moins de max_d mètres d'elle)
func _pres_du_rayon(a: Vector3, b: Vector3, max_d: float) -> Cible:
	var best: Cible = null
	var bd := max_d
	var ab := b - a
	var l := ab.length()
	if l < 0.01:
		return null
	var u := ab / l
	for c in get_tree().get_nodes_in_group("cibles"):
		var ci := c as Cible
		if ci.mort:
			continue
		var p := ci.point_proche(a + u * clampf((ci.global_position - a).dot(u), 0.0, l)) + (Vector3.ZERO if ci is Boss else Vector3.UP)
		var t := (p - a).dot(u)
		if t < 0.0 or t > l + 3.0:
			continue
		var d := (a + u * t).distance_to(p)
		if d < bd:
			bd = d
			best = ci
	return best


func _plus_proche(p: Vector3, max_d: float, deja: Dictionary) -> Cible:
	var best: Cible = null
	var bd := max_d
	for c in get_tree().get_nodes_in_group("cibles"):
		var ci := c as Cible
		if deja.has(ci.get_instance_id()) or ci.mort:
			continue
		if ci is BossGeant and (ci as BossGeant).bouclier and (ci as BossGeant).porte_h:
			continue                       # sous nos pieds, mais protégé : ce sont ses verrous qu'il faut chercher
		var d := ci.point_proche(p).distance_to(p)
		if d < bd:
			bd = d
			best = ci
	return best


# ---------------------------------------------------------------- pilier de roche

func _pilier(point: Vector3, niv: int, k: float) -> void:
	var haut := 2.5 + 0.5 * niv
	var larg := 1.4 + 0.08 * niv
	var corps := AnimatableBody3D.new()
	corps.sync_to_physics = true
	corps.collision_layer = 1
	var forme := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(larg, haut, larg)
	forme.shape = bs
	forme.position.y = haut * 0.5
	corps.add_child(forme)
	var m := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = larg * 0.5
	cm.bottom_radius = larg * 0.62
	cm.height = haut
	cm.radial_segments = 7
	cm.rings = 3
	m.mesh = cm
	m.position.y = haut * 0.5
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/textures/terrain/rock_alb_h.webp")
	mat.normal_enabled = true
	mat.normal_texture = load("res://assets/textures/terrain/rock_nrm_r.webp")
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE * 0.5
	mat.roughness = 0.95
	m.material_override = mat
	corps.add_child(m)
	add_child(corps)
	corps.global_position = point - Vector3.UP * haut
	Vfx.gerbe(self, point, "poussiere", 50, 1.5 + 0.1 * niv)
	Vfx.onde(self, point + Vector3.UP * 0.1, Color(0.7, 0.55, 0.35), 4.0, 0.4)
	# tout ce qui est au-dessus est catapulté
	for c in dans_sphere(point + Vector3.UP * 0.8, larg * 0.9 + 0.6):
		var dirn := Vector3.UP + ((c as Node3D).global_position - point) * Vector3(0.15, 0, 0.15)
		if c is Cible:
			toucher(c, 10.0 * k, dirn * (7.0 + 1.1 * niv), point)
		elif c is RigidBody3D:
			(c as RigidBody3D).apply_central_impulse(dirn * (7.0 + 1.1 * niv) * (c as RigidBody3D).mass)
	var tw := corps.create_tween()
	tw.tween_property(corps, "global_position", point - Vector3.UP * 0.15, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(6.0 + 0.3 * niv)
	tw.tween_property(corps, "global_position", point - Vector3.UP * (haut + 0.2), 1.2).set_ease(Tween.EASE_IN)
	tw.tween_callback(corps.queue_free)
	if arene:
		arene.secousse(0.25, point)
	Distorsion.choc(self, point, 2.5, 0.5)


# ---------------------------------------------------------------- trou noir

func _trou_noir(centre: Vector3, niv: int, k: float) -> void:
	var portee := 7.0 + 0.8 * niv
	var duree := 3.0 + 0.3 * niv
	var racine := Node3D.new()
	add_child(racine)
	racine.global_position = centre
	puits(centre, portee, 3.0, 60.0 * sqrt(k), duree, racine, false)   # attire tout le monde, lanceur compris
	# vraie lentille gravitationnelle : l'arène se courbe autour du trou noir comme autour d'un astre
	Distorsion.lentille(centre, portee * 0.9, (1.3 + 0.08 * niv) * 1.15, duree + 0.3, racine, 0.6, true)
	# vraie gravité ponctuelle Jolt : les objets et les os de ragdoll tombent vers le centre
	var zone := Area3D.new()
	zone.collision_layer = 0
	zone.collision_mask = 8 | 16
	# l'Area3D ne garde qu'un léger freinage ; l'attraction, exponentielle vers le centre, vient du puits
	zone.linear_damp_space_override = Area3D.SPACE_OVERRIDE_COMBINE
	zone.linear_damp = 0.8
	var zf := CollisionShape3D.new()
	var zs := SphereShape3D.new()
	zs.radius = portee
	zf.shape = zs
	zone.add_child(zf)
	racine.add_child(zone)
	# cœur + lentille gravitationnelle
	var lentille := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	lentille.mesh = sm
	var lm := ShaderMaterial.new()
	lm.shader = load("res://shaders/trou_noir.gdshader")
	lentille.material_override = lm
	lentille.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	racine.add_child(lentille)
	var noyau := MeshInstance3D.new()
	var nm := SphereMesh.new()
	nm.radius = 0.55
	nm.height = 1.1
	noyau.mesh = nm
	var nmat := StandardMaterial3D.new()
	nmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nmat.albedo_color = Color(0, 0, 0, 1)
	# dessiné après les particules et le disque : rien de lumineux ne passe devant l'horizon des événements
	nmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	nmat.render_priority = 20
	noyau.material_override = nmat
	noyau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lentille.add_child(noyau)
	# disque d'accrétion incliné
	var disque := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1, 1)
	disque.mesh = pm
	var dm := ShaderMaterial.new()
	dm.shader = load("res://shaders/disque.gdshader")
	disque.material_override = dm
	disque.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disque.rotation = Vector3(0.38, 0, 0.18)
	racine.add_child(disque)
	var lum := OmniLight3D.new()
	lum.light_color = Color(0.65, 0.35, 1.0)
	lum.light_energy = 0.0
	lum.omni_range = portee * 1.6
	racine.add_child(lum)
	# particules aspirées en spirale
	var p := GPUParticles3D.new()
	var ppm := ParticleProcessMaterial.new()
	ppm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE_SURFACE
	ppm.emission_sphere_radius = portee * 0.7
	ppm.radial_accel_min = -12.0
	ppm.radial_accel_max = -7.0
	ppm.tangential_accel_min = 10.0
	ppm.tangential_accel_max = 16.0
	ppm.gravity = Vector3.ZERO
	ppm.spread = 180.0
	ppm.initial_velocity_min = 0.0
	ppm.initial_velocity_max = 1.0
	var g := Gradient.new()
	g.set_color(0, Color(0.6, 0.35, 1.4, 0.0))
	g.add_point(0.25, Color(1.4, 0.7, 2.6, 1.0))
	g.add_point(0.6, Color(2.4, 1.2, 1.2, 0.0))
	g.set_color(g.get_point_count() - 1, Color(0, 0, 0, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	ppm.color_ramp = gt
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.22
	quad.material = Vfx.mat_particule(true)
	p.process_material = ppm
	p.draw_pass_1 = quad
	p.amount = 400
	p.lifetime = 1.4
	p.local_coords = true
	p.visibility_aabb = AABB(Vector3.ONE * -portee, Vector3.ONE * portee * 2.0)
	racine.add_child(p)
	# apparition
	lentille.scale = Vector3.ONE * 0.05
	disque.scale = Vector3.ONE * 0.05
	var tw := racine.create_tween().set_parallel(true)
	tw.tween_property(lentille, "scale", Vector3.ONE * (1.3 + 0.08 * niv), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(disque, "scale", Vector3.ONE * (7.0 + 0.4 * niv), 0.7).set_ease(Tween.EASE_OUT)
	tw.tween_property(lum, "light_energy", 5.0, 0.5)
	# aspiration des personnages : ils décollent en ragdoll vers le centre
	var temps := {"t": 0.0}
	var tick := Timer.new()
	tick.wait_time = 0.2
	tick.autostart = true
	racine.add_child(tick)
	tick.timeout.connect(func():
		temps.t += 0.2
		disque.rotate_object_local(Vector3.UP, 0.0)
		centre = racine.global_position
		for c in dans_sphere(centre, portee):
			var d: Vector3 = centre - (c as Node3D).global_position
			var dist := maxf(d.length(), 0.5)
			if c is Cible:
				var ci := c as Cible
				var pres := ci.milieu()
				d = centre - pres
				dist = maxf(d.length(), 0.5)
				# l'attraction vient du puits ; ici seulement les dégâts
				if dist < 2.5:
					toucher(ci, 4.0 * k, d / dist * 1.6, pres)
				elif int(roundf(temps.t * 5.0)) % 3 == 0:
					# plus loin, la marée gravitationnelle les ronge, de plus en plus fort près du centre
					toucher(ci, lerpf(9.0, 3.0, clampf(dist / portee, 0.0, 1.0)) * k, Vector3.ZERO, pres)
			elif c == lanceur and dist < 2.5 and lanceur.has_method("subir"):
				lanceur.subir(2.5 * k, Vector3.ZERO, true)
			)
	get_tree().create_timer(duree).timeout.connect(func():
		# implosion puis souffle
		var t2 := racine.create_tween().set_parallel(true)
		t2.tween_property(lentille, "scale", Vector3.ONE * 0.05, 0.25).set_ease(Tween.EASE_IN)
		t2.tween_property(disque, "scale", Vector3.ONE * 0.05, 0.25).set_ease(Tween.EASE_IN)
		t2.chain().tween_callback(func():
			centre = racine.global_position
			zone.monitoring = false
			zone.gravity_space_override = Area3D.SPACE_OVERRIDE_DISABLED
			explosion(centre, portee * 0.8, 16.0 * sqrt(k), 40.0 * k, Color(0.7, 0.4, 1.0), true)
			racine.queue_free()))


# ---------------------------------------------------------------- pluie de météores

func _meteores(point: Vector3, niv: int, k: float, o: Magie.Ancre = null) -> void:
	var n := 4 + niv
	for i in n:
		get_tree().create_timer(0.18 * i + randf() * 0.1).timeout.connect(func():
			var vise := o != null and is_instance_valid(o) and i % 3 == 0      # un sur trois tombe droit sur la proie
			var cible := (o.p if o != null and is_instance_valid(o) else point) + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * (0.6 if vise else 5.0 + 0.4 * niv)
			var depart := cible + Vector3(randf_range(-8, -4), 38.0, randf_range(-6, 6))
			var v := (cible - depart).normalized() * 40.0
			_projectile(depart, v, 0.7 + randf() * 0.4, Color(1.0, 0.35, 0.05), 0.0,
				func(p: Vector3):
					explosion(p, 3.5 + 0.2 * niv, 10.0 * sqrt(k) * 1.6, 18.0 * k, Color(1.0, 0.4, 0.08))
					Vfx.gerbe(self, p, "poussiere", 30, 2.0)))


# ---------------------------------------------------------------- bombe atomique

func _bombe(point: Vector3, k: float) -> void:
	var col := Color(1.0, 0.85, 0.55)
	# l'incantation est déjà passée : la bombe tombe en 0.8 s
	var obus := _projectile(point + Vector3.UP * 45.0, Vector3.DOWN * 55.0, 0.6, Color(1, 0.2, 0.1), 0.0, func(p: Vector3):
		Vfx.flash(self, p + Vector3.UP * 6.0, Color(1, 0.75, 0.5), 9.0, 110.0, 2.0)
		Vfx.boule(self, p + Vector3.UP * 3.0, Color(1.0, 0.7, 0.4), 12.0, 0.8)
		Vfx.boule(self, p + Vector3.UP * 3.0, Color(0.8, 0.3, 0.06), 9.0, 1.6)
		Vfx.onde(self, p + Vector3.UP * 0.3, Color(1.0, 0.8, 0.5), 70.0, 1.4)
		Vfx.onde(self, p + Vector3.UP * 0.3, Color(1.0, 0.4, 0.1), 45.0, 2.0)
		_champignon(p)
		Distorsion.anneau_sol(self, p, 40.0, 1.4, 0.08)
		Distorsion.lentille(p + Vector3.UP * 4.0, 30.0, 3.2, 0.7, null, 0.05)
		Distorsion.onde(p + Vector3.UP * 3.0, 45.0, 1.3, 1.1)
		explosion(p, 34.0, 26.0 * sqrt(k), 300.0, Color(1.0, 0.7, 0.3), true)
		if arene:
			arene.bombe_explosee.emit()
			arene.flash_ecran(0.45)
			arene.secousse(1.0, p))
	obus.get_child(0).scale = Vector3(1, 1, 2.2)


func _champignon(p: Vector3) -> void:
	# boule de feu qui monte en se refroidissant (chapeau), anneau qui roule dessous, pied de fumée
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/champignon.gdshader")
	var nt := NoiseTexture2D.new()
	nt.seamless = true
	nt.width = 256
	nt.height = 256
	var fn := FastNoiseLite.new()
	fn.frequency = 0.012
	fn.fractal_octaves = 3
	nt.noise = fn
	mat.set_shader_parameter("bruit", nt)
	var racine := Node3D.new()
	add_child(racine)
	racine.global_position = p
	var chapeau := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radial_segments = 96
	sm.rings = 48
	chapeau.mesh = sm
	chapeau.material_override = mat
	chapeau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	racine.add_child(chapeau)
	var anneau := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.55
	tm.outer_radius = 1.0
	tm.rings = 64
	tm.ring_segments = 24
	anneau.mesh = tm
	anneau.material_override = mat
	anneau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	racine.add_child(anneau)
	var pied := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.55
	cm.bottom_radius = 1.0
	cm.height = 1.0
	cm.radial_segments = 48
	cm.rings = 8
	pied.mesh = cm
	pied.material_override = mat
	pied.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	racine.add_child(pied)
	var lum := OmniLight3D.new()
	lum.light_color = Color(1.0, 0.55, 0.2)
	lum.light_energy = 14.0
	lum.omni_range = 90.0
	racine.add_child(lum)
	var etat := {"t": 0.0}
	var maj := func(t: float):
		var e := clampf(t / 4.5, 0.0, 1.0)
		var e2 := 1.0 - pow(1.0 - e, 2.0)
		var h := lerpf(3.0, 30.0, e2)
		var r := lerpf(5.0, 13.0, e2)
		chapeau.position.y = h
		chapeau.scale = Vector3(r, r * lerpf(1.0, 0.62, e2), r)
		anneau.position.y = h - r * 0.35
		anneau.scale = Vector3(r * 1.05, r * 0.7, r * 1.05)
		anneau.rotation.y = t * 0.3
		var haut := maxf(h - r * 0.5, 0.5)
		pied.position.y = haut * 0.5
		pied.scale = Vector3(lerpf(2.5, 3.6, e2), haut, lerpf(2.5, 3.6, e2))
		mat.set_shader_parameter("chaleur", clampf(1.0 - t / 3.8, 0.1, 1.0))
		lum.position.y = h
		lum.light_energy = 14.0 * clampf(1.0 - t / 5.0, 0.0, 1.0)
	maj.call(0.0)
	var tw := racine.create_tween()
	tw.tween_method(maj, 0.0, 12.0, 12.0)
	tw.tween_property(racine, "scale", Vector3(1.0, 0.01, 1.0), 1.5).set_ease(Tween.EASE_IN)
	tw.tween_callback(racine.queue_free)
	# fumée et braises autour
	var g := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = 6.0
	pm.emission_ring_inner_radius = 2.0
	pm.emission_ring_height = 1.0
	pm.direction = Vector3(0, 0.3, 0)
	pm.spread = 90.0
	pm.initial_velocity_min = 8.0
	pm.initial_velocity_max = 16.0
	pm.gravity = Vector3(0, 0.6, 0)
	pm.damping_min = 2.0
	pm.damping_max = 3.0
	pm.scale_min = 2.0
	pm.scale_max = 4.0
	var gr := Gradient.new()
	gr.set_color(0, Color(1.8, 0.9, 0.4, 0.9))
	gr.add_point(0.3, Color(0.45, 0.35, 0.3, 0.8))
	gr.set_color(gr.get_point_count() - 1, Color(0.35, 0.32, 0.3, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	pm.color_ramp = gt
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 3.0
	quad.material = Vfx.mat_particule(false)
	g.process_material = pm
	g.draw_pass_1 = quad
	g.amount = 300
	g.lifetime = 4.0
	g.one_shot = true
	g.explosiveness = 0.8
	g.local_coords = false
	g.visibility_aabb = AABB(Vector3(-80, -10, -80), Vector3(160, 60, 160))
	add_child(g)
	g.global_position = p + Vector3.UP
	g.emitting = true
	get_tree().create_timer(6.0).timeout.connect(g.queue_free)
