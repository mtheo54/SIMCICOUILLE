class_name Matieres
extends RefCounted
## Matières réalistes de la ville du dessous. Les modèles (assets/cite/modeles) nomment leurs matières ; ici chacune devient un vrai
## matériau : photo CC0 (ambientCG) avec relief et rugosité, vitre avec pièce derrière, façade de nuit, néon, écran.

const SOL := "res://assets/textures/terrain/%s_%s.webp"
const TEX := "res://assets/cite/tex/%s_%s.jpg"
const ROBOT := "res://assets/cite/robots/%s.glb"
const MODELE := "res://assets/cite/modeles/%s.glb"

## nom : [photo, mètres par motif, teinte, relief, rugosité, métal, crasse, petite pièce]
const PHOTOS := {
	"brique": ["brique", 2.0, Color(0.72, 0.62, 0.6), 1.2, 1.0, 0.0, 0.65, 0.0],
	"carrelage": ["carrelage", 1.6, Color(0.62, 0.66, 0.68), 0.7, 1.0, 0.0, 0.75, 0.0],
	"enduit": ["enduit", 4.0, Color(0.62, 0.55, 0.47), 1.0, 1.0, 0.0, 0.8, 0.0],
	"plaque": ["plaque", 3.2, Color(0.75, 0.8, 0.95), 1.0, 0.8, 0.7, 0.6, 0.0],
	"beton": ["beton", 4.0, Color(0.46, 0.46, 0.47), 0.8, 1.0, 0.0, 0.75, 0.0],
	"beton_use": ["beton_use", 4.0, Color(1.15, 1.12, 1.1), 1.0, 1.0, 0.0, 0.5, 0.0],
	"beton_banche": ["beton_banche", 4.0, Color(0.95, 0.95, 1.0), 1.0, 1.0, 0.0, 0.6, 0.0],
	"tole": ["tole", 3.0, Color(0.55, 0.57, 0.62), 1.2, 0.9, 0.6, 0.8, 0.0],
	"tole_c": ["tole", 3.0, Color(0.5, 0.2, 0.12), 1.2, 1.0, 0.1, 0.8, 0.0],
	"peint": ["peint", 3.0, Color(0.5, 0.52, 0.54), 0.8, 1.0, 0.3, 0.7, 0.0],
	"acier": ["acier", 2.0, Color(0.95, 0.97, 1.05), 0.6, 0.8, 0.8, 0.35, 0.3],
	"alu": ["acier", 1.5, Color(2.2, 2.25, 2.35), 0.4, 0.62, 0.9, 0.35, 0.3],
	"rouille": ["rouille", 3.0, Color(0.6, 0.55, 0.52), 1.0, 1.0, 0.3, 0.5, 0.0],
	"grille": ["grille", 1.2, Color(0.62, 0.62, 0.66), 1.3, 0.8, 0.8, 0.5, 0.3],
	"plastique": ["enduit", 2.0, Color(0.35, 0.35, 0.36), 0.2, 0.7, 0.0, 0.6, 0.5],
	"noir": ["acier", 2.0, Color(0.12, 0.12, 0.13), 0.4, 1.1, 0.2, 0.2, 1.0],
	"bois_noir": ["bois", 1.5, Color(0.2, 0.13, 0.1), 1.0, 0.9, 0.0, 0.5, 0.0],
	"bois": ["bois", 1.2, Color(0.5, 0.36, 0.26), 0.8, 0.8, 0.0, 0.4, 0.4],
	"tuile": ["beton_banche", 1.4, Color(0.42, 0.45, 0.52), 1.0, 0.65, 0.0, 0.5, 0.0],
	"bande_jaune": ["peint", 2.0, Color(0.75, 0.42, 0.05), 0.6, 0.9, 0.0, 0.6, 0.4],
	"trottoir": ["trottoir", 2.4, Color(0.5, 0.5, 0.52), 1.0, 0.9, 0.0, 0.6, 0.0],
	"dalle": ["dalle", 3.0, Color(0.9, 0.9, 1.0), 1.0, 0.8, 0.0, 0.4, 0.0],
	"blindage": ["peint", 1.1, Color(0.62, 0.65, 0.72), 0.6, 0.85, 0.15, 0.75, 1.0],
	"blindage_n": ["acier", 1.6, Color(0.24, 0.25, 0.31), 0.8, 0.8, 0.8, 0.45, 1.0],
	"blindage_d": ["acier", 2.0, Color(0.95, 1.0, 1.25), 1.0, 0.7, 0.55, 0.5, 1.0],
	"blindage_o": ["peint", 1.1, Color(1.05, 0.42, 0.07), 0.6, 0.7, 0.1, 0.75, 1.0],
	"chantier": ["peint", 2.6, Color(1.15, 0.76, 0.06), 0.45, 0.8, 0.1, 0.6, 0.9],
	"os": ["acier", 0.9, Color(0.93, 0.88, 0.78), 0.8, 0.7, 0.5, 0.35, 1.0],
	"cable_r": ["peint", 1.2, Color(0.3, 0.03, 0.035), 0.6, 0.6, 0.1, 0.5, 1.0],
	"fonte": ["acier", 0.9, Color(1.0, 0.96, 0.9), 1.2, 0.75, 0.8, 0.6, 1.0],
	"carton": ["enduit", 1.4, Color(0.46, 0.32, 0.2), 0.35, 1.0, 0.0, 0.7, 0.7],
	"benne": ["peint", 1.8, Color(0.09, 0.26, 0.2), 0.8, 0.9, 0.2, 0.9, 0.4],
	"tissu_sale": ["enduit", 1.1, Color(0.32, 0.17, 0.13), 0.9, 1.0, 0.0, 1.0, 0.5],
	"parpaing": ["brique", 3.4, Color(0.95, 1.0, 1.02), 0.9, 1.0, 0.0, 0.7, 0.0],
	"contreplaque": ["bois", 2.6, Color(0.5, 0.47, 0.43), 0.5, 1.0, 0.0, 0.9, 0.2],
	"tole_r": ["tole", 2.4, Color(0.62, 0.3, 0.17), 1.3, 1.0, 0.25, 1.0, 0.0],
	"tole_b": ["tole", 2.4, Color(0.2, 0.36, 0.46), 1.3, 1.0, 0.2, 1.0, 0.0],
	"tole_v": ["tole", 2.4, Color(0.3, 0.42, 0.26), 1.3, 1.0, 0.2, 1.0, 0.0],
	"laiton": ["acier", 1.4, Color(2.1, 1.45, 0.68), 0.5, 0.75, 0.9, 0.55, 0.0],
	"rouge": ["peint", 2.2, Color(0.72, 0.075, 0.03), 0.7, 0.75, 0.0, 0.55, 0.0],
	"carrosserie": ["peint", 6.0, Color(0.42, 0.05, 0.05), 0.2, 0.5, 0.0, 0.3, 0.8],
}
## façades de tours : [mètres par motif, fenêtres par motif, force de la nuit, teinte]
const FACADES := {"fac_a": [38.4, Vector2(16, 12), 2.6, Color(0.75, 0.72, 0.7)], "fac_b": [38.4, Vector2(16, 12), 2.6, Color(0.8, 0.75, 0.75)], "fac_c": [28.0, Vector2(16, 8), 1.9, Color(0.8, 0.85, 1.0)],
	"fac_d": [28.0, Vector2(16, 8), 3.0, Color(0.8, 0.85, 1.0)], "fac_e": [38.4, Vector2(8, 12), 3.6, Color(0.8, 0.85, 1.0)], "fac_f": [38.4, Vector2(12, 12), 2.2, Color(0.85, 0.85, 0.95)]}
