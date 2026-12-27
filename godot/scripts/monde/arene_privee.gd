class_name Arene
extends Node3D
## Une arène à part, loin de tout, où l'on affronte seul un grand boss (le Réveil…). On y entre par Arene.entrer(monde, id) ;
## le monde d'où l'on vient est rangé, puis retrouvé tel quel. Vaincu, on se relève à l'entrée et on repart aussitôt :
## le combat ne commence qu'en franchissant le cercle. À l'entrée, on peut aussi renoncer.
## Chaque arène (sous-classe) bâtit son décor, donne son sol, sa lumière et son boss.

const ECART_BOSS := 14.0                      # le boss n'est jamais plus près que ça quand on arrive
const CHUTE := 0.5                       # part de la vie perdue en tombant de l'arène

static var dedans: Arene = null          # l'arène où se trouve le héros
static var actives := true               # faux : les boss du monde se battent sur place (à plusieurs, et dans certains bancs d'essai)
static var _seuils := {}                 # boss -> [dernier passage (ms), on a prévenu]
static var devant := []                  # le boss endormi à portée de voix : [nom, Boss, quand (ms)]

var monde: Node
var heros: Heros
var env: Environment
var boss: Boss
var id := ""
var forme := 1
var _difficulte := -1                    # celle du joueur, rendue en sortant
var rayon := 24.0                        # on ne sort pas de ce cercle
var essais := 0
var etat := "attente"                    # attente (à l'entrée), combat, gagne
var sol_: Morceaux                       # son sol, quand il est en morceaux
var reve: EffetReve
var chutes := 0
var _retour := Vector3.ZERO
var _yaw := 0.0
var _etait_bas := false
var _so := []
var _fermee := false
var _en_cours := false                   # il reprend au milieu du combat : ni réveil, ni première phrase


## forme : Formes ; diff : difficulté de ce combat seulement (−1 : celle du joueur)
static func entrer(m: Node, nom: String, forme_ := 1, diff := -1) -> void:
	if dedans or m.envers.occupe:
		return
	var a: Arene
	match nom:
		"soleil": a = ArenaSoleil.new()
		"reveil": a = ArenaReveil.new()
		"ryu": a = ArenaCiel.new()
		"dragon": a = ArenaTour.new()
		"nuit": a = ArenaNuit.new()
		"colosse": a = ArenaChantier.new()
		"olympia": a = Olympia.new()
		"palais": a = Palais.new()
		"bombance", "roucoule", "majeste": a = SalleDuTrone.new()
		"noir": a = SecretNoir.new()
		"haut": a = SecretHaut.new()
		"regard": a = SecretRegard.new()
		_: a = ArenaTheme.new()
	a.id = nom
	a.forme = clampi(forme_, 1, Formes.nombre(nom))
	Note.debut(m.combat)
	if diff >= 0 and diff != int(Qualite.o.difficulte):
		a._difficulte = int(Qualite.o.difficulte)
		Qualite.o.difficulte = clampi(diff, 0, 3)
		Difficulte.regler_alertes()
	a.monde = m
	a.heros = m.heros
	await a._ouvrir()


## Aucun niveau n'est exigé (demande du créateur, 26/12/2026). Seulement ce qu'on conseille : « niveau 4 (tu es niveau 2) », ou "" s'il est de taille
static func conseil(m: Node, nom: String) -> String:
	var niv := int(Boss.fiche_de(nom).niveau)
	return "" if m.combat.niveau_heros() >= niv else "niveau %d (tu es niveau %d)" % [niv, m.combat.niveau_heros()]


## Chez un boss endormi, seul : on est prévenu de loin, puis, tout près, l'écran propose de l'affronter. Rien ne commence sans
## notre accord : ni en passant par là, ni en le frappant dans son sommeil.
static func seuil(m: Node, nom: String, b: Boss) -> void:
	if dedans or m.envers.occupe or m.trame._occupe or m.heros.fige or m.ecran_ouvert() or m.combat.pv <= 0.0:
		return
	var t := Time.get_ticks_msec()
	var x: Array = _seuils.get(nom, [-99999, false])
	if t - int(x[0]) > 2500:                # il revient de loin
		x = [t, false]
		var il := conseil(m, nom)
		m.ecran.message("%s dort ici. %s" % [b.fiche.nom, "Prépare-toi avant de le défier." if il == "" else "Conseillé : %s." % il], b.fiche.couleur)
	x[0] = maxi(t, int(x[0]))
	_seuils[nom] = x
	var d := ((m.heros.global_position as Vector3) - b.maison).slide(Vector3.UP).length()
	if d < (44.0 if b is BossGeant else maxf(float(b.fiche.taille[0]) + 17.0, 24.0)):
		devant = [nom, b, t]


