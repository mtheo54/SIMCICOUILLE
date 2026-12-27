class_name Monde
extends Node3D
## Le MONDE DU DESSUS : construit à partir d'une graine (GenMonde), avec le kit low poly de tools/blender/make_monde.py.
## Terrain à facettes en tronçons de 80 m, eau, végétation par biome (MultiMesh par région de 320 m),
## ville fortifiée au centre (remparts, tours, portes, château, église, place du marché, maisons),
## hameaux le long des routes, moulins dans les champs, îles flottantes.
##
## Pour l'instant on le parcourt en caméra libre (le personnage en troisième personne viendra à l'étape suivante) :
##   souris : regarder (clic pour capturer la souris, Échap pour la libérer) · ZQSD / WASD : voler
##   Espace / Ctrl : monter / descendre · Maj : vite · R : nouveau monde (nouvelle graine) · M : carte
## Ligne de commande : -- --graine=1234 · --captures=<dossier>

const TRONCON := 20                    # facettes par côté d'un tronçon de terrain (20 × 4 m = 80 m)
const REGION := 320.0                  # côté d'une région de végétation (m)

## Végétation en deux étages par case de 4 m : HAUT (arbres, gros rochers…) puis BAS (sous-bois, fleurs, cailloux…).
## [objet, probabilité par case, échelle min, échelle max]
const HAUT := {
	GenMonde.B.PRAIRIE: [["arbre_rond", 0.03, 0.8, 1.3], ["arbre_haut", 0.02, 0.8, 1.3], ["chene_geant", 0.006, 0.8, 1.2], ["cerisier", 0.01, 0.8, 1.2],
		["bouleau", 0.012, 0.8, 1.3], ["buisson", 0.035, 0.7, 1.3], ["buisson_fleuri", 0.025, 0.7, 1.2], ["rocher", 0.008, 0.5, 1.4]],
	GenMonde.B.FORET: [["arbre_rond", 0.14, 0.9, 1.5], ["arbre_haut", 0.14, 0.9, 1.6], ["chene_geant", 0.035, 0.8, 1.3], ["arbre_automne", 0.06, 0.9, 1.4],
		["bouleau", 0.06, 0.9, 1.4], ["sapin", 0.05, 0.8, 1.5], ["buisson", 0.05, 0.7, 1.3], ["rocher", 0.01, 0.5, 1.5]],
	GenMonde.B.MARAIS: [["saule", 0.06, 0.8, 1.3], ["arbre_sombre", 0.08, 0.8, 1.4], ["arbre_mort", 0.05, 0.8, 1.5], ["champi_geant_t", 0.01, 0.6, 1.2],
		["buisson", 0.04, 0.7, 1.2]],
	GenMonde.B.DESERT: [["cactus", 0.035, 0.7, 1.6], ["rocher_desert", 0.02, 0.6, 1.8], ["arbre_mort", 0.006, 0.7, 1.2]],
	GenMonde.B.TOUNDRA: [["sapin_neige", 0.14, 0.8, 1.6], ["rocher_neige", 0.02, 0.6, 1.6], ["arbre_mort", 0.01, 0.7, 1.2], ["bouleau", 0.02, 0.7, 1.1]],
	GenMonde.B.MONTAGNE: [["sapin", 0.09, 0.8, 1.6], ["rocher", 0.04, 0.6, 2.0], ["rocher_grand", 0.012, 0.6, 1.6], ["bouleau", 0.015, 0.8, 1.2]],
	GenMonde.B.ENCHANTEE: [["champi_geant", 0.06, 0.7, 1.7], ["champi_geant_t", 0.07, 0.7, 1.6], ["cristaux", 0.04, 0.6, 1.9],
		["arbre_magique", 0.07, 0.8, 1.5], ["arbre_sombre", 0.03, 0.8, 1.4]],
}
const BAS := {
	GenMonde.B.PRAIRIE: [["fleurs", 0.18, 0.8, 1.5], ["herbe_haute", 0.14, 0.7, 1.3], ["pierres", 0.02, 0.7, 1.4], ["champignons", 0.006, 0.8, 1.3]],
	GenMonde.B.FORET: [["fougere", 0.32, 0.7, 1.6], ["buisson", 0.04, 0.6, 1.1], ["champignons", 0.04, 0.8, 1.4], ["souche", 0.025, 0.7, 1.3],
		["tronc_couche", 0.015, 0.7, 1.2], ["pierres", 0.03, 0.7, 1.4], ["herbe_haute", 0.1, 0.6, 1.1], ["fleurs", 0.04, 0.7, 1.2]],
	GenMonde.B.MARAIS: [["roseaux", 0.12, 0.8, 1.4], ["herbe_haute", 0.15, 0.8, 1.5], ["fougere", 0.08, 0.7, 1.4], ["champignons", 0.04, 0.8, 1.4],
		["souche", 0.02, 0.7, 1.2], ["tronc_couche", 0.02, 0.7, 1.2]],
	GenMonde.B.DESERT: [["pierres", 0.05, 0.7, 1.6], ["herbe_haute", 0.01, 0.5, 0.9]],
	GenMonde.B.TOUNDRA: [["pierres", 0.04, 0.7, 1.5], ["herbe_haute", 0.02, 0.5, 0.9]],
	GenMonde.B.MONTAGNE: [["pierres", 0.08, 0.7, 1.8], ["herbe_haute", 0.12, 0.6, 1.0], ["fleurs", 0.06, 0.6, 1.1], ["fougere", 0.05, 0.6, 1.2]],
	GenMonde.B.ENCHANTEE: [["fleurs", 0.18, 0.8, 1.6], ["champignons", 0.08, 0.8, 1.6], ["fougere", 0.06, 0.7, 1.4], ["herbe_haute", 0.05, 0.7, 1.2]],
}
## distance d'affichage et contour par objet (par défaut : 1000 m, contour)
const PORTEE := {"fleurs": 140.0, "herbe_haute": 140.0, "pierres": 120.0, "champignons": 110.0, "fougere": 200.0, "souche": 260.0,
	"tronc_couche": 300.0, "buisson": 380.0, "buisson_fleuri": 380.0, "roseaux": 220.0, "nenuphar": 220.0}
const SANS_CONTOUR := ["fleurs", "herbe_haute", "pierres", "champignons", "roseaux", "nenuphar", "fougere"]
## Faune par biome : [espèce, poids, taille du groupe min, max]
const FAUNE := {
	GenMonde.B.PRAIRIE: [["lapin", 3.0, 1, 3], ["renard", 1.0, 1, 1], ["cerf", 1.0, 2, 3]],
	GenMonde.B.FORET: [["cerf", 3.0, 2, 4], ["sanglier", 2.0, 1, 3], ["renard", 1.5, 1, 1], ["ours", 0.6, 1, 1], ["lapin", 1.5, 1, 2]],
	GenMonde.B.MARAIS: [["sanglier", 2.0, 1, 3], ["lapin", 1.0, 1, 2]],
	GenMonde.B.DESERT: [["lapin", 1.0, 1, 2], ["renard", 0.5, 1, 1]],
	GenMonde.B.TOUNDRA: [["renard", 1.5, 1, 2], ["cerf", 1.5, 2, 3]],
	GenMonde.B.MONTAGNE: [["cerf", 1.5, 1, 3], ["ours", 1.0, 1, 1], ["lapin", 1.0, 1, 2]],
	GenMonde.B.ENCHANTEE: [["lapin", 2.0, 2, 3], ["cerf", 2.0, 1, 3]],
}
## objets solides (rayon de collision à l'échelle 1)
const SOLIDES := {"arbre_rond": 0.3, "arbre_haut": 0.3, "arbre_automne": 0.3, "arbre_sombre": 0.35, "chene_geant": 0.35, "bouleau": 0.2,
	"saule": 0.45, "cerisier": 0.3, "arbre_magique": 0.35, "sapin": 0.3, "sapin_neige": 0.3, "arbre_mort": 0.25, "cactus": 0.35,
	"palmier": 0.25, "rocher": 1.1, "rocher_grand": 2.6, "rocher_desert": 1.7, "rocher_neige": 1.9, "champi_geant": 0.5,
	"champi_geant_t": 0.4, "cristaux": 0.6, "souche": 0.5, "tronc_couche": 0.4}
## ceux-là gardent leur vraie forme (enveloppe du modèle) : on monte dessus, on ne bute pas sur du vide
const EXACTS := ["rocher", "rocher_grand", "rocher_desert", "rocher_neige", "cristaux", "souche", "tronc_couche"]
const LUEUR_MAX := 0.55
const NB_ANIMAUX := 55
const NB_NUEES := 7
const MAISONS := ["maison_a", "maison_b", "maison_c", "maison_a", "maison_b", "maison_c", "maison_pierre"]

var gen: GenMonde
var cam: Camera3D
var hud: Label
var carte: TextureRect
var _decor: Node3D
var _scenes := {}
var _meshes := {}
var _formes := {}                      # nom -> [[forme de collision, transformation]]
var _iles: Array = []                  # [noeud, hauteur de base, phase]
var _pales: Array[Node3D] = []
## bâtiments et petits objets immobiles : dessinés ensemble, par coin de ville (voir Leger.Fonte)
const FONDUS := ["rempart", "tour", "donjon", "eglise", "puits", "echoppe_r", "echoppe_b", "tonneau", "caisse", "lanterne", "charrette", "moulin", "porte_ville"]
## objets dispersés dans le monde, dont rien ne change les matières : chacun en une seule pièce (Leger.souder)
const SOUDES := ["ile_flottante", "pilier_ruine", "arche_ruine", "totem_gobelin", "autel", "cristaux", "champi_geant", "champi_geant_t", "tremplin", "barre_skate"]
var _a_fondre: Array[Node3D] = []
var _traits: Array[MeshInstance3D] = []     # leurs contours
var _yaw := 0.0
var _pitch := -0.3
var _t := 0.0
var _batis: Array = []                 # [position Vector2, rayon] des bâtiments déjà posés
var herbe: Herbe
var arbres: Arbres
var _env: Environment
var _we: WorldEnvironment
var envers: Envers                     # le monde à l'envers, sous la ville
var en_bas := false
var menu: MenuJeu
var _banc := -1.0                      # banc d'essai : temps écoulé (−1 : pas en cours)
var _banc_ips: Array[float] = []
var _soleil: DirectionalLight3D
var nuages: Nuages
var heros: Heros
var combat: Combat
var magie: Magie
var sorts: Sorts
var ecran: EffetsEcran
var menaces: Menaces
var interface: HudMonde
var messages: HudMonde.Messages
var forge: Forge
var fiche: Fiche
var sanctuaires: Array[Sanctuaire] = []
var tableau: Node3D                    # panneau des quêtes, place du marché
var quetes: Quetes
var repaires: Repaires
var mines: Mines
var rails: Array = []                  # [a, b] : barres à glisser en skate
var journal: Journal
var grimoire: Grimoire
var dialogue: Dialogue
var ecran_clan: EcranClan
var habitants: Habitants
var missions: Missions
var tournee: Tournee                    # les services de nuit de Monsieur Lune
var carnet: Carnet
var trame: Trame                        # l'histoire principale et son fil d'or
var surprises: Surprises                # coffres, colporteur, bête immense, étoile, arches
var fkc: QueteFKC                       # stand FKC, employé et mini-boss Gérard en skate
var emotes: Emotes                      # roue d'emotes (Y)
var familier: Familier                  # compagnon flottant
var synergies: Synergies                # attaques combinées double classe (Alt)
var evenements: EvenementsMonde         # événements mondiaux aléatoires
var plaque: Plaque                     # au milieu de la place : elle monte au palais du ciel (chapitre 2)
var premiers_pas: PremiersPas          # la leçon des premières minutes, tant qu'elle dure
var porte_bleue: Node3D
var reverberes: Array[Node3D] = []
var lieux_nuit := {}                   # tom, rosalie, baptiste (et leur façade)
var _lieux: Array[Vector2] = []        # emplacements des sanctuaires
var defi: EcranDefi                      # avant un boss : forme, difficulté, relique
var rapide: Rapide                     # le mode rapide (Partie.rapide)
var galerie: Galerie                   # galerie des boss (Partie.galerie)
var dev: ModeDev                       # mode développeur (Partie.dev)
var libre := false                     # F1 : caméra libre (survol), sinon on joue le héros
var cam_cote: Camera3D                 # captures : vue de côté sur le héros
var _troncs: Array = []                # [x, z, rayon] des troncs et rochers (collisions)
var _animaux: Array[Animal] = []
var _nuees: Array = []                 # [centre Vector3, Array[Animal]]
var _t_faune := 0.0
var _t_musique := 0.0
var _rng_faune := RandomNumberGenerator.new()


func _ready() -> void:
	Qualite.charger()
	Difficulte.regler_alertes()
	Qualite.fenetre()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF     # ce qui bouge à chaque image n'en a pas besoin ; le héros le remet
	var graine := Partie.graine if Partie.graine >= 0 else randi() % 100000
	var dossier := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--graine="):
			graine = int(a.substr(9))
		elif a.begins_with("--captures="):
			dossier = a.substr(11)
	_environnement()
	cam = Camera3D.new()
	cam.fov = 70.0
	cam.far = 3000.0
	add_child(cam)
	_interface()
	menu = MenuJeu.new()
	menu.monde = self
	add_child(menu)
	defi = EcranDefi.new()
	defi.monde = self
	add_child(defi)
	construire(graine)
	if Partie.dev:
		dev = ModeDev.new()
		add_child(dev)
		dev.preparer(self)
	elif Partie.galerie:
		galerie = Galerie.new()
		add_child(galerie)
		galerie.preparer(self)
	elif Partie.rapide:
		rapide = Rapide.new()
		add_child(rapide)
		rapide.preparer(self)
	if dossier != "":
		_captures(dossier)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if Prechauffe.utile(self):
			await Prechauffe.new().jouer(self)
			if not Eveil.a_jouer(self) and (Partie.libre() or not envers.chez_soi()):
				envers.voile.aller(2.0, 0.8)
		if Eveil.a_jouer(self):
			var ev := Eveil.new()
			add_child(ev)
			ev.jouer(self)
			envers.voile.k = 2.0
		elif envers.chez_soi() and not Partie.libre():
			trame.commencer_en_bas()
		elif Partie.dev:
			_essayer()
		elif galerie:
			galerie.ouvrir()
	Partie.nouvelle = false
	if rapide:
		rapide.partir()


