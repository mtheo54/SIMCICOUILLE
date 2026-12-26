class_name PremiersPas
extends Node
## Les premières minutes d'une nouvelle partie, juste après le réveil (Eveil) : marcher, frapper, parer, se servir de son talent, puis
## un premier petit chef. On apprend en jouant : une consigne à la fois, à la place du chapitre en cours. On ne peut pas y mourir.
## Qui s'éloigne de la place passe la leçon ; elle ne revient jamais (Trame.vus). Jamais à plusieurs.

const LOIN := 70.0
const XP := 260.0
const NOMS := ["Tes jambes marchent encore", "Quelque chose approche", "Regarde l'anneau", "Ce que tu sais faire", "Bram le Racketteur"]

var monde: Monde
var etape := 0
var _o := Vector3.ZERO
var _parcouru := 0.0
var _avant := Vector3.ZERO
var _cible: Monstre
var _t := 0.0
var _parades := 0
var _jauge := 0
var _annonce := false
var _cale := 0.0


static func lancer(m: Monde) -> PremiersPas:
	if Reseau.actif or Partie.libre() or Partie.rapide or m.trame.vus.has("premiers_pas") or m.combat.tues > 0:
		return null
	var p := PremiersPas.new()
	p.monde = m
	m.premiers_pas = p
	m.add_child(p)
	return p


func _ready() -> void:
	_o = monde.heros.global_position
	_avant = _o


## [titre, consigne, où on en est (0 à 1, négatif : rien à montrer)]
func ligne() -> Array:
	var t := ""
	var k := -1.0
	var c := monde.combat
	match etape:
		0:
			t = "Marche avec %s. %s : dash. %s : sauter, deux fois si tu veux" % ["le stick gauche" if Touches.manette else "les touches de déplacement", Touches.nom("dash"), Touches.nom("saut")]
			k = _parcouru / 14.0
		1:
			t = ("%s : lancer ton sort. %s : frapper avec ton arme" if c.avec_magie() else "%s : frapper. %s : ta technique, plus forte") % [Touches.nom("sort"), Touches.nom("arme")]
		2:
			t = "%s quand l'anneau rouge devient DORÉ : tu pares, il chancelle" % Touches.nom("parade")
			k = (c.parades_nettes - _parades) / 2.0
		3:
			t = "%s : ton talent, %s" % ["LB + RB" if Touches.manette else Touches.nom("talent1"), Talents.LISTE[c.duo[0]][0]]
		4:
			t = "Un petit chef te barre la route. Pare, puis frappe"
	return [NOMS[mini(etape, 4)], t, k]


func _process(dt: float) -> void:
	var h := monde.heros
	if Arene.dedans or monde.en_bas or Reseau.actif or h.global_position.distance_to(_o) > LOIN:
		_finir(false)
		return
	if h.fige or monde.ecran_ouvert():
		return
	_t += dt
	var c := monde.combat
	if c.pv < c.pv_max * 0.3:                # la leçon ne tue personne
		c.pv = c.pv_max * 0.3
	if not _perdue():
		for i in _cible.get_slide_collision_count():        # les villageois ne lui barrent pas la route
			var x := _cible.get_slide_collision(i).get_collider()
			if x is CharacterBody3D and x != h:
				_cible.add_collision_exception_with(x)
	if etape == 2 and not _perdue():
		_cible._n_repos = 5.0                # pas de numéro : rien que des coups simples, bien annoncés
		_cale = _cale + dt if _cible._armer <= 0.0 and _cible._frappe <= 0.0 else 0.0
		if _cale > 5.0:                      # coincé quelque part : un autre vient
			_cale = 0.0
			_cible.queue_free()
			_cible = null
	match etape:
		0:
			_parcouru += minf(h.global_position.distance_to(_avant), 1.0)
			if _parcouru >= 14.0:
				_suivante()
		1:
			if _perdue():
				if _annonce:
					_suivante()
				else:
					_annonce = true
					_cible = _poser("slime", 1)
		2:
			if c.parades_nettes - _parades >= 2:
				if is_instance_valid(_cible):
					_cible.pv = minf(_cible.pv, 1.0)
				_suivante()
			elif _perdue():
				_cible = _poser("gobelin", 1)
				_cible.pv_max = 99999.0
				_cible.pv = _cible.pv_max
			elif _cible._armer > 0.0 and _cible._armer < Combat.fenetre_parade() + 0.1 and c.parades_nettes == _parades and not _annonce:
				_annonce = true               # la première fois, le temps retient son souffle au bon moment
				monde.ecran.ralentir(0.5)
			elif _cible._armer <= 0.0:
				_annonce = false
		3:
			if int(c.talents.jauge(c.duo[0])[0]) < _jauge or _t > 25.0:
				_suivante()
		4:
			if _perdue():
				if _annonce:
					_finir(true)
					return
				_annonce = true
				_cible = _poser("gobelin", 2, "chef")
				_cible.elite.propre = "Bram le Racketteur"
				_cible.scale *= 1.25
				monde.interface.annoncer("BRAM LE RACKETTEUR", Color(1.0, 0.8, 0.2), "« Le trottoir, c'est payant. »")
				Bruits.jouer(h, "grogne", _cible.global_position, 0.7, 6.0)


