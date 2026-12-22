class_name Qualite
extends RefCounted
## Réglages graphiques : quatre préréglages (bas, moyen, haut, ultra), enregistrés dans user://reglages.cfg.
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
	"lod_arbres": [60.0, 100.0, 160.0, 260.0],   # au-delà : arbres simplifiés, sans contour
	"portee_sous_bois": [0.45, 0.7, 1.0, 1.4],   # multiplie les portées de base
	"contour": [35.0, 70.0, 140.0, 400.0],       # distance du contour noir
	"details_sol": [0.0, 35.0, 70.0, 110.0],     # relief du sol (pavés, dalles…) ; 0 = sans
	"lod_terrain": [110.0, 170.0, 260.0, 400.0], # facettes de 4 m jusque-là, puis 8 m, puis 16 m (× 3)
	"ombres": [0.0, 120.0, 220.0, 320.0],        # portée des ombres du soleil ; 0 = sans
	"ombres_taille": [1024, 2048, 4096, 8192],
	"msaa": [0, 1, 2, 2],                        # désactivé, 2×, 4×, 4×
	"echelle_rendu": [0.75, 0.9, 1.0, 1.0],
	"animaux": [18, 32, 55, 80],
	"nuees": [3, 5, 7, 10],
	"brouillard": [0.0017, 0.0012, 0.0008, 0.0005],
	"lod_maillages": [4.0, 2.5, 1.5, 0.75],     # seuil de simplification automatique des maillages (pixels)
	"lointain": [900.0, 1400.0, 2200.0, 3000.0], # distance de vue de la caméra
}

static var niveau := 2
static var sensibilite := 1.0
static var champ_vision := 72.0
static var afficher_ips := true
static var _charge := false


static func v(cle: String):
	return VALEURS[cle][niveau]


static func charger() -> void:
	if _charge:
		return
	_charge = true
	var cf := ConfigFile.new()
	if cf.load(FICHIER) == OK:
		niveau = clampi(int(cf.get_value("graphismes", "niveau", 2)), 0, 3)
		sensibilite = float(cf.get_value("commandes", "sensibilite", 1.0))
		champ_vision = float(cf.get_value("graphismes", "champ_vision", 72.0))
		afficher_ips = bool(cf.get_value("graphismes", "afficher_ips", true))


static func sauver() -> void:
	var cf := ConfigFile.new()
	cf.set_value("graphismes", "niveau", niveau)
	cf.set_value("graphismes", "champ_vision", champ_vision)
	cf.set_value("graphismes", "afficher_ips", afficher_ips)
	cf.set_value("commandes", "sensibilite", sensibilite)
	cf.save(FICHIER)


## paramètres globaux des shaders (déclarés dans project.godot, section shader_globals)
static func _globale(nom: String, valeur: float) -> void:
	RenderingServer.global_shader_parameter_set(nom, valeur)


## Réglages du moteur (rendu, ombres, brouillard, paramètres globaux des shaders)
static func appliquer(vp: Viewport, env: Environment, soleil: DirectionalLight3D, cam: Camera3D) -> void:
	_globale("contour_portee", v("contour"))
	_globale("details_portee", v("details_sol"))
	if vp:
		vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_4X][v("msaa")]
		vp.scaling_3d_scale = v("echelle_rendu")
		vp.mesh_lod_threshold = v("lod_maillages")
		vp.use_taa = niveau >= 2
	if env:
		env.fog_density = v("brouillard")
		env.fog_aerial_perspective = 0.3 + 0.1 * (3 - niveau)
		env.glow_enabled = niveau >= 1
	if soleil:
		soleil.shadow_enabled = v("ombres") > 0.0
		soleil.directional_shadow_max_distance = maxf(v("ombres"), 1.0)
		RenderingServer.directional_shadow_atlas_set_size(v("ombres_taille"), niveau >= 2)
	if cam:
		cam.far = v("lointain")
