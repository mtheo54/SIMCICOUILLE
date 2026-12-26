class_name Qualite
extends RefCounted
## Tous les réglages du jeu, enregistrés dans user://reglages.cfg.
## Graphismes : quatre préréglages (bas, moyen, haut, ultra), et chaque groupe de détails réglable à part.
## Chaque préréglage règle la densité et la portée de l'herbe, les distances d'affichage (arbres, sous-bois,
## contours, détails du sol), les paliers de détail du terrain, les ombres, l'anticrénelage, la résolution,
## le nombre d'animaux et un léger brouillard (plus présent en qualité basse, pour cacher la portée plus courte).

const NOMS := ["Bas", "Moyen", "Haut", "Ultra"]
const FICHIER := "user://reglages.cfg"

## valeurs par préréglage : [bas, moyen, haut, ultra]
const VALEURS := {
	"herbe_rayon": [1, 2, 3, 4],              # tuiles d'herbe de 24 m autour du joueur
	"herbe_densite": [0.35, 0.6, 1.0, 1.3],
	"portee_arbres": [380.0, 600.0, 900.0, 1300.0],
	"arbres_complets": [0.0, 28.0, 45.0, 70.0],  # rayon où les arbres ont toutes leurs feuilles (m)
	"lod_arbres": [60.0, 100.0, 160.0, 260.0],   # au-delà : arbres simplifiés, sans contour
	"portee_sous_bois": [0.45, 0.7, 1.0, 1.4],   # multiplie les portées de base
	"contour": [35.0, 70.0, 140.0, 400.0],       # distance du contour noir
	"details_sol": [0.0, 35.0, 70.0, 110.0],     # relief du sol (pavés, dalles…) ; 0 = sans
	"sol_rayon": [0.0, 16.0, 24.0, 32.0],        # maillage fin en vrai relief autour du joueur (m) ; 0 = sans
	"sol_maille": [1.0, 0.5, 0.25, 0.2],         # finesse de ce maillage (m)
	"lod_terrain": [110.0, 170.0, 260.0, 400.0], # facettes de 4 m jusque-là, puis 8 m, puis 16 m (× 3)
	"ombres": [0.0, 120.0, 220.0, 320.0],        # portée des ombres du soleil ; 0 = sans
	"ombres_taille": [1024, 2048, 4096, 8192],
	"echelle_rendu": [0.75, 0.9, 1.0, 1.0],
	"animaux": [18, 32, 55, 80],
	"monstres": [9, 13, 18, 26],
	"nuees": [3, 5, 7, 10],
	"foule": [6, 10, 14, 20],                   # gens dans les rues de la ville du dessous
	"brouillard": [0.0017, 0.0012, 0.0008, 0.0005],
	"lod_maillages": [4.0, 2.5, 1.5, 0.75],     # seuil de simplification automatique des maillages (pixels)
	"lointain": [900.0, 1400.0, 2200.0, 3000.0], # distance de vue de la caméra
	"halo": [0, 1, 1, 1],                        # halos autour des lumières vives
	"ssao": [0, 0, 1, 1],                        # ombre dans les recoins (occlusion ambiante à l'écran)
	"nuages": [0, 1, 2, 3],                      # nuages en volume (voir scripts/monde/nuages.gd) ; 0 = ciel dégagé
	"flou_lointain": [0.0, 0.0, 0.02, 0.03],     # léger flou des lointains (profondeur de champ)
}

