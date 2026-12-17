extends Node3D
## Scène principale : construit le monde (ciel, lumière, terrain, eau, nature, ville) puis lance le jeu.

var terrain: Terrain3D
var sun: DirectionalLight3D
var env: Environment
var camera: Camera3D
var city: City
var rig: CamRig
var builder: Builder
var hud: Hud
var walker: Walker
var districts := {}
var grass: Grass
var ground_control: Image      # carte des sols d'origine (pour remettre l'herbe quand on efface)
var _shot := ""          # mode capture : chemin de l'image à enregistrer
var _shot_cam := []
var _shot_ui := false
var _shot_walk := []
var _shot_drive := []
var _shot_throttle := false
var _shot_cars := []
var cars: Array[Car] = []
var car: Car                      # voiture conduite (ou null)
var _shot_tool := ""


func _ready() -> void:
	_parse_args()
	_build_environment()
	_build_terrain()
	_build_water()
	var t0 := Time.get_ticks_msec()
	var forest := Node3D.new()
	forest.name = "Forets"
	add_child(forest)
	var n := Trees.plant_forests(forest, self)
	print("Forêts : %d arbres en %d ms" % [n, Time.get_ticks_msec() - t0])
	t0 = Time.get_ticks_msec()
	var nature := Node3D.new()
	nature.name = "Nature"
	add_child(nature)
	var mist := Node3D.new()
	mist.name = "Brume"
	add_child(mist)
	if not "--no-mist" in OS.get_cmdline_user_args():
		print("Brume : %d nappes" % Mist.build(mist, self))
	if not "--no-nature" in OS.get_cmdline_user_args():
		print("Nature : %d rochers, buissons, fougères en %d ms" % [Props.scatter_nature(nature, self), Time.get_ticks_msec() - t0])
	t0 = Time.get_ticks_msec()
	city = City.new()
	city.name = "Ville"
	add_child(city)
	city.build()
	print("Ville prête en %d ms" % (Time.get_ticks_msec() - t0))
	if Game.me == "" or Game.member(Game.me).is_empty():
		Game.me = str(Game.members[0].id)
	t0 = Time.get_ticks_msec()
	for id in Game.slots:
		_add_district(str(id))
	print("Quartiers prêts en %d ms" % (Time.get_ticks_msec() - t0))
	_add_crowd()
	_park_cars()

	rig = CamRig.new()
	rig.world = self
	add_child(rig)
	camera = rig.cam
	builder = Builder.new()
	builder.world = self
	add_child(builder)
	walker = Walker.new()
	add_child(walker)
	var me := Game.member(Game.me)
	walker.setup(Human.look_for(Game.me, Color.from_string(str(Game.role_of(me).color), Color.GRAY)))
	walker.global_position = Vector3(0, Game.CITY_H + 2.0, 48)
	walker.set_physics_process(false)
	walker.visible = false
	if _shot == "" or _shot_ui:
		hud = Hud.new()
		hud.builder = builder
		hud.world = self
		add_child(hud)
	focus_member(Game.me)
	rig.snap()
	if _shot_cam.size() == 6:
		rig.cam.top_level = true
		rig.set_process(false)
		camera.global_position = Vector3(_shot_cam[0], _shot_cam[1], _shot_cam[2])
		camera.look_at(Vector3(_shot_cam[3], _shot_cam[4], _shot_cam[5]))
	if _shot_walk.size() >= 2:
		rig.focus(Vector3(_shot_walk[0], Game.CITY_H, _shot_walk[1]))
		rig.snap()
		start_walk()
		walker._yaw = _shot_walk[2] if _shot_walk.size() > 2 else 0.0
	for cs: PackedStringArray in _shot_cars:
		var sc := Car.create(cs[0], Car.COLORS[int(cs[4]) % Car.COLORS.size()] if cs.size() > 4 else Color("b3121b"))
		add_child(sc)
		sc.global_position = Vector3(float(cs[1]), Game.CITY_H + 0.06, float(cs[2]))
		sc.rotation.y = float(cs[3]) if cs.size() > 3 else 0.0
		sc.freeze = true
	if _shot_drive.size() >= 3:
		var c := Car.create(str(_shot_drive[0]), Car.COLORS[int(_shot_drive[3]) % Car.COLORS.size()] if _shot_drive.size() > 3 else Color("b3121b"))
		add_child(c)
		c.global_position = Vector3(float(_shot_drive[1]), Game.CITY_H + 0.3, float(_shot_drive[2]))
		c.rotation.y = float(_shot_drive[4]) if _shot_drive.size() > 4 else 0.0
		cars.append(c)
		start_walk()
		enter_car(c)
		if _shot_throttle:
			c.auto = 1.0
	if _shot_tool != "":
		var parts := _shot_tool.split(":")
		if parts[0] == "build":
			builder.choose_building(parts[1] if parts.size() > 1 else str(Game.catalogue[0].id))
		else:
			builder.set_tool(parts[0])
		get_viewport().warp_mouse(get_viewport().get_visible_rect().size * 0.5)
	if _shot != "":
		_take_shot()


