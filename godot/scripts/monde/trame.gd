class_name Trame
extends Node3D
## L'histoire principale : un chapitre après l'autre, du marché jusqu'au Réveil. Le fil d'or, tendu dans le ciel (Balises), montre toujours le chapitre en cours.
## On peut aller partout, dans n'importe quel ordre ; mais c'est lui qui conduit à la fin. Chacun suit son propre fil : à plusieurs,
## l'avancée est gardée avec le héros. Un boss déjà battu compte ; un boss dont ce monde n'a pas la région est passé.
## genres : parler (qui), boss (id), descendre, lit, reveil, fin

const OR := Color(1.0, 0.8, 0.16)
const ACTES := ["", "LE PAYS QU'ON RÊVE", "LA VILLE QUI NE DORT PAS", "LES TROIS PIÈCES", "LE RÉVEIL"]
const CHAPITRES := [
	{"acte": 1, "id": "fil", "genre": "parler", "qui": "maud", "titre": "Un fil qui dépasse", "but": "Parle à Maud, sur la place du marché",
		"texte": "Quelque chose brille à tes pieds, et ça part de toi. Maud, la boulangère, te regarde bizarrement depuis tout à l'heure.",
		"dits": ["Bouge pas. T'as un fil qui dépasse. Là, sur la poitrine. Un fil d'or.", "Je plaisante pas. J'ai de la farine dans les yeux, mais pas à ce point. Il traîne par terre, et il sort du village.", "Un fil qui dépasse, soit on le coupe, soit on le suit. Moi, je te conseille pas de le couper.", "Va voir Zélie, derrière. Elle regarde des choses que personne regarde."]},
	{"acte": 1, "id": "noeuds", "genre": "parler", "qui": "zelie", "titre": "Des nœuds dans le fil", "but": "Demande à Zélie où mène ton fil",
		"texte": "Zélie, l'astronome, passe ses nuits à compter des lumières trop bien alignées. Si quelqu'un peut dire où va ce fil, c'est elle.",
		"dits": ["Oh ! Un fil ! Tourne-toi. Tourne-toi encore. C'est bien ce que je pensais : il est attaché.", "J'ai suivi le tien à la lunette toute la nuit. Il fait un nœud chez chaque grande bête du pays, et ensuite… il descend.", "Personne ne descend. Il n'y a rien, en dessous. Enfin, c'est ce qu'on dit.", "Le premier nœud est chez Grosh, le roi des gobelins. Défais-le. Le fil avancera."]},
	{"acte": 1, "id": "grosh", "genre": "boss", "boss": "roi_gobelin", "titre": "Le roi qui voulait des amis", "but": "Bats Grosh, dans la prairie",
		"texte": "Il a une couronne trop grande et une armée qui a peur de lui. Le fil est coincé sous son trône."},
	{"acte": 1, "id": "chene", "genre": "boss", "boss": "chene", "titre": "Sous les racines", "but": "Bats le Vieux Chêne, en forêt",
		"texte": "Il était un jardin, avant d'être en colère. Le deuxième nœud est pris dans ses racines."},
	{"acte": 1, "id": "registre", "genre": "parler", "qui": "odilon", "titre": "La troisième colonne", "but": "Va voir le Père Odilon, devant l'église",
		"texte": "Le Père Odilon a trouvé ton nom dans son registre. Il a l'air de regretter d'avoir cherché.",
		"dits": ["Assieds-toi. J'ai trouvé ton nom dans le registre.", "Pas dans les naissances. Cette colonne-là est vide, tu le sais. Pas dans les départs non plus, rassure-toi.", "Il y a une troisième colonne. Je ne l'avais jamais vue. En haut, il est écrit « Endormis ».", "Il n'y a qu'un seul nom dessous. Le tien.", "Je ne comprends pas plus que toi. Mais l'Hydre du marais répète la même dispute depuis cent ans, et ton fil passe au milieu. Fais-la taire."]},
	{"acte": 1, "id": "hydre", "genre": "boss", "boss": "hydre", "titre": "La dispute", "but": "Bats l'Hydre, au marais",
		"texte": "On coupe une tête, deux autres répondent. Quelqu'un, quelque part, n'a jamais su s'excuser."},
	{"acte": 1, "id": "porte", "genre": "parler", "qui": "berthe", "titre": "L'immeuble gris", "but": "Parle à Berthe, à la porte du village",
		"texte": "Le fil revient en ville et s'arrête devant l'immeuble gris de la place. Berthe garde cet endroit depuis toujours. Elle ne sait plus pourquoi.",
		"dits": ["L'immeuble gris. Je me doutais que tu finirais par me demander.", "Mes ordres, c'est : personne n'y entre. Sauf que j'ai cherché qui me les avait donnés, ces ordres. J'ai pas trouvé.", "Y a un bouton. Un seul, vers le bas. Ton fil passe sous la porte.", "Je t'ai rien dit. Repos."]},
	{"acte": 1, "id": "descente", "genre": "descendre", "titre": "Un seul bouton", "but": "Prends l'ascenseur de la place du marché",
		"texte": "Un immeuble trop gris, trop droit, avec un ascenseur. Il ne monte pas."},
	{"acte": 2, "id": "hana", "genre": "parler", "qui": "hana", "titre": "Quelqu'un de reposé", "but": "Trouve Hana, dans le Vieux Quartier",
		"texte": "En bas, tout est allumé et personne ne s'arrête. Le fil mène au Vieux Quartier, chez une dame qui vend des nouilles jour et nuit.",
		"dits": ["Toi, t'as une drôle de tête. T'as l'air… comment on dit, déjà. Ma mère avait un mot. Reposé.", "Ça se voit, ici. Tout le monde te regarde. Mange, ça fera plus naturel.", "Un fil d'or ? Il y a une chambre, un peu plus loin, dehors. On a construit la rue autour, personne n'a osé la bouger.", "Y a quelqu'un dedans. Il paraît qu'il dort. Moi j'y crois pas. Personne dort."]},
	{"acte": 2, "id": "lit", "genre": "lit", "titre": "La chambre", "but": "Suis le fil jusqu'à la chambre",
		"texte": "Une chambre sans murs au milieu d'une ville sans sommeil. Le fil entre sous la couverture."},
	{"acte": 2, "id": "irene", "genre": "parler", "qui": "irene", "titre": "La machine contre le sommeil", "but": "Trouve Irène, l'ingénieure",
		"texte": "C'est toi, dans ce lit. La première personne à s'endormir ici depuis cent ans. Quelqu'un doit savoir pourquoi les autres n'y arrivent plus.",
		"dits": ["Tu as vu la chambre. Tout le monde finit par me demander, après la chambre.", "Il y a cent ans, on a construit une machine. Le Réveil. Plus de fatigue, plus de temps perdu. Il sonne encore. Si bas qu'on ne l'entend plus.", "Quand quelqu'un ne rêve plus, ça laisse un trou. Cent ans de trous. Ça a un nom, maintenant : la Nuit blanche. Elle vit dedans.", "Pour l'arrêter, il faut le remonter une dernière fois. Trois pièces : la petite aiguille, la grande, et la clé.", "La petite, c'est Kaitaï-09 qui l'a avalée, au chantier. Il démolissait. On ne lui a jamais dit d'arrêter."]},
	{"acte": 2, "id": "colosse", "genre": "boss", "boss": "colosse", "titre": "La petite aiguille", "but": "Bats Kaitaï-09, au chantier des Ateliers",
		"texte": "Un démolisseur qui a rasé son propre quartier parce que personne n'a appuyé sur « stop ». La petite aiguille est dans son ventre."},
	{"acte": 3, "id": "ryu", "genre": "boss", "boss": "ryu", "titre": "La grande aiguille", "but": "Bats Kokuryū, dans les montagnes d'en haut",
		"texte": "Le deuil que toute une ville a refusé de faire est parti se percher tout en haut du pays. Il serre la grande aiguille dans ses griffes. Il faut remonter."},
	{"acte": 3, "id": "dragon", "genre": "boss", "boss": "dragon", "titre": "La clé", "but": "Bats Tetsuryū, au belvédère d'en bas",
		"texte": "Le premier rêve qu'on a mis en machine. Il dort sur la clé du Réveil, au bout de la ville, et il ne dort pas vraiment."},
	{"acte": 4, "id": "reveil", "genre": "reveil", "titre": "Minuit moins une", "but": "Remonte le Réveil, au bout du belvédère",
		"texte": "Tu as les deux aiguilles et la clé. Derrière le belvédère, il y a cent mètres de laiton et un œil rouge. C'est l'heure."},
	{"acte": 4, "id": "fin", "genre": "fin", "titre": "Bonne nuit", "but": "",
		"texte": "Le Réveil s'est arrêté. La suite t'appartient."},
]
const YEUX := 1.45                       # hauteur des yeux du héros debout

