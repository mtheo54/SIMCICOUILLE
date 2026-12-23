extends RefCounted
## Les espèces d'arbres du jeu, fabriquées avec Cosmo Tree Gen (CosmonautFrog, licence MIT, addons/cosmo_tree_gen).
const A := "res://addons/cosmo_tree_gen/"

static func niveau(d: Dictionary) -> CosmoBranchLevel:
	var b := CosmoBranchLevel.new()
	for k in d:
		b.set(k, courbe(d[k]) if d[k] is Array else d[k])
	return b


static func courbe(pts: Array) -> Curve:
	var c := Curve.new()
	for p in pts:
		c.max_value = maxf(c.max_value, p[1])
	for p in pts:
		c.add_point(Vector2(p[0], p[1]))
	return c


const RACINES := {"count": 5, "start": 0.0, "end": 0.03, "angle": 90.0, "length": 0.2, "segments": 4, "gnarl": 1.1, "up_force": -0.8}
const FEUILLU := [{"count": 7, "terminal": true, "start": 0.36, "end": 0.92, "angle": 54.0, "length": 0.5, "radius": 0.65, "gnarl": 0.25, "up_force": 0.2},
	{"count": 4, "terminal": true, "start": 0.05, "end": 1.0, "angle": 45.0, "length": 0.42, "segments": 2, "gnarl": 0.4},
	{"count": 3, "terminal": true, "start": 0.12, "end": 0.94, "length": 0.48, "segments": 1, "up_force": 0.4}]
const FEUILLES := {"type": 2, "leaf_count": 4, "leaf_tip": true, "leaf_size": 0.62, "leaf_size_variance": 0.3, "leaf_start": 0.2, "leaf_angle": 55.0, "leaf_inner_ao": 0.45}

