class_name Armory
extends Node3D
## La Salle des Légendes, derrière l'Assemblée : un pavillon ouvert à colonnes sur un podium de pierre,
## sol de marbre poli, verrière. Douze vitrines exposent les armes légendaires des boss (docs/BOSS.md),
## modélisées dans Blender (tools/blender/make_weapons.py). Chaque arme flotte et tourne lentement sous un projecteur.

const W := 26.0           # largeur du pavillon (x)
const D := 16.0           # profondeur (z)
const PODIUM := 0.9
const COL_H := 7.5

# fichier, nom affiché, pouvoir, disposition (vertical / horizontal / flat), teinte du projecteur
const WEAPONS := [
	["arc_spores", "Arc Lueur-des-Spores", "Ses flèches plantent des champignons\nqui éclatent en spores.", "vertical", Color(0.6, 1.0, 0.85)],
	["fusil_prisme", "Fusil Prisme", "Chaque tir se divise en trois rayons\nau contact d'une surface.", "horizontal", Color(0.7, 0.95, 1.0)],
	["marteau_bascule", "Marteau de bascule", "Frapper le sol inverse la gravité\nà 8 mètres à la ronde.", "vertical", Color(0.85, 0.7, 1.0)],
	["griffes_sixgriffe", "Griffes de Sixgriffe", "Combos ultra rapides,\ncourse murale prolongée.", "upright", Color(1.0, 0.85, 0.7)],
	["trident_marees", "Trident des marées", "Le coup chargé appelle une vague ;\nlancé, il revient comme un harpon.", "vertical", Color(0.6, 0.95, 1.0)],
	["hache_blizzard", "Hache Blizzard", "Chaque coup gèle ; le coup chargé\ndéclenche une tempête de neige.", "vertical", Color(0.75, 0.9, 1.0)],
	["pistolet_miasme", "Pistolet Miasme", "Le premier tir laisse un nuage de gaz,\nle second l'enflamme.", "horizontal", Color(0.8, 1.0, 0.65)],
	["epee_fournaise", "Épée Fournaise", "Chauffe à chaque coup jusqu'au blanc\net fait fondre les armures.", "vertical", Color(1.0, 0.75, 0.55)],
	["lance_aurore", "Lance d'aurore", "Lancée, elle revient en laissant\nune traînée de lumière aveuglante.", "vertical", Color(1.0, 0.92, 0.7)],
	["canon_anciens", "Canon des Anciens", "Rafale, ou rayon chargé\nqui désintègre.", "horizontal", Color(0.65, 0.95, 1.0)],
	["gantelet_assemblage", "Gantelet d'assemblage", "Fabrique une tourelle ou un mur\navec la ferraille alentour.", "upright", Color(1.0, 0.8, 0.6)],
	["grimoire_vivant", "Grimoire vivant", "Relance le dernier sort…\nmais lit à voix haute.", "flat", Color(0.85, 0.7, 1.0)],
]

var _spinners: Array[Node3D] = []
var _t := 0.0
static var _mats := {}


func build() -> void:
	_pavilion()
	for i in WEAPONS.size():
		var row := i / 6
		var col := i % 6
		var x := (col - 2.5) * 3.7
		var z := -2.6 if row == 0 else 2.6
		_case(Vector3(x, PODIUM, z), WEAPONS[i], row == 1)   # les deux rangées regardent l'allée centrale


func _process(dt: float) -> void:
	if "--still" in OS.get_cmdline_user_args():
		for sp in _spinners:
			sp.rotation.y = 0.35
		return
	_t += dt
	for i in _spinners.size():
		var s := _spinners[i]
		s.rotation.y += dt * 0.35
		s.position.y = s.get_meta("y0") + sin(_t * 1.1 + i) * 0.03


