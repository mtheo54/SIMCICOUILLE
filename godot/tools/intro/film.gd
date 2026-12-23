extends Node
## LE FILM DE L'INTRODUCTION, tourné dans le jeu : vraie ville, vrai monde, vrais boss, vraie physique.
## godot --path . --fixed-fps 24 --resolution 1920x864 tools/intro/film.tscn -- --dos=DOSSIER --plans=ville_a,ryu_a [--pas=24] [--de=0] [--a=9999]
## Chaque prise écrit <nom>_00000.jpg… ; monter.py assemble le tout avec la voix. --pas : une image sur n (repérage).
## decoupage.json : les prises de chaque phrase et leur part de sa durée ; les durées viennent de assets/intro/plans.json.

const IPS := 24.0
const BAS := ["ville_a", "ville_b", "reveil_a", "reveil_b", "reveil_c", "insomnie_a", "insomnie_b", "veille_a", "veille_b", "endormi_a", "appel_c", "nuit_a"]
const B := GenMonde.B

var m: Monde
var h: Heros
var e: Envers
var cam: Camera3D
var env: Environment
var cible: Node3D                        # ce que les boss prennent pour le héros
var dos := ""
var pas := 1
var de := 0
var jusqua := 99999
var durees := {}
var rng := RandomNumberGenerator.new()


class Leurre extends Node3D:
	var mort := false
	var velocity := Vector3.ZERO
	func subir(_d, _i = Vector3.ZERO, _p = Vector3.ZERO) -> void: pass
	func attirer(_v) -> void: pass
	func projeter(_v) -> void: pass


func att(n := 1) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var plans := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dos="): dos = a.substr(6)
		elif a.begins_with("--plans="): plans = a.substr(8).split(",")
		elif a.begins_with("--pas="): pas = int(a.substr(6))
		elif a.begins_with("--de="): de = int(a.substr(5))
		elif a.begins_with("--a="): jusqua = int(a.substr(4))
	DirAccess.make_dir_recursive_absolute(dos)
	var decoupe: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/intro/decoupage.json"))
	for p in JSON.parse_string(FileAccess.get_file_as_string("res://assets/intro/plans.json")):
		for x in decoupe[p.id]:
			durees[x[0]] = (float(p.fin) - float(p.debut)) * float(x[1]) + 0.5      # une demi-seconde de plus pour les passages
	seed(7)
	rng.seed = 7
	_dessiner(false)
	Qualite.charger()
	Qualite.niveau = int(OS.get_environment("QUALITE")) if OS.has_environment("QUALITE") else 3
	if OS.has_environment("AC"):
		Qualite.o.anticrenelage = int(OS.get_environment("AC"))     # 7 : TAA seul, bien plus rapide sans carte graphique
	Partie.graine = 1234
	Partie.duo = ["magicien", "combattant"]
	Partie.classe = "magicien"
	m = load("res://scenes/monde.tscn").instantiate()
	add_child(m)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	h = m.heros
	e = m.envers
	m.menaces.actif = false
	m.repaires.process_mode = Node.PROCESS_MODE_DISABLED
	m.tournee.process_mode = Node.PROCESS_MODE_DISABLED
	h.actif = false
	h.visible = false
	for c in find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	cible = Leurre.new()
	add_child(cible)
	cam = Camera3D.new()
	cam.far = 3200.0
	cam.fov = 40.0
	add_child(cam)
	cam.make_current()
	_pellicule()
	# image calculée plus grande que le film puis réduite, brume en volume fine : la carte graphique a le temps
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	get_viewport().scaling_3d_scale = float(OS.get_environment("SURECH")) if OS.has_environment("SURECH") else 1.0
	RenderingServer.environment_set_volumetric_fog_volume_size(160, 128)
	if m.nuages.effet:
		m.nuages.effet.resolution_scale = 0
		m.nuages.effet.max_step_count = 180
	await att(3)
	m.set_process(false)                   # il ramènerait l'herbe, le sol fin et les arbres détaillés autour du héros, loin de la caméra
	var t0 := Time.get_ticks_msec()
	for p in plans:
		_neutre()
		if p in BAS and not m.en_bas:
			await _descendre()
		elif not p in BAS and m.en_bas:
			e.sortir()
			cam.reparent(self)
		await call("plan_" + p)
		print("capture ", p, " ", (Time.get_ticks_msec() - t0) / 1000)
		for n in _loges:
			if is_instance_valid(n):
				n.queue_free()
		_loges.clear()
	get_tree().quit()


var _chrono := 0
var _actif := true
var _garde := false
var _debut := false
var _loges: Array[Node] = []             # ce qu'une prise a posé, rangé à la fin


func loge(n: Node, parent: Node = null) -> Node:
	(parent if parent else self).add_child(n)
	_loges.append(n)
	return n


## Le jeu dessine en aplats cernés de noir. Pour le film, mêmes modèles mais lumière de cinéma : ombres profondes, contre-jour
func _pellicule() -> void:
	RenderingServer.global_shader_parameter_set("contour_portee", 0.0)
	var lumiere := """void light() {
	float d = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	vec3 l = LIGHT_COLOR / PI * ATTENUATION;
	if (!LIGHT_IS_DIRECTIONAL) l /= 1.0 + 0.5 * max(l.r, max(l.g, l.b));
	float fr = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	DIFFUSE_LIGHT += l * (d + 2.4 * pow(fr, 3.0) * smoothstep(-0.7, 0.3, dot(NORMAL, LIGHT)) * CONTRE);
	vec3 h = normalize(VIEW + LIGHT);
	SPECULAR_LIGHT += l * pow(max(dot(NORMAL, h), 0.0), 28.0) * 0.35 * d;
}
"""
	var eau: Shader = load("res://shaders/eau_toon.gdshader")
	eau.code = eau.code.replace("vec3(bande * 0.5);", "vec3(bande * 0.2);\n\tALBEDO *= vec3(0.05, 0.06, 0.09);")
	var cascade: Shader = load("res://shaders/cascade.gdshader")
	var fin := cascade.code.rfind("}")
	cascade.code = cascade.code.substr(0, fin) + "\tALBEDO *= 0.12;\n\tEMISSION *= 0.12;\n}\n"
	var lampions: Shader = load("res://shaders/toon.gdshader")
	lampions.code = lampions.code.replace("EMISSION = lueur.rgb * force_lueur", "EMISSION = lueur.rgb * force_lueur * 0.55")
	# la peau en gros carrés des boss fait camouflage vue de près : mêmes tons, bien plus doux
	lampions.code = lampions.code.replace("vec3(0.5, 0.46, 0.56), vec3(1.22, 1.18, 1.08)", "vec3(0.82, 0.8, 0.84), vec3(1.1, 1.08, 1.04)").replace("boue) * 0.72", "boue) * 0.22").replace("step(0.985, h1) * crasse", "step(0.985, h1) * crasse * 0.3")
	for x in [["toon", "1.0"], ["terrain_toon", "0.25"], ["sol_proche", "0.25"], ["herbe_brins", "0.6"]]:
		var sh: Shader = load("res://shaders/%s.gdshader" % x[0])
		var i := sh.code.find("void light()")
		var j := sh.code.find("\n}", i) + 2
		sh.code = sh.code.substr(0, i) + lumiere.replace("CONTRE", x[1]) + sh.code.substr(j)


func _dessiner(oui: bool) -> void:
	if oui != _actif:
		_actif = oui
		RenderingServer.viewport_set_active(get_viewport().get_viewport_rid(), oui)


func _neutre() -> void:
	cam.attributes = CameraAttributesPractical.new()
	cam.fov = 40.0
	h.visible = false


## Flou du lointain (et du tout proche)
func flou(loin: float, passage: float, force := 0.08, pres := 0.0) -> void:
	var a := cam.attributes as CameraAttributesPractical
	a.dof_blur_far_enabled = true
	a.dof_blur_far_distance = loin
	a.dof_blur_far_transition = passage
	a.dof_blur_near_enabled = pres > 0.0
	a.dof_blur_near_distance = pres
	a.dof_blur_near_transition = pres * 0.5
	a.dof_blur_amount = force


func _descendre() -> void:
	e.construire()
	e.occupe = true
	e.entrer()
	e.occupe = true
	e.lune.visible = false                 # chut
	e.lune.process_mode = Node.PROCESS_MODE_DISABLED
	e.rondes.actif = false
	env = e.env
	cam.reparent(e)
	await att(2)


## Joue une prise : f(t, u) place la caméra et les acteurs à chaque image
func tourner(nom: String, f: Callable) -> void:
	var n := int(ceil(float(durees[nom]) * IPS))
	# quelques images pour rien : ombres, reflets et exposition se mettent en place
	_debut = true
	f.call(0.0, 0.0)
	_dessiner(true)
	await att(14)                          # la brume en volume et les nuages se calculent sur plusieurs images
	for i in mini(n, jusqua):
		_garde = i >= de and (i - de) % pas == 0
		if not m.en_bas:
			env.fog_density = _densite     # les réglages du jeu y touchent
			env.fog_aerial_perspective = 0.0
			env.adjustment_enabled = true
		RenderingServer.global_shader_parameter_set("contour_portee", 0.0)
		f.call(i / IPS, i / float(n))
		_debut = false
		if m.en_bas:
			for z in e.get_children():
				if z is MultiMeshInstance3D and z.multimesh == e._mm_eclats:
					z.visible = false               # les éclats à ramasser
		for z in get_tree().get_nodes_in_group("film_cache") + _zones():
			(z as Node3D).visible = false
		_ternir()
		get_viewport().scaling_3d_scale = float(OS.get_environment("SURECH")) if OS.has_environment("SURECH") else 1.0
		_dessiner(_garde)
		if _garde:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(dos.path_join("%s_%05d.jpg" % [nom, i]), 0.95)
		await get_tree().process_frame
		if OS.has_environment("CHRONO"):
			print("capture %d : %d ms, script %.0f, physique %.0f" % [i, Time.get_ticks_msec() - _chrono, Performance.get_monitor(Performance.TIME_PROCESS) * 1000, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000])
			_chrono = Time.get_ticks_msec()
			print("capture   boucle ", RenderingServer.render_loop_enabled, " dessinées ", Engine.get_frames_drawn(), " / ", Engine.get_process_frames())
	_dessiner(false)