## lumières : [couleur, force]
const LUEURS := {"lampe": [Color(1.0, 0.87, 0.68), 7.0], "neon_c": [Color(0.12, 0.62, 1.0), 6.0], "neon_v": [Color(0.55, 0.12, 1.0), 6.5], "feu_rouge": [Color(1.0, 0.06, 0.03), 6.0],
	"feu_vert": [Color(0.05, 1.0, 0.45), 5.0], "feu_orange": [Color(1.0, 0.42, 0.04), 5.0], "four": [Color(1.0, 0.3, 0.05), 6.0], "phare": [Color(0.85, 0.93, 1.0), 14.0], "feu_ar": [Color(1.0, 0.03, 0.05), 8.0],
	"reacteur": [Color(0.25, 0.6, 1.0), 9.0], "oeil": [Color(1.0, 0.12, 0.05), 14.0], "plasma": [Color(0.5, 0.25, 1.0), 9.0]}
const FEUILLES := {"feuille": ["leaves_beech", Color(0.3, 0.42, 0.24), Color(0.52, 0.46, 0.16)], "petale": ["leaves_beech", Color(0.95, 0.42, 0.6), Color(1.0, 0.68, 0.8)], "aiguille": ["leaves_fir", Color(0.36, 0.48, 0.42), Color(0.3, 0.36, 0.3)]}

