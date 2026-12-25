class_name Monstre
extends Cible
## Monstre low poly du mode horde : léger (pas de squelette ni de ragdoll), animé par code selon son espèce,
## poursuit le joueur, a son numéro à lui (NUMEROS ; les poses sont dans PosesMonstres), frappe au contact, recule quand il est touché, éclate en morceaux et lâche une gemme.
## Il hérite de Cible : tous les sorts, la gravité des puits, le gel et l'expérience fonctionnent pareil.

## espèce -> [PV au niveau 1, vitesse (m/s), dégâts au contact, rayon, xp, spécialité affichée]
const ESPECES := {
	"gobelin": [40.0, 4.6, 8.0, 0.38, 6.0, "combattant"],
	"champignon": [26.0, 5.5, 6.0, 0.34, 4.0, "survivaliste"],
	"oeil_volant": [22.0, 6.2, 5.0, 0.36, 5.0, "magicien"],
	"cristallin": [140.0, 2.6, 16.0, 0.5, 18.0, "batisseur"],
	"slime": [46.0, 5.0, 8.0, 0.5, 7.0, "survivaliste"],
	"loup": [50.0, 7.4, 12.0, 0.42, 10.0, "athlete"],
	"scorpion": [76.0, 4.2, 15.0, 0.5, 13.0, "hors_la_loi"],
	"squelette": [64.0, 4.2, 13.0, 0.36, 12.0, "combattant"],
	"epouvantail": [58.0, 6.0, 15.0, 0.38, 12.0, "artiste"],
	"sanglier": [72.0, 5.2, 13.0, 0.5, 11.0, "combattant"],
	"souche": [84.0, 3.0, 13.0, 0.46, 13.0, "survivaliste"],
	"crapaud": [60.0, 4.6, 10.0, 0.5, 10.0, "survivaliste"],
	"cactus": [58.0, 3.8, 9.0, 0.4, 11.0, "artiste"],
	"bonhomme": [66.0, 3.8, 12.0, 0.45, 12.0, "artiste"],
	"tortue": [150.0, 2.0, 16.0, 0.62, 20.0, "batisseur"],
	"feu_follet": [38.0, 5.0, 9.0, 0.36, 11.0, "magicien"],
	"corbeau": [26.0, 7.0, 8.0, 0.34, 7.0, "hors_la_loi"],
	"chauve_souris": [30.0, 6.4, 7.0, 0.34, 7.0, "artiste"],
	"araignee": [88.0, 4.8, 14.0, 0.5, 15.0, "hors_la_loi"],
	"taupe": [74.0, 3.6, 12.0, 0.44, 14.0, "batisseur"],
	"abeille": [24.0, 7.2, 6.0, 0.32, 6.0, "athlete"],
	"crabe": [92.0, 4.2, 13.0, 0.5, 13.0, "combattant"],
	"meduse": [50.0, 3.0, 11.0, 0.45, 12.0, "magicien"],
	"mimique": [130.0, 5.8, 17.0, 0.5, 34.0, "hors_la_loi"],
	"gardien": [620.0, 3.0, 30.0, 1.0, 160.0, "batisseur"],
}
const NOMS := {"guetteur": "Guetteur", "limier": "Limier", "milicien": "Milicien", "tisseuse": "Tisseuse", "boulet": "Boulet", "echassier": "Échassier", "gobelin": "Gobelin", "champignon": "Champignon", "oeil_volant": "Œil volant", "cristallin": "Golem de cristal", "slime": "Gelée des marais",
	"loup": "Loup d'ombre", "scorpion": "Scorpion des dunes", "squelette": "Squelette des neiges", "epouvantail": "Épouvantail", "gardien": "Gardien du sanctuaire",
	"sanglier": "Sanglier furieux", "souche": "Souche hargneuse", "crapaud": "Crapaud glouton", "cactus": "Cactus danseur", "bonhomme": "Bonhomme de givre",
	"tortue": "Tortue volcan", "feu_follet": "Feu follet", "corbeau": "Corbeau pillard",
	"chauve_souris": "Chauve-souris", "araignee": "Araignée des givres", "taupe": "Taupe dynamiteuse", "abeille": "Abeille vexée", "crabe": "Crabe des berges",
	"meduse": "Méduse des brumes", "mimique": "Coffre mimique"}
## l'attaque propre à chaque espèce : [durée, repos avant la suivante, distance mini, distance maxi]
const NUMEROS := {
	"gobelin": [1.5, 5.0, 0.0, 5.0],            # toupie
	"champignon": [1.5, 6.0, 0.0, 4.0],         # nuage de spores
	"oeil_volant": [1.5, 4.5, 2.5, 9.0],        # vrille
	"cristallin": [2.4, 6.0, 3.5, 15.0],        # boule de roche
	"slime": [2.3, 5.5, 1.5, 9.0],              # flaque, puis plongeon
	"loup": [1.05, 2.6, 2.6, 6.5],              # bond
	"scorpion": [2.3, 6.0, 2.5, 12.0],          # sous le sable
	"squelette": [1.5, 5.0, 2.5, 9.5],          # bras boomerang
	"epouvantail": [1.7, 4.5, 0.0, 3.4],        # tourniquet à faux
	"sanglier": [2.2, 4.5, 3.0, 14.0],          # charge en ligne droite
	"souche": [2.1, 5.0, 0.0, 13.0],            # racines sous tes pieds
	"crapaud": [1.4, 4.0, 2.2, 9.0],            # langue qui t'attrape
	"cactus": [1.9, 5.0, 0.0, 10.0],            # épines en étoile
	"bonhomme": [1.9, 4.5, 3.0, 15.0],          # lance sa propre tête
	"tortue": [2.9, 6.5, 2.0, 16.0],            # éruption
	"feu_follet": [2.1, 4.5, 2.0, 14.0],        # disparaît, revient dans ton dos
	"corbeau": [1.7, 3.8, 2.0, 12.0],           # piqué
	"chauve_souris": [2.0, 4.5, 2.0, 12.0],     # trois cris qu'on voit arriver
	"araignee": [2.7, 5.5, 2.0, 13.0],          # remonte sur son fil, tombe sur toi
	"taupe": [2.3, 5.0, 3.0, 15.0],             # deux bâtons de dynamite
	"abeille": [1.7, 3.4, 1.8, 8.0],            # dard en avant
	"crabe": [1.7, 4.2, 0.0, 3.4],              # la grosse pince s'abat
	"meduse": [2.4, 5.0, 0.0, 8.0],             # décharge
	"mimique": [1.6, 3.2, 1.5, 7.5],            # bond, gueule ouverte
}
const CRIS := {"gobelin": ["rire", 1.0], "champignon": ["bloup", 1.5], "oeil_volant": ["cristal", 0.6], "cristallin": ["roule", 1.0], "slime": ["bloup", 0.7],
	"loup": ["hurle", 1.0], "scorpion": ["crisse", 1.0], "squelette": ["os", 1.0], "epouvantail": ["murmure", 1.0], "gardien": ["roule", 0.7],
	"sanglier": ["grogne", 1.2], "souche": ["craque", 0.8], "crapaud": ["coasse", 1.0], "cactus": ["maracas", 1.0], "bonhomme": ["cristal", 0.5], "tortue": ["grogne", 0.7],
	"feu_follet": ["murmure", 1.5], "corbeau": ["croa", 1.0], "chauve_souris": ["couine", 1.0], "araignee": ["crisse", 0.7], "taupe": ["grogne", 1.7],
	"abeille": ["bourdonne", 1.0], "crabe": ["maracas", 0.7], "meduse": ["cristal", 0.8], "mimique": ["rire", 0.6]}