## Raccourci du créateur, au lancement seulement : « -- --dev --essai=fete » (la fin de Monsieur Soleil) ou « --essai=jour » (la ville au matin)
func _essayer() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--essai=") and not has_meta("essai"):
			set_meta("essai", true)
			await get_tree().create_timer(2.5).timeout
			combat.boss_vaincus["lune"] = 1
			combat.boss_vaincus["soleil"] = 1
			if a == "--essai=jour":
				trame.jour = true
				trame.commencer_en_bas()
			elif a == "--essai=fete":
				Illusion.jouer(self)


# ---------------------------------------------------------------------------------------------- construction

func construire(graine: int) -> void:
	if _decor:
		_decor.queue_free()
	_decor = Node3D.new()
	_decor.name = "Decor"
	add_child(_decor)
	_iles.clear()
	_pales.clear()
	_a_fondre.clear()
	_traits.clear()
	_batis.clear()
	rails.clear()
	reverberes.clear()
	lieux_nuit = {}
	_animaux.clear()
	_nuees.clear()
	_troncs.clear()
	_vegetaux.clear()
	gen = GenMonde.new(graine)
	gen.generer()
	var t0 := Time.get_ticks_msec()
	_terrain()
	_eau()
	_ville()
	_campagne()
	_fondre()
	_choisir_sanctuaires()
	if repaires == null:
		repaires = Repaires.new()
		add_child(repaires)
	repaires.choisir(self)
	if mines == null:
		mines = Mines.new()
		add_child(mines)
	mines.choisir(self)
	_cascades()
	_vegetation()
	_iles_flottantes()
	if herbe == null:
		herbe = Herbe.new()
		add_child(herbe)
	herbe.preparer(gen)
	_rng_faune.seed = graine + 99
	appliquer_qualite()
	_collisions_vegetation()
	# le héros apparaît sur la place du marché
	if heros == null:
		heros = Heros.new()
		add_child(heros)
		heros.preparer(gen, cam)
		heros.changer_classe(Partie.classe)
		_combat()
	else:
		heros.gen = gen
	heros.global_position = Vector3(0, gen.hauteur(0, 32) + 1.0, 32)
	heros.velocity = Vector3.ZERO
	heros.yaw_cam = 0.0
	if libre:
		basculer_libre()
	combat.graine = graine
	menaces.preparer(gen, heros, combat, magie)
	sanctuaires.clear()
	for i in _lieux.size():
		var s := Sanctuaire.new()
		_decor.add_child(s)
		s.preparer(self, Runes.PARCHEMINS[i], _lieux[i])
		sanctuaires.append(s)
	repaires.decorer()
	mines.decorer()
	heros.skate.rails = rails
	quetes.preparer(self)
	missions.preparer(self)
	habitants.preparer(self)
	if surprises:
		surprises.queue_free()
	surprises = Surprises.new()
	add_child(surprises)
	surprises.preparer(self)
	combat.talents.surprises = surprises
	if fkc:
		fkc.queue_free()
	fkc = QueteFKC.new()
	add_child(fkc)
	fkc.preparer(self)
	for x in [emotes, familier, synergies, evenements, plaque]:
		if is_instance_valid(x):
			(x as Node).queue_free()
	emotes = Emotes.new(); add_child(emotes); emotes.preparer(self); heros.emotes = emotes
	familier = Familier.new(); add_child(familier); familier.preparer(self)
	synergies = Synergies.new(); add_child(synergies); synergies.preparer(self)
	evenements = EvenementsMonde.new(); add_child(evenements); evenements.preparer(self)
	plaque = Plaque.new(); add_child(plaque); plaque.preparer(self, false); plaque.position = _sol(PLACE, 0.02)
	if envers == null:
		envers = Envers.new()
		add_child(envers)
		envers.preparer(self)
		envers.record = combat.record_descente
		envers.etoiles_gardees = combat.etoiles
		envers.records_skate = combat.records_skate
		for i in combat.eclats_cite:
			envers.pris[int(i)] = true
		combat.envers = envers
		heros.refuge = envers.relever
	elif en_bas:
		envers.sortir()
	tournee.preparer()
	trame.preparer()
	envers.gare = _poste
	_poste.preparer(heros, "envers", true)
	print("monde construit en %d ms" % (Time.get_ticks_msec() - t0))
	_carte()
	Reseau.monde_pret(self)


func _exit_tree() -> void:
	Reseau.monde_ferme(self)


## Tout ce qui sert au combat : magie, effets d'écran, monstres, interface, Forge et fiche
func _combat() -> void:
	sorts = Sorts.new()
	add_child(sorts)
	magie = Magie.new()
	add_child(magie)
	ecran = EffetsEcran.new()
	add_child(ecran)
	ecran.preparer(heros, _env, _soleil)
	sorts.arene = ecran
	sorts.lanceur = heros
	magie.sorts = sorts
	magie.arene = ecran
	magie.lanceur = heros
	Bruits.preparer()
	combat = Combat.new()
	add_child(combat)
	combat.preparer(heros, cam, sorts, magie, ecran)
	heros.combat = combat
	menaces = Menaces.new()
	add_child(menaces)
	quetes = Quetes.new()
	add_child(quetes)
	quetes.charger(Partie.reprise.get("quetes", {}))
	combat.quetes = quetes
	missions = Missions.new()
	add_child(missions)
	missions.charger(Partie.reprise.get("missions", {}))
	combat.missions = missions
	combat.calculer_stats()
	combat.pv = combat.pv_max
	habitants = Habitants.new()
	habitants.missions = missions
	add_child(habitants)
	var cl := CanvasLayer.new()
	cl.layer = 6
	add_child(cl)
	interface = HudMonde.new()
	interface.monde = self
	interface.combat = combat
	interface.heros = heros
	cl.add_child(interface)
	ecran.hud = interface
	var cl2 := CanvasLayer.new()
	cl2.layer = 8
	add_child(cl2)
	forge = Forge.new()
	fiche = Fiche.new()
	for p in [forge, fiche]:
		p.joueur = combat
		p.monde = true
		cl2.add_child(p)
	journal = Journal.new()
	journal.monde = self
	cl2.add_child(journal)
	grimoire = Grimoire.new()
	grimoire.monde = self
	cl2.add_child(grimoire)
	ecran_clan = EcranClan.new()
	ecran_clan.monde = self
	cl2.add_child(ecran_clan)
	carnet = Carnet.new()
	carnet.monde = self
	cl2.add_child(carnet)
	dialogue = Dialogue.new()
	dialogue.monde = self
	cl2.add_child(dialogue)
	messages = HudMonde.Messages.new()
	cl2.add_child(messages)
	tournee = Tournee.new()
	add_child(tournee)
	tournee.carnet = carnet
	tournee.preparer_partie(self, Partie.reprise.get("tournee", {}))
	trame = Trame.new()
	add_child(trame)
	trame.preparer_partie(self, Partie.reprise.get("trame", {}))
	Partie.reprise = {}


## Cinq ruines loin de la ville et loin les unes des autres, sur un replat (avant la végétation, qui les évite)
func _choisir_sanctuaires() -> void:
	_lieux.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = gen.graine + 71
	var ecart := 330.0
	for essai in 6000:
		if _lieux.size() >= Runes.PARCHEMINS.size():
			break
		if essai % 1000 == 999:
			ecart *= 0.75
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(300.0, 640.0)
		var ok := absf(p.x) < 650.0 and absf(p.y) < 650.0 and _libre(p, 20.0)
		for q in _lieux:
			ok = ok and q.distance_to(p) > ecart
		if not ok or gen.marque[gen.idx(p.x, p.y)] in [1, 2, 3, 4]:
			continue
		var h0 := gen.hauteur(p.x, p.y)
		for k in 8:
			var e := p + Vector2.from_angle(k * TAU / 8.0) * (5.0 if k % 2 else 12.0)
			var he := gen.hauteur(e.x, e.y)
			ok = ok and absf(he - h0) < (1.1 if k % 2 else 4.0) and he > GenMonde.NIVEAU_EAU + 1.0
		if ok:
			_lieux.append(p)
			_batis.append([p, 14.0])


func _terrain() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/terrain_toon.gdshader")
	var nb := (GenMonde.N - 1) / TRONCON
	var N := GenMonde.N
	_troncons.clear()
	_sol_proche(mat)
	var demi := GenMonde.TAILLE * 0.5
	var taille_t := TRONCON * GenMonde.PAS
	for cj in nb:
		for ci in nb:
			# trois paliers : facettes de 4 m (près), 8 m, 16 m (loin) ; placés à leur vrai centre pour que visibility_range mesure la vraie distance
			var centre_t := Vector3(-demi + (ci + 0.5) * taille_t, 0.0, -demi + (cj + 0.5) * taille_t)
			var paliers: Array[MeshInstance3D] = []
			for niv in 3:
				var mi := MeshInstance3D.new()
				mi.position = centre_t
				mi.mesh = _troncon(ci, cj, 1 << niv, centre_t)
				mi.material_override = mat
				mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
				if niv > 0:
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_decor.add_child(mi)
				paliers.append(mi)
			_troncons.append(paliers)
	_portees_terrain()
	# collision : mêmes triangles exacts que le maillage visuel (diagonale a-d, sans déformation d'échelle sous Jolt)
	var corps := StaticBody3D.new()
	corps.set_meta("relief", true)       # la caméra ne regarde pas à travers une colline (Heros._degager)
	for cj in nb:
		for ci in nb:
			var faces := PackedVector3Array()
			faces.resize(TRONCON * TRONCON * 6)
			var idx_f := 0
			var i0 := ci * TRONCON
			var j0 := cj * TRONCON
			for j in range(j0, j0 + TRONCON):
				for i in range(i0, i0 + TRONCON):
					var k := j * N + i
					var a := Vector3(-demi + i * GenMonde.PAS, gen.h[k], -demi + j * GenMonde.PAS)
					var b := Vector3(a.x + GenMonde.PAS, gen.h[k + 1], a.z)
					var c := Vector3(a.x, gen.h[k + N], a.z + GenMonde.PAS)
					var d := Vector3(a.x + GenMonde.PAS, gen.h[k + N + 1], a.z + GenMonde.PAS)
					faces[idx_f] = a
					faces[idx_f + 1] = b
					faces[idx_f + 2] = d
					faces[idx_f + 3] = a
					faces[idx_f + 4] = d
					faces[idx_f + 5] = c
					idx_f += 6
			var cs := CollisionShape3D.new()
			var tr := ConcavePolygonShape3D.new()
			tr.backface_collision = true
			tr.set_faces(faces)
			cs.shape = tr
			corps.add_child(cs)
	_decor.add_child(corps)


var sol: MeshInstance3D
var _mat_sol: ShaderMaterial
var _troncons: Array = []              # [MeshInstance3D × 3] par tronçon de terrain
var _vegetaux: Array = []              # [MultiMeshInstance3D, portée de base, rôle] : "pres", "loin", "seul"


## Un tronçon de terrain, une facette tous les « saut » sommets (1 = 4 m, 2 = 8 m, 4 = 16 m), centré sur « origine »
func _troncon(ci: int, cj: int, saut: int, origine := Vector3.ZERO) -> ArrayMesh:
	var N := GenMonde.N
	var demi := GenMonde.TAILLE * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := GenMonde.PAS * saut
	var i0 := ci * TRONCON
	var j0 := cj * TRONCON
	for j in range(j0, j0 + TRONCON, saut):
		for i in range(i0, i0 + TRONCON, saut):
			var k := j * N + i
			var kb := k + saut
			var kc := k + N * saut
			var kd := kc + saut
			var a := Vector3(-demi + i * GenMonde.PAS - origine.x, gen.h[k], -demi + j * GenMonde.PAS - origine.z)
			var b := Vector3(a.x + p, gen.h[kb], a.z)
			var c := Vector3(a.x, gen.h[kc], a.z + p)
			var d := Vector3(a.x + p, gen.h[kd], a.z + p)
			var ns := [gen.normale(i, j), gen.normale(i + saut, j), gen.normale(i, j + saut), gen.normale(i + saut, j + saut)]
			_tri(st, a, b, d, ns[0], ns[1], ns[3])
			_tri(st, a, d, c, ns[0], ns[3], ns[2])
	if saut > 1:
		# jupe sur les quatre bords
		var bords := []
		for t in range(0, TRONCON, saut):
			bords.append([Vector2i(i0 + t, j0), Vector2i(i0 + t + saut, j0)])
			bords.append([Vector2i(i0 + TRONCON, j0 + t), Vector2i(i0 + TRONCON, j0 + t + saut)])
			bords.append([Vector2i(i0 + t + saut, j0 + TRONCON), Vector2i(i0 + t, j0 + TRONCON)])
			bords.append([Vector2i(i0, j0 + t + saut), Vector2i(i0, j0 + t)])
		for e in bords:
			var u: Vector2i = e[0]
			var w: Vector2i = e[1]
			var hu: float = gen.h[u.y * N + u.x]
			var hw: float = gen.h[w.y * N + w.x]
			var pu := Vector3(-demi + u.x * GenMonde.PAS - origine.x, hu, -demi + u.y * GenMonde.PAS - origine.z)
			var pw := Vector3(-demi + w.x * GenMonde.PAS - origine.x, hw, -demi + w.y * GenMonde.PAS - origine.z)
			var bas := Vector3.DOWN * 6.0
			for v in [pu, pw, pw + bas, pu, pw + bas, pu + bas]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	return st.commit()


