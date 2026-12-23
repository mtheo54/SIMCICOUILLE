class_name Tournee
extends Node3D
## LA TOURNÉE DE MONSIEUR LUNE. Avant d'être cloué au ciel, c'était un homme : une loge à la porte bleue, des services de nuit.
## On reprend sa tournée page après page. Il fait nuit tant qu'un service est en cours. Chaque service accompli ramène un
## souvenir (Souvenir, Veilleur) et donne une technique ; le dernier donne sa lanterne, sans laquelle on ne peut pas l'endormir.

const BLEU := Color(0.55, 0.68, 1.0)
const OR := Color(1.0, 0.84, 0.5)
const REPOS_LANTERNE := 25.0
const VEILLE := 45.0
const ROND := 9.0
const SERVICES := [
	{"titre": "Raccompagner", "nuit": 1, "niveau": 1, "xp": 150.0,
		"page": "Un petit s'est perdu hors des murs. Il n'ose plus bouger. Il ne faut pas courir devant, il faut marcher à côté.\n\nS'il a peur, je la lui prends. Une peur, ça tient dans une lanterne.",
		"but": "Retrouve l'enfant hors des murs", "don": "rune", "nom": "LA RUNE LUNE", "effet": "NOUVEL ÉLÉMENT DANS LA FORGE : IL ENDORT", "court": "Rune Lune : elle endort, et le coup qui réveille fait double",
		"dit": ["Te voilà rentré, bonhomme.", "Ta peur, donne-la-moi. Je la garde jusqu'au matin.", "Moi ? Non. Je n'ai pas sommeil."]},
	{"titre": "Rallumer", "nuit": 212, "niveau": 3, "xp": 300.0,
		"page": "Cinq réverbères, cinq rues. Le vent les souffle, je les rallume. Ce n'est pas grand-chose. Mais quelqu'un rentre toujours tard.\n\nEn bas, ils ont construit une machine pour ne plus dormir. Je ne sais plus où vider la lanterne.",
		"but": "Rallume les cinq réverbères de la ville (feu, foudre, lumière ou lune)", "don": "nuit_blanche", "nom": "NUIT BLANCHE", "effet": "ESQUIVE AU DERNIER MOMENT : LE TEMPS RALENTIT, SORT OFFERT", "court": "Nuit blanche : une esquive au dernier moment ralentit le temps",
		"dit": ["Deux cent douze nuits. Je dormirai demain.", "Elles sont toutes dedans. Je n'ai nulle part où les poser.", "Ce n'est pas lourd. Enfin, pas très."]},
	{"titre": "Porter", "nuit": 1004, "niveau": 6, "xp": 600.0,
		"page": "Une lettre pour Rosalie, tout au bout de la route. Elle ne dort pas tant qu'elle ne l'a pas lue. Il faut arriver avant la fin de la bougie.\n\nElle m'a demandé si j'allais bien. J'ai dit : toujours.",
		"but": "Porte la lettre à Rosalie avant la fin de la bougie", "don": "courrier", "nom": "COURRIER DE NUIT", "effet": "À PLEINE VITESSE, LES SORTS PARTENT DEUX FOIS PLUS VITE", "court": "Courrier de nuit : à pleine vitesse, sorts plus rapides et moins chers",
		"dit": ["Elle dort. C'était de bonnes nouvelles.", "C'est drôle, mon œil gauche ne se ferme plus.", "C'est pratique, pour veiller."]},
	{"titre": "Veiller", "nuit": 2830, "niveau": 10, "xp": 1000.0,
		"page": "Le vieux Baptiste a peur de partir en dormant. Alors je reste. On ne parle pas. Je reste dans le rond de lumière et je ne laisse rien entrer.\n\nElles parlent, maintenant, dans la lanterne. Elles parlent avec ma voix.",
		"but": "Veille sur Baptiste, reste dans le rond de lumière", "don": "reste", "nom": "JE RESTE LÀ", "effet": "UN COUP MORTEL TE LAISSE DEBOUT, UNE FOIS TOUTES LES DEUX MINUTES", "court": "Je reste là : un coup mortel te laisse debout",
		"dit": ["Dors, Baptiste. Je reste là.", "Vous, taisez-vous. Il dort.", "Je serre les dents. Comme ça, je ne réveille personne."]},
	{"titre": "Reprendre la lanterne", "nuit": 4000, "niveau": 14, "xp": 1500.0,
		"page": "Je l'ai laissée en bas. Je n'arrivais plus à la porter, elle criait trop fort.\n\nUne grosse machine ramasse tout ce qui brille, au chantier. Qu'elle la garde. Ou que quelqu'un la reprenne.",
		"but": "Reprends la lanterne au chantier de Kaitaï-09, en bas", "don": "veilleuse", "nom": "LA VEILLEUSE", "effet": "%s : ELLE ENDORT LES MONSTRES ET TE SOIGNE", "court": "La Veilleuse : endort tout autour et soigne",
		"dit": ["J'ai cousu. Je ne crierai pas.", "J'ai demandé qu'on m'attache loin. Très loin. Avec des clous.", "Si quelqu'un trouve la lanterne… je veux bien qu'on me raccompagne."]},
]
const DERNIERE := "Dernier service : raccompagner.\nClient : moi.\n\nLa lunette, au bout de la ville d'en bas. Je serai là. Je ferai peur, il ne faut pas m'écouter.\n\nRamasse ce que je laisse tomber. Et quand la lanterne est pleine, lève-la."
const APRES := "Nuit n° 1.\n\nTom est passé dire bonsoir. Les réverbères sont allumés. Rosalie a répondu à sa lettre. Baptiste ronfle.\n\nRien à signaler.\nIl dort."
const FEUX := ["feu", "foudre", "lumiere", "lune"]

