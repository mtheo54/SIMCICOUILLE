class_name BossNuit
extends BossReveil
## LA NUIT BLANCHE, la vraie (ArenaNuit), derrière Monsieur Soleil qu'elle tenait par des fils. Le combat le plus dur du jeu, et le plus
## rapide. Six parties ; à chacune un monde, et chaque monde a ses propres coups. Elle en change d'un geste, déchire l'image, et
## frappe avant qu'on ait compris où l'on est.
##   ce qui est vrai a un bord ROUGE ; ses reflets, eux, posent une bande PÂLE, n'ont pas d'ombre et ne touchent personne.
##   à la fin de la quatrième partie on croit avoir gagné. Non.

const PARTIES := 6
const DUREE_NUIT := 900.0                # secondes qu'il faut, au mieux
const ALLURES := [1.0, 1.62, 1.74, 1.84, 1.95, 2.1, 2.3]
## mondes de chaque partie, et tous les combien de secondes elle en change (0 : elle y reste)
const MONDES := [[], [["fin"], 0.0], [["futur"], 0.0], [["cretace"], 0.0], [["dessin", "pixels"], 15.0], [["futur", "cretace", "fin", "dessin", "pixels"], 8.0], [["blanc"], 0.0]]
const DITS := ["", "« Ils dansaient tous si bien. Toi le premier. »", "« Tu n'aimes pas cet endroit ? J'en ai d'autres. »", "« Plus loin. Avant toi. Avant tout le monde. »", "« Celui-là, c'est toi qui l'as dessiné. Tu avais six ans. »",
	"« Tu y as cru ! Tu y as cru encore ! »", "« … Il n'y a plus rien, derrière. Je n'ai jamais su quoi mettre. »"]
const COUPS := {
	"fin": [["regard", "fente"], ["debris", "derriere"], ["reflets"], ["failles"], ["envoi", "triple"], ["tranche", "fente"], ["clin", "couronne"], ["lames", "lames", "saut"]],
	"futur": [["rames", "fente"], ["grille", "derriere"], ["reflets", "triple"], ["envoi", "saut"], ["grille", "grille"], ["rames", "failles"], ["lames", "fente", "fente"], ["derriere", "derriere", "triple"]],
	"cretace": [["rex"], ["meteores", "fente"], ["pietine", "triple"], ["planeurs", "saut"], ["envoi", "rex"], ["rex", "derriere"], ["clin", "couronne"], ["meteores", "lames"], ["failles"]],
	"dessin": [["gomme", "fente"], ["crayons", "derriere"], ["reflets"], ["gomme", "gomme"], ["envoi", "triple"], ["crayons", "saut"], ["lames", "fente"]],
	"pixels": [["blocs", "fente"], ["rangees", "derriere"], ["blocs", "rangees"], ["reflets", "saut"], ["envoi", "fente", "fente"], ["rangees", "triple"], ["failles"]],
	"blanc": [["reflets", "derriere", "triple"], ["minuit", "failles"], ["clin", "derriere", "couronne"], ["fente", "derriere", "fente", "derriere"], ["piege", "triple"], ["tranche", "fente", "fente"], ["failles", "failles"], ["reflets", "reflets"], ["saut", "saut", "couronne"]]}
const NEUFS := {"fin": "regard", "futur": "grille", "cretace": "rex", "dessin": "gomme", "pixels": "blocs", "blanc": "reflets"}

var _reflets: Array = []                 # [Acteur, position, regard, départ, arrivée, temps, durée]
var _monde_t := 0.0                      # depuis quand on est dans ce monde
var _i_monde := 0
var _fausse := -1.0                      # sa fausse mort : temps écoulé
var _fureur_finale := false
var _dernier := ""
var _renfort := 6.0