func _add_district(id: String) -> void:
	var d := District.new()
	add_child(d)
	d.setup(id)
	districts[id] = d


## Les membres du serveur se promènent ou discutent sur la Grande Place.
func _add_crowd() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var anims := ["Idle_Loop", "Idle_Talking_Loop", "Idle_Talking_Loop", "Dance_Loop", "Idle_Loop"]
	var i := 0
	for m in Game.members:
		if str(m.id) == Game.me:
			continue
		var h := Human.new()
		add_child(h)
		h.setup(Human.look_for(str(m.id), Color.from_string(str(Game.role_of(m).color), Color.GRAY)))
		var group := i / 3
		var a := group * 1.9 + (i % 3) * 2.1
		var c := Vector3([-30.0, 30.0, -34.0, 34.0][group % 4], Game.CITY_H + 0.2, [44.0, 46.0, 58.0, 60.0][group % 4])
		h.position = c + Vector3(cos(a), 0, sin(a)) * 1.2
		h.look_at(c, Vector3.UP, true)
		h.play(anims[rng.randi() % anims.size()], 0.0)
		if h.anim:
			h.anim.seek(rng.randf() * 2.0, true)
		var tag := Label3D.new()
		tag.text = str(m.name)
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.position.y = 2.1
		tag.font_size = 40
		tag.pixel_size = 0.006
		tag.outline_size = 10
		tag.modulate = Color.from_string(str(Game.role_of(m).color), Color.WHITE).lightened(0.3)
		tag.visibility_range_end = 60.0
		h.add_child(tag)
		i += 1


func focus_member(id: String) -> void:
	if districts.has(id):
		rig.focus(districts[id].position, 230.0)
		Sfx.play("chime", 0.0)


func relocate(id: String) -> void:
	if districts.has(id):
		districts[id].queue_free()
		districts.erase(id)
	_add_district(id)
	focus_member(id)


func start_walk() -> void:
	builder.set_tool("walk")
	walker.visible = true
	walker.set_physics_process(true)
	# on apparaît au sol, là où regarde la caméra de la ville
	var p := rig.target
	p.y = maxf(ground_height(p.x, p.z), Game.CITY_H) + 1.5
	walker.global_position = p
	walker.velocity = Vector3.ZERO
	walker.activate(true)


func stop_walk() -> void:
	if car:
		exit_car()
	walker.activate(false)
	walker.set_physics_process(false)
	walker.visible = false
	rig.focus(walker.global_position)
	rig.cam.current = true