## Portées des paliers du terrain selon la qualité (léger recouvrement pour éviter tout trou entre paliers)
func _portees_terrain() -> void:
	var r: float = maxf(float(Qualite.v("lod_terrain")), 120.0)
	for paliers in _troncons:
		var a: MeshInstance3D = paliers[0]
		var b: MeshInstance3D = paliers[1]
		var c: MeshInstance3D = paliers[2]
		a.visibility_range_begin = 0.0
		a.visibility_range_end = r + 18.0
		b.visibility_range_begin = maxf(r - 12.0, 0.0)
		b.visibility_range_end = r * 3.0 + 30.0
		c.visibility_range_begin = maxf(r * 3.0 - 18.0, 0.0)
		c.visibility_range_end = 0.0


## Applique la qualité choisie à tout le monde (sans le regénérer)
func appliquer_qualite() -> void:
	Qualite.appliquer(get_viewport(), envers.env if en_bas else _env, _soleil, cam)
	nuages.regler(Qualite.v("nuages"))
	nuages.montrer(not en_bas)
	if en_bas:
		envers.regler()
	_portees_terrain()
	_regler_sol()
	var ra: float = Qualite.v("portee_arbres")
	var rl: float = Qualite.v("lod_arbres")
	var sb: float = Qualite.v("portee_sous_bois")
	for e in _vegetaux:
		var mmi: MultiMeshInstance3D = e[0]
		if not is_instance_valid(mmi):
			continue
		var base: float = e[1]
		match String(e[2]):
			"pres":
				mmi.visibility_range_end = rl
			"loin":
				mmi.visibility_range_begin = rl
				mmi.visibility_range_end = ra
			_:
				mmi.visibility_range_end = minf(base * sb, ra) if base < 1000.0 else ra
	for t in _traits:                     # case de 40 m : sa diagonale en plus
		t.visibility_range_end = float(Qualite.v("contour")) + 45.0
	for t in get_tree().get_nodes_in_group("contours"):
		(t as GeometryInstance3D).visibility_range_end = float(Qualite.v("contour")) + float(t.get_meta("marge"))
	if herbe:
		herbe.regler(Qualite.v("herbe_rayon"), Qualite.v("herbe_densite"))
	if arbres:
		arbres.regler(Qualite.v("arbres_complets"))
	if cam:
		cam.fov = Qualite.o.champ_vision


## Un triangle : la normale mêle la facette (style low poly) et le relief lissé (on sent les volumes)
func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3) -> void:
	var n := (c - a).cross(b - a).normalized()
	for v in [[a, na], [b, nb], [c, nc]]:
		st.set_normal(n.lerp(v[1], 0.55).normalized())
		st.add_vertex(v[0])


## Cartes du monde données aux deux matériaux du sol, et maillage fin (vrai relief) qui suit le joueur
func _sol_proche(mat: ShaderMaterial) -> void:
	_mat_sol = ShaderMaterial.new()
	_mat_sol.shader = load("res://shaders/sol_proche.gdshader")
	var t := gen.textures()
	for m in [mat, _mat_sol]:
		for nom in t:
			m.set_shader_parameter(nom, t[nom])
		m.set_shader_parameter("taille", GenMonde.TAILLE)
		m.set_shader_parameter("pas", GenMonde.PAS)
	sol = MeshInstance3D.new()
	sol.material_override = _mat_sol
	sol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_decor.add_child(sol)


func _regler_sol() -> void:
	var r: float = Qualite.v("sol_rayon")
	sol.visible = r > 0.0
	if r <= 0.0:
		return
	var pm := PlaneMesh.new()
	pm.size = Vector2(r, r) * 2.0
	pm.subdivide_width = int(r * 2.0 / float(Qualite.v("sol_maille"))) - 1
	pm.subdivide_depth = pm.subdivide_width
	sol.mesh = pm
	sol.custom_aabb = AABB(Vector3(-r, -100, -r), Vector3(r * 2.0, 400, r * 2.0))
	_mat_sol.set_shader_parameter("rayon", r)


func _suivre_sol(pos: Vector3) -> void:
	if sol:
		# la grille avance par mètres entiers : les bosses restent fixes sous les pieds
		sol.position = Vector3(roundf(pos.x), 0.0, roundf(pos.z))


func _eau() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(GenMonde.TAILLE, GenMonde.TAILLE)
	pm.subdivide_width = 160
	pm.subdivide_depth = 160
	mi.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/eau_toon.gdshader")
	mi.material_override = m
	mi.position.y = GenMonde.NIVEAU_EAU
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_decor.add_child(mi)


# ---------------------------------------------------------------------------------------------- kit

func _scene(nom: String) -> PackedScene:
	if not _scenes.has(nom):
		_scenes[nom] = load("res://assets/monde/%s.glb" % nom)
	return _scenes[nom]


## Pose un objet du kit (en dessin animé), base au sol ; rend le nœud
func poser(nom: String, pos: Vector3, rot_y := 0.0, echelle := 1.0, collision := true) -> Node3D:
	if Arbres.existe(nom):
		var arbre := Arbres.seul(nom)
		_decor.add_child(arbre)
		arbre.position = pos
		arbre.rotation.y = rot_y
		arbre.scale = Vector3.ONE * echelle
		if collision and SOLIDES.has(nom):
			var tronc := StaticBody3D.new()
			var fut := CollisionShape3D.new()
			var cyl := CylinderShape3D.new()
			cyl.radius = float(SOLIDES[nom])
			cyl.height = 5.0
			fut.shape = cyl
			fut.position.y = 2.5
			tronc.add_child(fut)
			arbre.add_child(tronc)
		return arbre
	var n: Node3D = _scene(nom).instantiate()
	_decor.add_child(n)
	n.position = pos
	n.rotation.y = rot_y
	n.scale = Vector3.ONE * echelle
	Toon.appliquer(n, 0.02, false)
	if nom in FONDUS or nom in MAISONS:
		_a_fondre.append(n)
	for p in n.find_children("pales", "Node3D", true, false):
		_pales.append(p)
	if collision:
		# forme exacte (les triangles du modèle) : on passe sous les arches et les portes, on monte sur les toits
		var corps := StaticBody3D.new()
		var formes: Array = _formes.get(nom, [])
		if formes.is_empty():
			for mi in n.find_children("*", "MeshInstance3D", true, false):
				if String(mi.name).begins_with("pales") or String(mi.get_parent().name).begins_with("pales"):
					continue
				var tr := (mi as MeshInstance3D).mesh.create_trimesh_shape()
				tr.backface_collision = true
				formes.append([tr, n.global_transform.affine_inverse() * (mi as Node3D).global_transform])
			_formes[nom] = formes
		for f in formes:
			var cs := CollisionShape3D.new()
			cs.shape = f[0]
			cs.transform = f[1]
			corps.add_child(cs)
		n.add_child(corps)
	if nom in SOUDES:
		Leger.souder(n)
	return n


func _fondre() -> void:
	var f := Leger.Fonte.new()
	var base := _decor.global_transform.affine_inverse()
	for n in _a_fondre:
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			if not (String(mi.name).begins_with("pales") or String(mi.get_parent().name).begins_with("pales")):
				f.ajouter(mi, base)
	_a_fondre.clear()
	_traits = f.finir(_decor)


## Pose orientée par une base complète (remparts, portes)
func poser_base(nom: String, pos: Vector3, base: Basis) -> Node3D:
	var n := poser(nom, pos, 0.0, 1.0, true)
	n.basis = base
	return n


func _mesh_toon(nom: String, contour: bool) -> Mesh:
	var cle := nom + (":c" if contour else "")
	if _meshes.has(cle):
		return _meshes[cle]
	var n: Node3D = _scene(nom).instantiate()
	var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	Toon.lisser(mi.mesh)
	var m: Mesh = mi.mesh.duplicate()
	for i in m.get_surface_count():
		var src := mi.get_active_material(i)
		var t: Material = Toon._toon(src, mi.mesh, 0.015, false, true)
		if not contour and t is ShaderMaterial:
			t = (t as ShaderMaterial).duplicate()
			t.next_pass = null
		if t is ShaderMaterial and nom.begins_with("fougere"):
			t = t.duplicate()                    # des feuilles toutes minces : le liseré de lumière les blanchirait
			t.set_shader_parameter("bord", 0.0)
			t.set_shader_parameter("brillance", 0.0)
			t.set_shader_parameter("couleur", Color(0.2, 0.42, 0.13) if i == 0 else Color(0.12, 0.32, 0.14))
		if t is ShaderMaterial:
			var fl = (t as ShaderMaterial).get_shader_parameter("force_lueur")
			if fl != null and float(fl) > LUEUR_MAX:      # en plein jour, plus fort virait au blanc pur
				t.set_shader_parameter("force_lueur", LUEUR_MAX)
		m.surface_set_material(i, t)
	n.free()
	_meshes[cle] = m
	return m


func _libre(p: Vector2, r: float) -> bool:
	for b in _batis:
		if p.distance_to(b[0]) < r + float(b[1]):
			return false
	return true


## Vrai si un cercle (p, r) empiète sur une rue pavée, la place, une porte ou une route de campagne
func _sur_voie(p: Vector2, r: float) -> bool:
	if p.distance_to(Vector2(0, 18)) < 20.0 + r:
		return true
	for g in gen.portes:
		if p.distance_to(g[0]) < 8.5 + r:
			return true
	for rue in gen.rues:
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, rue[0], rue[1])) < 4.2 + r:
			return true
	for route in gen.routes:
		for i in range((route as Array).size() - 1):
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, route[i], route[i + 1])) < 3.4 + r:
				return true
	return false


func _sol(p: Vector2, enfonce := 0.3) -> Vector3:
	return Vector3(p.x, gen.hauteur(p.x, p.y) - enfonce, p.y)


# ---------------------------------------------------------------------------------------------- ville

func _ville() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = gen.graine + 17
	var R := GenMonde.R_VILLE
	var nt := 16
	var angles: Array[float] = []
	for k in nt:
		angles.append(k * TAU / nt + PI / nt)
	var portes_ang: Array[float] = []
	for p in gen.portes:
		portes_ang.append(float(p[1]))
	for k in nt:
		var a0 := angles[k]
		var a1 := angles[(k + 1) % nt]
		var p0 := Vector2(sin(a0), cos(a0)) * R
		var p1 := Vector2(sin(a1), cos(a1)) * R
		poser("tour", _sol(p0, 0.5), a0, 1.0)
		_batis.append([p0, 4.0])
		var milieu := (p0 + p1) * 0.5
		var porte := false
		var am := a0 + PI / nt
		for ap in portes_ang:
			if absf(angle_difference(am, ap)) < 0.05:
				porte = true
		var dirn := (p1 - p0).normalized()
		var ext := milieu.normalized()
		if porte:
			var z_ext := Vector3(ext.x, 0, ext.y)
			var b := Basis(Vector3.UP.cross(z_ext), Vector3.UP, z_ext)
			poser_base("porte_ville", _sol(milieu, 0.4), b)
			_batis.append([milieu, 7.0])
			_mur(p0 + dirn * 3.4, milieu - dirn * 6.2, ext)
			_mur(milieu + dirn * 6.2, p1 - dirn * 3.4, ext)
		else:
			_mur(p0 + dirn * 3.4, p1 - dirn * 3.4, ext)
	# château sur sa butte, église, place du marché
	poser("donjon", _sol(Vector2(0, -52), 0.6), 0.0)
	_batis.append([Vector2(0, -52), 13.0])
	var place := PLACE
	var pe := Vector2(40, 10)
	poser("eglise", _sol(pe, 0.4), atan2(place.x - pe.x, place.y - pe.y))
	_batis.append([pe, 12.0])
	_batis.append([place, 20.0])
	_ascenseur()
	poser("puits", _sol(place + Vector2(-8.2, 4.6), 0.1), 0.3)
	tableau = poser("tableau_quetes", _sol(place + Vector2(4.6, 6.5), 0.1), 0.45)
	_punaiser()
	for k in 7:
		var a := k * TAU / 7 + 0.2
		var q := place + Vector2(sin(a), cos(a)) * 13.0
		poser("echoppe_r" if k % 2 == 0 else "echoppe_b", _sol(q, 0.1), a + PI)
	for k in 4:
		var a := k * TAU / 4 + 0.6
		poser("lanterne", _sol(place + Vector2(sin(a), cos(a)) * 19.0, 0.1), a, 1.0, false)
	_skatepark()
	_porte_bleue(place)
	poser("charrette", _sol(place + Vector2(-6, -15), 0.1), 1.2, 1.0, true)
	# maisons le long des rues, façade vers la rue
	for r in gen.rues:
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		var L := a.distance_to(b)
		var d := (b - a).normalized()
		var n := Vector2(-d.y, d.x)
		var s := 10.0
		while s < L - 6.0:
			for cote in [-1.0, 1.0]:
				var p: Vector2 = a + d * s + n * cote * 9.5
				if _libre(p, 4.8) and not _sur_voie(p, 4.8) and p.length() < R - 10.0:
					var face: Vector2 = -n * cote
					_maison(p, atan2(face.x, face.y) + rng.randf_range(-0.08, 0.08), rng)
			s += rng.randf_range(8.5, 10.5)
	# puis le reste de la ville, un peu de travers comme les vraies vieilles villes
	var essais := 0
	while essais < 900:
		essais += 1
		var a := rng.randf() * TAU
		var rr := sqrt(rng.randf()) * (R - 10.0)
		var p := Vector2(sin(a), cos(a)) * rr
		if _sur_voie(p, 4.8) or not _libre(p, 4.8):
			continue
		var vers := (place - p).normalized()
		_maison(p, atan2(vers.x, vers.y) + rng.randf_range(-0.5, 0.5), rng)
	_reverberes()
	print("ville : %d bâtiments" % _batis.size())