const ARME := 0.7           # secondes d'élan avant un coup ordinaire : le temps de voir venir et de parer
## Alertes au sol des numéros qui frappent de près : espèce -> [moment du numéro où le coup part (0 à 1), rayon, ou 0 et : longueur, demi-largeur, vitesse × la sienne]
## (les autres lancent des projectiles ou des zones, qui s'annoncent tout seuls)
const ALERTES := {"gobelin": [0.24, 1.8], "cactus": [0.55, 2.2], "champignon": [0.5, 2.9], "epouvantail": [0.24, 3.5], "loup": [0.28, 0.0, 7.0, 1.2, 1.9], "sanglier": [0.34, 0.0, 13.0, 1.4, 3.0],
	"oeil_volant": [0.33, 0.0, 9.0, 1.0, 2.3], "corbeau": [0.35, 0.0, 10.0, 1.0, 2.4], "cristallin": [0.2, 0.0, 12.0, 1.4, 4.0], "squelette": [0.3, 0.0, 9.0, 1.0, 3.0], "crapaud": [0.36, 0.0, 9.0, 0.9, 6.0],
	"abeille": [0.4, 0.0, 7.5, 0.9, 2.4], "crabe": [0.49, 3.1], "chauve_souris": [0.38, 0.0, 9.0, 0.7, 0.0], "meduse": [0.54, 4.4], "mimique": [0.36, 0.0, 7.5, 1.2, 2.2]}
const ELAN_MIN := 0.7       # un numéro laisse au moins ce temps avant son premier coup
const DUREE_TAS := 2.4       # squelette : temps en tas d'os avant de se relever
const LOURDS := ["cristallin", "gardien", "tortue"]
const AGILES := ["loup", "gobelin", "scorpion", "corbeau", "feu_follet", "oeil_volant", "squelette", "limier", "boulet", "chauve_souris", "abeille"]
const VOLANTS := ["oeil_volant", "feu_follet", "corbeau", "chauve_souris", "abeille", "meduse"]

## Monde du dessus : relief, éveil quand le héros approche, retour à la maison ; null dans l'arène
var monde: GenMonde
static var fumee := false    # talent du hors-la-loi : ils perdent le héros de vue
var elite: Elite             # créature d'élite (Elite.de)
var rythme := 1.0            # vitesse à laquelle ses attaques reviennent
var _esquive_t := 0.0
var prime := false           # mis à prix (talent de l'entrepreneur)
static var aveugle := false  # mode développeur : aucune créature ne remarque le héros
var eveil := 0.0             # 0 : toujours à l'attaque ; sinon distance à laquelle il remarque le héros
var alerte := false
var maison := Vector3.ZERO
var petit := false           # moitié de slime
var _balade := Vector3.ZERO
var _balade_t := 0.0
var _eveille := 0.0          # 0 : tranquille, 1 : en chasse (les poses glissent de l'un à l'autre)
var _cri := 0.0              # il vient de te voir : sa réaction
var _en_numero := false      # attaque propre à l'espèce
var _nt := 0.0
var _nd := 1.0
var _n_repos := 0.0
var _dir := Vector3.FORWARD
var _a_touche := false
var _tournis := false
var _vol_plane := false      # gelée : en l'air pendant son plongeon
var _roule := 0.0            # golem : angle de la boule
var _regarde := false        # épouvantail : tu le regardes, il ne bouge plus
var _fixe := 0.0
var _vers_tete := 0.0
var _tas := 0.0              # squelette : en tas d'os
var _refait := false
var _bras: Node3D            # squelette : son bras en vol ; crapaud : sa langue
var _glisse := Vector3.ZERO  # bonhomme : il glisse sur son élan
var _poudre := 0.0
var _onde_t := 3.0           # gardien : frappe au sol
var _onde_arme := 0.0
var magie: Magie

var espece := "gobelin"
var pantin: Pantin
var _vitesse := 4.0
var _degats := 8.0
var _xp := 5.0
var _t := 0.0
var _recul := Vector3.ZERO
var _frappe := 0.0
var _armer := 0.0            # anticipation : il prend son élan avant de frapper (dessin animé)
var _coup := 0.0             # vient d'être touché (recul de la tête, grimace)
var _au_sol := true
var _saut := 0.0             # champignon : phase de bond
var horde: Node


func preparer(esp: String, niv: int, j: Node3D) -> void:
	espece = esp
	joueur = j
	hostile = true
	niveau = niv
	var d: Array = ESPECES[esp]
	specialite = d[5]
	pv_max = round(float(d[0]) * Difficulte.vie(niv))
	pv = pv_max
	_vitesse = float(d[1]) * randf_range(0.9, 1.1)
	_degats = float(d[2]) * Difficulte.degats(niv)
	_xp = float(d[4]) * Difficulte.xp(niv)
	if esp == "mimique" and eveil > 0.0:
		eveil = 4.5                          # on croit à un coffre jusqu'à avoir la main dessus
	rythme = float(Difficulte.d().rythme)
	collision_layer = COUCHE
	collision_mask = 1 | 4
	_forme = CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = float(d[3])
	_forme.shape = sp
	_forme.position.y = float(d[3]) + (0.7 if esp in VOLANTS else 0.0)
	add_child(_forme)
	pantin = Pantin.new()
	add_child(pantin)
	pantin.charger(esp, true, "res://assets/arsenal/lowpoly", 0.045 if esp == "gardien" else 0.032)
	if esp == "cristallin":
		pantin.scale = Vector3.ONE * 1.25
	_saut = randf()
	_n_repos = randf_range(1.0, 3.5)
	_eveille = 1.0 if eveil <= 0.0 else 0.0
	if esp == "gardien":
		_crier()
	ragdoll = Ragdoll.new(null, self)
	_t = randf() * 10.0
	add_to_group("cibles")
	add_to_group("monstres")


func _ready() -> void:
	_depart = global_position


## Coups : recul, clignotement, petite pause ; à 0 PV il éclate et lâche sa gemme
func subir(degats: float, impulsion: Vector3, point := Vector3.INF) -> void:
	if mort or (_tas > DUREE_TAS - 0.35 and degats < pv_max):
		return
	if Reseau.coup(self, degats, impulsion, point):
		return
	if not alerte and eveil > 0.0 and degats < pv:
		_crier()
	alerte = true
	degats = _reveil_coup(degats)
	# à l'abri sous le sable ou roulé en boule ; sonné, il encaisse plus
	if _en_numero and ((espece == "scorpion" and _nt > 0.4 and _nt < 1.7) or (espece == "cristallin" and _nt > 0.4)):
		degats *= 0.4
	elif _en_numero and espece == "tortue" and _nt > 0.35 and _nt < 2.5:
		degats *= 0.3                          # rentrée dans sa carapace
	elif _en_numero and espece == "araignee" and pantin and pantin.leve.y > 3.0:
		degats *= 0.25                         # tout là-haut, au bout de son fil
	elif _tournis and _etourdi > 0.0:
		degats *= 1.4
	if elite:
		degats = elite.recevoir(degats, impulsion)
	pv -= degats
	touche.emit(self, degats)
	get_tree().call_group("joueur", "credit_degats", minf(degats, maxf(pv + degats, 0.0)))
	_cumul += degats
	if _t_chiffre <= 0.0 or degats >= 25.0:
		Vfx.nombre(get_parent(), global_position + Vector3.UP * 1.3, _cumul)
		_cumul = 0.0
		_t_chiffre = 0.3
	projeter(impulsion)
	if pantin and degats > 0.0:
		pantin.flash()
		# réaction de dessin animé : écrasé, il part en arrière, la tête suit avec retard
		pantin.impact(-clampf(degats / 30.0, 0.15, 0.6))
		var loc := pantin.global_transform.basis.inverse() * impulsion.normalized() if impulsion.length() > 0.01 else Vector3(0, 0, -1)
		pantin.secouer(Vector3(-loc.z, 0, loc.x) * clampf(degats / 10.0, 2.0, 9.0))
		_coup = 0.35
	if pv <= 0.0 and espece == "squelette" and not _refait and degats < pv_max * 1.2:
		# il s'écroule en tas d'os, et se recompose si on ne l'achève pas
		_refait = true
		_tas = DUREE_TAS
		pv = 1.0
		_arreter_numero()
		_armer = 0.0
		Bruits.jouer(self, "os", global_position, 0.8)
		return
	if pv <= 0.0:
		succomber()


