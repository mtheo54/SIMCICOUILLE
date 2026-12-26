class_name Envers
extends Node3D
## LE MONDE À L'ENVERS (SAKASA, 逆街) : de l'autre côté du sol des hommes, la pesanteur est inversée. Qui y descend se retrouve
## debout sous leurs pieds, dans une vraie ville bâtie à flanc de colline (voir Cite), sombre, trempée, éclairée au néon.
## On y va où l'on veut. Le style aussi change : matières photo, vraies lumières ; seul le héros reste dessiné, il vient d'ailleurs.
## Tout est construit à la première descente, puis gardé (invisible) quand on remonte.

const FOND := -1500.0                    # altitude de la rue du haut
const CYAN := Color(0.25, 0.88, 1.0)
const BLEU := Color(0.16, 0.36, 1.0)
const VIOLET := Color(0.56, 0.2, 1.0)
const MAUVE := Color(0.85, 0.35, 1.0)
const DEHORS := 4.75                     # moment du trajet où la caméra sort de la cabine
const PORTE := Vector3(0, 0.16, 29.6)    # la cabine du haut
## par niveau de qualité : reflets, lumière rebondie, brume en volume, portée des lampes, portée des détails
## portée du décor lourd : [rues, immeubles et roche, brume au moins]. Au-delà la brume a déjà tout mangé
const PORTEES := [[380.0, 700.0, 0.0042], [650.0, 1100.0, 0.0022], [0.0, 0.0, 0.0], [0.0, 0.0, 0.0]]
const NIVEAUX := [[false, false, false, 48.0, 0.42], [false, false, true, 105.0, 0.8], [true, false, true, 145.0, 1.0], [true, true, true, 190.0, 1.4]]

var monde: Monde
var heros: Heros
var cite: Cite
var circulation: Circulation
var route: RouteSkate                    # le circuit de skate où l'on roule, sinon le plus proche
var circuits: Array[RouteSkate] = []
var records_skate := {}
var etoiles_gardees: Array = []          # lues dans la sauvegarde, avant que la ville existe
var lune: Lune                           # Monsieur Lune, au ciel ou chez lui
var face: FaceCachee                     # son arène
var chez_lune := false                   # le héros est sur la face cachée
var _phases: Array = []                  # les neuf disques du cadran : un ou deux s'allument par service rendu
var police: Police
var neuve: VilleNeuve                    # bâtie une fois le jour levé
var rondes: Rondes                       # robots et boss
var env: Environment
var construit := false
var occupe := false                      # trajet ou transition en cours
var rails: Array = []
var cab_depart: Ascenseur
var cab_village: Ascenseur
var cab_retour: Ascenseur
var gare: Ascenseur                      # celui du village
var voile: Ascenseur.Voile
var cam: Camera3D
var quartier := 0                        # lieu où se trouve le héros (Plan.LIEUX)
var visites := {}
var _teintes: Array = []                 # couleurs du moment : brume, densité, nuages, ambiante
var _ciel: ShaderMaterial
var _chutes := {}                        # pluie, neige, braises, pollen : nuages de particules qui suivent le héros

# descente chronométrée (facultative : de la rue du haut au belvédère)
var phase := "pret"                      # pret, course, fini
var chrono := 0.0
var record := 0.0
var nouveau := false
var profondeur := 0.0
var pris := {}                           # éclats déjà ramassés (gardés dans la sauvegarde)
var _eclats: Array = []                  # positions
var _mm_eclats: MultiMesh
var _sur := Vector3(0, 0.3, 12)          # dernier sol sûr
var _sur_t := 0.0
var _t := 0.0
var _passer := false
var _soleil := []
var _lune := 0.62
var _eclair_t := 14.0
var _eclair := 0.0
var jour := 0.0                          # 0 : la nuit de toujours ; 1 : le jour s'est levé (Matin, Trame.jour)


func preparer(m: Monde) -> void:
	monde = m
	heros = m.heros
	position = Vector3(0, FOND, 0)
	visible = false
	var cl := CanvasLayer.new()
	cl.layer = 9
	add_child(cl)
	voile = Ascenseur.Voile.new()
	cl.add_child(voile)
	cam = Camera3D.new()
	cam.far = 3200.0
	add_child(cam)
	env = Cite.environnement()
	_ciel = env.sky.sky_material


## Rendu propre à ce monde (après les réglages de qualité)
func regler() -> void:
	var n: Array = NIVEAUX[Qualite.niveau]
	env.fog_aerial_perspective = 0.0
	env.ssr_enabled = n[0]
	env.ssr_max_steps = 56
	env.ssr_fade_in = 0.1
	env.ssil_enabled = n[1]
	env.ssil_intensity = 1.2
	env.volumetric_fog_enabled = n[2]
	env.volumetric_fog_density = 0.0055
	env.volumetric_fog_albedo = Color(0.7, 0.75, 0.9)
	env.volumetric_fog_length = 90.0
	env.volumetric_fog_ambient_inject = 0.25
	env.volumetric_fog_sky_affect = 0.0
	env.ssao_radius = 1.2
	env.ssao_intensity = 2.6
	if cite:
		for l in cite.lampes:
			l.distance_fade_begin = n[3]
			l.distance_fade_length = n[3] * 0.35
		for d in get_tree().get_nodes_in_group("cite_details"):
			(d as GeometryInstance3D).visibility_range_end = float(d.get_meta("fin")) * n[4]
			var mm: MultiMesh = (d as MultiMeshInstance3D).multimesh      # qualité basse : arbres, rochers et objets de rue simplifiés, même de près
			if not mm.has_meta("fin"):
				mm.set_meta("fin", mm.mesh)
			var voulu: Mesh = Leger.maille(mm.get_meta("fin"), 0.3) if Qualite.niveau == 0 else mm.get_meta("fin")
			if mm.mesh != voulu:
				mm.mesh = voulu
		var portee: Array = PORTEES[Qualite.niveau]
		for k in 2:
			for d in get_tree().get_nodes_in_group(["cite_rues", "cite_murs"][k]):
				(d as GeometryInstance3D).visibility_range_end = portee[k] + float(d.get_meta("large", 0.0))
		env.fog_density = maxf(env.fog_density, portee[2])
		_lampes_portee = 1e9 if Qualite.niveau == 3 else n[3] * 1.35 + 25.0
		_trier_lampes(true)
	RenderingServer.global_shader_parameter_set("cite_leger", 1.0 if Qualite.niveau == 0 else 0.0)
	if monde.cam:
		monde.cam.far = 3200.0
	get_viewport().use_occlusion_culling = visible
	monde._soleil.directional_shadow_max_distance = minf(monde._soleil.directional_shadow_max_distance, 150.0)
	_teintes = []