## Les cercles rouges qui préviennent le joueur n'ont rien à faire au cinéma
func _zones() -> Array:
	return _plateau.get_children().filter(func(x): return x is Danger.Zone) if is_instance_valid(_plateau) else []


## La poussière du jeu est claire comme en plein jour : dans le noir, on l'éteint presque
func _ternir() -> void:
	# ni chiffres de dégâts, ni silhouettes blanches quand un coup porte
	for x in m.find_children("*", "Label3D", true, false) + (_plateau.find_children("*", "Label3D", true, false) if is_instance_valid(_plateau) else []):
		if not x.is_in_group("cite_details"):
			x.visible = m.en_bas
	if Pantin._mat_blanc:
		Pantin._mat_blanc.albedo_color.a = 0.02
	if not is_instance_valid(_plateau):
		return
	for x in _plateau.get_children() + m.combat.sorts.find_children("*", "GPUParticles3D", true, false) + m.combat.magie.find_children("*", "GPUParticles3D", true, false):
		if x is GPUParticles3D and not x.has_meta("vu"):
			x.set_meta("vu", true)
			var mt: Material = x.material_override if x.material_override else ((x.draw_pass_1.surface_get_material(0)) if x.draw_pass_1 else null)
			if mt is BaseMaterial3D and (mt as BaseMaterial3D).blend_mode != BaseMaterial3D.BLEND_MODE_ADD:
				x.transparency = 0.95


## Caméra : œil et cible, avec un léger souffle de caméra portée
func voir(o: Vector3, vers: Vector3, t := 0.0, porte := 0.0, roulis := 0.0) -> void:
	cam.position = o + Vector3(sin(t * 1.7), sin(t * 2.3 + 1.0), sin(t * 1.3 + 2.0)) * porte
	cam.look_at(cam.get_parent_node_3d().to_global(vers) if cam.get_parent() is Node3D else vers, Vector3.UP)
	cam.rotate_object_local(Vector3.BACK, roulis + sin(t * 1.1) * porte * 0.05)


## Un choc : la caméra tremble et se calme
func choc(t: float, quand: float, force: float) -> void:
	var s := t - quand
	if s >= 0.0 and s < 1.6:
		var a := force * exp(-s * 4.0)
		cam.position += Vector3(sin(s * 71.0), sin(s * 83.0 + 1.0), sin(s * 59.0 + 2.0)) * a
		cam.rotate_object_local(Vector3.BACK, sin(s * 47.0) * a * 0.03)