func succomber() -> void:
	mort = true
	_arreter_numero()
	vaincu.emit(self)
	if elite:
		elite.mourir()
	pantin.eclater(get_parent(), _recul)
	Vfx.gerbe(get_parent(), global_position + Vector3.UP * 0.5, "etincelles", 14, 0.6)
	if horde and horde.has_method("gemme"):
		horde.gemme(global_position, _xp)
	if espece == "slime" and not petit and horde and horde.has_method("diviser") and Reseau.dirige(self):
		horde.diviser(self)
	queue_free()


func clignoter() -> void:
	if pantin:
		pantin.flash()
	_coup = 0.35


## Le milieu de son corps : une gelée ou un gobelin sont bien plus bas qu'un homme (les sorts passaient au-dessus)
func milieu() -> Vector3:
	return global_position + Vector3.UP * (_forme.position.y if _forme else 0.6)


func _rayon() -> float:
	return float(ESPECES[espece][3]) * (1.6 if espece == "gardien" else 1.0) * (0.6 if petit else 1.0)


## Gardien : il lève les deux poings (cercle rouge au sol), puis frappe : l'onde passe sous un héros qui saute
func _gardien(dt: float, dist: float) -> void:
	_onde_t -= dt
	if _onde_arme > 0.0:
		_onde_arme -= dt
		if _onde_arme <= 0.0:
			var c := global_position
			pantin.impact(-0.5)
			Vfx.onde(get_parent(), c + Vector3.UP * 0.35, Color(0.6, 0.35, 1.0), 9.0, 0.5)
			Vfx.gerbe(get_parent(), c + Vector3.UP * 0.3, "poussiere", 40, 2.0)
			if magie:
				Distorsion.choc(magie, c, 8.0, 0.35)
				if magie.arene:
					magie.arene.secousse(0.6, c)
			var j := victime()
			if j.global_position.distance_to(c) < 9.0 and j.global_position.y - c.y < 0.9:
				j.subir(_degats * 1.1, (j.global_position - c).normalized() * 9.0 + Vector3.UP * 6.0)
	elif _onde_t <= 0.0 and dist < 9.0:
		var fureur := pv < pv_max * 0.5
		_onde_t = 3.2 if fureur else 5.0
		_onde_arme = 0.7 if fureur else 0.95
		Alerte.prevenir(self, _onde_arme, {"rayon": 9.0})
		if magie:
			magie.cercle_runes(global_position, 9.0, Color(1.0, 0.15, 0.1), _onde_arme)


func projeter(impulsion: Vector3) -> void:
	var p := impulsion
	p.y = 0.0
	_recul += p * (0.12 if espece == "gardien" else (0.35 if espece in LOURDS else 1.0))
	_etourdi = maxf(_etourdi, 0.0 if espece == "gardien" else minf(impulsion.length() * 0.03, 0.4))


## Il remarque le héros : chaque espèce réagit à sa façon ; le loup et le gobelin ameutent les leurs
func _crier() -> void:
	_cri = PosesMonstres.DUREE_CRI[espece]
	_saut = 0.0
	pantin.impact(0.5)
	if is_inside_tree():
		Bruits.jouer(self, CRIS[espece][0], global_position, CRIS[espece][1] * (1.4 if petit else 1.0))
		if espece in ["loup", "gobelin", "corbeau"]:
			for n in get_tree().get_nodes_in_group("monstres"):
				var m := n as Monstre
				if m != self and m.espece == espece and not m.alerte and m.global_position.distance_to(global_position) < 24.0:
					m.alerte = true
					m._cri = PosesMonstres.DUREE_CRI[espece] * randf_range(0.6, 1.0)


func commencer_numero() -> void:
	if Reseau.retenir(self, "commencer_numero"):
		return
	_en_numero = true
	_a_touche = false
	_vol_plane = false
	_tournis = false
	_nt = 0.0
	_nd = NUMEROS[espece][0]
	_n_repos = float(NUMEROS[espece][1]) * randf_range(0.8, 1.3)
	_roule = 0.0
	_saut = 0.0
	if joueur:
		_dir = joueur.global_position - global_position
		_dir.y = 0.0
		_dir = _dir.normalized()
	if ALERTES.has(espece):
		var l: Array = ALERTES[espece]
		var t := maxf(float(l[0]) * _nd, ELAN_MIN)
		var o := {"tient": func() -> bool: return _en_numero, "rayon": float(l[1]) * (0.65 if petit else 1.0), "reste": 0.12}
		if espece == "cactus":
			o["onde"] = 9.5
		if l.size() > 2:
			o.merge({"longueur": l[2], "large": l[3], "avance": _vitesse * float(l[4]), "reste": 0.6, "sens": func() -> Vector3: return _dir}, true)
		Alerte.prevenir(self, t, o)


## Sa parade nette l'a pris de court : il chancelle (les gardiens et les boss tiennent bon)
func etre_pare() -> void:
	if elite:
		elite.pare()
	if espece == "gardien":
		return
	_armer = 0.0
	if _en_numero:
		_arreter_numero()
	_frappe = 1.2
	_n_repos = maxf(_n_repos, 1.5)
	if pantin:                             # il vient à peine de naître : pas encore de corps
		pantin.impact(-0.5)
	_sonner(1.5)


func _arreter_numero() -> void:
	_en_numero = false
	_vol_plane = false
	if is_instance_valid(_bras):
		_bras.queue_free()
		if espece == "squelette":
			(pantin.pieces["bras_d"] as Node3D).visible = true
	_bras = null
	if espece == "bonhomme":
		(pantin.pieces["tete"] as Node3D).visible = true
	elif espece == "feu_follet" and not mort:
		pantin.visible = true


func _exit_tree() -> void:
	if is_instance_valid(_bras):
		_bras.queue_free()


## Coup d'un numéro : une fois par passage, si le héros est à portée de « centre »
func _heurter(k: float, rayon: float, force := 5.0, centre := Vector3.INF) -> bool:
	var c := centre if centre != Vector3.INF else global_position + Vector3.UP * (1.0 if espece in VOLANTS else 0.5)
	var j := victime()
	if _a_touche or j == null or not j.has_method("subir"):
		return false
	var e := j.global_position + Vector3.UP * 0.8 - c
	if absf(e.y) > 1.5 or Vector2(e.x, e.z).length() > rayon * (0.65 if petit else 1.0):
		return false
	_a_touche = true
	e.y = 0.0
	j.subir(_degats * k, e.normalized() * force + Vector3.UP * force * 0.5)
	return true


func _sonner(t: float) -> void:
	_etourdi = maxf(_etourdi, t)
	_tournis = true


