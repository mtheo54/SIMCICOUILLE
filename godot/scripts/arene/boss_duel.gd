class_name BossDuel
extends Boss
## Un boss qui se bat comme on se bat : un corps, une arme, des enchaînements. Il vit dans une arène à part (Arene), ne s'endort
## pas et ne renonce pas. Tous ses coups sont annoncés (Coups) et parables ; garde_max parades nettes brisent sa garde : il s'arrête,
## et tout ce qu'on lui met compte davantage. Sous-classes : BossReveil, BossSoleil.
## Une action = une fonction _a_<nom>(dt, vers, plat), rythmée par _passe(t) ; DUREES donne sa longueur.

const DUREES := {"fente": 1.25, "triple": 2.35, "saut": 1.75, "derriere": 1.55, "lames": 1.9, "pluie": 3.2, "couronne": 2.3, "ombre": 2.1, "repos": 3.4}

var corps: Acteur
var garde_max := 3
var garde := 0                           # parades nettes encaissées
var _etait_brise := false                # après repos (garde brisée), il entre brièvement en rage
var rayon_arene := 24.0
## Coups dont toute la mise en scène doit rester lisible : ils ne vont jamais plus vite que ça
const LENTS := {"reflets": 1.45, "saut": 1.35, "piege": 1.7, "clin": 1.6, "contrejour": 1.5}
const LISIBLE := 0.56                    # secondes d'annonce, au moins, avant tout coup au sol
const LISIBLE_LAME := 0.5                # et avant un coup de lame
var tempo := 1.0:                        # tout va plus vite quand il monte
	get:
		return minf(tempo, float(LENTS.get(action, 9.0)))
var vus_coups := {}                      # combien de fois chaque coup a été vu (Conseils)
var suite: Array = []                    # la fin de l'enchaînement en cours
var _cap := 0.0
var _v := Vector3.ZERO
var _haut := 0.0
var _elan_d := []                        # [départ, arrivée, durée, hauteur, temps]
var _cote_t := 0.0
var _cote_s := 1.0
var _depuis := 0                         # actions depuis le dernier repos
var haut_vide := 14.0                    # jusqu'où il monte pour suivre le héros au-dessus du vide
var _seau := 0.0                         # dégâts récents, qui s'écoulent (voir debit)
var _brut := 0.0
var _y := 0.0
var _y_su := false
var esquives := 0                        # ses propres coups qui l'ont blessé
var _dash_vu := 9.0                      # secondes depuis la dernière esquive du héros
var _retour_r := 0.0
var _sort := RandomNumberGenerator.new()    # le hasard de ses coups : à plusieurs, le même chez tous (voir lancer)
var _absent := false                     # disparu un instant : on ne peut pas le toucher


func _monter() -> void:
	collision_layer = COUCHE
	collision_mask = 0
	_forme = CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = fiche.taille[0]
	c.height = maxf(fiche.taille[1], c.radius * 2.0)
	_forme.shape = c
	_forme.position.y = c.height * 0.5
	add_child(_forme)
	corps = Acteur.new()
	add_child(corps)
	corps.installer(_tenue())
	corps.scale = Vector3.ONE * _g
	_habiller()


func _tenue() -> String:
	return "samourai"


func _habiller() -> void:
	pass


## Ce qu'il fait ensuite : une action, ou plusieurs qui s'enchaînent
func _choix(_plat: float) -> Array:
	return ["fente"]


func _pause() -> float:
	return randf_range(0.35, 0.8) / tempo


func _eclat() -> Color:
	return fiche.couleur


# ---------------------------------------------------------------- donner et prendre des coups

func frapper(k: float, d: Vector3) -> void:
	_porter(k, d)


func _porter(k: float, d: Vector3) -> void:
	var j := victime()
	if j == null or mort:
		return
	var c = j.get("combat")
	var avant: int = c.parades_nettes if c else 0
	j.subir(_degats * k * _mult_degats_parade(), d * 9.0 + Vector3.UP * 4.0)
	if c and c.parades_nettes > avant:
		etre_paree()


