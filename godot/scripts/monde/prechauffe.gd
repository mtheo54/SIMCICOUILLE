class_name Prechauffe
extends RefCounted
## Demande du créateur : tout charger à l'ouverture, pour que plus rien ne se charge en jouant. La carte graphique ne fabrique un
## shader qu'au moment de dessiner ce qui s'en sert, et l'image se fige pendant ce temps (jusqu'à 14 s en entrant dans la ville du
## dessous, la toute première fois). Ici, derrière le rideau et sa barre, on bâtit la ville du dessous et on montre une fois à une
## caméra chaque matière, chaque créature, chaque robot, chaque grand boss du pays et chaque sort. Le résultat reste sur le disque :
## les fois suivantes, il ne reste guère que la construction de la ville.
## Seul seulement : à plusieurs, la partie de l'autre n'attend pas. Mesure : tools/essais/gels.gd.

const LOIN := 9.0                        # devant la caméra
const CIEL := 700.0
static var _garde: Array = []            # ce qui a été chargé une fois le reste

var monde: Node
var voile: Ascenseur.Voile
var cam: Camera3D
var _vu := {}


static func utile(_m: Node) -> bool:
	return not Reseau.actif and not Partie.en_visite and (not OS.has_environment("ONIRIQUE_ESSAI") or OS.has_environment("PRECHAUFFE")) and DisplayServer.get_name() != "headless"