## Un sort lui arrive dessus : les plus agiles font un pas de côté
func esquiver(dir: Vector3) -> void:
	if _esquive_t > 0.0 or not espece in AGILES or _etourdi > 0.0 or _gel > 0.0 or _en_numero or not alerte or mort:
		return
	_esquive_t = 3.5
	var cote := dir.cross(Vector3.UP).normalized() * (1.0 if randf() < 0.5 else -1.0)
	_recul += cote * 13.0
	pantin.impact(0.35)
	Vfx.gerbe(get_parent(), global_position + Vector3.UP * 0.2, "poussiere", 10, 0.6)
	Bruits.jouer(self, "dash", global_position, 1.3, -4.0)


## L'attaque propre à l'espèce ; renvoie la vitesse voulue
func _numero(dt: float, vers: Vector3, dist: float) -> Vector3:
	var avant := _nt / _nd
	var elan: float = float(ALERTES[espece][0]) if ALERTES.has(espece) else 0.0
	_nt += dt * (minf(elan * _nd / ELAN_MIN, 1.0) if avant < elan else 1.0)      # son élan se voit venir
	_poudre -= dt
	var u := _nt / _nd
	var passe := func(k: float) -> bool: return avant < k and u >= k
	var v := Vector3.ZERO
	match espece:
		"gobelin":
			if u > 0.24 and u < 0.76:
				v = vers * _vitesse * (1.45 if dist > 0.8 else 0.0)
				if passe.call(0.5):
					_a_touche = false          # deux coups au plus
				_heurter(0.7, 1.5)
			if passe.call(0.24) or passe.call(0.45) or passe.call(0.62):
				Bruits.jouer(self, "lame", global_position, 0.7)
			if u >= 1.0:
				_sonner(1.1)
		"champignon":
			if passe.call(0.5):
				var n := Spores.new()
				n.degats = _degats * 0.35
				n.joueur = victime()
				get_parent().add_child(n)
				n.global_position = global_position + Vector3.UP * 0.5
				Bruits.jouer(self, "spores", global_position)
		"oeil_volant":
			if u < 0.33:
				v = -_dir * _vitesse * 0.35
				_dir = vers if vers != Vector3.ZERO else _dir
			elif u < 0.75:
				v = _dir * _vitesse * 2.3
				_heurter(1.3, 1.1, 6.0)
			if passe.call(0.33):
				Bruits.jouer(self, "dash", global_position, 1.3)
		"cristallin":
			if u > 0.2 and u < 0.86:
				_dir = _dir.slerp(vers, 1.0 - exp(-dt * 1.3)).normalized() if vers.dot(_dir) > -0.9 else _dir
				v = _dir * _vitesse * 4.0 * smoothstep(0.2, 0.32, u)
				_roule += v.length() * dt / 0.5
				if _heurter(1.4, 1.5, 9.0):
					pantin.impact(-0.4)
				if _poudre <= 0.0 and _vitesse > 0.0:
					_poudre = 0.14
					Vfx.gerbe(get_parent(), global_position + Vector3.UP * 0.1, "poussiere", 6, 0.5)
				if is_on_wall() and u > 0.35:
					# il s'écrase contre un obstacle : sonné
					pantin.impact(-0.6)
					Vfx.gerbe(get_parent(), global_position + Vector3.UP * 0.6, "poussiere", 24, 1.0)
					Bruits.jouer(self, "choc", global_position, 0.8)
					_arreter_numero()
					_sonner(2.0)
					return Vector3.ZERO
			else:
				_roule = lerp_angle(_roule, 0.0, 1.0 - exp(-dt * 14.0))
			if passe.call(0.2):
				Bruits.jouer(self, "roule", global_position, 1.2)
			if u >= 1.0:
				_sonner(0.9)
		"slime":
			if u > 0.14 and u < 0.45:
				v = vers * _vitesse * (1.7 if dist > 0.7 else 0.0)
			if passe.call(0.48):
				Alerte.prevenir(self, 0.92, {"rayon": 2.7 * (0.65 if petit else 1.0), "approche": _vitesse * 0.8, "tient": func() -> bool: return _en_numero, "reste": 0.2})
				velocity.y = 8.6
				global_position.y += 0.1
				_vol_plane = true
				Bruits.jouer(self, "bloup", global_position, 0.9)
			elif _vol_plane:
				v = vers * minf(_vitesse * 0.8, dist * 2.0)
				if u > 0.56 and is_on_floor():
					_vol_plane = false
					_nt = maxf(_nt, _nd * 0.87)
					Vfx.onde(get_parent(), global_position + Vector3.UP * 0.2, Color(0.4, 1.0, 0.35), 2.9 * (0.6 if petit else 1.0), 0.35)
					Bruits.jouer(self, "choc", global_position, 1.4)
					_heurter(1.3, 2.7, 6.0)
				elif u > 0.86:
					_nt = _nd * 0.86            # encore en l'air : il finira en touchant le sol
		"loup":
			if u < 0.28:
				_dir = vers if vers != Vector3.ZERO else _dir
			elif u < 0.72:
				v = _dir * _vitesse * 1.9
				_heurter(1.2, 1.35, 6.0)
			elif u < 0.9:
				v = _dir * _vitesse * 0.6 * (0.9 - u) / 0.18
			if passe.call(0.28) and is_on_floor():
				velocity.y = 4.4
				global_position.y += 0.05
				Bruits.jouer(self, "dash", global_position, 0.8)
		"scorpion":
			if u > 0.24 and u < 0.66:
				v = vers * _vitesse * (2.1 if dist > 0.4 else 0.0)
			if u < 0.72 and _poudre <= 0.0:
				_poudre = 0.1
				Vfx.gerbe(get_parent(), global_position + Vector3.UP * 0.1, "poussiere", 7, 0.45)
			if passe.call(0.3):
				Alerte.prevenir(self, 0.45 * _nd, {"rayon": 1.9, "tient": func() -> bool: return _en_numero, "reste": 0.15})
			if passe.call(0.02) or passe.call(0.35):
				Bruits.jouer(self, "crisse", global_position, 0.6)
			if passe.call(0.68):
				pantin.impact(-0.2)
			if passe.call(0.75):
				Vfx.gerbe(get_parent(), global_position + Vector3.UP * 0.2, "poussiere", 34, 1.3)
				Bruits.jouer(self, "choc", global_position, 1.2)
			if u > 0.75 and u < 0.88:
				_heurter(1.5, 1.7, 7.0)
		"squelette":
			if passe.call(0.3) and pantin.pieces.has("bras_d"):
				var b: Node3D = pantin.pieces["bras_d"]
				_bras = b.duplicate()
				get_parent().add_child(_bras)
				_bras.global_transform = b.global_transform
				b.visible = false
				_dir = vers if vers != Vector3.ZERO else _dir
				Bruits.jouer(self, "os", global_position, 1.3)
			if is_instance_valid(_bras):
				# il part tout droit, fait demi-tour et revient dans l'épaule
				var k := clampf((u - 0.3) / 0.58, 0.0, 1.0)
				var c := global_position + Vector3.UP * 1.1 + _dir * sin(k * PI) * 9.0 + _dir.cross(Vector3.UP) * sin(k * TAU) * 0.5
				_bras.global_transform = Transform3D(Basis.from_euler(Vector3(PI * 0.5, _nt * 26.0, 0)).scaled(pantin.scale), c)
				if k > 0.5 and avant < 0.59:
					_a_touche = false            # il peut toucher à l'aller et au retour
				_heurter(0.8, 1.2, 4.0, c)
				if u >= 0.88:
					_bras.queue_free()
					_bras = null
					(pantin.pieces["bras_d"] as Node3D).visible = true
					pantin.impact(-0.15)
		"epouvantail":
			if u > 0.24 and u < 0.85:
				v = vers * _vitesse * (1.1 if dist > 1.0 else 0.0)
				if passe.call(0.55):
					_a_touche = false
				_heurter(0.8, 2.1, 7.0, global_position + Vector3.UP * 1.0)
			if passe.call(0.24) or passe.call(0.44) or passe.call(0.64):
				Bruits.jouer(self, "lame", global_position, 0.55)
		"sanglier":
			# il gratte le sol, puis charge tout droit : dans un obstacle, il s'assomme
			if u < 0.34:
				_dir = vers if vers != Vector3.ZERO else _dir
				if _poudre <= 0.0:
					_poudre = 0.16
					Vfx.gerbe(get_parent(), global_position - _dir * 0.3 + Vector3.UP * 0.1, "poussiere", 6, 0.4)
			elif u < 0.86:
				_dir = _dir.slerp(vers, 1.0 - exp(-dt * 0.7)).normalized() if vers.dot(_dir) > 0.2 else _dir
				v = _dir * _vitesse * 3.0
				_heurter(1.4, 1.5, 11.0)
				if _poudre <= 0.0:
					_poudre = 0.1
					Vfx.gerbe(get_parent(), global_position + Vector3.UP * 0.1, "poussiere", 5, 0.5)
				if is_on_wall() and u > 0.42:
					pantin.impact(-0.5)
					Vfx.gerbe(get_parent(), global_position + Vector3.UP * 0.6, "poussiere", 20, 1.0)
					Bruits.jouer(self, "choc", global_position, 0.9)
					_arreter_numero()
					_sonner(1.9)
					return Vector3.ZERO
			if passe.call(0.05) or passe.call(0.36):
				Bruits.jouer(self, "grogne", global_position, 1.3)
		"souche":
			# elle plante ses bras : les racines ressortent sous le héros, deux fois
			if passe.call(0.22) or passe.call(0.42):
				var but := joueur.global_position + (Vector3(joueur.velocity.x, 0, joueur.velocity.z) * 0.35 if avant > 0.3 and joueur is CharacterBody3D else Vector3.ZERO)
				Bruits.jouer(self, "craque", global_position, 0.8)
				Danger.zone(get_parent(), but, 1.9, 0.7, _degats * 1.2, joueur, func(q: Vector3):
					Danger.piques(get_parent(), q, 1.7, Color(0.3, 0.19, 0.1), 8, 1.7)
					Bruits.jouer(self, "choc", q, 1.2))
		"crapaud":
			if passe.call(0.36):
				_bras = _langue()
				_dir = vers if vers != Vector3.ZERO else _dir
				Bruits.jouer(self, "bloup", global_position, 1.6)
			if is_instance_valid(_bras):
				var L := 9.0 * _creneau_num(0.36, 0.5, 0.56, 0.8, u)
				var bouche := global_position + Vector3.UP * 0.55 + _dir * 0.55
				_bras.global_transform = Transform3D(Basis.looking_at(_dir), bouche)
				(_bras.get_child(0) as Node3D).scale = Vector3(1, maxf(L, 0.05), 1)
				(_bras.get_child(0) as Node3D).position.z = -L * 0.5
				(_bras.get_child(1) as Node3D).position.z = -L
				var j := victime()
				if j and not _a_touche and u < 0.6:
					var e := j.global_position - global_position
					var l := Vector2(e.x, e.z).dot(Vector2(_dir.x, _dir.z))
					if l > 0.0 and l < L + 1.0 and absf(Vector2(e.x, e.z).cross(Vector2(_dir.x, _dir.z))) < 0.85 and absf(e.y) < 1.6 and j.has_method("subir"):
						_a_touche = true
						j.subir(_degats, -_dir * clampf(l * 2.2, 5.0, 16.0) + Vector3.UP * 4.0)      # il te tire à lui
				if u >= 0.8:
					_bras.queue_free()
					_bras = null
		"cactus":
			if passe.call(0.12) or passe.call(0.3):
				Bruits.jouer(self, "maracas", global_position, 1.2)
			if passe.call(0.55) or passe.call(0.82):
				var dec := 0.0 if avant < 0.6 else PI / 10.0
				if avant < 0.6:
					Alerte.prevenir(self, 0.27 * _nd, {"rayon": 2.2, "onde": 9.5, "tient": func() -> bool: return _en_numero, "reste": 0.12})
				Bruits.jouer(self, "lame", global_position, 1.4)
				pantin.impact(0.4)
				for i in 10:
					var a := atan2(_dir.x, _dir.z) + dec + i * TAU / 10.0
					var d := Vector3(sin(a), 0, cos(a))
					Danger.tir(get_parent(), global_position + Vector3.UP * 0.8 + d * 0.4, d * 9.5, _degats * 0.7, joueur, Color(0.95, 0.95, 0.55), {"vie": 1.3, "taille": 0.1, "rayon": 0.45, "trainee": false})
		"bonhomme":
			if passe.call(0.45):
				var tt: Node3D = (pantin.pieces["tete"] as Node3D).duplicate()
				var p0: Vector3 = (pantin.pieces["tete"] as Node3D).global_position + Vector3.UP * 0.2
				(pantin.pieces["tete"] as Node3D).visible = false
				tt.transform = Transform3D.IDENTITY
				var but := joueur.global_position if joueur else p0 + _dir * 6.0
				var duree := clampf(p0.distance_to(but) / 11.0, 0.65, 1.3)
				Danger.tir(get_parent(), p0, Danger.cloche(p0, but + Vector3.UP * 0.4, duree), _degats * 1.2, joueur, Color(0.75, 0.92, 1.0),
					{"modele": tt, "gravite": 18.0, "rayon": 0.9, "taille": 0.25, "force": 7.0, "fin": func(q: Vector3): Vfx.gerbe(get_parent(), q, "glace", 26, 0.9, Color(0.8, 0.95, 1.0))})
				Bruits.jouer(self, "lame", global_position, 0.8)
			if passe.call(0.88):
				(pantin.pieces["tete"] as Node3D).visible = true
				pantin.impact(0.35)
				Bruits.jouer(self, "bloup", global_position, 1.4)
		"tortue":
			for k in 5:
				if passe.call(0.3 + k * 0.1):
					var p0 := global_position + Vector3.UP * 1.25
					var but := Danger.au_sol(joueur.global_position + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)) * (0.0 if k == 0 else 1.0))
					pantin.impact(-0.25)
					Bruits.jouer(self, "tir", global_position, 0.6)
					Vfx.gerbe(get_parent(), p0, "boule", 10, 0.4, Color(1.0, 0.4, 0.1))
					Danger.zone(get_parent(), but, 1.9, 1.25, _degats, joueur, func(q: Vector3):
						Vfx.boule(get_parent(), q, Color(1.0, 0.35, 0.05), 1.5, 0.3)
						Vfx.gerbe(get_parent(), q, "fumee", 8, 0.7)
						Bruits.jouer(self, "impact", q, 1.2))
					Danger.tir(get_parent(), p0, Danger.cloche(p0, but, 1.25), 0.0, null, Color(1.0, 0.4, 0.05), {"gravite": 18.0, "taille": 0.28, "vie": 1.3})
		"feu_follet":
			if passe.call(0.2):
				Vfx.gerbe(get_parent(), global_position + Vector3.UP, "magie", 30, 0.8, Color(0.25, 0.95, 0.85))
				pantin.visible = false
				Bruits.jouer(self, "murmure", global_position, 1.8)
			if passe.call(0.38) and joueur:
				# il réapparaît de l'autre côté
				var but := joueur.global_position + vers.rotated(Vector3.UP, randf_range(-0.6, 0.6)) * 4.5
				if monde == null or monde.hauteur(but.x, but.z) > GenMonde.NIVEAU_EAU:
					global_position = Danger.au_sol(but) + Vector3.UP * 0.1
				pantin.visible = true
				pantin.impact(0.6)
				Alerte.prevenir(self, 0.17 * _nd, {"muet": true, "tient": func() -> bool: return _en_numero})
				Vfx.gerbe(get_parent(), global_position + Vector3.UP, "magie", 30, 0.8, Color(0.25, 0.95, 0.85))
			if (passe.call(0.55) or passe.call(0.68) or passe.call(0.81)) and joueur:
				var d := (joueur.global_position - global_position).normalized()
				Danger.tir(get_parent(), global_position + Vector3.UP * 1.0 + d * 0.5, d * 7.5, _degats * 0.8, joueur, Color(0.25, 0.95, 0.85), {"guide": 1.4, "vie": 2.6})
				Bruits.jouer(self, "tir", global_position, 1.7)
		"corbeau":
			if u < 0.35:
				v = -_dir * _vitesse * 0.2
				_dir = vers if vers != Vector3.ZERO else _dir
			elif u < 0.8:
				v = _dir * _vitesse * 2.4
				_heurter(1.2, 1.1, 4.0)
			if passe.call(0.1):
				Bruits.jouer(self, "croa", global_position, 1.3)
			if passe.call(0.35):
				Bruits.jouer(self, "dash", global_position, 1.2)
		"chauve_souris":
			if u < 0.36:
				_dir = vers if vers != Vector3.ZERO else _dir
			if passe.call(0.38) or passe.call(0.56) or passe.call(0.74):
				var o := global_position + Vector3.UP * 1.2 + _dir * 0.4
				var d := (joueur.global_position + Vector3.UP * 0.9 - o).normalized() if joueur else _dir
				pantin.impact(0.3)
				Bruits.jouer(self, "couine", global_position, 0.8 + u * 0.5)
				Vfx.onde(get_parent(), o, Color(0.85, 0.6, 1.0), 1.4, 0.3)
				Danger.tir(get_parent(), o, d * 6.5, _degats * 0.8, joueur, Color(0.8, 0.5, 1.0), {"vie": 2.4, "taille": 0.16, "rayon": 0.55, "guide": 0.5})
				_dir = vers if vers != Vector3.ZERO else _dir
		"araignee":
			if passe.call(0.14):
				Bruits.jouer(self, "dash", global_position, 1.5)
				Vfx.gerbe(get_parent(), global_position + Vector3.UP * 0.2, "poussiere", 10, 0.7)
			if passe.call(0.3):
				_bras = _fil()
			if passe.call(0.38) and joueur:
				# elle choisit son point de chute : on a le temps d'en sortir
				var but := Danger.au_sol(joueur.global_position + Vector3(joueur.velocity.x, 0, joueur.velocity.z) * 0.25 if joueur is CharacterBody3D else joueur.global_position)
				if monde == null or monde.hauteur(but.x, but.z) > GenMonde.NIVEAU_EAU + 0.1:
					global_position = but + Vector3.UP * 0.1
				Danger.zone(get_parent(), global_position, 2.4, 0.36 * _nd, _degats * 1.2, joueur, _chuter)
			if passe.call(0.74) and is_instance_valid(_bras):
				_bras.queue_free()
				_bras = null
			if u >= 1.0:
				_sonner(0.8)
		"taupe":
			if passe.call(0.06):
				Bruits.jouer(self, "spores", global_position, 1.8)
			if passe.call(0.38) or passe.call(0.6):
				var p0 := global_position + Vector3.UP * 1.3
				var vise := joueur.global_position if joueur else p0 + _dir * 5.0
				if avant > 0.5 and joueur is CharacterBody3D:
					vise += Vector3(joueur.velocity.x, 0, joueur.velocity.z) * 0.8      # le second coupe la route
				var but := Danger.au_sol(vise)
				Bruits.jouer(self, "lame", global_position, 0.8)
				Danger.tir(get_parent(), p0, Danger.cloche(p0, but + Vector3.UP * 0.15, 0.85), 0.0, null, Color(1.0, 0.6, 0.15), {"modele": _baton(), "gravite": 18.0, "taille": 0.12, "vie": 0.85})
				Danger.zone(get_parent(), but, 2.3, 1.25, _degats * 1.25, joueur, func(q: Vector3):
					Vfx.boule(get_parent(), q + Vector3.UP * 0.3, Color(1.0, 0.55, 0.15), 1.7, 0.3)
					Vfx.gerbe(get_parent(), q, "fumee", 12, 0.9)
					Bruits.jouer(self, "impact", q, 1.0))
		"abeille":
			if u < 0.4:
				v = -_dir * _vitesse * 0.3 * _creneau_num(0.0, 0.1, 0.3, 0.4, u)
				_dir = vers if vers != Vector3.ZERO else _dir
			elif u < 0.78:
				v = _dir * _vitesse * 2.4
				_heurter(1.3, 1.0, 4.0)
			if passe.call(0.02):
				Bruits.jouer(self, "bourdonne", global_position, 1.4)
			if passe.call(0.4):
				Bruits.jouer(self, "dash", global_position, 1.5)
		"crabe":
			if u < 0.4:
				v = vers * _vitesse * (0.6 if dist > 1.6 else 0.0)
				_dir = vers if vers != Vector3.ZERO else _dir
			if passe.call(0.49):
				pantin.impact(-0.35)
				Vfx.gerbe(get_parent(), global_position + _dir * 1.3 + Vector3.UP * 0.1, "poussiere", 22, 1.0)
				Vfx.onde(get_parent(), global_position + Vector3.UP * 0.2, Color(1.0, 0.55, 0.3), 3.1, 0.3)
				Bruits.jouer(self, "choc", global_position, 1.0)
				_heurter(1.4, 3.1, 8.0)
			if u >= 1.0:
				_sonner(0.7)                     # sa pince est restée coincée
		"meduse":
			if passe.call(0.02):
				Bruits.jouer(self, "charge", global_position, 1.3)
			if u > 0.1 and u < 0.52 and _poudre <= 0.0:
				_poudre = 0.12
				Vfx.gerbe(get_parent(), global_position + Vector3.UP * 1.3, "magie", 5, 0.5, Color(0.5, 0.85, 1.0))
			if passe.call(0.54):
				Vfx.onde(get_parent(), global_position + Vector3.UP * 0.3, Color(0.5, 0.85, 1.0), 4.4, 0.35)
				Vfx.gerbe(get_parent(), global_position + Vector3.UP * 0.9, "etincelles", 30, 1.4, Color(0.6, 0.9, 1.0))
				Bruits.jouer(self, "tonnerre", global_position, 1.9)
				_heurter(1.4, 4.4, 7.0, global_position + Vector3.UP * 0.8)
		"mimique":
			if u < 0.36:
				_dir = vers if vers != Vector3.ZERO else _dir
			elif u < 0.72:
				v = _dir * _vitesse * 2.2
				_heurter(1.4, 1.35, 8.0)
			if passe.call(0.36) and is_on_floor():
				velocity.y = 4.8
				global_position.y += 0.05
				Bruits.jouer(self, "porte", global_position, 0.7)
			if passe.call(0.74):
				pantin.impact(-0.3)
				Bruits.jouer(self, "porte", global_position, 1.3)
	if u >= 1.0:
		_arreter_numero()
	return v