## La parade nette du héros est comptée dans frapper() : rien de plus ici
func etre_pare() -> void:
	pass


## Part de sa vie que lui coûte un de ses coups, esquivé au dernier moment (0 : rien)
func retour() -> float:
	return 0.0


## Il change de partie : rien ne l'atteint
func protege() -> bool:
	return false


## Un de ses coups vient de tomber à côté du héros : si c'était de justesse, il se blesse avec
func esquivee(h: Node3D, p: Vector3) -> void:
	if retour() <= 0.0 or h != victime() or _dash_vu > 0.5 or _retour_r > 0.0 or (h.global_position - p).slide(Vector3.UP).length() > 16.0:
		return
	_retour_r = 0.3
	if magie:
		magie.faisceau(h.global_position + Vector3.UP, milieu(), 0.35, _eclat(), 0.3)
	se_blesser(retour())


func se_blesser(part: float) -> void:
	if mort or etat != "combat" or protege():
		return
	esquives += 1
	var ici := not Reseau.demander(self, "se_blesser", [part])
	if ici:
		pv = maxf(pv - pv_max * part, 1.0)
	_coup = 0.2
	Vfx.nombre(get_parent(), milieu() + Vector3.UP * 2.0, pv_max * part, Color(1.0, 0.75, 0.3))
	Vfx.onde(get_parent(), milieu(), _eclat(), 4.5, 0.25)
	Vfx.gerbe(get_parent(), milieu(), "etincelles", 24, 1.4)
	Bruits.jouer(self, "metal", milieu(), 1.6, 4.0)
	if ici:
		_voir_la_vie()


## Sa vie a baissé : faut-il changer de partie ?
func _voir_la_vie() -> void:
	pass


## Un boss final : un grand coup laisse à peine debout (en Cauchemar il tue), le reste fait très mal aussi
func _frapper_fort(k: float, d: Vector3) -> void:
	var h := victime()
	if h is Heros and (h as Heros).intouchable():      # il est passé au travers, sur l'élan
		_dash_vu = 0.0
		esquivee(h, h.global_position)
		return
	var avant := _degats
	_degats = _cruaute(k)
	_porter(k, d)
	_degats = avant


func etre_paree() -> void:
	if action == "repos" or etat != "combat" or Reseau.demander(self, "etre_paree"):
		return
	garde += 1
	_coup = 0.2
	if garde >= garde_max:
		briser()


func briser() -> void:
	if Reseau.demander(self, "briser") or Reseau.retenir(self, "briser"):
		return
	garde = 0
	_etait_brise = true
	_rage_parade_t = 0.0
	if _absent:
		reparaitre(global_position)
	suite.clear()
	_elan_d = []
	_balayer_menaces()
	lancer("repos")
	Vfx.onde(get_parent(), milieu(), Color(1.0, 0.85, 0.45), 7.0, 0.35)
	Vfx.gerbe(get_parent(), milieu(), "etincelles", 60, 2.0)
	Bruits.jouer(self, "metal", milieu(), 0.6, 8.0)
	if magie:
		magie.arene.hitstop(0.14)
		magie.arene.message("GARDE BRISÉE", Color(1.0, 0.82, 0.35))


## Ce qu'on peut lui enlever, au mieux, par seconde (0 : aucune limite). C'est ce qui donne sa durée au combat, quelle que soit la
## force du héros : les dégâts remplissent un seau qui s'écoule à cette allure ; une bombe n'en prend que la moitié.
func debit() -> float:
	return 0.0


const SEAU := 6.0                        # secondes de dégâts qu'on peut lui mettre d'un coup

func _encaisser(d: float, large := 1.0) -> float:
	var passe := minf(d, maxf(debit() * SEAU * large - _seau, 0.0) * 0.5)
	_seau += passe
	return passe


