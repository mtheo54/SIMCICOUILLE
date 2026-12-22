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
var magie: Magie
var hud: HudArene
var forge: Forge
var horde: Horde
var fiche: Fiche
var _teinte: ColorRect
var _lumiere_base := {}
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
	magie = Magie.new()
	magie.name = "Magie"
	magie.sorts = sorts
	magie.arene = self
	magie.lanceur = joueur
	add_child(magie)
	joueur.magie = magie
	_personnages()
	horde = Horde.new()
	horde.name = "Horde"
	horde.joueur = joueur
	horde.arene = self
	add_child(horde)
	_interface()
	var args := _args()
	_lumiere_base = {"soleil": soleil.light_energy, "ambiance": env.ambient_light_energy, "ciel": env.background_energy_multiplier}
	if args.has("distorsion"):
		Distorsion.reglage = float(args.distorsion)
	if args.has("captures"):
		joueur.actif = false
		_captures(args.captures, args.get("scenario", "tout"))
	else:
		joueur.regler_vue(true)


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
	sky_mat.set_shader_parameter("turbidity", 9.0)
	sky_mat.set_shader_parameter("exposure", 0.32)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.42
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
	env.fog_light_color = Color(0.42, 0.42, 0.6)
	env.fog_density = 0.25
	env.fog_sky_affect = 0.1
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	env.adjustment_contrast = 1.06
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	soleil = DirectionalLight3D.new()
	# crépuscule : soleil bas et orangé, ombres longues ; les braseros, lampadaires et sorts ressortent
	soleil.light_color = Color(1.0, 0.62, 0.42)
	soleil.light_energy = 1.0
	soleil.shadow_enabled = true
	soleil.directional_shadow_max_distance = 90.0
	soleil.shadow_blur = 1.2
	soleil.rotation_degrees = Vector3(-17, -145, 0)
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
		c.setup(Human.look_for("mannequin-%d" % i, couleurs[i % 3]), false, ["batisseur", "combattant", "survivaliste", "artiste", "medecin"][i], 1 + i * 2)
		c.vaincu.connect(_vaincu)
		c.human.rotation.y = 0.0
		c._depart = c.global_position
	for i in 4:
		var e := Cible.new()
		e.name = "Ennemi%d" % i
		add_child(e)
		e.global_position = Vector3(-15 + i * 10.0, 0.05, -22)
		e.setup(Human.look_for("ennemi-%d" % i, Color(0.55, 0.05, 0.08)), true, ["combattant", "magicien", "policier", "athlete"][i], 4 + i * 2)
		e.vaincu.connect(_vaincu)
		e.joueur = joueur
		e._depart = e.global_position


## Un adversaire est vaincu : le joueur gagne de l'expérience selon son niveau
func _vaincu(c: Cible) -> void:
	if joueur:
		joueur.gagner_xp(25.0 + 15.0 * c.niveau * (1.5 if c.hostile else 1.0))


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
	# distorsion de la vision (ondes de choc, gravité, tourbillons) : en premier, elle relit l'image 3D brute
	var dist := Distorsion.new()
	cl.add_child(dist)
	# teinte (rouge de la singularité…) : multiplie les couleurs de l'écran
	_teinte = ColorRect.new()
	_teinte.set_anchors_preset(Control.PRESET_FULL_RECT)
	_teinte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_teinte.color = Color(1, 1, 1, 1)
	var cim := CanvasItemMaterial.new()
	cim.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	_teinte.material = cim
	_teinte.visible = false
	cl.add_child(_teinte)
	cl.add_child(_blanc)
	var copie := BackBufferCopy.new()
	copie.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	cl.add_child(copie)       # l'impact frame relit l'image déjà déformée et teintée
	cl.add_child(_impact)     # au-dessus du flash blanc : l'impact frame relit tout l'écran
	var cl2 := CanvasLayer.new()
	cl2.layer = 6
	add_child(cl2)
	hud = HudArene.new()
	hud.joueur = joueur
	cl2.add_child(hud)
	var cl3 := CanvasLayer.new()
	cl3.layer = 8
	cl3.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(cl3)
	forge = Forge.new()
	forge.joueur = joueur
	cl3.add_child(forge)
	fiche = Fiche.new()
	fiche.joueur = joueur
	cl3.add_child(fiche)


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


func basculer_horde() -> void:
	if horde.actif:
		horde.arreter()
		message("Fin de la horde", Color(1, 0.8, 0.5))
	else:
		horde.demarrer()


