class_name BossSoleil
extends BossDuel
## MONSIEUR SOLEIL, le deuxième secret (Cadran, ArenaSoleil) : un monsieur très poli, en costume clair, qui ne s'est jamais couché.
## Le combat le plus dur du jeu : cinq parties de trois tableaux, une demi-heure même pour un héros au sommet.
##   il ne se fatigue jamais ; chaque coup qu'il te met le soigne
##   il voit partir tes coups : il pare et riposte, il esquive, il avale un sort et te le rend plus fort
##   un renvoi se pare : c'est un échange, de plus en plus rapide, et le perdant encaisse
##   un grand coup laisse à peine debout ; en Cauchemar, il tue
##   ses propres coups le blessent : esquive au dernier moment, ou promène ses soleils noirs jusqu'à lui (« contrejour », « traque »)
## Rien d'injuste : tout est annoncé, tout se pare. Le décor (ArenaSoleil) change à chaque tableau.
## La durée tient au « seau » : les dégâts y passent au compte-gouttes, quelle que soit la force du héros (_encaisser).

const PHASES := [
	{"nom": "aube", "sous": 1.0, "tempo": 1.18},
	{"nom": "midi", "sous": 0.8, "tempo": 1.3},
	{"nom": "soir", "sous": 0.6, "tempo": 1.42},
	{"nom": "nuit", "sous": 0.4, "tempo": 1.54},
	{"nom": "minuit", "sous": 0.2, "tempo": 1.68},
]
const PART := 0.2                        # ce que vaut une partie, en vie
const ACTES := [
	["« Bonjour. Vous êtes matinal. »", "« Le sol ? Il ne tient que parce que j'y pense. »", "« Une heure pousse l'autre. Suivez, je vous prie. »"],
	["« Midi. Marchons un peu. Je n'aime pas m'arrêter. »", "« La rue ? Quelle rue ? Vous avez les toits. »", "« Baissez les yeux. C'est l'heure où l'on ne me regarde pas. »"],
	["« Il se fait tard. Je n'aime pas quand il se fait tard. »", "« Votre chambre. Vous étiez si petit. Vous ne dormiez déjà pas. »", "« Tout s'en va par là. Tout, sauf moi. »"],
	["« Montons. D'en haut, on voit encore un peu le jour. »", "« Vous êtes monté jusqu'ici ? À pied ? Pour moi ? »", "« Le bas, le haut… Ce sont des habitudes. »"],
	["« … Je ne me suis jamais couché, vous savez. Pas une fois. »", "« Vous tombez. Tout le monde tombe, à cette heure-ci. »", "« Restez. Encore un peu. Juste le temps que… »"],
]
const OR := Color(1.0, 0.8, 0.3)
const DUREE := 1800.0                    # secondes : le temps qu'il faut, au mieux, pour vider sa vie
const SEAU := 6.0                        # secondes de dégâts qu'on peut lui mettre d'un coup
const SOIN := 0.0016                     # part de sa vie qu'il reprend à chaque coup porté
const RETOUR := 0.0016                   # part de sa vie que lui coûte un de ses coups, esquivé au dernier moment

var heure := 0                           # la phase, 0 à 4
var acte := 0                            # le tableau, 0 à 14
var _face: ShaderMaterial
var _lumiere: OmniLight3D
var _seau := 0.0                         # dégâts récents, qui s'écoulent
var _perche := 0.0
var _perche_but := 0.0
var _passage_t := 0.0                    # le décor change : il ne craint rien un instant
var _petits: Array[Node3D] = []
var _y := 0.0
var _y_su := false
# ce qu'il fait de tes coups
var _garde_t := 0.0
var _esquive_ := 0.0
var _esquive_r := 0.0
var _avale_t := 0.0
var _avale_n := 0
var _avale_c := Color.WHITE
var _renvoi_r := 0.0
var _riposte_r := 0.0
var _ouvert_t := 0.0
var _pv_vu := -1.0
var _coup_vu := 0.0
var _art_vu := ""
var _incante_vu := 0.0
var _contre_t := 0.0                     # à contre-jour : tes coups le traversent, les siens se retournent contre lui
var _dash_vu := 9.0                      # secondes depuis la dernière esquive du héros
var _retour_r := 0.0
var _depuis_contre := 0
var _noirs: Array = []                   # ses soleils noirs, qui suivent le héros
var esquives := 0
var _disque: MeshInstance3D
var _doubles: Array = []                 # ses reflets : [acteur, matière du visage, position, cap, geste]
var pares := 0
var renvois := 0
var soins := 0.0


func _tenue() -> String:
	return "entrepreneur"


func _habiller() -> void:
	garde_max = 8
	rayon_arene = 34.0
	_face = _vetir(corps)
	_lumiere = OmniLight3D.new()
	_lumiere.light_color = Color(1.0, 0.86, 0.6)
	_lumiere.omni_range = 34.0
	_lumiere.omni_attenuation = 1.2
	_lumiere.light_energy = 5.0
	_lumiere.shadow_enabled = true
	(corps.get_meta("tete") as Node3D).add_child(_lumiere)
	# le disque de lumière qu'il lève pour avaler un sort
	_disque = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 2.6
	_disque.mesh = q
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/soleil_tete.gdshader")
	m.set_shader_parameter("eclipse", 1.0)
	_disque.material_override = m
	_disque.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_disque.visible = false
	add_child(_disque)


## Costume clair, canne, et un soleil à la place de la tête ; renvoie la matière du visage
static func _vetir(a: Acteur) -> ShaderMaterial:
	a.armer("samourai")
	for t in a._tenues:
		if t:
			(t as Node3D).visible = false
	a.teindre({"*": Color(0.97, 0.94, 0.86, 0.985), "noir": Color(0.75, 0.52, 0.16), "or": Color(1.0, 0.76, 0.25), "jaune": Color(1.0, 0.76, 0.25), "ceinture": Color(0.8, 0.55, 0.16), "bottes": Color(0.72, 0.48, 0.16), "echarpe": Color(1.0, 0.7, 0.2)}, 0.012)
	a.empoigner(0, _canne())
	a.squelette.set_bone_pose_scale(a._idx["tete"], Vector3.ONE * 0.01)
	var ba := BoneAttachment3D.new()
	a.squelette.add_child(ba)
	ba.bone_name = "torse"
	var tete := Node3D.new()
	ba.add_child(tete)
	var r := a.squelette.get_bone_global_rest(a._idx["torse"])
	tete.transform = r.affine_inverse() * Transform3D(Basis.IDENTITY, a.squelette.get_bone_global_rest(a._idx["tete"]).origin + Vector3(0, 0.3, 0.02))
	var q := MeshInstance3D.new()
	var m := QuadMesh.new()
	m.size = Vector2.ONE * 2.6
	q.mesh = m
	var face := ShaderMaterial.new()
	face.shader = load("res://shaders/soleil_tete.gdshader")
	q.material_override = face
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.extra_cull_margin = 4.0
	tete.add_child(q)
	a.set_meta("tete", tete)
	return face