## Quelle part du coup en cours (_brut) passe vraiment
func _part_qui_passe(large := 1.0) -> float:
	var tout := _brut * force * faiblesse()
	return _encaisser(tout, large) / maxf(tout, 0.001)


const GRAND := [0.55, 0.88, 0.97, 1.08]  # part de la vie qu'enlève un grand coup, selon la difficulté : à peine debout, ou mort
const PETIT := [0.18, 0.3, 0.4, 0.5]

## Les dégâts de base qu'il faut pour qu'un coup de force k soit à la hauteur d'un boss final
func _cruaute(k: float) -> float:
	return _mesure(k, GRAND, PETIT)


func _mesure(k: float, grands: Array, petits: Array) -> float:
	var j := victime()
	var c := j.get("combat") as Combat if j else null
	if c == null:
		return _degats
	var part: float = (grands if k >= 1.1 else petits)[clampi(int(Qualite.o.difficulte), 0, 3)]
	return maxf(_degats, (c.pv_max * part + c.bouclier_pv) / k / (0.85 if c.a("batisseur") else 1.0))


func _fragilite() -> float:
	return 0.0 if _absent else (1.7 if action == "repos" else 1.0)


func _clignoter() -> void:
	_coup = 0.2


func attirer(_vers: Vector3) -> void:
	pass


func succomber() -> void:
	_balayer_menaces()
	suite.clear()
	super()


func enrager() -> void:
	if _absent:
		reparaitre(global_position)
	suite.clear()
	_balayer_menaces()
	super()


func _balayer_menaces() -> void:
	for n in get_tree().get_nodes_in_group("menace"):
		if n is Coups.Coup:
			(n as Coups.Coup).effacer()
		elif n is Danger.Tir or n is Alerte.Anneau:
			n.queue_free()


# ---------------------------------------------------------------- la vie

func _dormir() -> void:
	pass


func _physics_process(dt: float) -> void:
	_t += dt
	_t_chiffre -= dt
	_coup = maxf(_coup - dt, 0.0)
	if etat == "agonie":
		_agonie(dt)
		return
	if joueur == null:
		return
	var e := joueur.global_position - global_position
	var plat := Vector2(e.x, e.z).length()
	var vers := Vector3(e.x, 0, e.z).normalized() if plat > 0.05 else Vector3.BACK
	if etat == "dort":
		_sommeil(dt)
	else:
		if _gel > 0.0:
			_gel -= dt
			dt *= 0.6
		if _rage_parade_t > 0.0:
			_rage_parade_t = maxf(_rage_parade_t - dt, 0.0)
		var mv := _mult_vitesse_parade()
		_cri = maxf(_cri - dt, 0.0)
		_v = Vector3.ZERO
		if _cri > 0.0:
			_dir = vers
		elif action != "":
			_at += dt * tempo * mv
			call("_a_" + action, dt, vers, plat)
			if _at >= _ad:
				if _absent:
					reparaitre(global_position)
				if action == "repos":
					_depuis = 0
					if _etait_brise:
						_etait_brise = false
						_activer_rage_parade()
				action = ""
				_attente = 0.05 if not suite.is_empty() else _pause() / mv
		else:
			_attente -= dt * mv
			_guetter(dt, vers, plat)
			_v *= mv
			if _attente <= 0.0 and Reseau.dirige(self):
				if suite.is_empty():
					suite = _choix(plat)
					_depuis += 1
				lancer(suite.pop_front())
	_deplacer(dt)


## graine : le hasard de ce coup, tiré par celui qui dirige
func lancer(a: String, d := 0.0, graine := -1) -> void:
	if graine < 0:
		graine = randi()
	if not has_method("_a_" + a) or Reseau.retenir(self, "lancer", [a, d, graine]):
		return
	_sort.seed = graine
	action = a
	_derniere = a
	vus_coups[a] = int(vus_coups.get(a, 0)) + 1
	_at = 0.0
	_ad = d if d > 0.0 else float(DUREES.get(a, 2.0))
	_marques.clear()
	_a_touche = false
	_but = joueur.global_position


