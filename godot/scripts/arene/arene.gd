extends Node3D
## L'arène de combat (scène res://scenes/arene.tscn) : cour pavée entourée de murs, ciel de fin de journée,
## objets physiques Jolt (caisses, tonneaux, tours de briques, vitres), mannequins et ennemis en ragdoll,
## joueur avec sorts et épée, interface, « impact frames » façon anime et hitstop.
##
## Captures automatiques (pour la doc) :
##   godot --path godot res://scenes/arene.tscn -- --captures=/chemin/dossier [--scenario=nom]

const TAILLE := 64.0

signal bombe_explosee

var joueur: Combattant
var sorts: Sorts
var hud: HudArene
var env: Environment
var soleil: DirectionalLight3D
var _impact: ColorRect
var _impact_mat: ShaderMaterial
var _blanc: ColorRect
var _impact_t := -1.0
var _impact_force := 1
var _hitstop := 0.0
var _secousse := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 7
	_environnement()
	_sol_et_murs()
	_decor()
	sorts = Sorts.new()
	sorts.name = "Sorts"
	sorts.arene = self
	add_child(sorts)
	_objets()
	joueur = Combattant.new()
	joueur.name = "Joueur"
	add_child(joueur)
	joueur.setup(Human.look_for("joueur-onirique", Color(0.15, 0.2, 0.45)))
	joueur.global_position = Vector3(0, 0.1, 12)
	joueur.yaw = 0.0
	joueur.sorts = sorts
	joueur.arene = self
	joueur.cam.current = true
	sorts.lanceur = joueur
	_personnages()
	_interface()
	var args := _args()
	if args.has("captures"):
		joueur.actif = false
		_captures(args.captures, args.get("scenario", "tout"))
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _args() -> Dictionary:
	var r := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			var kv := a.substr(2).split("=", true, 1)
			r[kv[0]] = kv[1]
	return r


# ---------------------------------------------------------------- monde

func _environnement() -> void:
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	sky_mat.set_shader_parameter("cloud_cover", 0.5)
	sky_mat.set_shader_parameter("turbidity", 6.0)
	sky_mat.set_shader_parameter("exposure", 0.45)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.6
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.9
	env.tonemap_white = 6.0
	env.ssao_enabled = true
	env.ssao_radius = 1.0
	env.ssao_intensity = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.3
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.set_glow_level(2, 1.0)
	env.set_glow_level(4, 0.8)
	env.set_glow_level(6, 0.5)
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 60.0
	env.fog_depth_end = 400.0
	env.fog_light_color = Color(0.62, 0.6, 0.66)
	env.fog_density = 0.25
	env.fog_sky_affect = 0.1
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	env.adjustment_contrast = 1.06
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	soleil = DirectionalLight3D.new()
	soleil.light_color = Color(1.0, 0.8, 0.6)
	soleil.light_energy = 1.6
	soleil.shadow_enabled = true
	soleil.directional_shadow_max_distance = 90.0
	soleil.shadow_blur = 1.2
	soleil.rotation_degrees = Vector3(-30, -140, 0)
	add_child(soleil)