## tronc, branches, feuilles, [bas, haut du feuillage], écorce, image de feuille
const ESPECES := {
	"arbre_rond": {"tronc": {"height": 5.6, "radius_bottom": 0.3, "radius_top": 0.05, "lean": 0.35, "flare": 0.7, "flare_height": 0.3, "flare_lobes": 1.0},
		"branches": FEUILLU, "feuilles": FEUILLES, "teintes": [Color(0.3, 0.56, 0.17), Color(0.58, 0.8, 0.27)], "ecorce": Color(0.62, 0.48, 0.38), "graine": 42},
	"arbre_haut": {"tronc": {"height": 8.2, "radius_bottom": 0.27, "radius_top": 0.04, "lean": 0.4, "wobble": 0.25, "flare": 0.6, "flare_height": 0.2},
		"branches": [{"count": 12, "terminal": true, "start": 0.3, "end": 0.95, "angle": 42.0, "length": 0.3, "radius": 0.5, "gnarl": 0.3, "up_force": 0.5},
			{"count": 5, "terminal": true, "start": 0.1, "end": 1.0, "angle": 45.0, "length": 0.42, "segments": 2, "gnarl": 0.4}],
		"feuilles": {"type": 2, "leaf_count": 6, "leaf_tip": true, "leaf_size": 0.72, "leaf_start": 0.1, "leaf_angle": 55.0, "leaf_inner_ao": 0.45},
		"teintes": [Color(0.25, 0.5, 0.2), Color(0.5, 0.72, 0.3)], "ecorce": Color(0.55, 0.45, 0.38), "graine": 7},
	"cerisier": {"tronc": {"height": 4.4, "radius_bottom": 0.27, "radius_top": 0.06, "lean": 0.7, "wobble": 0.35, "flare": 0.6},
		"branches": [{"count": 6, "terminal": true, "start": 0.4, "end": 0.95, "angle": 62.0, "length": 0.72, "radius": 0.65, "gnarl": 0.45, "up_force": 0.1},
			{"count": 4, "terminal": true, "start": 0.1, "end": 1.0, "angle": 45.0, "length": 0.42, "segments": 2, "gnarl": 0.5},
			{"count": 3, "terminal": true, "start": 0.12, "end": 0.94, "length": 0.45, "segments": 1}],
		"feuilles": FEUILLES, "teintes": [Color(0.9, 0.45, 0.6), Color(1.0, 0.76, 0.84)], "ecorce": Color(0.42, 0.3, 0.3), "graine": 12, "texture": 0.05},
	"saule": {"tronc": {"height": 5.4, "radius_bottom": 0.42, "radius_top": 0.09, "lean": 0.5, "wobble": 0.3, "flare": 0.9, "flare_lobes": 1.0},
		"branches": [{"count": 9, "terminal": true, "start": 0.5, "end": 1.0, "angle": 48.0, "length": 0.62, "radius": 0.55, "gnarl": 0.3, "up_force": 0.1, "segments": 4},
			{"count": 7, "terminal": true, "start": 0.25, "end": 1.0, "angle": 50.0, "length": 0.85, "segments": 5, "gnarl": 0.15, "up_force": -3.4}],
		"feuilles": {"type": 2, "leaf_count": 11, "leaf_tip": true, "leaf_size": 0.6, "leaf_start": 0.05, "leaf_angle": 35.0, "leaf_gravity": 0.65, "leaf_inner_ao": 0.5},
		"teintes": [Color(0.34, 0.47, 0.2), Color(0.56, 0.68, 0.3)], "ecorce": Color(0.45, 0.4, 0.34), "graine": 5},
	"sapin": {"tronc": {"height": 9.0, "radius_bottom": 0.27, "radius_top": 0.02, "lean": 0.12, "wobble": 0.06, "flare": 0.5},
		"branches": [{"count": 46, "start": 0.12, "end": 0.985, "angle": 82.0, "length": 0.34, "length_curve": [[0.0, 1.0], [0.5, 0.62], [1.0, 0.07]], "radius": 0.35, "gnarl": 0.12, "up_force": -0.35, "segments": 3}],
		"feuilles": {"type": 2, "leaf_count": 8, "leaf_tip": true, "leaf_size": 1.05, "leaf_start": 0.05, "leaf_angle": 46.0, "leaf_gravity": 0.15, "leaf_length_influence": 0.55, "leaf_inner_ao": 0.4},
		"teintes": [Color(0.14, 0.4, 0.26), Color(0.3, 0.6, 0.36)], "ecorce": Color(0.42, 0.32, 0.26), "graine": 3, "aiguilles": true, "texture": 0.1},
	"arbre_mort": {"tronc": {"height": 5.0, "radius_bottom": 0.3, "radius_top": 0.05, "lean": 0.9, "wobble": 0.5, "flare": 0.9, "flare_lobes": 1.0},
		"branches": [{"count": 6, "terminal": true, "start": 0.35, "end": 0.95, "angle": 55.0, "length": 0.55, "radius": 0.6, "gnarl": 0.8, "broken_chance": 0.25},
			{"count": 4, "start": 0.15, "end": 1.0, "angle": 48.0, "length": 0.45, "segments": 3, "gnarl": 0.9}, {"count": 2, "start": 0.3, "end": 0.95, "length": 0.4, "segments": 2, "gnarl": 0.8}],
		"feuilles": {"type": 0}, "teintes": [Color.WHITE, Color.WHITE], "ecorce": Color(0.5, 0.45, 0.42), "graine": 9},
	"bouleau": {"tronc": {"height": 7.0, "radius_bottom": 0.16, "radius_top": 0.03, "lean": 0.6, "wobble": 0.3, "flare": 0.3},
		"branches": [{"count": 11, "terminal": true, "start": 0.35, "end": 0.95, "angle": 40.0, "length": 0.32, "radius": 0.45, "gnarl": 0.3, "up_force": -0.3},
			{"count": 4, "terminal": true, "start": 0.15, "end": 1.0, "angle": 45.0, "length": 0.45, "segments": 3, "up_force": -1.2}],
		"feuilles": {"type": 2, "leaf_count": 5, "leaf_tip": true, "leaf_size": 0.5, "leaf_start": 0.1, "leaf_angle": 50.0, "leaf_gravity": 0.3, "leaf_inner_ao": 0.6},
		"teintes": [Color(0.45, 0.62, 0.2), Color(0.72, 0.82, 0.32)], "ecorce": Color(1.0, 0.98, 0.94), "blanche": true, "graine": 21},
	"chene_geant": {"tronc": {"height": 9.5, "radius_bottom": 0.85, "radius_top": 0.22, "lean": 0.8, "wobble": 0.5, "flare": 1.0, "flare_height": 0.22, "flare_lobes": 1.0, "quality": 2},
		"branches": [{"count": 9, "terminal": true, "start": 0.32, "end": 0.95, "angle": 66.0, "length": 0.75, "radius": 0.6, "gnarl": 0.45, "up_force": 0.25, "segments": 4},
			{"count": 5, "terminal": true, "start": 0.15, "end": 1.0, "angle": 48.0, "length": 0.42, "segments": 3, "gnarl": 0.5},
			{"count": 3, "terminal": true, "start": 0.12, "end": 0.94, "length": 0.48, "segments": 1, "up_force": 0.3}],
		"feuilles": {"type": 2, "leaf_count": 6, "leaf_tip": true, "leaf_size": 0.85, "leaf_start": 0.1, "leaf_angle": 55.0, "leaf_inner_ao": 0.4},
		"teintes": [Color(0.24, 0.46, 0.15), Color(0.48, 0.7, 0.24)], "ecorce": Color(0.52, 0.42, 0.34), "graine": 31},
	"arbre_automne": {"tronc": {"height": 5.8, "radius_bottom": 0.3, "radius_top": 0.05, "lean": 0.5, "flare": 0.7, "flare_height": 0.3, "flare_lobes": 1.0},
		"branches": FEUILLU, "feuilles": FEUILLES, "teintes": [Color(0.75, 0.3, 0.08), Color(0.98, 0.66, 0.16)], "ecorce": Color(0.5, 0.4, 0.34), "graine": 64, "texture": 0.08},
	"arbre_sombre": {"tronc": {"height": 6.2, "radius_bottom": 0.38, "radius_top": 0.06, "lean": 1.0, "wobble": 0.6, "flare": 1.0, "flare_lobes": 1.0},
		"branches": [{"count": 7, "terminal": true, "start": 0.36, "end": 0.92, "angle": 60.0, "length": 0.55, "radius": 0.6, "gnarl": 0.8},
			{"count": 4, "terminal": true, "start": 0.05, "end": 1.0, "angle": 48.0, "length": 0.42, "segments": 3, "gnarl": 0.8},
			{"count": 2, "terminal": true, "start": 0.2, "end": 0.94, "length": 0.45, "segments": 1}],
		"feuilles": FEUILLES, "teintes": [Color(0.13, 0.26, 0.2), Color(0.26, 0.42, 0.28)], "ecorce": Color(0.34, 0.3, 0.32), "graine": 77},
	"arbre_magique": {"tronc": {"height": 6.0, "radius_bottom": 0.32, "radius_top": 0.05, "lean": 0.8, "wobble": 0.6, "flare": 1.0, "flare_lobes": 1.0},
		"branches": FEUILLU, "feuilles": FEUILLES, "teintes": [Color(0.3, 0.32, 0.85), Color(0.45, 0.95, 0.95)], "ecorce": Color(0.5, 0.4, 0.62), "graine": 88, "texture": 0.03},
	"buisson": {"tronc": {"height": 1.1, "radius_bottom": 0.07, "radius_top": 0.03, "amount": 4, "spread": 1.6, "lean": 0.45, "wobble": 0.1},
		"branches": [{"count": 6, "terminal": true, "start": 0.05, "end": 0.95, "angle": 58.0, "length": 0.7, "segments": 2, "gnarl": 0.4}],
		"feuilles": {"type": 2, "leaf_count": 5, "leaf_tip": true, "leaf_size": 0.5, "leaf_start": 0.1, "leaf_angle": 55.0, "leaf_inner_ao": 0.45},
		"teintes": [Color(0.28, 0.5, 0.17), Color(0.5, 0.72, 0.26)], "ecorce": Color(0.45, 0.36, 0.3), "graine": 15},
	"buisson_fleuri": {"tronc": {"height": 1.0, "radius_bottom": 0.07, "radius_top": 0.03, "amount": 4, "spread": 1.6, "lean": 0.5, "wobble": 0.1},
		"branches": [{"count": 6, "terminal": true, "start": 0.05, "end": 0.95, "angle": 58.0, "length": 0.7, "segments": 2, "gnarl": 0.4}],
		"feuilles": {"type": 2, "leaf_count": 5, "leaf_tip": true, "leaf_size": 0.45, "leaf_start": 0.1, "leaf_angle": 55.0, "leaf_inner_ao": 0.45},
		"teintes": [Color(0.35, 0.55, 0.22), Color(1.0, 0.7, 0.85)], "ecorce": Color(0.45, 0.36, 0.3), "graine": 16, "texture": 0.05},
}