## Chaque détail peut avoir son propre niveau : [groupe, nom, explication, coût (0 à 3)]
const GROUPES := [
	["herbe", "Herbe", "Densité des brins et distance jusqu'où l'herbe pousse autour de toi.", 3],
	["vegetation", "Arbres et sous-bois", "Distance d'affichage des arbres, buissons, fleurs et rochers.", 2],
	["terrain", "Détail du terrain", "Finesse du relief au loin et distance de vue.", 2],
	["sol", "Relief du sol", "Vrai relief des pavés, dalles et mottes autour du héros.", 2],
	["ombres", "Ombres", "Portée et netteté des ombres du soleil.", 3],
	["occlusion", "Ombres de contact", "Assombrit les recoins et le pied des objets.", 2],
	["nuages", "Nuages en volume", "De vrais nuages dans le ciel du monde du haut, de plus en plus fins.", 3],
	["contour", "Contour dessiné", "Distance jusqu'où les formes sont cernées de noir.", 1],
	["halo", "Halos de lumière", "Les sorts et les lumières vives débordent un peu.", 1],
	["flou", "Flou des lointains", "Léger flou sur le paysage très éloigné.", 1],
	["brouillard", "Clarté de l'air", "Plus c'est haut, moins il y a de brume au loin.", 0],
	["vie", "Vie sauvage et monstres", "Nombre d'animaux, d'oiseaux et de monstres autour de toi.", 2],
]
const GROUPE_DE := {
	"herbe_rayon": "herbe", "herbe_densite": "herbe", "portee_arbres": "vegetation", "lod_arbres": "vegetation", "arbres_complets": "vegetation", "portee_sous_bois": "vegetation",
	"lod_terrain": "terrain", "lod_maillages": "terrain", "lointain": "terrain", "details_sol": "sol", "sol_rayon": "sol", "sol_maille": "sol",
	"ombres": "ombres", "ombres_taille": "ombres", "ssao": "occlusion", "contour": "contour", "halo": "halo", "flou_lointain": "flou", "nuages": "nuages",
	"brouillard": "brouillard", "animaux": "vie", "monstres": "vie", "nuees": "vie", "foule": "vie",
}
const ANTICRENELAGE := ["Selon le niveau", "Aucun", "FXAA", "SMAA", "MSAA 2×", "MSAA 4×", "MSAA 8×", "TAA"]
const METHODES := ["auto", "natif", "fsr1", "fsr2", "metalfx", "fsr4"]
const NOMS_METHODES := ["Automatique", "Aucune", "FSR 1.0", "FSR 2.2", "MetalFX", "FSR 4.1"]
const TAILLES := [1.0, 0.667, 0.59, 0.5, 0.333]
const NOMS_TAILLES := ["Native (100 %)", "Qualité (67 %)", "Équilibré (59 %)", "Performance (50 %)", "Ultra perf. (33 %)"]
const RESOLUTIONS := [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3440, 1440), Vector2i(3840, 2160)]
const IPS := [0, 30, 45, 60, 75, 90, 120, 144, 165, 240]

## Toutes les autres options, avec leur valeur de départ
const DEFAUTS := {
	"anticrenelage": 0, "methode": "auto", "taille_rendu": 1, "nettete": 0.5, "champ_vision": 72.0, "fov_vitesse": true,
	"fenetre": 1, "resolution": 3, "ecran": 0, "synchro": 1, "ips_max": 0, "luminosite": 1.0, "contraste": 1.0, "saturation": 1.0,
	"volume": 0.8, "musique": 0.8, "effets": 1.0, "interface": 0.8, "voix": 1.0, "intro_vue": false, "muet_fond": true,
	"sensibilite": 1.0, "sens_manette": 1.0, "inverser_y": false, "vibrations": true,
	"secousses": 1.0, "arret_image": true, "chiffres": true, "apercu": true, "epaule": 0, "distance_cam": 4.6, "afficher_ips": true, "boussole": true, "repere_parade": true, "fil_or": true,
	"difficulte": 1,
	"allege": false,                      # la qualité « Bas », refaite très légère, a été proposée d'office à cette petite carte
	"carte_vue": "",                      # la carte graphique pour laquelle la qualité a été choisie (voir selon_carte)
	"taille_hud": 1.0, "flashs": true, "distorsion": 1.0, "fremissement": true, "couleurs": 0,
}

static var niveau := 2
static var detail := {}                  # groupe → niveau choisi à part (sinon celui du préréglage)
static var o := DEFAUTS.duplicate()
static var _charge := false


static func v(cle: String):
	return VALEURS[cle][detail.get(GROUPE_DE.get(cle, ""), niveau)]


static func nom_niveau() -> String:
	return NOMS[niveau] if detail.is_empty() else "Personnalisé"