func _monter() -> void:
	super()
	phase = 0
	_lever()
	fiche.nom = "La Nuit blanche"
	fiche.titre = "Elle n'a jamais montré que des images"
	phase = 2
	fureur = true
	nuit = 1
	tempo = ALLURES[1]
	garde_max = 7
	rayon_arene = 27.0
	for i in 5:
		var a := Acteur.new()
		get_parent().add_child(a)
		a.installer(corps.classe)
		a.scale = Vector3.ONE * _g
		a.armer("samourai")
		for t in a._tenues:
			if t:
				(t as Node3D).visible = false
		a.teindre({"*": Color(0.86, 0.9, 1.0, 0.86), "noir": Color(1.0, 0.1, 0.05, 0.3), "blanc": Color(0.05, 0.05, 0.1)}, 0.014)
		a.empoigner(0, _aiguille(1.75, 0.07))
		a.empoigner(1, _aiguille(1.05, 0.1))
		for mi in a.find_children("*", "GeometryInstance3D", true, false):
			(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # elles n'ont pas d'ombre
		a.visible = false
		_reflets.append([a, Vector3.ZERO, 0.0, Vector3.ZERO, Vector3.ZERO, 1.0, 1.0])


func _exit_tree() -> void:
	for r in _reflets:
		if is_instance_valid(r[0]):
			(r[0] as Node).queue_free()


## Blanche sur une page blanche, on ne la verrait plus : là, elle et ses reflets sont cernés d'un gros trait d'encre
func encrer(oui: bool) -> void:
	for a in [corps] + _reflets.map(func(r: Array) -> Node: return r[0]):
		for mi in (a as Node).find_children("*", "MeshInstance3D", true, false):
			for i in (mi as MeshInstance3D).get_surface_override_material_count():
				var m := (mi as MeshInstance3D).get_surface_override_material(i)
				if m and m.next_pass is StandardMaterial3D:
					(m.next_pass as StandardMaterial3D).grow_amount = 0.055 if oui else 0.014


## Ce qui passe entre la caméra et le héros s'efface : on ne se bat pas contre un chapeau
static func degager(n: Node, pres: float) -> void:
	for g in n.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).visibility_range_begin = pres
		(g as GeometryInstance3D).visibility_range_begin_margin = 1.2 if pres > 0.0 else 0.0
		(g as GeometryInstance3D).visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF if pres > 0.0 else GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED


func _reveil() -> void:
	super()
	degager(corps, 6.2)


func _nuit_blanche() -> ArenaNuit:
	return Arene.dedans as ArenaNuit


func monde_ici() -> String:
	var a := _nuit_blanche()
	return a.ici.nom if a and a.ici else "fin"


# ---------------------------------------------------------------- sa vie

func debit() -> float:
	return pv_max / DUREE_NUIT


func barres() -> Array:
	var part := 1.0 / PARTIES
	return [clampf((pv / pv_max - part * (PARTIES - nuit)) / part, 0.0, 1.0), PARTIES, PARTIES - nuit]


func retour() -> float:
	return 0.0013


func protege() -> bool:
	return _passage_t > 0.0 or _fausse >= 0.0


func _fragilite() -> float:
	return 0.0 if _fausse >= 0.0 else super()


func _cruaute(k: float) -> float:
	return _mesure(k, [0.68, 0.94, 0.98, 1.1], [0.24, 0.4, 0.5, 0.58])


func _sorties() -> int:
	return 3 + nuit


func _voir_la_vie() -> void:
	if not Reseau.dirige(self):
		return
	var seuil := pv_max * (PARTIES - nuit) / float(PARTIES)
	if nuit < PARTIES and pv <= seuil:
		pv = maxf(seuil, 1.0)
		if nuit == 4 and _fausse < 0.0:
			_faire_la_morte()
		elif _fausse < 0.0:
			_nuit(nuit + 1)
	elif nuit == PARTIES and not _fureur_finale and pv <= pv_max * 0.45 / PARTIES:
		_fureur_finale = true
		_dire("« Regarde ! Regarde encore ! Ne pars pas ! »")
		suite = ["bascule", "derriere"]


func _nuit(n: int) -> void:
	if Reseau.retenir(self, "_nuit", [n]):
		return
	nuit = n
	tempo = ALLURES[n]
	garde_max = 7
	garde = 0
	_passage_t = 2.0
	_piegee = false
	_i_monde = 0
	suite.clear()
	action = ""
	_elan_d = []
	_balayer_menaces()
	_dissiper()
	if _absent:
		reparaitre(global_position)
	_attente = 1.7
	corps.art("titan", 1.5, "lame")
	Vfx.onde(get_parent(), global_position + Vector3.UP * 0.4, ANGE, 30.0, 0.8)
	Bruits.jouer(self, "sonnette", milieu(), 0.3, 8.0)
	_trembler(0.8)
	_dire(DITS[n])
	_changer(MONDES[n][0][0])
	suite = [NEUFS[MONDES[n][0][0]]]


func _changer(nom: String) -> void:
	if not nom in MondeNuit.NOMS or Reseau.retenir(self, "_changer", [nom]):
		return
	_monde_t = 0.0
	if _nuit_blanche():
		_nuit_blanche().aller(nom)


func reprendre_a(n: int) -> void:
	if n <= 0:
		return
	pv = pv_max * (PARTIES - n + 1) / float(PARTIES)
	_nuit(n)
	_passage_t = 0.0
	_attente = 1.0


## Elle tombe. « BOSS VAINCU ». Trois secondes de bonheur.
func _faire_la_morte() -> void:
	if Reseau.retenir(self, "_faire_la_morte"):
		return
	_fausse = 0.0
	suite.clear()
	action = ""
	_elan_d = []
	_balayer_menaces()
	_dissiper()
	if _absent:
		reparaitre(global_position)
	corps._tapis_t = 9.0
	corps._anim_en("tapis")
	if _nuit_blanche():
		_nuit_blanche().fausse_victoire()


