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
	Ruines.dalle(self, Vector3(0, 0, 42), Vector3(11, 1.2, 10), false)
	Ruines.dalle(self, Vector3(0, 0.2, 29), Vector3(9, 1.2, 8), true)
	# Arche basse (apprend C / Glissade ou saut par-dessus !)
	Ruines.dalle(self, Vector3(0, 2.5, 29), Vector3(9, 1.4, 2.2), false, Vector3.ZERO, false)
	Ruines.dalle(self, Vector3(0, 0.6, 17), Vector3(9, 1.2, 8), true)
	# Couloir de saut mural (court & satisfaisant)
	Ruines.mur(self, Vector3(-3.3, 4.5, 8), Vector3(1.2, 8.0, 10.0), false)
	Ruines.mur(self, Vector3(3.3, 4.5, 8), Vector3(1.2, 8.0, 10.0), true)
	# Salle du Premier Garde & Portail Doré vers la ville
	Ruines.dalle(self, Vector3(0, 1.2, -5), Vector3(16, 1.2, 16), false)
	for q in [[Vector3(-4.7, 0.6, 46.0), 5.0, false], [Vector3(4.7, 0.6, 46.0), 5.0, false], [Vector3(-4.7, 0.6, 38.0), 3.2, true], [Vector3(4.7, 0.6, 38.0), 5.0, false], [Vector3(-7.0, 1.8, 2.0), 6.0, false], [Vector3(7.0, 1.8, 2.0), 3.6, true], [Vector3(-7.0, 1.8, -12.0), 6.0, false], [Vector3(7.0, 1.8, -12.0), 6.0, false]]:
		Ruines.colonne(self, q[0], q[1], 0.5, q[2])
	Ruines.eboulis(self, -20.0, 52.0, 26)
	var portail := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.1
	tm.outer_radius = 2.6
	portail.mesh = tm
	portail.position = Vector3(0, 4.4, -12.0)
	portail.rotation.x = PI * 0.5
	portail.material_override = _mat_or
	add_child(portail)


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
	m.ecran.message("Chapelle de l'Éveil : avance vers la lumière dorée (%s : sauter, %s : dash)" % [Touches.nom("saut"), Touches.nom("dash")], Color(1.0, 0.86, 0.35))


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
		monde.ecran.message("%s : glisser sous l'arche     %s : dash au-dessus du vide" % [Touches.nom("glisse"), Touches.nom("dash")], Color(1.0, 0.86, 0.35))
	elif _etape == 1 and hp.z < 14.0:
		_etape = 2
		monde.ecran.message("%s contre un mur : rebondir de l'un à l'autre" % Touches.nom("saut"), Color(0.65, 0.90, 1.0))
	elif _etape == 2 and hp.z < 2.0:
		_etape = 3
		monde.ecran.message("%s quand l'anneau devient doré : parer" % Touches.nom("parade"), Color(1.0, 0.45, 0.35))
	# Franchir le portail doré (avec ou sans tuer l'écho — liberté totale !)
	if hp.z <= -10.5 and absf(hp.x) < 4.5:
		actif = false
		if is_instance_valid(_garde):
			_garde.queue_free()
		monde.heros.global_position = _retour_ville + Vector3.UP * 0.6
		monde.heros.velocity = Vector3.ZERO
		Vfx.onde(monde, _retour_ville + Vector3.UP * 0.4, Color(1.0, 0.85, 0.3), 7.0, 0.5)
		monde.ecran.message("Te voilà en ville. Suis les balises de lumière.", Color(1.0, 0.88, 0.35))
		PremiersPas.lancer(monde)
		queue_free()