## L'araignée retombe là où elle l'avait promis
func _chuter(q: Vector3) -> void:
	if mort or not is_inside_tree():
		return
	pantin.impact(-0.5)
	Vfx.gerbe(get_parent(), q + Vector3.UP * 0.2, "poussiere", 24, 1.2)
	Vfx.onde(get_parent(), q + Vector3.UP * 0.2, Color(0.7, 0.9, 1.0), 2.4, 0.3)
	Bruits.jouer(self, "choc", q, 1.1)


## Son fil, tendu vers le haut pendant qu'elle attend
func _fil() -> Node3D:
	var a := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.02
	c.bottom_radius = 0.02
	c.height = 14.0
	c.radial_segments = 4
	a.mesh = c
	a.position.y = 18.0
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.9, 0.95, 1.0)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	a.material_override = m
	add_child(a)
	return a


## Un bâton de dynamite et sa mèche allumée
func _baton() -> Node3D:
	var n := Node3D.new()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.85, 0.16, 0.12)
	for k in 3:
		var a := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.075
		c.bottom_radius = 0.075
		c.height = 0.5
		c.radial_segments = 6
		a.mesh = c
		a.material_override = m
		a.position = Vector3(cos(k * TAU / 3.0), 0, sin(k * TAU / 3.0)) * 0.085
		n.add_child(a)
	return n