## Deux mille lampes : le moteur les passe toutes en revue à chaque image. Seules celles des environs restent allumées ;
## un quart est revu à chaque passage, tout de suite quand on arrive de loin.
var _lampes_portee := 1e9
var _lampes_tour := 0
var _lampes_t := 0.0
var _lampes_ici := Vector3.INF


func _trier_lampes(toutes := false) -> void:
	var c := get_viewport().get_camera_3d()
	if cite == null or c == null:
		return
	var ici := cite.to_local(c.global_position)
	toutes = toutes or ici.distance_squared_to(_lampes_ici) > 900.0
	_lampes_ici = ici if toutes else _lampes_ici.lerp(ici, 0.25)
	_lampes_tour = (_lampes_tour + 1) % 4
	var d2 := _lampes_portee * _lampes_portee
	for i in range(0 if toutes else _lampes_tour, cite.lampes.size(), 1 if toutes else 4):
		var l := cite.lampes[i]
		if not l.has_meta("ou"):
			l.set_meta("ou", cite.to_local(l.global_position))
		var oui := (l.get_meta("ou") as Vector3).distance_squared_to(ici) < d2
		if l.visible != oui:
			l.visible = oui


## Couleurs du lieu : ciel, brume, lumière ; elles glissent en deux secondes vers celles de l'endroit où l'on est
func _ambiance(p: Vector3, dt := 0.0) -> void:
	var l: Array = Plan.LIEUX[Cite.zone(p.x, p.z)]
	if dt <= 0.0 or _teintes.is_empty():
		_teintes = [l[5], l[6], l[7], l[8]]
	elif _teintes[0] == l[5] and _teintes[3] == l[8]:
		_teintes = [l[5], l[6], l[7], l[8]]
		return
	else:
		var k := minf(dt * 1.6, 1.0)
		_teintes[0] = (_teintes[0] as Color).lerp(l[5], k)
		_teintes[1] = lerpf(_teintes[1], l[6], k)
		_teintes[2] = (_teintes[2] as Color).lerp(l[7], k)
		_teintes[3] = (_teintes[3] as Color).lerp(l[8], k)
		if absf((_teintes[3] as Color).v - (l[8] as Color).v) < 0.002 and absf((_teintes[0] as Color).b - (l[5] as Color).b) < 0.001:
			_teintes = [l[5], l[6], l[7], l[8]]
	_peindre()


## De jour, chaque quartier garde un peu de sa couleur, dans la brume et dans l'ombre
func _peindre() -> void:
	if _teintes.is_empty():
		return
	var b: Color = _teintes[0]
	var a: Color = _teintes[3]
	var matin := sin(clampf(jour, 0.0, 1.0) * PI)      # rose et or pendant qu'il se lève
	var ciel := Color(0.5, 0.7, 0.95).lerp(b * 3.0, 0.14).lerp(Color(1.0, 0.62, 0.42), matin * 0.7)
	env.fog_light_color = b.lerp(ciel, jour)
	env.fog_density = lerpf(_teintes[1], float(_teintes[1]) * 0.17, jour)
	env.volumetric_fog_density = lerpf(0.0055, 0.0006, jour)
	env.ambient_light_color = a.lerp(Color(0.6, 0.72, 0.95).lerp(a, 0.2), jour)
	env.ambient_light_energy = lerpf(0.7, 1.15, jour)
	env.tonemap_exposure = lerpf(1.5, 1.22, jour)
	env.adjustment_enabled = jour > 0.0        # le plein jour est plus vif que le néon
	env.adjustment_saturation = lerpf(1.0, 1.28, jour)
	env.adjustment_contrast = lerpf(1.0, 1.06, jour)
	_ciel.set_shader_parameter("jour", jour)
	_ciel.set_shader_parameter("brume", b.lerp(ciel, jour))
	_ciel.set_shader_parameter("lueur", _teintes[2])
	_ciel.set_shader_parameter("couvert", 0.5)


func pluie() -> float:
	return 1.0 - jour


## Règle toute la lumière de la ville sur cette heure-là
func eclairer_jour(k: float) -> void:
	jour = k
	if lune:
		lune.visible = k < 0.98
	if not visible:
		return
	RenderingServer.global_shader_parameter_set("cite_pluie", pluie())
	_clair_de_ville()
	_peindre()
	if cite and (absf(k - _lampes_a) > 0.08 or k in [0.0, 1.0]) and k != _lampes_a:
		_lampes_a = k
		for l in cite.lampes:
			if not l.has_meta("force"):
				l.set_meta("force", l.light_energy)
			l.light_energy = float(l.get_meta("force")) * lerpf(1.0, 0.3, k)


var _lampes_a := 0.0