func jouer(m: Node) -> void:
	monde = m
	var t0 := Time.get_ticks_msec()
	var e: Envers = m.envers
	var h: Heros = m.heros
	voile = e.voile
	voile.k = 1.0
	voile.avance = 0.0
	voile.petit = "tout se prépare maintenant : plus rien ne se chargera en jouant"
	e.occupe = true
	h.fige = true
	m.interface.visible = false
	m.menu.process_mode = Node.PROCESS_MODE_DISABLED
	var chasse: bool = m.menaces.actif
	m.menaces.actif = false
	m.combat._invuln = 600.0
	var ou := [h.global_position, h.yaw_cam, h.pitch_cam, h._cap]
	var muet := AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	var rythme := [DisplayServer.window_get_vsync_mode(), Engine.max_fps]      # sans attendre l'écran entre deux étapes
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_etape("début")
	cam = Camera3D.new()
	cam.fov = 70.0
	cam.far = 3000.0
	m.add_child(cam)

	await e.batir(0.02, 0.5, "LA VILLE DU DESSOUS SE CONSTRUIT")
	_etape("ville bâtie")
	voile.mot = "LES LUMIÈRES DE LA VILLE S'ALLUMENT"
	cam.make_current()
	e.entrer()
	e.visible = false                    # d'abord ses matières, une poignée à la fois : la barre avance au lieu de se figer
	cam.global_position = e.cab_depart.global_position + Vector3(0, 60, 0)
	await _vitrine(e, 0.5, 0.72)
	e.visible = true
	cam.global_position = e.cab_depart.global_position + Vector3(0, 3.5, 0)
	for k in 6:
		cam.rotation = Vector3(-0.1, k * TAU / 6.0, 0)
		await _image()
	m.habitants._bas_pret = true
	m.habitants._installer_bas()
	for k in 4:                            # les gens ordinaires, elles et eux, dans leurs habits
		var gens := Citadin.new()
		m.add_child(gens)
		await _montrer(gens.monter(k * 7 + 40, {"sex": "f" if k % 2 else "m", "hair": ["hair_simpleparted", "hair_long", "hair_buzzed", "hair_buns"][k], "beard": k == 2}))
	_etape("ville vue")
	voile.mot = "LES CRÉATURES SE RÉVEILLENT"
	cam.rotation = Vector3.ZERO
	var p := cam.global_position + Vector3(0, -1.5, -LOIN)
	for x in Robot.MODELES:
		await _montrer(e.rondes.apparaitre(x, p, 3))
	for x in e.rondes.repaires:
		await _montrer(e.rondes.appeler(x), 60.0)
	e.rondes.boss.clear()
	e.sortir()
	voile.avance = 0.78

	h.global_position = ou[0]
	cam.global_position = (ou[0] as Vector3) + Vector3(0, 3.0, 0)
	cam.rotation = Vector3(-0.12, 0, 0)
	p = cam.global_position + Vector3(0, -2.0, -LOIN)
	var noms := Monstre.ESPECES.keys()
	for i in noms.size():
		await _montrer(m.menaces.apparaitre(noms[i], p, 3))
		voile.avance = lerpf(0.78, 0.86, float(i) / noms.size())
	var elite: Monstre = m.menaces.apparaitre("gobelin", p, 3)
	Elite.de(elite, "vif")
	await _montrer(elite)
	for x in m.repaires.lieux:
		await _montrer(m.repaires.appeler(x), 60.0)
	m.repaires.vivants.clear()
	var divers := Node3D.new()             # le train, les familiers, les gardes, le stand et l'arène du ciel
	m.add_child(divers)
	divers.global_position = p
	for f in ["bb26000_corail", "fkc_stand", "employe_fkc", "familier_chat", "familier_dragon_tete", "familier_drone", "arme_ak47",
			"vehicule_vespa", "vehicule_gyropode", "vehicule_jet", "vehicule_brancard", "buisson"]:      # et les engins des arrivées dans l'arène
		var chemin := "res://assets/monde/%s.glb" % f
		if ResourceLoader.exists(chemin):
			var x: Node3D = (load(chemin) as PackedScene).instantiate()
			Toon.appliquer(x, 0.02, false)
			_garder(x)
			divers.add_child(x)
	Ruines.dalle(divers, Vector3.ZERO, Vector3(4, 1, 4))
	var cr := MeshInstance3D.new()           # la crinière de la bête (FURRY) : ses mèches se fabriquent ici, pas en plein combat
	for os: String in ["tete", "torse"]:
		if not Bete._mailles.has(os):
			Bete._mailles[os] = Bete._meches(os)
	cr.mesh = Bete._mailles.tete
	var mc := ShaderMaterial.new()
	mc.shader = load("res://shaders/criniere.gdshader")
	cr.material_override = mc
	divers.add_child(cr)
	for f in ["garde_seau", "archange", "archange_chef", "cherubin", "bombance", "roucoule", "majeste"]:
		var x: Node3D = (load("res://assets/arsenal/lowpoly/palais/%s.glb" % f) as PackedScene).instantiate()
		Toon.appliquer(x, 0.012, false, true, 0.05)
		_garder(x)
		divers.add_child(x)
	Palais.feu(divers, Vector3.ZERO, 1.0)
	await _vitrine(divers, 0.86, 0.87)
	divers.queue_free()
	var camp := Node3D.new()               # un camp de clan : sa bannière et chacun de ses bâtiments
	m.add_child(camp)
	camp.global_position = p
	for g in Clans.BATIS:
		Camp.poser(m, camp, [g, 0.0, 0.0, 0.0], p, {"blason": "etoile", "teinte": 3})
	await _vitrine(camp, 0.87, 0.88)
	camp.queue_free()
	_etape("créatures")
	voile.mot = "LES SORTS S'ÉCHAUFFENT"
	h.global_position = (ou[0] as Vector3) + Vector3.UP * CIEL      # très haut : ce qui traîne après finit de brûler loin de tout
	cam.global_position = h.global_position + Vector3(0, 3.0, 5.0)
	await _sorts(cam.global_position + Vector3(0, -2.0, -LOIN), 0.88, 1.0)
	m.combat.bouclier_pv = 0.0
	m.combat._bouclier_t = 0.0

	var rideau := CanvasLayer.new()          # l'image de la mort
	rideau.layer = 12
	var plein := ColorRect.new()
	plein.set_anchors_preset(Control.PRESET_FULL_RECT)
	plein.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plein.material = ShaderMaterial.new()
	(plein.material as ShaderMaterial).shader = load("res://shaders/mort.gdshader")
	rideau.add_child(plein)
	m.add_child(rideau)
	await _image()
	await _image()
	rideau.queue_free()

	_etape("sorts")
	DisplayServer.window_set_vsync_mode(rythme[0])
	Engine.max_fps = rythme[1]
	print("tout est prêt en %d ms (%s)" % [Time.get_ticks_msec() - t0, ", ".join(_etapes)])
	voile.avance = 1.0
	await _image()
	cam.queue_free()
	h.global_position = ou[0]
	h.velocity = Vector3.ZERO
	h.yaw_cam = ou[1]
	h.pitch_cam = ou[2]
	h._cap = ou[3]
	h.sans_lissage()
	h.pivot_cam.global_position = h.global_position + Vector3.UP * 1.55
	h.cam.make_current()
	h.fige = false
	m.combat.pv = m.combat.pv_max
	m.combat._invuln = 1.0
	m.menaces.actif = chasse
	m.interface.visible = true
	m.menu.process_mode = Node.PROCESS_MODE_ALWAYS
	m.messages._file.clear()
	m.ecran.eclaircir()                   # une éclipse, une tempête : le ciel était resté sombre
	Engine.time_scale = m.ecran.rythme
	AudioServer.set_bus_mute(0, muet)
	voile.mot = ""
	voile.petit = ""
	e.occupe = false