func _vivre_la_morte(dt: float) -> void:
	var avant := _fausse
	_fausse += dt
	corps._anim_t = minf(corps._anim_t, 0.9)
	corps.vivre(dt, Vector3.ZERO, _cap, true)
	if avant < 4.6 and _fausse >= 4.6:
		corps.visible = false
		_absent = true
		_dire("« Ça aussi, c'était une image. »")
	if avant < 5.4 and _fausse >= 5.4:
		_fausse = -1.0
		corps._tapis_t = 0.0
		corps._anim = ""
		_nuit(5)
		var dos := -(joueur as Heros).avant_monde().slide(Vector3.UP).normalized() if joueur is Heros else Vector3.BACK
		reparaitre(_borne(joueur.global_position + dos * 6.0))
		_attente = 1.1


func succomber() -> void:
	_dissiper()
	super()


# ---------------------------------------------------------------- choisir

func _choix(plat: float) -> Array:
	var ici := monde_ici()
	var l: Array = COUPS[ici]
	if plat > 16.0:
		l = l.filter(func(x: Array) -> bool: return not x[0] in ["triple", "couronne"])
	var c := l.filter(func(x: Array) -> bool: return x[0] != _dernier)
	var s := (c[randi() % c.size()] as Array).duplicate()
	_dernier = s[0]
	var cadence: float = 5.0 if _fureur_finale else MONDES[nuit][1]
	if cadence > 0.0 and _monde_t > cadence:
		return ["bascule", NEUFS[_suivant()] if randf() < 0.5 else "derriere", "fente"]
	return s


func _suivant() -> String:
	var l: Array = MondeNuit.NOMS if _fureur_finale else MONDES[nuit][0]
	return l[(_i_monde + 1) % l.size()]


func _pause() -> float:
	return randf_range(0.05, 0.3 - 0.03 * nuit)


func _physics_process(dt: float) -> void:
	_monde_t += dt
	_vivre_reflets(dt)
	if _fausse >= 0.0 and etat != "agonie":
		_vivre_la_morte(dt)
		return
	super(dt)
	if etat == "combat" and not mort and nuit >= 3 and _passage_t <= 0.0 and _attente < 5.0:
		_renfort -= dt
		if _renfort <= 0.0:
			_renfort = 2.6 if _fureur_finale else [0.0, 0.0, 0.0, 6.0, 5.2, 4.2, 3.4][nuit]
			_le_monde_aussi()


## Dès la troisième partie, le monde s'en mêle : pendant qu'elle frappe, quelque chose tombe là où l'on va
func _le_monde_aussi() -> void:
	var p := _la_ou_il_va(0.6)
	match monde_ici():
		"fin":
			_du_ciel(p, 4.2, 1.25, 1.1, _maison(randi() % 5))
		"futur":
			var o := maison + Vector3(p.x - maison.x, 0, -32.0)
			couloir(o, Vector3.BACK, 64.0, 1.25, 1.25, 1.0, func(_q: Vector3) -> void:
				if magie:
					magie.faisceau(o + Vector3.UP * 0.9, o + Vector3(0, 0.9, 64.0), 0.35, Color(0.2, 0.95, 1.0), 0.28))
		"cretace":
			_du_ciel(p, 3.3, 1.25, 1.0, _bolide(1.2), 70.0, 0.4, func(q: Vector3) -> void:
				Vfx.gerbe(get_parent(), q + Vector3.UP, "feu", 30, 2.2))
		"dessin":
			_du_ciel(p, 2.6, 1.25, 1.0, MondeNuit.crayon(Color.from_hsv(randf(), 0.8, 0.9)), 40.0, 1.2)
		"pixels":
			_du_ciel(p, 4.6, 1.25, 1.1, _cube(Color.from_hsv(randf(), 0.75, 0.95)), 40.0, 0.25)
		"blanc":
			cercle(p, 3.4, 1.25, 1.0)


# ---------------------------------------------------------------- partout

## L'image se déchire : un autre monde, et elle est déjà ailleurs
func _a_bascule(_dt: float, _vers: Vector3, _plat: float) -> void:
	if _passe(0.0):
		_ad = 0.95
		disparaitre()
		var n := _suivant()
		_i_monde += 1
		_changer(n)
	if _passe(0.75):
		var a := _sort.randf() * TAU
		reparaitre(_borne(joueur.global_position + Vector3(cos(a), 0, sin(a)) * 9.0))


