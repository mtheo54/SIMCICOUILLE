class_name Cauchemars
extends Node3D
## La nuit des cauchemars : on la lance depuis la bannière de sa guilde. Des vagues de plus en plus fortes marchent sur le village ;
## elles visent la bannière, et se retournent contre qui s'approche. Les tours tirent, les remparts la font tenir plus longtemps. Il n'y a
## pas de fin : on tient le plus de vagues possible, seul ou à plusieurs, et la caisse se remplit selon la vague atteinte. Rien n'est
## détruit au village. L'hôte dirige ; les autres reçoivent l'état (Clans._nuit_etat).

const COULEUR := Color(0.66, 0.4, 1.0)
const PRES := 10.0                       # à cette distance, une bête préfère le héros
const MORSURE := 1.15                    # vie de la bannière perdue par seconde et par bête à son pied
const TROUPES := [
	["loup", "gobelin", "corbeau"], ["squelette", "loup", "oeil_volant"], ["sanglier", "squelette", "chauve_souris"],
	["epouvantail", "araignee", "loup"], ["cristallin", "corbeau", "squelette"], ["scorpion", "feu_follet", "sanglier"], ["mimique", "araignee", "epouvantail"],
]

var clans: Clans
var nom := ""
var vague := 0
var coeur := 100.0
var coeur_max := 100.0
var restent := 0
var actif := false
var menee := false                       # c'est cet ordinateur qui dirige
var _pause := 0.0
var _seul := 0.0
var _t := 0.0
var _pas := 0.0
var _vivants: Array = []
var _tours: Array = []                   # [position du haut, secondes avant le prochain tir]
var _mat: Mat


class Mat extends Node3D:
	var velocity := Vector3.ZERO
	func subir(_d: float, _i: Vector3, _propre := false) -> void:
		pass


static func record(c: Dictionary) -> int:
	return int(c.get("nuit", 0))


## Vie de la bannière : cent, et un peu plus par morceau de rempart
static func solidite(c: Dictionary) -> float:
	return 100.0 + 4.0 * (c.batis as Array).filter(func(b: Array) -> bool: return b[0] in ["rempart", "porte"]).size()


static func butin(v: int) -> int:
	return 6 * v * (v + 1)


func commencer(c: Clans, qui: String) -> void:
	clans = c
	nom = qui
	actif = true
	menee = true
	coeur_max = solidite(clans.camp(nom))
	coeur = coeur_max
	vague = 0
	_pause = 5.0
	global_position = clans.lieu(nom)
	_mat = Mat.new()
	add_child(_mat)
	_mat.position = Vector3.UP * 0.9
	for b: Array in clans.camp(nom).batis:
		if b[0] == "tour":
			_tours.append([global_position + Vector3(b[1], 7.0, b[2]), randf() * 2.0])
	ambiance(true)


func ambiance(debut: bool) -> void:
	var m := clans.monde()
	if m == null or m.en_bas:
		return
	if debut:
		m.ecran.nuit(0.34)
		m.interface.annoncer("LA NUIT DES CAUCHEMARS", COULEUR, "PROTÈGE LA BANNIÈRE")
		Bruits.jouer(m.heros, "murmure", m.heros.global_position, 0.7, 6.0)
	else:
		m.ecran.nuit(1.0)


func texte() -> String:
	if vague == 0:
		return "ILS ARRIVENT…"
	return "VAGUE %d   ·   %s" % [vague, "%d CAUCHEMAR%s" % [restent, "S" if restent > 1 else ""] if restent > 0 else "LA SUIVANTE ARRIVE"]