static func _devant(m: Node) -> bool:
	return not devant.is_empty() and Time.get_ticks_msec() - int(devant[2]) < 400 and is_instance_valid(devant[1]) and dedans == null and not m.envers.occupe


static func invite_seuil(m: Node) -> String:
	if not _devant(m):
		return ""
	return "%s : DÉFIER %s   (NIVEAU CONSEILLÉ %d)" % [Touches.nom("agir"), String((devant[1] as Boss).fiche.nom).to_upper(), int(Boss.fiche_de(devant[0]).niveau)]


static func agir_seuil(m: Node) -> bool:
	if not _devant(m):
		return false
	var b: Boss = devant[1]
	var nom: String = devant[0]
	devant = []
	b._cri_boss(0.8)
	m.defi.ouvrir(nom)
	return true


## Boss qui ont leur arène ; les autres (Monsieur Lune) se battent là où ils sont
static func a_la_sienne(nom: String) -> bool:
	return actives and not Reseau.actif and nom in ["ryu", "dragon", "roi_gobelin", "chene", "hydre", "ver", "yeti", "kitsune", "colosse"]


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


## Vrai si l'on se bat dans la ville du dessous elle-même : elle reste là, autour, avec tout ce qui y vit
func en_ville() -> bool:
	return false


## Où l'on est pour les autres joueurs : −1, on y va seul ; dans la galerie, tout le monde y est
func zone_reseau() -> int:
	return Reseau.SALLE if Partie.galerie and Reseau.actif else -1


func elan() -> float:
	return 1.0


## Vaut 1 partout ; bien plus face à un géant qui file à cent mètres de là : tirs et sorts portent plus loin et vont plus vite
static func porte_loin() -> float:
	return dedans.elan() if dedans else 1.0


## Le géant qu'on affronte ici, ou null. À utiliser partout au lieu de « dedans.boss » : une fois tombé, le boss est libéré alors
## qu'on reste trois secondes dans son arène ; y toucher ferme le jeu distribué (c'est ce qui arrivait en tirant après la mort de Grosh).
static func geant() -> BossGeant:
	if dedans == null or not is_instance_valid(dedans.boss):
		return null
	return dedans.boss as BossGeant


## Vitesse du décor lui-même, quand l'arène défile (l'Avenue de Monsieur Soleil) : boss, alertes et tirs suivent le sol
func derive() -> Vector3:
	return Vector3.ZERO


static func courant() -> Vector3:
	return dedans.derive() if dedans else Vector3.ZERO


## Le boss ne peut pas se tenir là (dans un mur, dans une tour) : où le mettre
func hors_des_murs(p: Vector3) -> Vector3:
	return p


func grappin_prete() -> bool:
	return false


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
	await _couvrir()
	_etait_bas = monde.en_bas
	_retour = heros.global_position
	_yaw = heros.yaw_cam
	var so: DirectionalLight3D = monde._soleil
	_so = [so.rotation, so.light_color, so.light_energy, so.light_volumetric_fog_energy, so.directional_shadow_max_distance]
	if not _etait_bas:
		monde.basculer_dessous(true)
	Reseau.zone(zone_reseau())
	if e.rondes:
		e.rondes.vider()
	if en_ville():
		if not e.construit:
			await e.batir()
		e.visible = true
		Danger.ville = true
		if id == "dragon":
			e.montrer_circuits(false)        # il vole à leur hauteur : il passerait au travers
			await monde.get_tree().physics_frame
			await monde.get_tree().physics_frame
	else:
		e.visible = false
	RenderingServer.global_shader_parameter_set("cite_pluie", e.pluie() if en_ville() else 0.0)
	dedans = self
	monde.add_child(self)
	global_position = centre()
	_batir()
	monde._we.environment = env
	monde.ecran.changer_ambiance(env)
	Qualite.appliquer(get_viewport(), env, so, monde.cam)
	get_viewport().use_occlusion_culling = false
	so.light_volumetric_fog_energy = 0.0
	if en_ville():
		if e._soleil.is_empty():
			e._soleil = [so.rotation, so.light_color, so.light_energy]
		e._clair_de_ville()
		e.regler()
		e._ambiance(centre() - e.global_position)
	_eclairer(so)
	heros.refuge = recommencer
	heros.gravite_nette(Vector3.UP)
	_placer()
	_poser_boss()
	if Partie.galerie:
		Reseau.en_silence(func() -> void: _reprendre(Galerie.phase()))
		_placer()
	await get_tree().process_frame
	await get_tree().process_frame
	await _decouvrir()
	if not Partie.galerie:
		await _presenter()
		_placer()                            # la scène a pu durer : on repart d'un sol sûr, loin de lui
	if Arrivee.possible(self):
		await Arrivee.jouer(self)
	_au_calme()
	heros.fige = false
	heros.cam.make_current()
	e.occupe = false