## Un grand revers : s'il porte, on passe à travers l'image, et l'on retombe dans un autre monde
func _a_envoi(_dt: float, vers: Vector3, plat: float) -> void:
	if _at < 0.25:
		_dir = vers
	if _passe(0.0):
		_ad = 1.9
		corps.art("titan", 1.1 / tempo, "lame")
		Bruits.jouer(self, "charge", milieu(), 0.6, 4.0)
		if plat > 9.0:
			elan(joueur.global_position - vers * 7.0, 0.25 / tempo)
	if _passe(0.3):
		var de := global_position
		var d := _dir
		couloir(de, d, 15.0, 2.6, 0.95, 1.15, func(_q: Vector3) -> void:
			elan(_borne(de + d * 9.0), 0.12)
			Bruits.jouer(self, "lame", de, 0.5, 7.0)
			if magie:
				magie.faisceau(de + Vector3.UP * _g, de + d * 15.0 + Vector3.UP * _g, 0.35, _eclat(), 0.35)
			var h := victime() as Heros
			if h and h.combat and h.combat._sans_coup < 0.05 and h.combat.pv > 0.0:      # il vient d'être touché
				_jeter(h, d))


func _jeter(h: Heros, d: Vector3) -> void:
	var l: Array = MondeNuit.NOMS.filter(func(x: String) -> bool: return x != monde_ici() and x != "blanc")
	# il vole loin, mais il retombe quelque part : au-dessus de l'arène, pas à côté
	var but := (h.global_position + d * 26.0 - maison).slide(Vector3.UP).limit_length(15.0) + maison
	h.velocity = (but - h.global_position).slide(Vector3.UP).limit_length(28.0) / 1.25 + Vector3.UP * 17.0
	_ailleurs(l[randi() % l.size()])
	_dire(["« Ailleurs. »", "« Pas ici. »", "« Encore ailleurs. »"][randi() % 3])


func _ailleurs(nom: String) -> void:
	if Reseau.demander(self, "_ailleurs", [nom]):
		return
	_changer(nom)
	if MONDES[nuit][1] <= 0.0:                # elle te laisse y goûter, puis te ramène
		get_tree().create_timer(9.0, false).timeout.connect(func() -> void:
			if is_instance_valid(self) and etat == "combat" and not mort and _fausse < 0.0 and not _fureur_finale and MONDES[nuit][1] <= 0.0:
				_changer(MONDES[nuit][0][0]))


## Elles sont six. Une seule a une ombre, une seule pose une bande rouge.
func _a_reflets(_dt: float, _vers: Vector3, _plat: float) -> void:
	var tours := 3 if nuit >= 5 else 2
	if _passe(0.0):
		_ad = 1.0 + 1.75 * tours
		disparaitre()
	for t in tours:
		if _passe(0.4 + 1.75 * t):
			var a0 := _sort.randf() * TAU
			var vrai := _sort.randi() % 6
			var j := 0
			for i in 6:
				var a := a0 + i * TAU / 6.0
				var p := _borne(joueur.global_position + Vector3(cos(a), 0, sin(a)) * 11.0)
				if i == vrai:
					reparaitre(p)
					_dir = (joueur.global_position - p).slide(Vector3.UP).normalized()
				elif j < _reflets.size():
					_montrer(j, p)
					j += 1
			Bruits.jouer(self, "murmure", joueur.global_position, 1.2, 3.0)
		if _passe(0.8 + 1.75 * t):
			for i in _reflets.size() + 1:
				var faux := i < _reflets.size()
				var de: Vector3 = _reflets[i][1] if faux else global_position
				if faux and not (_reflets[i][0] as Acteur).visible:
					continue
				var d := (joueur.global_position - de).slide(Vector3.UP).normalized()
				var b := _borne(de + d * 21.0)
				var act: Acteur = _reflets[i][0] if faux else corps
				act.art("percee", 0.9 / tempo, "lame")
				if faux:
					_reflets[i][2] = atan2(d.x, d.z)
				else:
					_dir = d
				var n := Coups.Couloir.new()
				n.d = d
				n.longueur = 21.0
				n.large = 1.45
				n.faux = faux
				n.couleur = Color(0.75, 0.82, 1.0) if faux else Danger.ROUGE
				_mettre(n, de, 0.85, 1.1, func(_q: Vector3) -> void:
					if not faux:
						if action == "reflets":
							elan(b, 0.13)
						if magie:
							magie.faisceau(de + Vector3.UP * _g, b + Vector3.UP * _g, 0.24, _eclat(), 0.3)
						Bruits.jouer(self, "dash", de, 0.9, 4.0)
					elif i < _reflets.size():
						_reflets[i][3] = _reflets[i][1]
						_reflets[i][4] = b
						_reflets[i][5] = 0.0
						_reflets[i][6] = 0.13)
		if _passe(1.95 + 1.75 * t):
			_dissiper()
			if t < tours - 1:
				disparaitre()