func _sol_et_murs() -> void:
	var sol := StaticBody3D.new()
	sol.collision_layer = 1
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(TAILLE + 40, 1, TAILLE + 40)
	f.shape = b
	f.position.y = -0.5
	sol.add_child(f)
	add_child(sol)
	# pavés au centre, béton autour
	var centre := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(TAILLE, TAILLE)
	centre.mesh = pm
	var mp := Objets.mat_tex("cobble", Color(0.95, 0.9, 0.85), 0.35)
	mp.uv1_triplanar = false
	mp.uv1_scale = Vector3(TAILLE * 0.35, TAILLE * 0.35, 1)
	centre.material_override = mp
	add_child(centre)
	var tour := MeshInstance3D.new()
	var pm2 := PlaneMesh.new()
	pm2.size = Vector2(TAILLE + 40, TAILLE + 40)
	tour.mesh = pm2
	var mc := Objets.mat_tex("concrete", Color(0.8, 0.78, 0.76), 0.25)
	mc.uv1_triplanar = false
	mc.uv1_scale = Vector3(26, 26, 1)
	tour.material_override = mc
	tour.position.y = -0.02
	add_child(tour)
	# murs de briques avec créneaux
	var mm := Objets.mat_tex("bricks", Color(1, 0.92, 0.85), 0.5)
	var h := 5.0
	var demi := TAILLE * 0.5
	for i in 4:
		var mur := StaticBody3D.new()
		var mf := CollisionShape3D.new()
		var mb := BoxShape3D.new()
		mb.size = Vector3(TAILLE + 2, h, 1.2)
		mf.shape = mb
		mf.position.y = h * 0.5
		mur.add_child(mf)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = mb.size
		mi.mesh = bm
		mi.material_override = mm
		mi.position.y = h * 0.5
		mur.add_child(mi)
		for k in 22:
			var cr := MeshInstance3D.new()
			var cb := BoxMesh.new()
			cb.size = Vector3(1.4, 0.8, 1.3)
			cr.mesh = cb
			cr.material_override = mm
			cr.position = Vector3(-demi + 1.0 + k * (TAILLE / 21.5), h + 0.4, 0)
			mur.add_child(cr)
		add_child(mur)
		mur.rotation.y = i * PI * 0.5
		mur.position = Vector3(sin(i * PI * 0.5), 0, cos(i * PI * 0.5)) * (demi + 0.6)
	# piliers d'angle avec braseros
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var p := Vector3(sx * demi, 0, sz * demi)
			var col := MeshInstance3D.new()
			var cm := BoxMesh.new()
			cm.size = Vector3(2.4, 7.5, 2.4)
			col.mesh = cm
			col.material_override = Objets.mat_tex("concrete", Color(0.7, 0.68, 0.66), 0.6)
			col.position = p + Vector3.UP * 3.75
			add_child(col)
			_brasero(p + Vector3.UP * 7.5)


func _brasero(p: Vector3) -> void:
	var n := Node3D.new()
	add_child(n)
	n.position = p
	var feu := Vfx.feu_continu(n, 1.4)
	feu.amount = 50
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.2)
	l.light_energy = 3.0
	l.omni_range = 18.0
	l.position.y = 0.8
	n.add_child(l)


func _modele(chemin: String, pos: Vector3, rot := 0.0, echelle := 1.0, statique := true) -> Node3D:
	var ps := load(chemin) as PackedScene
	if ps == null:
		return null
	var m: Node3D = ps.instantiate()
	add_child(m)
	m.position = pos
	m.rotation.y = rot
	m.scale = Vector3.ONE * echelle
	if statique:
		# collision simple (boîte englobante) pour le décor
		var aabb := AABB()
		var premier := true
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			var a: AABB = (mi as MeshInstance3D).get_aabb()
			a = (mi as MeshInstance3D).transform * a
			aabb = a if premier else aabb.merge(a)
			premier = false
		var sb := StaticBody3D.new()
		var cf := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = aabb.size * 0.85
		cf.shape = bs
		cf.position = aabb.get_center()
		sb.add_child(cf)
		m.add_child(sb)
	return m


func _decor() -> void:
	var demi := TAILLE * 0.5
	# rochers moussus le long des murs
	for i in 14:
		var a := _rng.randf() * TAU
		var cote := _rng.randi() % 4
		var t := _rng.randf_range(-demi + 4, demi - 4)
		var p: Vector3 = [Vector3(t, 0, -demi + 2.5), Vector3(t, 0, demi - 2.5), Vector3(-demi + 2.5, 0, t), Vector3(demi - 2.5, 0, t)][cote]
		_modele("res://assets/props/roche_mousse_%d.glb" % (1 + i % 13), p, a, _rng.randf_range(1.0, 1.8))
	_modele("res://assets/props/rocher.glb", Vector3(-14, 0, -6), 0.6, 1.4)
	_modele("res://assets/props/rocher_long.glb", Vector3(15, 0, 4), 2.0, 1.2)
	for p in [Vector3(-9, 0, 9), Vector3(9, 0, 9), Vector3(-9, 0, -9), Vector3(9, 0, -9)]:
		var l := _modele("res://assets/props/lampadaire_ancien.glb", p, 0.0, 1.0)
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.78, 0.5)
		o.light_energy = 1.6
		o.omni_range = 10.0
		o.position = p + Vector3.UP * 3.6
		add_child(o)
	for i in 6:
		_modele("res://assets/props/buisson_%s.glb" % ["a", "b", "c", "d"][i % 4], Vector3(_rng.randf_range(-demi + 3, demi - 3), 0, [-demi + 3.5, demi - 3.5][i % 2]), _rng.randf() * TAU, 1.0, false)
	_modele("res://assets/props/banc.glb", Vector3(-4, 0, 22), PI, 1.0)
	_modele("res://assets/props/banc.glb", Vector3(4, 0, 22), PI, 1.0)


