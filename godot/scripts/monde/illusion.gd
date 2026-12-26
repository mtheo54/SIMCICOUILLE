class_name Illusion
extends Node
## La victoire sur Monsieur Soleil… telle que la Nuit blanche la montre. On rentre au village, tout le monde est content, on marche
## librement ; puis les confettis s'arrêtent en l'air, les gens aussi, et quelqu'un se tient derrière nous. Ensuite : ArenaNuit.
## Qui quitte le jeu à ce moment-là retrouve la déchirure au cadran (Cadran).

const COULEURS := [Color(1.0, 0.8, 0.16), Color(1.0, 0.25, 0.35), Color(0.2, 0.75, 1.0), Color(0.4, 0.9, 0.35), Color(0.75, 0.4, 1.0)]

static var en_cours := false

var monde: Node
var _papiers: Array = []
var _geles: Array = []


static func jouer(m: Node) -> void:
	if en_cours or m.trame.jour or Reseau.actif:
		return
	var i := Illusion.new()
	i.monde = m
	m.add_child(i)
	i._scene()


func _exit_tree() -> void:
	en_cours = false


## Des bouts de papier qui tombent autour du héros pendant « duree » secondes
static func confettis(parent: Node, h: Node3D, duree: float) -> Array:
	var l: Array = []
	for c: Color in COULEURS:
		var g := GPUParticles3D.new()
		g.amount = 90
		g.lifetime = 5.0
		g.preprocess = 1.2
		g.local_coords = false
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(13, 1, 13)
		pm.direction = Vector3.DOWN
		pm.spread = 40.0
		pm.initial_velocity_min = 0.6
		pm.initial_velocity_max = 1.8
		pm.gravity = Vector3(0, -1.6, 0)
		pm.damping_min = 0.4
		pm.damping_max = 0.8
		pm.angle_min = -180.0
		pm.angle_max = 180.0
		pm.angular_velocity_min = -220.0
		pm.angular_velocity_max = 220.0
		pm.turbulence_enabled = true
		pm.turbulence_influence_max = 0.12
		g.process_material = pm
		var q := QuadMesh.new()
		q.size = Vector2(0.13, 0.2)
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		q.material = m
		g.draw_pass_1 = q
		g.visibility_aabb = AABB(Vector3(-25, -20, -25), Vector3(50, 40, 50))
		parent.add_child(g)
		g.global_position = h.global_position + Vector3.UP * 8.0
		l.append(g)
	if duree > 0.0:
		parent.get_tree().create_timer(duree).timeout.connect(func() -> void:
			for g in l:
				if is_instance_valid(g):
					g.queue_free())
	return l


## Attend « t » secondes de jeu tranquille (ni menu, ni dialogue, ni trajet)
func _calme(t: float) -> bool:
	while t > 0.0:
		await get_tree().process_frame
		if not is_inside_tree() or monde.trame.jour:
			return false
		for g in _papiers:                     # ils suivent un peu le héros
			if is_instance_valid(g):
				(g as Node3D).global_position = monde.heros.global_position + Vector3.UP * 8.0
		if not (monde.ecran_ouvert() or monde.envers.occupe or monde.heros.fige or get_tree().paused or Arene.dedans):
			t -= get_process_delta_time()
	return true


func _scene() -> void:
	en_cours = true
	var h: Heros = monde.heros
	if not await _calme(0.3):
		return
	monde.ecran.hitstop(0.2)
	monde.ecran.flash_ecran(0.5)
	Bruits.jouer(monde.heros, "victoire", monde.heros.global_position, 1.0, 2.0)
	monde.interface.annoncer("BOSS VAINCU", Color(1.0, 0.8, 0.3), "MONSIEUR SOLEIL")
	Bruits.jouer(h, "niveau", h.global_position, 1.0, 6.0)
	Bruits.jouer(h, "maracas", h.global_position, 1.0, 4.0)
	_papiers = confettis(monde, h, 0.0)
	if not await _calme(4.5):
		return _ranger()
	monde.ecran.message("Tu as réussi. Il ne reste plus personne à battre.", Color(1.0, 0.85, 0.35))
	if not await _calme(5.0):
		return _ranger()
	monde.ecran.message("Cœur de Soleil : un nouveau cœur t'attend à l'atelier d'armes", Color(1.0, 0.8, 0.3))
	if not await _calme(6.0):
		return _ranger()
	# quelque chose cloche
	Bruits.jouer(h, "murmure", h.global_position + Vector3.UP, 0.6, 4.0)
	for g in _papiers:
		(g as GPUParticles3D).speed_scale = 0.0
	for g in monde.habitants.gens.values() + monde.habitants.passants:
		if is_instance_valid(g) and (g as Node3D).global_position.distance_to(h.global_position) < 90.0:
			var e: Vector3 = h.global_position - (g as Node3D).global_position
			(g as Node3D).rotation.y = atan2(e.x, e.z)
			(g as Node).process_mode = Node.PROCESS_MODE_DISABLED
			_geles.append(g)
	if not await _calme(2.6):
		return _ranger()
	await _derriere_toi()
	_ranger()
	if is_inside_tree() and not Arene.dedans:
		Arene.entrer(monde, "nuit")
		await get_tree().process_frame
	queue_free()