func _particules() -> void:
	# nom : [couleur, largeur, longueur, vitesse, dérive, nombre, direction]
	for d in [["pluie", Color(0.62, 0.74, 1.0, 0.2), 0.011, 0.85, 26.0, 0.0, 2600, Vector3(0.06, -1, 0.03)], ["neige", Color(0.95, 0.97, 1.0, 0.85), 0.035, 0.035, 2.2, 1.2, 2600, Vector3(0.2, -1, 0)],
			["braises", Color(1.0, 0.42, 0.08, 1.0), 0.028, 0.028, 1.6, 1.4, 260, Vector3(0.3, 1, 0)], ["pollen", Color(0.6, 1.0, 0.75, 0.9), 0.022, 0.022, 0.5, 0.9, 300, Vector3(0.3, 0.4, 0)], ["petales", Color(1.0, 0.62, 0.74, 0.95), 0.05, 0.05, 1.3, 1.3, 320, Vector3(0.6, -1, 0.2)],
			["cendres", Color(0.5, 0.48, 0.42, 0.7), 0.03, 0.03, 0.8, 1.5, 420, Vector3(0.7, 0.15, 0.2)]]:
		var gp := GPUParticles3D.new()
		gp.amount = d[6]
		gp.lifetime = 1.1 if d[0] == "pluie" else 5.0
		gp.preprocess = gp.lifetime
		gp.emitting = false
		gp.local_coords = false
		gp.visibility_aabb = AABB(Vector3(-60, -50, -60), Vector3(120, 100, 120))
		gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(20, 9, 20)
		pm.gravity = Vector3.ZERO
		pm.direction = d[7]
		pm.spread = 1.0 if d[0] == "pluie" else 25.0
		pm.initial_velocity_min = float(d[4]) * 0.8
		pm.initial_velocity_max = float(d[4]) * 1.25
		if d[5] > 0.0:
			pm.turbulence_enabled = true
			pm.turbulence_noise_strength = d[5]
			pm.turbulence_influence_max = 0.1
		pm.particle_flag_align_y = d[0] == "pluie"
		gp.process_material = pm
		var me := QuadMesh.new()
		me.size = Vector2(d[2], d[3])
		var ma := StandardMaterial3D.new()
		ma.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ma.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ma.albedo_color = d[1]
		ma.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if d[0] == "pluie" else BaseMaterial3D.BILLBOARD_ENABLED
		ma.billboard_keep_scale = true
		# une goutte juste devant l'œil s'efface, sinon elle barre tout l'écran
		ma.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		ma.distance_fade_min_distance = 2.0 if d[0] == "pluie" else 0.4
		ma.distance_fade_max_distance = 6.0 if d[0] == "pluie" else 1.6
		if d[0] in ["braises", "pollen"]:
			ma.emission_enabled = true
			ma.emission = d[1]
			ma.emission_energy_multiplier = 3.0
			ma.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		me.material = ma
		gp.draw_pass_1 = me
		add_child(gp)
		_chutes[d[0]] = gp


# ================================================================ construction

func construire() -> void:
	while not construit:
		avancer(1000.0)


var _etapes: Array[Callable] = []
var _cout := 0.0


## Construit un petit morceau de la ville, pendant ms millisecondes. À la première descente, elle se construit
## derrière l'écran noir, un morceau par image : le son et la fenêtre ne se figent plus.
func avancer(ms: float) -> void:
	if construit:
		return
	if cite == null:
		cite = Cite.new()
		add_child(cite)
		_etapes = cite.etapes()
		_etapes.append(_circuits)
		for id in RouteSkate.CIRCUITS:       # avant la circulation : ses voies passent au-dessus
			_etapes.append(_circuit.bind(id))
		_etapes.append_array([_circuler, _finir] as Array[Callable])
	var t0 := Time.get_ticks_usec()
	while not _etapes.is_empty() and Time.get_ticks_usec() - t0 < ms * 1000.0:
		_etapes.pop_front().call()
	_cout += (Time.get_ticks_usec() - t0) / 1000.0
	if _etapes.is_empty():
		construit = true
		print("ville du dessous construite en %d ms (%d m de dénivelé, %d lampes)" % [_cout, int(-Cite.BELVEDERE.y), cite.lampes.size()])


## La première descente : la ville se construit derrière le rideau, avec une barre qui avance (un écran noir muet passait
## pour un plantage). Le monde du dessus n'est pas dessiné pendant ce temps : la construction va deux fois plus vite.
func batir(de := 0.0, a := 1.0, mot := "LA VILLE DU DESSOUS SE CONSTRUIT") -> void:
	if construit:
		return
	voile.mot = mot
	voile.avance = de
	await get_tree().process_frame
	await get_tree().process_frame
	var vp := get_viewport()
	vp.disable_3d = true
	var total := 0
	while not construit:
		avancer(70.0)
		total = maxi(total, _etapes.size())
		voile.avance = maxf(voile.avance, lerpf(a, de, float(_etapes.size()) / maxf(total, 1.0)))
		await get_tree().process_frame
	vp.disable_3d = false
	voile.mot = ""


var _etoiles_skate := {}


func _circuits() -> void:
	for id in etoiles_gardees:
		_etoiles_skate[id] = true


## Le temps d'un combat dans le ciel de la ville, les circuits de skate s'effacent, obstacles compris
func montrer_circuits(oui: bool) -> void:
	for r in circuits:
		r.visible = oui
		for b: StaticBody3D in r.find_children("*", "StaticBody3D", true, false):
			if not oui and not b.has_meta("couche"):
				b.set_meta("couche", b.collision_layer)
				b.collision_layer = 0
			elif oui and b.has_meta("couche"):
				b.collision_layer = int(b.get_meta("couche"))
				b.remove_meta("couche")


func _circuit(id: String) -> void:
	var r := RouteSkate.new()
	add_child(r)
	r.etoiles = _etoiles_skate              # communes à tous les circuits
	r.records = records_skate
	r.construire(self, id)
	circuits.append(r)


func _circuler() -> void:
	route = circuits[0]
	circulation = Circulation.new()
	add_child(circulation)
	circulation.construire(cite.rng)


func _finir() -> void:
	cab_depart = _cabine(PORTE, "village")
	var b := Cite.BELVEDERE + Vector3(0, 0, 53.6)
	cab_retour = _cabine(b + Vector3(-9.0, 0, 0), "depart")
	cab_village = _cabine(b + Vector3(9.0, 0, 0), "village")
	_semer_eclats()
	_particules()
	lune = Lune.new()
	add_child(lune)
	rondes = Rondes.new()
	add_child(rondes)
	rondes.installer(self)
	police = Police.new()
	add_child(police)
	police.installer(self)
	var barres := cite.rails.duplicate()
	for r in circuits:
		barres.append_array(r.rails)
	for r in barres:
		rails.append([(r[0] as Vector3) + position, (r[1] as Vector3) + position])


func _cabine(p: Vector3, dest: String) -> Ascenseur:
	var a := Ascenseur.new()
	add_child(a)
	a.position = p
	a.rotation.y = PI
	a.preparer(heros, dest, false)
	return a