static func charger() -> void:
	if _charge:
		return
	_charge = true
	for b in ["Musique", "Effets", "Interface", "Voix"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	var cf := ConfigFile.new()
	var ok := cf.load(FICHIER) == OK
	Touches.charger(cf)
	if not ok:
		selon_carte()
		return
	niveau = clampi(int(cf.get_value("graphismes", "niveau", 2)), 0, 3)
	for g in GROUPES:
		var n := int(cf.get_value("detail", g[0], -1))
		if n >= 0 and n <= 3:
			detail[g[0]] = n
	for k in DEFAUTS:
		var val = cf.get_value("options", k, DEFAUTS[k])
		if typeof(val) == typeof(DEFAUTS[k]):
			o[k] = val
	# réglages de l'ancienne version du fichier
	if not cf.has_section("options"):
		o.sensibilite = float(cf.get_value("commandes", "sensibilite", 1.0))
		o.champ_vision = float(cf.get_value("graphismes", "champ_vision", 72.0))
		o.fenetre = 1 if bool(cf.get_value("graphismes", "plein_ecran", false)) else 0
		o.volume = float(cf.get_value("son", "volume", 0.8))
		o.afficher_ips = bool(cf.get_value("graphismes", "afficher_ips", true))
	if not METHODES.has(o.methode):
		o.methode = "auto"
	selon_carte()


## Première fois sur cette carte graphique : une petite carte ne part pas en qualité « Haut ». Une seule fois, et seulement si
## le joueur n'a encore rien choisi lui-même : après, c'est lui qui décide.
static func selon_carte(carte := "", conseil := []) -> void:
	if carte == "":
		if DisplayServer.get_name() == "headless" or OS.has_environment("ONIRIQUE_ESSAI"):
			return
		carte = Materiel.info().carte
	var c := conseil if not conseil.is_empty() else Materiel.conseil()
	if int(c[0]) == 0 and not o.allege:
		o.allege = true
		o.carte_vue = carte
		detail.clear()
		niveau = 0
		o.methode = c[1]
		o.taille_rendu = c[2]
		return
	if o.carte_vue == carte:
		return
	o.carte_vue = carte
	if niveau != 2 or not detail.is_empty() or o.methode != "auto":
		return
	if int(c[0]) < 2:
		niveau = c[0]
		o.methode = c[1]
		o.taille_rendu = c[2]


static func sauver() -> void:
	var cf := ConfigFile.new()
	cf.set_value("graphismes", "niveau", niveau)
	for g in detail:
		cf.set_value("detail", g, detail[g])
	for k in o:
		cf.set_value("options", k, o[k])
	Touches.sauver(cf)
	cf.save(FICHIER)


static func fenetre() -> void:
	son(true)
	Distorsion.reglage = o.distorsion
	Engine.max_fps = IPS[clampi(o.ips_max, 0, IPS.size() - 1)]
	Engine.max_physics_steps_per_frame = 4     # machine lente : sous 15 images par seconde le jeu ralentit, au lieu de rattraper son retard et de s'écrouler
	if DisplayServer.get_name() == "headless" or OS.has_environment("ONIRIQUE_ESSAI"):     # les bancs d'essai choisissent leur taille
		return
	var mode: int = [DisplayServer.WINDOW_MODE_WINDOWED, DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN][o.fenetre]
	var actuel := DisplayServer.window_get_mode()
	if o.ecran < DisplayServer.get_screen_count() and DisplayServer.window_get_current_screen() != o.ecran and o.ecran > 0:
		DisplayServer.window_set_current_screen(o.ecran)
	if o.fenetre == 0:
		if actuel == DisplayServer.WINDOW_MODE_FULLSCREEN or actuel == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
			DisplayServer.window_set_mode(mode)
	elif actuel != mode:
		DisplayServer.window_set_mode(mode)
	DisplayServer.window_set_vsync_mode([DisplayServer.VSYNC_DISABLED, DisplayServer.VSYNC_ENABLED, DisplayServer.VSYNC_ADAPTIVE, DisplayServer.VSYNC_MAILBOX][o.synchro])


## Taille de la fenêtre (seulement quand on la choisit : on ne redimensionne pas ce que le joueur a étiré)
static func redimensionner() -> void:
	if o.fenetre != 0 or DisplayServer.get_name() == "headless":
		return
	var e := DisplayServer.window_get_current_screen()
	var t: Vector2i = RESOLUTIONS[o.resolution]
	t = t.min(DisplayServer.screen_get_usable_rect(e).size)
	DisplayServer.window_set_size(t)
	DisplayServer.window_set_position(DisplayServer.screen_get_position(e) + (DisplayServer.screen_get_size(e) - t) / 2)


static func son(active: bool) -> void:
	var muet: bool = o.muet_fond and not active
	for b in [["Master", o.volume], ["Musique", o.musique], ["Effets", o.effets], ["Interface", o.interface], ["Voix", o.voix]]:
		var i := AudioServer.get_bus_index(b[0])
		if i >= 0:
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(float(b[1]) * float(b[1]), 0.00001)))
	AudioServer.set_bus_mute(0, muet)


## [méthode réellement utilisée, échelle du rendu]
static func echelle() -> Array:
	var m: String = o.methode
	if m == "auto":
		var e: float = VALEURS.echelle_rendu[niveau] * (finesse if niveau == 0 else 1.0)
		return ["fsr1" if e < 1.0 and Materiel.verdict("fsr1")[0] else "natif", e]
	if m == "natif" or not Materiel.verdict(m)[0]:
		return ["natif", 1.0]
	return [m, TAILLES[o.taille_rendu]]


## En « Bas » et en automatique, la finesse du rendu suit la carte : si une image lui prend plus de 8 ms, on dessine moins de points
## (jusqu'à la moitié de la largeur) ; dès qu'elle respire, l'image redevient fine. L'interface reste toujours nette.
static var finesse := 1.0
static var _carte_ms := 0.0
static var _depuis := 0.0