func ouvrir_fiche() -> void:
	if fiche and not fiche.visible and not forge.visible:
		fiche.ouvrir()


func ouvrir_forge() -> void:
	if forge and not forge.visible:
		forge.ouvrir()


## Le monde s'assombrit (éclipse, tempête) : niveau = part de lumière gardée, puis retour après « duree »
func assombrir(niveau: float, transition: float, duree: float) -> void:
	var tw := create_tween().set_parallel(true)
	tw.tween_property(soleil, "light_energy", _lumiere_base.soleil * niveau, transition)
	tw.tween_property(env, "ambient_light_energy", _lumiere_base.ambiance * niveau, transition)
	tw.tween_property(env, "background_energy_multiplier", _lumiere_base.ciel * maxf(niveau, 0.08), transition)
	tw.chain().tween_interval(duree)
	tw.chain().set_parallel(true)
	tw.tween_property(soleil, "light_energy", _lumiere_base.soleil, 1.5)
	tw.tween_property(env, "ambient_light_energy", _lumiere_base.ambiance, 1.5)
	tw.tween_property(env, "background_energy_multiplier", _lumiere_base.ciel, 1.5)


## Teinte tout l'écran (multiplication) pendant « duree » secondes
func teinte(c: Color, duree: float) -> void:
	_teinte.visible = true
	_teinte.color = Color(1, 1, 1, 1)
	var tw := create_tween()
	tw.tween_property(_teinte, "color", c, 0.35)
	tw.tween_interval(duree)
	tw.tween_property(_teinte, "color", Color(1, 1, 1, 1), 0.6)
	tw.tween_callback(func(): _teinte.visible = false)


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


func _cadrer(pos: Vector3, yaw: float, _dist := 0.0, pitch := -0.08) -> void:
	joueur.global_position = pos
	joueur.velocity = Vector3.ZERO
	joueur.yaw = yaw
	joueur.pitch = pitch
	joueur.regler_vue()
	joueur.human.rotation.y = yaw + PI


## Tourne le regard (première personne) vers un point
func _regarder(cible: Vector3) -> void:
	var d := cible - (joueur.global_position + Vector3.UP * 1.62)
	joueur.yaw = atan2(-d.x, -d.z)
	joueur.pitch = atan2(d.y, Vector2(d.x, d.z).length())


## Charge une recette dans l'emplacement 1, vise et lance. Rend la durée d'incantation.
func _sort(nom: String, cible: Vector3) -> float:
	joueur.grilles[0] = Runes.grille_de(nom)
	joueur.recompiler()
	joueur.choisir(0)
	joueur.vise_force = cible
	await get_tree().physics_frame
	joueur.surcharge = 0.0
	joueur.bloque = 0.0
	joueur.epuise = 0.0
	joueur._etourdi = 0.0
	joueur.pv = joueur.pv_max
	joueur.mana = joueur.mana_max
	joueur.lancer()
	return float(joueur.recette().contreparties.incantation)


## Efface les effets en cours (entre deux scénarios de capture)
func _nettoyer() -> void:
	for n in magie.get_children():
		n.queue_free()
	for n in sorts.get_children():
		n.queue_free()