## Entre deux coups : il tourne autour du héros, à distance de lame
func _guetter(dt: float, vers: Vector3, plat: float) -> void:
	_dir = vers
	_cote_t -= dt
	if _cote_t <= 0.0:
		_cote_t = randf_range(0.8, 2.0)
		_cote_s = [-1.0, 1.0][randi() % 2]
	var voulu := _distance()
	_v = (vers * clampf((plat - voulu) * 0.4, -1.0, 1.0) + vers.cross(Vector3.UP) * _cote_s * 0.6).limit_length(1.0) * _vitesse


## À quelle distance du héros il se tient entre deux coups
func _distance() -> float:
	return 3.2 * _g + 2.0


func _sommeil(_dt: float) -> void:
	pass


func _deplacer(dt: float) -> void:
	_retour_r -= dt
	var h := victime()
	_dash_vu = 0.0 if h is Heros and (h as Heros).intouchable() else _dash_vu + dt
	_seau = maxf(_seau - debit() * dt, 0.0)
	var c := Arene.courant() * dt
	var p := global_position + c
	if not _elan_d.is_empty():
		_elan_d[0] += c
		_elan_d[1] += c
		_elan_d[4] += dt
		var u := clampf(float(_elan_d[4]) / float(_elan_d[2]), 0.0, 1.0)
		var q := (_elan_d[0] as Vector3).lerp(_elan_d[1], u)
		_haut = sin(u * PI) * float(_elan_d[3])
		p = Vector3(q.x, p.y, q.z)
		if u >= 1.0:
			_elan_d = []
			_haut = 0.0
	else:
		p += _v * dt
	var r := (p - maison).slide(Vector3.UP).limit_length(rayon_arene - _rayon() - 0.5)
	p = maison + r
	if Arene.dedans:
		p = Arene.dedans.hors_des_murs(p)
	p.y = _appui(p, dt) + _haut
	velocity = (p - global_position) / maxf(dt, 0.001)
	global_position = p
	if _dir != Vector3.ZERO:
		_cap = lerp_angle(_cap, atan2(_dir.x, _dir.z), 1.0 - exp(-dt * 12.0))
	if corps:
		corps.vivre(dt, (velocity / _g).limit_length(12.0), _cap, _haut < 0.05)


## Il marche sur ce qui est là ; au-dessus du vide, il marche quand même
func _appui(p: Vector3, dt: float) -> float:
	var s := Danger.sol(p.x, p.z)
	var but := s
	# le vide, ou un morceau de sol en train de tomber : il ne descend pas avec lui
	if s < maison.y - 40.0 or (s < maison.y - 4.0 and joueur and s < joueur.global_position.y - 4.0):
		but = clampf(joueur.global_position.y if joueur else maison.y, maison.y - 6.0, maison.y + haut_vide)
	if not _y_su or dt > 5.0:
		_y = but
		_y_su = true
	_y = lerpf(_y, but, 1.0 - exp(-dt * 7.0))
	return _y


## Bondit jusqu'à b en « duree » secondes
func elan(b: Vector3, duree: float, haut := 0.0) -> void:
	_elan_d = [global_position, b, duree, haut, 0.0]


func devant(d: float) -> Vector3:
	return Danger.au_sol(global_position + _dir * d)


func _cri_boss(h: float) -> void:
	if is_inside_tree():
		Bruits.jouer(self, "sonnette", milieu(), 0.4 * h, 6.0)
		Bruits.jouer(self, "rugit", milieu(), 0.5 * h)
		_trembler(0.8)


# ---------------------------------------------------------------- poser un coup