## Le rideau tombe pendant qu'on bâtit, puis se lève
func _couvrir() -> void:
	if Plaque.nuage:                         # la plaque nous a déjà mis dans les nuages
		return
	var v: Ascenseur.Voile = monde.envers.voile
	if v.k > 1.99:
		v.k = 0.0
	await v.aller(1.0, 0.7)


func _decouvrir() -> void:
	if Plaque.nuage:
		Plaque.dissiper()
		return
	monde.envers.voile.aller(2.0, 0.8)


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
	boss.forme = forme
	boss.magie = monde.combat.magie
	boss.set_meta("sanctuaire", true)
	boss.maison = centre()
	boss.attend = true
	add_child(boss)
	boss.global_position = centre()
	boss.preparer(id, Galerie.niveau(id, int(Formes.fiche(id, forme).niveau) + (int(monde.combat.boss_vaincus.get(id, 0)) * 3 if Formes.nombre(id) == 1 else 0)), heros)
	boss.vaincu.connect(monde.combat.ennemi_vaincu)
	boss.vaincu.connect(func(_c: Cible) -> void: _gagne())
	boss.enrage.connect(func(x: Boss) -> void: monde.ecran.message("%s s'enrage !" % x.fiche.nom, x.fiche.couleur))
	etat = "attente"
	if zone_reseau() == Reseau.SALLE:
		Reseau.salle.inscrire(boss)


## Où en est ce combat, de 0 à… : le numéro de la partie, pour y revenir après une chute. 0 : on recommence du début.
func _phase() -> int:
	return 0


## Remettre le boss à la partie n. Ici, sa vie seule compte : aux deux tiers, puis au dernier tiers (le décor suit).
func _reprendre(n: int) -> void:
	if n > 0 and is_instance_valid(boss):
		boss.pv = boss.pv_max * [1.0, 0.655, 0.325][mini(n, 2)]


## Tombé : on se relève à l'entrée, le boss se remet en place, au début de la partie où l'on était (en Cauchemar, au tout début)
func recommencer() -> void:
	if etat == "gagne":
		_placer()
		return
	if Reseau.salle.releve(self):
		return                               # à plusieurs, le combat continue sans nous un instant
	var n := _phase() if is_instance_valid(boss) and etat == "combat" and int(Qualite.o.difficulte) < 3 else 0
	if Partie.galerie:
		n = maxi(n, Galerie.phase()) if not Reseau.salle.en_reprise else Reseau.salle.phase
	essais += 1
	monde.combat.pv = monde.combat.pv_max
	monde.combat.mana = monde.combat.mana_max
	_poser_boss()
	_reprendre(n)
	_placer()
	_au_calme()
	monde.ecran.flash_ecran(0.5)


## On arrive, ou on se relève : le sol sous nos pieds tient bon, le boss est à bonne distance et ne nous a pas encore vus,
## et rien ne peut nous blesser. Le combat ne part que lorsqu'on sort du cercle.
func _au_calme() -> void:
	monde.combat._invuln = maxf(monde.combat._invuln, 3.0)
	if etat != "attente" or not is_instance_valid(boss) or boss is BossGeant or boss is BossChaine:
		return
	if boss.etat == "combat":                # repris en pleine partie : il attend, lui aussi
		boss.etat = "dort"
		_en_cours = true
	var e := (boss.global_position - depart()).slide(Vector3.UP)
	if e.length() < ECART_BOSS:
		var v := (centre() - depart()).slide(Vector3.UP).normalized()
		var p := depart() + v * maxf(ECART_BOSS, (centre() - depart()).slide(Vector3.UP).length())
		boss.global_position = Vector3(p.x, boss.global_position.y, p.z)


func _gagne() -> void:
	etat = "gagne"
	heros.face_boss = false
	Note.montrer(monde, id, essais)
	if Partie.galerie:
		await monde.galerie.vaincu(self)
		return
	monde.repaires.recompenser(id)
	_recompenser_forme()
	if is_instance_valid(boss) and (id in Boss.FICHES or id in ["colosse", "dragon", "meduse", "titan"]):
		monde.combat.gagner_xp(boss._xp)
		monde.repaires.vider_apres(id)
	await _attendre(3.2)
	if is_inside_tree() and dedans == self:
		_finir()