## Cinq avis sur le panneau, un sceau de la couleur de chaque quête
func _punaiser() -> void:
	var recto := Node3D.new()
	recto.rotation.y = PI                    # côté place
	tableau.add_child(recto)
	for i in 5:
		var f := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.44 + 0.05 * (i % 3), 0.58 - 0.05 * (i % 2), 0.012)
		f.mesh = b
		f.material_override = Talents._mat(Color(0.97, 0.93, 0.82).darkened(0.04 * (i % 3)), 0.0, 0.0)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		recto.add_child(f)
		f.position = Vector3(-1.0 + i * 0.5, 1.56 + (0.1 if i % 2 else -0.06), AVIS_Z + 0.004 * i)
		f.rotation.z = [0.07, -0.05, 0.03, -0.09, 0.05][i]
		for l in 5:
			var t := MeshInstance3D.new()
			var tb := BoxMesh.new()
			tb.size = Vector3(b.size.x * [0.62, 0.74, 0.7, 0.76, 0.4][l], 0.035 if l == 0 else 0.016, 0.004)
			t.mesh = tb
			t.material_override = Talents._mat(Color(0.2, 0.16, 0.2) if l == 0 else Color(0.5, 0.44, 0.42), 0.0, 0.0)
			t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			f.add_child(t)
			t.position = Vector3(0 if l < 4 else -b.size.x * 0.17, 0.15 - l * 0.07 - (0.03 if l else 0.0), 0.008)
		var s := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.055
		c.bottom_radius = 0.06
		c.height = 0.02
		c.radial_segments = 8
		s.mesh = c
		s.material_override = Talents._mat(Quetes.COULEURS[i], 0.0, 0.25)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.add_child(s)
		s.position = Vector3(b.size.x * 0.3, -b.size.y * 0.34, 0.012)
		s.rotation.x = PI * 0.5


## La loge de Monsieur Lune : dans un coin de la ville, façade vers la place, à l'écart des rues
func _porte_bleue(place: Vector2) -> void:
	for d in [33.0, 37.0, 41.0, 46.0, 52.0]:
		for g in [0.0, 0.22, -0.22, 0.4, -0.4, PI * 0.5, -PI * 0.5, 2.6, -2.6]:
			var p: Vector2 = place + Vector2(sin(g), cos(g)) * float(d)
			if p.length() > GenMonde.R_VILLE - 14.0 or not _libre(p, 4.8) or _sur_voie(p, 4.8) or gen.pente(p.x, p.y) > 0.3:
				continue
			var v := (place - p).normalized()
			porte_bleue = poser("porte_bleue", _sol(p, 0.12), atan2(v.x, v.y))
			_batis.append([p, 4.6])
			_batis.append([p + v * 5.0, 2.5])      # le seuil reste dégagé
			return


## Cinq réverbères éteints, un par rue. Personne ne les a rallumés depuis longtemps.
func _reverberes() -> void:
	for i in mini(gen.rues.size(), 5):
		var a: Vector2 = gen.rues[i][0]
		var b: Vector2 = gen.rues[i][1]
		var d := (b - a).normalized()
		var n := Vector2(-d.y, d.x) * (1.0 if i % 2 else -1.0)
		var p := a.lerp(b, 0.52) + n * 4.3
		reverberes.append(poser("reverbere", _sol(p, 0.1), atan2(n.y, -n.x), 1.0, true))


## Hors des murs : l'endroit où l'enfant s'est perdu, la maison de Rosalie au bout d'une route, celle de Baptiste près d'une autre
func _lieux_de_nuit() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = gen.graine + 4000
	for l in [["tom", 0, 9, 7.0, 3.0], ["baptiste", 1, 14, 16.0, 11.0], ["rosalie", 2, 40, 14.0, 6.0], ["ysolde", 3, 16, 15.0, 10.0]]:
		var route: Array = gen.routes[int(l[1]) % gen.routes.size()]
		var mieux := Vector2.INF
		var bord := Vector2.INF
		var i0 := mini(int(l[2]), route.size() - 3)
		for pas in route.size():
			var i := i0 + (pas / 2 if pas % 2 else -pas / 2)
			if i < 4 or i >= route.size() - 1 or mieux != Vector2.INF:
				continue
			var o: Vector2 = route[i]
			var n := ((route[i + 1] as Vector2) - o).normalized().orthogonal()
			for c in [1.0, -1.0]:
				var p := o + n * float(l[3]) * float(c)
				var r_voie := 3.0 if l[0] == "tom" else 5.2
				if gen.hauteur(p.x, p.y) > GenMonde.NIVEAU_EAU + 1.0 and gen.pente(p.x, p.y) < 0.45 and _libre(p, float(l[4])) and not _sur_voie(p, r_voie):
					mieux = p
					bord = o
					break
		if mieux == Vector2.INF:
			var n0 := ((route[mini(i0 + 1, route.size() - 1)] as Vector2) - (route[maxi(i0 - 1, 0)] as Vector2)).normalized().orthogonal()
			mieux = route[i0] + n0 * maxf(float(l[3]), 10.0)
			bord = route[i0]
		var v := (bord - mieux).normalized()
		var devant := mieux
		if l[0] != "tom":
			_maison(mieux, atan2(v.x, v.y), rng)
			devant = mieux + v * 6.5
			poser("lanterne", _sol(devant + v.orthogonal() * 3.5, 0.1), 0.0, 1.0, false)
		_batis.append([devant, 3.0])
		lieux_nuit[l[0]] = _sol(devant, 0.0)
		lieux_nuit[l[0] + "_face"] = atan2(v.x, v.y)


## L'ascenseur du monde à l'envers, en bordure de la place du marché
const AVIS_Z := 0.09                     # devant la planche du panneau
const POSTE := Vector2(-26.5, 16.5)
const PLACE := Vector2(0, 18)            # le milieu de la ville du dessus

func _ascenseur() -> void:
	var a := Ascenseur.new()
	_decor.add_child(a)
	var h := -INF
	for d in [Vector2(3.8, 0), Vector2(3.8, 3), Vector2(3.8, -3), Vector2(0, 0)]:
		h = maxf(h, gen.hauteur(POSTE.x + d.x, POSTE.y + d.y))
	a.position = Vector3(POSTE.x, h + 0.04, POSTE.y)
	a.rotation.y = PI * 0.5                # portes vers la place
	_batis.append([POSTE, 7.0])
	_poste = a


var _poste: Ascenseur


## Passe d'un monde à l'autre : on cache et on endort ce qui ne sert plus
func basculer_dessous(oui: bool) -> void:
	en_bas = oui
	nuages.montrer(not oui)
	heros.dessous = oui
	_decor.visible = not oui
	herbe.visible = not oui
	for n in [menaces, repaires]:
		n.visible = not oui
		n.process_mode = Node.PROCESS_MODE_DISABLED if oui else Node.PROCESS_MODE_INHERIT
	_we.environment = envers.env if oui else _env
	ouvrir_carte(false)
	appliquer_qualite()
	Reseau.zone(1 if oui else 0)


## Barres de chaque module, dans son repère
const BARRES := {"barre_skate": [[Vector3(0, 0.66, -4), Vector3(0, 0.66, 4)]],
	"bloc_skate": [[Vector3(-2.2, 1.03, -2), Vector3(-2.2, 1.03, 2)], [Vector3(2.2, 1.03, -2), Vector3(2.2, 1.03, 2)]],
	"demi_lune": [[Vector3(-5, 2.7, -5.47), Vector3(5, 2.7, -5.47)], [Vector3(-5, 2.7, 5.47), Vector3(5, 2.7, 5.47)]]}


func _module(nom: String, p: Vector2, rot: float, haut := 0.0) -> void:
	var n := poser(nom, _sol(p, -haut), rot)
	if nom == "demi_lune":
		# le contour dessiné déborderait dans le creux de la courbe
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			for i in (mi as MeshInstance3D).mesh.get_surface_count():
				var t := (mi as MeshInstance3D).get_surface_override_material(i)
				if t:
					t = t.duplicate()
					t.next_pass = null
					(mi as MeshInstance3D).set_surface_override_material(i, t)
	for b in BARRES.get(nom, []):
		rails.append([n.transform * (b[0] as Vector3), n.transform * (b[1] as Vector3)])


## Le skatepark des remparts : half-pipe, table, tremplins et barres, à côté de la porte sud-est
func _skatepark() -> void:
	var a := PI * 0.25 - 0.34
	var c := Vector2(sin(a), cos(a)) * 119.0
	var t := Vector2(cos(a), -sin(a))              # le long du rempart
	var r := Vector2(sin(a), cos(a))
	var rot := atan2(t.x, t.y)
	_batis.append([c, 24.0])
	_module("demi_lune", c - t * 17.0, rot, 0.05)
	_module("bloc_skate", c + t * 1.0 - r * 2.0, rot)
	_module("barre_skate", c + t * 1.0 + r * 5.0, rot)
	_module("tremplin", c + t * 12.0 + r * 5.0, rot + PI)
	_module("tremplin", c + t * 13.0 - r * 2.0, rot + PI)
	_module("barre_skate", c + t * 21.0 - r * 2.0, rot)
	poser("lanterne", _sol(c - r * 7.0, 0.1), a, 1.0, false)
	poser("lanterne", _sol(c + r * 9.0 + t * 8.0, 0.1), a, 1.0, false)
	# une barre au bord de quelques rues
	for i in range(1, gen.rues.size(), 3):
		var p0: Vector2 = gen.rues[i][0]
		var p1: Vector2 = gen.rues[i][1]
		if p0.distance_to(p1) > 24.0:
			var d := (p1 - p0).normalized()
			_module("barre_skate", (p0 + p1) * 0.5 + Vector2(-d.y, d.x) * 2.2, atan2(d.x, d.y))


## Des tremplins et des barres le long des routes, pour voyager en skate
func _routes_skate() -> void:
	for route in gen.routes:
		var k := 0
		for i in range(18, (route as Array).size() - 2, 22):
			var p: Vector2 = route[i]
			var d: Vector2 = (route[i + 1] - route[i - 1]).normalized()
			var h0 := gen.hauteur(p.x, p.y)
			var av := p + d * 4.0
			var ar := p - d * 4.0
			if absf(gen.hauteur(av.x, av.y) - h0) > 0.8 or absf(gen.hauteur(ar.x, ar.y) - h0) > 0.8 or h0 < GenMonde.NIVEAU_EAU + 0.6:
				continue
			k += 1
			_module("tremplin" if k % 2 else "barre_skate", p + Vector2(-d.y, d.x) * 1.5, atan2(d.x, d.y))


func _mur(a: Vector2, b: Vector2, ext: Vector2) -> void:
	var L := a.distance_to(b)
	if L < 1.0:
		return
	var n := int(ceil(L / 12.0))
	var d := (b - a) / n
	var x := Vector3(d.x, 0, d.y).normalized()
	var z := x.cross(Vector3.UP)
	if z.dot(Vector3(ext.x, 0, ext.y)) < 0.0:
		x = -x
		z = -z
	for i in n:
		var m := a + d * (i + 0.5)
		var bas := Basis(x * (d.length() / 12.0), Vector3.UP, z)
		poser_base("rempart", _sol(m, 0.8), bas)


func _maison(p: Vector2, rot: float, rng: RandomNumberGenerator) -> void:
	var nom: String = MAISONS[rng.randi() % MAISONS.size()]
	poser(nom, _sol(p, 0.25), rot, rng.randf_range(0.9, 1.1))
	_batis.append([p, 4.6])
	if rng.randf() < 0.35:
		var c := p + Vector2(sin(rot + 1.2), cos(rot + 1.2)) * 4.0
		if _libre(c, 1.0) and not _sur_voie(c, 1.4):
			poser("tonneau" if rng.randf() < 0.5 else "caisse", _sol(c, 0.05), rng.randf() * TAU)


# ---------------------------------------------------------------------------------------------- campagne