static func lisse(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


# ================================================================ la ville du dessous

func _nuit_ville(z: float, expo := 1.0) -> void:
	e._ambiance(z)
	env.tonemap_exposure = expo
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.14
	env.adjustment_saturation = 0.86


## La pluie du quartier, autour de la caméra
func _pleuvoir(quoi := ["pluie"], devant := 10.0) -> void:
	for k in e._chutes:
		var g: GPUParticles3D = e._chutes[k]
		g.emitting = k in quoi
		g.position = cam.position + (-cam.basis.z) * devant + Vector3(0, 4, 0)


const MZ := -392.0                       # où se dresse le Réveil, au bout de l'avenue
var _machine: Reveil


func machine() -> Reveil:
	if _machine == null:
		_machine = Reveil.new()
		e.add_child(_machine)
		_machine.position = Vector3(0, Cite.pente(MZ) + 104.0, MZ)
	return _machine


func plan_ville_a() -> void:
	machine().visible = false
	var gens := _foule(46, -30.0, 10.5, 80.0, -4.0, 4.5)
	await tourner("ville_a", func(t: float, u: float):
		# au ras de la chaussée mouillée, puis on décolle entre les façades
		var z := -20.0 - 74.0 * u
		var y := Cite.pente(z) + 1.1 + 9.0 * u * u
		voir(Vector3(-4.6 + 3.6 * u, y, z), Vector3(1.0, Cite.pente(z - 40.0) + 5.0 + 9.0 * u, z - 40.0), t, 0.04)
		for p in gens:
			p.position.z += 0.8 / IPS
			p.position.y = Cite.pente(p.position.z)
			p.marcher(0.8 / IPS, 1.0 / IPS)
		_nuit_ville(-60.0, 0.95)
		_pleuvoir())


func plan_ville_b() -> void:
	machine().visible = true
	_machine.heure = -0.2
	await tourner("ville_b", func(t: float, u: float):
		# au-dessus des toits, on plonge dans l'avenue ; au fond, il nous attend
		var z := 24.0 - 96.0 * u
		voir(Vector3(11.0 - 10.0 * lisse(u), Cite.pente(-60.0) + 80.0 - 28.0 * u, z), Vector3(0, Cite.pente(MZ) + 92.0, MZ), t, 0.1, 0.06 - 0.09 * u)
		_nuit_ville(-60.0, 0.9)
		_pleuvoir())


func plan_reveil_a() -> void:
	machine().visible = true
	var c := _machine.position
	await tourner("reveil_a", func(t: float, u: float):
		_machine.heure = -0.05 + floorf(t * 1.334) / 60.0
		voir(c + Vector3(-9.0 + 8.0 * u, -84.0 + 40.0 * u, 128.0 - 24.0 * u), c + Vector3(0, -8.0 + 10.0 * u, 0), t, 0.12, -0.05 + 0.05 * u)
		_nuit_ville(MZ, 0.95)
		_pleuvoir())


func plan_reveil_b() -> void:
	machine().visible = true
	var c := _machine.position
	await tourner("reveil_b", func(t: float, u: float):
		_machine.heure = -0.02 + floorf(t * 1.334) / 60.0
		# au ras des rouages
		voir(c + Vector3(-40.0 + 24.0 * u, -24.0 + 15.0 * u, 26.0 + 2.0 * u), c + Vector3(-4.0 + 5.0 * u, 3.0, 2.0), t, 0.04, 0.12 - 0.1 * u)
		flou(60.0, 40.0, 0.05)
		_nuit_ville(MZ, 0.95)
		_pleuvoir([]))


func plan_reveil_c() -> void:
	machine().visible = true
	var c := _machine.position
	await tourner("reveil_c", func(t: float, u: float):
		_machine.heure = 0.0
		_machine.marteau = 1.0
		voir(c + Vector3(3.0, 6.0 - 4.0 * u, 34.0 + 60.0 * u * u), c + Vector3(0, 8.0 * u, 0), t, 0.0)
		choc(t, 0.0, 0.5)
		choc(fmod(t, 0.35), 0.0, 0.16)
		_nuit_ville(MZ, 0.95)
		_pleuvoir([]))
	_machine.marteau = 0.0


## Ceux qui ne dorment plus : manteaux, capuches, parapluies, tous au même pas
func _foule(n: int, z0: float, large: float, long: float, couloir: float, marge: float) -> Array:
	var l: Array = []
	for i in n:
		var p := Passant.new()
		loge(p, e)
		p.monter(i, rng.randf() < 0.6)
		var x := rng.randf_range(-large, large)
		if absf(x - couloir) < marge:             # personne dans l'objectif
			x = couloir + marge * (1.0 if x > couloir else -1.0) * rng.randf_range(1.0, 1.7)
		var z := z0 - long * (i + rng.randf()) / n
		p.position = Vector3(x, Cite.pente(z), z)
		p.phase = rng.randf_range(-0.12, 0.12)
		p.regard = 0.75
		l.append(p)
	return l


func plan_insomnie_a() -> void:
	machine().visible = true
	_machine.heure = 0.0
	var gens := _foule(84, -57.0, 9.5, 46.0, -4.0, 2.3)
	var l := OmniLight3D.new()
	l.light_color = Color(0.5, 0.65, 1.0)
	l.light_energy = 3.0
	l.omni_range = 16.0
	loge(l, e)
	await tourner("insomnie_a", func(t: float, u: float):
		for p in gens:
			p.position.z += 0.7 / IPS
			p.position.y = Cite.pente(p.position.z)
			p.marcher(0.7 / IPS, 1.0 / IPS)
		# on remonte la foule à contre-courant
		var z := -56.0 - 15.0 * u
		voir(Vector3(-5.5 + 3.0 * u, Cite.pente(z) + 1.6, z), Vector3(-1.5, Cite.pente(z - 14.0) + 1.9, z - 14.0), t, 0.03)
		l.position = cam.position + Vector3(2.0, 3.0, -3.0)
		flou(9.0, 14.0, 0.09)
		_nuit_ville(-80.0, 0.95)
		_pleuvoir())


func plan_insomnie_b() -> void:
	machine().visible = false
	var c := -6.85
	var gens := _foule(26, -59.0, 4.0, 13.0, 0.0, 0.75)
	for p in gens:
		p.position.x += c
	# lui s'est arrêté, au milieu des autres
	var lui := Passant.new()
	loge(lui, e)
	lui.monter(3)
	lui.scale = Vector3.ONE
	lui.vif = 0.0
	lui.position = Vector3(c, Cite.pente(-61.0), -61.0)
	var l := OmniLight3D.new()
	l.light_color = Color(0.45, 0.6, 1.0)
	l.light_energy = 2.2
	l.omni_range = 7.0
	loge(l, e)
	await tourner("insomnie_b", func(t: float, u: float):
		var y := Cite.pente(-61.0)
		for p in gens:
			p.position.z += 0.7 / IPS
			p.position.y = Cite.pente(p.position.z)
			p.marcher(0.7 / IPS, 1.0 / IPS)
		# il relève la tête, et ses yeux s'ouvrent
		lui.leve = smoothstep(0.7, 1.9, t)
		lui.regard = smoothstep(1.35, 1.5, t) * (1.35 if fmod(t, 0.37) > 0.05 else 0.8)
		lui.animer(1.0 / IPS)
		voir(Vector3(c + 0.5 - 0.42 * u, y + 1.52 + 0.06 * u, -58.4 - 1.75 * lisse(u)), Vector3(c, y + 1.58, -61.0), t, 0.008)
		l.position = Vector3(c - 1.6, y + 2.3, -62.2)        # derrière lui : un liseré sur la capuche
		flou(2.7 - 1.7 * lisse(u), 2.0, 0.1)
		_nuit_ville(-80.0, 0.9)
		_pleuvoir())


func _maison_boss(id: String, c := Vector3.ZERO) -> Vector3:
	return (e.rondes.repaires[id] as Vector3) + c


var _plateau: Node3D


func plateau() -> Node3D:
	_plateau = Node3D.new()
	loge(_plateau)
	return _plateau


func boss(id: String, p: Vector3, regarde: Vector3) -> Boss:
	var b := Boss.creer(id)
	b.monde = null if m.en_bas else m.gen
	b.maison = p
	b.set_meta("sanctuaire", true)
	cible.global_position = regarde
	_plateau.add_child(b)
	b.global_position = p
	b.preparer(id, 5, cible)
	return b


func plan_veille_a() -> void:
	machine().visible = false
	plateau()
	var o := _maison_boss("colosse")
	var b := boss("colosse", o, o + Vector3(0, 0, 60))
	b._reveil()
	b._cri = 0.0
	for i in 90:
		b._attente = 9.0
		await get_tree().physics_frame
	var loc := e.to_local(o)
	await tourner("veille_a", func(t: float, u: float):
		b._attente = 9.0                    # il ne se bat pas : il patrouille
		var p := e.to_local(b.global_position)
		if p.z > loc.z + 6.0:                # il avance vers nous, mais ne nous marche pas dessus
			b.global_position.z -= p.z - loc.z - 6.0
		voir(loc + Vector3(4.0 - 6.0 * u, 1.2 + 0.8 * u, 27.0 + 2.0 * u), p + Vector3(0, 11.5, 0), t, 0.05, 0.03)
		choc(fmod(t, 1.1), 0.0, 0.05)
		_nuit_ville(loc.z - 48.0, 0.95)
		_pleuvoir(["braises"]))


func plan_veille_b() -> void:
	machine().visible = true
	_machine.heure = 0.0
	var c := _machine.position
	await tourner("veille_b", func(t: float, u: float):
		# droit dans l'œil
		voir(c + Vector3(10.0 - 10.0 * u, -10.0 + 10.0 * u, 74.0 - 56.0 * u * u), c + Vector3(0, 0, 5.0), t, 0.05, 0.1 - 0.1 * u)
		_nuit_ville(MZ, 0.9)
		_pleuvoir())


var _rideau: Array = []


func plan_endormi_a() -> void:
	machine().visible = false
	var o := Vector3(0, Cite.pente(-100.0) + 16.0, -97.0)
	var chambre := Node3D.new()
	loge(chambre, e)
	chambre.position = o
	# un mur d'immeuble en travers, des dizaines de fenêtres : toutes veillent
	var mur := MeshInstance3D.new()
	mur.mesh = Reveil._boite(38.4, 38.4, 1.0)
	mur.material_override = Matieres.mat("beton")
	mur.position.z = -0.5
	chambre.add_child(mur)
	var mats: Array = []
	for j in range(-3, 4):
		for i in range(-5, 6):
			var x := i * 3.3
			var y := j * 3.4
			var c: Color = [Color(0.75, 0.85, 1.0), Color(0.6, 0.72, 1.0), Color(1.0, 0.8, 0.55), Color(0.55, 0.5, 1.0)][rng.randi() % 4]
			var mt := StandardMaterial3D.new()
			mt.albedo_color = Color(0.02, 0.02, 0.03)
			mt.roughness = 0.2
			mt.emission_enabled = true
			var moi := i == 0 and j == 0
			mt.emission = Color(1.0, 0.62, 0.3) if moi else c
			mt.emission_energy_multiplier = 1.9 if moi else rng.randf_range(0.5, 1.5)
			var v := MeshInstance3D.new()
			v.mesh = Reveil._boite(1.7, 1.9, 0.06)
			v.material_override = mt
			v.position = Vector3(x, y, 0.02)
			chambre.add_child(v)
			for d in [[Vector3(0, 1.0, 0.1), 1.96, 0.14], [Vector3(0, -1.02, 0.16), 2.1, 0.16]]:
				var k := MeshInstance3D.new()
				k.mesh = Reveil._boite(d[1], d[2], 0.3)
				k.material_override = Matieres.mat("beton_banche")
				k.position = v.position + d[0]
				chambre.add_child(k)
			for d in [-0.92, 0.0, 0.92]:
				var k := MeshInstance3D.new()
				k.mesh = Reveil._boite(0.08 if d == 0.0 else 0.13, 1.95, 0.16)
				k.material_override = Matieres.mat("blindage_n")
				k.position = v.position + Vector3(d, 0, 0.07)
				chambre.add_child(k)
			if moi:
				mats = [mt]
			# derrière les autres vitres, quelqu'un debout
			elif rng.randf() < 0.4:
				var s := Passant.new()
				chambre.add_child(s)
				s.monter(i * 7 + j + 40, false, true)
				s.position = Vector3(x + rng.randf_range(-0.42, 0.42), y - 0.95, 0.12)
				s.scale = Vector3(1.0, 1.0, 0.12) * rng.randf_range(0.93, 1.03)
				s.vif = 0.0
				s.leve = 1.0 if rng.randf() < 0.5 else 0.2
				s.animer(0.0)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.62, 0.3)
	l.omni_range = 7.0
	l.position = Vector3(0, 0, 1.4)
	chambre.add_child(l)
	var noir := 0.0
	for p in JSON.parse_string(FileAccess.get_file_as_string("res://assets/intro/plans.json")):
		if p.id == "endormi":
			noir = float(p.noir) - float(p.debut)
	await tourner("endormi_a", func(t: float, u: float):
		var k := lisse(minf(t / (noir + 0.4), 1.0))
		voir(o + Vector3(8.0 - 7.6 * k, 7.0 - 6.6 * k, 27.0 - 19.0 * k), o + Vector3(2.5 - 2.5 * k, 1.5 - 1.5 * k, 0), t, 0.04)
		# elle vacille, puis plus rien
		var f := 1.0 if t < noir - 0.5 else (0.35 if fmod(t, 0.17) < 0.08 else 0.9)
		if t >= noir:
			f = 0.0
		(mats[0] as StandardMaterial3D).emission_energy_multiplier = 1.9 * f
		l.light_energy = 2.2 * f
		_nuit_ville(-80.0, 0.85)
		_pleuvoir())


## Le héros, de dos, au bord d'un toit ; devant lui toute la ville, et la machine qui l'attend
func plan_appel_c() -> void:
	machine().visible = true
	_machine.heure = -4.0 / 60.0
	var z := MZ + 150.0
	var o := Vector3(0, Cite.pente(MZ) + 62.0, z)
	var toit := StaticBody3D.new()
	loge(toit, e)
	toit.position = o
	for b in [[Vector3(26, 30, 14), Vector3(0, -15, 7.0)], [Vector3(26, 0.55, 0.7), Vector3(0, 0.27, 0.35)]]:
		var mi := MeshInstance3D.new()
		mi.mesh = Reveil._boite(b[0].x, b[0].y, b[0].z)
		mi.material_override = Matieres.mat("beton_banche")
		mi.position = b[1]
		toit.add_child(mi)
		var cs := CollisionShape3D.new()
		var f := BoxShape3D.new()
		f.size = b[0]
		cs.shape = f
		cs.position = b[1]
		toit.add_child(cs)
	h.visible = true
	h.fige = false
	h.gravite_nette(Vector3.UP)
	if h.classe != "magicien":
		h.changer_classe("magicien")
	h.global_position = e.to_global(o + Vector3(0, 0.8, 0.36))
	h.velocity = Vector3.ZERO
	h._cap = PI
	h._cap_vise = PI
	h.yaw_cam = 0.0
	for i in 40:
		await get_tree().physics_frame
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.2, 0.12)
	l.omni_range = 14.0
	l.light_energy = 6.0
	loge(l, e)
	l.position = o + Vector3(1.0, 3.6, -4.0)
	# un néon quelque part derrière nous : le bleu de sa robe revient
	var l2 := OmniLight3D.new()
	l2.light_color = Color(0.5, 0.6, 1.0)
	l2.omni_range = 16.0
	l2.light_energy = 3.2
	loge(l2, e)
	l2.position = o + Vector3(-4.0, 3.5, 7.0)
	await tourner("appel_c", func(t: float, u: float):
		h._cap = PI
		var k := lisse(u)
		cam.fov = 52.0
		# d'abord son dos, puis on s'élève et le vide s'ouvre sous lui
		voir(o + Vector3(1.5 - 1.5 * k, 1.5 + 2.6 * k, 3.4 + 5.0 * k), o + Vector3(0, 2.0 + 0.9 * k, -6.0 - 8.0 * k), t, 0.04, 0.05 - 0.05 * u)
		_nuit_ville(MZ + 40.0, 1.0)
		_pleuvoir(["pluie"], 24.0))