## L'aiguille d'un cadran solaire : un long triangle de laiton
static func _canne() -> Node3D:
	var n := Node3D.new()
	var or_ := Reveil._metal(Color(1.0, 0.74, 0.28), 0.6, 0.25)
	var p := PrismMesh.new()
	p.size = Vector3(0.24, 1.9, 0.05)
	p.left_to_right = 0.0
	var mi := MeshInstance3D.new()
	mi.mesh = p
	mi.position.y = 1.0
	mi.material_override = or_
	n.add_child(mi)
	var b := MeshInstance3D.new()
	b.mesh = Reveil._tube(0.035, 0.5, -1.0, 10)
	b.material_override = or_
	b.position.y = -0.1
	n.add_child(b)
	return n


func _eclat() -> Color:
	return [Color(1.0, 0.74, 0.5), Color(1.0, 0.86, 0.45), Color(1.0, 0.45, 0.15), Color(0.72, 0.62, 1.0), Color(0.9, 0.93, 1.0)][heure]


func arene_soleil() -> Node:
	return Arene.dedans


func _combat() -> Combat:
	return joueur.get("combat") as Combat if joueur else null


func barres() -> Array:
	var bas := PART * (4 - heure)
	return [clampf((pv / pv_max - bas) / PART, 0.0, 1.0), 5, 5 - heure]


# ---------------------------------------------------------------- encaisser

## Ce qui passe vraiment : le seau se remplit, et se vide de pv_max / DUREE par seconde. Une bombe n'en prend que la moitié.
func _encaisser(d: float) -> float:
	var plein := pv_max / DUREE * SEAU * (2.5 if _ouvert_t > 0.0 else 1.0)
	var passe := minf(d, maxf(plein - _seau, 0.0) * 0.5)
	_seau += passe
	return passe


var _brut := 0.0

func _fragilite() -> float:
	if _passage_t > 0.0 or _absent or _contre_t > 0.0 or _brut <= 0.0:
		return 0.0
	var tout := _brut * force * faiblesse()
	return _encaisser(tout) / maxf(tout, 0.001)


func enrager() -> void:
	fureur = true                            # pas de rage : l'heure tourne, c'est tout


func subir(degats: float, impulsion: Vector3, point := Vector3.INF) -> void:
	if mort or degats <= 0.0:
		return
	if etat == "combat" and _passage_t <= 0.0:
		if _esquive_ > 0.0 or _absent or _contre_t > 0.0:
			return
		if _avale_t > 0.0:
			_avale_n += 1
			Vfx.gerbe(get_parent(), _disque.global_position, "magie", 4, 0.8, _avale_c)
			return
		if _garde_t > 0.0:
			_parer_coup()
			return
	_brut = degats
	super(degats, impulsion, point)
	_brut = 0.0
	if mort:
		return
	_dissiper()
	_voir_l_heure()


## Sa vie a baissé : est-il temps de changer de tableau, ou de partie ?
func _voir_l_heure() -> void:
	var k := pv / pv_max
	if heure < 4 and k <= PART * (4 - heure):
		pv = pv_max * PART * (4 - heure)
		_changer(heure * 3 + 3)
	else:
		var tiers := mini(int((1.0 - float(barres()[0])) * 3.0), 2)
		if heure * 3 + tiers > acte:
			_changer(heure * 3 + tiers)


## Un tableau s'en va, un autre arrive
func _changer(i: int) -> void:
	var neuve := i / 3 != heure
	acte = i
	heure = i / 3
	tempo = float(PHASES[heure].tempo) * (1.0 + 0.04 * (i % 3))
	_passage_t = 3.0 if neuve else 2.4
	_ouvert_t = 0.0
	_contre_t = 0.0
	suite.clear()
	action = ""
	_elan_d = []
	_perche_but = 0.0
	_ranger_petits()
	_noirs.clear()
	_balayer_menaces()
	_dissiper()
	if _absent:
		reparaitre(global_position)
	_attente = _passage_t + 0.2
	corps.art("titan", 1.8, "lame")
	Vfx.onde(get_parent(), global_position + Vector3.UP * 0.4, _eclat(), 30.0, 0.8)
	Bruits.jouer(self, "sonnette", milieu(), 0.35, 8.0)
	_trembler(0.6)
	dire(ACTES[heure][i % 3])
	if arene_soleil() and arene_soleil().has_method("tableau"):
		arene_soleil().call("tableau", i)


## Reprendre le combat au début d'une phase déjà atteinte
func reprendre_a(ph: int) -> void:
	pv = pv_max * (1.0 - PART * ph)
	_changer(ph * 3)
	_passage_t = 0.0


func dire(t: String) -> void:
	if magie:
		magie.arene.message(t, _eclat())


func _reveil() -> void:
	super()
	tempo = PHASES[0].tempo
	dire(ACTES[0][0])


func _cri_boss(h: float) -> void:
	if is_inside_tree():
		Bruits.jouer(self, "sonnette", milieu(), 0.8 * h, 6.0)


# ---------------------------------------------------------------- il voit partir tes coups

func _peut_repondre() -> bool:
	return etat == "combat" and _passage_t <= 0.0 and _ouvert_t <= 0.0 and _contre_t <= 0.0 and not _absent and not action in ["zenith", "mirages", "comete", "traque", "rue"]