func _montrer(i: int, p: Vector3) -> void:
	var r: Array = _reflets[i]
	r[1] = p
	r[5] = 1.0
	r[6] = 1.0
	r[2] = atan2(joueur.global_position.x - p.x, joueur.global_position.z - p.z)
	(r[0] as Acteur).visible = true
	(r[0] as Acteur).global_position = p


func _vivre_reflets(dt: float) -> void:
	for r in _reflets:
		var a: Acteur = r[0]
		if not is_instance_valid(a) or not a.visible:
			continue
		var v := Vector3.ZERO
		if float(r[5]) < float(r[6]):
			r[5] = float(r[5]) + dt
			r[1] = (r[3] as Vector3).lerp(r[4], clampf(float(r[5]) / float(r[6]), 0.0, 1.0))
			v = Vector3(0, 0, 8)
		var s := Danger.sol(r[1].x, r[1].z)
		a.global_position = Vector3(r[1].x, s if s > maison.y - 20.0 else maison.y, r[1].z)
		a.vivre(dt, v, r[2], true)


func _dissiper() -> void:
	for r in _reflets:
		var a: Acteur = r[0]
		if is_instance_valid(a) and a.visible:
			a.visible = false
			Vfx.gerbe(get_parent(), a.global_position + Vector3.UP * _g, "magie", 14, _g, _eclat())


func briser() -> void:
	if Reseau.dirige(self) or Reseau._ordre:
		_dissiper()
	super()


## Quelque chose tombe du ciel sur un rond, et y reste un instant
func _du_ciel(p: Vector3, r: float, delai: float, k: float, n: Node3D, haut := 46.0, reste := 0.8, fin := Callable()) -> void:
	p = Danger.au_sol(p)
	if p.y < maison.y - 20.0:
		n.free()
		return
	degager(n, 9.0)
	get_parent().add_child(n)
	var but := p + (n.get_meta("pied", Vector3.ZERO) as Vector3)
	n.global_position = but + Vector3.UP * haut
	var d := maxf(delai / tempo, 0.3)
	var tw := n.create_tween()
	tw.tween_property(n, "global_position", but, d).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_interval(reste)
	tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(n.queue_free)
	cercle(p, r, delai, k, func(q: Vector3) -> void:
		_choc_sol(q, r * 0.7)
		if fin.is_valid():
			fin.call(q))


func _la_ou_il_va(t: float) -> Vector3:
	var v: Vector3 = (joueur as CharacterBody3D).velocity.slide(Vector3.UP).limit_length(13.0) if joueur is CharacterBody3D else Vector3.ZERO
	return joueur.global_position + v * t


func _au_hasard(r0 := 4.0) -> Vector3:
	var a := _sort.randf() * TAU
	return maison + Vector3(cos(a), 0, sin(a)) * _sort.randf_range(r0, rayon_arene - 3.0)


# ---------------------------------------------------------------- la fin du monde