## Minuit. Les aiguilles s'arrêtent, et la ville s'éteint
func plan_nuit_a() -> void:
	machine().visible = true
	var c := _machine.position
	var forces := {}
	for k in Matieres.FACADES:
		forces[k] = float(Matieres.FACADES[k][2])
	var lampes := e.cite.lampes.map(func(l): return l.light_energy)
	var arret := float(durees.nuit_a) * 0.24
	# la ville s'éteint : on revoit les étoiles, pour la première fois depuis cent ans
	var voute := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 2600.0
	sp.height = 5200.0
	voute.mesh = sp
	var me := StandardMaterial3D.new()
	me.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	me.cull_mode = BaseMaterial3D.CULL_FRONT
	me.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	me.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	me.albedo_texture = Tournee._etoiles()
	me.disable_fog = true
	me.uv1_scale = Vector3(2, 1, 1)
	me.albedo_color = Color(0, 0, 0)
	voute.material_override = me
	loge(voute, e)
	voute.position = c
	await tourner("nuit_a", func(t: float, u: float):
		_machine.heure = -1.0 / 60.0 if t < 0.5 else 0.0
		var k := clampf((t - arret) / 1.1, 0.0, 1.0)
		var f := 1.0 - k
		if k > 0.0 and k < 1.0:
			f *= 0.3 if fmod(t, 0.21) < 0.09 else 1.0
		_machine.vie = 1.0 - clampf((t - arret + 0.3) / 0.8, 0.0, 1.0)
		for n in forces:
			(Matieres.mat(n) as ShaderMaterial).set_shader_parameter("force", forces[n] * f)
		for i in lampes.size():
			e.cite.lampes[i].light_energy = lampes[i] * f
		for n in Matieres.LUEURS:
			(Matieres.mat(n) as StandardMaterial3D).emission_energy_multiplier = float(Matieres.LUEURS[n][1]) * f
		voir(c + Vector3(0, 34.0 - 20.0 * lisse(k) * u, 190.0 - 10.0 * u), c + Vector3(0, -14.0 + 62.0 * lisse((t - arret) / 4.5), 0), t, 0.1)
		var et := lisse((t - arret - 0.8) / 2.2)
		me.albedo_color = Color(5.0, 5.4, 6.6) * et
		voute.rotation.y = t * 0.004
		_nuit_ville(MZ, 1.25 * (1.0 - 0.35 * lisse(k)))
		_pleuvoir(["pluie"] if k < 1.0 else [], 30.0))


# ================================================================ le monde du dessus

## La nuit du film : [ciel haut, horizon, brume, densité, lune, force, lumière d'ambiance]
var _densite := 0.0
var _etoiles_vues := 0.8


## Nappe de brume au ras du sol, sous l'altitude y
func nappe(y: float, d: float) -> void:
	env.fog_height = y
	env.fog_height_density = d


func nuit(haut: Color, bas: Color, brume: Color, densite: float, lune: Color, force: float, ambiance: float, direction: Vector3) -> void:
	env = m._env
	m._we.environment = env
	var c := env.sky.sky_material as ProceduralSkyMaterial
	if c.sky_cover == null:
		c.sky_cover = Tournee._etoiles()
	c.sky_top_color = haut
	c.sky_horizon_color = bas
	c.ground_horizon_color = bas
	c.ground_bottom_color = bas.darkened(0.6)
	c.sun_angle_max = 0.0
	c.sky_cover_modulate = Color(1, 1, 1, _etoiles_vues)
	_etoiles_vues = 0.8
	env.fog_light_color = brume
	_densite = densite
	env.volumetric_fog_enabled = false
	nuees(bas.lerp(haut, 0.35) * 1.25, haut * 1.6, bas)
	env.fog_height_density = 0.0
	env.fog_sky_affect = 0.35
	c.sky_curve = 0.15
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = bas.lerp(Color(0.3, 0.35, 0.6), 0.3)
	env.ambient_light_energy = ambiance
	env.tonemap_exposure = 0.95
	env.adjustment_saturation = 0.95
	env.adjustment_contrast = 1.1
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 1.0
	env.ssao_enabled = true
	var s := m._soleil
	s.light_color = lune
	s.light_energy = force
	s.look_at_from_position(Vector3.ZERO, direction)
	cam.far = 1800.0


## Couleurs des nuages en volume (éclairés ensuite par la lune ou le soleil de la scène)
func nuees(ambiante: Color, ombre: Color, loin: Color, couverture := 0.68, densite := 0.7) -> void:
	var n := m.nuages.effet
	if n == null:
		return
	n.cloud_ambient_color = ambiante
	n.cloud_ambient_tint = ombre
	n.sampled_environment_fog_color = loin
	n.atmosphere_color = loin
	n.clouds_coverage = couverture
	n.clouds_density = densite


## Rais de lumière : de la brume en volume, que les lampes et la lune traversent
func rais(d: float, c := Color(0.5, 0.55, 0.7), portee := 140.0) -> void:
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = d
	env.volumetric_fog_albedo = c
	env.volumetric_fog_length = portee
	env.volumetric_fog_ambient_inject = 0.0
	env.volumetric_fog_sky_affect = 0.0
	env.volumetric_fog_anisotropy = 0.55


## L'heure rose : un soleil bas, des nuages en feu. Le monde des rêves est beau, avant la Nuit blanche
func crepuscule(force := 1.9, dir := Vector3(0.5, -0.22, 0.85), densite := 0.0016) -> void:
	_etoiles_vues = 0.35
	nuit(Color(0.09, 0.1, 0.34), Color(0.98, 0.52, 0.32), Color(0.42, 0.33, 0.55), densite, Color(1.0, 0.63, 0.36), force, 0.85, dir)
	env.ambient_light_color = Color(0.45, 0.42, 0.82)
	env.adjustment_saturation = 1.08
	nuees(Color(0.5, 0.36, 0.6), Color(0.26, 0.2, 0.42), Color(0.62, 0.4, 0.56))


func bleue(force := 0.7, dir := Vector3(0.5, -0.45, 0.75), densite := 0.0022) -> void:
	nuit(Color(0.02, 0.035, 0.12), Color(0.12, 0.2, 0.44), Color(0.1, 0.16, 0.34), densite, Color(0.55, 0.68, 1.0), force, 0.8, dir)


func rouge(force := 0.8, dir := Vector3(0.3, -0.35, 0.8)) -> void:
	_etoiles_vues = 0.0
	nuit(Color(0.06, 0.012, 0.03), Color(0.62, 0.13, 0.06), Color(0.3, 0.07, 0.05), 0.0042, Color(1.0, 0.5, 0.32), force * 1.3, 0.75, dir)
	env.ambient_light_color = Color(0.42, 0.2, 0.32)
	rais(0.004, Color(0.5, 0.36, 0.42))


func sol(x: float, z: float) -> float:
	return maxf(m.gen.hauteur(x, z), GenMonde.NIVEAU_EAU)


## Vol au-dessus du relief : la caméra garde sa hauteur au-dessus du plus haut point à venir
var _vy := 0.0


func voler(a: Vector2, b: Vector2, u: float, haut: float, regard: float, t: float, roulis := 0.0, pique := 0.0) -> void:
	var p := a.lerp(b, u)
	var d := (b - a).normalized()
	var y := 0.0
	for k in 6:
		var q := p + d * k * 9.0
		y = maxf(y, sol(q.x, q.y))
	_vy = y if u <= 0.0 else lerpf(_vy, y, 0.07)
	voir(Vector3(p.x, _vy + haut, p.y), Vector3(p.x + d.x * regard, _vy + haut - pique, p.y + d.y * regard), t, 0.12, roulis)
	_decor(cam.position)


func _decor(p: Vector3, herbe := true) -> void:
	m.herbe.visible = herbe
	if herbe:
		m.herbe.suivre(p, true)
	m.arbres.suivre(p)
	for x in m._pales:
		if is_instance_valid(x):
			x.rotate_object_local(Vector3(0, 0, 1), 0.9 / IPS)
	m._suivre_sol(p)


func biome(b: int) -> Vector2:
	return m._trouver(b)


## Les rêves abandonnés tombent
func plan_chute_a() -> void:
	bleue(1.7, Vector3(-0.5, -0.45, 0.7), 0.0055)
	env.fog_light_color = Color(0.13, 0.12, 0.36)
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.045, 0.045, 0.16)
	m._soleil.light_color = Color(1.0, 0.72, 0.56)      # encore éclairés par leur propre soir
	m.nuages.montrer(false)
	var o := Vector3(0, 900, 0)
	var noms := ["maison_a", "maison_b", "maison_c", "maison_pierre", "eglise", "moulin", "tour", "charrette", "arbre_magique", "chene_geant", "ile_flottante", "puits", "arche_ruine", "lanterne", "cerisier", "torii_rouge", "porte_bleue", "reverbere", "echoppe_r", "donjon", "maison_b", "maison_a"]
	var objets: Array = []
	for i in 84:
		var n: Node3D = m._scene(noms[i % noms.size()]).instantiate()
		loge(n)
		Toon.appliquer(n, 0.02, false)
		var a := rng.randf() * TAU
		var r := rng.randf_range(17.0, 62.0)
		_allumer(n, 5.0 if i % 4 == 0 else 0.0)
		n.position = o + Vector3(cos(a) * r, rng.randf_range(-150.0, 26.0), sin(a) * r)
		n.rotation = Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU
		objets.append([n, Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.25, 0.9), rng.randf_range(-9.0, 7.0)])
	var nuages := _brumes(o, 34)
	var fond := OmniLight3D.new()
	fond.light_color = Color(0.6, 0.3, 1.0)
	fond.omni_range = 320.0
	fond.light_energy = 90.0
	_etincelles(o + Vector3(0, -60, 0), Vector3(50, 60, 50), 38.0, 900, Color(0.75, 0.7, 1.0))
	fond.position = o + Vector3(0, -150, 0)
	loge(fond)
	m._decor.visible = false
	await tourner("chute_a", func(t: float, u: float):
		for x in objets:
			x[0].position.y += float(x[3]) / IPS
			x[0].rotate(x[1], float(x[2]) / IPS)
		for x in nuages:
			x.position.y += 62.0 / IPS
			if x.position.y > o.y + 40.0:
				x.position.y -= 230.0
		var a := t * 0.22
		voir(o + Vector3(sin(a) * 6.0, 30.0 - 6.0 * u, cos(a) * 6.0), o + Vector3(sin(a + 1.4) * 14.0, -60.0, cos(a + 1.4) * 14.0), t, 0.35, t * 0.09))
	env.background_mode = Environment.BG_SKY
	m.nuages.montrer(true)
	m._decor.visible = true