func couloir(p: Vector3, d: Vector3, longueur: float, large: float, delai: float, k: float, fin := Callable()) -> void:
	var n := Coups.Couloir.new()
	n.d = d
	n.longueur = longueur
	n.large = large
	_mettre(n, p, delai, k, fin)


func cercle(p: Vector3, r: float, delai: float, k: float, fin := Callable(), trou := 0.0) -> void:
	var n := Coups.Cercle.new()
	n.rayon = r
	n.trou = trou
	_mettre(n, p, delai, k, fin)


func onde(p: Vector3, k := 0.8, vitesse := 13.0) -> void:
	var n := Coups.Onde.new()
	n.vitesse = vitesse
	n.couleur = Color(1.0, 0.25, 0.12)
	_mettre(n, p, 0.1, k)


func balai(p: Vector3, bras: Array, omega: float, duree: float, delai: float, k: float, modele := Callable()) -> Coups.Balai:
	var n := Coups.Balai.new()
	n.bras = bras
	n.omega = omega
	n.duree = duree
	n.modele = modele
	var e := joueur.global_position - p
	n.angle = atan2(e.z, e.x) + PI / bras.size()          # le plus loin possible de lui
	_mettre(n, p, delai, k)
	return n


func roule(p: Vector3, d: Vector3, modele: Node3D, r: float, large: float, vitesse: float, delai: float, k: float) -> void:
	var n := Coups.Roule.new()
	n.d = d
	n.rayon = r
	n.large = large
	n.vitesse = vitesse
	n.modele = modele
	n.longueur = rayon_arene * 2.0
	_mettre(n, p, delai, k)


func _mettre(n: Coups.Coup, p: Vector3, delai: float, k: float, fin := Callable()) -> void:
	n.qui = self
	n.delai = maxf(delai / tempo, LISIBLE)
	n.k = k
	n.fin = fin
	n.position = get_parent().to_local(Danger.au_sol(p))
	get_parent().add_child(n)


## Coup de lame i (0, 1, 2) qui porte dans « delai » ; r : allonge
func lame(i: int, delai: float, r: float, k: float) -> void:
	delai = maxf(delai / tempo, LISIBLE_LAME)
	corps.coup(i, delai / 0.42)
	Alerte.prevenir(self, delai, {"rayon": r})
	get_tree().create_timer(delai, false, true).timeout.connect(func() -> void:
		if not is_instance_valid(self) or mort or etat != "combat" or action == "repos" or not is_inside_tree():
			return
		Bruits.jouer(self, "lame", milieu(), 0.7 + 0.12 * i, 4.0)
		var j := victime()
		var e := j.global_position - global_position
		if e.slide(Vector3.UP).length() < r + 0.2 and absf(e.y) < _g * 1.2:
			frapper(k, e.slide(Vector3.UP).normalized())
		else:
			esquivee(j, global_position))


# ---------------------------------------------------------------- les coups communs

func _a_repos(_dt: float, _vers: Vector3, _plat: float) -> void:
	corps._garde = 0.0


## Une ligne au sol, puis il la traverse d'un trait
func _a_fente(_dt: float, vers: Vector3, plat: float) -> void:
	if _at < 0.12:
		_dir = vers
	if _passe(0.0):
		corps.art("percee", 0.72 / 0.3 / tempo, "lame")
		Bruits.jouer(self, "charge", milieu(), 1.3, -2.0)
	if _passe(0.12):
		var l := clampf(plat + 7.0, 12.0, 26.0)
		var a := global_position
		var b := maison + (a + _dir * l - maison).slide(Vector3.UP).limit_length(rayon_arene - _rayon() - 0.5)
		couloir(a, _dir, l, 0.7 * _g + 0.3, 0.6, 1.1, func(q: Vector3) -> void:
			elan(b + (q - a).slide(Vector3.UP), 0.13)
			Bruits.jouer(self, "dash", a, 0.8, 4.0)
			Bruits.jouer(self, "lame", b, 0.6, 5.0)
			if magie:
				magie.faisceau(a + Vector3.UP * _g, b + Vector3.UP * _g, 0.16 * _g, _eclat(), 0.35))