var monde: Node
var heros: Heros
var combat: Combat
var n := 0                               # service en cours (5 : tous accomplis)
var phase := "porte"                     # porte : la page suivante attend ; fait : service en cours
var commence := false                    # on a poussé la porte bleue au moins une fois
var lampes := {}                         # réverbères rallumés
var veille := 0.0                        # secondes tenues
var bougie := 0.0                        # secondes restantes
var bougie_max := 1.0
var sans_lettre := false                 # la bougie s'est éteinte : retourner à la porte
var suivi := false                       # l'enfant suit
var recharge := 0.0
var souvenirs := 0                       # combat contre la lune : ce qu'il laisse tomber, trois remplissent la lanterne
var carnet: Carnet
var _nuit := 0.0
var nuit_forcee := false                 # mode développeur
var _jour := {}
var _tom: Node3D
var _tom_peur := 0.0
var _tom_dit := {}
var _lieu: Node3D                        # rond, lumière ou lanterne à atteindre
var _vagues := 0
var _t := 0.0
var _ceinture: Node3D
var _halo: OmniLight3D
var _leve := 0.0
var _occupe := false


func preparer_partie(m: Node, d: Dictionary) -> void:
	monde = m
	heros = m.heros
	combat = m.combat
	combat.tournee = self
	n = clampi(int(d.get("n", 0)), 0, SERVICES.size())
	phase = String(d.get("phase", "porte"))
	commence = bool(d.get("commence", false))
	for k in d.get("lampes", []):
		lampes[int(k)] = true
	sans_lettre = n == 2 and phase == "fait"
	for k in n:
		_donner(k)
	combat.magie.ecoute = impact


func etat() -> Dictionary:
	return {"n": n, "phase": phase, "commence": commence, "lampes": lampes.keys()}


## Nouveau monde : la porte et les réverbères sont posés par Monde, on remet le service en cours en place
func preparer() -> void:
	_vider()
	for k in monde.reverberes.size():
		_allumer(k, lampes.has(k) or n > 1)
	_habiter()
	if phase == "fait":
		_installer()


## La loge, après : la lettre du dessus est lue, le courrier rangé
func _habiter() -> void:
	var c: Node = monde.porte_bleue.find_child("courrier", true, false) if monde.porte_bleue else null
	if c:
		(c as Node3D).visible = not combat.boss_vaincus.has("lune")


func niveau_requis() -> int:
	return int(SERVICES[n].niveau) if n < SERVICES.size() else 0


func permise() -> bool:
	return Partie.dev or combat.niveau_heros() >= niveau_requis()


func finie() -> bool:
	return n >= SERVICES.size()


func a_la_porte() -> bool:
	if Reseau.invite():
		return false                        # la porte bleue ne s'ouvre que pour celui dont c'est le monde
	return not monde.en_bas and monde.porte_bleue != null and heros.global_position.distance_to(seuil()) < 3.4


## Devant la porte
func seuil() -> Vector3:
	return monde.porte_bleue.to_global(Vector3(-0.45, 0.1, 2.6))