func _captures(dossier: String, scenario: String) -> void:
	DirAccess.make_dir_recursive_absolute(dossier)
	for e in get_tree().get_nodes_in_group("cibles"):
		(e as Cible).hostile = false
	var liste := scenario.split(",")
	var tout := scenario == "tout"
	var veut := func(n: String) -> bool: return tout or n in liste
	# captures : maîtrise vierge (rien n'est lu ni écrit sur le disque), et tous les sorts permis sauf pour le scénario de progression
	joueur.maitrise = Maitrise.new()
	joueur.maitrise.tout_debloque = not liste.has("maitrise")
	joueur.recompiler()
	joueur.vise_force = Vector3(0, 0, -8)
	await _attendre(1.5)
	if veut.call("vue"):
		_cadrer(Vector3(0, 0.1, 9), 0.0, 20.0)
		await _attendre(0.6)
		await _photo(dossier, "01_vue_2d5")
	if veut.call("forge"):
		joueur.grilles[0] = Runes.grille_de("Tempête")
		joueur.recompiler()
		joueur.choisir(0)
		forge.rune_choisie = "eclats"
		forge.ouvrir()
		await _attendre(0.4)
		await _photo(dossier, "02_forge")
		forge.fermer()
		await _attendre(0.2)
	if veut.call("boule"):
		_cadrer(Vector3(1.0, 0.1, 3.5), 0.15)
		var inc: float = await _sort("Boule de feu", Vector3(4, 1.0, -4))
		await _attendre(inc + 0.55)
		await _photo(dossier, "03_boule_de_feu")
	if veut.call("tornade"):
		_nettoyer()
		await _attendre(1.2)
		_cadrer(Vector3(0, 0.1, -1.0), 0.0, 16.0)
		var inc: float = await _sort("Tornade glacée", Vector3(0, 0, -6))
		await _attendre(inc + 1.3)
		await _photo(dossier, "04_tornade_glacee")
		await _attendre(1.4)
		await _photo(dossier, "05_tornade_aspire")
	if veut.call("faille"):
		_nettoyer()
		await _attendre(1.2)
		_cadrer(Vector3(-12, 0.1, 6.0), 0.6, 13.0)
		var inc: float = await _sort("Faille", Vector3(-24, 0, -18))
		await _attendre(inc + 1.0)
		await _photo(dossier, "06_faille")
		# on marche dedans
		var d := (Vector3(-24, 0, -18) - joueur.global_position)
		d.y = 0.0
		d = d.normalized()
		for i in 40:
			if joueur.global_position.distance_to(Vector3(-24, 0, -18)) < 3.0:
				break
			joueur.global_position += d * 0.12
			await get_tree().physics_frame
		await _attendre(0.5)
		await _photo(dossier, "07_faille_traversee")
	if veut.call("tempete"):
		_nettoyer()
		await _attendre(1.2)
		_cadrer(Vector3(0, 0.1, 3.0), 0.0, 19.0)
		var inc: float = await _sort("Tempête", Vector3(0, 0, -8))
		await _attendre(inc + 1.5)
		await _photo(dossier, "08_tempete")
	if veut.call("lames"):
		_nettoyer()
		await _attendre(1.2)
		_cadrer(Vector3(-3, 0.1, -1.0), 0.0, 14.0)
		var inc: float = await _sort("Cercle de lames", Vector3(-1.5, 0, -8))
		await _attendre(inc + 0.62)
		await _photo(dossier, "09_cercle_de_lames")
	if veut.call("orbes"):
		_nettoyer()
		await _attendre(1.2)
		_cadrer(Vector3(0, 0.1, 2.0), 0.0, 15.0)
		var inc: float = await _sort("Orbes chercheurs", Vector3(0, 1, -8))
		await _attendre(inc + 0.45)
		await _photo(dossier, "10_orbes_chercheurs")
	if veut.call("singularite"):
		_nettoyer()
		await _attendre(1.2)
		_cadrer(Vector3(0, 0.1, 4.0), 0.0, 18.0)
		var inc: float = await _sort("Singularité", Vector3(0, 0, -7))
		await _attendre(inc + 0.9)
		await _photo(dossier, "11_singularite")
		await _attendre(0.68)
		await _photo(dossier, "12_singularite_tir")
	if veut.call("eclipse"):
		_nettoyer()
		await _attendre(1.2)
		_cadrer(Vector3(0, 0.1, 4.0), 0.0, 20.0)
		var inc: float = await _sort("Éclipse", Vector3(0, 0, -5))
		await _attendre(inc + 2.3)
		await _photo(dossier, "13_eclipse")
		await _attendre(1.25)
		await _photo(dossier, "14_eclipse_chute")
	if veut.call("soleil"):
		_nettoyer()
		await _attendre(1.2)
		_cadrer(Vector3(3, 0.1, 6.0), 0.0, 20.0)
		var inc: float = await _sort("Soleil ardent", Vector3(4, 0, -6))
		await _attendre(inc + 1.15)
		await _photo(dossier, "15_soleil_ardent")
		await _attendre(1.3)
		await _photo(dossier, "16_tapis_de_feu")
	if veut.call("jugement"):
		_nettoyer()
		await _attendre(1.2)
		_cadrer(Vector3(0, 0.1, 2.0), 0.0, 20.0)
		var inc: float = await _sort("Jugement", Vector3(-3, 0, -8))
		await _attendre(inc + 1.2)
		await _photo(dossier, "17_jugement")
	if veut.call("pics"):
		_nettoyer()
		await _attendre(1.2)
		_cadrer(Vector3(0, 0.1, 0.0), 0.0, 15.0)
		var inc: float = await _sort("Pics de givre", Vector3(3, 0, -8))
		await _attendre(inc + 0.8)
		await _photo(dossier, "18_pics_de_givre")
	if veut.call("bouclier"):
		_nettoyer()
		await _attendre(1.2)
		_cadrer(Vector3(0, 0.1, 6.0), 0.6, 9.0)
		var inc: float = await _sort("Bouclier de givre", Vector3(0, 0, 0))
		await _attendre(inc + 0.6)
		await _photo(dossier, "19_bouclier")
	if veut.call("trou_noir"):
		_nettoyer()
		await _attendre(1.2)
		_cadrer(Vector3(0, 0.1, 6.0), 0.0, 20.0)
		var inc: float = await _sort("Trou noir", Vector3(-2, 0, -7))
		await _attendre(inc + 3.0)
		await _photo(dossier, "20_trou_noir")
	if liste.has("main"):
		# gros plan sur la main qui se charge (niveau 10) : astre noir, lentille, aspiration
		_nettoyer()
		await _attendre(0.5)
		# le joueur vise vers la caméra : on voit sa main de face
		_cadrer(Vector3(0.0, 0.1, -6.0), 0.0, 7.5)
		var inc_m: float = await _sort("Fusion nucléaire", Vector3(1.5, 0, 14))
		await _attendre(inc_m * 0.55)
		await _photo(dossier, "m1_main_charge")
		await _attendre(inc_m * 0.38)
		await _photo(dossier, "m2_main_pleine")
	if liste.has("gravite"):
		# vérifie la loi du puits : l'attraction grandit de façon exponentielle en approchant du centre
		var c := Vector3(0, 0.5, 20)
		var boites: Array = []
		for d in [1.5, 3.0, 4.5, 6.0, 7.5]:
			var b := Objets.caisse(self, c + Vector3(d, 0.0, 0), 0.6)
			b.gravity_scale = 0.0
			boites.append([d, b])
		await get_tree().physics_frame
		var pu := sorts.puits(c, 8.0, 2.0, 60.0, 1.0, null, false)
		for i in 3:
			await get_tree().physics_frame
		for e in boites:
			var b: RigidBody3D = e[1]
			print("distance %.1f m : g = %5.1f m/s²  vitesse après 3 pas = %.3f m/s" % [e[0], pu.g(e[0]), b.linear_velocity.length()])
	if liste.has("cartoon"):
		# monstres de près : rendu dessin animé, anticipation et frappe
		joueur.mana_illimitee = true
		for c in get_tree().get_nodes_in_group("cibles"):
			if not (c is Monstre):
				(c as Node3D).visible = false
				(c as Node3D).process_mode = Node.PROCESS_MODE_DISABLED
				(c as Cible).remove_from_group("cibles")
		_cadrer(Vector3(0, 0.1, 6.0), 0.0, 0.0, -0.18)
		var esp := ["gobelin", "champignon", "oeil_volant", "cristallin"]
		for i in esp.size():
			var m := horde.apparaitre(esp[i], Vector3(-2.4 + i * 1.6, 0, 3.4), 1)
			m.joueur = null
		await _attendre(1.0)
		await _photo(dossier, "c1_bestiaire")
		for m in get_tree().get_nodes_in_group("monstres"):
			(m as Monstre).joueur = joueur
		await _attendre(0.75)
		await _photo(dossier, "c2_charge")
		await _attendre(0.3)
		await _photo(dossier, "c3_anticipation")
		await _attendre(0.25)
		await _photo(dossier, "c4_frappe")
		joueur.frapper()
		await _attendre(0.12)
		await _photo(dossier, "c5_coup_recu")
		for m in get_tree().get_nodes_in_group("monstres"):
			m.queue_free()
		await _attendre(0.3)
	if liste.has("maitrise"):
		var ma: Maitrise = joueur.maitrise
		joueur.mana_illimitee = true
		for c in get_tree().get_nodes_in_group("cibles"):
			if not (c is Monstre):
				(c as Node3D).visible = false
				(c as Node3D).process_mode = Node.PROCESS_MODE_DISABLED
				(c as Cible).remove_from_group("cibles")
		_cadrer(Vector3(0, 0.1, 12.0), 0.0, 0.0, -0.06)
		# un sort avancé est verrouillé tant que ses sorts de base ne sont pas assez maîtrisés
		joueur.grilles[1] = Runes.grille_de("Tornade de feu")
		joueur.recompiler()
		joueur.choisir(1)
		joueur.lancer()
		await _attendre(0.4)
		await _photo(dossier, "m1_verrouille")
		# boule de feu niveau 1 : petite et simple
		joueur.choisir(0)
		for i in 3:
			horde.apparaitre(["gobelin", "champignon", "cristallin"][i], Vector3(-3.0 + i * 3.0, 0, 2.0), 1).joueur = null
		await _attendre(0.5)
		_regarder(Vector3(0, 0.8, 2.0))
		joueur.vise_force = Vector3(0, 0.8, 2.0)
		joueur.lancer()
		await _attendre(0.22)
		await _photo(dossier, "m2_boule_m1")
		await _attendre(1.5)
		# l'usage la fait progresser : maîtrise 3 → charge infinie
		var avant := ma.niveau("Boule de feu")
		joueur._xp_sort("Boule de feu", Maitrise.xp_requise(1) + Maitrise.xp_requise(2) + 1.0, ["feu"])
		print("    maîtrise boule de feu : %d -> %d" % [avant, ma.niveau("Boule de feu")])
		await _attendre(0.3)
		await _photo(dossier, "m3_niveau_atteint")
		await _attendre(1.2)
		# charge : clic maintenu ; la boule grossit, change de couleur, prend de la masse
		joueur.force_clic = true
		joueur.lancer()
		await _attendre(1.2)
		await _photo(dossier, "m4_charge_1s")
		await _attendre(2.4)
		await _photo(dossier, "m5_charge_3s")
		await _attendre(2.5)
		await _photo(dossier, "m6_charge_6s")
		print("    charge : %.1f s" % joueur.charge)
		joueur.force_clic = false
		await _attendre(0.2)
		await _photo(dossier, "m7_boule_chargee")
		await _attendre(0.5)
		await _photo(dossier, "m8_impact_charge")
		await _attendre(1.5)
		_nettoyer()
		# maîtrise 10 : un projectile de plus, éclats, et une singularité à l'impact
		ma.regler("Boule de feu", 10)
		joueur.recompiler()
		for i in 5:
			horde.apparaitre(["gobelin", "champignon", "gobelin", "oeil_volant", "champignon"][i], Vector3(-4.0 + i * 2.0, 0, 1.0 + (i % 2)), 1).joueur = null
		await _attendre(0.5)
		joueur.force_clic = true
		joueur.lancer()
		await _attendre(2.0)
		joueur.force_clic = false
		await _attendre(0.5)
		await _photo(dossier, "m9_singularite")
		await _attendre(0.8)
		await _photo(dossier, "m10_singularite_b")
		joueur.vise_force = Vector3.INF
		# Forge : fiche du sort avec rang et maîtrise
		await _attendre(1.0)
		ouvrir_forge()
		await _attendre(0.4)
		await _photo(dossier, "m11_forge")
		if forge.has_method("fermer"):
			forge.fermer()
		_nettoyer()
		for m in get_tree().get_nodes_in_group("monstres"):
			m.queue_free()
		await _attendre(0.5)
	if liste.has("fps"):
		# première personne : vue, course rapide avec sauts enchaînés, glissade, incantation avec astre dans
		# la main, lancer, coup de bâton, et des monstres low poly qui chargent
		joueur.mana_illimitee = true
		for c in get_tree().get_nodes_in_group("cibles"):
			if not (c is Monstre):
				(c as Node3D).visible = false
				(c as Node3D).process_mode = Node.PROCESS_MODE_DISABLED
				(c as Cible).remove_from_group("cibles")
		# déplacements d'abord, sur un terrain dégagé (le long du mur sud)
		_cadrer(Vector3(-20, 0.1, 26.0), -PI * 0.5, 0.0, -0.05)
		joueur.force_entree = Vector2(0, 1)
		joueur.force_saut = true
		await _attendre(1.9)
		await _photo(dossier, "f2_course_saut")
		print("    sauts enchaînés : %.1f m/s, élan %.1f" % [Vector2(joueur.velocity.x, joueur.velocity.z).length(), joueur.elan])
		joueur.force_saut = false
		await _attendre(0.25)
		joueur.force_glisse = true
		await _attendre(0.22)
		await _photo(dossier, "f3_glissade")
		print("    glissade : %.1f m/s" % Vector2(joueur.velocity.x, joueur.velocity.z).length())
		joueur.force_glisse = false
		joueur.force_entree = Vector2.ZERO
		await _attendre(0.8)
		# puis les monstres low poly, qui attendent avant de charger
		_cadrer(Vector3(0, 0.1, 14.0), 0.0, 0.0, -0.12)
		var especes := ["gobelin", "champignon", "oeil_volant", "gobelin", "cristallin", "champignon", "gobelin"]
		for i in especes.size():
			var m := horde.apparaitre(especes[i], Vector3(-6.0 + i * 2.0, 0, -2.0 - (i % 3) * 2.5), 1)
			m.joueur = null
		await _attendre(0.8)
		await _photo(dossier, "f1_vue")
		for m in get_tree().get_nodes_in_group("monstres"):
			(m as Monstre).joueur = joueur
		await _attendre(0.9)
		await _photo(dossier, "f1b_charge")
		# incantation d'un gros sort : la main gauche monte, l'astre de gravité grossit dans la paume
		var proche := sorts._plus_proche(joueur.global_position, 30.0, {})
		var vise := proche.global_position if proche else joueur.global_position + Vector3(0, 0, -8)
		_regarder(vise + Vector3.UP * 0.5)
		joueur.grilles[0] = Runes.grille_de("Fusion nucléaire")
		joueur.recompiler()
		joueur.choisir(0)
		joueur.vise_force = vise
		joueur.lancer()
		await _attendre(joueur.incante_total * 0.7)
		await _photo(dossier, "f4_incantation")
		await _attendre(joueur.incante_total * 0.3 + 0.08)
		await _photo(dossier, "f5_lancer")
		joueur.vise_force = Vector3.INF
		await _attendre(2.6)
		await _photo(dossier, "f6_explosion")
		_nettoyer()
		await _attendre(1.0)
		# boule de feu dans un groupe de monstres
		_cadrer(Vector3(0, 0.1, 10.0), 0.0, 0.0, -0.1)
		for i in 5:
			horde.apparaitre(["gobelin", "champignon", "gobelin", "oeil_volant", "champignon"][i], Vector3(-2.0 + i, 0, 1.0 + (i % 2)), 1).joueur = null
		await _attendre(0.5)
		_regarder(Vector3(0, 0.6, 1.5))
		var inc: float = await _sort("Boule de feu", Vector3(0, 0.6, 1.5))
		await _attendre(inc * 0.4 + 0.05)
		await _photo(dossier, "f7_boule_lancee")
		await _attendre(0.25)
		await _photo(dossier, "f8_impact")
		await _attendre(1.2)
		# coup de bâton
		joueur.frapper()
		await _attendre(0.14)
		await _photo(dossier, "f9_coup_baton")
		await _attendre(1.0)
		# faille : en première personne c'est un vrai portail
		_nettoyer()
		_cadrer(Vector3(-8, 0.1, 12.0), 0.0, 0.0, -0.05)
		inc = await _sort("Faille", Vector3(-8, 0, 2))
		await _attendre(inc * 0.4 + 1.0)
		await _photo(dossier, "f10_faille")
		joueur.vise_force = Vector3.INF
	if liste.has("armures"):
		# les ennemis en armure, de près
		for i in 4:
			var e: Cible = get_node("Ennemi%d" % i)
			e.hostile = false
			e.global_position = Vector3(-4.5 + i * 3.0, 0.05, 2.0)
			e.human.rotation.y = 0.0
			e._depart = e.global_position
		_cadrer(Vector3(0, 0.1, 5.5), 0.0, 6.0)
		joueur.global_position = Vector3(0, 0.1, 5.5)
		await _attendre(1.0)
		await _photo(dossier, "armures_arene")
	if liste.has("arsenal"):
		# le joueur passe en revue l'arsenal Blender, en gros plan
		_cadrer(Vector3(0, 0.1, 10.0), PI, 4.5)
		joueur.human.rotation.y = 0.0
		for i in [1, 4, 5, 8]:
			joueur.equiper(i)
			await _attendre(0.5)
			await _photo(dossier, "arsenal_%d" % i)
	if liste.has("fiche"):
		joueur.gagner_xp(150.0)
		await _attendre(0.3)
		fiche.ouvrir()
		await _attendre(0.3)
		await _photo(dossier, "fiche_personnage")
		fiche.fermer()
		await _attendre(1.0)
		await _photo(dossier, "hud_mana")
	if liste.has("attraction"):
		# trou noir au milieu : on suit un ennemi debout et le joueur à 6 m pendant 2 s
		_cadrer(Vector3(0, 0.1, 6.0), 0.0, 18.0)
		var e: Cible = get_node("Ennemi1")
		e.hostile = false
		e.global_position = Vector3(5.5, 0.05, 0.0)
		joueur.global_position = Vector3(-6.0, 0.1, 0.0)
		await get_tree().physics_frame
		sorts._trou_noir(Vector3(0, 2.6, 0), 7, Sorts.mult(7))
		for i in 6:
			await _attendre(0.4)
			print("t=%.1f s  ennemi à %.2f m (ragdoll %s)  joueur à %.2f m" % [0.4 * (i + 1), Vector2(e.ragdoll.centre().x if e.ragdoll.actif else e.global_position.x, e.ragdoll.centre().z if e.ragdoll.actif else e.global_position.z).length(), e.ragdoll.actif, Vector2(joueur.global_position.x, joueur.global_position.z).length()])
	if liste.has("test"):
		_cadrer(Vector3(0, 0.1, 6.0), 0.0, 16.0)
		await _attendre(0.5)
		Distorsion.lentille(Vector3(0, 1, -2), 8.0, 2.0, 5.0, null, 0.05)
		await _attendre(0.5)
		await _photo(dossier, "test_lentille")
		_nettoyer()
	if liste.has("tn"):
		_nettoyer()
		await _attendre(1.0)
		_cadrer(Vector3(0, 0.1, 5.0), 0.0, 18.0)
		var inc_t: float = await _sort("Trou noir", Vector3(-1, 0, -6))
		await _attendre(inc_t + 2.6)
		await _photo(dossier, "d8_trou_noir")
	if veut.call("chocs") or liste.has("chocs"):
		# les moments où la distorsion se voit le mieux (scénario à lancer avec et sans --distorsion=0)
		_nettoyer()
		await _attendre(1.0)
		# la main qui se charge : un sort de niveau 10 crée un puits de gravité dans la paume
		_cadrer(Vector3(12.0, 0.1, 12.0), 0.6, 7.5)
		var inc: float = await _sort("Fusion nucléaire", Vector3(2, 0, -2))
		await _attendre(inc * 0.9)
		await _photo(dossier, "d0_main_gravite")
		await _attendre(inc * 0.1 + 3.0)
		_nettoyer()
		await _attendre(2.0)
		_cadrer(Vector3(1.0, 0.1, 3.5), 0.15)
		inc = await _sort("Boule de feu", Vector3(4, 1.0, -4))
		await _attendre(inc + 0.5)
		await _photo(dossier, "d1_explosion")
		_nettoyer()
		await _attendre(1.5)
		_cadrer(Vector3(0, 0.1, -1.0), 0.0, 16.0)
		inc = await _sort("Tornade glacée", Vector3(0, 0, -6))
		await _attendre(inc + 1.3)
		await _photo(dossier, "d2_tornade")
		_nettoyer()
		await _attendre(1.5)
		_cadrer(Vector3(0, 0.1, 4.0), 0.0, 18.0)
		inc = await _sort("Singularité", Vector3(0, 0, -7))
		await _attendre(inc + 1.0)
		await _photo(dossier, "d3_singularite_aspire")
		await _attendre(0.58)
		await _photo(dossier, "d4_singularite_tir")
		_nettoyer()
		await _attendre(2.5)
		_cadrer(Vector3(0, 0.1, 4.0), 0.0, 20.0)
		inc = await _sort("Éclipse", Vector3(0, 0, -5))
		await _attendre(inc + 2.3)
		await _photo(dossier, "d5_eclipse_gravite")
		await _attendre(1.72)
		await _photo(dossier, "d6_eclipse_onde")
		_nettoyer()
		await _attendre(2.0)
		_cadrer(Vector3(3, 0.1, 6.0), 0.0, 16.0)
		inc = await _sort("Tapis de feu", Vector3(3, 0, -1))
		await _attendre(inc + 2.0)
		await _photo(dossier, "d7_chaleur")
		_nettoyer()
		await _attendre(2.0)
		_cadrer(Vector3(0, 0.1, 5.0), 0.0, 18.0)
		inc = await _sort("Trou noir", Vector3(-1, 0, -6))
		await _attendre(inc + 2.6)
		await _photo(dossier, "d8_trou_noir")
	get_tree().quit()