# ---------------------------------------------------------------- pavillon
func _pavilion() -> void:
	var stone := Geo.new_st()
	# podium à trois marches sur tout le pourtour
	for k in 3:
		var g := (2 - k) * 0.55
		Geo.box(stone, Vector3(0, PODIUM * (k + 1) / 6.0, 0), Vector3(W + 2.0 + g * 2.0, PODIUM * (k + 1) / 3.0, D + 2.0 + g * 2.0))
	# entablement (poutres de pierre sur les colonnes) et corniche
	var top := PODIUM + COL_H
	for sz: float in [-1.0, 1.0]:
		Geo.box(stone, Vector3(0, top + 0.45, sz * D * 0.5), Vector3(W + 1.2, 0.9, 1.0))
		Geo.box(stone, Vector3(0, top + 1.0, sz * D * 0.5), Vector3(W + 1.8, 0.22, 1.5))
	for sx: float in [-1.0, 1.0]:
		Geo.box(stone, Vector3(sx * W * 0.5, top + 0.45, 0), Vector3(1.0, 0.9, D + 1.2))
		Geo.box(stone, Vector3(sx * W * 0.5, top + 1.0, 0), Vector3(1.5, 0.22, D + 1.8))
	# poutres intérieures de la verrière
	for k in 5:
		Geo.box(stone, Vector3((k - 2) * W / 5.0, top + 0.7, 0), Vector3(0.3, 0.35, D))
	Geo.commit(stone, Geo.mat("stone"), self, true, true)
	# colonnes cannelées : fût + base + chapiteau
	var cols := Geo.new_st()
	var gold := Geo.new_st()
	var nx := 7
	var nz := 4
	for i in nx:
		for j in nz:
			if i != 0 and i != nx - 1 and j != 0 and j != nz - 1:
				continue
			var p := Vector3(lerpf(-W * 0.5, W * 0.5, i / float(nx - 1)), PODIUM, lerpf(-D * 0.5, D * 0.5, j / float(nz - 1)))
			Geo.box(cols, p + Vector3(0, 0.2, 0), Vector3(1.0, 0.4, 1.0))
			Geo.cylinder(cols, p + Vector3(0, 0.4, 0), 0.42, 0.2, 24)
			Geo.cylinder(cols, p + Vector3(0, 0.6, 0), 0.36, COL_H - 1.2, 24, 0.31)
			Geo.cylinder(gold, p + Vector3(0, COL_H - 0.62, 0), 0.33, 0.08, 24)
			Geo.cylinder(cols, p + Vector3(0, COL_H - 0.55, 0), 0.31, 0.25, 24, 0.5)
			Geo.box(cols, p + Vector3(0, COL_H - 0.15, 0), Vector3(1.1, 0.3, 1.1))
	var cm := Geo.commit(cols, Geo.mat("marble"), self, true, false)
	Geo.commit(gold, _mat("laiton"), self, true, false)
	_collide_columns(cm)
	# sol de marbre poli (reflets) avec bandes de laiton
	var floor_st := Geo.new_st()
	Geo.box(floor_st, Vector3(0, PODIUM + 0.01, 0), Vector3(W + 1.0, 0.02, D + 1.0), true)
	var fm := Geo.commit(floor_st, _marble_floor(), self, false, false)
	fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var inlay := Geo.new_st()
	for sz: float in [-1.0, 1.0]:
		Geo.box(inlay, Vector3(0, PODIUM + 0.022, sz * (D * 0.5 - 0.6)), Vector3(W - 0.6, 0.006, 0.08), true)
	for sx: float in [-1.0, 1.0]:
		Geo.box(inlay, Vector3(sx * (W * 0.5 - 0.6), PODIUM + 0.022, 0), Vector3(0.08, 0.006, D - 1.2), true)
	Geo.box(inlay, Vector3(0, PODIUM + 0.022, 0), Vector3(W - 3.0, 0.006, 0.08), true)
	Geo.commit(inlay, _mat("laiton"), self, false, false)
	# verrière : panneaux de verre entre les poutres
	var glass := Geo.new_st()
	Geo.box(glass, Vector3(0, top + 0.86, 0), Vector3(W - 0.4, 0.02, D - 0.4), true)
	var gm := Geo.commit(glass, _mat("verre_toit"), self, false, false)
	gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# fronton : inscription
	for sz: float in [-1.0, 1.0]:
		var lab := Label3D.new()
		lab.text = "SALLE DES LÉGENDES"
		lab.font_size = 160
		lab.pixel_size = 0.004
		lab.outline_size = 0
		lab.modulate = Color(0.25, 0.2, 0.12)
		lab.position = Vector3(0, top + 0.45, sz * (D * 0.5 + 0.51))
		lab.rotation.y = 0.0 if sz > 0 else PI
		lab.shaded = true
		add_child(lab)
	# lumière d'ambiance chaude sous la verrière
	var amb := OmniLight3D.new()
	amb.position = Vector3(0, top - 1.0, 0)
	amb.omni_range = 18.0
	amb.light_energy = 0.6
	amb.light_color = Color(1.0, 0.9, 0.75)
	amb.shadow_enabled = false
	add_child(amb)


func _collide_columns(_mi: MeshInstance3D) -> void:
	var body := StaticBody3D.new()
	add_child(body)
	var nx := 7
	var nz := 4
	for i in nx:
		for j in nz:
			if i != 0 and i != nx - 1 and j != 0 and j != nz - 1:
				continue
			var cs := CollisionShape3D.new()
			var cyl := CylinderShape3D.new()
			cyl.radius = 0.4
			cyl.height = COL_H
			cs.shape = cyl
			cs.position = Vector3(lerpf(-W * 0.5, W * 0.5, i / float(nx - 1)), PODIUM + COL_H * 0.5, lerpf(-D * 0.5, D * 0.5, j / float(nz - 1)))
			body.add_child(cs)