# ---------------------------------------------------------------- voitures
## Voitures garées le long des trottoirs (côté droit, dans le sens de la circulation).
func _park_cars() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var kinds := Car.SPECS.keys()
	var lines := city.street_lines()
	var half := City.ROAD_W * 0.5 + City.WALK_W
	var t0 := Time.get_ticks_msec()
	for horizontal: bool in [true, false]:
		for c: float in lines:
			for i in lines.size() - 1:
				var a: float = lines[i] + half + 9.0
				var b: float = lines[i + 1] - half - 9.0
				for side: float in [-1.0, 1.0]:
					var x := a
					while x < b:
						if rng.randf() < 0.045:
							var lane := c + side * (City.ROAD_W * 0.5 - City.GUTTER - 1.05)
							var pos := Vector3(x, 0, lane) if horizontal else Vector3(lane, 0, x)
							var dir := Vector3(-side, 0, 0) if horizontal else Vector3(0, 0, side)
							var k: String = kinds[rng.randi() % kinds.size()]
							if k == "sportive" and rng.randf() < 0.6:
								k = "berline"
							var car_ := Car.create(k, Car.COLORS[rng.randi() % Car.COLORS.size()])
							add_child(car_)
							car_.global_position = pos + Vector3(0, Game.CITY_H + 0.06, 0)
							car_.rotation.y = atan2(dir.x, dir.z) + rng.randf_range(-0.02, 0.02)
							car_.freeze = true
							cars.append(car_)
						x += 7.0
	print("Voitures garées : %d en %d ms" % [cars.size(), Time.get_ticks_msec() - t0])


func nearest_car(p: Vector3, max_d := 4.0) -> Car:
	var best: Car = null
	var bd := max_d
	for c in cars:
		var d := c.global_position.distance_to(p)
		if d < bd:
			bd = d
			best = c
	return best


func enter_car(c: Car) -> void:
	car = c
	walker.activate(false)
	walker.set_physics_process(false)
	walker.visible = false
	c.set_driving(true)
	Sfx.play_at("car_in", c.global_position)
	if hud:
		hud.toast("Au volant : Z/S accélérer et freiner, Q/D tourner, Espace frein à main, E pour sortir")


func exit_car() -> void:
	if car == null:
		return
	var c := car
	car = null
	c.set_driving(false)
	Sfx.play_at("car_out", c.global_position)
	walker.global_position = c.global_position - c.global_basis.x * 1.9 + Vector3.UP * 0.6
	walker.velocity = Vector3.ZERO
	walker.visible = true
	walker.set_physics_process(true)
	walker.activate(true)


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or k.physical_keycode != KEY_E:
		return
	if car:
		exit_car()
	elif walker.active:
		var c := nearest_car(walker.global_position)
		if c:
			enter_car(c)


func _parse_args() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			_shot = a.substr(7)
		elif a.begins_with("--cam="):
			for v in a.substr(6).split(","):
				_shot_cam.append(float(v))
		elif a.begins_with("--tool="):
			_shot_tool = a.substr(7)
		elif a == "--ui":
			_shot_ui = true
		elif a.begins_with("--drive="):
			_shot_drive.assign(a.substr(8).split(","))
		elif a.begins_with("--car="):
			_shot_cars.append(a.substr(6).split(","))
		elif a == "--throttle":
			_shot_throttle = true
		elif a.begins_with("--walk="):
			for v in a.substr(7).split(","):
				_shot_walk.append(float(v))