func _campagne() -> void:
	_routes_skate()
	var rng := RandomNumberGenerator.new()
	rng.seed = gen.graine + 29
	# moulins dans les champs
	var moulins := 0
	var essais := 0
	while moulins < 4 and essais < 400:
		essais += 1
		var a := rng.randf() * TAU
		var p := Vector2(sin(a), cos(a)) * rng.randf_range(170.0, 300.0)
		var k := gen.idx(p.x, p.y)
		if gen.marque[k] != 4 or gen.pente(p.x, p.y) > 0.25 or not _libre(p, 30.0) or _sur_voie(p, 7.0):
			continue
		poser("moulin", _sol(p, 0.3), rng.randf() * TAU)
		_batis.append([p, 6.0])
		moulins += 1
	# hameaux le long des routes
	for route in gen.routes:
		if route.size() < 30:
			continue
		var centre: Vector2 = route[rng.randi_range(22, mini(40, route.size() - 1))]
		var prec: Vector2 = route[maxi(route.find(centre) - 1, 0)]
		var d := (centre - prec).normalized()
		var n := Vector2(-d.y, d.x)
		for k in rng.randi_range(3, 6):
			var p := centre + d * rng.randf_range(-25.0, 25.0) + n * (rng.randf_range(9.0, 16.0) * (1.0 if k % 2 == 0 else -1.0))
			if gen.hauteur(p.x, p.y) < GenMonde.NIVEAU_EAU + 1.0 or gen.pente(p.x, p.y) > 0.45 or not _libre(p, 5.2) or _sur_voie(p, 5.2):
				continue
			var face := (centre - p).normalized()
			_maison(p, atan2(face.x, face.y), rng)
		var pp := centre + n * 6.5
		if _libre(pp, 2.5) and not _sur_voie(pp, 2.5):
			poser("puits", _sol(pp, 0.1), 0.0)
			_batis.append([pp, 2.0])
	_lieux_de_nuit()
	# lanternes le long des routes près de la ville
	for route in gen.routes:
		for i in range(2, mini(route.size(), 26), 4):
			var p: Vector2 = route[i]
			var q: Vector2 = route[i - 1]
			var n := (p - q).normalized()
			var l := p + Vector2(-n.y, n.x) * 4.6
			if not _sur_voie(l, 0.8):
				poser("lanterne", _sol(l, 0.1), atan2(n.x, n.y), 1.0, false)


func _vegetation() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = gen.graine + 5
	var clairieres := _batis.filter(func(b): return b.size() > 2)
	arbres = Arbres.new()
	_decor.add_child(arbres)
	var lots := {}            # "région:objet" -> [Array[Transform3D], Array[Color]]
	var N := GenMonde.N
	var demi := GenMonde.TAILLE * 0.5
	for j in N - 1:
		for i in N - 1:
			var k := j * N + i
			var m: int = gen.marque[k]
			if m != 0 and m != 4:
				continue
			var b: int = gen.biome[k]
			for etage in 2:
				var x := -demi + (i + rng.randf()) * GenMonde.PAS
				var z := -demi + (j + rng.randf()) * GenMonde.PAS
				if Vector2(x, z).length() < GenMonde.R_PLATEAU:
					continue
				if _sur_voie(Vector2(x, z), 2.8 if etage == 0 else 0.9):
					continue
				var hh := gen.hauteur(x, z)
				# bord de l'eau : roseaux et nénuphars
				if etage == 1 and hh > GenMonde.NIVEAU_EAU - 1.5 and hh < GenMonde.NIVEAU_EAU + 0.8:
					var r := rng.randf()
					if hh < GenMonde.NIVEAU_EAU - 0.3 and r < 0.08 and b != GenMonde.B.DESERT and b != GenMonde.B.TOUNDRA:
						_ajouter(lots, "nenuphar", x, z, GenMonde.NIVEAU_EAU + 0.05, rng, 0.8, 1.4)
					elif hh >= GenMonde.NIVEAU_EAU - 0.3 and r < 0.3:
						_ajouter(lots, "roseaux", x, z, hh, rng, 0.8, 1.4)
					continue
				if hh < GenMonde.NIVEAU_EAU + 0.4:
					continue
				if m == 4 and etage == 0:
					continue          # pas d'arbres dans les champs, mais des fleurs sur les bords
				var liste: Array = (HAUT if etage == 0 else BAS)[b]
				var p := -1.0
				var tirage := rng.randf()
				var cumul := 0.0
				for e in liste:
					cumul += float(e[1])
					if tirage >= cumul:
						continue
					var nom: String = e[0]
					if p < 0.0:
						p = gen.pente(x, z)
					if p > 0.9 and not nom.begins_with("rocher") and nom != "pierres":
						break
					if hh > 66.0 and nom == "sapin":
						nom = "sapin_neige"
					if b == GenMonde.B.DESERT and nom == "cactus" and hh < GenMonde.NIVEAU_EAU + 2.5:
						nom = "palmier"
					if (etage == 0 or nom.begins_with("rocher")) and clairieres.any(func(c): return Vector2(x, z).distance_squared_to(c[0]) < c[1] * c[1]):
						break          # la place de se battre chez un boss
					_ajouter(lots, nom, x, z, hh, rng, float(e[2]), float(e[3]))
					break
	# nénuphars sur les lacs perchés et les bassins
	for c in gen.cascades:
		for eau in [c.lac, c.bassin]:
			if (eau as Array).is_empty():
				continue
			var ce: Vector3 = eau[0]
			for n in 5:
				var a := rng.randf() * TAU
				var d := rng.randf_range(2.0, float(eau[1]) * 0.8)
				_ajouter(lots, "nenuphar", ce.x + cos(a) * d, ce.z + sin(a) * d, ce.y + 0.05, rng, 0.7, 1.2)
	var total := 0
	for cle in lots:
		var nom := String(cle).split(":")[1]
		var contour := not (nom in SANS_CONTOUR)
		var donnees: Array = lots[cle]
		var ts: Array = donnees[0]
		var cs: Array = donnees[1]
		var feuillu := Arbres.existe(nom)
		if feuillu:
			Arbres.ajuster(nom, ts)
			arbres.ajouter(nom, ts, cs)
			contour = false
		var a_lod := feuillu or ResourceLoader.exists("res://assets/monde/%s_lod.glb" % nom)
		var roles := ["pres", "loin"] if a_lod else ["seul"]
		for role in roles:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			if feuillu:
				mm.mesh = Arbres.maillage(nom, role)
			else:
				mm.mesh = _mesh_toon(nom + "_lod", false) if role == "loin" else _mesh_toon(nom, contour)
			mm.instance_count = ts.size()
			for i in ts.size():
				mm.set_instance_transform(i, ts[i])
				mm.set_instance_color(i, cs[i])
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.visibility_range_end = PORTEE.get(nom, 1000.0)
			mmi.visibility_range_end_margin = 10.0
			mmi.visibility_range_begin_margin = 10.0
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			if (not contour and not feuillu) or (feuillu and role == "loin"):
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_decor.add_child(mmi)
			_vegetaux.append([mmi, PORTEE.get(nom, 1000.0), role])
		total += ts.size()
	print("végétation : %d objets en %d lots" % [total, lots.size()])


## Troncs et rochers solides : un corps statique par région, des cylindres
func _collisions_vegetation() -> void:
	var corps := {}
	var formes := {}
	for n in EXACTS:
		formes[n] = _mesh_toon(n, false).create_convex_shape(true, true)
	for t in _troncs:
		var cle := Vector2i(int(floor(float(t[0]) / REGION)), int(floor(float(t[1]) / REGION)))
		if not corps.has(cle):
			var sb := StaticBody3D.new()
			_decor.add_child(sb)
			corps[cle] = sb
		var cs := CollisionShape3D.new()
		if formes.has(t[4]):
			cs.shape = formes[t[4]]
			cs.transform = t[5]
			(corps[cle] as StaticBody3D).add_child(cs)
			continue
		var cy := CapsuleShape3D.new()       # arrondi en haut : on ne tient pas debout dans le feuillage
		cy.radius = float(t[2])
		cy.height = 3.0 if String(t[4]).begins_with("cactus") or String(t[4]).begins_with("champi") else 6.0
		cs.shape = cy
		cs.position = Vector3(float(t[0]), float(t[3]) + cy.height * 0.5 - 0.6, float(t[1]))
		(corps[cle] as StaticBody3D).add_child(cs)
	print("collisions végétation : %d" % _troncs.size())


func _ajouter(lots: Dictionary, nom: String, x: float, z: float, hh: float, rng: RandomNumberGenerator, e0: float, e1: float) -> void:
	var reg := "%d_%d" % [int(floor(x / REGION)), int(floor(z / REGION))]
	var cle := reg + ":" + nom
	if not lots.has(cle):
		lots[cle] = [[], []]
	var s := rng.randf_range(e0, e1)
	var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.15), s))
	# légère inclinaison (rien n'est parfaitement droit dans un dessin animé)
	b = Basis(Vector3(1, 0, 0), rng.randf_range(-0.06, 0.06)) * b
	(lots[cle][0] as Array).append(Transform3D(b, Vector3(x, hh - 0.15 * s, z)))
	if SOLIDES.has(nom):
		_troncs.append([x, z, float(SOLIDES[nom]) * s, hh, nom, Transform3D(b, Vector3(x, hh - 0.15 * s, z))])
	# chaque plante a sa teinte : un peu plus claire, plus sombre, plus jaune ou plus bleue
	var t := Color.from_hsv(rng.randf_range(0.08, 0.3), rng.randf_range(0.0, 0.18), rng.randf_range(0.86, 1.12))
	(lots[cle][1] as Array).append(t)


func _cascades() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/cascade.gdshader")
	var eau := ShaderMaterial.new()
	eau.shader = load("res://shaders/eau_toon.gdshader")
	for c in gen.cascades:
		var haut: Vector3 = c.haut
		var bas: Vector3 = c.bas
		var dirn: Vector2 = c.dir
		var d3 := Vector3(dirn.x, 0, dirn.y)
		var cote := Vector3(-dirn.y, 0, dirn.x)
		var hor := Vector2(bas.x - haut.x, bas.z - haut.z).dot(dirn)
		hor = clampf(hor * 0.35, 1.0, 4.0)
		var L: float = c.largeur
		# ruban : l'eau quitte le bord en avançant puis tombe presque droit (courbe de dessin animé)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 16
		var pts: Array[Vector3] = []
		for i in n + 1:
			var t := float(i) / n
			var av := (1.0 - pow(1.0 - t, 3.0)) * hor
			pts.append(haut + d3 * (0.3 + av) + Vector3.UP * (bas.y - haut.y) * pow(t, 1.35))
		for i in n:
			var w0 := L * (1.0 + 0.3 * float(i) / n)
			var w1 := L * (1.0 + 0.3 * float(i + 1) / n)
			var a0 := pts[i] - cote * w0 * 0.5
			var b0 := pts[i] + cote * w0 * 0.5
			var a1 := pts[i + 1] - cote * w1 * 0.5
			var b1 := pts[i + 1] + cote * w1 * 0.5
			var v0 := float(i) / n
			var v1 := float(i + 1) / n
			for q in [[a0, Vector2(0, v0)], [b0, Vector2(1, v0)], [a1, Vector2(0, v1)], [b0, Vector2(1, v0)], [b1, Vector2(1, v1)], [a1, Vector2(0, v1)]]:
				st.set_uv(q[1])
				st.set_normal(d3)
				st.add_vertex(q[0])
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_decor.add_child(mi)
		# écume et embruns au pied
		_embruns(pts[n], L)
		# lac perché, canal, bassin
		if not (c.lac as Array).is_empty():
			_disque_eau(c.lac[0], float(c.lac[1]), eau)
		if not (c.canal as Array).is_empty():
			var a: Vector3 = c.canal[0]
			var b: Vector3 = c.canal[1]
			var pm := MeshInstance3D.new()
			var plan := PlaneMesh.new()
			plan.size = Vector2(5.0, a.distance_to(b) + 2.0)
			pm.mesh = plan
			pm.material_override = mat
			_decor.add_child(pm)
			pm.position = (a + b) * 0.5
			pm.rotation.y = atan2(dirn.x, dirn.y)
		if not (c.bassin as Array).is_empty():
			_disque_eau(c.bassin[0], float(c.bassin[1]), eau)
	print("cascades : %d" % gen.cascades.size())


func _disque_eau(centre: Vector3, rayon: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = rayon
	cy.bottom_radius = rayon * 0.9
	cy.height = 0.2
	cy.radial_segments = 16
	mi.mesh = cy
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_decor.add_child(mi)
	mi.position = centre - Vector3(0, 0.1, 0)


func _embruns(pos: Vector3, largeur: float) -> void:
	var gp := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(largeur * 0.6, 0.3, 1.5)
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 50.0
	pm.initial_velocity_min = 1.5
	pm.initial_velocity_max = 4.5
	pm.gravity = Vector3(0, -3.0, 0)
	pm.scale_min = 0.8
	pm.scale_max = 2.2
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.75))
	g.set_color(1, Color(1, 1, 1, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	gp.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _rond()
	q.material = m
	gp.draw_pass_1 = q
	gp.amount = 70
	gp.lifetime = 1.4
	gp.visibility_aabb = AABB(Vector3(-10, -2, -10), Vector3(20, 14, 20))
	_decor.add_child(gp)
	gp.position = pos + Vector3(0, 0.3, 0)


var _tex_rond: Texture2D


func _rond() -> Texture2D:
	if _tex_rond == null:
		var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for y in 32:
			for x in 32:
				var d := Vector2(x - 15.5, y - 15.5).length() / 15.5
				img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0) * 1.4))
		_tex_rond = ImageTexture.create_from_image(img)
	return _tex_rond


# ---------------------------------------------------------------------------------------------- faune