## La relique de cette forme, et la forme suivante qui s'ouvre
func _recompenser_forme() -> void:
	if not Formes.LISTE.has(id):
		return
	var c: Combat = monde.combat
	var suite := Formes.battue(c, id, forme)
	var r: String = Reliques.DE_FORME[id][forme - 1] if Reliques.DE_FORME.has(id) else ""
	if r != "" and Reliques.gagner(c, r, int(Qualite.o.difficulte)):
		monde.ecran.message("RELIQUE : %s. %s" % [Reliques.LISTE[r][0], Reliques.texte(r, int(Qualite.o.difficulte))], Color(1.0, 0.85, 0.4))
	if suite != "":
		get_tree().create_timer(1.6).timeout.connect(monde.ecran.message.bind(("%s %s t'attend sous l'arche." % [{"roi_gobelin": "Son tas remue encore.", "titan": "Les pierres se rassemblent."}.get(id, "Ce n'est pas fini."), suite]), Formes.fiche(id, forme + 1).couleur))
	c.sauver()


## Tombé dans le vide : on le remet sur ses pieds
func _repecher(h: Vector3) -> void:
	heros.global_position = Vector3(h.x, sol(h.x, h.z) + 0.4, h.z)
	heros.velocity = Vector3.ZERO


## Remis debout en p, contre la moitié de sa vie (sans jamais tuer)
func _ramener(p: Vector3) -> void:
	heros.global_position = p
	heros.velocity = Vector3.ZERO
	heros.arreter_tout()
	heros.sans_lissage()
	heros.pivot_cam.global_position = p + Vector3.UP * 1.55
	if etat == "combat" and not monde.combat.invincible:
		monde.combat.pv = maxf(monde.combat.pv - monde.combat.pv_max * CHUTE, 1.0)
		monde.combat._sans_coup = 1.0
	monde.combat._invuln = 1.6
	Bruits.jouer(heros, "sonnette", p, 0.6, 0.0)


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


func _rendre_difficulte() -> void:
	if _difficulte >= 0:
		Qualite.o.difficulte = _difficulte
		_difficulte = -1
		Difficulte.regler_alertes()


func ranger() -> void:
	_rendre_difficulte()
	var e: Envers = monde.envers
	dedans = null
	e.montrer_circuits(true)
	_seuils[id] = [Time.get_ticks_msec() + 5000, true]      # il ne nous reprend pas à peine revenus chez lui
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
		RenderingServer.global_shader_parameter_set("cite_pluie", e.pluie())
		e._teintes = []                      # les couleurs du lieu où l'on revient
		e._clair_de_ville()
		monde.appliquer_qualite()
		Reseau.zone(1)
	else:
		if en_ville():
			e.visible = false
			Danger.ville = false
			RenderingServer.global_shader_parameter_set("cite_pluie", 0.0)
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
	_rendre_difficulte()
	if dedans == self:
		dedans = null


# ---------------------------------------------------------------- pendant

func _physics_process(dt: float) -> void:
	if not is_instance_valid(boss):
		boss = null
	if dedans != self or _fermee:
		return
	if sol_:
		sol_.garde = depart() if etat == "attente" else Vector3.INF
	_vivre(dt)
	var h := heros.global_position
	var e := (h - centre()).slide(Vector3.UP)
	heros.face_boss = is_instance_valid(boss) and boss.etat == "combat"
	heros.recul_boss = _recul()
	if not _porte():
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
	monde.interface.invite = "SORS DU CERCLE POUR COMMENCER     %s : RENONCER" % Touches.nom("agir") if etat == "attente" and pres and not monde.ecran_ouvert() else ""
	var ensemble := zone_reseau() == Reseau.SALLE
	if ensemble and etat == "attente" and not Reseau.salle.tous_la():
		monde.interface.invite = Reseau.salle.attente()
	if ensemble and Reseau.salle._attend:
		return
	if etat == "attente" and sol_ and h.y < depart().y - 4.0:
		_placer()                            # il n'y avait plus rien dessous : ça ne coûte rien
		return
	if etat == "attente" and is_instance_valid(boss) and (boss.etat == "combat" or (Reseau.salle.commence(not pres) if ensemble else not pres)):
		etat = "combat"
		boss.attend = false
		monde.combat._invuln = maxf(monde.combat._invuln, 1.2)
		if _en_cours:
			boss.etat = "combat"
			boss._attente = maxf(boss._attente, 1.4)
		elif boss.etat == "dort":
			boss._reveil()
		_en_cours = false
		monde.interface.annoncer(String(boss.fiche.nom).to_upper(), boss.fiche.couleur, String(boss.fiche.titre).to_upper())


## Vrai quand autre chose que le sol tient le héros (le dos d'un dragon) : ni bord, ni vide
func _porte() -> bool:
	return false


func pres_de_l_entree() -> bool:
	return (heros.global_position - depart()).slide(Vector3.UP).length() < 4.5


func agir() -> bool:
	if etat == "attente" and pres_de_l_entree() and not monde.envers.occupe:
		sortir()
		return true
	return false
