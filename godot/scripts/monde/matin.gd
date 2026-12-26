class_name Matin
extends Node
## Le premier matin de la ville du dessous. La Nuit blanche a fermé les yeux ; Monsieur Soleil a enfin dormi, et il se lève : c'est son
## métier. À partir de là (Trame.jour) il fait jour en bas, on y vit, et le monde du dessus redevient ce qu'il a toujours été : un
## rêve. On s'y rend en dormant chez soi (Trame), on en revient en se réveillant (l'ascenseur du village).

const OR := Color(1.0, 0.8, 0.3)

var monde: Node
var _soleil: Acteur
var _but := 0.0
var _monte := 0.0
var _boule: MeshInstance3D
var _lampe: OmniLight3D
var _t := 0.0


## Appelé par ArenaNuit une fois le combat fini : range l'arène, et montre tout
static func lever(m: Node, a: Arene) -> void:
	var x := Matin.new()
	x.monde = m
	m.add_child(x)
	a._fermee = true
	await x._scene(a)


func _scene(a: Arene) -> void:
	var e: Envers = monde.envers
	var h: Heros = monde.heros
	e.occupe = true
	h.fige = true
	if e.voile.k > 1.99:
		e.voile.k = 0.0
	await e.voile.aller(1.0, 1.4)
	await e.batir()
	a.ranger()
	if not monde.en_bas:
		e.entrer()
	elif e.chez_lune:
		e._quitter_face()
	var premier: bool = not monde.trame.jour
	e.eclairer_jour(0.0)
	# tout en haut de la ville, là où l'on arrive : la lumière monte la pente jusqu'à nous
	var base := Transform3D(Basis.IDENTITY, e.to_global(Vector3(0, Cite.BORD, 9.0)))
	h.global_position = base * Vector3(1.6, 0.3, -3.0)
	h.velocity = Vector3.ZERO
	h._cap = PI
	h.yaw_cam = 0.0
	h.pitch_cam = 0.02
	h.gravite_nette(Vector3.UP)
	h.sans_lissage()
	h.pivot_cam.global_position = h.global_position + Vector3.UP * 1.55
	e._sur = e.to_local(h.global_position)
	_soleil = Acteur.new()
	monde.add_child(_soleil)
	_soleil.installer("samourai")
	_soleil.scale = Vector3.ONE * 1.5
	BossSoleil._vetir(_soleil)
	_soleil.global_position = base * Vector3(-1.6, 0.05, -6.0)
	_boule = MeshInstance3D.new()
	_boule.mesh = MondeNuit._boule(1.0, 24)
	_boule.material_override = MondeNuit._mat(Color(1.0, 0.82, 0.42), 1.0, 6.0)
	_boule.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_boule.visible = false
	monde.add_child(_boule)
	_lampe = OmniLight3D.new()
	_lampe.light_color = Color(1.0, 0.75, 0.4)
	_lampe.light_energy = 0.0
	_lampe.omni_range = 60.0
	monde.add_child(_lampe)
	await get_tree().process_frame
	e.voile.aller(2.0, 1.6)
	e.occupe = false
	var montre := func() -> void: h.visible = true
	await monde.trame.scene("LE LENDEMAIN", base, [
		[Vector3(0, 9, 13), Vector3(0, 7, 9), Vector3(0, 0, -40), montre],
		[Vector3(-4.6, 1.8, -9.6), Vector3(-3.9, 1.9, -9.0), Vector3(-1.0, 2.1, -5.0), montre],
		[Vector3(3.6, 1.4, 2.4), Vector3(3.0, 1.2, 3.4), Vector3(-1.2, 5.0, -10.0), func() -> void:
			h.visible = true
			_partir()],
		[Vector3(0.4, 2.4, 3.0), Vector3(0.2, 4.4, 6.0), Vector3(0, 2.0, -60.0), func() -> void:
			h.visible = true
			_but = 0.45],
		[Vector3(30, 120, 40), Vector3(10, 170, 0), Vector3(-60, -20, -620), func() -> void: _but = 1.0],
		[Vector3(-330, 90, -330), Vector3(-380, 130, -260), Vector3(-40, -60, -900)]],
		["En bas, il faisait nuit depuis cent ans.",
		"« J'ai dormi. Une vraie nuit, avec un début et une fin. Vous savez ce que ça donne ? Envie de se lever. »",
		"« Alors je me lève. C'est mon métier, après tout. »",
		"Personne, dans la ville, ne savait ce que c'était.",
		"Quelqu'un a éteint une lampe. Puis toute la rue.",
		{"nom": "Le jour se lève", "titre": "Sur la ville du dessous", "couleur": OR}])
	if not is_inside_tree():
		return
	_but = 1.0
	e.eclairer_jour(1.0)
	monde.trame.jour = true
	monde.combat.sauver()
	for n in [_soleil, _boule, _lampe]:
		n.queue_free()
	set_process(false)
	h.visible = true
	h.fige = false
	if premier:
		monde.interface.annoncer("FIN DU CHAPITRE 1", OR, "ONIRIQUE")
		await get_tree().create_timer(6.0).timeout
		if not is_inside_tree():
			return
		monde.interface.annoncer("ICI, C'EST CHEZ TOI", OR, "LE VILLAGE D'EN HAUT N'ÉTAIT QU'UN RÊVE")
		await get_tree().create_timer(5.0).timeout
		if is_inside_tree():
			monde.ecran.message("Pour y retourner : rentre chez toi, et dors. Le fil d'or connaît le chemin.", OR)
			await get_tree().create_timer(6.0).timeout
		if is_inside_tree():
			monde.interface.annoncer("CHAPITRE 2", OR, "L'OLYMPIA")
	queue_free()


func _partir() -> void:
	_monte = 0.001
	Bruits.jouer(monde.heros, "sonnette", monde.heros.global_position, 0.8, 4.0)


func _process(dt: float) -> void:
	_t += dt
	var e: Envers = monde.envers
	if e.jour != _but and monde.en_bas:
		e.eclairer_jour(move_toward(e.jour, _but, dt * 0.16))
	if not is_instance_valid(_soleil):
		return
	if _monte > 0.0:                          # il quitte le sol, chapeau à la main, et devient ce qu'il est
		_monte += dt
		var u := _monte
		_soleil.global_position += Vector3(0.05, 0.5 + u * 1.4, -1.0 - u * 3.2) * dt * minf(u, 2.5)
		_soleil.visible = u < 5.5
		_boule.visible = u > 1.0
		_boule.global_position = _soleil.global_position + Vector3.UP * 1.9
		_boule.scale = Vector3.ONE * lerpf(0.05, 7.0, smoothstep(1.0, 7.0, u))
		_boule.transparency = clampf((_monte - 9.0) / 4.0, 0.0, 1.0)
		_lampe.global_position = _boule.global_position
		_lampe.light_energy = 9.0 * smoothstep(0.6, 3.0, u)
	_soleil.vivre(dt, Vector3.ZERO, 0.25 if _monte <= 0.0 else PI, true)


func _exit_tree() -> void:
	for n in [_soleil, _boule, _lampe]:
		if is_instance_valid(n):
			(n as Node).queue_free()