func _faune(dt: float, force := false) -> void:
	_t_faune -= dt
	if _t_faune > 0.0 and not force:
		return
	_t_faune = 0.5
	var o := cam.global_position
	var o2 := Vector2(o.x, o.z)
	# trop loin : on retire
	for a in _animaux.duplicate():
		if not is_instance_valid(a) or Vector2(a.position.x, a.position.z).distance_to(o2) > 230.0:
			if is_instance_valid(a):
				a.queue_free()
			_animaux.erase(a)
	var essais := 0
	while _animaux.size() < int(Qualite.v("animaux")) and essais < (60 if force else 6):
		essais += 1
		var ang := _rng_faune.randf() * TAU
		var p := o2 + Vector2(cos(ang), sin(ang)) * _rng_faune.randf_range(25.0 if force else 70.0, 170.0)
		if p.length() < GenMonde.R_VILLE + 10.0 or absf(p.x) > 700.0 or absf(p.y) > 700.0:
			continue
		var hh := gen.hauteur(p.x, p.y)
		if hh < GenMonde.NIVEAU_EAU + 0.5 or gen.pente(p.x, p.y) > 0.8:
			continue
		var k := gen.idx(p.x, p.y)
		var esp: String
		var g0 := 1
		var g1 := 1
		if gen.marque[k] == 4 or (p.length() < 330.0 and _rng_faune.randf() < 0.35):
			esp = "mouton"
			g0 = 4
			g1 = 8
		else:
			var table: Array = FAUNE[gen.biome[k]]
			var tot := 0.0
			for e in table:
				tot += float(e[1])
			var r := _rng_faune.randf() * tot
			for e in table:
				r -= float(e[1])
				if r <= 0.0:
					esp = e[0]
					g0 = e[2]
					g1 = e[3]
					break
		for n in _rng_faune.randi_range(g0, g1):
			var q := p + Vector2(_rng_faune.randf_range(-5, 5), _rng_faune.randf_range(-5, 5))
			if gen.hauteur(q.x, q.y) < GenMonde.NIVEAU_EAU + 0.5:
				continue
			var a := Animal.new()
			_decor.add_child(a)
			a.position = Vector3(q.x, gen.hauteur(q.x, q.y), q.y)
			a.preparer(esp, gen, cam, _rng_faune)
			_animaux.append(a)
	# nuées d'oiseaux
	for nu in _nuees.duplicate():
		var c: Vector3 = nu[0]
		if Vector2(c.x, c.z).distance_to(o2) > 260.0:
			for a in nu[1]:
				if is_instance_valid(a):
					(a as Node).queue_free()
			_nuees.erase(nu)
	while _nuees.size() < int(Qualite.v("nuees")):
		var ang := _rng_faune.randf() * TAU
		var p := o2 + Vector2(cos(ang), sin(ang)) * _rng_faune.randf_range(30.0, 200.0)
		var c := Vector3(p.x, maxf(gen.hauteur(p.x, p.y), GenMonde.NIVEAU_EAU) + _rng_faune.randf_range(18.0, 55.0), p.y)
		var oiseaux: Array = []
		var esp := "oiseau" if _rng_faune.randf() < 0.6 else "oiseau_r"
		var rayon := _rng_faune.randf_range(12.0, 35.0)
		for n in _rng_faune.randi_range(5, 11):
			var a := Animal.new()
			_decor.add_child(a)
			a.nuee_centre = c
			a.nuee_rayon = rayon
			a.preparer(esp, gen, cam, _rng_faune)
			a.position = c + Vector3(rayon, 0, 0).rotated(Vector3.UP, _rng_faune.randf() * TAU)
			a.scale = Vector3.ONE * 1.6
			oiseaux.append(a)
		_nuees.append([c, oiseaux])


func _iles_flottantes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = gen.graine + 41
	var poses := 0
	var essais := 0
	while poses < 26 and essais < 2000:
		essais += 1
		var x := rng.randf_range(-640.0, 640.0)
		var z := rng.randf_range(-640.0, 640.0)
		if Vector2(x, z).length() < 200.0:
			continue
		var b := gen.biome_en(x, z)
		if b != GenMonde.B.ENCHANTEE and rng.randf() > 0.15:
			continue
		var s := rng.randf_range(0.7, 1.7)
		var y := maxf(gen.hauteur(x, z), GenMonde.NIVEAU_EAU) + rng.randf_range(45.0, 130.0)
		var ile := poser("ile_flottante", Vector3(x, y, z), rng.randf() * TAU, s, true)
		for k in rng.randi_range(1, 3):
			var a := rng.randf() * TAU
			var d := rng.randf_range(0.0, 4.5)
			var nom: String = ["arbre_sombre", "cristaux", "champi_geant", "arbre_rond", "champi_geant_t"][rng.randi() % 5]
			var o := poser(nom, Vector3.ZERO, rng.randf() * TAU, 1.0, false)
			o.reparent(ile, false)
			o.position = Vector3(cos(a) * d, 0.3, sin(a) * d)
		_iles.append([ile, y, rng.randf() * TAU])
		poses += 1


# ---------------------------------------------------------------------------------------------- ambiance, caméra, interface

func _environnement() -> void:
	var we := WorldEnvironment.new()
	_we = we
	var e := Environment.new()
	var ciel := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.26, 0.5, 0.92)
	sm.sky_horizon_color = Color(0.72, 0.84, 0.96)
	sm.ground_horizon_color = Color(0.72, 0.84, 0.96)
	sm.ground_bottom_color = Color(0.35, 0.45, 0.55)
	sm.sun_angle_max = 8.0
	ciel.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = ciel
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.92
	e.tonemap_white = 1.6
	e.fog_enabled = true
	e.fog_light_color = Color(0.72, 0.82, 0.95)
	e.fog_density = 0.00055
	e.fog_aerial_perspective = 0.4
	e.fog_sky_affect = 0.0
	e.glow_enabled = true
	e.glow_intensity = 0.25
	e.glow_hdr_threshold = 1.2
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.12
	we.environment = e
	add_child(we)
	_env = e
	var soleil := DirectionalLight3D.new()
	_soleil = soleil
	soleil.rotation = Vector3(-0.72, 0.65, 0.0)
	soleil.light_energy = 1.1
	soleil.light_color = Color(1.0, 0.96, 0.88)
	soleil.shadow_enabled = true
	soleil.directional_shadow_max_distance = 260.0
	add_child(soleil)
	nuages = Nuages.new()
	add_child(nuages)
	nuages.preparer(we, soleil)


func _interface() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	hud = Label.new()
	hud.position = Vector2(20, 16)
	hud.add_theme_font_size_override("font_size", 16)
	hud.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	hud.add_theme_constant_override("outline_size", 5)
	cl.add_child(hud)
	carte = TextureRect.new()
	carte.position = Vector2(20, 80)
	carte.size = Vector2(300, 300)
	carte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	carte.visible = false
	cl.add_child(carte)


## Carte vue de dessus (couleurs du terrain, eau, ville) ; touche M
func _carte() -> void:
	var N := GenMonde.N
	var img := Image.create(N, N, false, Image.FORMAT_RGB8)
	for j in N:
		for i in N:
			var k := j * N + i
			var c: Color = gen.couleur[k]
			var m := gen.marque[k]
			if m >= 1 and m <= 3:
				c = GenMonde.C_ROUTE if m == 1 else GenMonde.C_PAVE
			if gen.h[k] < GenMonde.NIVEAU_EAU:
				c = Color(0.25, 0.55, 0.88)
			# ombrage du relief
			if i > 0:
				c = c.darkened(clampf((gen.h[k - 1] - gen.h[k]) * 0.08, -0.15, 0.3))
			img.set_pixel(i, j, c)
	for b in _batis:
		var p: Vector2 = b[0]
		if _lieux.has(p) or b.size() > 2:
			continue                       # les sanctuaires restent secrets : seule leur quête les révèle
		var ii := int((p.x + GenMonde.TAILLE * 0.5) / GenMonde.PAS)
		var jj := int((p.y + GenMonde.TAILLE * 0.5) / GenMonde.PAS)
		img.fill_rect(Rect2i(ii - 1, jj - 1, 2, 2), Color(0.55, 0.25, 0.18))
	carte.texture = ImageTexture.create_from_image(img)
	_image_carte = img


var _image_carte: Image


func _placer_camera(pos: Vector3, cible: Vector3) -> void:
	cam.position = pos
	var d := cible - pos
	_yaw = atan2(-d.x, -d.z)
	_pitch = atan2(d.y, Vector2(d.x, d.z).length())
	cam.rotation = Vector3(_pitch, _yaw, 0)


## Le premier gros boss vaincu laisse un grappin
func debloquer_grappin() -> void:
	interface.annoncer("GRAPPIN", Color(0.45, 0.5, 1.0), "%s : S'ACCROCHER LÀ OÙ TU VISES" % Touches.nom("grappin"))
	Bruits.jouer(heros, "niveau", heros.global_position)


## La manette ferme la carte avec le bouton « retour », sans que le héros parte en glissade
func _input(e: InputEvent) -> void:
	if interface == null or not interface.carte_ouverte:
		return
	if e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_B:
		ouvrir_carte(false)
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton or e is InputEventJoypadButton and e.button_index == JOY_BUTTON_A:
		if e.pressed and (e is InputEventJoypadButton or e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]):
			interface.poser_point()
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion:
		interface.curseur = interface.get_local_mouse_position() / interface._ech


## La carte se consulte à l'arrêt : le curseur y pose une balise que l'on verra de loin
func ouvrir_carte(oui: bool) -> void:
	if interface.carte_ouverte == oui:
		return
	interface.carte_ouverte = oui
	heros.actif = not oui
	if oui:
		combat.relacher()
		interface.curseur = interface.get_viewport_rect().size * 0.5 / interface._ech
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if Touches.manette else Input.MOUSE_MODE_CONFINED_HIDDEN
		Input.warp_mouse(get_viewport().get_visible_rect().size * 0.5)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func ecran_ouvert() -> bool:
	for x in [menu, forge, fiche, journal, dialogue, grimoire, ecran_clan, defi]:
		if x and x.visible:
			return true
	if rapide and rapide.ecran.visible:
		return true
	return galerie != null and (galerie.ecran.visible or (Serie.en_cours() and Serie.cours.visible))


func _unhandled_input(e: InputEvent) -> void:
	if Reseau.en_menu:
		return                              # en ligne, le jeu continue derrière un écran ouvert
	if ecran_ouvert():
		return                              # un seul écran à la fois : le monde n'écoute plus rien derrière
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw -= e.relative.x * 0.0025
		_pitch = clampf(_pitch - e.relative.y * 0.0025, -1.5, 1.5)
	elif e is InputEventMouseButton and e.pressed and not (menu and menu.visible):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_R and libre and not Reseau.actif:
		construire(randi() % 100000)
	elif envers and envers.occupe:
		return
	elif not libre and Touches.appui(e, "clan"):
		combat.relacher()
		ecran_clan.ouvrir()
	elif not libre and not Arene.dedans and Touches.appui(e, "agir") and Reseau.duel.agir():
		pass
	elif Arene.dedans and Touches.appui(e, "agir"):
		Arene.dedans.agir()
	elif Arene.dedans and (Touches.appui(e, "carte") or Touches.appui(e, "libre")):
		return
	elif Touches.appui(e, "libre"):
		basculer_libre()
	elif Touches.appui(e, "carte"):
		if libre:
			carte.visible = not carte.visible
		else:
			ouvrir_carte(not interface.carte_ouverte)
	elif not libre and Touches.appui(e, "forge"):
		combat.relacher()
		forge.ouvrir()
	elif not libre and Touches.appui(e, "livre"):
		combat.relacher()
		grimoire.ouvrir()
	elif not libre and rapide and Touches.appui(e, "journal"):
		rapide.ouvrir()
	elif not libre and Touches.appui(e, "journal"):
		combat.relacher()
		journal.ouvrir(quetes.pres_du_tableau())
	elif not libre and combat.parade and e is InputEventJoypadButton and Touches.appui(e, "agir"):
		combat.talents.lancer(1)             # garde tenue : le bouton d'action devient le second talent
	elif not libre and Touches.appui(e, "agir") and Arene.agir_seuil(self):
		pass
	elif not libre and Touches.appui(e, "agir") and mines.agir():
		pass
	elif not libre and Touches.appui(e, "agir") and Reseau.clans.agir():
		pass
	elif not libre and Touches.appui(e, "agir") and surprises.agir():
		pass
	elif not libre and Touches.appui(e, "agir") and plaque.agir():
		pass
	elif not libre and Touches.appui(e, "agir") and fkc.agir():
		pass
	elif not libre and Touches.appui(e, "agir") and trame.agir():
		pass
	elif not libre and Touches.appui(e, "agir") and envers.agir():
		pass
	elif not libre and Touches.appui(e, "agir") and tournee.agir():
		pass
	elif not libre and Touches.appui(e, "agir") and habitants.agir():
		get_viewport().set_input_as_handled()
	elif not libre and Touches.appui(e, "agir") and quetes.pres_du_tableau():
		combat.relacher()
		journal.ouvrir(true)
	elif not libre and (Touches.appui(e, "veilleuse") or (e is InputEventJoypadButton and Touches.appui(e, "agir"))) and combat.dons.has("veilleuse"):
		tournee.veilleuse()
	elif not libre and Touches.appui(e, "fiche"):
		combat.relacher()
		fiche.ouvrir()


## Musique du monde, du combat ou du sanctuaire (celles qui manquent laissent la place à la musique du monde)
func _ambiance_musique(dt: float) -> void:
	_t_musique -= dt
	if _t_musique > 0.0:
		return
	var air := "monde"
	for n in get_tree().get_nodes_in_group("monstres"):
		if (n as Monstre).alerte and not (n as Monstre).mort and n.global_position.distance_to(heros.global_position) < 45.0:
			air = "combat"
	for s in sanctuaires:
		if s.etat == "epreuve":
			air = "sanctuaire"
	if en_bas:
		air = "envers"
	if Arene.dedans is Mine:
		air = "sanctuaire"
	elif Arene.dedans:                      # le morceau du boss s'il existe (boss_soleil, boss_ryu…), sinon celui des boss, sinon celui du combat
		for x in ["boss_" + Arene.dedans.id, "boss", "combat"]:
			if Musique.trouver(x):
				air = x
				break
	if air != "monde" and Musique.trouver(air) == null:
		air = "monde"
	_t_musique = 6.0 if air != "monde" else 0.7
	Musique.jouer(get_tree(), air)


