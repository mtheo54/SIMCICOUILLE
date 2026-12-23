class_name Nuages
extends Node
## Nuages en volume du monde du haut, avec l'extension Sunshine Clouds 2 (Bonkahe, licence MIT, addons/SunshineClouds2).
## Le vent les pousse, le soleil les éclaire. Le ciel d'en bas et les menus n'en ont pas.

## par niveau de qualité : [actif, résolution (0 entière … 3 huitième), pas de calcul, pas de lumière]
const NIVEAUX := [[false, 3, 0, 0], [true, 3, 45, 5], [true, 2, 70, 7], [true, 1, 110, 10]]

var effet: SunshineCloudsGD
var pilote: SunshineCloudsDriverGD
var _we: WorldEnvironment
var _niveau := -1


func preparer(we: WorldEnvironment, soleil: DirectionalLight3D) -> void:
	_we = we
	if RenderingServer.get_rendering_device() == null:
		return                              # tests sans écran, ou carte trop ancienne : ciel dégagé
	effet = SunshineCloudsGD.new()
	effet.clouds_coverage = 0.7
	effet.clouds_density = 0.7
	effet.atmospheric_density = 0.25
	effet.use_environment_fog = 1.0          # le calcul d’atmosphère de l’extension noircit l’image sous Godot 4.8
	effet.lighting_density = 0.35
	effet.fog_effect_ground = 0.0            # la brume du sol reste celle du jeu
	effet.clouds_anisotropy = 0.25
	effet.cloud_ambient_color = Color(0.74, 0.82, 0.95)
	effet.cloud_ambient_tint = Color(0.3, 0.4, 0.55)
	effet.sampled_environment_fog_color = Color(0.72, 0.84, 0.96)
	effet.clouds_sharpness = 0.9
	effet.blur_power = 5.0
	effet.cloud_floor = 900.0
	effet.cloud_ceiling = 4200.0
	effet.extra_large_noise_scale = 60000.0
	effet.large_noise_scale = 22000.0
	effet.medium_noise_scale = 8000.0
	effet.small_noise_scale = 2600.0
	effet.curl_noise_strength = 900.0
	effet.wind_swept_strength = 700.0
	effet.min_step_distance = 40.0
	effet.max_step_distance = 320.0
	effet.lighting_travel_distance = 1400.0
	pilote = SunshineCloudsDriverGD.new()
	pilote.clouds_resource = effet
	pilote.tracked_directional_lights = [soleil]
	pilote.tracked_directional_light_shadow_steps = [8]
	pilote.wind_direction = Vector3(1.0, 0.0, 0.45)
	pilote.extra_large_structures_wind_speed = 14.0
	pilote.large_structures_wind_speed = 11.0
	pilote.medium_structures_wind_speed = 7.0
	pilote.small_structures_wind_speed = 3.0
	pilote.update_continuously = true
	add_child(pilote)


func regler(n: int) -> void:
	if n == _niveau:
		return
	_niveau = n
	var v: Array = NIVEAUX[clampi(n, 0, 3)]
	if effet == null:
		return
	if v[0]:
		effet.resolution_scale = v[1]
		effet.max_step_count = v[2]
		effet.max_lighting_steps = v[3]
	montrer(v[0])


func montrer(oui: bool) -> void:
	if effet == null:
		return
	var voulu: bool = oui and NIVEAUX[clampi(_niveau, 0, 3)][0]
	pilote.set_process(voulu)
	if voulu == (_we.compositor != null):
		return
	if voulu:
		var c := Compositor.new()
		c.compositor_effects = [effet]
		_we.compositor = c
	else:
		_we.compositor = null