func _take_shot() -> void:
	# options de mesure : couper un poste de rendu pour voir ce qu'il coûte (--prof-grass, -sdfgi, -ssil, -shadow)
	var ua := OS.get_cmdline_user_args()
	var env: Environment = null
	for n in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		env = (n as WorldEnvironment).environment
	for a in ua:
		if a.begins_with("--prof-hide-class="):
			for c in get_children():
				if c.get_class() == a.substr(18) and c is Node3D:
					(c as Node3D).visible = false
		if a.begins_with("--prof-hide="):
			for nm in a.substr(12).split(","):
				var nd := find_child(nm, false, false)
				if nd:
					nd.visible = false
	if "--prof-list" in ua:
		for c in get_children():
			print("ENFANT ", c.name, " ", c.get_class(), " ", c.get_child_count())
	if "--prof-grass" in ua and grass:
		grass.process_mode = Node.PROCESS_MODE_DISABLED     # sinon l'herbe se rallume d'elle-même
		grass.visible = false
	if "--prof-sdfgi" in ua:
		env.sdfgi_enabled = false
	if "--prof-ssil" in ua:
		env.ssil_enabled = false
		env.ssao_enabled = false
	if "--prof-shadow" in ua:
		for n in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
			(n as DirectionalLight3D).shadow_enabled = false
	for i in 40:
		await get_tree().process_frame
	var t0 := Time.get_ticks_usec()
	for i in 60:
		await get_tree().process_frame
	var ms := (Time.get_ticks_usec() - t0) / 60000.0
	if car: print("VOITURE ", car.global_position, " vitesse %.1f km/h" % (car.linear_velocity.length() * 3.6), " roues au sol ", car.get_children().filter(func(n): return n is VehicleWheel3D and n.is_in_contact()).size())
	if walker.visible: print("MARCHEUR ", walker.global_position, " sol ", walker.is_on_floor(), " terrain ", ground_height(walker.global_position.x, walker.global_position.z))
	print("PERF %.1f ms/image (%.0f i/s) · appels de dessin %d · primitives %d" % [ms, 1000.0 / ms,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shot)
	print("CAPTURE ", _shot)
	get_tree().quit()


# ---------------------------------------------------------------- ciel et lumière
func _build_environment() -> void:
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.95
	env.tonemap_white = 8.0
	# illumination globale en temps réel : la lumière rebondit sur le sol, les façades, sous les arcades
	env.sdfgi_enabled = true
	env.sdfgi_use_occlusion = true
	env.sdfgi_cascades = 6
	env.sdfgi_min_cell_size = 0.2
	env.sdfgi_bounce_feedback = 0.6
	env.sdfgi_energy = 1.0
	env.sdfgi_y_scale = Environment.SDFGI_Y_SCALE_75_PERCENT
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.4
	env.ssao_detail = 0.8
	env.ssao_light_affect = 0.08
	env.ssil_enabled = true
	env.ssil_radius = 4.0
	env.ssil_intensity = 0.8
	env.ssr_enabled = true
	env.ssr_max_steps = 64
	env.ssr_depth_tolerance = 0.3
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.2
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	# brume : elle s'épaissit avec la distance (le lointain se fond dans un voile bleuté, ce qui permet d'alléger
	# les objets lointains) et avec l'altitude (les sommets se perdent dans les nuages).
	# Les nappes locales (forêts, montagne, lac) sont des volumes de brouillard volumétrique : voir mist.gd.
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 150.0        # premier plan net (vue de city-builder comprise)
	env.fog_depth_end = 2300.0         # au-delà de ~2 km, tout se fond dans la brume
	env.fog_depth_curve = 1.0
	env.fog_light_color = Color(0.7, 0.76, 0.84)
	env.fog_light_energy = 1.0
	env.fog_sun_scatter = 0.04
	env.fog_density = 0.92
	env.fog_height = 175.0
	env.fog_height_density = -0.0065
	env.fog_aerial_perspective = 0.45
	env.fog_sky_affect = 0.4
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.0005
	env.volumetric_fog_albedo = Color(0.92, 0.94, 1.0)
	env.volumetric_fog_anisotropy = 0.4
	env.volumetric_fog_length = 300.0
	env.volumetric_fog_detail_spread = 2.0
	env.volumetric_fog_gi_inject = 0.6
	env.volumetric_fog_sky_affect = 0.0
	env.volumetric_fog_ambient_inject = 0.7
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.04
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.9, 0.76)
	sun.light_energy = 2.7
	sun.light_angular_distance = 0.6        # pénombre douce et réaliste
	sun.light_volumetric_fog_energy = 1.6
	sun.rotation = Vector3(deg_to_rad(-30), deg_to_rad(-40), 0)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 500.0
	sun.directional_shadow_split_1 = 0.03
	sun.directional_shadow_split_2 = 0.1
	sun.directional_shadow_split_3 = 0.3
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_fade_start = 0.85
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.2
	sun.shadow_blur = 1.0
	add_child(sun)