func invite() -> String:
	if _occupe:
		return ""
	if a_la_porte():
		if sans_lettre:
			return "%s : REPRENDRE LA LETTRE" % Touches.nom("agir")
		return "%s : %s" % [Touches.nom("agir"), "FRAPPER" if not commence else ("TOURNER LA PAGE" if phase == "porte" and permise() and not finie() else "LIRE LE CARNET")]
	if _a_la_lanterne():
		return "%s : REPRENDRE LA LANTERNE" % Touches.nom("agir")
	return ""


func _a_la_lanterne() -> bool:
	return n == 4 and phase == "fait" and monde.en_bas and _lieu != null and _lieu.visible and heros.global_position.distance_to(_lieu.global_position) < 4.0


func agir() -> bool:
	if _occupe:
		return false
	if _a_la_lanterne():
		_accomplir()
		return true
	if not a_la_porte():
		return false
	combat.relacher()
	if not commence:
		commence = true
		Bruits.jouer(heros, "choc", heros.global_position, 1.6, -4.0)
		monde.ecran.message("Personne. La porte était ouverte. Un carnet, sur la table.", BLEU)
		combat.sauver()
	if sans_lettre:
		_prendre_lettre()
	elif finie():
		carnet.ouvrir(6 if combat.boss_vaincus.has("lune") else 5)
	elif phase == "porte" and not permise():
		monde.ecran.message("Les pages suivantes sont collées. Reviens au niveau %d." % niveau_requis(), BLEU)
		carnet.ouvrir(maxi(n - 1, 0) if n > 0 else 0)
	else:
		carnet.ouvrir(n, phase == "porte")
	return true


## La page est lue : la nuit tombe, le service commence
func demarrer() -> void:
	if phase != "porte" or finie() or not permise():
		return
	phase = "fait"
	monde.ecran.message(SERVICES[n].but, BLEU)
	Bruits.jouer(heros, "sonnette", heros.global_position, 0.7)
	_installer()
	combat.sauver()


# ---------------------------------------------------------------- les cinq services

func _vider() -> void:
	if _tom:
		_tom.queue_free()
		_tom = null
	if _lieu:
		_lieu.queue_free()
		_lieu = null
	suivi = false
	veille = 0.0
	_vagues = 0
	_tom_dit = {}


func _installer() -> void:
	_vider()
	match n:
		0:
			_tom = _flamme()
			add_child(_tom)
			_tom.global_position = monde.lieux_nuit.tom + Vector3.UP
		1:
			for k in monde.reverberes.size():
				_allumer(k, lampes.has(k))
		2:
			if not sans_lettre:
				_prendre_lettre()
		3:
			_lieu = _lanterne(1.6)
			add_child(_lieu)
			_lieu.global_position = monde.lieux_nuit.baptiste + Vector3.UP * 3.0
		4:
			_lieu = _lanterne(2.0)
			add_child(_lieu)
			_lieu.global_position = monde.envers.to_global(Cite.CHANTIER) + Vector3(0, 0.9, 0)
			_lieu.visible = false


## Une petite lumière qui a peur : l'enfant tel qu'on le voit la nuit
func _flamme() -> Node3D:
	var r := Node3D.new()
	var c := Node3D.new()
	c.name = "corps"
	r.add_child(c)
	for d in [[Vector3.ZERO, 0.3, 0.6, Color(1.0, 0.62, 0.2)], [Vector3(0, 0.3, 0), 0.19, 0.6, Color(1.0, 0.5, 0.12)], [Vector3(0.0, -0.03, 0.11), 0.21, 0.36, Color(1.0, 0.84, 0.5)]]:
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = d[1]
		s.height = d[2]
		s.radial_segments = 14
		s.rings = 7
		m.mesh = s
		m.position = d[0]
		m.material_override = _plate(d[3])
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.add_child(m)
	for x in [-0.09, 0.09]:
		var o := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.05
		s.height = 0.15
		o.mesh = s
		o.position = Vector3(x, 0.02, 0.29)
		o.material_override = _plate(Color(0.12, 0.05, 0.07))
		c.add_child(o)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.75, 0.42)
	l.omni_range = 8.0
	l.light_energy = 1.4
	r.add_child(l)
	return r