# ---------------------------------------------------------------- vitrines
func _case(p: Vector3, w: Array, faces_north: bool) -> void:
	var holder := Node3D.new()
	holder.position = p
	holder.rotation.y = PI if faces_north else 0.0
	add_child(holder)
	# socle : pierre sombre, plinthe et corniche dorées
	var st := Geo.new_st()
	Geo.box(st, Vector3(0, 0.5, 0), Vector3(1.1, 1.0, 1.1))
	var dark := Geo.commit(st, _mat("socle"), holder, true, false)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.2, 3.2, 1.2)
	cs.shape = bs
	cs.position.y = 1.6
	body.add_child(cs)
	dark.add_child(body)
	var g := Geo.new_st()
	Geo.box(g, Vector3(0, 0.04, 0), Vector3(1.2, 0.08, 1.2))
	Geo.box(g, Vector3(0, 0.98, 0), Vector3(1.2, 0.05, 1.2))
	Geo.box(g, Vector3(0, 3.1, 0), Vector3(1.2, 0.06, 1.2))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			Geo.box(g, Vector3(sx * 0.57, 2.05, sz * 0.57), Vector3(0.04, 2.1, 0.04))
	Geo.commit(g, _mat("laiton"), holder, true, false)
	# globe de verre
	var gl := Geo.new_st()
	Geo.box(gl, Vector3(0, 2.05, 0), Vector3(1.12, 2.1, 1.12))
	var glass := Geo.commit(gl, _mat("vitrine"), holder, false, false)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# plaque : nom et pouvoir
	var lab := Label3D.new()
	lab.text = str(w[1]).to_upper()
	lab.font_size = 56
	lab.pixel_size = 0.0021
	lab.outline_size = 0
	lab.modulate = Color(0.95, 0.85, 0.55)
	lab.position = Vector3(0, 0.72, 0.556)
	lab.shaded = false
	holder.add_child(lab)
	var desc := Label3D.new()
	desc.text = str(w[2])
	desc.font_size = 36
	desc.pixel_size = 0.0017
	desc.outline_size = 0
	desc.modulate = Color(0.85, 0.85, 0.82)
	desc.position = Vector3(0, 0.5, 0.556)
	holder.add_child(desc)
	# l'arme
	var mesh := _weapon_mesh(str(w[0]))
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	for i in mesh.get_surface_count():
		var m := mesh.surface_get_material(i)
		mi.set_surface_override_material(i, _weapon_mat(m))
	var aabb := mesh.get_aabb()
	var spin := Node3D.new()
	holder.add_child(spin)
	var pivot := Node3D.new()
	spin.add_child(pivot)
	pivot.add_child(mi)
	var pose: String = w[3]
	match pose:
		"horizontal":
			pivot.rotation = Vector3(0, 0, 0.12)
		"flat":
			pivot.rotation = Vector3(1.0, 0, 0)       # couverture tournée vers le visiteur
		"upright":
			pivot.rotation = Vector3(PI / 2, 0, 0)    # gantelet debout, doigts en l'air, dos de la main vers le visiteur
	var ext := aabb.size
	var big := maxf(ext.x, maxf(ext.y, ext.z))
	# on met chaque arme à l'échelle de sa vitrine pour qu'elle se lise de loin
	var limit: float = {"vertical": 1.75, "horizontal": 1.02, "flat": 0.75, "upright": 1.0}[pose]
	var sc := clampf(limit / big, 0.5, 2.5)
	pivot.scale = Vector3.ONE * sc
	mi.position = -aabb.get_center()
	spin.position.y = 2.05
	spin.set_meta("y0", 2.05)
	spin.rotation.y = randf() * TAU
	_spinners.append(spin)
	# projecteur au plafond de la vitrine + lueur au socle
	var sl := SpotLight3D.new()
	sl.position = Vector3(0, 3.05, 0)
	sl.rotation.x = -PI / 2
	sl.spot_range = 3.4
	sl.spot_angle = 32.0
	sl.light_energy = 6.0
	sl.light_color = w[4]
	sl.shadow_enabled = true
	holder.add_child(sl)
	var fill := OmniLight3D.new()
	fill.position = Vector3(0.45, 1.3, 0.45)
	fill.omni_range = 1.6
	fill.light_energy = 0.5
	fill.light_color = w[4]
	holder.add_child(fill)


func _weapon_mesh(key: String) -> Mesh:
	var src := (load("res://assets/weapons/%s.glb" % key) as PackedScene).instantiate()
	var mesh: Mesh
	for n in src.find_children("*", "MeshInstance3D", true, false):
		mesh = (n as MeshInstance3D).mesh
	src.free()
	return mesh