# ---------------------------------------------------------------- terrain
func _build_terrain() -> void:
	var t0 := Time.get_ticks_msec()
	var maps := Land.build_maps()
	terrain = Terrain3D.new()
	terrain.name = "Terrain3D"
	terrain.free_editor_textures = false
	terrain.region_size = Terrain3D.SIZE_1024
	terrain.vertex_spacing = Land.SPACING
	terrain.mesh_lods = 7
	terrain.mesh_size = 48
	add_child(terrain)
	var mat := terrain.material
	mat.world_background = Terrain3DMaterial.NOISE   # relief procédural au-delà de la carte : l'horizon ne s'arrête pas
	mat.auto_shader_enabled = false            # chaque pixel porte ses deux sols (voir Land.build_maps)
	mat.set_shader_param("blend_sharpness", 0.75)
	mat.macro_variation_enabled = true
	# grandes variations de teinte (sur des centaines de mètres) : roches plus grises ou plus chaudes, prés plus ou moins verts
	mat.set_shader_param("macro_variation1", Color(0.86, 0.9, 0.95))
	mat.set_shader_param("macro_variation2", Color(1.0, 0.93, 0.84))
	mat.set_shader_param("noise1_scale", 0.012)
	mat.set_shader_param("noise2_scale", 0.03)
	mat.set_shader_param("macro_variation_slope", 0.6)
	mat.projection_enabled = true              # textures projetées de côté sur les falaises : plus d'étirement
	# relief réel : le maillage est subdivisé près de la caméra et déplacé selon la hauteur des textures
	terrain.tessellation_level = 3
	terrain.displacement_scale = 1.0
	terrain.displacement_sharpness = 0.5
	# taille d'un motif en mètres, relief (m), teinte
	var spec := {
		"grass": [3.2, 0.05, Color(1, 1, 1)], "rock": [7.0, 0.7, Color(0.8, 0.81, 0.84)],
		"forest": [3.0, 0.12, Color(0.75, 0.7, 0.62)], "gravel": [2.2, 0.08, Color(0.7, 0.66, 0.6)],
		"meadow": [3.6, 0.06, Color(1, 1, 1)], "darkgrass": [3.4, 0.06, Color(1, 1, 1)],
		"drygrass": [3.4, 0.05, Color(1, 1, 1)], "moss": [4.0, 0.05, Color(1, 1, 1)],
		"dirt": [3.0, 0.14, Color(0.85, 0.8, 0.74)], "earth": [4.0, 0.08, Color(0.85, 0.82, 0.76)],
		"forestmoss": [3.5, 0.12, Color(0.85, 0.85, 0.8)], "roots": [3.0, 0.16, Color(0.8, 0.76, 0.7)],
	}
	for i in Land.TEXTURES.size():
		var nm: String = Land.TEXTURES[i]
		var sp: Array = spec[nm]
		var ta := Terrain3DTextureAsset.new()
		ta.name = nm
		ta.albedo_texture = load("res://assets/textures/terrain/%s_alb_h.webp" % nm)
		ta.normal_texture = load("res://assets/textures/terrain/%s_nrm_r.webp" % nm)
		ta.uv_scale = 1.0 / float(sp[0])
		ta.displacement_scale = float(sp[1])
		ta.albedo_color = sp[2]
		ta.normal_depth = 1.3
		ta.ao_strength = 0.7
		ta.detiling_rotation = 0.35
		ta.detiling_shift = 0.25
		terrain.assets.set_texture_asset(i, ta)
	terrain.data.import_images([maps[0], maps[1], maps[2]], Vector3(-Land.HALF, 0, -Land.HALF), 0.0, 1.0)
	ground_control = maps[1]
	grass = Grass.new()
	grass.name = "Herbe"
	add_child(grass)
	grass.setup(terrain)
	print("Terrain prêt en %d ms" % (Time.get_ticks_msec() - t0))