## Le sapin de la toundra : le même, givré
static func fiche(nom: String) -> Dictionary:
	if nom == "sapin_neige":
		var e: Dictionary = ESPECES["sapin"].duplicate()
		e.teintes = [Color(0.3, 0.5, 0.46), Color(0.92, 0.97, 1.0)]
		e.graine = 4
		return e
	return ESPECES[nom]


static func arbre(nom: String, graine := -1) -> CosmoTreeGen:
	var e := fiche(nom)
	var a := CosmoTreeGen.new()
	a.auto_generate = false
	a.noise_seed = int(e.graine) if graine < 0 else graine
	var t := CosmoTrunkParams.new()
	for k in e.tronc:
		t.set(k, e.tronc[k])
	t.sink_depth = 0.5
	t.roots = niveau(RACINES)
	a.trunk_params = t
	var bl: Array[CosmoBranchLevel] = []
	for b in e.branches:
		bl.append(niveau(b))
	a.branch_levels = bl
	var f := CosmoFoliageParams.new()
	for k in e.feuilles:
		f.set(k, e.feuilles[k])
	a.foliage_params = f
	var ec := ShaderMaterial.new()
	ec.shader = load("res://shaders/ecorce.gdshader")
	ec.set_shader_parameter("teinte", e.ecorce)
	if e.get("blanche", false):
		ec.set_shader_parameter("claire", 1.0)
		ec.set_shader_parameter("bouleau", 1.0)
	else:
		ec.set_shader_parameter("image", load(A + "textures/bark.png"))
	a.trunk_material = ec
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/feuillage.gdshader")
	m.set_shader_parameter("feuilles", load("res://assets/monde/arbres/aiguilles.png" if e.get("aiguilles", false) else A + "textures/branchlet_01.png"))
	m.set_shader_parameter("teinte", e.teintes[0])
	m.set_shader_parameter("teinte_haut", e.teintes[1])
	m.set_shader_parameter("hauteur", float(e.tronc.height) * 1.15)
	m.set_shader_parameter("garde_texture", float(e.get("texture", 0.3)))
	a.foliage_material = m
	a.foliage_params.leaf_aspect = 0.64
	return a
