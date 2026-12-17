class_name Grass
extends Node3D
## Herbe en 3D autour de la caméra, en deux couches de systèmes de particules GPU qui suivent la caméra :
##  - proche (jusqu'à ~24 m) : touffes serrées de brins fins, qui projettent des ombres ;
##  - lointaine (jusqu'à ~78 m) : touffes plus larges et espacées, qui prolongent la prairie.
## Les touffes sont placées par shaders/grass_particles.gdshader directement à partir des cartes de Terrain3D
## (hauteur, sols, couleur) : seulement sur les sols « herbe », jamais sur la terre nue, les routes, les chemins
## ou sous les bâtiments (le quartier y met de la terre). D'après l'exemple de particules de Terrain3D (MIT).

const LAYERS := [
	# espacement, cellule, grille, distance min, distance max, brins par touffe, rayon de touffe, ombres
	{"spacing": 0.15, "cell": 8.0, "grid": 7, "min": 0.0, "max": 22.0, "blades": 8, "spread": 0.085, "shadow": false, "segs": 4, "near": true},
	{"spacing": 0.44, "cell": 18.0, "grid": 9, "min": 18.0, "max": 72.0, "blades": 10, "spread": 0.22, "shadow": false, "segs": 2},
]

var terrain: Terrain3D
var _layers: Array[Dictionary] = []
var _last := Vector3(INF, 0, INF)


func setup(t: Terrain3D) -> void:
	terrain = t
	var noise_tex := NoiseTexture2D.new()
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_CELLULAR
	fn.frequency = 0.0145
	fn.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	noise_tex.noise = fn
	noise_tex.seamless = true
	var bm := ShaderMaterial.new()
	bm.shader = load("res://shaders/grass_blade.gdshader")
	bm.set_shader_parameter("wind_direction", Vector2(1, 0.6))
	for spec: Dictionary in LAYERS:
		var layer := {"spec": spec, "cells": [], "offsets": []}
		var rows := int(float(spec.cell) / float(spec.spacing))
		layer.rows = rows
		var pm := _process_mat(noise_tex, spec)
		layer.mat = pm
		var mesh := _clump_mesh(int(spec.blades), float(spec.spread), int(spec.segs))
		var half := int(spec.grid) / 2
		for x in range(-half, half + 1):
			for z in range(-half, half + 1):
				var gp := GPUParticles3D.new()
				gp.lifetime = 600.0
				gp.amount = rows * rows
				gp.explosiveness = 1.0
				gp.process_material = pm
				gp.draw_pass_1 = mesh
				gp.material_override = bm
				gp.fixed_fps = 30
				gp.preprocess = 1.0 / 30.0
				gp.use_fixed_seed = true
				gp.seed = 1234
				gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if spec.shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				gp.custom_aabb = AABB(Vector3(-spec.cell, -10, -spec.cell), Vector3(spec.cell * 2, 600, spec.cell * 2))
				add_child(gp)
				gp.emitting = true
				layer.cells.append(gp)
				layer.offsets.append(Vector3(x * rows * spec.spacing, 0, z * rows * spec.spacing))
				# ombres de l'herbe : seulement tout près (les 3 x 3 cellules du centre), c'est là qu'elles se voient
				if spec.get("near", false) and absi(x) <= 1 and absi(z) <= 1:
					var sh := gp.duplicate() as GPUParticles3D
					sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
					add_child(sh)
					sh.emitting = true
					layer.cells.append(sh)
					layer.offsets.append(layer.offsets[-1])
		_layers.append(layer)
	_update_params()


func _process_mat(noise_tex: NoiseTexture2D, spec: Dictionary) -> ShaderMaterial:
	var p := ShaderMaterial.new()
	p.shader = load("res://shaders/grass_particles.gdshader")
	var near: bool = spec.get("near", false)
	p.set_shader_parameter("main_noise", noise_tex)
	p.set_shader_parameter("main_noise_scale", 0.03)
	p.set_shader_parameter("position_offset", Vector3.ZERO)
	p.set_shader_parameter("align_to_normal", true)
	p.set_shader_parameter("normal_strength", 0.3)
	p.set_shader_parameter("random_rotation", true)
	p.set_shader_parameter("random_spacing", 0.95)
	# brins : hauteur réelle (m) = échelle y ; largeur = échelle x/z
	p.set_shader_parameter("min_scale", Vector3(0.75, 0.16, 0.75))
	p.set_shader_parameter("max_scale", Vector3(1.25, 0.46, 1.25))
	p.set_shader_parameter("noise_scale", 0.0041)
	p.set_shader_parameter("wind_speed", 0.025)
	p.set_shader_parameter("wind_strength", 0.9)
	p.set_shader_parameter("wind_dithering", 4.0)
	p.set_shader_parameter("wind_direction", Vector2(1, 0.6))
	p.set_shader_parameter("clod_scale_boost", 0.22)
	p.set_shader_parameter("clod_min_threshold", 0.45)
	p.set_shader_parameter("clod_max_threshold", 0.85)
	p.set_shader_parameter("patch_min_threshold", 0.06)
	p.set_shader_parameter("patch_max_threshold", 0.26)
	p.set_shader_parameter("condition_dither_range", 0.15)
	p.set_shader_parameter("surface_slope_min", 0.72)
	p.set_shader_parameter("distance_fade_ammount", 0.75 if near else 0.6)
	var mask := 0
	for id in Land.GRASSY:
		mask |= 1 << id
	p.set_shader_parameter("grass_mask", mask)
	# couleur moyenne de chaque herbe (linéaire) : les brins prolongent la texture du sol
	var cols := PackedVector3Array()
	cols.resize(32)
	cols.fill(Vector3(0.1, 0.14, 0.04))
	cols[Land.T_GRASS] = Vector3(0.11, 0.17, 0.04)
	cols[Land.T_MEADOW] = Vector3(0.1, 0.17, 0.035)
	cols[Land.T_DARK] = Vector3(0.065, 0.11, 0.03)
	cols[Land.T_DRY] = Vector3(0.16, 0.15, 0.06)
	p.set_shader_parameter("grass_colors", cols)
	var hs := PackedFloat32Array()
	hs.resize(32)
	hs.fill(0.8)
	hs[Land.T_GRASS] = 0.45      # gazon tondu
	hs[Land.T_DARK] = 0.75
	hs[Land.T_MEADOW] = 1.15     # pré
	hs[Land.T_DRY] = 1.0
	p.set_shader_parameter("grass_heights", hs)
	p.set_shader_parameter("min_dist", float(spec.min))
	return p