## Trois coups ; le dernier se fait attendre
func _a_triple(_dt: float, vers: Vector3, plat: float) -> void:
	_dir = vers
	var r := 1.9 * _g + 1.2
	if plat > r * 0.7:
		_v = vers * _vitesse * 1.7
	if _passe(0.0) and plat > r + 3.0:
		elan(joueur.global_position - vers * r * 0.6, 0.22 / tempo)
		Bruits.jouer(self, "dash", global_position, 0.9)
	if _passe(0.25):
		lame(0, 0.42, r, 0.8)
	if _passe(0.75):
		lame(1, 0.42, r, 0.8)
	if _passe(1.3):
		lame(2, 0.66, r * 1.15, 1.2)


## Il saute sur toi ; en retombant, le sol fait une vague
func _a_saut(_dt: float, vers: Vector3, _plat: float) -> void:
	if _passe(0.0):
		_dir = vers
		corps.art("seisme", 1.62 / tempo, "lame")
	if _passe(0.12):
		var b := Danger.au_sol(joueur.global_position)
		elan(b, 0.78 / tempo, 6.0)
		Bruits.jouer(self, "dash", global_position, 0.6, 3.0)
		cercle(b, 1.5 * _g + 0.8, 0.78, 1.2, func(p: Vector3) -> void:
			_choc_sol(p, 3.0)
			onde(p))


## Il disparaît, et il est derrière
func _a_derriere(_dt: float, vers: Vector3, _plat: float) -> void:
	if _passe(0.0):
		disparaitre()
	if _passe(0.5):
		var dos: Vector3 = -(joueur as Heros).avant_monde() if joueur is Heros else vers
		reparaitre(joueur.global_position + dos.slide(Vector3.UP).normalized() * (1.0 * _g + 1.2))
		_dir = (joueur.global_position - global_position).slide(Vector3.UP).normalized()
		lame(2, 0.55, 1.9 * _g + 1.6, 1.2)


func disparaitre() -> void:
	_absent = true
	corps.visible = false
	remove_from_group("cibles")
	Vfx.gerbe(get_parent(), milieu(), "magie", 40, 1.2 * _g, _eclat())
	Bruits.jouer(self, "dash", milieu(), 1.5)


func reparaitre(p: Vector3) -> void:
	_absent = false
	p = maison + (p - maison).slide(Vector3.UP).limit_length(rayon_arene - _rayon() - 0.5)
	global_position = Vector3(p.x, _appui(p, 9.0), p.z)
	_cap = atan2(joueur.global_position.x - global_position.x, joueur.global_position.z - global_position.z)
	corps.visible = true
	add_to_group("cibles")
	Vfx.gerbe(get_parent(), milieu(), "magie", 30, _g, _eclat())
	Vfx.onde(get_parent(), global_position + Vector3.UP * 0.3, _eclat(), 4.0, 0.3)
	Bruits.jouer(self, "sonnette", milieu(), 1.4, 2.0)