func _physics_process(dt: float) -> void:
	if not actif or not menee:
		return
	var m := clans.monde()
	if m == null or not clans.plante(nom):
		clans.finir_nuit()
		return
	_t += dt
	_vivants = _vivants.filter(func(x) -> bool: return is_instance_valid(x) and not x.mort)
	restent = _vivants.size()
	var presents: Array = clans.reseau().heros_de(0) if clans.reseau().actif else ([m.heros] if not m.en_bas and Arene.dedans == null else [])
	var la := presents.any(func(h) -> bool: return h.global_position.distance_to(global_position) < 95.0)
	_seul = 0.0 if la else _seul + dt
	if _seul > 25.0 or coeur <= 0.0:
		clans.finir_nuit()
		return
	_pas -= dt
	if _pas <= 0.0:
		_pas = 0.3
		for x: Monstre in _vivants:
			var but: Node3D = _mat
			var d := PRES
			for h: Node3D in presents:
				var e := h.global_position.distance_to(x.global_position)
				if e < d and h.get("mort") != true:
					d = e
					but = h
			x.joueur = but
			x.alerte = true
	for x: Monstre in _vivants:
		if (x.global_position - global_position).slide(Vector3.UP).length() < 3.6 and x.joueur == _mat:
			coeur = maxf(coeur - MORSURE * dt * (2.2 if x.elite else 1.0), 0.0)
	for q: Array in _tours:
		q[1] -= dt
		if q[1] <= 0.0:
			q[1] = 2.2
			_tirer(q[0], m)
	if _vivants.is_empty():
		_pause -= dt
		if _pause <= 0.0:
			_suivante(m, maxi(presents.size(), 1))


func _tirer(de_: Vector3, m: Node) -> void:
	var mieux: Monstre = null
	var d := 34.0
	for x: Monstre in _vivants:
		var e := x.global_position.distance_to(de_)
		if e < d:
			d = e
			mieux = x
	if mieux:
		m.combat.magie.faisceau(de_, mieux.milieu(), 0.07, Color(1.0, 0.8, 0.4), 0.22, 4.0)
		Bruits.jouer(m.heros, "tir", de_, 0.9, -4.0)
		mieux.subir(mieux.pv_max * 0.07, Vector3.ZERO, mieux.milieu())


func _suivante(m: Node, joueurs: int) -> void:
	vague += 1
	_pause = 6.0
	coeur = minf(coeur + coeur_max * 0.06, coeur_max)
	var niv: int = maxi(m.combat.niveau_heros() + (vague - 1) / 2, 1)
	var n := mini(3 + vague, 12) + 2 * (joueurs - 1)
	var troupe: Array = TROUPES[mini((vague - 1) / 2, TROUPES.size() - 1) if vague < 15 else randi() % TROUPES.size()]
	var cote := randf() * TAU                             # ils viennent d'un côté, puis de deux, puis de partout
	var large := 0.7 if vague < 4 else (1.8 if vague < 8 else PI)
	var r := clans.rayon(nom) + 16.0
	for i in n:
		var p := Vector3.ZERO
		for k in 12:
			var a := cote + randf_range(-large, large) * (1.0 + 0.2 * k)
			p = global_position + Vector3(cos(a), 0, sin(a)) * r * randf_range(0.9, 1.1)
			if m.gen.hauteur(p.x, p.z) > GenMonde.NIVEAU_EAU + 0.4:
				break
		_naitre(m, troupe[i % troupe.size()], p, niv, "")
	if vague % 5 == 0:                                    # un gardien, tous les cinq
		_naitre(m, "gardien", global_position + Vector3(cos(cote), 0, sin(cote)) * r, niv, "")
	elif vague % 2 == 0:
		Elite.de(_vivants[0])
	restent = _vivants.size()
	m.interface.annoncer("VAGUE %d" % vague, COULEUR, "UN GARDIEN MARCHE AVEC EUX" if vague % 5 == 0 else "")
	clans.dire_nuit()


func _naitre(m: Node, esp: String, p: Vector3, niv: int, elite: String) -> void:
	var x: Monstre = m.menaces.apparaitre(esp, p, niv, 0.0, elite)
	x.set_meta("sanctuaire", true)
	x.set_meta("mat", true)
	x.joueur = _mat
	x.alerte = true
	Vfx.gerbe(m.menaces, x.global_position + Vector3.UP * 0.4, "magie", 22, 0.9, COULEUR)
	_vivants.append(x)


## Le jour revient : ce qu'il reste s'évapore
func ranger() -> void:
	actif = false
	for x in _vivants:
		if is_instance_valid(x) and not x.mort:
			Vfx.gerbe(x.get_parent(), x.global_position + Vector3.UP, "magie", 20, 0.8, COULEUR)
			x.queue_free()
	_vivants.clear()
	ambiance(false)
	queue_free()