func _surveiller(dt: float) -> void:
	_garde_t = maxf(_garde_t - dt, 0.0)
	_esquive_ = maxf(_esquive_ - dt, 0.0)
	_esquive_r -= dt
	_renvoi_r -= dt
	_riposte_r -= dt
	_ouvert_t = maxf(_ouvert_t - dt, 0.0)
	_contre_t = maxf(_contre_t - dt, 0.0)
	_retour_r -= dt
	_dash_vu = 0.0 if joueur is Heros and (joueur as Heros).intouchable() else _dash_vu + dt
	if _avale_t > 0.0:
		_avale_t -= dt
		if _avale_t <= 0.0:
			_rendre()
	var c := _combat()
	if c == null or etat != "combat":
		return
	# il reprend des forces à chaque coup qu'il te met
	if _pv_vu >= 0.0 and c.pv < _pv_vu - 0.5 and c._sans_coup < 0.05 and heros_vivant():
		_reprendre()
	_pv_vu = c.pv
	var loin := (joueur.global_position - global_position).slide(Vector3.UP).length()
	var arme_part := c._coup_t > _coup_vu + 0.01
	_coup_vu = c._coup_t
	var art: String = (joueur as Heros)._art if joueur is Heros else ""
	if art != "" and _art_vu == "":
		arme_part = true
	_art_vu = art
	var sort_part := _incante_vu > 0.0 and c.incante <= 0.0 and c.charge < 0.0 and c._dernier_t > 4.8
	_incante_vu = maxf(c.incante, 0.1 if c.charge >= 0.0 else 0.0)
	if not _peut_repondre():
		return
	if arme_part:
		var tire: bool = c.arme().genre in ["tir", "obus", "arc"]
		if tire or loin < 11.0:
			var x := randf()
			if x < 0.24 + 0.04 * heure and (action == "" or randf() < 0.4):
				_garde_t = 0.5
			elif x < 0.46 + 0.07 * heure and _esquive_r <= 0.0 and _elan_d.is_empty():
				_esquiver()
	elif sort_part:
		if _renvoi_r <= 0.0 and randf() < 0.36 + 0.07 * heure:
			_avaler(c.recette().couleur)
		elif randf() < 0.3 and _elan_d.is_empty():
			_esquiver()


func heros_vivant() -> bool:
	return not (joueur is Heros and (joueur as Heros)._tapis_t > 0.0)


func _reprendre() -> void:
	var haut := pv_max * (1.0 - PART * heure)
	var gain := minf(pv_max * SOIN * (1.0 + 0.5 * int(Qualite.o.difficulte) / 3.0), haut - pv)
	if gain <= 0.0:
		return
	pv += gain
	soins += gain
	Vfx.nombre(get_parent(), milieu() + Vector3.UP * 2.0, gain, Color(1.0, 0.9, 0.35))
	Vfx.onde(get_parent(), milieu(), Color(1.0, 0.9, 0.4), 3.0, 0.3)


## Il pare d'un revers de canne ; au contact, il riposte aussitôt (annoncé, et ça se pare)
func _parer_coup() -> void:
	pares += 1
	_coup = 0.1
	var v := (joueur.global_position + Vector3.UP - milieu()).normalized()
	var p := milieu() + v * _rayon()
	Vfx.gerbe(get_parent(), p, "etincelles", 14, 0.9)
	Vfx.onde(get_parent(), p, _eclat(), 2.4, 0.2, v)
	Bruits.jouer(self, "metal", p, 1.3, 3.0)
	if action == "" and _riposte_r <= 0.0 and (joueur.global_position - global_position).slide(Vector3.UP).length() < 9.0:
		_riposte_r = 2.4
		suite = ["riposte"]
		_attente = 0.0


func _esquiver() -> void:
	_esquive_r = 1.6 - 0.2 * heure
	_esquive_ = 0.34
	var v := (joueur.global_position - global_position).slide(Vector3.UP).normalized()
	var d := (v.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0) - v * 0.35).normalized()
	var de := milieu()
	elan(global_position + d * 7.0, 0.24)
	Vfx.gerbe(get_parent(), de, "magie", 24, _g * 0.7, _eclat())
	Bruits.jouer(self, "dash", de, 1.4, 2.0)


func esquiver(_dir_: Vector3) -> void:
	pass                                     # il se débrouille : voir _surveiller


## Il lève un disque noir : tout ce qui le touche pendant un instant est avalé
func _avaler(c: Color) -> void:
	_renvoi_r = [8.0, 6.5, 5.5, 5.0, 4.0][heure]
	_avale_t = 1.15
	_avale_n = 0
	_avale_c = c
	_disque.visible = true
	(_disque.material_override as ShaderMaterial).set_shader_parameter("teinte", c)
	Bruits.jouer(self, "charge", milieu(), 1.2, 3.0)


## … puis il le rend, plus fort
func _rendre() -> void:
	_disque.visible = false
	if _avale_n == 0 or mort or _absent:
		return
	renvois += 1
	var p := milieu() + (joueur.global_position - global_position).slide(Vector3.UP).normalized() * (_rayon() + 0.6)
	_lancer_renvoi(p, 19.0 * sqrt(tempo), 1.25 + 0.1 * heure, 0)
	dire(["« Je vous le rends. »", "« Vous avez perdu ceci. »", "« Reprenez. J'ai arrangé deux ou trois choses. »"][randi() % 3])