## La caméra tourne autour du héros : il y a quelqu'un dans son dos
func _derriere_toi() -> void:
	var h: Heros = monde.heros
	var f := (-h.avant_monde() if h.has_method("avant_monde") else Vector3.BACK).slide(Vector3.UP).normalized()
	var base := Transform3D(Basis(Vector3.UP, atan2(-f.x, -f.z)), h.global_position)
	var elle := Acteur.new()
	monde.add_child(elle)
	elle.installer(h.classe)
	elle.armer("samourai")
	for t in elle._tenues:
		if t:
			(t as Node3D).visible = false
	elle.teindre({"*": Color(0.86, 0.9, 1.0, 0.86), "noir": Color(1.0, 0.1, 0.05, 0.3), "blanc": Color(0.05, 0.05, 0.1)}, 0.014)
	elle.scale = Vector3.ONE * 1.25
	elle.visible = false
	var place := base * Vector3(1.75, 0, -1.7)
	place.y = Danger.sol(place.x, place.z)
	elle.global_position = place
	for k in 40:                              # elle a fini de se tourner vers nous avant qu'on la voie
		elle.vivre(0.05, Vector3.ZERO, base.basis.get_euler().y - 0.35, true)
	var montre := func() -> void: h.visible = true
	await monde.trame.scene("", base, [
		[Vector3(0.5, 1.7, 1.7), Vector3(0.2, 1.75, 1.45), Vector3(0, 1.5, 0), montre],
		[Vector3(-2.6, 1.0, 2.4), Vector3(-1.9, 1.1, 3.0), Vector3(0, 2.9, 0), montre],
		[Vector3(-0.9, 1.75, 3.1), Vector3(-0.3, 1.75, 2.7), Vector3(0.75, 1.75, -0.8), func() -> void:
			h.visible = true
			elle.visible = true
			monde.ecran.secousse(0.4)
			Bruits.jouer(h, "sonnette", h.global_position, 0.3, 8.0)]],
		["Les confettis ne tombent plus.",
		"Plus personne ne bouge. Même le vent.",
		"« Depuis combien de temps as-tu les yeux fermés ? »"])
	# c'est cette image-là qui va se déchirer
	h.visible = true
	var c := Camera3D.new()
	monde.add_child(c)
	c.fov = 45.0
	c.global_position = base * Vector3(-0.3, 1.75, 2.7)
	c.look_at(base * Vector3(0.75, 1.75, -0.8), Vector3.UP)
	c.make_current()
	# les bandes noires s'en vont, l'interface revient, comme si l'on reprenait la main : c'est elle aussi qui va se déchirer
	h.fige = true
	await get_tree().create_timer(0.9).timeout
	if not is_inside_tree():
		return
	get_tree().create_timer(6.0).timeout.connect(func() -> void:
		if is_instance_valid(elle):
			elle.queue_free()
		if is_instance_valid(c):
			c.queue_free())


func _ranger() -> void:
	for g in _papiers:
		if is_instance_valid(g):
			(g as Node).queue_free()
	_papiers.clear()
	for g in _geles:
		if is_instance_valid(g):
			(g as Node).process_mode = Node.PROCESS_MODE_INHERIT
	_geles.clear()
	monde.interface.visible = true
	en_cours = false