static func adapter(vp: Viewport, dt: float) -> void:
	if niveau != 0 or o.methode != "auto":
		return
	var id := vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(id, true)
	_carte_ms = lerpf(_carte_ms, RenderingServer.viewport_get_measured_render_time_gpu(id), minf(dt * 3.0, 1.0))
	_depuis += dt
	if _depuis < 2.0:
		return
	var f := finesse
	if _carte_ms > 8.0:
		f = maxf(finesse - (0.17 if _carte_ms > 14.0 else 0.09), 0.66)
	elif _carte_ms < 5.0:
		f = minf(finesse + 0.09, 1.0)
	if f != finesse:
		finesse = f
		_depuis = 0.0
		vp.scaling_3d_scale = echelle()[1]


static func _lissage(vp: Viewport) -> void:
	var a: int = o.anticrenelage
	var petite: bool = Materiel.puissance(Materiel.info().carte) == 0
	if a == 0:
		a = 2 if petite else [2, 4, 5, 5][niveau]      # 2 Go de mémoire : le MSAA en plein écran natif la remplit, l'image se casse (GTX 1050)
	vp.msaa_3d = {4: Viewport.MSAA_2X, 5: Viewport.MSAA_4X, 6: Viewport.MSAA_8X}.get(a, Viewport.MSAA_DISABLED)
	vp.screen_space_aa = {2: Viewport.SCREEN_SPACE_AA_FXAA, 3: Viewport.SCREEN_SPACE_AA_SMAA}.get(a, Viewport.SCREEN_SPACE_AA_DISABLED)
	vp.use_taa = a == 7 or (o.anticrenelage == 0 and niveau >= 2 and not petite)
	var e := echelle()
	vp.scaling_3d_scale = e[1]
	vp.scaling_3d_mode = {"fsr1": Viewport.SCALING_3D_MODE_FSR, "fsr2": Viewport.SCALING_3D_MODE_FSR2, "metalfx": Viewport.SCALING_3D_MODE_METALFX_TEMPORAL}.get(e[0], Viewport.SCALING_3D_MODE_BILINEAR)
	vp.fsr_sharpness = 2.0 * (1.0 - float(o.nettete))
	if e[0] in ["fsr2", "metalfx"]:       # ils lissent déjà les bords
		vp.use_taa = false
		vp.msaa_3d = Viewport.MSAA_DISABLED
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED


## paramètres globaux des shaders (déclarés dans project.godot, section shader_globals)
static func _globale(nom: String, valeur: float) -> void:
	RenderingServer.global_shader_parameter_set(nom, valeur)


## Réglages du moteur (rendu, ombres, brouillard, paramètres globaux des shaders)
static func appliquer(vp: Viewport, env: Environment, soleil: DirectionalLight3D, cam: Camera3D) -> void:
	_globale("contour_portee", v("contour"))
	_globale("details_portee", v("details_sol"))
	if vp:
		_lissage(vp)
		vp.msaa_2d = Viewport.MSAA_4X if niveau >= 1 else Viewport.MSAA_2X   # interface aux bords nets
		vp.anisotropic_filtering_level = Viewport.ANISOTROPY_4X if niveau >= 1 else Viewport.ANISOTROPY_DISABLED
		vp.mesh_lod_threshold = v("lod_maillages")
	if env:
		env.fog_density = v("brouillard")
		env.fog_aerial_perspective = 0.55 + 0.1 * (3 - int(detail.get("brouillard", niveau)))
		env.glow_enabled = v("halo") == 1
		env.adjustment_enabled = o.luminosite != 1.0 or o.contraste != 1.0 or o.saturation != 1.0
		env.adjustment_brightness = o.luminosite
		env.adjustment_contrast = o.contraste
		env.adjustment_saturation = o.saturation
		env.ssao_enabled = v("ssao") == 1
		env.ssao_radius = 1.6
		env.ssao_intensity = 2.2
		env.ssao_power = 1.6
		env.ssao_detail = 0.6
	if soleil:
		soleil.shadow_enabled = v("ombres") > 0.0
		soleil.directional_shadow_max_distance = maxf(v("ombres"), 1.0)
		RenderingServer.directional_shadow_atlas_set_size(v("ombres_taille"), v("ombres_taille") >= 4096)
	if cam:
		cam.far = v("lointain")
		var ca := cam.attributes as CameraAttributesPractical
		if ca == null:
			ca = CameraAttributesPractical.new()
			cam.attributes = ca
		ca.dof_blur_far_enabled = v("flou_lointain") > 0.0
		ca.dof_blur_far_distance = 220.0
		ca.dof_blur_far_transition = 260.0
		ca.dof_blur_amount = v("flou_lointain")
