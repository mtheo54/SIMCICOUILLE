class_name Matieres
extends RefCounted
## Matières réalistes de la ville du dessous. Les modèles (assets/cite/modeles) nomment leurs matières ; ici chacune devient un vrai
## matériau : photo CC0 (ambientCG) avec relief et rugosité, vitre avec pièce derrière, façade de nuit, néon, écran.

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
	"blindage_d": ["acier", 2.0, Color(0.62, 0.66, 0.85), 1.0, 0.7, 0.55, 0.5, 1.0],
	"blindage_o": ["peint", 1.1, Color(1.05, 0.42, 0.07), 0.6, 0.7, 0.1, 0.75, 1.0],
	"chantier": ["peint", 3.4, Color(1.3, 0.66, 0.05), 1.0, 0.75, 0.1, 0.95, 0.75],
	"carrosserie": ["peint", 6.0, Color(0.42, 0.05, 0.05), 0.2, 0.5, 0.0, 0.3, 0.8],
}
## façades de tours : [mètres par motif, fenêtres par motif, force de la nuit, teinte]
const FACADES := {"fac_a": [38.4, Vector2(16, 12), 2.6, Color(0.75, 0.72, 0.7)], "fac_b": [38.4, Vector2(16, 12), 2.6, Color(0.8, 0.75, 0.75)], "fac_c": [28.0, Vector2(16, 8), 1.9, Color(0.8, 0.85, 1.0)],
	"fac_d": [28.0, Vector2(16, 8), 3.0, Color(0.8, 0.85, 1.0)], "fac_e": [38.4, Vector2(8, 12), 3.6, Color(0.8, 0.85, 1.0)], "fac_f": [38.4, Vector2(12, 12), 2.2, Color(0.85, 0.85, 0.95)]}
## lumières : [couleur, force]
const LUEURS := {"lampe": [Color(1.0, 0.87, 0.68), 7.0], "neon_c": [Color(0.12, 0.62, 1.0), 6.0], "neon_v": [Color(0.55, 0.12, 1.0), 6.5], "feu_rouge": [Color(1.0, 0.06, 0.03), 6.0],
	"feu_vert": [Color(0.05, 1.0, 0.45), 5.0], "feu_orange": [Color(1.0, 0.42, 0.04), 5.0], "four": [Color(1.0, 0.3, 0.05), 6.0], "phare": [Color(0.85, 0.93, 1.0), 14.0], "feu_ar": [Color(1.0, 0.03, 0.05), 8.0],
	"reacteur": [Color(0.25, 0.6, 1.0), 9.0], "oeil": [Color(1.0, 0.12, 0.05), 14.0], "plasma": [Color(0.5, 0.25, 1.0), 9.0]}
const FEUILLES := {"feuille": ["leaves_beech", Color(0.32, 0.42, 0.26)], "petale": ["leaves_beech", Color(0.85, 0.5, 0.62)], "aiguille": ["leaves_fir", Color(0.4, 0.5, 0.45)]}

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
		var s := StandardMaterial3D.new()
		s.albedo_texture = load("res://assets/textures/foliage/%s.png" % FEUILLES[nom][0])
		s.albedo_color = FEUILLES[nom][1]
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		s.alpha_scissor_threshold = 0.4
		s.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
		s.cull_mode = BaseMaterial3D.CULL_DISABLED
		s.roughness = 0.55
		s.backlight_enabled = true
		s.backlight = (FEUILLES[nom][1] as Color).darkened(0.4)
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
	_m[nom] = r
	return r


## Remplace les matières d'un modèle chargé ; renvoie son maillage visible
static func habiller(n: Node) -> void:
	for x in n.find_children("*", "MeshInstance3D", true, false):
		var mi := x as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var s := mi.mesh.surface_get_material(i)
			if s and not s is ShaderMaterial and s.resource_name != "" and not (mi.name as String).begins_with("col"):
				mi.mesh.surface_set_material(i, mat(s.resource_name))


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
	habiller(n)
	_formes[nom] = [vu.mesh, forme]
	n.free()
	return _formes[nom]