func _creneau_num(a: float, b: float, c: float, d: float, x: float) -> float:
	return smoothstep(a, b, x) * (1.0 - smoothstep(c, d, x))


## La langue du crapaud : un tube rose et une boule collante
func _langue() -> Node3D:
	var n := Node3D.new()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.95, 0.35, 0.5)
	var a := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.09
	c.bottom_radius = 0.13
	c.height = 1.0
	c.radial_segments = 6
	a.mesh = c
	a.rotation.x = -PI * 0.5
	a.material_override = m
	n.add_child(a)
	var b := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.24
	s.height = 0.48
	s.radial_segments = 8
	s.rings = 4
	b.mesh = s
	b.material_override = m
	n.add_child(b)
	get_parent().add_child(n)
	return n


func geler(t: float) -> void:
	t *= 0.3 if espece == "gardien" else 1.0
	_gel = maxf(_gel, t)
	_etourdi = maxf(_etourdi, t)
	if pantin:
		pantin.flash(0.15)


func _physics_process(dt: float) -> void:
	if mort:
		return
	_t += dt
	_t_chiffre -= dt
	if _suspendu(dt):
		_armer = 0.0
		if _en_numero:
			_arreter_numero()
		return
	_cri = maxf(_cri - dt, 0.0)
	_n_repos -= dt * rythme
	_esquive_t -= dt
	if _tas > 0.0:
		_tas -= dt
		_etourdi = 0.2
		_tournis = false
		if _tas <= 0.0:
			_etourdi = 0.0
			pv = pv_max * 0.4
			pantin.impact(0.4)
			Bruits.jouer(self, "os", global_position, 1.2)
	_gel = maxf(_gel - dt, 0.0)
	_etourdi = maxf(_etourdi - dt, 0.0)
	if _dodeliner(dt):
		_armer = 0.0
		if _en_numero:
			_arreter_numero()
	_frappe = maxf(_frappe - dt * rythme, 0.0)
	var vers := Vector3.ZERO
	var dist := 99.0
	if joueur:
		vers = joueur.global_position - global_position
		vers.y = 0.0
		dist = vers.length()
		if dist > 0.01:
			vers /= dist
	# en haut ou en bas, hors de portée : le héros vole ou est sur un toit
	var ecart_y := absf(joueur.global_position.y - global_position.y) if joueur else 0.0
	var chasse := joueur != null and not aveugle and not fumee
	if eveil > 0.0:
		if aveugle or fumee:
			alerte = false
		elif not alerte and dist < eveil and ecart_y < 9.0:
			alerte = true
			_crier()
		elif alerte and dist > eveil * 2.6:
			alerte = false
		chasse = chasse and alerte
	_eveille = move_toward(_eveille, 1.0 if chasse else 0.0, dt * (1.4 if chasse else 0.7))
	if vers != Vector3.ZERO:
		_vers_tete = clampf(angle_difference(pantin.rotation.y, atan2(vers.x, vers.z)), -1.4, 1.4)
	if not chasse:
		# il se promène autour de chez lui
		_balade_t -= dt
		if _balade_t <= 0.0:
			_balade_t = randf_range(2.0, 6.0)
			var but := maison + Vector3(randf_range(-7, 7), 0, randf_range(-7, 7)) - global_position
			but.y = 0.0
			_balade = but.normalized() * 0.35 if randf() < 0.6 and not espece in ["epouvantail", "cristallin", "souche", "mimique"] and but.length() > 1.0 else Vector3.ZERO
		vers = _balade
		dist = 99.0
	var v := Vector3.ZERO
	var arret := dist < 1.0 + _rayon() or _armer > 0.0
	if _etourdi <= 0.0:
		_tournis = false
	elif _en_numero and not espece in ["cristallin", "scorpion", "tortue"]:
		_arreter_numero()                      # sonné en plein numéro : il rate son coup
	if _en_numero and _gel <= 0.0:
		v = _numero(dt, vers, dist if chasse else 0.0)
		arret = false
	elif _cri > 0.0 and espece != "epouvantail":
		arret = false                          # il réagit d'abord
	elif _etourdi <= 0.0 and _gel <= 0.0:
		_regarde = false
		if chasse and _n_repos <= 0.0 and _armer <= 0.0 and _frappe <= 0.4 and NUMEROS.has(espece) and ecart_y < 2.5 \
				and dist > float(NUMEROS[espece][2]) and dist < float(NUMEROS[espece][3]) and (is_on_floor() or espece in VOLANTS):
			commencer_numero()
		match espece:
			"loup":
				# il tourne autour de sa proie en attendant de bondir
				if chasse and dist < 7.0:
					v = (vers * 0.45 + vers.cross(Vector3.UP) * (1.0 if get_instance_id() % 2 else -1.0)) * _vitesse * 0.7
				else:
					v = vers * _vitesse
				if chasse and dist < 2.0:
					v = vers * _vitesse
			"gardien":
				v = vers * _vitesse
				_gardien(dt, dist if chasse else 99.0)
				if _onde_arme > 0.0:
					v = Vector3.ZERO
			"slime":
				# accordéon : elle s'étire en avant, puis se ramasse
				_saut = fmod(_saut + dt / 0.7, 1.0)
				v = vers * _vitesse * 1.5 * sin(_saut * PI) ** 2
			"scorpion":
				# en crabe et par à-coups : il file de côté, s'arrête net, repart
				var k := fmod(_t, 1.1)
				var cote := vers.cross(Vector3.UP) * (1.0 if fmod(_t, 2.2) < 1.1 else -1.0)
				v = (vers + cote * (0.9 if chasse and dist < 12.0 else 0.0)).normalized() * _vitesse * (1.7 if k < 0.65 else 0.0) if vers != Vector3.ZERO else Vector3.ZERO
			"epouvantail":
				# il n'avance que si tu détournes les yeux… mais sa patience a des limites
				var cam := get_viewport().get_camera_3d()
				var vu := cam != null and chasse and cam.is_position_in_frustum(global_position + Vector3.UP * 1.2)
				if vu and dist > 2.6 and _fixe < 1.6:
					_regarde = true
					_fixe += dt
				else:
					v = vers * _vitesse * 1.35
					_fixe = maxf(_fixe - dt * 2.0, 0.0) if _fixe < 1.6 or not vu else 1.6
					if vu and dist < 2.6:
						_fixe = 0.0
			"crabe":
				# de côté, toujours : il arrive en diagonale et change de bord
				var bord := vers.cross(Vector3.UP) * (1.0 if fmod(_t, 4.0) < 2.0 else -1.0)
				v = (vers + bord * (1.3 if dist > 2.5 else 0.3)).normalized() * _vitesse if vers != Vector3.ZERO else Vector3.ZERO
			"mimique":
				# par bonds courts
				_saut = fmod(_saut + dt / 0.5, 1.0)
				v = vers * _vitesse * 1.6 * sin(_saut * PI)
			"abeille":
				# en zigzag, sans jamais tenir en place
				v = (vers * (1.0 if dist > 3.0 else 0.2) + vers.cross(Vector3.UP) * sin(_t * 4.0 + get_instance_id() % 7) * 1.1) * _vitesse * 0.8
			"corbeau", "feu_follet", "chauve_souris":
				# ils tournent autour du héros en gardant leurs distances
				var loin: float = {"corbeau": 5.5, "chauve_souris": 4.5}.get(espece, 7.5)
				if chasse and dist < loin + 2.5:
					v = (vers.cross(Vector3.UP) * (1.0 if get_instance_id() % 2 else -1.0) + vers * clampf((dist - loin) * 0.5, -0.8, 0.8)) * _vitesse * 0.75
				else:
					v = vers * _vitesse
			"bonhomme":
				# il glisse : il prend de l'élan et freine mal
				_glisse = _glisse.move_toward(vers * _vitesse * 1.5, dt * 5.0)
				v = _glisse
			"cactus":
				# deux pas en avant, un pas de côté, un pas en arrière
				var temps := int(_t * 2.2) % 4
				v = (vers if temps < 2 else (vers.cross(Vector3.UP) if temps == 2 else -vers * 0.4)) * _vitesse * 1.5
			"champignon", "crapaud":
				# il avance par bonds : il se tasse, décolle, retombe
				_saut += dt / (0.55 if espece == "champignon" else 0.95)
				if _saut >= 1.0:
					_saut = 0.0
				var en_l_air := _saut > 0.3 and _saut < 0.85
				v = vers * (_vitesse * 1.8 if en_l_air else 0.0)
			_:
				v = vers * _vitesse
		if arret and ecart_y < 2.2 + _rayon():
			v = Vector3.ZERO
			if _frappe <= 0.0 and _armer <= 0.0 and joueur.has_method("subir"):
				_armer = ARME         # anticipation : il se tasse et arme son coup…
				Alerte.prevenir(self, ARME, {"rayon": 1.6 + _rayon(), "tient": func() -> bool: return _armer > 0.0 and not _en_numero})
	if _armer > 0.0 and not _en_numero:
		_armer -= dt
		if _armer <= 0.0 and _etourdi <= 0.0 and _gel <= 0.0:
			# …puis frappe (étirement vers l'avant)
			_frappe = 1.0
			pantin.impact(0.45)
			if dist < 1.6 + _rayon() and ecart_y < 2.2 + _rayon() and joueur and joueur == victime() and joueur.has_method("subir"):
				joueur.subir(_degats, vers * 3.0)
	if monde and v != Vector3.ZERO and not espece in VOLANTS:
		# il s'arrête au bord de l'eau
		var pas := global_position + v.normalized() * 1.2
		if monde.hauteur(pas.x, pas.z) < GenMonde.NIVEAU_EAU + 0.1:
			v = Vector3.ZERO
	v += _recul + _poussee
	_recul = _recul.move_toward(Vector3.ZERO, 22.0 * dt)
	_poussee = _poussee.move_toward(Vector3.ZERO, 12.0 * dt)
	velocity.x = v.x
	velocity.z = v.z
	if espece in VOLANTS:
		# il plane : le corps porte sa hauteur (il monte avant de piquer)
		var haut := 0.0
		if espece == "corbeau":
			haut = (1.6 if _nt < _nd * 0.35 else (-0.35 if _nt < _nd * 0.8 else 0.6)) if _en_numero else (1.0 + sin(_t * 1.3) * 0.4) * _eveille
		elif espece == "feu_follet":
			haut = 0.25 + sin(_t * 1.7) * 0.25
		elif espece == "chauve_souris":
			haut = (0.9 if _en_numero else 0.55 + sin(_t * 2.9) * 0.45) * _eveille
		elif espece == "meduse":
			haut = 0.0 if _en_numero else 0.5 + sin(_t * 1.1) * 0.35
		elif espece == "abeille":
			haut = -0.15 if _en_numero else sin(_t * 3.3) * 0.25
		elif _en_numero:
			haut = 1.0 if _nt < _nd * 0.33 else (-0.3 if _nt < _nd * 0.75 else 0.0)
		velocity.y = ((monde.hauteur(global_position.x, global_position.z) if monde else 0.0) + haut - global_position.y) * (6.0 if _en_numero else 4.0)
	elif is_on_floor() and velocity.y <= 0.5:      # (sinon il est en train de sauter)
		velocity.y = -0.5
	else:
		velocity.y -= 19.0 * dt
	move_and_slide()
	var sol := is_on_floor()
	if sol and not _au_sol and not espece in VOLANTS:
		pantin.impact(-0.35)          # atterrissage : écrasé
	_au_sol = sol
	_coup = maxf(_coup - dt, 0.0)
	if monde == null and (global_position.distance_to(Vector3.ZERO) > 60.0 or global_position.y < -10.0):
		queue_free()
	var face := _dir if _en_numero and espece in ["loup", "cristallin", "oeil_volant", "sanglier", "crapaud", "corbeau", "abeille", "chauve_souris", "crabe", "mimique"] else vers
	if face.length() > 0.1 and _gel <= 0.0 and _tas <= 0.0 and not _regarde and (espece != "epouvantail" or _eveille > 0.0) and (not espece in ["cristallin", "souche", "mimique"] or _eveille > 0.3):
		pantin.rotation.y = lerp_angle(pantin.rotation.y, atan2(face.x, face.z), 1.0 - exp(-dt * 10.0))
	var vl := pantin.global_transform.basis.inverse() * Vector3(velocity.x, 0, velocity.z)
	pantin.penche_cible = Vector3(clampf(vl.z * 0.04, -0.25, 0.25), 0, clampf(-vl.x * 0.04, -0.2, 0.2))
	if pantin.tic(dt) and _gel <= 0.0:
		PosesMonstres.animer(self, Vector3(velocity.x, 0, velocity.z).length())