var monde: Node
var n := 0
var fin := ""                            # la fin choisie : eteindre, rester, ou la vraie
var fil: Balises
var _t := 0.0
var _lit: Node3D
var _lit_ou := Vector3.INF
var _remontoir: Node3D
var _occupe := false
var vus := {}                            # boss dont on a déjà vu l'entrée
var cadran: Cadran                       # le deuxième secret
var _marche: Node3D                      # l'escalier de l'Olympia, une fois le jour levé
var jour := false                        # le jour s'est levé en bas (Matin) : on y vit, le village est un rêve
var reves := 0                           # nuits passées chez soi depuis
var _dormeur: Node3D
var _maison: Node3D


func preparer_partie(m: Node, d: Dictionary) -> void:
	monde = m
	n = clampi(int(d.get("n", 0)), 0, CHAPITRES.size())
	fin = String(d.get("fin", ""))
	jour = bool(d.get("jour", false))
	reves = int(d.get("reves", 0))
	for x in d.get("vus", []):
		vus[String(x)] = true
	m.combat.trame = self
	fil = Balises.new()
	fil.monde = m
	add_child(fil)
	cadran = Cadran.new()
	add_child(cadran)
	cadran.preparer(m, d.get("cadran", {}))


func etat() -> Dictionary:
	return {"n": n, "fin": fin, "cadran": cadran.etat() if cadran else {}, "vus": vus.keys(), "jour": jour, "reves": reves}


