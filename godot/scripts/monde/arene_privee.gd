class_name Arene
extends Node3D
## Une arène à part, loin de tout, où l'on affronte seul un grand boss (le Réveil…). On y entre par Arene.entrer(monde, id) ;
## le monde d'où l'on vient est rangé, puis retrouvé tel quel. Vaincu, on se relève à l'entrée et on repart aussitôt :
## le combat ne commence qu'en franchissant le cercle. À l'entrée, on peut aussi renoncer.
## Chaque arène (sous-classe) bâtit son décor, donne son sol, sa lumière et son boss.

static var dedans: Arene = null          # l'arène où se trouve le héros

var monde: Node
var heros: Heros
var env: Environment
var boss: Boss
var id := ""
var rayon := 24.0                        # on ne sort pas de ce cercle
var essais := 0
var etat := "attente"                    # attente (à l'entrée), combat, gagne
var _retour := Vector3.ZERO
var _yaw := 0.0
var _etait_bas := false
var _so := []
var _fermee := false


static func entrer(m: Node, nom: String) -> void:
	if dedans or m.envers.occupe:
		return
	var a: Arene = ArenaSoleil.new() if nom == "soleil" else ArenaReveil.new()
	a.id = nom
	a.monde = m
	a.heros = m.heros
	await a._ouvrir()


# ---------------------------------------------------------------- à remplir par chaque arène

func centre() -> Vector3:
	return Vector3(-6000, -1500, 0)


## Hauteur du sol (monde)
func sol(_x: float, _z: float) -> float:
	return centre().y


func depart() -> Vector3:
	return centre() + Vector3(0, 0.3, rayon - 2.0)


func _batir() -> void:
	pass


## De combien la caméra recule pendant le combat
func _recul() -> float:
	return 6.0


func _eclairer(_soleil: DirectionalLight3D) -> void:
	pass


func _creer_boss() -> Boss:
	return null


func _vivre(_dt: float) -> void:
	pass


## La première fois : une petite scène
func _presenter() -> void:
	pass


## Le boss est tombé : la suite de l'histoire
func _finir() -> void:
	sortir()


# ---------------------------------------------------------------- entrer, sortir

func _ouvrir() -> void:
	var e: Envers = monde.envers
	e.occupe = true
	monde.interface.invite = ""
	monde.combat.relacher()
	if heros.skate.sur:
		heros.skate.descendre()
	heros.arreter_tout()
	heros.fige = true
	if e.voile.k > 1.99:
		e.voile.k = 0.0
	await e.voile.aller(1.0, 0.7)
	_etait_bas = monde.en_bas
	_retour = heros.global_position
	_yaw = heros.yaw_cam
	var so: DirectionalLight3D = monde._soleil
	_so = [so.rotation, so.light_color, so.light_energy, so.light_volumetric_fog_energy, so.directional_shadow_max_distance]
	if not _etait_bas:
		monde.basculer_dessous(true)
	Reseau.zone(-1)                        # on y va toujours seul
	if e.rondes:
		e.rondes.vider()
	e.visible = false
	RenderingServer.global_shader_parameter_set("cite_pluie", 0.0)
	dedans = self
	monde.add_child(self)
	global_position = centre()
	_batir()
	monde._we.environment = env
	monde.ecran.changer_ambiance(env)
	Qualite.appliquer(get_viewport(), env, so, monde.cam)
	get_viewport().use_occlusion_culling = false
	so.light_volumetric_fog_energy = 0.0
	_eclairer(so)
	heros.refuge = recommencer
	heros.gravite_nette(Vector3.UP)
	_placer()
	_poser_boss()
	await get_tree().process_frame
	await get_tree().process_frame
	e.voile.aller(2.0, 0.8)
	await _presenter()
	heros.fige = false
	heros.cam.make_current()
	e.occupe = false


func _placer() -> void:
	heros.global_position = depart()
	heros.velocity = Vector3.ZERO
	heros.yaw_cam = 0.0
	heros.pitch_cam = 0.05
	heros._cap = PI
	heros.sans_lissage()
	heros.pivot_cam.global_position = heros.global_position + Vector3.UP * 1.55


func _poser_boss() -> void:
	if is_instance_valid(boss):
		boss.queue_free()
	for n in get_tree().get_nodes_in_group("menace"):
		(n as Node).queue_free()
	boss = _creer_boss()
	if boss == null:
		return
	boss.magie = monde.combat.magie
	boss.set_meta("sanctuaire", true)
	boss.maison = centre()
	add_child(boss)
	boss.global_position = centre()
	boss.preparer(id, int(Boss.fiche_de(id).niveau) + int(monde.combat.boss_vaincus.get(id, 0)) * 3, heros)
	boss.vaincu.connect(monde.combat.ennemi_vaincu)
	boss.vaincu.connect(func(_c: Cible) -> void: _gagne())
	boss.enrage.connect(func(x: Boss) -> void: monde.ecran.message("%s s'enrage !" % x.fiche.nom, x.fiche.couleur))
	etat = "attente"