# ---------------------------------------------------------------- matières
func _weapon_mat(m: Material) -> Material:
	var nm := m.resource_name if m else ""
	return _mat(nm)


static func _mat(nm: String) -> Material:
	if _mats.has(nm):
		return _mats[nm]
	var m := StandardMaterial3D.new()
	var defs := {
		"acier": [Color(0.74, 0.75, 0.77), 1.0, 0.2], "acier_noir": [Color(0.09, 0.095, 0.1), 1.0, 0.3],
		"or": [Color(1.0, 0.76, 0.36), 1.0, 0.2], "bronze": [Color(0.62, 0.4, 0.22), 1.0, 0.32],
		"cuivre": [Color(0.86, 0.48, 0.32), 1.0, 0.28], "cuir": [Color(0.22, 0.11, 0.055), 0.0, 0.6],
		"cuir_noir": [Color(0.045, 0.04, 0.035), 0.0, 0.5], "bois": [Color(0.34, 0.18, 0.085), 0.0, 0.5],
		"bois_sombre": [Color(0.13, 0.075, 0.04), 0.0, 0.5], "os": [Color(0.86, 0.8, 0.66), 0.0, 0.42],
		"pierre": [Color(0.3, 0.29, 0.27), 0.0, 0.8], "nacre": [Color(0.92, 0.9, 0.96), 0.35, 0.12],
		"papier": [Color(0.88, 0.82, 0.68), 0.0, 0.85], "tissu": [Color(0.5, 0.05, 0.07), 0.0, 0.85],
		"champignon": [Color(0.55, 0.35, 0.6), 0.0, 0.5], "laiton": [Color(0.62, 0.47, 0.25), 1.0, 0.38], "socle": [Color(0.07, 0.07, 0.075), 0.0, 0.25],
	}
	if nm.begins_with("lueur"):
		var c := {"lueur_cyan": Color(0.25, 0.95, 1.0), "lueur_orange": Color(1.0, 0.42, 0.06), "lueur_violet": Color(0.7, 0.3, 1.0),
			"lueur_vert": Color(0.5, 1.0, 0.22), "lueur_or": Color(1.0, 0.82, 0.4), "lueur_spore": Color(0.35, 1.0, 0.78)}.get(nm, Color.WHITE) as Color
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 3.5
		m.roughness = 0.3
	elif nm in ["cristal", "glace", "gaz", "vitrine", "verre_toit"]:
		var c := {"cristal": Color(0.78, 0.93, 1.0, 0.3), "glace": Color(0.75, 0.92, 1.0, 0.55), "gaz": Color(0.45, 0.95, 0.3, 0.35),
			"vitrine": Color(0.9, 0.95, 1.0, 0.06), "verre_toit": Color(0.75, 0.85, 0.9, 0.25)}[nm] as Color
		m.albedo_color = c
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS if nm == "glace" else BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.02 if nm != "glace" else 0.15
		m.metallic_specular = 1.0
		m.cull_mode = BaseMaterial3D.CULL_DISABLED if nm in ["vitrine", "verre_toit"] else BaseMaterial3D.CULL_BACK
		m.rim_enabled = nm != "verre_toit"
		m.rim = 0.6
		if nm == "glace":
			m.emission_enabled = true
			m.emission = Color(0.3, 0.6, 0.9)
			m.emission_energy_multiplier = 0.4
		if nm == "gaz":
			m.emission_enabled = true
			m.emission = Color(0.3, 0.9, 0.15)
			m.emission_energy_multiplier = 0.8
	else:
		var d: Array = defs.get(nm, [Color(0.5, 0.5, 0.5), 0.0, 0.5])
		m.albedo_color = d[0]
		m.metallic = d[1]
		m.roughness = d[2]
		if nm == "socle":
			m.clearcoat_enabled = true
			m.clearcoat = 0.8
	_mats[nm] = m
	return m


func _marble_floor() -> Material:
	var m := StandardMaterial3D.new()
	var tex := NoiseTexture2D.new()
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.frequency = 0.012
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 4
	n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	tex.noise = n
	tex.width = 1024
	tex.height = 1024
	tex.seamless = true
	var grad := Gradient.new()
	grad.set_color(0, Color(0.93, 0.92, 0.9))
	grad.set_color(1, Color(0.42, 0.4, 0.38))
	grad.add_point(0.12, Color(0.88, 0.87, 0.85))
	tex.color_ramp = grad
	m.albedo_texture = tex
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.12
	m.roughness = 0.08
	m.metallic_specular = 0.7
	m.clearcoat_enabled = true
	m.clearcoat = 1.0
	m.clearcoat_roughness = 0.02
	return m