func basculer_libre() -> void:
	libre = not libre
	if libre:
		var g := cam.global_transform
		cam.reparent(self, false)
		cam.global_transform = g
		_yaw = cam.rotation.y
		_pitch = cam.rotation.x
		heros.actif = false
		combat.relacher()
		carte.visible = false
	else:
		cam.reparent(heros.bras_cam, false)
		cam.transform = Transform3D.IDENTITY
		heros.actif = true


## Ce qui couche l'herbe autour du héros, en plus de lui : monstres et animaux à moins de 25 m
func _pietineurs() -> Array:
	var l: Array = []
	for g in ["monstres", "animaux"]:
		for n: Node3D in get_tree().get_nodes_in_group(g):
			if l.size() < 5 and n.global_position.distance_squared_to(heros.global_position) < 625.0:
				l.append(n.global_position)
	return l


func _process(dt: float) -> void:
	_t += dt
	Qualite.adapter(get_viewport(), dt)
	Qualite.noter(get_viewport(), dt, "arène" if Arene.dedans else ("en bas" if en_bas else "en haut"))
	for il in _iles:
		var n: Node3D = il[0]
		if is_instance_valid(n):
			n.position.y = float(il[1]) + sin(_t * 0.35 + float(il[2])) * 1.8
			n.rotation.y += dt * 0.02
	for p in _pales:
		if is_instance_valid(p):
			p.rotate_object_local(Vector3(0, 0, 1), dt * 0.9)
	if heros and not libre:
		if not en_bas:
			herbe.suivre(heros.global_position)
			arbres.suivre(heros.global_position)
			herbe.presser(heros.global_position, _pietineurs(), dt)
			_suivre_sol(heros.global_position)
			_faune(dt)
			if not envers.occupe:
				var seuil := Arene.invite_seuil(self)
				if seuil == "":
					seuil = mines.invite()
				if seuil == "":
					seuil = Reseau.clans.invite()
				if seuil == "":
					seuil = surprises.invite()       # même ordre que le bouton : une mine passe avant un coffre
				if seuil == "":
					seuil = plaque.invite()
				if seuil == "":
					seuil = fkc.invite()
				if Reseau.duel.invite() != "":
					seuil = Reseau.duel.invite()
				interface.invite = seuil if seuil != "" else "%s : %s" % [Touches.nom("agir"), "SE RÉVEILLER" if envers.chez_soi() else "DESCENDRE"] if _poste.pret() else (tournee.invite() if tournee.invite() != "" else (trame.invite() if trame.invite() != "" else habitants.invite()))
		_ambiance_musique(dt)
		hud.text = ""
		return
	var v := Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W):
		v.z -= 1
	if Input.is_physical_key_pressed(KEY_S):
		v.z += 1
	if Input.is_physical_key_pressed(KEY_A):
		v.x -= 1
	if Input.is_physical_key_pressed(KEY_D):
		v.x += 1
	if Input.is_physical_key_pressed(KEY_SPACE):
		v.y += 1
	if Input.is_physical_key_pressed(KEY_CTRL):
		v.y -= 1
	var vit := 120.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 30.0
	if _banc >= 0.0:
		_banc_pas(dt)
		return
	if herbe and not en_bas:
		herbe.suivre(cam.position)
		arbres.suivre(cam.position)
		_suivre_sol(cam.position)
	if gen and not en_bas:
		_faune(dt)
	cam.rotation = Vector3(_pitch, _yaw, 0)
	var dep := (cam.global_basis * Vector3(v.x, 0, v.z)) + Vector3.UP * v.y
	cam.position += dep * vit * dt
	if en_bas:
		cam.position.y = maxf(cam.position.y, Danger.sol(cam.position.x, cam.position.z) + 1.7)
		hud.text = "MONDE DU DESSOUS · caméra libre · %d img/s\nSouris regarder · ZQSD voler · Espace/Ctrl monter/descendre · Maj vite · F1 revenir au héros" % Engine.get_frames_per_second()
	elif gen:
		var sol := gen.hauteur(cam.position.x, cam.position.z)
		cam.position.y = maxf(cam.position.y, maxf(sol, GenMonde.NIVEAU_EAU) + 1.7)
		var b := gen.biome_en(cam.position.x, cam.position.z)
		hud.text = "MONDE DU DESSUS · graine %d · %s · %d m d'altitude · %d img/s\nSouris regarder · ZQSD voler · Espace/Ctrl monter/descendre · Maj vite · R nouveau monde · M carte" % [
			gen.graine, GenMonde.NOMS[b], int(cam.position.y), Engine.get_frames_per_second()]


# ---------------------------------------------------------------------------------------------- captures

func _photo(dossier: String, nom: String, attente := 0.6) -> void:
	herbe.suivre(heros.global_position if not libre else cam.global_position, true)
	arbres.suivre(heros.global_position if not libre else cam.global_position)
	_faune(0.0, true)
	for i in 3:
		await get_tree().process_frame
	if attente > 0.0:
		await get_tree().create_timer(attente).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dossier.path_join(nom + ".png"))
	print("capture : ", nom)


## Au ras du sol, regard presque à l'horizontale
func _au_sol(p: Vector2, vers: Vector2, hauteur_oeil := 1.7) -> void:
	var y := maxf(gen.hauteur(p.x, p.y), GenMonde.NIVEAU_EAU) + hauteur_oeil
	var c := p + vers.normalized() * 20.0
	_placer_camera(Vector3(p.x, y, p.y), Vector3(c.x, maxf(gen.hauteur(c.x, c.y), GenMonde.NIVEAU_EAU) + hauteur_oeil * 0.6, c.y))


## Trouve un endroit bien typé d'un biome (loin de la ville, au-dessus de l'eau)
func _trouver(b: int) -> Vector2:
	var meilleur := Vector2.INF
	var score_max := -1
	for j in range(-17, 18):
		for i in range(-17, 18):
			var p := Vector2(i, j) * 40.0
			if p.length() < 260.0 or gen.hauteur(p.x, p.y) < GenMonde.NIVEAU_EAU + 1.0:
				continue
			var s := 0
			for dj in [-1, 0, 1]:
				for di in [-1, 0, 1]:
					if gen.biome_en(p.x + di * 30.0, p.y + dj * 30.0) == b:
						s += 1
			if s > score_max:
				score_max = s
				meilleur = p
	return meilleur if score_max >= 5 else Vector2.INF


func _captures(dossier: String) -> void:
	DirAccess.make_dir_recursive_absolute(dossier)
	if not "--heros" in OS.get_cmdline_user_args() and not "--jeu" in OS.get_cmdline_user_args() and not libre:
		basculer_libre()
	if "--heros" in OS.get_cmdline_user_args():
		await _captures_heros(dossier)
		get_tree().quit()
		return
	if "--jeu" in OS.get_cmdline_user_args():
		await _captures_jeu(dossier)
		get_tree().quit()
		return
	if "--qualite" in OS.get_cmdline_user_args():
		await _captures_qualite(dossier)
		get_tree().quit()
		return
	if "--sol" in OS.get_cmdline_user_args():
		await _captures_sol(dossier)
		get_tree().quit()
		return
	if "--animaux" in OS.get_cmdline_user_args():
		await _capture_animaux(dossier)
		get_tree().quit()
		return
	_image_carte.resize(800, 800, Image.INTERPOLATE_NEAREST)
	_image_carte.save_png(dossier.path_join("carte.png"))
	var hv := gen.h_ville
	await get_tree().create_timer(0.5).timeout
	_placer_camera(Vector3(170, hv + 95, 200), Vector3(0, hv, -5))
	await _photo(dossier, "v1_ville")
	# prairie au ras du sol : herbe dense, fleurs, animaux
	var pp := _trouver(GenMonde.B.PRAIRIE)
	if pp != Vector2.INF:
		_au_sol(pp, -pp)
		await _photo(dossier, "s1_prairie")
	var pf := _trouver(GenMonde.B.FORET)
	if pf != Vector2.INF:
		_au_sol(pf, Vector2(1, 0.3))
		await _photo(dossier, "s2_sous_bois")
		_placer_camera(Vector3(pf.x - 60, gen.hauteur(pf.x, pf.y) + 35, pf.y - 60), Vector3(pf.x, gen.hauteur(pf.x, pf.y), pf.y))
		await _photo(dossier, "b_foret")
	# cascades
	var nc := 0
	for c in gen.cascades:
		if nc >= 3:
			break
		var haut: Vector3 = c.haut
		var bas: Vector3 = c.bas
		var d: Vector2 = c.dir
		var o := Vector2(bas.x, bas.z) + d * 38.0 + Vector2(-d.y, d.x) * 12.0
		var yo := maxf(gen.hauteur(o.x, o.y), GenMonde.NIVEAU_EAU) + 6.0
		_placer_camera(Vector3(o.x, yo, o.y), (haut + bas) * 0.5)
		await _photo(dossier, "c%d_cascade" % nc)
		nc += 1
	if gen.plateaux.size() > 0:
		var pl: Vector2 = gen.plateaux[0][0]
		var hp := gen.hauteur(pl.x, pl.y)
		_placer_camera(Vector3(pl.x + 150, hp + 70, pl.y + 150), Vector3(pl.x, hp - 10, pl.y))
		await _photo(dossier, "c_plateau")
	var noms := ["marais", "desert", "toundra", "montagne", "enchantee"]
	var bs := [GenMonde.B.MARAIS, GenMonde.B.DESERT, GenMonde.B.TOUNDRA, GenMonde.B.MONTAGNE, GenMonde.B.ENCHANTEE]
	for i in bs.size():
		var p := _trouver(bs[i])
		if p == Vector2.INF:
			print("pas de biome ", noms[i], " dans ce monde")
			continue
		_au_sol(p - p.normalized() * 30.0, p.normalized(), 2.5)
		await _photo(dossier, "b_" + noms[i])
	await _capture_animaux(dossier)
	_placer_camera(Vector3(0, 620, 820), Vector3(0, 0, 0))
	await _photo(dossier, "v7_ensemble")
	get_tree().quit()


func _capture_animaux(dossier: String) -> void:
	# animaux de près, sur un pré dégagé (terre ferme, pente douce)
	var o := Vector2.INF
	for essai in 400:
		var q := Vector2(randf_range(-600, 600), randf_range(-600, 600))
		if q.length() < 160.0 or not (gen.biome_en(q.x, q.y) in [GenMonde.B.PRAIRIE, GenMonde.B.FORET]):
			continue
		var ok := true
		for dj in range(-2, 3):
			for di in range(-2, 3):
				var r := q + Vector2(di, dj) * 5.0
				if gen.hauteur(r.x, r.y) < GenMonde.NIVEAU_EAU + 1.0 or gen.pente(r.x, r.y) > 0.45 or gen.marque[gen.idx(r.x, r.y)] in [1, 2, 3, 5]:
					ok = false
		if ok:
			o = q
			break
	if o != Vector2.INF:
		_au_sol(o, Vector2(1, 0), 1.3)
		var avant := Vector2(-sin(_yaw), -cos(_yaw))
		var droite := Vector2(-avant.y, avant.x)
		var esp := ["cerf", "renard", "lapin", "sanglier", "ours", "mouton", "lapin"]
		for i in esp.size():
			var q := o + avant * (6.5 + (i % 3) * 2.5) + droite * (-6.0 + i * 2.0)
			var a := Animal.new()
			_decor.add_child(a)
			a.position = Vector3(q.x, gen.hauteur(q.x, q.y), q.y)
			a.preparer(esp[i], gen, null, _rng_faune)
			a.rotation.y = atan2(droite.x, droite.y) + (PI if i % 2 else 0.0)
			if i == 2 or i == 5:
				a.etat = "marche"
				a._cible = q + droite * 10.0
				a._duree = 10.0
			_animaux.append(a)
		await _photo(dossier, "f_animaux")



# ---------------------------------------------------------------------------------------------- captures du héros

func _attendre(t: float) -> void:
	await get_tree().create_timer(t).timeout


## Vue de côté sur le héros (pour bien voir les animations)
func _cote(dist := 6.0, haut := 1.2) -> void:
	if cam_cote == null:
		cam_cote = Camera3D.new()
		cam_cote.fov = 55.0
		add_child(cam_cote)
	var h := heros.global_position
	var av := Vector3(sin(heros._cap), 0, cos(heros._cap))
	var dr := av.cross(Vector3.UP)
	cam_cote.global_position = h + dr * dist + Vector3.UP * haut + av * 1.0
	cam_cote.look_at(h + Vector3.UP * 0.9, Vector3.UP)
	cam_cote.make_current()


func _vue_heros() -> void:
	cam.make_current()


func _photo_vite(dossier: String, nom: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dossier.path_join(nom + ".png"))
	print("capture : ", nom)


## Un pré dégagé et plat (pour courir et sauter)
func _pre() -> Vector2:
	var meilleur := Vector2(0, 40)
	var score_max := -INF
	for essai in 1500:
		var q := Vector2(randf_range(-520, 520), randf_range(-520, 520))
		if q.length() < 160.0:
			continue
		var ok := true
		for dj in range(-3, 4):
			for di in range(-3, 4):
				var r := q + Vector2(di, dj) * 6.0
				if gen.hauteur(r.x, r.y) < GenMonde.NIVEAU_EAU + 1.0 or gen.pente(r.x, r.y) > 0.35:
					ok = false
		if not ok:
			continue
		# le plus dégagé : loin des troncs et des rochers
		var dmin := INF
		for t in _troncs:
			dmin = minf(dmin, Vector2(float(t[0]), float(t[1])).distance_to(q))
		if dmin > score_max:
			score_max = dmin
			meilleur = q
		if dmin > 22.0:
			break
	print("pré : ", meilleur, " dégagé sur %.0f m" % score_max)
	return meilleur