## Tombé : on se relève à l'entrée, le boss se remet en place
func recommencer() -> void:
	if etat == "gagne":
		_placer()
		return
	essais += 1
	monde.combat.pv = monde.combat.pv_max
	monde.combat.mana = monde.combat.mana_max
	_poser_boss()
	_placer()
	monde.ecran.flash_ecran(0.5)


func _gagne() -> void:
	etat = "gagne"
	heros.face_boss = false
	monde.repaires.recompenser(id)
	await _attendre(3.2)
	if is_inside_tree() and dedans == self:
		_finir()


## Tombé dans le vide : on le remet sur ses pieds
func _repecher(h: Vector3) -> void:
	heros.global_position = Vector3(h.x, sol(h.x, h.z) + 0.4, h.z)
	heros.velocity = Vector3.ZERO


## Hauteur de référence du sol, pour peindre les alertes quand il est en morceaux
func niveau() -> float:
	return centre().y


func _attendre(t: float) -> void:
	await get_tree().create_timer(t).timeout


## Retour là d'où l'on vient
func sortir() -> void:
	if _fermee:
		return
	_fermee = true
	var e: Envers = monde.envers
	e.occupe = true
	heros.fige = true
	monde.interface.invite = ""
	if e.voile.k > 1.99:
		e.voile.k = 0.0
	await e.voile.aller(1.0, 0.6)
	ranger()
	e.occupe = false
	heros.fige = false
	e.voile.aller(2.0, 0.6)


func ranger() -> void:
	var e: Envers = monde.envers
	dedans = null
	Alerte.etage = 0.0
	heros.face_boss = false
	heros.recul_boss = 6.0
	heros.pesanteur = 1.0
	heros.refuge = e.relever
	for n in get_tree().get_nodes_in_group("menace"):
		(n as Node).queue_free()
	var so: DirectionalLight3D = monde._soleil
	so.rotation = _so[0]
	so.light_color = _so[1]
	so.light_energy = _so[2]
	so.light_volumetric_fog_energy = _so[3]
	if _etait_bas:
		e.visible = true
		RenderingServer.global_shader_parameter_set("cite_pluie", 1.0)
		e._clair_de_ville()
		monde.appliquer_qualite()
		Reseau.zone(1)
	else:
		monde.basculer_dessous(false)
		monde.ecran.changer_ambiance(monde._env)
	heros.gravite_nette(Vector3.UP)
	heros.global_position = _retour + Vector3.UP * 0.2
	heros.velocity = Vector3.ZERO
	heros.yaw_cam = _yaw
	heros.sans_lissage()
	heros.pivot_cam.global_position = heros.global_position + Vector3.UP * 1.55
	heros.cam.make_current()
	queue_free()


func _exit_tree() -> void:
	if dedans == self:
		dedans = null


# ---------------------------------------------------------------- pendant

func _physics_process(dt: float) -> void:
	if dedans != self or _fermee:
		return
	_vivre(dt)
	var h := heros.global_position
	var e := (h - centre()).slide(Vector3.UP)
	heros.face_boss = is_instance_valid(boss) and boss.etat == "combat"
	heros.recul_boss = _recul()
	if e.length() > rayon:
		var d := e.normalized()
		var p := centre() + d * rayon
		heros.global_position = Vector3(p.x, h.y, p.z)
		heros.velocity -= d * maxf(heros.velocity.dot(d), 0.0)
	if h.y < centre().y - 25.0:
		_repecher(h)
	if monde.envers.occupe or heros.fige:
		return
	var pres := pres_de_l_entree()
	monde.interface.invite = "%s : RENONCER" % Touches.nom("agir") if etat == "attente" and pres and not monde.ecran_ouvert() else ""
	if etat == "attente" and is_instance_valid(boss) and (not pres or boss.etat == "combat"):
		etat = "combat"
		if boss.etat == "dort":
			boss._reveil()
		monde.interface.annoncer(String(boss.fiche.nom).to_upper(), boss.fiche.couleur, String(boss.fiche.titre).to_upper())


func pres_de_l_entree() -> bool:
	return (heros.global_position - depart()).slide(Vector3.UP).length() < 4.5


func agir() -> bool:
	if etat == "attente" and pres_de_l_entree() and not monde.envers.occupe:
		sortir()
		return true
	return false