## Quelqu'un rêvait encore là-dedans : les fenêtres sont restées allumées
func _allumer(n: Node3D, lampe := 0.0) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		for i in (mi as MeshInstance3D).get_surface_override_material_count():
			var s := (mi as MeshInstance3D).get_active_material(i) as ShaderMaterial
			if s and s.get_shader_parameter("force_lueur") != null and float(s.get_shader_parameter("force_lueur")) > 0.05:
				s = s.duplicate()
				s.set_shader_parameter("lueur", Color(1.0, 0.52, 0.16))
				s.set_shader_parameter("force_lueur", 5.0)
				(mi as MeshInstance3D).set_surface_override_material(i, s)
	if lampe > 0.0:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.55, 0.2)
		l.light_energy = lampe
		l.omni_range = 16.0
		l.position = Vector3(0, 3.0, 4.5)
		n.add_child(l)


## Poussière de rêve : des étincelles qui montent pendant qu'on tombe
func _etincelles(o: Vector3, boite: Vector3, vitesse: float, n: int, c: Color) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = boite
	pm.direction = Vector3.UP
	pm.spread = 4.0
	pm.gravity = Vector3.ZERO
	pm.initial_velocity_min = vitesse * 0.6
	pm.initial_velocity_max = vitesse
	pm.scale_min = 0.4
	pm.scale_max = 1.5
	pm.color = c
	g.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.22, 0.22)
	q.material = Vfx.mat_particule(true)
	g.draw_pass_1 = q
	g.amount = n
	g.lifetime = 6.0
	g.preprocess = 6.0
	g.visibility_aabb = AABB(-boite * 4.0, boite * 8.0)
	g.position = o
	g.set_meta("vu", true)
	loge(g)
	return g


func _brumes(o: Vector3, n: int) -> Array:
	var l: Array = []
	var q := QuadMesh.new()
	q.size = Vector2(46, 46)
	for i in n:
		var mt := StandardMaterial3D.new()
		mt.albedo_texture = Vfx.tex_doux()
		mt.albedo_color = Color(0.16, 0.18, 0.4, rng.randf_range(0.10, 0.26))
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mt.proximity_fade_enabled = true
		mt.proximity_fade_distance = 8.0
		var x := MeshInstance3D.new()
		x.mesh = q
		x.material_override = mt
		loge(x)
		var a := rng.randf() * TAU
		x.position = o + Vector3(cos(a) * rng.randf_range(8, 60), rng.randf_range(-190.0, 40.0), sin(a) * rng.randf_range(8, 60))
		l.append(x)
	return l


func _poussiere(p: Vector3, c := Color(0.2, 0.25, 0.42, 0.3)) -> void:
	for i in 5:
		var mt := StandardMaterial3D.new()
		mt.albedo_texture = Vfx.tex_doux()
		mt.albedo_color = c
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mt.billboard_keep_scale = true
		mt.proximity_fade_enabled = true
		mt.proximity_fade_distance = 3.0
		var x := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(7, 7)
		x.mesh = q
		x.material_override = mt
		loge(x)
		x.position = p
		var tw := x.create_tween().set_parallel()
		tw.tween_property(x, "position", p + Vector3(rng.randf_range(-9, 9), rng.randf_range(0.5, 4), rng.randf_range(-9, 9)), 2.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
		tw.tween_property(x, "scale", Vector3.ONE * rng.randf_range(1.8, 3.0), 2.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
		tw.tween_property(mt, "albedo_color:a", 0.0, 2.4)


## … et s'entassent : vraie physique
func plan_chute_b() -> void:
	bleue(2.0, Vector3(-0.55, -0.3, 0.75), 0.007)
	nappe(702.5, 0.16)
	rais(0.0035, Color(0.5, 0.52, 0.7), 160.0)
	var o := Vector3(0, 700, 0)
	m._decor.visible = false
	var terre := StaticBody3D.new()
	loge(terre)
	terre.position = o
	var fs := CollisionShape3D.new()
	fs.shape = WorldBoundaryShape3D.new()
	terre.add_child(fs)
	var pl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(900, 900)
	pl.mesh = pm
	var pt := StandardMaterial3D.new()
	pt.albedo_color = Color(0.05, 0.05, 0.08)
	pt.roughness = 0.9
	pl.material_override = pt
	terre.add_child(pl)
	# une vitre invisible : rien ne roule jusque sous l'objectif
	var vitre := CollisionShape3D.new()
	var vb := BoxShape3D.new()
	vb.size = Vector3(120, 400, 2)
	vitre.shape = vb
	vitre.position = Vector3(0, 200, -3.0)
	terre.add_child(vitre)
	var noms := ["maison_a", "maison_b", "maison_c", "maison_pierre", "tour", "charrette", "arbre_mort", "moulin", "puits", "eglise", "arche_ruine", "porte_bleue", "torii_rouge", "tonneau", "caisse"]
	var chocs: Array = []
	# ce qui reste des rêves tombés avant : tuiles, planches, pierres, à perte de vue
	for d in [[Vector3(0.9, 0.12, 0.35), Color(0.3, 0.22, 0.2), 1500], [Vector3(0.5, 0.35, 0.45), Color(0.2, 0.2, 0.28), 1500], [Vector3(2.6, 0.16, 0.3), Color(0.24, 0.17, 0.13), 700]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var bm := BoxMesh.new()
		bm.size = d[0]
		mm.mesh = bm
		mm.instance_count = d[2]
		for i in int(d[2]):
			var aa := rng.randf() * TAU
			var rr := 3.0 + pow(rng.randf(), 0.7) * 85.0
			mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))).scaled(Vector3.ONE * rng.randf_range(0.6, 1.7)), Vector3(cos(aa) * rr, rng.randf_range(0.0, 0.25), sin(aa) * rr)))
		var md := StandardMaterial3D.new()
		md.albedo_color = d[1]
		md.roughness = 0.85
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = md
		terre.add_child(mmi)
	_etincelles(o + Vector3(0, 10, -20), Vector3(45, 14, 35), 1.6, 260, Color(0.7, 0.75, 1.0))
	for i in 62:
		var c := RigidBody3D.new()
		loge(c)
		var n: Node3D = m._scene(noms[i % noms.size()]).instantiate()
		c.add_child(n)
		Toon.appliquer(n, 0.02, false)
		_allumer(n, 4.0 if i % 5 == 0 else 0.0)
		var ab := AABB()
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = (n.global_transform.affine_inverse() * (mi as MeshInstance3D).global_transform) * (mi as MeshInstance3D).get_aabb()
			ab = b if ab.size == Vector3.ZERO else ab.merge(b)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = ab.size * 0.82
		cs.shape = bs
		cs.position = ab.get_center()
		c.add_child(cs)
		c.mass = 40.0
		c.gravity_scale = 2.0
		c.contact_monitor = true
		c.max_contacts_reported = 1
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 19.0
		c.position = o + Vector3(cos(a) * r * 1.3, 6.0 + i * 4.6, sin(a) * r * 0.8 - 26.0)
		c.rotation = Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU
		c.angular_velocity = Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 1.6
		c.body_entered.connect(func(_x):
			if not c.has_meta("tombe") and c.linear_velocity.length() > 3.0:
				c.set_meta("tombe", true)
				_poussiere(c.global_position - Vector3(0, 1.5, 0))
				chocs.append(0.0))
	var l := OmniLight3D.new()
	l.light_color = Color(0.4, 0.5, 1.0)
	l.light_energy = 9.0
	l.omni_range = 80.0
	loge(l)
	l.position = o + Vector3(-34, 16, 14)
	# le tas a déjà commencé avant nous
	for i in 150:
		await get_tree().physics_frame
	await tourner("chute_b", func(t: float, u: float):
		for i in chocs.size():
			chocs[i] += 1.0 / IPS
		voir(o + Vector3(-17.0 + 9.0 * u, 1.5 + 2.5 * u, 37.0 - 8.0 * u), o + Vector3(0, 9.0 + 2.0 * u, -14.0), t, 0.05)
		for x in chocs.slice(-4):
			choc(x, 0.0, 0.12))
	m._decor.visible = true


func plan_monde_a() -> void:
	crepuscule(2.2, Vector3(0.55, -0.24, 0.7), 0.003)
	rais(0.0018, Color(0.9, 0.65, 0.55), 200.0)
	var c := biome(B.FORET)
	# du côté où l'horizon est le plus bas : la forêt, puis le ciel
	var mieux := INF
	var d := Vector2.RIGHT
	for i in 32:
		var a := Vector2.from_angle(i * TAU / 32.0)
		var pire := 0.0
		for k in range(4, 34):
			var q := c + a * k * 9.0
			pire = maxf(pire, (sol(q.x, q.y) - sol(c.x, c.y)) / (k * 9.0))
		if pire < mieux:
			mieux = pire
			d = a
	m._soleil.look_at_from_position(Vector3.ZERO, Vector3(-d.x, -0.2, -d.y).rotated(Vector3.UP, 0.5))
	await tourner("monde_a", func(t: float, u: float):
		voler(c - d * 46.0, c + d * 26.0, u, 13.0, 40.0, t, 0.06 - 0.1 * u, 1.0))