## Éclats cachés dans toute la ville : toits, rampes, passerelles, sauts
func _semer_eclats() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for r in cite.rails:
		if rng.randf() < 0.14 and (r[0] as Vector3).distance_to(r[1]) > 6.0:
			_eclats.append((r[0] as Vector3).lerp(r[1], 0.5) + Vector3(0, 0.9, 0))
	for s in cite.secteurs:
		for r in s.rangs:
			for k in 2:
				var a: Array = s.avenues[rng.randi_range(0, s.avenues.size() - 1)]
				var z := -(r * Plan.RANG + Plan.RUE) - rng.randf_range(4.0, 9.0)
				_eclats.append(Plan.en(s.num, float(a[0]) + (rng.randf_range(-3.0, 3.0) if a[0] != 0.0 else 7.0), z, rng.randf_range(2.6, 4.2)))
	for p in cite.places:
		if rng.randf() < 0.32:
			var q := (p[0] as Vector3) + Vector3(rng.randf_range(-3, 3), rng.randf_range(1.2, 3.5), rng.randf_range(-3, 3))
			q.y = maxf(q.y, Cite.sol(q.x, q.z) + 1.0)
			_eclats.append(q)
	_mm_eclats = MultiMesh.new()
	_mm_eclats.transform_format = MultiMesh.TRANSFORM_3D
	var m := PrismMesh.new()
	m.size = Vector3(0.34, 0.62, 0.34)
	var ma := StandardMaterial3D.new()
	ma.albedo_color = Color(0.2, 0.6, 1.0)
	ma.emission_enabled = true
	ma.emission = Color(0.25, 0.7, 1.0)
	ma.emission_energy_multiplier = 5.0
	ma.roughness = 0.1
	m.material = ma
	_mm_eclats.mesh = m
	_mm_eclats.instance_count = _eclats.size()
	for i in _eclats.size():
		_mm_eclats.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (0.001 if pris.has(i) else 1.0)), _eclats[i]))
	var n := MultiMeshInstance3D.new()
	n.multimesh = _mm_eclats
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


func total_eclats() -> int:
	return _eclats.size()


func _remettre() -> void:
	for r in circuits:
		r.oublier()
	phase = "pret"
	chrono = 0.0
	nouveau = false
	_sur = Vector3(0, 0.3, 12)


# ================================================================ jeu

func _process(dt: float) -> void:
	if visible and construit and chez_lune:
		lune.vivre(dt)
		face.vivre(get_viewport().get_camera_3d(), heros, dt)
		return
	if visible and construit:
		circulation.rouler(dt)
		_lampes_t -= dt
		if _lampes_t <= 0.0:
			_lampes_t = 0.12
			_trier_lampes()
		lune.visible = jour < 0.98 or occupe
		lune.suivre(get_viewport().get_camera_3d(), heros.global_position + Vector3.UP, dt)
		_ciel.set_shader_parameter("presence", 0.08 if cam.current else 0.3)
		_orage(dt)


func _physics_process(dt: float) -> void:
	if not visible or not construit:
		return
	_t += dt
	if chez_lune:
		if not occupe:
			face.retenir(heros)
			if heros.global_position.y < FaceCachee.CENTRE.y - 30.0:
				relever()
		return
	circulation.porter(dt)
	if occupe or Arene.dedans:               # un combat dans la ville : elle vit autour, mais ne se mêle de rien
		return
	var p := to_local(heros.global_position)
	profondeur = maxf(-p.y, 0.0)
	if _rouler(dt, p):
		_ambiance(p, dt)
		_quartier(p, true)
		_invites()
		_suivre_skate(dt)
		return
	# dernier endroit sûr, pour repartir après une chute dans le vide
	_sur_t -= dt
	if heros.au_sol and _sur_t <= 0.0 and heros.get_floor_normal().y > 0.8 and absf(p.y - Cite.sol(p.x, p.z)) < 3.0:
		_sur_t = 0.4
		_sur = p
	if not heros.vol and (p.y < Cite.sol(p.x, p.z) - 30.0 or p.y < Cite.BELVEDERE.y - 95.0):
		relever()
		return
	_ambiance(p, dt)
	_quartier(p)
	_course(dt, p)
	_ramasser(p)
	_invites()
	_suivre_skate(dt)


## Le jour levé, et le dragon d'acier parti, la ville s'agrandit au-dessus du vide
func agrandir() -> void:
	var n: int = 1 + 10 - int(monde.combat.olympia)
	var oui: bool = monde.trame.jour and not Reseau.actif and (not rondes.present("dragon") or Partie.libre())
	if oui and Partie.libre():
		rondes._vides["dragon"] = 1e9            # en mode développeur, il laisse la place
	if neuve and (not oui or neuve.etape != n):
		neuve.queue_free()
		neuve = null
		Cite.neuve = false
	if oui and neuve == null:
		neuve = VilleNeuve.new()
		add_child(neuve)
		neuve.construire(self, n)


## Vrai si le héros est sur un circuit de skate
func _rouler(dt: float, p: Vector3) -> bool:
	if not route.en_route:
		for r in circuits:
			if r.en_route or r.piste.pos[0].distance_squared_to(p) < route.piste.pos[0].distance_squared_to(p):
				route = r
	var dessus := route.vivre(dt, p)
	for r in circuits:
		if r != route and not dessus and r.vivre(dt, p):
			route = r
			dessus = true
	return dessus


## Changement de quartier : son nom s'affiche ; la pluie, la neige ou les braises restent autour du héros
func _quartier(p: Vector3, en_course := false) -> void:
	var q := Cite.zone(p.x, p.z)
	if q != quartier:
		quartier = q
	# pendant un combat de boss, le nom du quartier attend : il ne couvre pas celui du boss
	# (sur un circuit non plus : le titre cacherait la piste)
	if not visites.has(q) and not heros.face_boss and not en_course:
		visites[q] = true
		var l: Array = Plan.LIEUX[q]
		Bruits.jouer(heros, "gemme", heros.global_position, 0.75, 4.0)
		monde.interface.annoncer(l[1], l[3], l[2])
	var actifs: Array = [["pluie"], ["pluie", "petales"], ["pluie", "pollen"], ["braises"], ["pluie", "cendres"], ["neige"], ["pluie"],
		["pluie", "pollen"], ["petales"], ["cendres"], ["braises"], ["neige"], ["pluie", "pollen"]][q]
	var o := heros.global_position + Vector3(0, 5.0, 0) + heros.velocity.limit_length(40.0) * 0.5
	for k in _chutes:
		var g: GPUParticles3D = _chutes[k]
		g.emitting = k in actifs and not (k == "pluie" and jour > 0.3)
		if g.emitting:
			g.global_position = o


