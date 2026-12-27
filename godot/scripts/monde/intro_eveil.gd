class_name IntroEveil
extends Node3D
## Introspection d'Éveil à la Elden Ring : au lieu d'atterrir directement en plein centre-ville,
## le héros traverse un court sanctuaire de marbre/obsidienne flottant qui lui apprend les mouvements
## (saut, dash, glissade, saut mural, parade sur un Garde Spectral d'entraînement), puis un portail doré
## l'emmène sur la place du marché !

const ORIGINE := Vector3(240.0, 260.0, 0.0)
const DEPART := Vector3(240.0, 261.2, 42.0)

var monde: Monde
var actif := false
var _retour_ville := Vector3.ZERO
var _garde: ParadisRuine.GardeFantome
var _etape := 0
var _mat_marbre: StandardMaterial3D
var _mat_obs: StandardMaterial3D
var _mat_or: StandardMaterial3D


func preparer(m: Monde) -> void:
	monde = m
	top_level = true
	global_position = ORIGINE
	_mat_marbre = StandardMaterial3D.new()
	_mat_marbre.albedo_color = Color(0.84, 0.80, 0.74)
	_mat_obs = StandardMaterial3D.new()
	_mat_obs.albedo_color = Color(0.11, 0.12, 0.20)
	_mat_or = StandardMaterial3D.new()
	_mat_or.albedo_color = Color(0.95, 0.72, 0.16)
	_mat_or.emission_enabled = true
	_mat_or.emission = Color(1.0, 0.74, 0.18)
	_mat_or.emission_energy_multiplier = 1.6


func construire() -> void:
	# Plateforme de réveil -> fossé (Saut) -> arche basse (Glissade/Dash) -> couloir mural (Saut mural) -> Garde Spectral (Parade) -> Portail Ville
	_bloc(Vector3(0, 0, 42), Vector3(11, 1.2, 10), _mat_marbre)
	_bloc(Vector3(0, 0.2, 29), Vector3(9, 1.2, 8), _mat_obs)
	# Arche basse (apprend C / Glissade ou saut par-dessus !)
	_bloc(Vector3(0, 2.5, 29), Vector3(9, 1.4, 2.2), _mat_marbre)
	_bloc(Vector3(0, 0.6, 17), Vector3(9, 1.2, 8), _mat_obs)
	# Couloir de saut mural (court & satisfaisant)
	_bloc(Vector3(-3.3, 4.5, 8), Vector3(1.2, 8.0, 10.0), _mat_marbre)
	_bloc(Vector3(3.3, 4.5, 8), Vector3(1.2, 8.0, 10.0), _mat_obs)
	# Salle du Premier Garde & Portail Doré vers la ville
	_bloc(Vector3(0, 1.2, -5), Vector3(16, 1.2, 16), _mat_marbre)
	var portail := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.1
	tm.outer_radius = 2.6
	portail.mesh = tm
	portail.position = Vector3(0, 4.4, -12.0)
	portail.rotation.x = PI * 0.5
	portail.material_override = _mat_or
	add_child(portail)


func _bloc(p: Vector3, s: Vector3, mat: Material) -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.position = p
	var mi := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = s
	mi.mesh = bx
	mi.material_override = mat
	sb.add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = s
	cs.shape = sh
	sb.add_child(cs)
	Toon.appliquer(sb, 0.015, false)
	add_child(sb)


func demarrer(m: Monde, retour_ville: Vector3) -> void:
	monde = m
	_retour_ville = retour_ville
	construire()
	actif = true
	_etape = 0
	m.heros.global_position = DEPART
	m.heros.velocity = Vector3.ZERO
	m.heros.regarder(ORIGINE + Vector3(0, 1.5, -12.0))
	_garde = ParadisRuine.GardeFantome.new()
	add_child(_garde)
	_garde.preparer(m, ORIGINE + Vector3(0, 2.0, -5), false, "Écho du Sanctuaire", true)
	m.ecran.message("Chapelle de l'Éveil — Avance vers la lumière dorée (ESPACE : Sauter · MAJ : Dash)", Color(1.0, 0.86, 0.35))


func _physics_process(_dt: float) -> void:
	if not actif or monde == null or monde.heros == null or not is_instance_valid(monde.heros):
		return
	var hp := monde.heros.global_position
	# Garde-fou anti-chute : retour doux sur le parvis
	if hp.y < ORIGINE.y - 14.0:
		monde.heros.global_position = DEPART
		monde.heros.velocity = Vector3.ZERO
		return
	if _etape == 0 and hp.z < 33.0:
		_etape = 1
		monde.ecran.message("C / CTRL : Glisser sous l'arche · MAJ : Dash au-dessus du vide", Color(1.0, 0.86, 0.35))
	elif _etape == 1 and hp.z < 14.0:
		_etape = 2
		monde.ecran.message("ESPACE contre les murs : Saut mural !", Color(0.65, 0.90, 1.0))
	elif _etape == 2 and hp.z < 2.0:
		_etape = 3
		monde.ecran.message("R (quand le cercle devient doré) : Parer l'Écho Spectral !", Color(1.0, 0.45, 0.35))
	# Franchir le portail doré (avec ou sans tuer l'écho — liberté totale !)
	if hp.z <= -10.5 and absf(hp.x) < 4.5:
		actif = false
		if is_instance_valid(_garde):
			_garde.queue_free()
		monde.heros.global_position = _retour_ville + Vector3.UP * 0.6
		monde.heros.velocity = Vector3.ZERO
		Vfx.onde(monde, _retour_ville + Vector3.UP * 0.4, Color(1.0, 0.85, 0.3), 7.0, 0.5)
		monde.ecran.message("★ Tu entres dans la ville d'Onirique — suis le fil d'or !", Color(1.0, 0.88, 0.35))
		PremiersPas.lancer(monde)
		queue_free()
