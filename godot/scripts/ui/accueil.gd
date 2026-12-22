extends Node3D
## Écran d'accueil : les quatre héros sur un îlot d'herbe (ils respirent, regardent autour d'eux), la caméra
## tourne lentement ; à gauche : jouer au monde du dessus, arène de combat, ancienne ville, qualité, quitter.

var _cam: Camera3D
var _t := 0.0
var _herosx: Array[Heros] = []


func _ready() -> void:
	Qualite.charger()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_decor()
	_interface()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--captures="):
			await get_tree().create_timer(2.5).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(a.substr(11).path_join("accueil.png"))
			get_tree().quit()


func _decor() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	var ciel := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.26, 0.5, 0.92)
	sm.sky_horizon_color = Color(0.85, 0.75, 0.9)
	sm.ground_horizon_color = Color(0.85, 0.75, 0.9)
	sm.ground_bottom_color = Color(0.3, 0.35, 0.5)
	ciel.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = ciel
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.5
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.95
	e.glow_enabled = true
	e.glow_intensity = 0.3
	we.environment = e
	add_child(we)
	var soleil := DirectionalLight3D.new()
	soleil.rotation = Vector3(-0.8, 0.9, 0)
	soleil.light_energy = 1.1
	soleil.shadow_enabled = true
	add_child(soleil)
	Qualite.appliquer(get_viewport(), null, null, null)
	# îlot d'herbe flottant
	var sol := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 7.0
	cy.height = 1.0
	cs.shape = cy
	cs.position.y = -0.5
	sol.add_child(cs)
	add_child(sol)
	var ile: Node3D = (load("res://assets/monde/ile_flottante.glb") as PackedScene).instantiate()
	add_child(ile)
	ile.position.y = -0.4
	Toon.appliquer(ile, 0.02, false)
	for d in [["arbre_rond", Vector3(-2.0, -0.1, -5.5), 1.0], ["cerisier", Vector3(5.5, -0.1, -4.5), 0.9], ["champi_geant", Vector3(-4.5, -0.1, -2.5), 0.6],
			["buisson_fleuri", Vector3(5.0, -0.1, 1.0), 0.9], ["fleurs", Vector3(3.5, -0.1, 3.0), 1.1], ["fleurs", Vector3(-0.5, -0.1, 3.2), 1.0]]:
		var o: Node3D = (load("res://assets/monde/%s.glb" % d[0]) as PackedScene).instantiate()
		add_child(o)
		o.position = d[1]
		o.scale = Vector3.ONE * float(d[2])
		Toon.appliquer(o, 0.02, false)
	# les quatre héros
	var classes := ["magicien", "aventurier", "athlete", "scientifique"]
	for i in classes.size():
		var h := Heros.new()
		add_child(h)
		var muette := Camera3D.new()
		add_child(muette)
		h.preparer(null, muette)
		h.actif = false
		h.changer_classe(classes[i])
		h.position = Vector3(-0.9 + i * 1.5, 0.2, 0.3 - absf(i - 1.5) * 0.4)
		h._cap = (i - 1.5) * 0.18
		_herosx.append(h)
	_cam = Camera3D.new()
	_cam.fov = 45.0
	add_child(_cam)
	_cam.make_current()


func _interface() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	var racine := MarginContainer.new()
	racine.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	racine.add_theme_constant_override("margin_left", 60)
	racine.add_theme_constant_override("margin_top", 60)
	racine.theme = ThemeOnirique.creer()
	cl.add_child(racine)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	racine.add_child(v)
	var t := ThemeOnirique.titre("ONIRIQUE", 64)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(t)
	v.add_child(ThemeOnirique.texte("Le monde du dessus : magie, villes médiévales, biomes au hasard.", 17))
	v.add_child(Control.new())
	v.add_child(ThemeOnirique.bouton("Jouer : monde du dessus", func(): get_tree().change_scene_to_file("res://scenes/monde.tscn"), 380))
	v.add_child(ThemeOnirique.bouton("Arène de combat", func(): get_tree().change_scene_to_file("res://scenes/arene.tscn"), 380))
	v.add_child(ThemeOnirique.bouton("Ancienne ville", func(): get_tree().change_scene_to_file("res://scenes/main.tscn"), 380))
	v.add_child(ThemeOnirique.texte("QUALITÉ", 15, ThemeOnirique.ACCENT))
	var q := ThemeOnirique.choix_qualite(func(): Qualite.appliquer(get_viewport(), null, null, null))
	v.add_child(q)
	v.add_child(ThemeOnirique.bouton("Quitter", func(): get_tree().quit(), 380))


func _process(dt: float) -> void:
	_t += dt
	var a := sin(_t * 0.12) * 0.5
	_cam.position = Vector3(sin(a) * 9.5 - 1.6, 1.9, cos(a) * 9.5)
	_cam.look_at(Vector3(-1.6, 1.15, 0), Vector3.UP)
	# de temps en temps, un héros saute sur place
	for i in _herosx.size():
		var h := _herosx[i]
		if _t > 3.0 and h.au_sol and fmod(_t + i * 2.3, 9.0) < dt:
			h.force_saut = true