## Touffe de brins effilés, courbés, de hauteurs différentes ; hauteur ~1, mise à l'échelle par particule.
## UV.y = 0 au pied, 1 au bout ; UV.x = travers du brin ; UV2 = (hasard du brin, rang dans la touffe).
func _clump_mesh(blades: int, spread: float, segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5 + blades
	for b in blades:
		var ang := rng.randf() * TAU
		var dir := Vector3(cos(ang), 0, sin(ang))
		var face := ang + PI * 0.5 + rng.randf_range(-0.6, 0.6)
		var side := Vector3(cos(face), 0, sin(face))
		var root := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * spread
		var lean := rng.randf_range(0.03, 0.3) * (1.6 if rng.randf() < 0.15 else 1.0)
		var h := rng.randf_range(0.55, 1.0)
		var w := rng.randf_range(0.007, 0.012) * (1.0 + spread * 3.0)
		var rnd := rng.randf()
		var pts: Array[Vector3] = []
		var wid: Array[float] = []
		for s in segs + 1:
			var t := float(s) / segs
			pts.append(root + dir * lean * t * t + Vector3(0, h * t * (1.0 - lean * lean * 0.5 * t), 0))
			wid.append(w * (1.0 - pow(t, 1.6) * 0.95))
		var key := Vector2(rnd, float(b) / blades)
		for s in segs:
			var t0 := float(s) / segs
			var t1 := float(s + 1) / segs
			var fwd := (pts[s + 1] - pts[s]).normalized()
			var n := fwd.cross(side).normalized()
			if n.dot(dir) < 0.0:
				n = -n
			# normales arrondies : chaque bord penche vers l'extérieur (le brin a l'air rond, pas plat)
			var nl := (n - side * 0.6).normalized()
			var nr := (n + side * 0.6).normalized()
			var a := pts[s] - side * wid[s]
			var bb := pts[s] + side * wid[s]
			var c := pts[s + 1] + side * wid[s + 1]
			var d := pts[s + 1] - side * wid[s + 1]
			_v(st, a, nl, Vector2(0, t0), key)
			_v(st, bb, nr, Vector2(1, t0), key)
			_v(st, c, nr, Vector2(1, t1), key)
			_v(st, a, nl, Vector2(0, t0), key)
			_v(st, c, nr, Vector2(1, t1), key)
			_v(st, d, nl, Vector2(0, t1), key)
	return st.commit()


func _v(st: SurfaceTool, p: Vector3, n: Vector3, uv: Vector2, uv2: Vector2) -> void:
	st.set_normal(n)
	st.set_uv(uv)
	st.set_uv2(uv2)
	st.add_vertex(p)


func _physics_process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or terrain == null:
		return
	var pos := cam.global_position
	# l'herbe ne sert à rien vue de haut : on la coupe au-dessus de 120 m du sol
	visible = pos.y - Game.CITY_H < 120.0
	if not visible or _last.distance_squared_to(pos) < 0.25:
		return
	_last = pos
	for layer: Dictionary in _layers:
		var spec: Dictionary = layer.spec
		var sp: float = spec.spacing
		var snap := Vector3(pos.x, 0, pos.z).snapped(Vector3.ONE * sp)
		var cells: Array = layer.cells
		var offs: Array = layer.offsets
		for i in cells.size():
			var gp: GPUParticles3D = cells[i]
			gp.global_position = ((snap + offs[i]) / sp).round() * sp
			gp.restart(true)
		# la vraie position (hauteur comprise) : le fondu à distance en dépend
		RenderingServer.material_set_param((layer.mat as ShaderMaterial).get_rid(), "camera_position", pos)


## À rappeler quand les cartes du terrain changent (construction dans un quartier).
func _update_params() -> void:
	var d := terrain.data
	for layer: Dictionary in _layers:
		var spec: Dictionary = layer.spec
		var rid := (layer.mat as ShaderMaterial).get_rid()
		var vals := {
			"_background_mode": terrain.material.world_background,
			"_vertex_spacing": terrain.vertex_spacing,
			"_vertex_density": 1.0 / terrain.vertex_spacing,
			"_region_size": float(terrain.region_size),
			"_region_texel_size": 1.0 / terrain.region_size,
			"_region_map_size": 32,
			"_region_map": d.get_region_map(),
			"_region_locations": d.get_region_locations(),
			"_height_maps": d.get_height_maps_rid(),
			"_control_maps": d.get_control_maps_rid(),
			"_color_maps": d.get_color_maps_rid(),
			"instance_spacing": spec.spacing,
			"instance_rows": layer.rows,
			"max_dist": spec.max,
		}
		for k in vals:
			RenderingServer.material_set_param(rid, k, vals[k])


func refresh() -> void:
	_update_params()
	_last = Vector3(INF, 0, INF)