func plan_monde_b() -> void:
	crepuscule(2.0, Vector3(0.7, -0.25, 0.5), 0.0022)
	var c := biome(B.TOUNDRA)
	nappe(sol(c.x, c.y) + 3.0, 0.05)
	await tourner("monde_b", func(t: float, u: float):
		voler(c + Vector2(-60, 60), c + Vector2(45, -60), u, 16.0, 60.0, t, -0.1 + 0.16 * u, 6.0))


func plan_monde_c() -> void:
	crepuscule(2.2, Vector3(0.6, -0.26, 0.6), 0.002)
	nappe(sol(0, 0) + 6.0, 0.06)
	await tourner("monde_c", func(t: float, u: float):
		var a := 0.5 + 0.32 * u
		var r := 150.0 - 34.0 * u
		var p := Vector2(sin(a), cos(a)) * r
		voir(Vector3(p.x, sol(0, 0) + 34.0 - 6.0 * u, p.y), Vector3(0, sol(0, 0) + 15.0, 0), t, 0.12)
		_decor(cam.position))


func plan_monde_d() -> void:
	crepuscule(2.2, Vector3(0.75, -0.3, -0.35), 0.0018)
	m._soleil.light_energy *= 0.62      # les nuages restent dodus au lieu de brûler
	# l'île la mieux entourée
	var mieux: Vector3 = m._iles[0][0].position
	var note := 0
	for i in m._iles:
		var k := 0
		for j in m._iles:
			if (i[0] as Node3D).position.distance_to((j[0] as Node3D).position) < 160.0:
				k += 1
		if k > note:
			note = k
			mieux = i[0].position
	await tourner("monde_d", func(t: float, u: float):
		var a := 0.3 + 0.35 * u
		voir(mieux + Vector3(sin(a) * (58.0 - 16.0 * u), -16.0 + 14.0 * u, cos(a) * (58.0 - 16.0 * u)), mieux + Vector3(0, 3, 0), t, 0.15, 0.05)
		_decor(cam.position))