var _etapes: Array = []
var _t_etape := 0

func _etape(nom: String) -> void:
	if _t_etape > 0:
		_etapes.append("%s %.1f s" % [nom, (Time.get_ticks_msec() - _t_etape) / 1000.0])
	_t_etape = Time.get_ticks_msec()


func _image() -> void:
	await monde.get_tree().process_frame


## Une créature, immobile, le temps de deux images
func _montrer(n: Node3D, loin := 0.0) -> void:
	n.process_mode = Node.PROCESS_MODE_DISABLED
	n.global_position = cam.global_position + Vector3(0, -1.5 - loin * 0.1, -LOIN - loin)
	_garder(n)
	await _image()
	await _image()
	if is_instance_valid(n):               # trop loin du héros, son groupe a pu la renvoyer lui-même
		n.queue_free()


## Sans cela, une créature partie, son modèle quitterait la mémoire et serait relu sur le disque à la suivante
static func _garder(n: Node) -> void:
	for x in [n] + n.find_children("*", "", true, false):
		if x.scene_file_path != "":
			var s := load(x.scene_file_path)
			if not _garde.has(s):
				_garde.append(s)
		if x is MeshInstance3D and x.mesh and not _garde.has(x.mesh) and x.mesh.resource_path != "":
			_garde.append(x.mesh)


## Une copie de chaque assortiment (forme, matières) de cette branche, réduite à un mètre, devant la caméra. Quelques-uns par image.
func _vitrine(racine: Node, de: float, a: float) -> void:
	var l: Array = []
	for n in racine.find_children("*", "GeometryInstance3D", true, false):
		var c := _cle(n)
		if c != "" and not _vu.has(c):
			_vu[c] = true
			l.append(n)
	var t := Node3D.new()
	monde.add_child(t)
	t.global_position = cam.global_position
	var i := 0
	while i < l.size():
		var fin := Time.get_ticks_msec() + 30
		var ici: Array = []
		while i < l.size() and (ici.is_empty() or Time.get_ticks_msec() < fin) and ici.size() < 8:
			var g := _copie(l[i])
			t.add_child(g)
			var b := g.get_aabb()
			var e := 1.2 / maxf(b.size.length(), 0.01)
			g.transform = Transform3D(Basis.from_scale(Vector3.ONE * e), Vector3((ici.size() % 4 - 1.5) * 1.6, float(ici.size() / 4) * 1.6 - 0.8, -6.0) - b.get_center() * e)
			ici.append(g)
			i += 1
		await _image()
		await _image()
		for g in ici:
			g.queue_free()
		voile.avance = lerpf(de, a, float(i) / l.size())
	t.queue_free()