static func _plate(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m


func _lanterne(ech: float) -> Node3D:
	var r := Node3D.new()
	var m: Node3D = (load("res://assets/monde/veilleuse.glb") as PackedScene).instantiate()
	m.scale = Vector3.ONE * ech
	Toon.appliquer(m, 0.012, false)
	r.add_child(m)
	var l := OmniLight3D.new()
	l.light_color = OR
	l.omni_range = 11.0
	l.light_energy = 3.0
	r.add_child(l)
	return r


func _marcher_avec_tom(dt: float) -> void:
	var p := _tom.global_position
	var e := heros.global_position + Vector3.UP - p
	var plat := e.slide(Vector3.UP)
	_tom_peur = maxf(_tom_peur - dt, 0.0)
	for m in get_tree().get_nodes_in_group("monstres"):
		if not (m as Monstre).mort and (m as Monstre).dodo <= 0.0 and (m as Node3D).global_position.distance_to(p) < 11.0:
			_tom_peur = 0.6
	var corps: Node3D = _tom.get_node("corps")
	var tremble := Vector3(sin(_t * 41.0), 0, cos(_t * 37.0)) * (0.05 if _tom_peur > 0.0 or not suivi else 0.0)
	corps.position = tremble + Vector3.UP * sin(_t * 3.2) * 0.1
	corps.scale = Vector3.ONE * lerpf(corps.scale.x, 0.62 if _tom_peur > 0.0 else 1.0, 1.0 - exp(-dt * 6.0))
	if plat.length() > 0.2:
		corps.rotation.y = lerp_angle(corps.rotation.y, atan2(plat.x, plat.z), 1.0 - exp(-dt * 7.0))
	if not suivi:
		if plat.length() < 5.0:
			suivi = true
			_dire("tom0", "« C'est toi, le monsieur de la nuit ? Je voudrais rentrer. »")
			var o: Vector3 = monde.lieux_nuit.tom
			var d := (seuil() - o).slide(Vector3.UP).normalized()
			for k in 2:
				var g: Monstre = monde.menaces.apparaitre("gobelin", o + d.rotated(Vector3.UP, 0.25 - 0.5 * k) * 26.0, maxi(combat.niveau_heros(), 1))
				g.alerte = true
		return
	if _tom_peur > 0.0:
		_dire("tom1", "« Il y a quelque chose. Je bouge plus. »")
	elif plat.length() > 24.0:
		_dire("tom2", "« Attends-moi ! »", 9.0)
	elif plat.length() > 2.2:
		p += plat.normalized() * minf(8.6, plat.length() * 2.2) * dt
	p.y = lerpf(p.y, monde.gen.hauteur(p.x, p.z) + 1.0, 1.0 - exp(-dt * 8.0))
	_tom.global_position = p
	var q := p.distance_to(seuil())
	if q < 45.0:
		_dire("tom3", "« C'est là ! La porte bleue ! »")
	if q < 7.0:
		_accomplir()


func _dire(cle: String, t: String, repos := 9999.0) -> void:
	if _t < float(_tom_dit.get(cle, -1.0)):
		return
	_tom_dit[cle] = _t + repos
	monde.ecran.message(t, OR)


## Un sort vient de frapper quelque part : assez près d'un réverbère, et du bon élément, il le rallume
func impact(p: Vector3, elements: Array) -> void:
	if n != 1 or phase != "fait" or _occupe or not elements.any(func(x): return x in FEUX):
		return
	for k in monde.reverberes.size():
		var r: Node3D = monde.reverberes[k]
		var haut := r.to_global(Vector3(0.78, 3.2, 0))
		var pres := Geometry3D.get_closest_point_to_segment(p, r.global_position, haut)
		if not lampes.has(k) and pres.distance_to(p) < 3.2:
			lampes[k] = true
			_allumer(k, true)
			Vfx.onde(self, haut, OR, 3.0, 0.5)
			Vfx.gerbe(self, haut, "etincelles", 26, 0.9)
			Bruits.jouer(heros, "sonnette", haut, 0.8 + 0.1 * lampes.size())
			monde.ecran.message("Réverbère %d sur %d" % [lampes.size(), monde.reverberes.size()], OR)
			if lampes.size() in [2, 4]:
				# la lumière dérange ce qui vivait dans le noir
				for j in 3:
					var a := j * TAU / 3.0
					var m: Monstre = monde.menaces.apparaitre("oeil_volant", r.global_position + Vector3(cos(a), 0, sin(a)) * 7.0, maxi(combat.niveau_heros(), 2))
					m.alerte = true
			if lampes.size() >= monde.reverberes.size():
				_accomplir()
			else:
				combat.sauver()


func _allumer(k: int, oui: bool) -> void:
	var r: Node3D = monde.reverberes[k]
	var g := r.find_child("globe", true, false) as MeshInstance3D
	g.material_override = Vfx.mat_lumiere(Color(1.7, 1.45, 0.95)) if oui else null
	var l: OmniLight3D = r.get_node_or_null("feu")
	if oui and l == null:
		l = OmniLight3D.new()
		l.name = "feu"
		l.light_color = OR
		l.omni_range = 15.0
		l.light_energy = 3.0
		r.add_child(l)
		l.position = Vector3(0.78, 3.0, 0)
	elif not oui and l:
		l.queue_free()


func _prendre_lettre() -> void:
	sans_lettre = false
	bougie_max = 18.0 + seuil().distance_to(monde.lieux_nuit.rosalie) / 8.0
	bougie = bougie_max
	monde.ecran.message("La bougie est allumée. File ! Le skate va plus vite.", OR)
	Bruits.jouer(heros, "souffle_feu", heros.global_position, 2.0, -8.0)


func _porter(dt: float) -> void:
	if sans_lettre:
		return
	bougie -= dt
	if heros.global_position.distance_to(monde.lieux_nuit.rosalie) < 7.0:
		_accomplir()
	elif bougie <= 0.0:
		sans_lettre = true
		Bruits.jouer(heros, "souffle_feu", heros.global_position, 0.7)
		monde.ecran.message("La bougie s'est éteinte. Une autre t'attend à la porte bleue.", Color(0.7, 0.72, 0.85))


func _veiller(dt: float) -> void:
	var c: Vector3 = monde.lieux_nuit.baptiste
	var d := (heros.global_position - c).slide(Vector3.UP).length()
	var dedans := d < ROND
	if dedans:
		if veille == 0.0:
			_dire("bap0", "« C'est vous, Lune ? Restez un peu. »")
		veille += dt
	elif veille > 0.0:
		veille = maxf(veille - dt * 1.5, 0.01)
		_dire("bap1", "« Vous partez déjà ? »", 12.0)
	if d > 90.0:
		veille = 0.0
		_vagues = 0
		return
	if fmod(_t, 3.0) < dt and d < 60.0:
		combat.magie.cercle_runes(c + Vector3.UP * 0.1, ROND, OR if dedans else BLEU, 3.2)
	if dedans and veille > 2.0 + _vagues * 9.0 and _vagues < 5:
		_vagues += 1
		var esp: String = ["squelette", "loup", "oeil_volant", "squelette", "loup"][_vagues - 1]
		for k in 2 + _vagues / 2:
			var a := randf() * TAU
			var m: Monstre = monde.menaces.apparaitre(esp, c + Vector3(cos(a), 0, sin(a)) * randf_range(19.0, 25.0), maxi(combat.niveau_heros() - 1, 3), 60.0)
			m.alerte = true
		_dire("bap%d" % (_vagues + 1), ["Quelque chose gratte dehors.", "« J'ai entendu des pas. »", "Les ombres ont ta voix.", "« Ne me laissez pas. »", "« C'est bientôt le matin ? »"][_vagues - 1])
	if veille >= VEILLE:
		for m in get_tree().get_nodes_in_group("monstres"):
			if (m as Node3D).global_position.distance_to(c) < 40.0:
				(m as Monstre).endormir(1.0)
		_accomplir()


## Au chantier : elle brille dans les gravats, une fois le colosse à terre
func _fouiller() -> void:
	var b = monde.envers.rondes.boss.get("colosse") if monde.envers.construit else null
	var debout: bool = b != null and is_instance_valid(b) and not b.mort
	_lieu.visible = monde.en_bas and not debout and combat.boss_vaincus.has("colosse")
	_lieu.rotation.y = _t * 0.7
	_lieu.get_child(0).position.y = sin(_t * 1.6) * 0.12


## Où aller (INF : nulle part)
func cible() -> Vector3:
	if not commence or _occupe or Reseau.invite():
		return Vector3.INF
	if monde.en_bas:
		if n == 4 and phase == "fait":
			return monde.envers.to_global(Cite.CHANTIER) + Vector3.UP
		return Vector3.INF
	if n == 4 and phase == "fait":
		return monde.envers.gare.global_position
	if phase == "porte" or sans_lettre:
		return seuil() if not finie() and permise() and not a_la_porte() else Vector3.INF
	match n:
		0:
			return seuil() if suivi else monde.lieux_nuit.tom
		1:
			var best := Vector3.INF
			for k in monde.reverberes.size():
				var p: Vector3 = (monde.reverberes[k] as Node3D).global_position
				if not lampes.has(k) and (best == Vector3.INF or p.distance_to(heros.global_position) < best.distance_to(heros.global_position)):
					best = p
			return best
		2:
			return monde.lieux_nuit.rosalie
		3:
			return monde.lieux_nuit.baptiste
	return Vector3.INF


## Ligne à l'écran : [titre, texte, compte, jauge de 0 à 1 (−1 : aucune)] ; vide : rien
func ligne() -> Array:
	if not commence or _occupe or finie():
		return []
	var s: Dictionary = SERVICES[n]
	if phase == "porte":
		return ["La tournée", "Une nouvelle page à la porte bleue", "", -1.0] if permise() else []
	match n:
		0:
			return [s.titre, "Ramène-le à la porte bleue, sans courir" if suivi else s.but, "", -1.0]
		1:
			return [s.titre, "Rallume les réverbères : feu, foudre, lumière ou lune", "%d/%d" % [lampes.size(), monde.reverberes.size()], -1.0]
		2:
			return [s.titre, "Reprends une bougie à la porte bleue", "", -1.0] if sans_lettre else [s.titre, "Chez Rosalie, avant la fin de la bougie", "%d s" % ceili(bougie), bougie / bougie_max]
		3:
			return [s.titre, "Reste dans le rond de lumière", "%d s" % ceili(VEILLE - veille), veille / VEILLE] if veille > 0.0 else [s.titre, "Va veiller le vieux Baptiste", "", -1.0]
		4:
			return [s.titre, "La lanterne est au chantier" if combat.boss_vaincus.has("colosse") else "Kaitaï-09 a pris la lanterne : reprends-la", "", -1.0]
	return []


# ---------------------------------------------------------------- accompli : le souvenir, puis le don

func _accomplir() -> void:
	if _occupe:
		return
	_occupe = true
	var k := n
	var lieu := seuil()
	var face := (monde.porte_bleue as Node3D).global_rotation.y
	match k:
		1:
			var pres: Node3D = null
			for r in monde.reverberes:
				if pres == null or (r as Node3D).global_position.distance_to(heros.global_position) < pres.global_position.distance_to(heros.global_position):
					pres = r
			lieu = pres.to_global(Vector3(1.7, 0, 0.3))
			face = pres.global_rotation.y
		2, 3:
			lieu = monde.lieux_nuit["rosalie" if k == 2 else "baptiste"]
			face = monde.lieux_nuit["rosalie_face" if k == 2 else "baptiste_face"]
		4:
			lieu = _lieu.global_position - Vector3.UP * 0.9
			face = 0.4
			_lieu.visible = false
	if not monde.en_bas:
		lieu.y = maxf(monde.gen.hauteur(lieu.x, lieu.z), lieu.y - 0.4) if k in [0] else monde.gen.hauteur(lieu.x, lieu.z)
	await montrer("NUIT SANS DORMIR N° %d" % SERVICES[k].nuit, k, lieu, face, SERVICES[k].dit)
	if not is_inside_tree():
		return
	_vider()
	n = k + 1
	phase = "porte"
	_occupe = false
	_donner(k)
	if monde.envers.construit and finie():
		monde.envers.compter()
	combat.gagner_xp(SERVICES[k].xp)
	combat.pv = combat.pv_max
	combat.sauver()
	Bruits.jouer(heros, "niveau", heros.global_position)
	monde.interface.annoncer(SERVICES[k].nom, BLEU, (SERVICES[k].effet % Touches.nom("veilleuse")) if k == 4 else SERVICES[k].effet)


func _donner(k: int) -> void:
	var d: String = SERVICES[k].don
	if d == "rune":
		combat.maitrise.lune = true
	else:
		combat.dons[d] = true
	if d == "veilleuse":
		_equiper()


## Une scène : lui, trois plans, trois phrases. Le monde retient son souffle.
func montrer(titre: String, stade: int, lieu: Vector3, face: float, dits: Array, avec_monde := true) -> Veilleur:
	monde.envers.occupe = true
	monde.envers._passer = false
	monde.interface.invite = ""
	combat.relacher()
	combat._invuln = 60.0
	if heros.skate.sur:
		heros.skate.descendre()
	heros.velocity = Vector3.ZERO
	heros.fige = true
	var hordes: Array = [monde.menaces, monde.repaires, monde.envers.rondes] if avec_monde else []
	var avant := hordes.map(func(x): return [x.visible, x.process_mode] if x else [])
	for x in hordes:
		if x:
			x.visible = false
			x.process_mode = Node.PROCESS_MODE_DISABLED
	var s := Souvenir.new()
	add_child(s)
	s.ouvrir(titre)
	monde.messages._file.clear()
	monde.interface.visible = false
	monde.interface.process_mode = Node.PROCESS_MODE_DISABLED
	var v := Veilleur.new(stade)
	add_child(v)
	v.global_position = lieu
	v.rotation.y = face
	heros.visible = false
	if _tom:
		_tom.global_position = v.to_global(Vector3(0.95, 0.8, 0.5))
		(_tom.get_node("corps") as Node3D).rotation.y = face - 0.7
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 42.0
	cam.far = 3200.0
	cam.make_current()
	# de loin, puis à hauteur d'homme, puis le visage
	var plans := [[Vector3(-2.4, 1.3, 6.4), Vector3(-1.5, 1.5, 5.6), Vector3(0, 1.45, 0)], [Vector3(1.5, 1.75, 3.5), Vector3(1.1, 1.8, 3.2), Vector3(-0.15, 1.7, 0)], [Vector3(0.35, 1.95, 2.0), Vector3(0.12, 1.98, 1.65), Vector3(0.0, 1.98, 0)]]
	for i in dits.size():
		s.dire(dits[i])
		if stade >= 2:
			Bruits.jouer(cam, "murmure", v.global_position, 0.6 + 0.1 * i, -4.0)
		var t := 0.0
		var duree := 2.6 + float(String(dits[i]).length()) * 0.032
		var pl: Array = plans[mini(i, 2)]
		monde.envers._passer = false
		while t < duree and not (monde.envers._passer and t > 0.35):
			await get_tree().process_frame
			if not is_inside_tree():
				return v
			t += get_process_delta_time()
			cam.global_position = v.to_global((pl[0] as Vector3).lerp(pl[1], smoothstep(0.0, 1.0, t / duree)))
			cam.look_at(v.to_global(pl[2]), Vector3.UP)
	s.fermer()
	for i in hordes.size():
		if hordes[i]:
			hordes[i].visible = avant[i][0]
			hordes[i].process_mode = avant[i][1]
	Vfx.gerbe(self, v.global_position + Vector3.UP * 1.2, "magie", 50, 1.4, OR)
	v.queue_free()
	cam.queue_free()
	heros.visible = true
	heros.fige = false
	heros.cam.make_current()
	monde.interface.process_mode = Node.PROCESS_MODE_INHERIT
	combat._invuln = 1.5
	monde.envers.occupe = false
	return v


# ---------------------------------------------------------------- la veilleuse

func _equiper() -> void:
	if _ceinture:
		return
	_ceinture = _lanterne(0.62)
	heros.salto.add_child(_ceinture)
	_halo = _ceinture.get_child(1)


func pleine() -> bool:
	return souvenirs >= 3 if monde.envers.chez_lune else recharge <= 0.0


## Lever la lanterne : tout s'assoupit autour, et on respire
func veilleuse() -> bool:
	if not combat.dons.has("veilleuse") or _occupe or heros.fige or combat.pv <= 0.0:
		return false
	var lui = monde.envers.rondes.boss.get("lune") if monde.envers.chez_lune else null
	if not pleine():
		monde.ecran.message("La lanterne n'est pas pleine : ramasse ce qu'il laisse tomber (%d/3)" % souvenirs if lui else "La lanterne reprend sa lumière (%d s)" % ceili(recharge), OR)
		return false
	if lui and not lui.bercer():
		return false
	souvenirs = 0
	recharge = REPOS_LANTERNE
	_leve = 1.0
	var c := heros.global_position + Vector3.UP * 1.2
	heros.regarder(c + heros.modele.global_basis.z * 5.0)
	combat.soigner(combat.pv_max * 0.2)
	Vfx.flash(self, c + Vector3.UP, OR, 9.0, 26.0, 1.1)
	Vfx.onde(self, c - Vector3.UP * 0.9, OR, 14.0, 0.9)
	Vfx.gerbe(self, c + Vector3.UP * 0.8, "magie", 60, 1.8, OR)
	combat.magie.endormir(c, 14.0, 1.0)
	Bruits.jouer(heros, "sonnette", c, 0.5, 4.0)
	Bruits.jouer(heros, "sonnette", c, 0.75, 0.0)
	return true


func ramasser() -> void:
	souvenirs = mini(souvenirs + 1, 3)
	Bruits.jouer(heros, "gemme", heros.global_position, 0.7 + 0.15 * souvenirs)
	if souvenirs == 3:
		monde.ecran.message("%s : LÈVE LA LANTERNE" % Touches.nom("veilleuse"), OR)


# ---------------------------------------------------------------- la nuit

func _faire_nuit(k: float) -> void:
	var e: Environment = monde._env
	var so: DirectionalLight3D = monde._soleil
	var ciel := e.sky.sky_material as ProceduralSkyMaterial
	if _jour.is_empty():
		_jour = {"haut": ciel.sky_top_color, "bas": ciel.sky_horizon_color, "brume": e.fog_light_color, "soleil": so.light_energy, "teinte": so.light_color, "ambiance": e.ambient_light_energy, "ciel": e.background_energy_multiplier}
		ciel.sky_cover = _etoiles()
	ciel.sky_top_color = (_jour.haut as Color).lerp(Color(0.015, 0.03, 0.12), k)
	ciel.sky_horizon_color = (_jour.bas as Color).lerp(Color(0.1, 0.15, 0.36), k)
	ciel.ground_horizon_color = ciel.sky_horizon_color
	ciel.sky_cover_modulate = Color(1, 1, 1, k)
	ciel.sun_angle_max = 8.0 * (1.0 - k)
	e.fog_light_color = (_jour.brume as Color).lerp(Color(0.09, 0.13, 0.32), k)
	so.light_color = (_jour.teinte as Color).lerp(Color(0.5, 0.62, 1.0), k)
	var b: Dictionary = monde.ecran._base
	b.soleil = lerpf(_jour.soleil, 0.34, k)
	b.ambiance = lerpf(_jour.ambiance, 0.95, k)
	so.light_energy = b.soleil
	e.ambient_light_energy = b.ambiance


static func _etoiles() -> Texture2D:
	var im := Image.create(2048, 1024, false, Image.FORMAT_RGBA8)
	var r := RandomNumberGenerator.new()
	r.seed = 4000
	for i in 1500:
		var y := int(acos(r.randf_range(-0.05, 1.0)) / PI * 1024.0)
		var x := r.randi_range(1, 2046)
		var f := pow(r.randf(), 3.0)
		var c := Color(0.8, 0.87, 1.0).lerp(Color(1.0, 0.9, 0.7), r.randf())
		im.set_pixel(x, clampi(y, 0, 1023), Color(c, 0.35 + 0.65 * f))
		if f > 0.55:
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				im.set_pixel(x + d.x, clampi(y + d.y, 0, 1023), Color(c, 0.4 * f))
	return ImageTexture.create_from_image(im)


func _process(dt: float) -> void:
	if monde == null or heros == null or monde.porte_bleue == null:
		return
	_t += dt
	recharge = maxf(recharge - dt, 0.0)
	# il fait nuit pendant un service, et autour d'un souvenir
	if not monde.en_bas:
		var veut := 1.0 if nuit_forcee or phase == "fait" and not finie() and n != 4 else 0.0
		if _nuit != veut:
			_nuit = move_toward(_nuit, veut, dt / 3.0)
			_faire_nuit(smoothstep(0.0, 1.0, _nuit))
	if _ceinture:
		_leve = maxf(_leve - dt * 0.8, 0.0)
		var u := smoothstep(0.0, 0.35, _leve)
		_ceinture.position = Vector3(-0.36, -0.12, 0.02).lerp(Vector3(-0.42, 1.25, 0.3), u)
		_ceinture.rotation = Vector3(sin(_t * 2.3) * 0.12 + clampf(-heros.velocity.length() * 0.02, -0.5, 0.0) * (1.0 - u), 0, sin(_t * 1.9) * 0.1)
		_halo.light_energy = (0.7 if pleine() else 0.15) + 7.0 * u
		_halo.omni_range = 5.0 + 14.0 * u
	if _occupe or phase != "fait" or finie() or monde.envers.occupe:
		return
	match n:
		0:
			if not monde.en_bas:
				_marcher_avec_tom(dt)
		2:
			_porter(dt)
		3:
			if not monde.en_bas:
				_lieu.position.y = monde.lieux_nuit.baptiste.y + 3.0 + sin(_t * 1.3) * 0.08
				_veiller(dt)
		4:
			_fouiller()