static var _m := {}
static var _formes := {}


static func tex(n: String, k: String) -> Texture2D:
	return load(TEX % [n, k])


static func mat(nom: String) -> Material:
	if _m.has(nom):
		return _m[nom]
	var r: Material
	if PHOTOS.has(nom):
		var p: Array = PHOTOS[nom]
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/cite/surface.gdshader")
		s.set_shader_parameter("coul", tex(p[0], "c"))
		s.set_shader_parameter("rel", tex(p[0], "n"))
		s.set_shader_parameter("orm", tex(p[0], "orm"))
		s.set_shader_parameter("mousse", tex("mousse", "c"))
		s.set_shader_parameter("echelle", p[1])
		s.set_shader_parameter("teinte", p[2])
		s.set_shader_parameter("relief", p[3])
		s.set_shader_parameter("rugueux", p[4])
		s.set_shader_parameter("metal", p[5])
		s.set_shader_parameter("crasse", p[6])
		s.set_shader_parameter("nu", p[7])
		r = s
	elif FACADES.has(nom):
		var p: Array = FACADES[nom]
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/cite/facade.gdshader")
		s.set_shader_parameter("coul", tex(nom, "c"))
		s.set_shader_parameter("rel", tex(nom, "n"))
		s.set_shader_parameter("orm", tex(nom, "orm"))
		s.set_shader_parameter("nuit", tex(nom, "e"))
		s.set_shader_parameter("echelle", p[0])
		s.set_shader_parameter("trame", p[1])
		s.set_shader_parameter("force", p[2])
		s.set_shader_parameter("teinte", p[3])
		r = s
	elif LUEURS.has(nom):
		var s := StandardMaterial3D.new()
		s.albedo_color = (LUEURS[nom][0] as Color).darkened(0.6)
		s.emission_enabled = true
		s.emission = LUEURS[nom][0]
		s.emission_energy_multiplier = LUEURS[nom][1]
		s.roughness = 0.3
		r = s
	elif FEUILLES.has(nom):
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/cite/feuille.gdshader")
		s.set_shader_parameter("image", load("res://assets/textures/foliage/%s.png" % FEUILLES[nom][0]))
		s.set_shader_parameter("teinte", FEUILLES[nom][1])
		s.set_shader_parameter("autre", FEUILLES[nom][2])
		s.set_shader_parameter("gris", 1.0 if nom == "petale" else 0.0)
		r = s
	else:
		match nom:
			"vitre", "vitrine", "vitre_usine", "papier":
				var s := ShaderMaterial.new()
				s.shader = load("res://shaders/cite/vitre.gdshader")
				if nom == "vitrine":
					s.set_shader_parameter("boutique", 1.0)
					s.set_shader_parameter("taille", Vector3(2.6, 2.6, 5.0))
					s.set_shader_parameter("force", 2.2)
				elif nom == "vitre_usine":
					s.set_shader_parameter("taille", Vector3(4.0, 2.6, 9.0))
					s.set_shader_parameter("voile", 0.0)
					s.set_shader_parameter("allumees", 0.7)
				elif nom == "papier":
					var q := StandardMaterial3D.new()
					q.albedo_color = Color(0.75, 0.62, 0.45)
					q.emission_enabled = true
					q.emission = Color(1.0, 0.55, 0.22)
					q.emission_energy_multiplier = 0.9
					q.roughness = 0.9
					r = q
				if r == null:
					r = s
			"enseigne", "ecran":
				var s := ShaderMaterial.new()
				s.shader = load("res://shaders/cite/%s.gdshader" % nom)
				s.set_shader_parameter("planche", load("res://assets/cite/enseignes.png"))
				r = s
			"panneau":
				# chevalets et bannières de restaurant : imprimés, éclairés par la rue et un peu par eux-mêmes
				var s := StandardMaterial3D.new()
				s.albedo_texture = load("res://assets/cite/panneaux.png")
				s.roughness = 0.45
				s.emission_enabled = true
				s.emission_texture = s.albedo_texture
				s.emission_energy_multiplier = 0.16
				r = s
			"crasse":
				# motifs plats : graffitis, affiches, taches, papiers
				var s := ShaderMaterial.new()
				s.shader = load("res://shaders/cite/crasse.gdshader")
				s.set_shader_parameter("image", load("res://assets/cite/crasse.png"))
				s.render_priority = 1
				r = s
			"feu", "vapeur":
				var s := ShaderMaterial.new()
				s.shader = load("res://shaders/cite/%s.gdshader" % nom)
				r = s
			"pierre_lune", "sol_lune":
				var s := ShaderMaterial.new()
				s.shader = load("res://shaders/cite/pierre_lune.gdshader")
				s.set_shader_parameter("roche", 1.0 if nom == "pierre_lune" else 0.0)
				r = s
			"lune", "oeil_lune", "yeux_lune", "dent_lune":
				var s := ShaderMaterial.new()
				s.shader = load("res://shaders/cite/%s.gdshader" % nom)
				r = s
			"bouche", "lame_lune", "fil", "lueur_lune":
				# le reste de Monsieur Lune : hors brume, comme lui
				var s := StandardMaterial3D.new()
				var d: Array = {"bouche": [Color(0.05, 0.004, 0.008), 0.18, 0.0, 0.25], "fil": [Color(0.008, 0.006, 0.007), 0.25, 0.0, 0.0],
					"lame_lune": [Color(0.75, 0.82, 0.95), 0.2, 0.6, 1.6], "lueur_lune": [Color(1.0, 0.9, 0.75), 0.5, 0.0, 5.0]}[nom]
				s.albedo_color = d[0]
				s.roughness = d[1]
				s.metallic = d[2]
				s.emission_enabled = true
				s.emission = d[0]
				s.emission_energy_multiplier = d[3]
				s.disable_fog = true
				if nom == "lame_lune":
					s.cull_mode = BaseMaterial3D.CULL_DISABLED
				r = s
			"vide":
				var s := StandardMaterial3D.new()
				s.albedo_color = Color(0.004, 0.004, 0.005)
				s.roughness = 1.0
				s.metallic_specular = 0.0
				r = s
			"sac":
				var s := StandardMaterial3D.new()
				s.albedo_color = Color(0.014, 0.015, 0.02)
				s.roughness = 0.36
				s.metallic_specular = 0.6
				s.normal_enabled = true
				s.normal_texture = tex("enduit", "n")
				s.normal_scale = 2.2
				s.uv1_triplanar = true
				s.uv1_scale = Vector3.ONE * 1.3
				r = s
			"cone":
				var s := StandardMaterial3D.new()
				s.albedo_color = Color(0.72, 0.13, 0.02)
				s.roughness = 0.5
				r = s
			"bache":
				var s := StandardMaterial3D.new()
				s.albedo_color = Color(0.03, 0.12, 0.3)
				s.roughness = 0.36
				s.cull_mode = BaseMaterial3D.CULL_DISABLED
				s.backlight_enabled = true
				s.backlight = Color(0.03, 0.1, 0.22)
				r = s
			"tissu":
				var s := ShaderMaterial.new()
				s.shader = load("res://shaders/cite/tissu.gdshader")
				r = s
			"lanterne":
				var s := StandardMaterial3D.new()
				s.albedo_color = Color(0.7, 0.12, 0.06)
				s.emission_enabled = true
				s.emission = Color(1.0, 0.2, 0.06)
				s.emission_energy_multiplier = 3.2
				r = s
			"verre", "verre_vert":
				var s := StandardMaterial3D.new()
				s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				s.albedo_color = Color(0.05, 0.08, 0.1, 0.22) if nom == "verre" else Color(0.05, 0.3, 0.12, 0.6)
				s.roughness = 0.04
				s.metallic_specular = 0.9
				r = s
			"laque":
				# peinture vernie : la couleur vient de chaque exemplaire
				var s := StandardMaterial3D.new()
				s.vertex_color_use_as_albedo = true
				s.metallic = 0.35
				s.roughness = 0.3
				s.clearcoat_enabled = true
				s.clearcoat_roughness = 0.05
				r = s
			"verre_noir":
				var s := StandardMaterial3D.new()
				s.albedo_color = Color(0.008, 0.01, 0.014)
				s.roughness = 0.03
				s.metallic_specular = 0.9
				r = s
			"bande":
				var s := StandardMaterial3D.new()
				s.albedo_color = Color(0.8, 0.82, 0.85)
				s.roughness = 0.3
				r = s
			"vitre_bus":
				var s := ShaderMaterial.new()
				s.shader = load("res://shaders/cite/vitre_bus.gdshader")
				r = s
			"enseigne_taxi", "girouette":
				var s := StandardMaterial3D.new()
				s.albedo_color = Color(0.03, 0.03, 0.035)
				s.roughness = 0.05
				s.metallic_specular = 0.9
				s.emission_enabled = true
				s.emission = {"enseigne_taxi": Color(1.0, 0.72, 0.2), "girouette": Color(1.0, 0.5, 0.08)}[nom]
				s.emission_energy_multiplier = {"enseigne_taxi": 4.0, "girouette": 5.0}[nom]
				r = s
			"marquage", "marquage_n":
				# pochoirs peints sur les robots
				var s := StandardMaterial3D.new()
				s.albedo_texture = load("res://assets/cite/marquages.png")
				s.albedo_color = Color(0.85, 0.87, 0.9) if nom == "marquage" else Color(0.03, 0.03, 0.04)
				s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				s.alpha_scissor_threshold = 0.45
				s.roughness = 0.6
				r = s
			"roche":
				var s := ShaderMaterial.new()
				s.shader = load("res://shaders/cite/roche.gdshader")
				s.set_shader_parameter("coul", load(SOL % ["rock", "alb_h"]))
				s.set_shader_parameter("rel", load(SOL % ["rock", "nrm_r"]))
				s.set_shader_parameter("mousse", tex("mousse", "c"))
				r = s
			"terrain":
				var s := ShaderMaterial.new()
				s.shader = load("res://shaders/cite/terrain.gdshader")
				for k in [["bois", "forestmoss"], ["herbe", "darkgrass"], ["terre", "dirt"], ["gravier", "gravel"], ["roche", "rock"]]:
					s.set_shader_parameter(k[0] + "_c", load(SOL % [k[1], "alb_h"]))
					s.set_shader_parameter(k[0] + "_n", load(SOL % [k[1], "nrm_r"]))
				s.set_shader_parameter("neige_c", tex("neige", "c"))
				r = s
			"cristal", "glace":
				var s := ShaderMaterial.new()
				s.shader = load("res://shaders/cite/cristal.gdshader")
				if nom == "glace":
					s.set_shader_parameter("profond", Color(0.03, 0.12, 0.24))
					s.set_shader_parameter("clair", Color(0.5, 0.8, 1.0))
					s.set_shader_parameter("force", 0.55)
					s.set_shader_parameter("bat", 0.0)
				r = s
			"champi_pied", "champi_chapeau", "lamelle":
				var s := ShaderMaterial.new()
				s.shader = load("res://shaders/cite/champi.gdshader")
				s.set_shader_parameter("genre", {"champi_pied": 0.0, "champi_chapeau": 1.0, "lamelle": 2.0}[nom])
				r = s
			"herbe", "roseau", "feuille_b", "bambou":
				var s := ShaderMaterial.new()
				s.shader = load("res://shaders/cite/brin.gdshader")
				var d: Array = {"herbe": [Color(0.06, 0.1, 0.045), Color(0.46, 0.55, 0.26), Color.BLACK, 1.0], "roseau": [Color(0.02, 0.06, 0.06), Color(0.1, 0.34, 0.3), Color(0.15, 1.0, 0.75), 1.0],
					"feuille_b": [Color(0.12, 0.2, 0.06), Color(0.26, 0.38, 0.12), Color.BLACK, 0.12], "bambou": [Color(0.13, 0.24, 0.09), Color(0.27, 0.36, 0.13), Color.BLACK, 0.12]}[nom]
				s.set_shader_parameter("pied", d[0])
				s.set_shader_parameter("pointe", d[1])
				s.set_shader_parameter("lueur", d[2])
				s.set_shader_parameter("vent", d[3])
				r = s
			"ecorce":
				var s := StandardMaterial3D.new()
				s.albedo_texture = load("res://assets/textures/bark_color.jpg")
				s.normal_enabled = true
				s.normal_texture = load("res://assets/textures/bark_normal.jpg")
				s.roughness = 0.95
				s.albedo_color = Color(0.6, 0.55, 0.5)
				r = s
			_:
				push_warning("matière inconnue : " + nom)
				r = StandardMaterial3D.new()
	if nom in SIMPLES or LUEURS.has(nom):
		r = _simple(r as StandardMaterial3D)
	_m[nom] = r
	return r