## Nouveau monde : les chemins changent
func preparer() -> void:
	if fil:
		fil.oublier()
	if cadran:
		cadran.poser()


func finie() -> bool:
	return n >= CHAPITRES.size()


func chapitre() -> Dictionary:
	if Partie.rapide:
		return {}                            # pas d'histoire en mode rapide
	return {} if finie() else CHAPITRES[n]


## [titre, consigne] pour l'écran, ou []
func ligne() -> Array:
	var c := chapitre()
	return [] if c.is_empty() or c.but == "" else [c.titre, consigne()]


func consigne() -> String:
	var c := chapitre()
	if c.is_empty():
		return ""
	var il := manque()
	if il != "":
		return "%s (conseillé : %s)" % [c.but, il]
	var bas := _en_bas(c)
	if bas != bool(monde.en_bas) and c.genre != "descendre":
		if monde.envers.chez_soi():
			return "%s (%s)" % [c.but, "réveille-toi, par l'ascenseur" if bas else "rentre dormir chez toi"]
		return "%s (l'ascenseur %s)" % [c.but, "descend" if bas else "remonte"]
	return c.but


## Le boss du chapitre en cours, ou ""
func _boss() -> String:
	var c := chapitre()
	return "reveil" if c.get("genre", "") == "reveil" else String(c.get("boss", ""))


## Le niveau conseillé tant qu'on ne l'a pas ; rien n'empêche d'y aller avant
func manque() -> String:
	return Arene.conseil(monde, _boss()) if _boss() != "" else ""


func niveau_requis() -> int:
	return int(Boss.fiche_de(_boss()).niveau) if _boss() != "" else 0


static func _en_bas(c: Dictionary) -> bool:
	match c.genre:
		"parler":
			return Paroles.GENS[c.qui].has("zone")
		"boss":
			return Boss.FICHES_BAS.has(c.boss)
		"lit", "reveil", "fin":
			return true
	return false


# ---------------------------------------------------------------- avancer

func attend(id: String) -> bool:
	var c := chapitre()
	return not c.is_empty() and c.genre == "parler" and c.qui == id


func dits() -> Array:
	return chapitre().dits


func entendu(id: String) -> void:
	if attend(id):
		avancer()


func avancer() -> void:
	if finie():
		return
	var avant: Dictionary = CHAPITRES[n]
	n += 1
	fil.oublier()
	monde.combat.gagner_xp(Specialites.xp_requise(clampi(monde.combat.niveau_heros() / 2, 1, 18)) * 0.35)
	monde.combat.sauver()
	if finie():
		return
	var c := chapitre()
	Bruits.jouer(monde.heros, "niveau", monde.heros.global_position, 0.8)
	if c.but != "":
		monde.interface.annoncer(String(ACTES[c.acte]) if c.acte != avant.acte else String(c.titre).to_upper(), OR, String(c.titre).to_upper() if c.acte != avant.acte else "LE FIL D'OR AVANCE")


func _boss_fait(id: String) -> bool:
	if monde.combat.boss_vaincus.has(id):
		return true
	return Boss.FICHES.has(id) and not monde.repaires.lieux.has(id) and not monde.repaires.lieux.is_empty()


func _process(dt: float) -> void:
	if monde == null or monde.heros == null or monde.gen == null:
		return
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.3
	var c := chapitre()
	fil.but = cible() if not Arene.dedans else Vector3.INF
	if c.is_empty() or _occupe or monde.envers.occupe or monde.dialogue.visible or monde.heros.fige:
		_ranger(c)
		return
	match c.genre:
		"boss":
			if _boss_fait(c.boss):
				avancer()
		"descendre":
			if monde.en_bas:
				avancer()
	_ranger(c)


## Les objets de l'histoire n'existent que là où il faut
func _ranger(c: Dictionary) -> void:
	var bas: bool = monde.en_bas and monde.envers.construit and not Arene.dedans
	var i := _rang("lit")
	if bas and (n >= i or jour) and _lit == null and monde.habitants.gens.has("hana"):
		_poser_lit()
	if _lit:
		_lit.visible = bas and (fin != "eteindre" or jour)
		if _dormeur and not _occupe:
			_dormeur.visible = not jour
		if jour and _maison == null:
			_batir_maison()
	if bas and n >= _rang("reveil") and _remontoir == null:
		_poser_remontoir()
	if _remontoir:
		_remontoir.visible = bas
	if bas and jour and _marche == null:
		_poser_marche()
	if bas and monde.envers and monde.envers.rondes:
		monde.envers.agrandir()
	if _marche:
		_marche.visible = bas