static func _cle(n: GeometryInstance3D) -> String:
	var l := [n.get_class(), n.material_override, n.material_overlay, n.cast_shadow]
	var m: Mesh = null
	if n is MeshInstance3D:
		m = n.mesh
	elif n is MultiMeshInstance3D and n.multimesh:
		m = n.multimesh.mesh
		l.append_array([n.multimesh.use_colors, n.multimesh.use_custom_data])
	elif n is GPUParticles3D:
		m = n.draw_pass_1
		l.append(n.process_material)
	else:
		return ""
	if m == null:
		return ""
	for i in m.get_surface_count():
		l.append(m.surface_get_material(i))
		if m is ArrayMesh:
			l.append((m as ArrayMesh).surface_get_format(i))
		if n is MeshInstance3D:
			l.append(n.get_surface_override_material(i))
	return str(l)


static func _copie(n: GeometryInstance3D) -> GeometryInstance3D:
	var g: GeometryInstance3D
	if n is MeshInstance3D:
		g = MeshInstance3D.new()
		g.mesh = n.mesh
		for i in n.get_surface_override_material_count():
			g.set_surface_override_material(i, n.get_surface_override_material(i))
	elif n is MultiMeshInstance3D:
		g = MultiMeshInstance3D.new()
		g.multimesh = n.multimesh
	else:
		g = GPUParticles3D.new()
		g.amount = 8
		g.process_material = n.process_material
		g.draw_pass_1 = n.draw_pass_1
		g.visibility_aabb = AABB(-Vector3.ONE, Vector3.ONE * 2.0)
	g.material_override = n.material_override
	g.material_overlay = n.material_overlay
	g.cast_shadow = n.cast_shadow
	return g


## Tous les sorts, lancés pour de vrai devant la caméra, puis cachés : ils s'éteignent d'eux-mêmes
func _sorts(p: Vector3, de: float, a: float) -> void:
	var m := monde
	var chez := [m, m.magie, m.sorts, m.menaces, m.ecran, m.heros]
	var avant := {}
	for n in chez:
		for x in n.get_children():
			avant[x] = true
	var sol: Vector3 = m.magie.sol_pres(p, p.y)
	if sol == Vector3.INF:
		sol = p
	for k in ["feu", "fumee", "etincelles", "magie", "ninja"]:
		Vfx.gerbe(m, p, k, 12, 0.5)
	Vfx.flash(m, p, Color.WHITE, 1.0, 5.0)
	Vfx.onde(m, sol, Color.WHITE, 3.0)
	Vfx.boule(m, p, Color.WHITE, 1.0)
	Vfx.eclair(m, p, p + Vector3.UP, Color.WHITE)
	Vfx.nombre(m, p, 12.0)
	m.magie.cercle_runes(sol, 1.5, Color.WHITE, 0.5)
	Distorsion.choc(m.magie, p, 2.0, 0.3)
	var i := 0
	for x in Runes.toutes():
		var r := Runes.compiler(Runes.grille_de(x.nom))
		m.magie.lancer(r, cam.global_position + Vector3(0, -0.6, -2.0), sol, null)
		m.magie.impact(p, r, 1.0)
		await _image()
		await _image()
		i += 1
		voile.avance = lerpf(de, a, float(i) / Runes.toutes().size() * 0.7)
	for k in 10:
		await m.get_tree().create_timer(0.2).timeout
		voile.avance = lerpf(de, a, 0.7 + 0.03 * k)
	for n in chez:
		for x in n.get_children():
			if not avant.has(x) and x != cam and x is Node3D:
				x.visible = false