func _poser_heros(p: Vector2, yaw: float, classe: String) -> void:
	if heros.classe != classe:
		heros.changer_classe(classe)
	heros.global_position = Vector3(p.x, gen.hauteur(p.x, p.y) + 0.3, p.y)
	heros.velocity = Vector3.ZERO
	heros.yaw_cam = yaw
	heros._cap = yaw + PI
	heros.force_entree = Vector2.ZERO
	heros.force_saut_tenu = false
	heros.force_c_tenu = false
	_vue_heros()


func _captures_heros(dossier: String) -> void:
	var p := _pre()
	# on se place : la caméra regarde vers −Z (yaw 0) ; le héros court vers l'avant
	_poser_heros(p, 0.0, "aventurier")
	herbe.suivre(heros.global_position, true)
	arbres.suivre(heros.global_position)
	await _attendre(1.5)
	await _photo(dossier, "h01_repos", 0.2)
	heros.force_entree = Vector2(0, 1)
	await _attendre(1.0)
	await _photo_vite(dossier, "h02_course")
	_cote(5.5)
	await _attendre(0.05)
	await _photo_vite(dossier, "h03_course_cote")
	heros.force_c_tenu = true
	await _attendre(0.25)
	await _photo_vite(dossier, "h04_glissade")
	heros.force_c_tenu = false
	await _attendre(0.2)
	heros.force_saut = true
	await _attendre(0.18)
	_cote(5.5)
	await _photo_vite(dossier, "h05_saut")
	await _attendre(0.8)
	heros.force_dash = true
	await _attendre(0.07)
	_cote(5.5)
	await _photo_vite(dossier, "h06_dash")
	await _attendre(0.6)
	# athlète : salto arrière au double saut
	_poser_heros(p, 0.0, "athlete")
	await _attendre(0.6)
	heros.force_entree = Vector2(0, 1)
	await _attendre(0.5)
	heros.force_saut = true
	await _attendre(0.3)
	heros.force_saut = true
	await _attendre(0.2)
	_cote(5.0)
	await _photo_vite(dossier, "h07_salto")
	await _attendre(0.12)
	_cote(5.0)
	await _photo_vite(dossier, "h08_salto_b")
	await _attendre(1.0)
	# magicien : le sort frappe le sol
	_poser_heros(p, 0.0, "magicien")
	heros.pitch_cam = -0.5
	await _attendre(0.6)
	heros.force_saut = true
	await _attendre(0.35)
	heros.force_saut = true
	await _attendre(0.06)
	_cote(6.0, 1.8)
	await _photo_vite(dossier, "h09_frappe")
	_vue_heros()
	await _attendre(0.12)
	await _photo_vite(dossier, "h10_frappe_impact")
	await _attendre(1.2)
	# scientifique : réacteur et mitrailleuses
	_poser_heros(p, 0.0, "scientifique")
	await _attendre(0.6)
	heros.force_entree = Vector2(0, 0.4)
	heros.force_saut = true
	await _attendre(0.3)
	heros.force_saut = true
	heros.force_saut_tenu = true
	await _attendre(0.55)
	_cote(6.5, 0.5)
	await _photo_vite(dossier, "h11_reacteur")
	_vue_heros()
	await _attendre(0.1)
	await _photo_vite(dossier, "h12_reacteur_dos")
	heros.force_saut_tenu = false
	await _attendre(1.6)
	# écrasement depuis un grand saut
	_poser_heros(p, 0.0, "aventurier")
	await _attendre(0.5)
	heros.force_saut = true
	await _attendre(0.3)
	heros.force_saut = true
	await _attendre(0.35)
	heros.force_c = true
	await _attendre(0.04)
	_cote(6.0, 0.5)
	await _photo_vite(dossier, "h13_ecrasement")
	_vue_heros()
	for i in 30:
		await get_tree().physics_frame
		if heros.au_sol:
			break
	await _attendre(0.05)
	await _photo_vite(dossier, "h14_impact")
	# saut mural contre le rempart
	var a := 3.0 * PI / 8.0
	var mur := Vector2(sin(a), cos(a)) * (GenMonde.R_VILLE + 2.2)
	var depart := Vector2(sin(a), cos(a)) * (GenMonde.R_VILLE + 12.0)
	var vers := (mur - depart).normalized()
	_poser_heros(depart, atan2(-vers.x, -vers.y), "athlete")
	await _attendre(0.5)
	heros.force_entree = Vector2(0, 1)
	await _attendre(0.55)
	heros.force_saut = true
	await _attendre(0.3)
	heros.force_entree = Vector2.ZERO
	for i in 40:
		await get_tree().physics_frame
		if heros._mur_n != Vector3.ZERO:
			break
	heros.force_saut = true
	await _attendre(0.12)
	_cote(7.0, 1.0)
	await _photo_vite(dossier, "h15_saut_mural")
	print("sauts muraux : %d" % heros._sauts_mur)



func _captures_sol(dossier: String) -> void:
	if not libre:
		basculer_libre()
	var hv := gen.h_ville
	await _attendre(0.5)
	# rue pavée (vers une porte), place dallée, route de terre, herbe, champ, roche
	var porte: Vector2 = gen.portes[0][0]
	var milieu := porte * 0.55
	_placer_camera(Vector3(milieu.x, gen.hauteur(milieu.x, milieu.y) + 1.7, milieu.y), Vector3(porte.x * 0.8, hv, porte.y * 0.8))
	await _photo(dossier, "sol1_rue_pavee")
	_placer_camera(Vector3(6, hv + 2.2, 34), Vector3(0, hv, 18))
	await _photo(dossier, "sol2_place")
	var route: Array = gen.routes[0]
	var p: Vector2 = route[mini(12, route.size() - 2)]
	var q: Vector2 = route[mini(14, route.size() - 1)]
	_placer_camera(Vector3(p.x, gen.hauteur(p.x, p.y) + 1.7, p.y), Vector3(q.x, gen.hauteur(q.x, q.y), q.y))
	await _photo(dossier, "sol3_route")
	var pp := _trouver(GenMonde.B.PRAIRIE)
	if pp != Vector2.INF:
		var c := pp + Vector2(4, 4)
		_placer_camera(Vector3(pp.x, gen.hauteur(pp.x, pp.y) + 1.6, pp.y), Vector3(c.x, gen.hauteur(c.x, c.y), c.y))
		await _photo(dossier, "sol4_herbe")
	for k in gen.N * gen.N:
		if gen.marque[k] == 4 and k % 37 == 0:
			var x := -GenMonde.TAILLE * 0.5 + (k % gen.N) * GenMonde.PAS
			var z := -GenMonde.TAILLE * 0.5 + (k / gen.N) * GenMonde.PAS
			if Vector2(x, z).length() > 200.0:
				_placer_camera(Vector3(x, gen.hauteur(x, z) + 3.0, z), Vector3(x + 8, gen.hauteur(x + 8, z), z + 4))
				break
	await _photo(dossier, "sol5_champ")
	var pm := _trouver(GenMonde.B.MONTAGNE)
	if pm != Vector2.INF:
		_placer_camera(Vector3(pm.x - 25, gen.hauteur(pm.x - 25, pm.y) + 6, pm.y), Vector3(pm.x, gen.hauteur(pm.x, pm.y) + 4, pm.y))
		await _photo(dossier, "sol6_roche")



func _ips() -> String:
	return "     %d img/s (%s)" % [Engine.get_frames_per_second(), Qualite.nom_niveau()] if Qualite.o.afficher_ips else ""


# ---------------------------------------------------------------------------------------------- banc d'essai

## Parcours fixe de 30 s (ville, rue, forêt, cascade, vue d'ensemble) ; mesure les images par seconde
const BANC_DUREE := 30.0


func banc_essai() -> void:
	if not libre:
		basculer_libre()
	_banc = 0.0
	_banc_ips.clear()


func _banc_points() -> Array:
	var hv := gen.h_ville
	var pts := [[Vector3(170, hv + 90, 200), Vector3(0, hv, 0)], [Vector3(10, hv + 4, 60), Vector3(0, hv + 2, 0)],
		[Vector3(-30, hv + 3, -10), Vector3(-80, hv, -80)]]
	var pf := _trouver(GenMonde.B.FORET)
	if pf != Vector2.INF:
		pts.append([Vector3(pf.x - 40, gen.hauteur(pf.x - 40, pf.y) + 3, pf.y), Vector3(pf.x + 20, gen.hauteur(pf.x, pf.y) + 2, pf.y)])
	if gen.cascades.size() > 0:
		var c: Dictionary = gen.cascades[0]
		var b: Vector3 = c.bas
		var d: Vector2 = c.dir
		pts.append([b + Vector3(d.x, 0, d.y) * 35.0 + Vector3.UP * 8.0, (c.haut + c.bas) * 0.5])
	pts.append([Vector3(0, 500, 700), Vector3(0, 0, 0)])
	return pts


func _banc_pas(dt: float) -> void:
	_banc += dt
	if _banc > 0.5:
		_banc_ips.append(1.0 / maxf(dt, 0.0001))
	var pts := _banc_points()
	var u := clampf(_banc / BANC_DUREE, 0.0, 0.9999) * (pts.size() - 1)
	var i := int(u)
	var f := smoothstep(0.0, 1.0, u - i)
	var p: Vector3 = (pts[i][0] as Vector3).lerp(pts[i + 1][0], f)
	var c: Vector3 = (pts[i][1] as Vector3).lerp(pts[i + 1][1], f)
	_placer_camera(p, c)
	herbe.suivre(cam.global_position)
	arbres.suivre(cam.global_position)
	_suivre_sol(cam.global_position)
	_faune(dt)
	hud.text = "BANC D'ESSAI · qualité %s · %d / %d s · %d img/s" % [Qualite.nom_niveau(), int(_banc), int(BANC_DUREE), Engine.get_frames_per_second()]
	if _banc >= BANC_DUREE:
		_banc = -1.0
		var tri := _banc_ips.duplicate()
		tri.sort()
		var moy := 0.0
		for x in _banc_ips:
			moy += x
		moy /= maxf(_banc_ips.size(), 1)
		var bas1: float = tri[int(tri.size() * 0.01)] if tri.size() > 0 else 0.0
		var mini: float = tri[0] if tri.size() > 0 else 0.0
		var txt := "Banc d'essai (%s) : moyenne %d img/s · 1 %% les plus lentes %d img/s · minimum %d img/s" % [Qualite.nom_niveau(), int(moy), int(bas1), int(mini)]
		print(txt)
		var fa := FileAccess.open("user://banc_essai.txt", FileAccess.WRITE)
		if fa:
			fa.store_string(txt + "\n")
		basculer_libre()
		menu.resultat = txt
		menu.ouvrir()



func _captures_qualite(dossier: String) -> void:
	# même vue (un vallon boisé, ras du sol puis de haut) dans les quatre qualités, puis le menu
	var pf := _trouver(GenMonde.B.FORET)
	if pf == Vector2.INF:
		pf = Vector2(250, 250)
	var o := pf + Vector2(-50, -30)
	var vues := [[Vector3(o.x, gen.hauteur(o.x, o.y) + 2.0, o.y), Vector3(pf.x, gen.hauteur(pf.x, pf.y) + 2.0, pf.y)],
		[Vector3(o.x - 120, gen.hauteur(o.x, o.y) + 90.0, o.y - 120), Vector3(pf.x + 100, gen.hauteur(pf.x, pf.y), pf.y + 100)]]
	for niv in 4:
		Qualite.niveau = niv
		if not libre:
			basculer_libre()
		appliquer_qualite()
		for i in vues.size():
			_placer_camera(vues[i][0], vues[i][1])
			await _photo(dossier, "q%d_%s_%s" % [niv, Qualite.NOMS[niv].to_lower(), ["sol", "haut"][i]], 1.0)
	Qualite.niveau = 2
	appliquer_qualite()
	basculer_libre()
	menu.ouvrir()
	await _attendre(0.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dossier.path_join("menu.png"))
	print("capture : menu")


## Ce que voit vraiment le joueur : dans la rue, dans l'herbe après avoir marché, puis la pause
func _captures_jeu(dossier: String) -> void:
	var porte: Vector2 = gen.portes[0][0]
	var p := porte * 0.62
	_poser_heros(p, atan2(-porte.x, -porte.y), "aventurier")
	heros.pitch_cam = -0.35
	herbe.suivre(heros.global_position, true)
	arbres.suivre(heros.global_position)
	_suivre_sol(heros.global_position)
	await _attendre(1.0)
	await _photo_vite(dossier, "j1_rue")
	# test : en avançant image par image, les tuiles proches passent bien au niveau de détail maximal
	var q := porte * 1.75
	for i in 80:
		var r := p.lerp(q, i / 79.0)
		herbe.suivre(Vector3(r.x, 0, r.y))
		arbres.suivre(Vector3(r.x, 0, r.y))
	for i in 80:
		herbe.suivre(Vector3(q.x, 0, q.y))
		arbres.suivre(Vector3(q.x, 0, q.y))
	var c := Vector2i(int(floor(q.x / Herbe.TUILE)), int(floor(q.y / Herbe.TUILE)))
	var pire := 0
	for dj in [-1, 0, 1]:
		for di in [-1, 0, 1]:
			pire = maxi(pire, int(herbe._niveaux[c + Vector2i(di, dj)]))
	print("test tuiles en marchant : ", "OK" if pire == 0 else "ÉCHEC (niveau %d)" % pire)
	_poser_heros(q, atan2(porte.x, porte.y), "magicien")
	heros.pitch_cam = -0.3
	await _attendre(1.0)
	await _photo_vite(dossier, "j2_route")
	menu.ouvrir()
	await _attendre(0.6)
	await _photo_vite(dossier, "j3_pause")