## Le jour levé, Monsieur Soleil attend en haut de la ville, au pied d'un escalier qui ne mène nulle part : l'Olympia (chapitre 2)
func _poser_marche() -> void:
	var e: Envers = monde.envers
	_marche = Node3D.new()
	monde.add_child(_marche)
	_marche.global_position = e.to_global(Vector3(-7.0, Cite.sol(-7.0, 5.0), 5.0))
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.95, 0.9, 0.8)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.75, 0.35)
	m.emission_energy_multiplier = 0.5
	for k in 9:
		var mi := MeshInstance3D.new()
		mi.mesh = Reveil._boite(3.2 - 0.2 * k, 0.25, 0.8)
		mi.material_override = m
		mi.position = Vector3(0, 0.15 + 0.5 * k, -0.8 * k)
		_marche.add_child(mi)
	var a := Acteur.new()
	_marche.add_child(a)
	a.installer("samourai")
	a.scale = Vector3.ONE * 1.5
	BossSoleil._vetir(a)
	a.position = Vector3(2.8, 0, 0.6)
	a.vivre(0.05, Vector3.ZERO, 0.4, true)
	monde.ecran.message("Monsieur Soleil t'attend en haut de la ville, près de l'arrivée. Il a quelque chose à te montrer.", OR)


func pres_de_la_marche() -> bool:
	return _marche != null and monde.en_bas and not Arene.dedans and not Reseau.actif and _marche.global_position.distance_to(monde.heros.global_position) < 4.5


static func _rang(id: String) -> int:
	for i in CHAPITRES.size():
		if CHAPITRES[i].id == id:
			return i
	return -1


# ---------------------------------------------------------------- où aller

## Le but dans le monde où l'on est : la chose elle-même, ou l'ascenseur qui y mène
func cible() -> Vector3:
	var c := chapitre()
	if jour and reves == 0 and monde.en_bas and _lit:      # la première nuit : le fil montre où l'on habite
		return _lit_ou
	if monde.envers == null:
		return Vector3.INF
	if c.is_empty() or c.genre == "fin":                  # l'histoire est finie ; pas tout à fait
		return Vector3.INF if not cadran.appelle() else (_ascenseur() if monde.en_bas else cadran.lieu)
	var bas := _en_bas(c)
	if c.genre == "descendre" or bas != bool(monde.en_bas):
		return _ascenseur()
	match c.genre:
		"parler":
			var g: Dictionary = monde.habitants.gens
			return g[c.qui].global_position if g.has(c.qui) else Vector3.INF
		"boss":
			var l: Dictionary = monde.envers.rondes.repaires if bas else monde.repaires.lieux
			return l.get(c.boss, Vector3.INF)
		"lit":
			return _lit_ou
		"reveil":
			return lieu_reveil()
	return Vector3.INF


func _ascenseur() -> Vector3:
	var e: Envers = monde.envers
	if monde.en_bas and e.chez_soi():
		return _lit_ou                       # on ne remonte plus qu'en rêve
	var o: Vector3 = monde.heros.global_position
	var mieux := Vector3.INF
	for a: Ascenseur in ([e.cab_depart, e.cab_village] if monde.en_bas else [e.gare]):
		if a and a.vers == ("village" if monde.en_bas else "envers"):
			var p := a.global_position + a.global_basis.z * 2.4
			if mieux == Vector3.INF or p.distance_to(o) < mieux.distance_to(o):
				mieux = p
	return mieux


func lieu_reveil() -> Vector3:
	return monde.envers.to_global(Cite.BELVEDERE + Vector3(0, 0, 14.0))


# ---------------------------------------------------------------- ce qu'on fait sur place

func _pres() -> String:
	if monde.heros.skate.sur or Arene.dedans or not monde.en_bas:
		return ""
	var o: Vector3 = monde.heros.global_position
	if _lit and _lit.visible and o.distance_to(_lit_ou) < 4.0:
		return "lit"
	if _remontoir and _remontoir.visible and o.distance_to(_remontoir.global_position) < 4.0 and not monde.heros.face_boss:
		return "reveil"
	return ""


func invite() -> String:
	if pres_de_la_marche():
		return "%s : MONTER À L'OLYMPIA" % Touches.nom("agir")
	match _pres():
		"lit" when monde.envers.chez_soi():
			return "%s : DORMIR, ET RÊVER DU VILLAGE" % Touches.nom("agir")
		"lit":
			return "%s : SOULEVER LE VOILE" % Touches.nom("agir") if chapitre().get("genre", "") == "lit" else "%s : SE REGARDER DORMIR" % Touches.nom("agir")
		"reveil":
			return "%s : REMONTER LE RÉVEIL" % Touches.nom("agir")
	return cadran.invite()