## Éclairs au loin, puis le tonnerre
func _orage(dt: float) -> void:
	if jour > 0.3:
		if _eclair > 0.0:
			_eclair = 0.0
			_ciel.set_shader_parameter("eclair", 0.0)
		return
	_eclair_t -= dt
	if _eclair_t <= 0.0:
		_eclair_t = randf_range(16.0, 42.0)
		_eclair = 1.0
		get_tree().create_timer(randf_range(0.8, 2.6)).timeout.connect(func() -> void:
			if visible:
				Bruits.jouer(heros, "tonnerre", heros.global_position + Vector3(0, 60, 0), randf_range(0.5, 0.75), -2.0))
	if _eclair > 0.0:
		_eclair = maxf(_eclair - dt * 1.9, 0.0)
		var k := _eclair * (1.0 if sin(_t * 70.0) > -0.3 or _eclair < 0.5 else 0.2) * (1.0 if Qualite.o.flashs else 0.25)
		_ciel.set_shader_parameter("eclair", k)


func _course(dt: float, p: Vector3) -> void:
	if phase == "pret" and p.z < -Plan.RUE - 1.0:
		if p.z < -60.0 or absf(p.x) > 210.0:
			phase = "libre"                 # parti autrement : pas de chrono
			return
		phase = "course"
		chrono = 0.0
	if phase == "course":
		chrono += dt
		if quartier == 6 and Plan.ville(p.x, p.z) == 6:
			_arriver()
		elif chrono > 300.0:
			phase = "libre"                 # parti se promener


func _ramasser(p: Vector3) -> void:
	for i in _eclats.size():
		if pris.has(i) or (_eclats[i] as Vector3).distance_squared_to(p + Vector3(0, 0.9, 0)) > 4.0:
			continue
		pris[i] = true
		_mm_eclats.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), _eclats[i]))
		Bruits.jouer(heros, "gemme", heros.global_position, 1.0 + 0.04 * (pris.size() % 12), -2.0)
		Vfx.gerbe(self, heros.global_position + Vector3.UP, "magie", 8, 0.5, CYAN)
		monde.combat.gagner_xp(2.0)


func _arriver() -> void:
	phase = "fini"
	nouveau = record <= 0.0 or chrono < record
	if nouveau:
		record = chrono
	Bruits.jouer(heros, "niveau", heros.global_position)
	monde.interface.annoncer(temps(chrono), MAUVE if nouveau else CYAN, "NOUVEAU RECORD DE DESCENTE" if nouveau else "RECORD %s" % temps(record))
	visites[6] = true
	monde.combat.gagner_xp(20.0)
	monde.combat.sauver()


static func temps(v: float) -> String:
	return "%d:%04.1f" % [int(v / 60.0), fmod(v, 60.0)]


func _invites() -> void:
	var t: String = monde.tournee.invite()
	for a in [cab_depart, cab_village, cab_retour]:
		if a.pret():
			var au_village: String = "DEMANDER POURQUOI IL NE MONTE PLUS" if chez_soi() else "REMONTER AU VILLAGE"
			t = "%s : %s" % [Touches.nom("agir"), au_village if a.vers == "village" else "RETOURNER EN HAUT DE LA VILLE"]
	if _a_la_lunette():
		t = "%s : REGARDER LA LUNE" % Touches.nom("agir")
	if t == "":
		t = monde.trame.invite()
	var tr := route.invite(to_local(heros.global_position))
	if tr == "" and t == "":
		t = monde.habitants.invite()
	if tr == "" and t == "":
		t = Reseau.course.invite()           # un ami lance une course
	for r in circuits:
		match r.hauteurs.ici(to_local(heros.global_position)):
			"monter":
				tr = "%s : MONTER À « %s »" % [Touches.nom("agir"), r.nom]
			"descendre":
				tr = "%s : REDESCENDRE EN VILLE" % Touches.nom("agir")
	var seuil := Arene.invite_seuil(monde)
	if seuil == "":
		seuil = monde.mines.invite()
	if Reseau.duel.invite() != "":
		seuil = Reseau.duel.invite()
	monde.interface.invite = seuil if seuil != "" else (tr if tr != "" else t)


## En skate, sans toucher la souris, la caméra se replace doucement derrière la planche et regarde la pente
func _suivre_skate(dt: float) -> void:
	if not heros.skate.sur or heros.vue_libre > 0.0 or heros.skate.vit < 6.0 or heros.skate.etat == "chute":
		return
	var k := 1.0 - exp(-dt * 1.9)
	heros.yaw_cam = lerp_angle(heros.yaw_cam, heros.skate.cap + PI, k)
	var v := heros.velocity
	heros.pitch_cam = lerpf(heros.pitch_cam, clampf(atan2(v.y, maxf(Vector2(v.x, v.z).length(), 1.0)) * 0.8 - 0.1, -0.6, 0.1), k)


## Tombé dans le vide : on repart du dernier endroit sûr
func relever() -> void:
	if chez_lune:
		_quitter_face()
	if heros.skate.sur:
		heros.skate.descendre()
	heros.velocity = Vector3.ZERO
	heros.pique = false
	heros._dash_t = 0.0
	heros.gravite_nette(Vector3.UP)
	heros.global_position = to_global(_sur + Vector3(0, 0.4, 0))
	heros.pivot_cam.global_position = heros.global_position + Vector3.UP * 1.55
	monde.ecran.flash_ecran(0.6)
	Bruits.jouer(heros, "cristal", heros.global_position)
	Vfx.gerbe(self, heros.global_position + Vector3.UP, "magie", 40, 1.2, VIOLET)


# ================================================================ le secret : la lunette, puis la face cachée

const OEILLETON := Vector3(15.1, 0.4, 28.6)   # derrière la lunette, depuis le centre de l'observatoire


## La tournée le réveille : deux crans par service, le dernier quand on a repris sa lanterne
func progres() -> int:
	var n: int = monde.tournee.n
	return Lune.TOUS if n >= Tournee.SERVICES.size() else mini(n * 2, Lune.TOUS - 1)


## Un service de plus : là-haut, quelque chose remue. S'il dort pour de bon, plus rien ne bouge.
func compter() -> void:
	lune.progres = progres()
	lune.apaise = monde.combat.boss_vaincus.has("lune")
	_cadran()


func _a_la_lunette() -> bool:
	return visible and construit and not chez_lune and not Reseau.invite() and to_local(heros.global_position).distance_to(Cite.LUNE + OEILLETON) < 4.2