func _objets() -> void:
	# tours de briques
	Objets.tour(self, Vector3(-8, 0, -12), 9)
	Objets.tour(self, Vector3(-5.5, 0, -13), 7)
	Objets.tour(self, Vector3(7, 0, -14), 10)
	# pyramide de caisses
	var base := Vector3(4, 0, -4)
	for e in 4:
		for i in 4 - e:
			Objets.caisse(self, base + Vector3((i - (3 - e) * 0.5) * 0.92, 0.45 + e * 0.9, 0), 0.9, _rng.randf_range(-0.05, 0.05))
	# tonneaux
	for i in 7:
		Objets.tonneau(self, Vector3(-6 + (i % 4) * 0.75, 0.5 + (i / 4) * 0.97, -3.5 + (i % 2) * 0.1), [Color(0.7, 0.12, 0.08), Color(0.15, 0.3, 0.55), Color(0.2, 0.35, 0.18)][i % 3], i % 3 == 0)
	# vitres
	for i in 3:
		Objets.vitre(self, Vector3(-3 + i * 2.5, 1.2, -18), 0.0)
	# caisses éparses
	for i in 8:
		Objets.caisse(self, Vector3(_rng.randf_range(-20, 20), 0.4, _rng.randf_range(-20, 6)), _rng.randf_range(0.6, 1.0), _rng.randf() * TAU)


func _personnages() -> void:
	# mannequins d'entraînement en rang, et quatre ennemis qui attaquent
	var couleurs := [Color(0.6, 0.15, 0.1), Color(0.5, 0.35, 0.1), Color(0.25, 0.3, 0.35)]
	for i in 5:
		var c := Cible.new()
		c.name = "Mannequin%d" % i
		add_child(c)
		c.global_position = Vector3(-6 + i * 3.0, 0.05, -8)
		c.setup(Human.look_for("mannequin-%d" % i, couleurs[i % 3]), false)
		c.human.rotation.y = 0.0
		c._depart = c.global_position
	for i in 4:
		var e := Cible.new()
		e.name = "Ennemi%d" % i
		add_child(e)
		e.global_position = Vector3(-15 + i * 10.0, 0.05, -22)
		e.setup(Human.look_for("ennemi-%d" % i, Color(0.55, 0.05, 0.08)), true)
		e.joueur = joueur
		e._depart = e.global_position


func _interface() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 5
	add_child(cl)
	# impact frame : relit l'écran et le stylise (encre, négatif, rouge et noir, lignes de vitesse)
	_impact = ColorRect.new()
	_impact.set_anchors_preset(Control.PRESET_FULL_RECT)
	_impact.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_impact_mat = ShaderMaterial.new()
	_impact_mat.shader = load("res://shaders/impact.gdshader")
	_impact.material = _impact_mat
	_impact.visible = false
	_blanc = ColorRect.new()
	_blanc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blanc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blanc.color = Color(1, 0.97, 0.9, 0.0)
	cl.add_child(_blanc)
	cl.add_child(_impact)     # au-dessus du flash blanc : l'impact frame relit tout l'écran
	var cl2 := CanvasLayer.new()
	cl2.layer = 6
	add_child(cl2)
	hud = HudArene.new()
	hud.joueur = joueur
	cl2.add_child(hud)


# ---------------------------------------------------------------- effets d'écran

func message(t: String, c := Color.WHITE) -> void:
	if hud:
		hud.message(t, c)