## Sous les routes, chemins et bâtiments d'un quartier : de la terre (pas d'herbe 3D qui traverse).
## Ailleurs dans le quartier : le sol d'origine.
func paint_district_ground(d: District) -> void:
	var n := District.N
	var t := Game.TILE
	var bare := Terrain3DUtil.enc_base(Land.T_EARTH) | Terrain3DUtil.enc_overlay(Land.T_DIRT) | Terrain3DUtil.enc_blend(90)
	var path := Terrain3DUtil.enc_base(Land.T_EARTH) | Terrain3DUtil.enc_overlay(Land.T_GRASS) | Terrain3DUtil.enc_blend(40)
	var origin := d.position - Vector3(n * t * 0.5, 0, n * t * 0.5)
	var px := int(t / Land.SPACING)
	for tz in n:
		for tx in n:
			var kind := d.kind_at(tx, tz)
			for sz in px:
				for sx in px:
					var p := origin + Vector3(tx * t + sx * Land.SPACING, 0, tz * t + sz * Land.SPACING)
					var c: int
					if kind == "":
						var i := int((p.x + Land.HALF) / Land.SPACING)
						var j := int((p.z + Land.HALF) / Land.SPACING)
						c = Terrain3DUtil.as_uint(ground_control.get_pixel(i, j).r)
					elif kind == "tree":
						continue
					else:
						c = path if kind == "path" else bare
					terrain.data.set_control(p, c)
	terrain.data.update_maps(Terrain3DRegion.TYPE_CONTROL, true, false)
	if grass:
		grass.refresh.call_deferred()


func ground_height(x: float, z: float) -> float:
	var h := terrain.data.get_height(Vector3(x, 0, z))
	return Land.height(x, z) if is_nan(h) else h


# ---------------------------------------------------------------- eau
func water_material(flow: Vector2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/water.gdshader")
	for k in ["normal_a", "normal_b"]:
		var nt := NoiseTexture2D.new()
		nt.width = 512
		nt.height = 512
		nt.seamless = true
		nt.as_normal_map = true
		nt.bump_strength = 3.0
		var fn := FastNoiseLite.new()
		fn.frequency = 0.02 if k == "normal_a" else 0.035
		fn.fractal_octaves = 3
		nt.noise = fn
		m.set_shader_parameter(k, nt)
	m.set_shader_parameter("flow", flow)
	return m


func _build_water() -> void:
	var still := water_material(Vector2.ZERO)
	for lk in [[Land.LAKE, Land.LAKE_R, Land.LAKE_LEVEL], [Land.POND, Land.POND_R, Land.POND_LEVEL]]:
		var disc := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(lk[1] * 3.0, lk[1] * 3.0)
		pm.subdivide_width = 8
		pm.subdivide_depth = 8
		disc.mesh = pm
		disc.material_override = still
		disc.position = Vector3(lk[0].x, lk[2], lk[0].y)
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(disc)
	_river_ribbon(Callable(Land, "river_x"), Callable(Land, "river_level"), Land.RIVER_W + 8.0, Land.LAKE.y - Land.LAKE_R * 0.5, Vector2(0.0, 0.05))
	_river_ribbon(Callable(Land, "creek_x"), Callable(Land, "creek_level"), Land.CREEK_W + 5.0, Land.POND.y - Land.POND_R * 0.5, Vector2(0.0, 0.06))


func _river_ribbon(fx: Callable, fy: Callable, w: float, z_end: float, flow: Vector2) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z := -Land.HALF
	var step := 6.0
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var first := true
	while z <= z_end:
		var x: float = fx.call(z)
		var dx: float = (float(fx.call(z + 1.0)) - x)
		var side := Vector2(1.0, -dx).normalized() * (w * 0.5)
		var y: float = fy.call(z)
		var l := Vector3(x - side.x, y, z - side.y)
		var r := Vector3(x + side.x, y, z + side.y)
		if not first:
			st.set_normal(Vector3.UP)
			for v in [prev_l, prev_r, r, prev_l, r, l]:
				st.add_vertex(v)
		prev_l = l
		prev_r = r
		first = false
		z += step
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = water_material(flow)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