## Les disques du cadran, dans le dallage de l'observatoire
func _cadran() -> void:
	if _phases.is_empty():
		for k in 9:
			var a := k * TAU / 8.0 + TAU / 16.0
			var m := MeshInstance3D.new()
			var c := TorusMesh.new()
			c.outer_radius = 2.95 if k < 8 else 4.95
			c.inner_radius = c.outer_radius - 0.16
			c.rings = 64
			c.ring_segments = 6
			m.mesh = c
			m.scale.y = 0.25
			var ma := StandardMaterial3D.new()
			ma.albedo_color = Color(0.03, 0.03, 0.035)
			ma.emission_enabled = true
			ma.emission = Color(0.75, 0.85, 1.0)
			m.material_override = ma
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
			m.position = Cite.LUNE + (Vector3(cos(a), 0, -sin(a)) * 19.5 if k < 8 else Vector3.ZERO) + Vector3.UP * 0.03
			_phases.append(ma)
	for k in 9:
		(_phases[k] as StandardMaterial3D).emission_energy_multiplier = 3.0 if k < lune.progres else 0.0


## L'œil collé à la lunette. Il n'y a rien à voir, d'abord. Quand on a fait toute sa tournée et qu'on porte sa lanterne, c'est lui qui regarde.
func regarder() -> void:
	occupe = true
	_passer = false
	monde.interface.invite = ""
	monde.combat.relacher()
	if heros.skate.sur:
		heros.skate.descendre()
	heros.fige = true
	heros.velocity = Vector3.ZERO
	lune.progres = progres()
	var n := lune.progres
	var pret := n >= Lune.TOUS and rondes.present("lune")
	var vue := Lunette.new()
	add_child(vue)
	await vue.voiler(1.0, 0.01)
	monde.interface.visible = false
	_voir_chutes(false)                       # à ce grossissement, une cendre devient un pavé
	var o := Cite.LUNE + Vector3(15.0, 5.4, 20.0)
	var vers := Lune.DIR.normalized()
	cam.position = o
	cam.basis = Basis.looking_at(vers, Vector3.UP)
	var serre := rad_to_deg(atan(lerpf(Lune.PETIT, Lune.GRAND, float(n) / Lune.TOUS) / Lune.LOIN)) * 2.5
	cam.fov = serre * 2.4
	cam.make_current()
	Bruits.jouer(heros, "porte", heros.global_position, 0.6, -6.0)
	vue.voiler(0.0, 0.7)
	var t := 0.0
	var dit := false
	var fin := 8.0 if not pret else 7.4
	while t < fin and not (_passer and (not pret or t > 1.0)):
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		cam.fov = lerpf(cam.fov, serre, 1.0 - exp(-dt * 1.3))
		cam.basis = Basis.looking_at(vers, Vector3.UP) * Basis.from_euler(Vector3(sin(t * 1.1) * 0.0016, cos(t * 0.8) * 0.0022, 0.0))
		if t > 2.4 and not dit:
			dit = true
			var mot: String = Lunette.TEXTES[n]
			if lune.apaise:
				mot = Lunette.CAUCHEMAR if pret else Lunette.PAIX
			elif n >= Lune.TOUS and not pret:
				mot = Lunette.REPOS
			vue.dire(mot)
			Bruits.jouer(heros, "murmure", heros.global_position + Vector3(0, 3, 0), 0.45, 2.0)
		if pret and t > 4.6 and not lune.force:
			lune.force = true
			Bruits.jouer(heros, "craque", heros.global_position, 0.3, 6.0)
	if not pret:
		await vue.voiler(1.0, 0.3)
		_voir_chutes(true)
		heros.cam.make_current()
		monde.interface.visible = true
		await vue.voiler(0.0, 0.05)
		vue.queue_free()
		heros.fige = false
		occupe = false
		return
	# il nous a vus : on tombe dans son œil
	Bruits.jouer(heros, "hurle", heros.global_position, 0.4, 8.0)
	Bruits.jouer(heros, "rugit", heros.global_position, 0.35, 8.0)
	t = 0.0
	vue.voiler(1.0, 1.05)
	var oeil := (lune.pieces["oeil"] as Node3D).global_position
	while t < 1.1:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		var u := t / 1.1
		cam.global_basis = cam.global_basis.slerp(Basis.looking_at((oeil - cam.global_position).normalized(), Vector3.UP), 1.0 - exp(-dt * 9.0))
		cam.fov = lerpf(serre, serre * 0.05, u * u)
		cam.h_offset = sin(t * 90.0) * 0.6 * u
	cam.h_offset = 0.0
	entrer_face()
	vue.dire("")
	await _attendre(0.5)
	monde.interface.visible = true
	await vue.voiler(0.0, 1.4)
	vue.queue_free()


func _voir_chutes(oui: bool) -> void:
	for k in _chutes:
		_chutes[k].visible = oui


## Chez lui
func entrer_face() -> void:
	if face == null:
		face = FaceCachee.new()
		add_child(face)
		face.construire(monde._soleil)
	Reseau.zone(-1)                        # on y va toujours seul
	rondes.vider()
	chez_lune = true
	monde.interface.invite = ""
	Danger.face = true
	face.visible = true
	face.noir = 0.0
	face.rage = 0.0
	face.eveil = 0.0
	for n in [cite, circulation, cab_depart, cab_retour, cab_village] + circuits:
		n.visible = false
	for k in _chutes:
		_chutes[k].emitting = false
	_voir_chutes(false)
	RenderingServer.global_shader_parameter_set("cite_pluie", 0.0)
	monde._we.environment = face.env
	monde.ecran.changer_ambiance(face.env)
	Qualite.appliquer(get_viewport(), face.env, monde._soleil, monde.cam)
	get_viewport().use_occlusion_culling = false
	face.eclairer()
	monde.tournee.souvenirs = 0
	lune.force = false
	lune.global_position = FaceCachee.CENTRE + Vector3.DOWN * 400.0
	heros.pesanteur = FaceCachee.PESANTEUR
	heros.gravite_nette(Vector3.UP)
	var p := FaceCachee.CENTRE + Vector3(0, 0, 25.0)
	heros.global_position = Vector3(p.x, FaceCachee.sol(p.x, p.z) + 0.3, p.z)
	heros.velocity = Vector3.ZERO
	heros._cap = PI
	heros.yaw_cam = 0.0
	heros.pitch_cam = 0.08
	heros.pivot_cam.global_position = heros.global_position + Vector3.UP * 1.55
	heros.fige = false
	heros.cam.make_current()
	occupe = false
	_sur = Cite.LUNE + OEILLETON
	rondes.appeler("lune")