## Des croissants de lumière ; une parade nette les lui renvoie
func _a_lames(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	for i in 3:
		if _passe(0.05 + 0.5 * i):
			corps.art("croissant", 0.7 / tempo, "lame")
			_annoncer_lames(vers)


## Le chemin des croissants se dessine d'abord ; ils partent une demi-seconde plus tard, dans ce chemin et pas un autre
func _annoncer_lames(vers: Vector3) -> void:
	var n := 3 if fureur else 1
	var vit := 19.0 * tempo
	var dirs := []
	for q in n:
		var d := vers.rotated(Vector3.UP, (q - (n - 1) * 0.5) * 0.42)
		dirs.append(d)
		Alerte.prevenir(self, LISIBLE, {"longueur": 30.0, "large": 0.35 * _g + 0.2, "avance": vit, "reste": 0.05, "sens": func() -> Vector3: return d})
	get_tree().create_timer(LISIBLE, false, true).timeout.connect(func() -> void:
		if not is_instance_valid(self) or mort or etat != "combat" or action == "repos" or not is_inside_tree():
			return
		for d: Vector3 in dirs:
			_croissant(milieu() + d * _g * 0.7, d, vit)
		Bruits.jouer(self, "lame", milieu(), 1.1, 3.0))


func _croissant(p: Vector3, d: Vector3, vit: float) -> void:
	var m := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = Magie.croissant()
	var mat := Vfx.mat_lumiere(_eclat(), 1.0)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3.ONE * 0.75 * _g
	mi.rotation = Vector3(-PI * 0.5, 0, 0)
	m.add_child(mi)
	m.rotation.y = atan2(-d.z, d.x)
	p.y = Danger.sol(p.x, p.z) + 1.1
	Danger.tir(get_parent(), p, d * vit, _degats * 0.75, joueur, _eclat(), {"rayon": 0.5 * _g, "taille": 0.3, "vie": 2.6, "modele": m, "tourne": 0.0, "trainee": false, "force": 8.0})


## Il en tombe partout, et surtout là où tu vas
func _a_pluie(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	if _passe(0.0):
		corps.art("titan", 1.3 / tempo, "lame")
		Bruits.jouer(self, "cristal", milieu(), 0.7, 4.0)
	for i in 8:
		if _passe(0.35 + 0.33 * i):
			var va: Vector3 = (joueur as CharacterBody3D).velocity.slide(Vector3.UP).limit_length(12.0) if joueur is CharacterBody3D else Vector3.ZERO
			cercle(joueur.global_position + va * (0.45 if i % 2 else 0.0), 2.3, 0.85, 0.9, _tombe)
			var a := _sort.randf() * TAU
			cercle(maison + Vector3(cos(a), 0, sin(a)) * _sort.randf_range(3.0, rayon_arene - 3.0), 2.3, 0.85, 0.9, _tombe)


func _tombe(p: Vector3) -> void:
	if magie:
		magie.faisceau(p + Vector3.UP * 16.0, p, 0.5, _eclat(), 0.35)
	Vfx.gerbe(get_parent(), p + Vector3.UP * 0.3, "etincelles", 16, 1.2, _eclat())
	Bruits.jouer(self, "impact", p, 1.3)


## Autour de lui, puis tout sauf autour de lui
func _a_couronne(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	var r := 4.0 + 1.6 * _g
	if _passe(0.0):
		corps.art("tourbillon", 2.2 / tempo, "lame")
		Bruits.jouer(self, "charge", milieu(), 0.9, 2.0)
	if _passe(0.1):
		cercle(global_position, r, 0.85, 1.1, _souffle.bind(r))
	if _passe(0.6):
		cercle(global_position, rayon_arene * 2.0, 1.25, 1.1, _souffle.bind(rayon_arene), r)


func _souffle(p: Vector3, r: float) -> void:
	Vfx.onde(get_parent(), p + Vector3.UP * 0.4, _eclat(), r, 0.35)
	Bruits.jouer(self, "boum", p, 1.2, 2.0)
	_trembler(0.4, p)


# ---------------------------------------------------------------- la fin

func _agonie(dt: float) -> void:
	_fin_t += dt
	if corps:
		if _fin_t - dt <= 0.0:
			corps._tapis_t = 9.0
			corps._anim_en("tapis")
		corps._anim_t = minf(corps._anim_t, 0.9)       # il ne se relève pas
		corps.vivre(dt, Vector3.ZERO, _cap, true)
	if _fin_t > 2.4:
		_exploser()


func _exploser() -> void:
	set_physics_process(false)
	_butin()
	queue_free()