## Matières ordinaires des objets de décor : elles doivent aussi laisser voir le héros derrière elles (shaders/devant.gdshaderinc)
const SIMPLES := ["papier", "panneau", "vide", "sac", "cone", "laque", "verre_noir", "bande", "lanterne", "ecorce", "enseigne_taxi"]


## Une lampe, un néon, un œil de robot ?
static func luit(m: Material) -> bool:
	return m != null and LUEURS.keys().any(func(n: String) -> bool: return _m.get(n) == m)


static func _simple(s: StandardMaterial3D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/cite/simple.gdshader")
	m.set_shader_parameter("couleur", s.albedo_color)
	if s.albedo_texture:
		m.set_shader_parameter("image", s.albedo_texture)
	m.set_shader_parameter("peinte", 1.0 if s.vertex_color_use_as_albedo else 0.0)
	m.set_shader_parameter("metal", s.metallic)
	m.set_shader_parameter("rugueux", s.roughness)
	m.set_shader_parameter("reflet", s.metallic_specular)
	m.set_shader_parameter("vernis", s.clearcoat if s.clearcoat_enabled else 0.0)
	if s.normal_enabled:
		m.set_shader_parameter("rel", s.normal_texture)
		m.set_shader_parameter("relief", s.normal_scale)
		m.set_shader_parameter("projete", s.uv1_scale.x if s.uv1_triplanar else 0.0)
	if s.emission_enabled:
		m.set_shader_parameter("lueur", Color.WHITE if s.emission_texture else s.emission)
		m.set_shader_parameter("force", s.emission_energy_multiplier)
		if s.emission_texture:
			m.set_shader_parameter("image_lueur", s.emission_texture)
	return m


## Remplace les matières d'un modèle chargé ; renvoie son maillage visible
static func habiller(n: Node) -> void:
	for x in n.find_children("*", "MeshInstance3D", true, false):
		var mi := x as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var s := mi.mesh.surface_get_material(i)
			if s and not s is ShaderMaterial and s.resource_name != "" and not (mi.name as String).begins_with("col"):
				mi.mesh.surface_set_material(i, mat(s.resource_name))


## Modèles dont l'obstacle est exactement ce qu'on voit : leurs volumes simplifiés laissaient des murs invisibles d'un côté et
## se traversaient de l'autre (contrôle : tools/essais/solides.gd). Les façades des tours gardent leur volume simple, il est juste.
const EXACTS := ["arche", "bambou", "barriere", "benne", "bras_mort", "bus", "cabane_a", "cabane_b", "cabane_c", "caddie", "camion", "canape", "cartons", "champi_a",
	"champi_b", "champi_c", "champi_d", "cristal_c", "epave", "etal", "ferraille_a", "ferraille_b", "fleche_a", "fleche_b", "gravats", "halle", "module", "palettes", "parking", "pneus",
	"poteau", "pylone", "roche_a", "roche_b", "roche_c", "roche_d", "ruine_a", "ruine_b", "ruine_c", "sacs_0", "sacs_1", "sapin", "silo", "sport", "taudis_a", "taudis_b", "taudis_c",
	"taxi", "teles", "terrasse", "torii", "tuyau_g", "usine", "velo"]
## matières qu'on traverse : feuillages, flaques, vapeurs, lueurs
const MOUS := ["feuille", "feuille_b", "aiguille", "herbe", "roseau", "crasse", "vapeur", "feu", "neon_c", "neon_v"]
const PIEDS := {"champi_c": ["champi_pied"]}      # des petits champignons, seul le pied arrête


## La forme de collision tirée du maillage visible, triangle pour triangle
static func _forme_vue(nom: String, m: Mesh) -> ConcavePolygonShape3D:
	var f := PackedVector3Array()
	for i in m.get_surface_count():
		var s := m.surface_get_material(i)
		var n := s.resource_name if s else ""
		if n in MOUS or PIEDS.has(nom) and not n in PIEDS[nom]:
			continue
		var a := m.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		if a[Mesh.ARRAY_INDEX] == null:
			f.append_array(v)
			continue
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var g := PackedVector3Array()
		g.resize(ix.size())
		for k in ix.size():
			g[k] = v[ix[k]]
		f.append_array(g)
	var c := ConcavePolygonShape3D.new()
	c.set_faces(f)
	c.backface_collision = true
	return c


## [maillage habillé, forme de collision ou null]
static func modele(nom: String) -> Array:
	if _formes.has(nom):
		return _formes[nom]
	var n: Node3D = (load(MODELE % nom) as PackedScene).instantiate()
	var vu: MeshInstance3D
	var forme: Shape3D
	for x in n.find_children("*", "MeshInstance3D", true, false):
		if (x.name as String).begins_with("col"):
			forme = (x as MeshInstance3D).mesh.create_trimesh_shape()
			(forme as ConcavePolygonShape3D).backface_collision = true
		else:
			vu = x
	if nom in EXACTS:
		forme = _forme_vue(nom, vu.mesh)
	habiller(n)
	_formes[nom] = [vu.mesh, forme]
	n.free()
	return _formes[nom]