const CIEL_FENDU := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform float ouvert = 0.0;
uniform float temps = 0.0;
float h(float n) { return fract(sin(n) * 43758.5453); }
float br(float x) { float i = floor(x); float f = fract(x); return mix(h(i), h(i + 1.0), f * f * (3.0 - 2.0 * f)); }
void fragment() {
	float y = UV.y;
	float l = (br(y * 6.0) - 0.5) * 0.16 + (br(y * 23.0 + 9.0) - 0.5) * 0.05 + (br(y * 71.0) - 0.5) * 0.016;
	float d = abs(UV.x - 0.5 - l);
	float fin = smoothstep(0.0, 0.25, y) * smoothstep(1.0, 0.55, y);
	float w = 0.03 * ouvert * fin * (0.55 + br(y * 11.0 + temps * 0.7));
	float coeur = smoothstep(w, w * 0.55, d) * step(0.0005, w);
	float veines = 0.0;
	for (int i = 0; i < 5; i++) {
		float fi = float(i);
		float o = l + (h(fi * 7.0) - 0.5) * 2.0 * abs(y - h(fi + 3.0)) * 0.9 + (br(y * 40.0 + fi * 31.0) - 0.5) * 0.03;
		veines += smoothstep(0.0035, 0.0, abs(UV.x - 0.5 - o)) * smoothstep(0.42 * ouvert, 0.0, abs(y - h(fi + 3.0)));
	}
	float halo = exp(-d * 17.0) * 0.4 * ouvert * fin;
	// le bord brûle, l'intérieur est une lumière froide qui coule
	float bord = smoothstep(w * 0.45, w * 0.95, d) * coeur;
	float coule = 0.35 + 0.65 * br(y * 34.0 - temps * 5.0 + br(UV.x * 160.0) * 3.0);
	ALBEDO = mix(vec3(0.5, 0.62, 1.0) * (0.7 + 1.5 * coule), vec3(1.0, 0.97, 1.0) * 5.0, bord) * coeur
		+ vec3(0.8, 0.86, 1.0) * veines * 1.4 * ouvert + vec3(0.5, 0.52, 1.0) * halo;
}
"""


func _dechirure(p: Vector3, l: float, hh: float) -> ShaderMaterial:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(l, hh)
	mi.mesh = q
	var sh := Shader.new()
	sh.code = CIEL_FENDU
	var s := ShaderMaterial.new()
	s.shader = sh
	mi.material_override = s
	mi.position = p
	loge(mi)
	return s


## La Nuit blanche : le ciel se déchire au-dessus de la forêt
func plan_faim_a() -> void:
	var y := sol(0, 0)
	bleue(0.6, Vector3(-0.1, -0.3, 0.9), 0.003)
	nappe(y + 6.0, 0.05)
	var s := _dechirure(Vector3(-30.0, y + 250.0, -620.0), 620.0, 560.0)
	await tourner("faim_a", func(t: float, u: float):
		var k := lisse((t - 0.5) / 2.4)
		s.set_shader_parameter("ouvert", k)
		s.set_shader_parameter("temps", t)
		m._soleil.light_energy = 0.7 + 0.35 * k
		m._soleil.light_color = Color(0.55, 0.68, 1.0).lerp(Color(0.9, 0.95, 1.0), k)
		env.fog_light_color = Color(0.095, 0.145, 0.29).lerp(Color(0.26, 0.31, 0.43), k)
		# la ville dort sans dormir ; le ciel se fend derrière le donjon
		voir(Vector3(44.0 - 14.0 * u, y + 20.0 + 5.0 * u, 128.0 - 20.0 * u), Vector3(-10.0, y + 34.0 + 62.0 * lisse(u * 1.4), -120.0), t, 0.08, 0.04 * sin(t * 0.8))
		choc(t, 0.6, 0.35)
		_decor(cam.position))


func plan_faim_b() -> void:
	var y := sol(0, 0)
	bleue(1.05, Vector3(-0.1, -0.3, 0.9), 0.003)
	nappe(y + 6.0, 0.05)
	env.fog_light_color = Color(0.26, 0.31, 0.43)
	var s := _dechirure(Vector3(-30.0, y + 250.0, -620.0), 620.0, 560.0)
	var fils: Array = []
	for i in 10:
		fils.append([Vector3(rng.randf_range(-62, 62), 0, rng.randf_range(-70, 34)), rng.randf_range(0.0, 1.9)])
	plateau()
	await tourner("faim_b", func(t: float, u: float):
		s.set_shader_parameter("ouvert", 1.0 + 1.6 * u * u)
		s.set_shader_parameter("temps", t)
		# des fils de lumière tombent sur les toits
		for x in fils:
			if t >= x[1] and fmod(t - x[1], 0.6) < 1.0 / IPS:
				var q: Vector3 = x[0]
				q.y = sol(q.x, q.z) + 5.0
				Vfx.eclair(_plateau, Vector3(-30.0 + q.x * 0.3, y + 210.0, -420.0), q, Color(0.7, 0.78, 1.0), 0.13, 0.35)
				Vfx.flash(_plateau, q + Vector3.UP * 3.0, Color(0.85, 0.92, 1.0), 14.0, 40.0, 0.3)
		voir(Vector3(-24.0 + 16.0 * u, y + 30.0 - 9.0 * u, 92.0 - 20.0 * u), Vector3(-12.0, y + 40.0 + 14.0 * u, -120.0), t, 0.2, 0.08 - 0.12 * u)
		_decor(cam.position))


## Un boss du jeu dans son repaire, réveillé, éclairé par derrière
func _scene_boss(id: String, devant: Vector3) -> Array:
	plateau()
	var o: Vector3 = m.repaires.lieux[id]
	o.y = sol(o.x, o.z) + 0.1
	var b := boss(id, o, o + devant)
	for i in 4:
		await get_tree().physics_frame
	return [b, o]


## Le meilleur côté pour filmer : rien ne dépasse entre l'œil et le boss, et le sol monte doucement vers nous
var _vers := 0.0


func _bon_cote(o: Vector3, dist: float) -> float:
	var mieux := INF
	var r := 0.0
	for i in 32:
		var a := i * TAU / 32.0
		var d := Vector2(sin(a), cos(a))
		var fin := sol(o.x + d.x * dist, o.z + d.y * dist)
		var note := absf(fin - o.y) * 0.35 + minf(absf(a), TAU - absf(a)) * 0.3
		for k in 9:
			var u := (k + 1) / 10.0
			note += maxf(sol(o.x + d.x * dist * u, o.z + d.y * dist * u) - lerpf(o.y, fin, u) - 0.6, 0.0) * 2.0
		# derrière lui, de l'air : pas de falaise collée au dos
		for k in [40.0, 80.0, 140.0]:
			note += maxf(sol(o.x - d.x * k, o.z - d.y * k) - o.y - 6.0 - k * 0.12, 0.0) * 0.12
		if fin <= GenMonde.NIVEAU_EAU + 0.3:
			note += 20.0
		if note < mieux:
			mieux = note
			r = a
	return r


func _tourne(v: Vector3) -> Vector3:
	return v.rotated(Vector3.UP, _vers)


func _contre(o: Vector3, coul: Color, force: float, derriere: Vector3, jour := 1.7) -> void:
	var s := SpotLight3D.new()
	s.light_color = coul
	s.light_energy = force
	s.spot_range = 90.0
	s.spot_angle = 48.0
	s.shadow_enabled = true
	s.light_volumetric_fog_energy = 0.4
	loge(s)
	s.look_at_from_position(o + _tourne(derriere), o + Vector3(0, 6, 0))
	# et un peu de jour devant, sinon ce n'est qu'une ombre
	var f := OmniLight3D.new()
	f.light_color = coul.lerp(Color(0.55, 0.6, 1.0), 0.45)
	f.light_energy = jour
	f.omni_range = 75.0
	f.omni_attenuation = 0.6
	loge(f)
	f.position = o + _tourne(Vector3(-derriere.x * 2.2, 17.0, 30.0))


func _reveil_de(nom: String, id: String, dist: float, haut: float, vise: float, coul: Color) -> void:
	var o: Vector3 = m.repaires.lieux[id]
	o.y = sol(o.x, o.z)
	_vers = _bon_cote(o, dist)
	rouge(1.0, _tourne(Vector3(0.3, -0.35, 0.8)))
	_embraser(0.55)
	var r := await _scene_boss(id, _tourne(Vector3(0, 0, 45)))
	var b = r[0]
	_contre(r[1], coul, 60.0, Vector3(-6, 16, -34), 1.0)
	await tourner(nom, func(t: float, u: float):
		if t > 0.15 and b.etat == "dort":
			b._reveil()
		b._attente = 9.0
		var p := o + _tourne(Vector3(-dist * 0.35 + dist * 0.3 * u, haut, dist * (1.0 - 0.16 * u)))
		for k in 5:                         # jamais sous la colline, ni derrière elle
			var q := p.lerp(o, k * 0.12)
			p.y = maxf(p.y, sol(q.x, q.z) + 2.0)
		p.y = maxf(p.y, sol(p.x, p.z) + 1.0)
		voir(p, Vector3(b.global_position.x, o.y + vise, b.global_position.z), t, 0.04, 0.05)
		choc(t, 0.3, 0.22)
		_decor(cam.position))
	_vers = 0.0


func plan_monstres_a() -> void:
	await _reveil_de("monstres_a", "yeti", 47.0, 4.0, 12.0, Color(1.0, 0.35, 0.2))


func plan_monstres_b() -> void:
	await _reveil_de("monstres_b", "chene", 49.0, 4.0, 15.0, Color(1.0, 0.4, 0.12))


func plan_monstres_c() -> void:
	await _reveil_de("monstres_c", "kitsune", 46.0, 6.0, 9.0, Color(1.0, 0.3, 0.3))


func plan_grosh_a() -> void:
	rouge(1.4, Vector3(0.45, -0.4, 0.7))
	_embraser(0.55)
	var r := await _scene_boss("roi_gobelin", Vector3(0, 0, 17))
	var b = r[0]
	var o: Vector3 = r[1]
	_contre(o, Color(1.0, 0.5, 0.15), 70.0, Vector3(9, 15, -30))
	b._reveil()
	b._cri = 0.0
	b._attente = 9.0
	for i in 60:
		b._attente = 9.0
		await get_tree().physics_frame
	var coup := float(durees.grosh_a) * 0.36
	await tourner("grosh_a", func(t: float, u: float):
		if t >= coup - 0.95 * b._l and b.action == "":
			b._commencer("massue")
		var p := o + Vector3(-9.0 + 6.0 * u, 1.6, 43.0 - 5.0 * u)
		p.y = maxf(p.y, sol(p.x, p.z) + 0.8)
		voir(p, b.global_position + Vector3(0, 12.0, 0), t, 0.05, -0.06)
		if t >= coup and t < coup + 1.0 / IPS:
			for i in 6:
				_poussiere(b.global_position + Vector3(rng.randf_range(-6, 6), 1.0, 17.0), Color(0.42, 0.16, 0.09, 0.2))
		choc(t, coup, 0.9)
		_decor(cam.position))


func plan_hydre_a() -> void:
	_etoiles_vues = 0.0
	nuit(Color(0.015, 0.04, 0.05), Color(0.16, 0.34, 0.2), Color(0.08, 0.19, 0.13), 0.007, Color(0.8, 1.0, 0.7), 1.5, 0.7, Vector3(-0.4, -0.35, 0.8))
	var r := await _scene_boss("hydre", Vector3(2, 0, 22))
	var b = r[0]
	var o: Vector3 = r[1]
	_contre(o, Color(0.8, 0.95, 0.6), 42.0, Vector3(-10, 18, -30), 3.6)
	b._reveil()
	b._cri = 0.0
	b._pousser_cou()
	b._pousser_cou()
	for i in 110:
		b._tour_t = 9.0
		await get_tree().physics_frame
	await tourner("hydre_a", func(t: float, u: float):
		b._tour_t = 9.0
		for x in [[0.05, 1], [0.9, 3], [1.7, 0], [2.5, 2]]:
			var c: Dictionary = b._cous[x[1]]
			if t >= x[0] and t < x[0] + 1.0 / IPS + 0.001:
				b._ordre(c, "mord")
		cam.fov = 56.0
		voir(o + Vector3(-8.0 + 13.0 * u, 3.5 + 3.0 * u, 57.0 - 5.0 * u), o + Vector3(0, 17.5, 2.0), t, 0.06, 0.05 - 0.1 * u)
		cam.position.y = maxf(cam.position.y, sol(cam.position.x, cam.position.z) + 1.2)
		choc(t, 0.95, 0.35)
		choc(t, 1.8, 0.3)
		choc(t, 2.6, 0.3)
		_decor(cam.position))


## Un ciel de braise : sans lui, un dragon noir la nuit ne se voit pas
func _embraser(k := 1.0) -> void:
	var c := env.sky.sky_material as ProceduralSkyMaterial
	c.sky_top_color = Color(0.16, 0.02, 0.02) * k
	c.sky_horizon_color = Color(0.86, 0.27, 0.13) * k
	c.ground_horizon_color = c.sky_horizon_color
	c.sky_curve = 0.22
	env.fog_light_color = Color(0.27, 0.085, 0.13) * k
	env.adjustment_saturation = 0.8
	_densite = 0.0034


func plan_ryu_a() -> void:
	rouge(1.6, Vector3(0.2, -0.3, 0.9))
	_embraser()
	var r := await _scene_boss("ryu", Vector3(0, 0, 40))
	var b = r[0]
	var o: Vector3 = r[1]
	b._reveil()
	b._cri = 0.0
	b._nouvelle("charge")
	# il a pris son recul : il fond sur nous
	b._piste.clear()
	var dep := o + Vector3(-22, 112, -130)
	var gueule := OmniLight3D.new()          # la braise dans sa gueule
	gueule.light_color = Color(1.0, 0.45, 0.15)
	gueule.light_energy = 6.0
	gueule.omni_range = 26.0
	loge(gueule)
	b.global_position = dep
	for i in 400:
		b._piste.append(dep + Vector3(sin(i * 0.05) * 9.0, i * 0.22, -i * 1.0))
	b._cap = Vector3(0.1, -0.2, 1.0).normalized()
	b._allure = 17.0
	b.set_physics_process(false)
	var but := o + Vector3(6, 24, 90)
	var suivi := [Vector3.INF]             # dans un tableau : la fonction du plan garde sa valeur d'une image à l'autre
	await tourner("ryu_a", func(t: float, u: float):
		for i in 3:
			b._t += 1.0 / 72.0
			b._gueule = lisse((u - 0.35) * 2.0)
			b._avancer_tete(1.0 / 72.0, but, 24.0, 1.4)
			b._enfiler()
		gueule.global_position = b.global_position + Vector3(0, -2.0, 7.0)
		var vu: Vector3 = b.global_position.lerp(o + Vector3(0, 40, -60), 0.2 * (1.0 - u))
		# il passe au-dessus de nous : la caméra lève les yeux, elle ne se retourne pas
		var oeil := o + Vector3(3.0, 7.0 + sol(o.x + 3.0, o.z + 44.0) - o.y, 44.0)
		if vu.z > oeil.z - 24.0:
			vu.z = oeil.z - 24.0
		vu.y = minf(vu.y, oeil.y + (oeil.z - vu.z) * 1.1)
		suivi[0] = vu if suivi[0] == Vector3.INF else (suivi[0] as Vector3).lerp(vu, 0.3)
		voir(oeil, suivi[0], t, 0.08, 0.12 * u)
		choc(t, float(durees.ryu_a) * 0.8, 0.8)
		_decor(cam.position))


func plan_ryu_b() -> void:
	rouge(1.6, Vector3(0.5, -0.3, 0.8))
	_embraser()
	var r := await _scene_boss("ryu", Vector3(0, 0, 0))
	var b = r[0]
	var o: Vector3 = r[1]
	cible.global_position = Danger.au_sol(o + Vector3(6, 0, 34))
	b._reveil()
	b._cri = 0.0
	b._nouvelle("souffle")
	b.global_position = o + Vector3(-8, 24, -26)
	for i in 100:
		await get_tree().physics_frame
	await tourner("ryu_b", func(t: float, u: float):
		if b.action != "souffle":
			b._nouvelle("souffle")
			b._at = 1.3
		b._at = minf(b._at, 3.0)             # le feu dure tant que le plan dure
		var p := cible.global_position + Vector3(20.0 - 10.0 * u, 3.0 + 5.0 * u, 22.0 - 6.0 * u)
		p.y = maxf(p.y, sol(p.x, p.z) + 1.5)
		voir(p, b.global_position.lerp(cible.global_position, 0.25), t, 0.08, -0.06)
		choc(fmod(t, 0.5), 0.0, 0.10)
		_decor(cam.position))


## En haut, les rêves pourrissent : le marais, les brumes, les bêtes
func plan_veille_c() -> void:
	_etoiles_vues = 0.0
	nuit(Color(0.015, 0.04, 0.05), Color(0.17, 0.32, 0.26), Color(0.12, 0.22, 0.19), 0.012, Color(0.65, 0.95, 0.8), 1.6, 0.7, Vector3(0.3, -0.35, 0.85))
	var lh: Vector3 = m.repaires.lieux.hydre
	var c := Vector2(lh.x, lh.z)
	nappe(sol(c.x, c.y) + 1.5, 0.12)
	# des carcasses, des arbres morts : le marais a mangé un rêve
	for x in [["os_geant", -5.0, -13.0, 1.6], ["os_geant", 9.0, -24.0, 2.6], ["os_geant", -16.0, -34.0, 3.0], ["arbre_mort", 5.0, -7.0, 1.3], ["arbre_mort", -9.0, -21.0, 1.7], ["arbre_mort", 15.0, -14.0, 1.6], ["arbre_mort", 1.0, -36.0, 2.0]]:
		var n: Node3D = m._scene(x[0]).instantiate()
		loge(n)
		Toon.appliquer(n, 0.02, false)
		n.position = Vector3(c.x + x[1], sol(c.x + x[1], c.y + x[2]) - 0.3, c.y + x[2])
		n.scale = Vector3.ONE * float(x[3])
		n.rotation.y = rng.randf() * TAU
	_contre(Vector3(c.x, lh.y, c.y - 16.0), Color(0.6, 1.0, 0.7), 50.0, Vector3(14, 14, -34), 1.1)
	await tourner("veille_c", func(t: float, u: float):
		var z := c.y + 6.0 - 9.0 * u
		voir(Vector3(c.x + 4.0 - 5.0 * u, sol(c.x, z) + 1.5, z), Vector3(c.x + 1.0, sol(c.x, c.y) + 4.5, c.y - 30.0), t, 0.04)
		_decor(cam.position))


## Le héros, seul au milieu des herbes noires
func _heros(p: Vector2, yaw: float, classe: String) -> void:
	h.fige = false
	h.gravite_nette(Vector3.UP)
	if h.classe != classe:
		h.changer_classe(classe)
	h.global_position = Vector3(p.x, m.gen.hauteur(p.x, p.y) + 0.3, p.y)
	h.velocity = Vector3.ZERO
	h.yaw_cam = yaw
	h._cap = yaw + PI
	h._cap_vise = yaw + PI
	h.visible = true
	m.combat.mana_illimitee = true
	m.combat.mana = m.combat.mana_max


func _sort(nom: String, point: Vector3) -> void:
	var c = m.combat
	c.maitrise.tout_debloque = true
	c.grilles[0] = Runes.grille_de(nom)
	c.recompiler()
	c.choisir(0)
	c.vise_force = point
	c.incante = 0.0
	c.charge = -1.0
	c.lancer()


## L'endroit le plus plat autour d'un point : la caméra peut tourner sans entrer dans une bosse
func _replat(c: Vector3) -> Vector3:
	var mieux := INF
	var o := c
	for i in 17:
		for j in 17:
			var x := c.x + (i - 8) * 7.0
			var z := c.z + (j - 8) * 7.0
			var y := sol(x, z)
			if y <= GenMonde.NIVEAU_EAU + 0.5:
				continue
			var bosse := 0.0
			for k in 12:
				for r in [2.5, 5.0, 9.0]:
					# derrière lui on craint les bosses ; devant, le sol peut descendre
					bosse = maxf(bosse, sol(x + sin(k * TAU / 12) * r, z + cos(k * TAU / 12) * r) - y)
			if bosse < mieux:
				mieux = bosse
				o = Vector3(x, y, z)
	return o


## Un sort qui monte dans la main du héros, sans jamais partir
func _incantation(sort: String, coul: Color, duree: float) -> Vector3:
	bleue(0.3, Vector3(0.45, -0.35, 0.8), 0.014)
	var o := _replat(m.repaires.lieux.yeti)
	_heros(Vector2(o.x, o.z), PI, "magicien")
	for i in 40:
		await get_tree().physics_frame
	o = h.global_position
	var vise := o + Vector3(0, 1.5, 40)
	h.regarder(vise)
	_sort(sort, vise)
	m.combat.incante_total = duree
	m.combat.incante = duree
	plateau()
	for k in 3:
		m.combat.magie.cercle_runes(o, 1.5 + k * 1.2, coul, duree + 1.0, 0.12 + k * 0.05, 2.6)
	var l := OmniLight3D.new()
	l.name = "main"
	l.light_color = coul
	l.omni_range = 9.0
	loge(l, _plateau)
	# la lumière vient de derrière : on devine le héros plus qu'on ne le voit
	var dos := SpotLight3D.new()
	dos.light_color = Color(0.5, 0.62, 1.0)
	dos.light_energy = 26.0
	dos.spot_range = 40.0
	dos.spot_angle = 30.0
	dos.shadow_enabled = true
	loge(dos, _plateau)
	dos.look_at_from_position(o + Vector3(5.0, 7.0, 13.0), o + Vector3(0, 1.0, 0))
	return o


func plan_ames_a() -> void:
	var o: Vector3 = await _incantation("Trou noir", Color(0.6, 0.3, 1.0), float(durees.ames_a) + 1.0)
	var l: OmniLight3D = _plateau.get_node("main")
	await tourner("ames_a", func(t: float, u: float):
		h.regarder(o + Vector3(0, 1.5, 40))
		# deux âmes : par instants, c'est l'autre
		var autre := (t > 1.0 and t < 1.13) or (t > 1.5 and t < 1.72) or t > 2.35
		if (h.classe == "aventurier") != autre:
			h.changer_classe("aventurier" if autre else "magicien")
			Vfx.onde(_plateau, h.global_position + Vector3.UP * 0.2, Color(0.3, 0.2, 0.5), 1.5, 0.3)
		var a := PI - 0.95 + 0.7 * lisse(u)
		var d := 4.6 - 1.6 * u
		var p := o + Vector3(sin(a) * d, 0.35 + 0.25 * u, cos(a) * d)
		p.y = maxf(p.y, sol(p.x, p.z) + 0.3)
		voir(p, o + Vector3(0, 1.5, 0), t, 0.02, 0.06 - 0.08 * u)
		l.global_position = h.main() + Vector3(0, 0.15, 0.3)
		l.light_energy = 2.0 + 0.7 * sin(t * 17.0) + 0.5 * sin(t * 29.0)
		_decor(cam.position))
	m.combat._interrompre()


func plan_ames_b() -> void:
	var o: Vector3 = await _incantation("Grosse boule de feu", Color(1.0, 0.42, 0.1), float(durees.ames_b) + 1.0)
	m._soleil.light_energy = 0.12
	var l: OmniLight3D = _plateau.get_node("main")
	await tourner("ames_b", func(t: float, u: float):
		h.regarder(o + Vector3(0, 1.5, 40))
		# au creux de la main
		var c := h.main()
		# par-dessus son épaule : on ne voit pas son visage, seulement ce qu'il tient
		var a := PI - 0.8 + 0.55 * lisse(u)
		var d := 3.4 - 1.3 * u
		var p := c + Vector3(sin(a) * d, -0.55 + 0.35 * u, cos(a) * d)
		p.y = maxf(p.y, sol(p.x, p.z) + 0.3)
		voir(p, c + Vector3(0, -0.1, 0), t, 0.01, 0.1 - 0.12 * u)
		flou(d + 1.0, 3.0, 0.1)
		l.global_position = c + Vector3(0, 0.2, 0.25)
		l.light_energy = 0.7 + 0.25 * sin(t * 17.0) + 0.15 * sin(t * 29.0)
		if fmod(t, 0.09) < 1.0 / IPS:
			Vfx.gerbe(_plateau, c, "magie", 1, 0.22, Color(0.7, 0.2, 0.03))
		_decor(cam.position))
	m.combat._interrompre()


func _duel(nom: String, id: String, sort: String, coul: Color, haut: float) -> void:
	var lieu: Vector3 = m.repaires.lieux[id]
	lieu.y = sol(lieu.x, lieu.z)
	_vers = _bon_cote(lieu, 42.0)
	rouge(1.4, _tourne(Vector3(0.4, -0.35, 0.8)))
	_embraser(0.6)
	var r := await _scene_boss(id, _tourne(Vector3(0, 0, 30)))
	var b = r[0]
	var o: Vector3 = r[1]
	var q := o + _tourne(Vector3(3.0, 0, 38.0))
	_heros(Vector2(q.x, q.z), _vers, "magicien")
	_contre(o, coul, 60.0, Vector3(-8, 18, -30))
	# une lampe derrière le héros : il se détache du sol
	var l := OmniLight3D.new()
	l.light_color = Color(0.6, 0.66, 1.0)
	l.light_energy = 2.4
	l.omni_range = 11.0
	loge(l)
	l.position = q + _tourne(Vector3(-3.0, 4.0, 3.5))
	b._reveil()
	for i in 40:
		b._attente = 9.0
		await get_tree().physics_frame
	h.regarder(b.milieu())
	_sort(sort, Danger.au_sol(o + _tourne(Vector3(0, 0, 15))) + Vector3(0, haut, 0))
	m.combat.incante = minf(m.combat.incante, 0.35)
	await tourner(nom, func(t: float, u: float):
		b._attente = 9.0
		if not is_instance_valid(b):
			return
		h.regarder(b.global_position)
		var p := h.global_position + _tourne(Vector3(-2.6 + 1.6 * u, 2.0 + 0.9 * u, 4.6 + 1.6 * u))
		p.y = maxf(p.y, sol(p.x, p.z) + 0.9)
		cam.fov = 54.0
		voir(p, b.global_position + Vector3(0, 8.5, 0), t, 0.04, -0.05)
		choc(t, 0.55, 0.3)
		choc(fmod(t, 0.6), 0.1, 0.10)
		_decor(cam.position))
	_vers = 0.0


func plan_appel_a() -> void:
	await _duel("appel_a", "yeti", "Trou noir", Color(0.4, 0.6, 1.0), 8.0)


func plan_appel_b() -> void:
	await _duel("appel_b", "chene", "Jugement", Color(1.0, 0.45, 0.15), 0.0)