## Retour à l'observatoire, vaincu ou vainqueur
func _quitter_face() -> void:
	chez_lune = false
	Danger.face = false
	heros.pesanteur = 1.0
	face.visible = false
	rondes.vider()
	lune.pilote = null
	for n in [cite, circulation, cab_depart, cab_retour, cab_village] + circuits:
		n.visible = true
	_voir_chutes(true)
	RenderingServer.global_shader_parameter_set("cite_pluie", pluie())
	_clair_de_ville()
	monde.appliquer_qualite()
	_sur = Cite.LUNE + OEILLETON
	Reseau.zone(1)


## Il dort. Le silence, puis la ville.
func lune_vaincue() -> void:
	await _attendre(1.5)
	if not chez_lune:
		return
	occupe = true
	await voile.aller(1.0, 0.8)
	relever()
	heros.yaw_cam = 0.0
	occupe = false
	compter()
	monde.tournee._habiter()
	await _attendre(0.3)
	voile.aller(2.0, 0.6)
	if int(monde.combat.boss_vaincus.get("lune", 0)) == 1:
		await _attendre(1.2)
		monde.combat.maitrise.parchemins[Runes.PARCHEMIN_LUNE] = true
		monde.combat.sauver()
		monde.interface.annoncer("CLAIR DE LUNE", Color(0.72, 0.8, 1.0), "SORT DE RANG LÉGENDE : IL T'ATTEND DANS LA FORGE")
		await _attendre(4.3)
		monde.interface.annoncer("LE PAS DE LUNE", Color(0.82, 0.86, 0.98), "GARDE LE SAUT APPUYÉ POUR FLOTTER, DANS TOUS LES MONDES")


# ================================================================ trajets

func agir() -> bool:
	if occupe or not is_inside_tree():
		return false
	if _a_la_lunette():
		regarder()
		return true
	if visible and construit and not chez_lune:
		for r in circuits:
			if r.teleporter(to_local(heros.global_position)):
				route = r
				return true
	if visible and construit and not chez_lune and route.agir(to_local(heros.global_position)):
		return true
	for a in [gare, cab_depart, cab_village, cab_retour]:
		if a and a.is_visible_in_tree() and a.pret():
			match a.vers:
				"envers":
					if chez_soi():
						se_reveiller()
					else:
						descendre()
				"village":
					if chez_soi():
						monde.ecran.message("Il n'y a rien là-haut. Il n'y a jamais rien eu. Rentre chez toi, et dors.", Color(1.0, 0.8, 0.3))
						Bruits.jouer(a, "sonnette", a.global_position, 0.5)
					else:
						remonter(a)
				"depart":
					retour_depart()
			return true
	return Reseau.course.agir()


func _unhandled_input(e: InputEvent) -> void:
	if occupe and (Touches.appui(e, "agir") or Touches.appui(e, "saut")):
		_passer = true


## Le héros se place au milieu de la cabine et regarde les portes
func _monter_dans(a: Ascenseur) -> void:
	occupe = true
	_passer = false
	monde.interface.invite = ""
	monde.combat.relacher()
	if heros.skate.sur:
		heros.skate.descendre()
	heros.fige = true
	heros.velocity = Vector3.ZERO
	a.bloque = true
	var tw := create_tween()
	tw.tween_property(heros, "global_position", a.cabine.to_global(Vector3(0, 0.15, 0)), 0.3)
	heros._cap = a.global_rotation.y
	await tw.finished
	await _attendre(0.45)
	Bruits.jouer(a, "sonnette", heros.global_position)


func _attendre(t: float) -> void:
	await get_tree().create_timer(t, false, true).timeout


## La cabine bouge avec le héros dedans
func _glisser(a: Ascenseur, y0: float, y1: float, duree: float) -> void:
	var t := 0.0
	while t < duree:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		var u := clampf(t / duree, 0.0, 1.0)
		a.cabine.position.y = lerpf(y0, y1, u * u)
		heros.global_position = a.cabine.to_global(Vector3(0, 0.15, 0))


## Le jour s'est levé : on vit en bas, et le village n'est plus qu'un rêve. À plusieurs, les ascenseurs marchent comme avant.
func chez_soi() -> bool:
	return monde.trame.jour and not Reseau.actif and not Partie.en_visite


## Du village à la chambre : l'ascenseur descend, et l'on ouvre les yeux dans son lit
func se_reveiller() -> void:
	await _monter_dans(gare)
	_glisser(gare, 0.0, -3.2, 1.3)
	await _attendre(0.65)
	await voile.aller(1.0, 0.6)
	await _attendre(0.4)                    # la cabine a fini de descendre
	await batir()
	gare.cabine.position.y = 0.0
	gare.bloque = false
	entrer()
	await monde.trame.au_lit()


func descendre() -> void:
	await _monter_dans(gare)
	_glisser(gare, 0.0, -3.2, 1.3)
	await _attendre(0.65)
	await voile.aller(1.0, 0.5)
	await _attendre(0.7)
	await batir()
	gare.cabine.position.y = 0.0
	gare.bloque = false
	await get_tree().process_frame
	entrer()
	await _trajet()
	arriver(cab_depart)
	monde.interface.annoncer("SAKASA", VIOLET, "LE MONDE À L'ENVERS")


## Bascule dans le monde du dessous (ciel, lumière, interface) ; construit la ville la première fois
func entrer() -> void:
	construire()
	_remettre()
	visites = {0: true}
	quartier = 0
	heros.gravite_nette(Vector3.UP)
	visible = true
	Danger.ville = true
	RenderingServer.global_shader_parameter_set("cite_pluie", pluie())
	monde.basculer_dessous(true)
	heros.skate.rails = rails
	heros.skate.vmax = 46.0
	if _soleil.is_empty():
		_soleil = [monde._soleil.rotation, monde._soleil.light_color, monde._soleil.light_energy]
	eclairer_jour(1.0 if monde.trame.jour else 0.0)
	compter()
	regler()
	_ambiance(Vector3.ZERO)


func _clair_de_ville() -> void:
	var so := monde._soleil
	so.rotation = Vector3(-0.62, -2.6, 0.0)
	so.light_color = Color(0.55, 0.66, 1.0)
	so.light_energy = _lune
	so.light_volumetric_fog_energy = 0.3
	if jour > 0.0:                          # il sort du vide, derrière le belvédère, et monte
		so.rotation = Vector3(lerpf(0.03, -0.98, jour), PI - 0.62 * jour, 0.0)
		so.light_color = Color(1.0, 0.5, 0.24).lerp(Color(1.0, 0.93, 0.8), smoothstep(0.1, 0.9, jour))
		so.light_energy = 3.4 * smoothstep(0.0, 0.5, jour)
		so.light_volumetric_fog_energy = lerpf(0.3, 0.6, jour)
	_ciel.set_shader_parameter("vers_soleil", so.global_basis.z)
	monde._we.environment = env
	monde.ecran.changer_ambiance(env)