## L'œil, là-haut, regarde : trois faisceaux qui traversent tout
func _a_regard(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	if _passe(0.0):
		_ad = 3.4
		corps.art("titan", 2.4 / tempo, "lame")
		_dire("L'œil te regarde")
	for i in 4:
		if _passe(0.1 + 0.72 * i):
			var h := _la_ou_il_va(0.25 if i % 2 else 0.0)
			var d := Vector3.BACK.rotated(Vector3.UP, _sort.randf_range(-0.35, 0.35))
			var a := h - d * 34.0
			couloir(a, d, 68.0, 2.3, 0.95, 1.1, func(_q: Vector3) -> void:
				if magie:
					magie.faisceau(maison + Vector3(0, 150, -320), h + Vector3.UP * 0.3, 2.4, Color(1.0, 0.3, 0.2), 0.35)
					magie.faisceau(a + Vector3.UP * 0.5, a + d * 68.0 + Vector3.UP * 0.5, 0.9, Color(1.0, 0.85, 0.75), 0.3)
				Bruits.jouer(self, "laser", h, 0.5, 5.0)
				_trembler(0.5, h))


## Les maisons retombent
func _a_debris(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	if _passe(0.0):
		_ad = 3.0
		corps.art("titan", 1.6 / tempo, "lame")
	for i in 6:
		if _passe(0.15 + 0.42 * i):
			_du_ciel(_la_ou_il_va(0.5 if i % 2 else 0.0), 4.2, 1.1, 1.1, _maison(i))
			_du_ciel(_au_hasard(), 4.2, 1.1, 1.1, _maison(i + 1))


func _maison(i: int) -> Node3D:
	var a := _nuit_blanche()
	var n: Node3D = a.objet(["maison_a", "maison_b", "charrette", "maison_c", "puits"][i % 5]) if a else Node3D.new()
	n.scale = Vector3.ONE * 0.9
	n.rotation = Vector3(_sort.randf_range(-0.4, 0.4), _sort.randf() * TAU, _sort.randf_range(-0.4, 0.4))
	return n


# ---------------------------------------------------------------- dans mille ans

## Un quadrillage de lumière, puis le même, décalé : on passe entre les lignes
func _a_grille(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	if _passe(0.0):
		_ad = 3.3
		corps.art("croissant", 1.0, "lame")
		set_meta("ang", _sort.randf() * PI)
	for v in 4:
		if _passe(0.1 + 0.72 * v):
			var d := Vector3.BACK.rotated(Vector3.UP, float(get_meta("ang")) + (PI * 0.5 if v % 2 else 0.0))
			var c := d.cross(Vector3.UP)
			var x0 := (joueur.global_position - maison).dot(c)
			for i in range(-3, 4):
				var o := maison + c * (x0 + i * 9.0) - d * 32.0
				if absf(x0 + i * 9.0) > rayon_arene + 1.0:
					continue
				couloir(o, d, 64.0, 1.25, 0.95, 1.0, func(_q: Vector3) -> void:
					if magie:
						magie.faisceau(o + Vector3.UP * 0.9, o + d * 64.0 + Vector3.UP * 0.9, 0.35, Color(0.2, 0.95, 1.0) if v % 2 else Color(1.0, 0.25, 0.8), 0.28)
					if i == 0:
						Bruits.jouer(self, "laser", joueur.global_position, 1.2, 3.0))


## Des rames passent à travers la place, à toute allure
func _a_rames(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	if _passe(0.0):
		_ad = 2.6
		Bruits.jouer(self, "sirene", maison, 1.3, 2.0)
	for i in 3:
		if _passe(0.1 + 0.62 * i):
			var d := [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT][i] as Vector3
			d = d.rotated(Vector3.UP, 0.3)
			var c := d.cross(Vector3.UP)
			_foncer(joueur.global_position, d, c, _rame(), 2.6, 2.7, 62.0, 1.15, 1.15, 46.0)


## Quelque chose de lancé qui traverse l'arène d'un bout à l'autre en passant par p
func _foncer(p: Vector3, d: Vector3, c: Vector3, modele: Node3D, large: float, r: float, vit: float, delai: float, k: float, recul := 40.0) -> Coups.Roule:
	degager(modele, 8.0)
	var n := Coups.Roule.new()
	n.d = d
	n.rayon = r
	n.large = large
	n.vitesse = vit
	n.modele = modele
	n.longueur = recul * 2.0
	var x := (p - maison).dot(c)
	n.qui = self
	n.delai = maxf(delai / tempo, 0.4)
	n.k = k
	n.position = get_parent().to_local(maison + c * x - d * recul)
	get_parent().add_child(n)
	Bruits.jouer(self, "charge", maison - d * recul, 0.5, 4.0)
	return n


static func _rame() -> Node3D:
	var o := Node3D.new()
	o.add_child(Node3D.new())                 # ce qui roulerait : ici, rien
	var noir := Reveil._metal(Color(0.05, 0.06, 0.1), 0.7, 0.25)
	for i in 4:
		var v := Node3D.new()
		o.add_child(v)
		v.position.z = -i * 9.4
		for x in [[Vector3(4.4, 4.2, 9.0), Vector3(0, -0.2, 0), noir], [Vector3(4.5, 0.5, 9.05), Vector3(0, 0.6, 0), Vfx.mat_lumiere(Color(0.4, 0.95, 1.0), 1.0)], [Vector3(4.5, 0.12, 9.05), Vector3(0, -1.5, 0), Vfx.mat_lumiere(Color(1.0, 0.2, 0.75), 1.0)]]:
			var mi := MeshInstance3D.new()
			mi.mesh = Reveil._boite(x[0].x, x[0].y, x[0].z)
			mi.position = x[1]
			mi.material_override = x[2]
			v.add_child(mi)
	var ph := MeshInstance3D.new()
	ph.mesh = Reveil._boite(3.6, 1.0, 0.1)
	ph.position = Vector3(0, 0.4, 4.6)
	ph.material_override = Vfx.mat_lumiere(Color(1.0, 1.0, 0.95), 1.0)
	o.add_child(ph)
	return o


# ---------------------------------------------------------------- avant tout le monde

## Il sort de la jungle, gueule ouverte, et traverse. Puis il revient par l'autre côté.
func _a_rex(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	if _passe(0.0):
		_ad = 3.9
		Bruits.jouer(self, "rugit", maison, 0.42, 10.0)
		_trembler(0.8, maison)
		if _nuit_blanche():
			_nuit_blanche().cacher_rex(4.5)
	for i in 2:
		if _passe(0.1 + 1.9 * i):
			var d := (joueur.global_position - maison).slide(Vector3.UP)
			d = (-d if d.length() > 6.0 else Vector3(_sort.randf_range(-1, 1), 0, 1)).normalized()
			if i == 1:
				d = d.rotated(Vector3.UP, PI * 0.5)
			var o := Node3D.new()
			o.add_child(Node3D.new())
			var b := Dino.creer("rex", 2.1)
			b.allure = 1.5
			b.gueule = 1.0
			b.position.y = -4.4
			o.add_child(b)
			_foncer(joueur.global_position, d, d.cross(Vector3.UP), o, 3.3, 4.4, 40.0, 1.3, 1.2, 46.0)


## Les longs cous passent : on ne voit que leurs pattes
func _a_pietine(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	if _passe(0.0):
		_ad = 3.2
	for i in 7:
		if _passe(0.1 + 0.4 * i):
			_du_ciel(_la_ou_il_va(0.35) if i % 2 == 0 else _la_ou_il_va(0.0) + Vector3(_sort.randf_range(-7, 7), 0, _sort.randf_range(-7, 7)), 4.4, 0.95, 1.15, _patte(), 34.0, 0.35, func(q: Vector3) -> void:
				_trembler(0.7, q)
				if i == 6:
					onde(q))


static func _patte() -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = Dino.tour([[Vector3(0, 0, 0), 3.6, 3.8], [Vector3(0, 1.6, 0), 3.5, 3.6], [Vector3(0, 7, 0.3), 2.6, 2.7], [Vector3(0, 20, 0), 3.4, 3.8], [Vector3(0, 42, 0), 5.0, 6.0]], Color(0.34, 0.4, 0.36), Color(0.4, 0.44, 0.38), 0.3, 14, 3)
	mi.material_override = Dino.peau()
	n.add_child(mi)
	return n


## Ce qui a tué les dinosaures. En petit, pour commencer.
func _a_meteores(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	if _passe(0.0):
		_ad = 3.3
		corps.art("titan", 1.6 / tempo, "lame")
		_dire("Lève les yeux")
	for i in 9:
		if _passe(0.1 + 0.3 * i):
			var gros := i == 8
			var p := _la_ou_il_va(0.55 if i % 3 else 0.0) if i % 2 == 0 or gros else _au_hasard()
			_du_ciel(p, 6.5 if gros else 3.3, 1.35 if gros else 1.0, 1.2 if gros else 1.0, _bolide(2.6 if gros else 1.2), 70.0, 0.4, func(q: Vector3) -> void:
				Vfx.flash(get_parent(), q + Vector3.UP * 2.0, Color(1.0, 0.5, 0.15), 14.0, 24.0, 0.5)
				Vfx.gerbe(get_parent(), q + Vector3.UP, "feu", 40, 2.6)
				if gros:
					onde(q))


static func _bolide(r: float) -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = MondeNuit._boule(r, 10)
	mi.material_override = MondeNuit._mat(Color(1.0, 0.36, 0.06), 0.9, 2.2)
	n.add_child(mi)
	var tr := MeshInstance3D.new()
	tr.mesh = Reveil._tube(r * 0.95, r * 9.0, 0.05, 12)
	tr.material_override = Vfx.mat_lumiere(Color(1.0, 0.5, 0.12), 0.5)
	tr.position.y = r * 4.6
	n.add_child(tr)
	n.set_meta("pied", Vector3.UP * r * 0.4)
	return n


## Ceux qui planaient plongent, l'un derrière l'autre
func _a_planeurs(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	if _passe(0.0):
		_ad = 3.0
		Bruits.jouer(self, "hurle", maison + Vector3.UP * 20.0, 1.4, 4.0)
		set_meta("a", _sort.randf() * TAU)
	for i in 5:
		if _passe(0.1 + 0.42 * i):
			var a := float(get_meta("a")) + i * 2.3
			var d := Vector3(cos(a), 0, sin(a))
			var o := Node3D.new()
			o.add_child(Node3D.new())
			var b := Dino.creer("vol", 1.9)
			b.allure = 1.0
			b.position.y = 0.4
			o.add_child(b)
			_foncer(joueur.global_position, d, d.cross(Vector3.UP), o, 1.9, 1.5, 48.0, 1.0, 1.0, 38.0)


# ---------------------------------------------------------------- ton cahier

## Une gomme géante efface une bande du dessin, et le sol avec
func _a_gomme(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	if _passe(0.0):
		_ad = 2.9
		corps.art("seisme", 1.2 / tempo, "lame")
	for i in 2:
		if _passe(0.1 + 1.25 * i):
			var d := vers.rotated(Vector3.UP, PI * 0.5 * i + _sort.randf_range(-0.2, 0.2))
			var h := joueur.global_position
			_foncer(h, d, d.cross(Vector3.UP), _gomme(), 4.0, 3.0, 44.0, 1.1, 1.15, 38.0)
			if _nuit_blanche():
				_nuit_blanche().effacer(h, d, 1.9)


static func _gomme() -> Node3D:
	var o := Node3D.new()
	o.add_child(Node3D.new())
	for x in [[Vector3(8.4, 6.0, 6.0), 0.0, Color(1.0, 0.98, 0.95)], [Vector3(8.6, 6.2, 5.0), -5.0, Color(0.2, 0.4, 0.95)], [Vector3(8.6, 6.2, 5.0), -10.0, Color(0.95, 0.3, 0.3)]]:
		var mi := MeshInstance3D.new()
		mi.mesh = Reveil._boite(x[0].x, x[0].y, x[0].z)
		mi.position.z = x[1]
		mi.material_override = MondeNuit._mat(x[2], 1.0)
		o.add_child(mi)
	return o


## Des crayons de couleur se plantent dans la page
func _a_crayons(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	if _passe(0.0):
		_ad = 2.9
		corps.art("croissant", 1.0, "lame")
	for i in 8:
		if _passe(0.1 + 0.28 * i):
			var c := Color.from_hsv(fmod(i * 0.17, 1.0), 0.8, 0.9)
			_du_ciel(_la_ou_il_va(0.5 if i % 2 else 0.0), 2.6, 0.95, 1.0, MondeNuit.crayon(c), 40.0, 1.2)
			if i % 2:
				_du_ciel(_au_hasard(), 2.6, 0.95, 1.0, MondeNuit.crayon(c), 40.0, 1.2)


# ---------------------------------------------------------------- niveau 99

## Des cubes tombent case par case : celles qui restent libres sont les bonnes
func _a_blocs(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	if _passe(0.0):
		_ad = 3.1
		Bruits.jouer(self, "bip", maison, 0.8, 4.0)
	for v in 3:
		if _passe(0.1 + 0.95 * v):
			var h := joueur.global_position - maison
			var x0 := roundi(h.x / 8.0)
			var z0 := roundi(h.z / 8.0)
			var libre := Vector2i([1, -1, 0, 0][_sort.randi() % 4], 0)
			if libre.x == 0:
				libre = Vector2i(0, [1, -1][_sort.randi() % 2])
			for x in range(x0 - 2, x0 + 3):
				for z in range(z0 - 2, z0 + 3):
					if Vector2i(x - x0, z - z0) == libre or absi(x) > 3 or absi(z) > 3 or (Vector2i(x - x0, z - z0) != Vector2i.ZERO and _sort.randf() < 0.3):
						continue
					var c := Color.from_hsv(fmod((x * 3 + z * 5 + 40) * 0.11, 1.0), 0.75, 0.95)
					_du_ciel(maison + Vector3(x * 8.0, 0, z * 8.0), 4.6, 1.05, 1.1, _cube(c), 40.0, 0.25)


static func _cube(c: Color) -> Node3D:
	var n := Node3D.new()
	for x in [[7.4, c, 3.7], [5.0, c.lightened(0.35), 5.05]]:
		var mi := MeshInstance3D.new()
		mi.mesh = Reveil._boite(x[0], x[0], x[0])
		mi.material_override = MondeNuit._mat(x[1], 1.0, 0.15)
		mi.position.y = x[2]
		n.add_child(mi)
	return n


## La machine lit l'écran ligne par ligne : une sur deux, puis les autres
func _a_rangees(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	if _passe(0.0):
		_ad = 2.9
		set_meta("s", _sort.randi() % 2)
	for v in 3:
		if _passe(0.1 + 0.85 * v):
			var d := Vector3.RIGHT if (v + int(get_meta("s"))) % 2 else Vector3.BACK
			var c := d.cross(Vector3.UP)
			var l := roundi((joueur.global_position - maison).dot(c) / 8.0)
			for i in range(-3, 4):
				if (i + l) % 2 != 0:
					continue
				var o := maison + c * i * 8.0 - d * 30.0
				couloir(o, d, 60.0, 3.4, 1.0, 1.1, func(_q: Vector3) -> void:
					if magie:
						magie.faisceau(o + Vector3.UP * 0.8, o + d * 60.0 + Vector3.UP * 0.8, 1.6, Color(1.0, 0.9, 0.3), 0.25)
					Bruits.jouer(self, "bip", o, 1.5, 2.0))


# ---------------------------------------------------------------- ce que ses vieux coups demandent à l'arène

func _abri(p: Vector3, loin: float) -> Vector3:
	return _nuit_blanche().abri(p, loin) if _nuit_blanche() else maison


func _paupieres() -> void:
	if _nuit_blanche():
		_nuit_blanche().paupieres()


func _fendre(p: Vector3, d: Vector3) -> void:
	if _nuit_blanche():
		_nuit_blanche().effacer(p, d, 1.0)