func _lancer_renvoi(p: Vector3, vit: float, k: float, echanges: int) -> void:
	var m := Node3D.new()
	for x in [[1.9, _avale_c, 1.0], [1.15, Color(1, 1, 1), 1.0]]:
		var mi := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = x[0] * 0.5
		s.height = x[0]
		s.radial_segments = 16
		s.rings = 8
		mi.mesh = s
		mi.material_override = Vfx.mat_lumiere(x[1], 0.55 if x[0] > 1.5 else 1.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.add_child(mi)
	var t := Danger.tir(get_parent(), p, (joueur.global_position + Vector3.UP * 0.9 - p).normalized() * vit, _degats * k, joueur, _avale_c, {"rayon": 0.95, "taille": 0.9, "vie": 5.0, "guide": 2.2, "modele": m, "tourne": 0.0, "force": 12.0})
	t.set_meta("echanges", echanges)
	Bruits.jouer(self, "tir", p, 0.7, 6.0)
	Vfx.onde(get_parent(), p, _avale_c, 5.0, 0.3)


## Le héros lui a renvoyé son renvoi : il le reprend au vol, plus vite… jusqu'à ce que l'un des deux craque
func rejouer(t: Danger.Tir) -> bool:
	if not t.has_meta("echanges"):
		return false
	var n := int(t.get_meta("echanges")) + 1
	if n <= 1 + heure and _peut_repondre():
		corps.coup(n % 3, 0.4)
		_lancer_renvoi(t.global_position, t.v.length() * 0.9, t.degats / _degats * 1.12, n)
	else:
		Vfx.boule(get_parent(), milieu(), t.couleur, 5.0, 0.4)
		ouvrir(1.7)
		se_blesser(0.004)
	t._finir()
	return true


## Déséquilibré : un court instant sans parade ni esquive, où il encaisse davantage. Ce n'est pas de la fatigue, c'est ta réussite.
func ouvrir(d: float) -> void:
	_ouvert_t = d
	_seau = 0.0
	_garde_t = 0.0
	suite.clear()
	action = "ouvert"
	_at = 0.0
	_ad = d * tempo
	_marques.clear()
	_elan_d = []
	corps.touche(30.0)
	Vfx.onde(get_parent(), milieu(), Color(1.0, 0.85, 0.45), 7.0, 0.35)
	Vfx.gerbe(get_parent(), milieu(), "etincelles", 60, 2.0)
	Bruits.jouer(self, "metal", milieu(), 0.6, 8.0)
	if magie:
		magie.arene.hitstop(0.14)
		magie.arene.message("OUVERT !", Color(1.0, 0.82, 0.35))


func briser() -> void:
	garde = 0
	_balayer_menaces()
	ouvrir(1.8)


## Un de ses coups se retourne contre lui : ça ne passe pas par le compte-gouttes, c'est ta réussite
func se_blesser(part: float) -> void:
	if mort or etat != "combat" or _passage_t > 0.0:
		return
	esquives += 1
	pv = maxf(pv - pv_max * part, 1.0)
	_coup = 0.2
	Vfx.nombre(get_parent(), milieu() + Vector3.UP * 2.0, pv_max * part, Color(1.0, 0.75, 0.3))
	Vfx.onde(get_parent(), milieu(), OR, 4.5, 0.25)
	Vfx.gerbe(get_parent(), milieu(), "etincelles", 24, 1.4)
	Bruits.jouer(self, "metal", milieu(), 1.6, 4.0)
	_voir_l_heure()


## Esquivé de justesse : la lumière le traverse, lui
func esquivee(h: Node3D, p: Vector3) -> void:
	if h != joueur or _dash_vu > 0.5 or _retour_r > 0.0 or (h.global_position - p).slide(Vector3.UP).length() > 16.0:
		return
	_retour_r = 0.3
	if magie:
		magie.faisceau(h.global_position + Vector3.UP, milieu(), 0.35, OR, 0.3)
	se_blesser(RETOUR * (1.0 if _contre_t > 0.0 else 0.5))


## Un grand coup laisse à peine debout ; en Cauchemar, il tue. Le reste fait très mal aussi.
func frapper(k: float, d: Vector3) -> void:
	var avant := _degats
	var c := _combat()
	if joueur is Heros and (joueur as Heros).intouchable():      # il est passé au travers, sur l'élan
		_dash_vu = 0.0
		esquivee(joueur, joueur.global_position)
		return
	if c:
		var dif := clampi(int(Qualite.o.difficulte), 0, 3)
		var part: float = [0.55, 0.88, 0.97, 1.08][dif] if k >= 1.1 else [0.18, 0.3, 0.4, 0.5][dif]
		_degats = maxf(_degats, (c.pv_max * part + c.bouclier_pv) / k / (0.85 if c.a("batisseur") else 1.0))
	super(k, d)
	_degats = avant


# ---------------------------------------------------------------- choisir

const SUITES := [
	# l'aube : le cadran
	[["triple"], ["fente", "fente"], ["rais"], ["lames", "fente"], ["couronne"], ["fente", "triple"]],
	[["derriere", "triple"], ["petits", "fente"], ["lames", "fente"], ["saut", "couronne"], ["effondre", "fente"], ["rais", "derriere"]],
	[["petits", "fente", "fente"], ["horloge", "fente"], ["triple", "couronne"], ["lames", "derriere"], ["comete"], ["saut", "triple"]],
	# midi : l'Avenue, les toits, les galeries
	[["roulent", "fente"], ["rue", "derriere"], ["fente", "fente", "fente"], ["petits", "derriere"], ["lames", "roulent"], ["comete", "triple"]],
	[["effondre", "fente"], ["toits", "derriere"], ["lames", "lames"], ["comete", "saut"], ["petits", "fente"], ["effondre", "derriere", "triple"]],
	[["roulent", "roulent"], ["rue", "fente", "fente"], ["toits", "rue"], ["derriere", "triple", "fente"], ["astre", "fente"], ["petits", "roulent"]],
	# le soir : l'archipel, la chambre, le tapis roulant
	[["mirages"], ["derriere", "derriere", "triple"], ["damier", "fente"], ["lames", "saut"], ["comete", "fente"], ["petits", "couronne"]],
	[["damier", "damier"], ["astre", "saut"], ["mirages", "triple"], ["pluie", "derriere"], ["fente", "fente", "fente"], ["spirale"]],
	[["ombres", "triple", "fente"], ["comete", "derriere"], ["petits", "derriere", "triple"], ["spirale", "fente"], ["saut", "saut", "couronne"]],
	# la nuit : la Tour, son sommet, le ciel à l'envers
	[["effondre", "lames"], ["petits", "derriere"], ["comete", "comete"], ["lames", "fente"], ["effondre", "derriere", "derriere"], ["spirale"]],
	[["ombres", "mirages"], ["horloge", "derriere", "triple"], ["rais", "rais", "fente"], ["effondre", "triple"], ["spirale", "couronne"], ["fente", "derriere", "fente", "derriere"]],
	[["astre", "derriere"], ["spirale", "saut"], ["comete", "comete"], ["mirages", "fente"], ["damier", "derriere", "triple"], ["lames", "lames"]],
	# minuit
	[["damier", "damier", "triple"], ["derriere", "triple", "derriere", "couronne"], ["comete", "saut", "saut"], ["petits", "fente", "fente", "fente"], ["ombres", "derriere", "derriere", "triple"]],
	[["astre", "astre"], ["effondre", "effondre", "fente"], ["mirages", "mirages"], ["spirale", "derriere", "triple"], ["comete", "derriere", "fente"], ["pluie", "fente", "fente"]],
	[["triple", "triple", "fente"], ["derriere", "triple", "derriere", "triple"], ["fente", "fente", "derriere", "fente", "couronne"], ["mirages", "triple"], ["rais", "rais", "saut", "triple"], ["comete", "derriere", "derriere"]],
]


func _choix(plat: float) -> Array:
	_depuis_contre += 1
	if _depuis_contre >= 7:                   # de temps en temps, c'est à lui d'avoir peur de ses coups
		_depuis_contre = 0
		return [["contrejour", "traque"][randi() % 2] if acte > 0 else "contrejour"]
	if acte in [5, 10] and _depuis >= 4:      # midi pile
		_depuis = 0
		return ["zenith", "saut"]
	var l: Array = SUITES[acte]
	if plat > 15.0:
		l = l.filter(func(x: Array) -> bool: return x[0] != "triple" and x[0] != "couronne")
	var c := l.filter(func(x: Array) -> bool: return x[0] != _derniere)
	return ((c if not c.is_empty() else l)[randi() % maxi(c.size(), 1)] as Array).duplicate()


func _pause() -> float:
	return ([randf_range(0.4, 0.7), randf_range(0.3, 0.55), randf_range(0.22, 0.45), randf_range(0.14, 0.32), randf_range(0.05, 0.2)][heure] as float)


func _distance() -> float:
	return 2.5 * _g


## Il marche sur ce qui est là ; au-dessus du vide, il marche quand même
func _appui(p: Vector3, dt: float) -> float:
	var s := Danger.sol(p.x, p.z)
	var but := s
	if s < maison.y - 40.0:
		but = clampf(joueur.global_position.y if joueur else maison.y, maison.y - 6.0, maison.y + (34.0 if acte in [3, 4, 5, 9] else 14.0))
	if not _y_su or dt > 5.0:
		_y = but
		_y_su = true
	_y = lerpf(_y, but, 1.0 - exp(-dt * 7.0))
	return _y


func _deplacer(dt: float) -> void:
	_surveiller(dt)
	_passage_t = maxf(_passage_t - dt, 0.0)
	_seau = maxf(_seau - pv_max / DUREE * dt, 0.0)
	_perche = lerpf(_perche, _perche_but, 1.0 - exp(-dt * 5.0))
	super(dt)
	global_position.y += _perche
	_teindre_face(_face, dt)
	_face.set_shader_parameter("coup", minf(_coup * 5.0, 1.0))
	_lumiere.light_color = _lumiere.light_color.lerp(_eclat(), minf(dt * 2.0, 1.0))
	_lumiere.light_energy = lerpf(_lumiere.light_energy, 14.0 if action == "zenith" or _contre_t > 0.0 else (3.0 if heure == 4 else 5.0), minf(dt * 3.0, 1.0))
	if _disque.visible:
		var v := (joueur.global_position - global_position).slide(Vector3.UP).normalized()
		_disque.global_position = milieu() + v * (_rayon() + 0.5)
		_disque.scale = Vector3.ONE * (1.1 + 0.12 * sin(_t * 20.0)) * _g * 0.6
	for i in _petits.size():
		var p := _petits[i]
		if is_instance_valid(p) and p.visible:
			var a := _t * 2.2 + i * TAU / _petits.size()
			p.global_position = global_position + Vector3(cos(a) * 3.4, 3.0 + sin(_t * 3.0 + i) * 0.4, sin(a) * 3.4)
	for d in _doubles:
		var a: Acteur = d[0]
		if a.visible:
			d[2] = (d[2] as Vector3).lerp(d[5], 1.0 - exp(-dt * float(d[6])))
			a.global_position = d[2]
			a.vivre(dt, Vector3.ZERO, d[3], true)
			_teindre_face(d[1], dt)


func _teindre_face(m: ShaderMaterial, dt: float) -> void:
	var e = m.get_shader_parameter("eclipse")
	m.set_shader_parameter("eclipse", move_toward(float(e) if e != null else 0.0, 1.0 if heure == 4 else 0.0, dt * 0.7))
	m.set_shader_parameter("teinte", _eclat())


# ---------------------------------------------------------------- ses coups à lui

func _a_ouvert(_dt: float, _vers: Vector3, _plat: float) -> void:
	pass


## Il a paré : la réponse part aussitôt
func _a_riposte(_dt: float, vers: Vector3, _plat: float) -> void:
	if _passe(0.0):
		_ad = 0.75
		_dir = vers
		lame(1, 0.5, 1.9 * _g + 2.0, 1.0)


## Le morceau de sol où tu te tiens s'en va ; puis le suivant
func _a_effondre(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	if _passe(0.0):
		_ad = 3.4
		corps.art("seisme", 1.3 / tempo, "lame")
	for i in 3:
		if _passe(0.35 + 0.95 * i):
			var a := arene_soleil()
			if a and a.has_method("effondrer_sous"):
				a.call("effondrer_sous", joueur.global_position, 1.15 / tempo)
			_trembler(0.5, joueur.global_position)
			cercle(joueur.global_position, 2.6, 1.1, 0.9, _tombe)


## Douze coups qui font le tour du cadran, puis l'heure sonne au milieu
func _a_horloge(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	if _passe(0.0):
		_ad = 3.6
		corps.art("titan", 1.6 / tempo, "lame")
		set_meta("a", atan2(joueur.global_position.x - maison.x, -(joueur.global_position.z - maison.z)) - PI * 0.6)
		set_meta("r", clampf((joueur.global_position - maison).slide(Vector3.UP).length(), 7.0, 22.0))
	for i in 12:
		if _passe(0.1 + 0.17 * i):
			var an := float(get_meta("a")) + i * TAU / 12.0
			var r := float(get_meta("r"))
			cercle(maison + Vector3(sin(an), 0, -cos(an)) * r, 3.4, 0.95, 0.95, _tombe)
			if i % 3 == 0:
				Bruits.jouer(self, "sonnette", milieu(), 0.9 + 0.05 * i, 0.0)
	if _passe(2.2):
		cercle(joueur.global_position, 4.5, 1.0, 1.15, _souffle.bind(4.5))


## Un morceau sur deux, puis les autres
func _a_damier(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	if _passe(0.0):
		_ad = 3.1
		corps.art("titan", 1.5 / tempo, "lame")
	for w in 2:
		if _passe(0.1 + 1.25 * w):
			var l: Array = arene_soleil().call("places") if arene_soleil() and arene_soleil().has_method("places") else []
			for i in l.size():
				if i % 2 == w:
					cercle(l[i][0], minf(float(l[i][1]) * 0.86, 6.0), 1.15, 1.0, _tombe)
			var ou: Vector3 = joueur.global_position
			cercle(ou, 2.2, 1.15, 0.9, _tombe)


## Il devient lumière et traverse l'arène de part en part
func _a_comete(_dt: float, _vers: Vector3, _plat: float) -> void:
	var n := 3 if heure < 4 else 4
	if _passe(0.0):
		_ad = 0.4 + 1.05 * n
		disparaitre()
	for i in n:
		if _passe(0.3 + 1.05 * i):
			var a := randf() * TAU
			var h := joueur.global_position
			h.y = maison.y
			var d := Vector3(cos(a), 0, sin(a))
			var dep := h - d * 34.0
			couloir(dep, d, 68.0, 1.9, 0.8, 1.2, func(_p: Vector3) -> void:
				var y := Vector3.UP * (joueur.global_position.y - maison.y + 1.6)
				if magie:
					magie.faisceau(dep + y, dep + d * 68.0 + y, 1.5, _eclat(), 0.45)
				Vfx.boule(get_parent(), h + y, _eclat(), 4.0, 0.3)
				Bruits.jouer(self, "laser", h, 0.7, 5.0)
				_trembler(0.5, h))
	if _passe(0.35 + 1.05 * n):
		reparaitre(joueur.global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 9.0)


## Un soleil entier tombe du ciel. Longtemps annoncé ; il emporte le sol avec lui.
func _a_astre(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	if _passe(0.0):
		_ad = 3.4
		corps.art("titan", 2.6 / tempo, "lame")
		var ou := joueur.global_position
		var delai := 2.5 / tempo
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 38.0
		m.mesh = q
		m.material_override = _face
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		get_parent().add_child(m)
		m.global_position = ou + Vector3(-30, 110, -50)
		var tw := m.create_tween()
		tw.tween_property(m, "global_position", ou + Vector3.UP * 4.0, delai).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(m.queue_free)
		Bruits.jouer(self, "charge", ou, 0.4, 8.0)
		cercle(ou, 9.0, 2.5, 1.6, func(p: Vector3) -> void:
			Vfx.boule(get_parent(), p + Vector3.UP * 2.0, _eclat(), 11.0, 0.6)
			Vfx.onde(get_parent(), p + Vector3.UP, _eclat(), 24.0, 0.7)
			Bruits.jouer(self, "boum", p, 0.5, 9.0)
			_trembler(1.0, p)
			onde(p, 0.8, 15.0)
			if arene_soleil() and arene_soleil().has_method("effondrer_sous"):
				arene_soleil().call("effondrer_sous", p, 0.7))


## Des bras de petits astres qui tournent : on passe entre
func _a_spirale(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	var n := 22
	if _passe(0.0):
		_ad = 0.7 + 0.16 * n + 0.4
		corps.art("tourbillon", 1.4 / tempo, "lame")
		set_meta("s", [-1.0, 1.0][randi() % 2])
		Bruits.jouer(self, "charge", milieu(), 1.0, 2.0)
	for i in n:
		if _passe(0.7 + 0.16 * i):
			for q in 3 + int(heure == 4):
				var a := i * 0.2 * float(get_meta("s")) + q * TAU / (3.0 + float(heure == 4))
				var d := Vector3(cos(a), 0, sin(a))
				var p := global_position + d * (_rayon() + 0.4)
				p.y = joueur.global_position.y + 0.9
				Danger.tir(get_parent(), p, d * 12.5 * tempo, _degats * 0.55, joueur, _eclat(), {"rayon": 0.5, "taille": 0.42, "vie": 3.4, "trainee": false, "force": 6.0})
			if i % 3 == 0:
				Bruits.jouer(self, "tir", milieu(), 1.5, -6.0)


## Quatre messieurs. Un seul a une ombre et de la lumière ; le toucher les efface tous.
func _a_mirages(_dt: float, _vers: Vector3, _plat: float) -> void:
	if _passe(0.0):
		_ad = 4.6
		disparaitre()
		_creer_doubles()
	if _passe(0.45):
		var a0 := randf() * TAU
		var c := joueur.global_position
		var vrai := randi() % 4
		var j := 0
		for i in 4:
			var a := a0 + i * TAU / 4.0
			var p := c + Vector3(cos(a), 0, sin(a)) * 12.0
			p = maison + (p - maison).slide(Vector3.UP).limit_length(rayon_arene - 4.0) + Vector3.UP * (c.y - maison.y)
			if i == vrai:
				reparaitre(p)
				_dir = (c - p).slide(Vector3.UP).normalized()
			else:
				_montrer_double(j, p, atan2(c.x - p.x, c.z - p.z))
				j += 1
	if _passe(0.5):
		dire(["« Lequel ? »", "« Ici. »", "« Non, ici. »"][randi() % 3])
	for v in 2:
		for i in 4:
			if _passe(1.0 + v * 1.7 + i * 0.3):
				var de := global_position
				var d: Array = []
				if i < 3 and i < _doubles.size():
					d = _doubles[i]
					if not (d[0] as Acteur).visible:
						continue
					de = d[2]
				var dd := (joueur.global_position - de).slide(Vector3.UP).normalized()
				var b := maison + (de + dd * 22.0 - maison).slide(Vector3.UP).limit_length(rayon_arene - 4.0)
				b.y = de.y
				var act: Acteur = d[0] if not d.is_empty() else corps
				act.art("percee", 0.9 / tempo, "lame")
				if d.is_empty():
					_dir = dd
				else:
					d[3] = atan2(dd.x, dd.z)
				couloir(de, dd, 22.0, 1.5, 0.75, 1.0, func(_p: Vector3) -> void:
					if d.is_empty():
						elan(b, 0.14)
					elif (d[0] as Acteur).visible:
						d[5] = b
						d[6] = 16.0
					if magie:
						magie.faisceau(de + Vector3.UP * _g, b + Vector3.UP * _g, 0.3, _eclat(), 0.3)
					Bruits.jouer(self, "dash", de, 0.9, 3.0))
	if _passe(4.5):
		_dissiper()


func _creer_doubles() -> void:
	while _doubles.size() < 3:
		var a := Acteur.new()
		get_parent().add_child(a)
		a.installer(_tenue())
		a.scale = Vector3.ONE * _g
		_doubles.append([a, _vetir(a), Vector3.ZERO, 0.0, "", Vector3.ZERO, 16.0])
		a.visible = false


func _montrer_double(i: int, p: Vector3, cap: float) -> void:
	var d: Array = _doubles[i]
	d[2] = p
	d[5] = p
	d[3] = cap
	(d[0] as Acteur).visible = true
	(d[0] as Acteur).global_position = p
	Vfx.gerbe(get_parent(), p + Vector3.UP * _g, "magie", 24, _g, _eclat())


## Les reflets s'effacent (il a été touché, ou il s'est lassé)
func _dissiper() -> void:
	var un := false
	for d in _doubles:
		var a: Acteur = d[0]
		if is_instance_valid(a) and a.visible:
			un = true
			a.visible = false
			Vfx.gerbe(get_parent(), a.global_position + Vector3.UP * _g, "magie", 40, _g, _eclat())
	if un and action == "mirages" and _at > 0.6:
		_balayer_menaces()
		_ad = minf(_ad, _at + 0.5)


## Des rayons dessinés par terre, en étoile autour de lui ; trois vagues décalées
func _a_rais(_dt: float, vers: Vector3, _plat: float) -> void:
	if _passe(0.0):
		_ad = 2.6
		_dir = vers
		corps.art("seisme", 1.5 / tempo, "lame")
		set_meta("a", atan2(vers.z, vers.x))
	for i in 3:
		if _passe(0.05 + 0.62 * i):
			var o := global_position
			for q in 8:
				var a := float(get_meta("a")) + (q + (0.5 if i % 2 else 0.0)) * TAU / 8.0
				var d := Vector3(cos(a), 0, sin(a))
				couloir(o, d, rayon_arene * 1.7, 0.95, 0.85, 0.95, func(_p: Vector3) -> void:
					if magie:
						magie.faisceau(o + Vector3.UP * 0.7, o + d * rayon_arene * 1.5 + Vector3.UP * 0.7, 0.45, _eclat(), 0.3)
					Bruits.jouer(self, "laser", o, 1.2, 0.0))


## De petits soleils se lèvent autour de lui, puis partent un à un vers toi
func _a_petits(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	var n: int = [4, 5, 6, 7, 8][heure]
	if _passe(0.0):
		_ad = 1.0 + 0.36 * n
		_ranger_petits()
		corps.art("tourbillon", 1.2 / tempo, "lame")
		for i in n:
			var p := Node3D.new()
			var mi := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2.ONE * 1.9
			mi.mesh = q
			mi.material_override = _face
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			p.add_child(mi)
			get_parent().add_child(p)
			_petits.append(p)
	for i in n:
		if _passe(0.7 + 0.36 * i) and i < _petits.size() and is_instance_valid(_petits[i]):
			var p := _petits[i].global_position
			_petits[i].queue_free()
			var m := Node3D.new()
			var mi := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2.ONE * 1.9
			mi.mesh = q
			mi.material_override = _face
			m.add_child(mi)
			Danger.tir(get_parent(), p, (joueur.global_position + Vector3.UP * 0.9 - p).normalized() * 17.0 * sqrt(tempo), _degats * 0.7, joueur, _eclat(), {"rayon": 0.6, "taille": 0.4, "vie": 3.0, "guide": 1.1, "modele": m, "tourne": 0.0, "force": 7.0})
			Bruits.jouer(self, "dash", p, 1.6, 0.0)


func _ranger_petits() -> void:
	for p in _petits:
		if is_instance_valid(p):
			p.queue_free()
	_petits.clear()


func _lacher_orbes() -> void:
	super()
	_ranger_petits()


## Midi : il monte au-dessus du cadran et tout brûle, sauf l'ombre des colonnes
func _a_zenith(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	var a := arene_soleil()
	if _passe(0.0):
		_ad = 5.4
		if a and not acte in ArenaSoleil.AVENUE:
			a.call("lever_colonnes", 4)
		disparaitre()
	if _passe(0.5):
		reparaitre(maison)
		_perche_but = 6.0
		corps.art("titan", 4.6 / tempo, "lame")
		dire("SOUS UN TOIT !" if acte in ArenaSoleil.AVENUE else "À L'OMBRE !")
	if _passe(1.1):
		var f := Coups.Fournaise.new()
		f.rayon = 36.0
		f.abris = a.call("colonnes") if a else []
		if a and acte in ArenaSoleil.AVENUE:
			f.rayon = 48.0
			f.toits = a.a_l_ombre
		_mettre(f, maison, 2.6, 2.6, func(p: Vector3) -> void:
			Vfx.onde(get_parent(), p + Vector3.UP * 0.5, Color(1.0, 0.95, 0.8), rayon_arene, 0.4)
			Vfx.flash(get_parent(), p + Vector3.UP * 8.0, Color(1.0, 0.93, 0.75), 30.0, 70.0, 0.7)
			Bruits.jouer(self, "boum", p, 0.6, 9.0)
			_trembler(1.0, p)
			if magie:
				magie.arene.flash_ecran(0.55))
	if _passe(4.5):
		_perche_but = 0.0
		if a:
			a.call("coucher_colonnes")


## À contre-jour : on ne peut plus le toucher ; ses coups pleuvent, et chacun de ceux qu'on esquive de justesse le blesse, lui
func _a_contrejour(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	var n := 7 + heure
	if _passe(0.0):
		_ad = 1.6 + 0.95 * n
		_contre_t = _ad / tempo
		corps.art("titan", 1.4 / tempo, "lame")
		Vfx.onde(get_parent(), milieu(), OR, 14.0, 0.6)
		Bruits.jouer(self, "sonnette", milieu(), 0.6, 6.0)
		if magie:
			magie.arene.message("À CONTRE-JOUR : ESQUIVE, ses coups se retournent contre lui", OR)
	for i in n:
		if _passe(1.1 + 0.95 * i):
			var h := joueur.global_position
			if i % 3 == 2:
				cercle(h, 4.2, 0.85, 1.0, _tombe)
			else:
				var a := randf() * TAU
				var d := Vector3(cos(a), 0, sin(a))
				_elan_d = []
				reparaitre(h - d * 9.0)
				d = (h - global_position).slide(Vector3.UP).normalized()
				_dir = d
				corps.art("percee", 0.85 / 0.3 / tempo, "lame")
				var de := global_position
				couloir(de, d, 20.0, 1.9, 0.85, 1.0, func(q: Vector3) -> void:
					elan(de + (q - de).slide(Vector3.UP) + d * 18.0, 0.12)
					if magie:
						magie.faisceau(q + Vector3.UP * _g, q + d * 18.0 + Vector3.UP * _g, 0.4, OR, 0.3)
					Bruits.jouer(self, "dash", q, 0.9, 4.0))


## Il s'arrête, et lâche des soleils noirs qui te suivent : fais-les passer par lui
func _a_traque(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	var n := 3 + heure / 2
	if _passe(0.0):
		_ad = 7.5 * tempo
		_noirs.clear()
		corps.art("titan", 2.0 / tempo, "lame")
		if magie:
			magie.arene.message("SOLEILS NOIRS : ils te suivent. Ramène-les-lui", Color(0.8, 0.65, 1.0))
	for i in n:
		if _passe((0.5 + 0.55 * i) * tempo):
			var a := i * TAU / n + 0.6
			var p := milieu() + Vector3(cos(a), 0.35, sin(a)) * (_rayon() + 1.2)
			var m := Node3D.new()
			for x in [[1.0, Color(0.02, 0.01, 0.04), 1.0], [1.45, Color(0.55, 0.3, 1.0), 0.35]]:
				var mi := MeshInstance3D.new()
				var s := SphereMesh.new()
				s.radius = x[0]
				s.height = x[0] * 2.0
				mi.mesh = s
				mi.material_override = Vfx.mat_lumiere(x[1], x[2])
				if x[2] == 1.0:
					var noir := StandardMaterial3D.new()
					noir.albedo_color = x[1]
					noir.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					mi.material_override = noir
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				m.add_child(mi)
			var t := Danger.tir(get_parent(), p, Vector3(cos(a), 0.2, sin(a)) * (8.0 + 0.7 * heure), _degats * 0.9, joueur, Color(0.55, 0.3, 1.0), {"rayon": 1.0, "taille": 0.7, "vie": 7.0, "guide": 3.4, "tenace": true, "modele": m, "tourne": 0.0, "force": 9.0})
			_noirs.append([t, _t])
			Bruits.jouer(self, "charge", p, 0.6, 3.0)
	for x in _noirs.duplicate():
		if not is_instance_valid(x[0]) or (x[0] as Node).is_queued_for_deletion():
			_noirs.erase(x)
		elif _t - float(x[1]) > 0.9 and ((x[0] as Node3D).global_position - milieu()).length() < _rayon() + 2.5:
			_noirs.erase(x)
			Vfx.boule(get_parent(), milieu(), Color(0.6, 0.35, 1.0), 6.0, 0.4)
			(x[0] as Danger.Tir)._finir()
			corps.touche(20.0)
			se_blesser(0.0035)
			if action != "traque":           # il vient de changer d'heure
				return


## Des soleils roulent dans la rue, deux files sur trois
func _a_roulent(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	if _passe(0.0):
		_ad = 3.6
		corps.art("seisme", 1.4 / tempo, "lame")
	for i in 3:
		if _passe(0.2 + 0.95 * i):
			var libre := randi() % 3
			for f in 3:
				if f != libre:
					var p := Vector3(maison.x + (f - 1) * 6.4, joueur.global_position.y, joueur.global_position.z - 46.0)
					roule(p, Vector3.BACK, _astre_qui_roule(), 2.9, 2.9, 30.0, 0.75, 1.1)


func _astre_qui_roule() -> Node3D:
	var n := Node3D.new()
	var c := Node3D.new()
	n.add_child(c)
	for x in [[_boule(2.5), Color(1.0, 0.62, 0.2), 1.0], [_boule(3.0), Color(1.0, 0.4, 0.1), 0.3]]:
		var mi := MeshInstance3D.new()
		mi.mesh = x[0]
		mi.material_override = Vfx.mat_lumiere(x[1], x[2])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.add_child(mi)
	for k in 8:                                # ses rayons : c'est eux qu'on voit tourner
		var a := k * TAU / 8.0
		var mi := MeshInstance3D.new()
		mi.mesh = Reveil._boite(0.5, 1.1, 0.5)
		mi.material_override = Reveil._metal(Color(1.0, 0.74, 0.28), 0.6, 0.25)
		mi.position = Vector3(0, cos(a), sin(a)) * 2.75
		mi.rotation.x = a
		c.add_child(mi)
	return n


static func _boule(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	return s


## Toute la chaussée brûle : il faut être sur un toit, sous une arcade, ou très haut
func _a_rue(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	if _passe(0.0):
		_ad = 2.9
		corps.art("titan", 2.0 / tempo, "lame")
		dire("SORS DE LA RUE !")
		var n := Coups.Couloir.new()
		n.d = Vector3.BACK
		n.longueur = 110.0
		n.large = 10.2
		n.haut = 4.2
		var p := Vector3(maison.x, maison.y, joueur.global_position.z - 70.0)
		_mettre(n, p, 2.2, 1.3, func(q: Vector3) -> void:
			if magie:
				for x in [-6.0, 0.0, 6.0]:
					magie.faisceau(q + Vector3(x, 1.0, 0), q + Vector3(x, 1.0, 110.0), 2.2, _eclat(), 0.5)
			Bruits.jouer(self, "boum", joueur.global_position, 0.6, 8.0)
			_trembler(0.9, joueur.global_position))


## Puis ce sont les toits
func _a_toits(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	if _passe(0.0):
		_ad = 2.6
		corps.art("titan", 1.6 / tempo, "lame")
		if arene_soleil():
			var l: Array = (arene_soleil().sol_ as Morceaux).solides().filter(func(m: Morceaux.Morceau) -> bool: return m.genre == "immeuble" and (m.n.global_position - joueur.global_position).length() < 48.0)
			l.sort_custom(func(a: Morceaux.Morceau, b: Morceaux.Morceau) -> bool: return a.n.global_position.distance_squared_to(joueur.global_position) < b.n.global_position.distance_squared_to(joueur.global_position))
			for i in l.size():
				if acte != 4 or i % 2 == 0:       # sans la rue dessous, un toit sur deux
					cercle((l[i] as Morceaux.Morceau).n.global_position, 9.0, 1.7, 1.1, _souffle.bind(9.0))


## Le soir : trois longues ombres partent de lui et tournent ; il continue à se battre au milieu
func _a_ombres(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	if _passe(0.0):
		_ad = 1.5
		corps.art("tourbillon", 1.4 / tempo, "lame")
		var n := balai(global_position, [15.0, 15.0, 15.0] if heure == 2 else [17.0, 17.0, 17.0, 17.0], (0.95 if heure == 2 else 0.8) * [-1.0, 1.0][randi() % 2], 7.0, 1.4, 0.75, _ombre)
		n.suit = true


static func _ombre(l: float) -> Node3D:
	var n := Node3D.new()
	for x in [[Vector3(l - 2.0, 0.16, 1.1), Color(0.03, 0.02, 0.06), false], [Vector3(l - 2.0, 0.24, 0.12), Color(1.0, 0.5, 0.15), true]]:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = x[0]
		mi.mesh = b
		mi.position.x = 2.0 + b.size.x * 0.5
		if x[2]:
			mi.position.z = 0.55
			var d := mi.duplicate() as MeshInstance3D
			d.position.z = -0.55
			d.material_override = Vfx.mat_lumiere(x[1], 1.0)
			n.add_child(d)
			mi.material_override = Vfx.mat_lumiere(x[1], 1.0)
		else:
			var m := StandardMaterial3D.new()
			m.albedo_color = x[1]
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mi.material_override = m
		n.add_child(mi)
	return n


func _exit_tree() -> void:
	_ranger_petits()


# ---------------------------------------------------------------- il se couche

func succomber() -> void:
	_dissiper()
	_disque.visible = false
	_perche_but = 0.0
	super()
	if magie:
		magie.arene.ralentir(1.4)


func _agonie(dt: float) -> void:
	var avant := _fin_t
	_fin_t += dt
	_perche = lerpf(_perche, 0.0, 1.0 - exp(-dt * 4.0))
	global_position.y = _appui(global_position, dt) + _perche
	if avant <= 0.0:
		corps._tapis_t = 99.0
		corps._anim_en("tapis")
		corps._anim_t = 0.0
		if arene_soleil():
			arene_soleil().call("tableau", ArenaSoleil.FIN)
	corps._anim_t = minf(corps._anim_t, 0.9)
	corps.vivre(dt, Vector3.ZERO, _cap, true)
	var k := clampf(_fin_t / 5.0, 0.0, 1.0)
	_face.set_shader_parameter("eclipse", 0.0)
	_face.set_shader_parameter("teinte", Color(1.0, 0.42, 0.14).lerp(Color(0.35, 0.12, 0.2), k))
	_lumiere.light_color = Color(1.0, 0.5, 0.2)
	_lumiere.light_energy = 6.0 * (1.0 - k)