func sortir() -> void:
	for r in circuits:
		r.oublier()
	if chez_lune:
		_quitter_face()
	visible = false
	Danger.ville = false
	if rondes:
		rondes.vider()
	RenderingServer.global_shader_parameter_set("cite_pluie", 0.0)
	heros.en_vol = false
	heros.gravite_nette(Vector3.UP)
	heros.skate.rails = monde.rails
	heros.skate.vmax = Skate.VMAX
	monde._soleil.rotation = _soleil[0]
	monde._soleil.light_color = _soleil[1]
	monde._soleil.light_energy = _soleil[2]
	monde._soleil.light_volumetric_fog_energy = 1.0
	get_viewport().use_occlusion_culling = false
	monde.basculer_dessous(false)
	monde.ecran.changer_ambiance(monde._env)


func arriver(a: Ascenseur) -> void:
	a.cabine.position.y = 0.0
	a.ecran.text = "RC"
	heros.en_vol = false
	heros.gravite_nette(Vector3.UP)
	heros.global_position = a.cabine.to_global(Vector3(0, 0.15, 0))
	heros.velocity = Vector3.ZERO
	heros._cap = a.global_rotation.y
	heros.yaw_cam = a.global_rotation.y + PI
	heros.pitch_cam = -0.16
	heros.pivot_cam.global_position = heros.global_position + Vector3.UP * 1.55
	heros.fige = false
	heros.cam.make_current()
	a.bloque = false
	occupe = false
	Bruits.jouer(a, "sonnette", heros.global_position)


## La descente. D'abord dans la cabine, filmée du coin du plafond : le néon saute, la pesanteur s'inverse et le héros se
## retrouve debout au plafond. Puis dehors : la ville pend, tête en bas… la vue se retourne, et c'est nous qui étions à l'envers.
func _trajet() -> void:
	var a := cab_depart
	a.bloque = true
	cam.make_current()
	cam.fov = 88.0
	monde.interface.trajet = 0.0
	var t := 0.0
	var duree := 13.5
	var fondu := false
	var avant := a.cabine.global_basis.z
	while t < duree and not _passer:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		a.ecran.text = "-%d" % clampi(int(t / duree * 99.0) + 1, 1, 99)
		if t < DEHORS:
			# loin sous la ville, dans le noir : il décolle, bascule, puis ses pieds trouvent le plafond
			a.cabine.position.y = -420.0 - t * 12.0
			var k := smoothstep(2.0, 4.0, t)
			var h := Vector3.UP.rotated(avant, PI * k)
			heros.en_vol = k > 0.02 and k < 0.98
			heros.gravite_nette(h, false)
			heros.global_position = a.cabine.to_global(Vector3(0, lerpf(1.05, 1.92, k), 0)) - h * 0.9
			var saute := (t > 1.8 and t < 2.2) or (t > 4.0 and t < DEHORS - 0.1)
			a.lampe.light_energy = 0.0 if t > DEHORS - 0.1 else (1.2 if not saute or randf() > 0.4 else 0.15)
			var c := Vector3(1.12, 2.62, 1.12)
			var tangue := sin(t * 23.0) * 0.004 + sin(t * 9.0) * 0.006
			cam.global_transform = a.cabine.global_transform * Transform3D(Basis.looking_at(Vector3(-0.28, 1.25, -0.35) - c, Vector3.UP) * Basis(Vector3(0, 0, 1), tangue), c)
		else:
			if a.cabine.position.y < 0.0:
				a.cabine.position.y = 0.0
				a.lampe.light_energy = 1.2
				heros.en_vol = false
				heros.gravite_nette(Vector3.UP)
				heros.global_position = a.cabine.to_global(Vector3(0, 0.15, 0))
				cam.fov = 68.0
			# survol : du milieu de la ville jusqu'à la porte de l'ascenseur, d'abord la tête en bas
			var u := clampf((t - DEHORS) / (duree - DEHORS), 0.0, 1.0)
			var v := u * u * (3.0 - 2.0 * u)
			var p := Vector3(0, 78, -330).bezier_interpolate(Vector3(0, 62, -200), Vector3(4, 26, -60), Vector3(0, 2.3, 17.5), v)
			var vise := Vector3(0, -40, -640).lerp(Vector3(0, 1.6, 29.6), smoothstep(0.38, 0.72, u))
			# le regard passe par le côté : pas de retournement brutal quand la cible change
			vise += Vector3(-190, 0, 0) * sin(smoothstep(0.34, 0.76, u) * PI)
			var roulis := PI * (1.0 - smoothstep(0.1, 0.36, u))
			cam.position = p
			cam.basis = Basis.looking_at((vise - p).normalized(), Vector3.UP) * Basis(Vector3(0, 0, 1), roulis)
			_ambiance(p)
		monde.interface.trajet = t / duree
		if not fondu and t > 0.05:
			fondu = true
			voile.aller(2.0, 0.55)
	if _passer or t >= duree:
		if voile.k < 1.0 or voile.k > 1.99:
			voile.k = 0.0
			await voile.aller(1.0, 0.35)
	a.lampe.light_energy = 1.2
	monde.interface.trajet = -1.0
	voile.k = 1.0
	voile.aller(2.0, 0.5)


func remonter(a: Ascenseur) -> void:
	await _monter_dans(a)
	_glisser(a, 0.0, -3.0, 1.4)
	await _attendre(0.7)
	await voile.aller(1.0, 0.5)
	await _attendre(0.75)
	a.cabine.position.y = 0.0
	a.bloque = false
	sortir()
	arriver(gare)
	await _attendre(0.2)
	voile.aller(2.0, 0.5)


func retour_depart() -> void:
	await _monter_dans(cab_retour)
	_glisser(cab_retour, 0.0, -3.0, 1.4)
	await _attendre(0.7)
	await voile.aller(1.0, 0.5)
	await _attendre(0.75)
	cab_retour.cabine.position.y = 0.0
	cab_retour.bloque = false
	_remettre()
	arriver(cab_depart)
	await _attendre(0.1)
	voile.aller(2.0, 0.5)