func agir() -> bool:
	if _occupe:
		return false
	if pres_de_la_marche():
		Arene.entrer(monde, "olympia")
		return true
	match _pres():
		"lit":
			if monde.envers.chez_soi():
				_dormir()
			else:
				_soulever()
			return true
		"reveil":
			if Reseau.actif:
				entrer_reveil()
			else:
				monde.defi.ouvrir("reveil")
			return true
	return cadran.agir()


func entrer_reveil() -> void:
	monde.combat.relacher()
	Arene.entrer(monde, "reveil")


# ---------------------------------------------------------------- la chambre

static func _boite(t: Vector3, p: Vector3, m: Material, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = t
	mi.mesh = b
	mi.position = p
	mi.material_override = m
	parent.add_child(mi)
	return mi


static func _mat(c: Color, rugueux := 0.8, lueur := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rugueux
	if lueur > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = lueur
	return m


func _poser_lit() -> void:
	var e: Envers = monde.envers
	var hana: Vector3 = monde.habitants.gens.hana.global_position
	# un dégagement du Vieux Quartier, pas trop loin de chez Hana
	var mieux := Vector3.INF
	var note := INF
	for p in e.cite.places:
		if Cite.zone(p[0].x, p[0].z) != 1:
			continue
		var g := e.to_global(p[0])
		var d := absf(g.distance_to(hana) - 70.0)
		if d < note and monde.habitants.gens.values().all(func(h): return h.global_position.distance_to(g) > 14.0):
			note = d
			mieux = g
	if mieux == Vector3.INF:
		mieux = hana + Vector3(8, 0, 8)
	var q := PhysicsRayQueryParameters3D.create(mieux + Vector3.UP * 5.0, mieux + Vector3.DOWN * 6.0, 1)
	var t := get_world_3d().direct_space_state.intersect_ray(q)
	if not t.is_empty():
		mieux = t.position
	_lit = Node3D.new()
	add_child(_lit)
	_lit.global_position = mieux
	var bois := _mat(Color(0.32, 0.2, 0.13), 0.6)
	var drap := _mat(Color(0.86, 0.84, 0.8), 0.95)
	var laine := _mat(Color(0.16, 0.24, 0.48), 1.0)
	_boite(Vector3(5.4, 0.12, 5.0), Vector3(0, 0.05, 0), _mat(Color(0.4, 0.27, 0.17), 0.7), _lit)
	_boite(Vector3(2.6, 0.03, 2.9), Vector3(0.1, 0.125, 1.0), _mat(Color(0.55, 0.14, 0.16), 1.0), _lit)
	_boite(Vector3(1.5, 0.3, 2.5), Vector3(0, 0.35, -0.7), bois, _lit)
	_boite(Vector3(1.6, 1.25, 0.1), Vector3(0, 0.75, -1.98), bois, _lit)
	_boite(Vector3(1.6, 0.6, 0.1), Vector3(0, 0.45, 0.58), bois, _lit)
	_boite(Vector3(1.42, 0.2, 2.4), Vector3(0, 0.56, -0.7), drap, _lit)
	_boite(Vector3(0.8, 0.16, 0.45), Vector3(0, 0.72, -1.62), drap, _lit)
	# la table de nuit, un réveil arrêté, une lampe qui n'a jamais été éteinte
	_boite(Vector3(0.5, 0.6, 0.5), Vector3(1.15, 0.4, -1.7), bois, _lit)
	_boite(Vector3(0.16, 0.16, 0.1), Vector3(1.05, 0.79, -1.55), _mat(Color(0.75, 0.55, 0.25), 0.3), _lit)
	_boite(Vector3(0.24, 0.24, 0.24), Vector3(1.25, 0.95, -1.78), _mat(Color(1.0, 0.78, 0.45), 0.6, 2.2), _lit)
	var l := OmniLight3D.new()
	l.position = Vector3(0.9, 1.7, -1.3)
	l.light_color = Color(1.0, 0.76, 0.45)
	l.light_energy = 3.0
	l.omni_range = 8.0
	_lit.add_child(l)
	# le dormeur : toi
	var d := Heros.new()
	_lit.add_child(d)
	var muette := Camera3D.new()
	d.add_child(muette)
	d.preparer(null, muette)
	d.actif = false
	d.changer_classe(monde.heros.classe)
	for a in d._tenues:
		if a:
			(a as Node3D).visible = false
	d.collision_layer = 0
	d.collision_mask = 0
	d.position = Vector3(0, 0.7, 0.05)
	d.rotation = Vector3(-PI * 0.5, 0, 0)
	d.process_mode = Node.PROCESS_MODE_DISABLED
	d.velocity = Vector3.ZERO
	for k in 12:                             # la pose de repos, les bras le long du corps
		d.au_sol = true
		d._anim = ""
		d._animer(0.1, Vector3.ZERO)
	_dormeur = d
	# un masque de nuit : il dort pour de bon
	var ba := BoneAttachment3D.new()
	d.squelette.add_child(ba)
	ba.bone_name = "tete"
	var masque := _boite(Vector3(0.42, 0.12, 0.05), Vector3.ZERO, laine, ba)
	masque.transform = d.squelette.get_bone_global_rest(d.squelette.find_bone("tete")).affine_inverse() * Transform3D(Basis.IDENTITY, Vector3(0, YEUX, 0.215))
	# la couette, son revers blanc, et la bosse des pieds
	_boite(Vector3(1.56, 0.44, 1.66), Vector3(0, 0.85, -0.2), laine, _lit)
	_boite(Vector3(1.58, 0.46, 0.24), Vector3(0, 0.86, -0.95), drap, _lit)
	_boite(Vector3(0.5, 0.14, 0.34), Vector3(0, 1.12, 0.3), laine, _lit)
	var co := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.7, 1.2, 2.7)
	f.shape = b
	f.position = Vector3(0, 0.6, -0.7)
	co.add_child(f)
	_lit.add_child(co)
	_lit_ou = mieux + Vector3(0, 0.1, 1.9)
	fil.oublier()


## On soulève le voile. C'est toi.
func _soulever() -> void:
	var premier: bool = chapitre().get("genre", "") == "lit"
	var dits_ := ["Un lit. Une lampe. Quelqu'un.", "Il respire. Le fil d'or sort de sa poitrine, traverse la rue, et finit dans la tienne.", "C'est ton visage.", "Tu es la première personne à s'être endormie ici depuis cent ans. Tout le reste, c'est ton rêve."] if premier else ["Tu dors encore. Tu as l'air bien."]
	await scene("LA CHAMBRE", _lit.global_transform, [[Vector3(3.6, 2.1, 3.4), Vector3(2.6, 1.9, 2.4), Vector3(0, 0.8, -0.8)], [Vector3(-1.9, 1.9, 0.9), Vector3(-1.4, 1.8, 0.2), Vector3(0, 0.8, -1.1)], [Vector3(-0.5, 1.75, -0.4), Vector3(-0.25, 1.6, -0.8), Vector3(0, 0.85, -1.45)], [Vector3(0.2, 2.6, -0.6), Vector3(0.6, 7.5, 1.2), Vector3(0, 0.8, -1.0)]], dits_)
	if premier:
		avancer()


# ---------------------------------------------------------------- chez soi

## Le jour levé, quelqu'un a construit des murs autour du lit. Trois : le quatrième, c'est la vue.
func _batir_maison() -> void:
	_maison = Node3D.new()
	_lit.add_child(_maison)
	var bois := _mat(Color(0.42, 0.27, 0.17), 0.7)
	var clair := _mat(Color(0.93, 0.88, 0.78), 0.95)
	var tuile := _mat(Color(0.2, 0.3, 0.42), 0.6)
	var murs := StaticBody3D.new()
	_maison.add_child(murs)
	var mur := func(t: Vector3, p: Vector3, m: Material, dur := true) -> void:
		_boite(t, p, m, _maison)
		if dur:
			var f := CollisionShape3D.new()
			var b := BoxShape3D.new()
			b.size = t
			f.shape = b
			f.position = p
			murs.add_child(f)
	mur.call(Vector3(5.6, 1.0, 0.14), Vector3(0, 0.6, -2.55), clair)
	mur.call(Vector3(5.6, 0.7, 0.14), Vector3(0, 2.95, -2.55), clair)
	for x in [-2.75, 2.75]:
		mur.call(Vector3(0.14, 3.2, 3.6), Vector3(x, 1.7, -0.75), clair)
		for z in [-2.55, 2.4]:
			mur.call(Vector3(0.2, 3.3, 0.2), Vector3(x, 1.65, z), bois)
		mur.call(Vector3(1.3, 1.4, 0.14), Vector3(x * 0.79, 1.9, -2.55), clair)
		# deux pans de toit, un peu trop grands : il pleut beaucoup, ou plutôt il pleuvait
		var pan := _boite(Vector3(3.6, 0.14, 6.6), Vector3(x * 0.58, 3.95, 0.0), tuile, _maison)
		pan.rotation.z = -0.42 * signf(x)
	_boite(Vector3(0.24, 0.2, 6.7), Vector3(0, 4.62, 0), bois, _maison)
	_boite(Vector3(5.7, 0.2, 0.2), Vector3(0, 3.25, 2.4), bois, _maison)
	# une plante, une chaise, une tasse : on compte rester
	_boite(Vector3(0.5, 0.08, 0.5), Vector3(-1.9, 0.6, 0.5), bois, _maison)
	_boite(Vector3(0.5, 0.7, 0.07), Vector3(-1.9, 0.95, 0.27), bois, _maison)
	for q in [Vector2(-2.1, 0.3), Vector2(-1.7, 0.3), Vector2(-2.1, 0.7), Vector2(-1.7, 0.7)]:
		_boite(Vector3(0.06, 0.5, 0.06), Vector3(q.x, 0.33, q.y), bois, _maison)
	_boite(Vector3(0.32, 0.36, 0.32), Vector3(2.2, 0.3, 1.9), _mat(Color(0.72, 0.36, 0.22), 0.9), _maison)
	for k in 6:
		var f := _boite(Vector3(0.12, 0.7, 0.03), Vector3(2.2, 0.8, 1.9) + Vector3(sin(k * 1.05), 0, cos(k * 1.05)) * 0.12, _mat(Color(0.25, 0.55, 0.25), 0.9), _maison)
		f.rotation = Vector3(cos(k * 1.05) * 0.4, k * 1.05, -sin(k * 1.05) * 0.4)
	_boite(Vector3(2.3, 0.56, 0.08), Vector3(0, 3.62, 2.5), bois, _maison)
	var t := Label3D.new()
	t.text = "CHEZ TOI"
	t.font = ThemeOnirique.gras()
	t.font_size = 96
	t.pixel_size = 0.0042
	t.outline_size = 0
	t.modulate = Color(1.0, 0.86, 0.45)
	t.position = Vector3(0, 3.62, 2.56)
	_maison.add_child(t)


const DORMIR := [["Tu te couches. Dehors, il fait jour. C'est la première fois que tu fermes les yeux exprès.", "Le village est toujours là. Il t'attend, comme tous les rêves qu'on aime bien."],
	["Tu fermes les yeux."], ["Cinq minutes. Pas plus."], ["Bonne nuit, en plein jour."], ["Le fil d'or remonte tout seul."]]

## Le héros dans son lit : la même pose que celui qu'on avait trouvé là
func _dormir() -> void:
	var e: Envers = monde.envers
	var l: Array = DORMIR[0] if reves == 0 else DORMIR[1 + randi() % (DORMIR.size() - 1)]
	if _dormeur:
		(_dormeur as Heros).changer_classe(monde.heros.classe)
		for a in (_dormeur as Heros)._tenues:
			if a:
				(a as Node3D).visible = false
		_dormeur.visible = true
	Bruits.jouer(monde.heros, "murmure", monde.heros.global_position, 0.6, 0.0)
	await scene("CHEZ TOI", _lit.global_transform, [[Vector3(1.9, 2.3, 1.7), Vector3(1.4, 2.1, 1.1), Vector3(0, 0.8, -1.0)], [Vector3(0.1, 2.2, -0.2), Vector3(0.05, 1.8, -0.7), Vector3(0, 0.75, -1.5)]], l)
	if not is_inside_tree():
		return
	e.occupe = true
	monde.heros.fige = true
	if e.voile.k > 1.99:
		e.voile.k = 0.0
	await e.voile.aller(1.0, 0.8)
	reves += 1
	fil.oublier()
	e.sortir()
	var h: Heros = monde.heros
	h.global_position = Vector3(0, monde.gen.hauteur(0, 32) + 0.6, 32)
	h.velocity = Vector3.ZERO
	h._cap = PI
	h.yaw_cam = 0.0
	h.pitch_cam = -0.1
	h.sans_lissage()
	h.pivot_cam.global_position = h.global_position + Vector3.UP * 1.55
	h.fige = false
	h.cam.make_current()
	e.occupe = false
	monde.combat.sauver()
	e.voile.aller(2.0, 1.2)
	monde.interface.annoncer("LE PAYS QU'ON RÊVE", OR, "L'ASCENSEUR TE RÉVEILLERA")


## On ouvre les yeux chez soi (le rideau est baissé, la ville est là). Sert aussi au chargement d'une partie.
func au_lit() -> void:
	var e: Envers = monde.envers
	var h: Heros = monde.heros
	e.occupe = true
	h.fige = true
	h.visible = true
	h.gravite_nette(Vector3.UP)
	var t := 0.0
	h.global_position = e.to_global(Vector3(0, 0.4, 12))
	h.velocity = Vector3.ZERO
	e.occupe = false                        # les habitants ne s'installent que si rien n'est en cours (Habitants)
	while _lit == null and t < 6.0:         # la chambre se pose quand la ville et ses habitants sont là
		await get_tree().process_frame
		if not is_inside_tree():
			return
		t += get_process_delta_time()
	if _lit:
		h.global_position = _lit_ou + Vector3(0, 0.3, 0.2)
		e._sur = e.to_local(h.global_position)
	h._cap = 0.0
	h.yaw_cam = PI
	h.pitch_cam = -0.05
	h.sans_lissage()
	h.pivot_cam.global_position = h.global_position + Vector3.UP * 1.55
	h.cam.make_current()
	h.fige = false
	e.occupe = false
	await get_tree().process_frame
	e.voile.aller(2.0, 1.0)
	monde.interface.annoncer("BONJOUR", OR, "IL FAIT JOUR SUR LA VILLE DU DESSOUS")


## Une partie où le jour s'est levé : on se réveille en bas
func commencer_en_bas() -> void:
	var e: Envers = monde.envers
	e.occupe = true
	monde.heros.fige = true
	e.voile.k = 1.0
	await e.batir()
	e.entrer()
	await au_lit()


## Une petite scène : bandes noires, une phrase par plan. plans : [départ, arrivée, regard] dans le repère de base
func scene(titre: String, base: Transform3D, plans: Array, phrases: Array) -> void:
	_occupe = true
	var e: Envers = monde.envers
	e.occupe = true
	e._passer = false
	monde.interface.invite = ""
	monde.combat.relacher()
	monde.combat._invuln = 60.0
	monde.heros.velocity = Vector3.ZERO
	monde.heros.fige = true
	monde.heros.visible = false
	monde.messages._file.clear()
	monde.interface.visible = false
	monde.interface.process_mode = Node.PROCESS_MODE_DISABLED
	var s := Souvenir.new()
	add_child(s)
	s.ouvrir(titre)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 45.0
	cam.far = 3200.0
	cam.make_current()
	for i in phrases.size():
		var pl: Array = plans[mini(i, plans.size() - 1)]
		var duree := 3.0
		var carte: Entree = null
		if phrases[i] is Dictionary:           # le nom d'un boss, en grand
			s.dire("")
			carte = Entree.montrer(self, phrases[i])
		else:
			s.dire(phrases[i])
			duree = 2.4 + String(phrases[i]).length() * 0.034
		if pl.size() > 3 and (pl[3] as Callable).is_valid() and i < plans.size():
			(pl[3] as Callable).call()
		var remue: float = pl[4] if pl.size() > 4 else 0.0
		var t := 0.0
		e._passer = false
		while t < duree and not (e._passer and t > 0.35):
			cam.global_position = base * (pl[0] as Vector3).lerp(pl[1], smoothstep(0.0, 1.0, t / duree))
			cam.look_at(base * (pl[2] as Vector3), Vector3.UP)
			if remue > 0.0:
				cam.h_offset = sin(t * 47.0) * 0.06 * remue
				cam.v_offset = cos(t * 53.0) * 0.06 * remue
			else:
				cam.h_offset = 0.0
				cam.v_offset = 0.0
			await get_tree().process_frame
			if not is_inside_tree():
				return
			t += get_process_delta_time()
		if carte:
			carte.fermer()
	s.fermer()
	cam.queue_free()
	monde.heros.visible = true
	monde.heros.fige = false
	monde.heros.cam.make_current()
	monde.interface.process_mode = Node.PROCESS_MODE_INHERIT
	monde.combat._invuln = 1.5
	e.occupe = false
	_occupe = false


# ---------------------------------------------------------------- le remontoir

func _poser_remontoir() -> void:
	_remontoir = Node3D.new()
	add_child(_remontoir)
	_remontoir.global_position = lieu_reveil()
	var laiton := _mat(Color(0.78, 0.52, 0.22), 0.35)
	laiton.metallic = 0.5
	var noir := _mat(Color(0.12, 0.12, 0.15), 0.5)
	var tube := func(r: float, r2: float, h: float, p: Vector3, m: Material, rot := Vector3.ZERO) -> void:
		var mi := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.bottom_radius = r
		c.top_radius = r2
		c.height = h
		mi.mesh = c
		mi.position = p
		mi.rotation = rot
		mi.material_override = m
		_remontoir.add_child(mi)
	tube.call(0.95, 0.8, 0.3, Vector3(0, 0.15, 0), noir)
	tube.call(0.32, 0.26, 1.1, Vector3(0, 0.8, 0), laiton)
	tube.call(0.55, 0.55, 0.12, Vector3(0, 1.4, 0), noir)
	# la clé : deux ailes, comme au dos d'un jouet
	for x in [-0.34, 0.34]:
		tube.call(0.32, 0.32, 0.1, Vector3(x, 1.95, 0), laiton, Vector3(PI * 0.5, 0, 0))
	tube.call(0.08, 0.08, 0.6, Vector3(0, 1.68, 0), laiton)
	var l := OmniLight3D.new()
	l.position = Vector3(0, 2.6, 0.8)
	l.light_color = OR
	l.light_energy = 3.0
	l.omni_range = 9.0
	_remontoir.add_child(l)


# ---------------------------------------------------------------- la fin

## Le Réveil s'est tu : on choisit. La troisième porte n'apparaît qu'à qui a couché quelqu'un.
func denouement() -> void:
	if chapitre().get("genre", "") == "reveil":
		avancer()
	var e := EcranFin.new()
	e.monde = monde
	e.complet = monde.combat.boss_vaincus.has("lune")
	monde.interface.get_parent().get_parent().add_child(e)
	fin = await e.choisi
	if chapitre().get("genre", "") == "fin":
		n = CHAPITRES.size()
	monde.combat.sauver()