func _perdue() -> bool:
	return not is_instance_valid(_cible) or _cible.mort


func _suivante() -> void:
	etape += 1
	_t = 0.0
	_annonce = false
	_parades = monde.combat.parades_nettes
	_jauge = 1
	if etape == 3:                           # la leçon lui rend son talent s'il l'a déjà usé
		monde.combat.talents.vider()
		_jauge = int(monde.combat.talents.jauge(monde.combat.duo[0])[0])
	monde.interface.message("BIEN !", Color(1.0, 0.85, 0.4))
	Bruits.jouer(monde.heros, "gemme", monde.heros.global_position, 1.0, 6.0)


## Un ennemi, à dix pas, là où le sol est dégagé
func _poser(esp: String, niv: int, elite := "") -> Monstre:
	var h := monde.heros
	var av := h.avant_monde()
	var ou := h.global_position + av * 5.0
	for i in 12:
		var d := av.rotated(Vector3.UP, (i + 1) / 2 * (0.5 if i % 2 else -0.5))
		var q := h.global_position + d * 9.0
		var haut: float = monde.gen.hauteur(q.x, q.z)
		if absf(haut - h.global_position.y) < 2.5 and _degage(Vector3(q.x, haut, q.z)):
			ou = q
			break
	var m := monde.menaces.apparaitre(esp, ou, niv, 40.0, elite)
	m.set_meta("premiers_pas", true)
	m.alerte = true
	Vfx.gerbe(monde.sorts, m.global_position + Vector3.UP * 0.6, "fumee", 20, 1.0)
	return m


## Rien entre lui et nous, sur toute sa largeur, des genoux à la tête
func _degage(q: Vector3) -> bool:
	var h := monde.heros
	var cote := (q - h.global_position).slide(Vector3.UP).normalized().cross(Vector3.UP) * 0.7
	for y: float in [0.45, 1.3]:
		for k in [-1.0, 0.0, 1.0]:
			var r := PhysicsRayQueryParameters3D.create(h.global_position + cote * k + Vector3.UP * y, q + cote * k + Vector3.UP * y, 1, [h.get_rid()])
			if not monde.get_world_3d().direct_space_state.intersect_ray(r).is_empty():
				return false
	return true


func _finir(gagne: bool) -> void:
	set_process(false)
	monde.premiers_pas = null
	monde.trame.vus["premiers_pas"] = true
	if is_instance_valid(_cible) and not _cible.mort:
		_cible.queue_free()
	if gagne:
		var c := monde.combat
		c.gagner_xp(XP)
		c.soigner(c.pv_max)
		monde.interface.annoncer("TU TIENS DEBOUT", Color(1.0, 0.8, 0.3), "Suis la lumière dorée : Maud t'attend")
		Bruits.jouer(monde.heros, "victoire", monde.heros.global_position, 1.15)
	monde.combat.sauver()
	queue_free()