## Nuage de spores : il reste sur place et pique tant qu'on est dedans
class Spores extends Node3D:
	var degats := 2.0
	var joueur: Node3D
	var _t := 0.0
	var _n := 0

	func _ready() -> void:
		add_to_group("menace")

	func origine() -> Vector3:
		return global_position

	func presse(h: Node3D) -> Array:
		if h != joueur or h.global_position.distance_to(global_position) > 2.9:
			return []
		return [1.0 - _t / 0.5, _t]

	func _physics_process(dt: float) -> void:
		_t -= dt
		if _t > 0.0:
			return
		_t = 0.5
		_n += 1
		if _n > 6:
			queue_free()
			return
		Vfx.gerbe(get_parent(), global_position, "magie", 34, 0.75 if _n > 1 else 1.1, Color(0.75, 0.95, 0.25))
		if joueur and joueur.has_method("subir") and joueur.global_position.distance_to(global_position) < 2.9:
			var co: Combat = joueur.combat if joueur is Heros else null
			var n0 := co.parades_nettes if co else 0
			joueur.subir(degats, Vector3.ZERO)
			if co and co.parades_nettes > n0:
				Vfx.gerbe(get_parent(), global_position, "magie", 40, 1.6, Color(0.75, 0.95, 0.25))      # une parade nette disperse le nuage
				queue_free()