## Impact frame : 1 = coup fort (négatif encre), 2 = énorme (négatif, puis rouge et noir, puis lignes).
func impact(pos: Vector3, force := 1) -> void:
	if _impact_t >= 0.0 and force <= _impact_force:
		return
	_impact_force = force
	_impact_t = 0.0
	var cam := get_viewport().get_camera_3d()
	var c := Vector2(0.5, 0.5)
	if cam and not cam.is_position_behind(pos):
		c = cam.unproject_position(pos) / get_viewport().get_visible_rect().size
	_impact_mat.set_shader_parameter("centre", c.clamp(Vector2.ZERO, Vector2.ONE))
	_impact_mat.set_shader_parameter("graine", randf() * 100.0)
	_impact.visible = true
	hitstop(0.09 if force == 1 else 0.16)


func hitstop(duree: float) -> void:
	_hitstop = maxf(_hitstop, duree)


func secousse(a: float, pos := Vector3.INF) -> void:
	if pos != Vector3.INF and joueur:
		a *= clampf(1.4 - joueur.global_position.distance_to(pos) / 40.0, 0.1, 1.0)
	_secousse = maxf(_secousse, a)


func flash_ecran(a: float) -> void:
	_blanc.color.a = a


func _process(dt: float) -> void:
	# le temps « réel » de l'effet ne dépend pas du ralenti
	var reel := dt / maxf(Engine.time_scale, 0.001)
	if _hitstop > 0.0:
		_hitstop -= reel
		Engine.time_scale = 0.04 if _hitstop > 0.0 else 1.0
	if _impact_t >= 0.0:
		_impact_t += reel
		var t := _impact_t
		var duree := 0.12 if _impact_force == 1 else 0.36
		var k := 1.0
		var mode := 0.0
		var lignes := 1.0
		if _impact_force >= 2:
			mode = 0.0 if t < 0.1 else (1.0 if t < 0.2 else 0.0)
			k = 1.0 if t < 0.2 else clampf(1.0 - (t - 0.2) / 0.16, 0.0, 1.0)
		else:
			k = 1.0 if t < 0.07 else clampf(1.0 - (t - 0.07) / 0.05, 0.0, 1.0)
		lignes = clampf(1.0 - t / duree, 0.0, 1.0)
		_impact_mat.set_shader_parameter("k", k)
		_impact_mat.set_shader_parameter("mode", mode)
		_impact_mat.set_shader_parameter("lignes", lignes)
		if t > duree:
			_impact_t = -1.0
			_impact_force = 0
			_impact.visible = false
	if _blanc.color.a > 0.0:
		_blanc.color.a = maxf(_blanc.color.a - reel * 1.6, 0.0)
	if joueur and joueur.cam:
		_secousse = maxf(_secousse - reel * 1.6, 0.0)
		var s := _secousse * _secousse * 0.35
		joueur.cam.h_offset = randf_range(-s, s)
		joueur.cam.v_offset = randf_range(-s, s)


# ---------------------------------------------------------------- captures d'écran automatiques

func _attendre(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _photo(dossier: String, nom: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(dossier.path_join(nom + ".png"))
	print("capture : ", nom)


func _cadrer(pos: Vector3, yaw: float, pitch: float, dist := 4.0) -> void:
	joueur.global_position = pos
	joueur.velocity = Vector3.ZERO
	joueur.yaw = yaw
	joueur.pitch = pitch
	joueur.bras.spring_length = dist
	joueur.human.rotation.y = yaw + PI


func _viser(cible: Vector3) -> void:
	# oriente la caméra pour que le viseur tombe sur la cible
	# la caméra est sur l'épaule droite : on corrige deux fois pour que le centre de l'écran tombe juste
	for i in 3:
		var droite := Vector3(cos(joueur.yaw), 0, -sin(joueur.yaw))
		var o := joueur.global_position + Vector3.UP * 1.6 + droite * 0.55
		var d := cible - o
		joueur.yaw = atan2(-d.x, -d.z)
		joueur.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	joueur.pivot.rotation = Vector3(joueur.pitch, joueur.yaw, 0)
	joueur.human.rotation.y = joueur.yaw + PI


func _sort(i: int, niv: int, cible: Vector3) -> void:
	joueur.choisir(i)
	joueur.niveaux[i] = niv
	_viser(cible)
	await get_tree().physics_frame
	joueur.surcharge = 0.0
	joueur.bloque = 0.0
	joueur.lancer()


func _captures(dossier: String, scenario: String) -> void:
	DirAccess.make_dir_recursive_absolute(dossier)
	for e in get_tree().get_nodes_in_group("cibles"):
		(e as Cible).hostile = false
	await _attendre(1.5)
	var tout := scenario == "tout"
	if tout or "vue" in scenario.split(","):
		_cadrer(Vector3(0, 0.1, 14), 0.0, -0.2, 4.2)
		await _attendre(0.6)
		await _photo(dossier, "01_arene")
	if tout or "feu" in scenario.split(","):
		_cadrer(Vector3(1.5, 0.1, 5.0), 0.2, -0.12, 3.6)
		await _attendre(0.3)
		await _sort(0, 7, Vector3(4, 1.2, -4))
		await _attendre(1.1)
		await _photo(dossier, "02_incantation_boule_de_feu")
		await _attendre(0.32)
		await _photo(dossier, "03_explosion")
		await _attendre(0.5)
		await _photo(dossier, "04_caisses_projetees")
	if tout or "eclair" in scenario.split(","):
		_cadrer(Vector3(0, 0.1, 0.0), 0.0, -0.1, 3.8)
		await _attendre(0.3)
		await _sort(1, 8, Vector3(0, 1.0, -8))
		await _attendre(1.75)
		await _photo(dossier, "05_eclair_en_chaine")
		await _attendre(1.2)
		await _photo(dossier, "06_ragdolls")
	if tout or "pilier" in scenario.split(","):
		_cadrer(Vector3(-2.5, 0.1, 5.0), 0.25, -0.05, 4.5)
		await _attendre(0.3)
		await _sort(2, 6, Vector3(-5.2, 0.0, -3.5))
		await _attendre(1.4)
		await _photo(dossier, "07_pilier")
	if tout or "trou_noir" in scenario.split(","):
		_cadrer(Vector3(0, 0.1, 6.0), 0.0, 0.02, 4.5)
		await _attendre(0.3)
		await _sort(3, 9, Vector3(-1, 0.0, -9))
		await _attendre(3.6)
		await _photo(dossier, "08_trou_noir")
		await _attendre(2.0)
		await _photo(dossier, "09_trou_noir_aspiration")
	if tout or "meteores" in scenario.split(","):
		_cadrer(Vector3(0, 0.1, 18.0), 0.0, 0.15, 5.0)
		await _attendre(0.3)
		await _sort(4, 8, Vector3(2, 0.0, -10))
		await _attendre(3.0)
		await _photo(dossier, "10_meteores")
	if tout or "impact" in scenario.split(","):
		# coup d'épée sur un mannequin : impact frame (négatif à l'encre, puis rouge et noir)
		_cadrer(Vector3(-2.6, 0.1, -6.3), 0.0, -0.05, 3.0)
		_viser(Vector3(-3, 1.0, -8))
		joueur.human.rotation.y = atan2(-0.4, -1.7)
		await _attendre(0.3)
		joueur.frapper()
		await _attendre(0.23)
		impact(Vector3(-3, 1.2, -8), 2)
		await _attendre(0.02)
		await _photo(dossier, "13_impact_negatif")
		await _attendre(0.1)
		await _photo(dossier, "14_impact_rouge")
		await _attendre(1.5)
	if tout or "bombe" in scenario.split(","):
		_cadrer(Vector3(0, 0.1, 20.0), 0.0, 0.25, 6.0)
		await _attendre(0.3)
		await _sort(5, 10, Vector3(0, 0.0, -16))
		await bombe_explosee
		await _attendre(0.03)
		await _photo(dossier, "11_bombe_impact_frame")
		await _attendre(0.25)
		await _photo(dossier, "11b_bombe_boule_de_feu")
		_cadrer(Vector3(-9, 0.1, 22.0), 0.0, 0.25, 4.5)
		_viser(Vector3(0, 17, -16))
		await _attendre(3.4)
		await _photo(dossier, "12_champignon")
	get_tree().quit()
