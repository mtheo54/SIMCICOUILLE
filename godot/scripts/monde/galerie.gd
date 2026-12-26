class_name Galerie
extends CanvasLayer
## La galerie des boss (accueil, « GALERIE DES BOSS ») : on choisit le boss, son niveau, la partie du combat où commencer et la
## difficulté, mais aussi son propre niveau et celui de chaque sort (au plus haut tant qu'on n'y touche pas). Tous les boss sont
## là dès le début, même jamais rencontrés, secrets compris (demande du créateur, 26/12/2026). On se bat dans la vraie arène.
## Rien ne s'écrit dans la partie : seules les classes, les armes et les sorts choisis ici sont retenus, à part (Partie.EQUIPEMENT).
## F2, ou la tuile GALERIE de la pause, rouvre l'écran à tout moment. À plusieurs, l'hôte choisit pour tous (reseau/salle.gd).

## Dans l'ordre où l'aventure les fait rencontrer
const LISTE := ["roi_gobelin", "chene", "hydre", "ver", "yeti", "colosse", "kitsune", "meduse", "titan", "ryu", "dragon", "reveil", "lune", "soleil", "nuit"]
const SEUL := ["lune", "meduse", "titan"] # se battent seuls : lui par nature, les deux autres n'ont pas été essayés à plusieurs
const NIVEAUX := [1, 60]
const TIERS := ["Du début", "Aux deux tiers de sa vie", "Au dernier tiers"]
const PARTIES := {"reveil": ["Du début : le balancier", "Deuxième partie", "Troisième partie"], "lune": ["Du début"],
	"soleil": ["Première partie", "Deuxième partie", "Troisième partie", "Quatrième partie", "Cinquième partie"],
	"nuit": ["Première partie", "Deuxième partie", "Troisième partie", "Quatrième partie", "Cinquième partie", "Sixième partie"]}

static var combat := {}                   # le combat en cours ou le dernier : {id, niveau, phase, difficulte}

var monde: Monde
var ecran: EcranGalerie
var occupe := false                       # on entre dans une arène, ou on en sort
var resultat := ""                        # « VAINCU EN 3 MIN 12 »
var _en_combat := false
var _prepare := false                     # la fiche, la Forge ou l'atelier est ouvert : on revient ici après
var _depuis := 0                          # ms
var _serie_gagne := false                 # ce boss de la série est tombé : un bonus, puis le suivant
var _difficulte := 1                      # celle du joueur, rendue en partant


static func niveau(id: String, normal: int) -> int:
	return int(combat.niveau) if Partie.galerie and combat.get("id", "") == id else normal


static func phase() -> int:
	return int(combat.get("phase", 0))


static func parties(id: String) -> Array:
	return PARTIES.get(id, TIERS)


func preparer(m: Monde) -> void:
	monde = m
	layer = 19
	process_mode = Node.PROCESS_MODE_ALWAYS
	combat = {}
	_difficulte = int(Qualite.o.difficulte)
	var c := m.combat
	c.maitrise.tout_debloque = true
	c.maitrise.fixe = true
	_reprendre_niveaux()
	c.calculer_stats(true)
	c.recompiler()
	m.menaces.actif = false
	ecran = EcranGalerie.new()
	ecran.galerie = self
	add_child(ecran)


func _exit_tree() -> void:
	combat = {}
	Qualite.o.difficulte = _difficulte
	Qualite.sauver()
	Difficulte.regler_alertes()


## Les niveaux de la dernière fois (Partie.reglages) ; au plus haut pour tout ce qu'on n'a pas réglé
func _reprendre_niveaux() -> void:
	var c := monde.combat
	var r := Partie.reglages
	var cl: Dictionary = r.get("classes", {})
	for s: String in Specialites.LISTE:
		c.memoire[s] = [clampi(int(cl.get(s, Specialites.NIVEAU_MAX)), 1, Specialites.NIVEAU_MAX), 0.0]
	c.niveaux_spe = [c.memoire[c.duo[0]][0], c.memoire[c.duo[1]][0]]
	c.xp = [0.0, 0.0]
	c.maitrise.defaut = clampi(int(r.get("defaut", 10)), 1, 10)
	c.maitrise.sorts.clear()
	var l: Dictionary = r.get("sorts", {})
	for nom: String in l:
		c.maitrise.regler(nom, int(l[nom]))


## Le niveau d'une de nos deux classes (0 ou 1). En plein combat, on ne regagne pas sa vie pour autant.
func niveau_classe(i: int, n: int) -> void:
	var c := monde.combat
	c.niveaux_spe[i] = clampi(n, 1, Specialites.NIVEAU_MAX)
	c.memoire[c.duo[i]] = [c.niveaux_spe[i], 0.0]
	c.calculer_stats(not en_combat())
	_garder()


## La maîtrise d'un sort ou d'une arme, de 1 à 10. Sans nom : de tout à la fois.
func maitrise(nom: String, n: int) -> void:
	var c := monde.combat
	if nom == "":
		c.maitrise.sorts.clear()
		c.maitrise.defaut = clampi(n, 1, 10)
	else:
		c.maitrise.regler(nom, n)
	c._fiches.clear()                        # la force d'une arme en dépend
	c.calculer_stats(not en_combat())
	_garder()


func _garder() -> void:
	var c := monde.combat
	var cl := {}
	for s: String in c.memoire:
		cl[s] = int(c.memoire[s][0])
	var l := {}
	for nom: String in c.maitrise.sorts:
		l[nom] = c.maitrise.niveau(nom)
	Partie.reglages = {"classes": cl, "sorts": l, "defaut": c.maitrise.defaut, "records": Partie.reglages.get("records", {})}
	c.sauver()


## Les boss qu'on peut choisir : tous
func liste() -> Array:
	return LISTE.filter(func(x: String) -> bool: return not (Reseau.actif and x in SEUL))


func _process(_dt: float) -> void:
	if monde == null or occupe:
		return
	if Serie.en_cours() and _en_combat and Arene.dedans and Arene.dedans.essais > 0:
		arreter_serie()                      # une seule vie : tomber l'arrête
		quitter_le_combat()
		return
	if _prepare and not (monde.forge.visible or monde.fiche.visible):
		_prepare = false
		ouvrir()
	if _en_combat and Arene.dedans == null and not monde.envers.occupe and not monde.envers.chez_lune:
		_en_combat = false
		Reseau.salle.fermer()
		if monde.en_bas:
			monde.envers.sortir()
		if Serie.en_cours() and _serie_gagne:
			_serie_gagne = false
			Serie.cours.proposer()
			return
		if Serie.en_cours():
			arreter_serie()                  # il a renoncé
		_soigner()
		ouvrir()


func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F2:
		if ecran.visible:
			fermer()
		else:
			ouvrir()
		get_viewport().set_input_as_handled()


func ouvrir() -> void:
	if ecran.visible or occupe or monde.envers.occupe or monde.ecran_ouvert() or monde.combat.mort:
		return
	monde.combat.relacher()
	Reseau.pause(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ecran.ouvrir()


func fermer() -> void:
	if not ecran.visible:
		return
	ecran.visible = false
	Reseau.pause(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _soigner() -> void:
	monde.combat.pv = monde.combat.pv_max
	monde.combat.mana = monde.combat.mana_max
	monde.combat.repos.clear()


# ---------------------------------------------------------------- se préparer

## quoi : « classes », « sorts » ou « armes »
func se_preparer(quoi: String) -> void:
	fermer()
	_prepare = true
	if quoi == "classes":
		monde.fiche.ouvrir()
		return
	monde.forge.ouvrir()
	if quoi == "armes" and not monde.forge.en_atelier():
		monde.forge.montrer_atelier()


# ---------------------------------------------------------------- la série

## Cinq boss à la suite, un bonus au choix entre deux (Serie). jour : le défi du jour
func lancer_serie(jour: bool) -> void:
	if Reseau.actif or occupe or en_combat():
		return
	if Serie.en_cours():
		arreter_serie()
	var s := Serie.new()
	s.preparer(self, jour, int(ecran.reglage.difficulte))
	add_child(s)
	_serie_gagne = false
	_soigner()
	if jour:
		monde.interface.annoncer("DÉFI DU JOUR", Color(1.0, 0.8, 0.3), "%s. %s" % [s.regle[0], s.regle[1]])
	jouer(s.combat())


func arreter_serie() -> void:
	var s := Serie.cours
	resultat = "%s : ARRÊTÉE AU %s COMBAT" % ["DÉFI DU JOUR" if s.jour else "SÉRIE", "1ER" if s.rang == 0 else "%dE" % (s.rang + 1)]
	Serie.cours = null
	s.queue_free()
	monde.combat.calculer_stats(false)


func _serie_vaincu() -> void:
	var s := Serie.cours
	s.rang += 1
	if s.rang < Serie.LONGUEUR:
		_serie_gagne = true
		monde.combat.soigner(monde.combat.pv_max * Serie.REPOS)
		return
	var t := int(s.temps)
	resultat = "%s : LES %d BOSS EN %d MIN %02d%s" % ["DÉFI DU JOUR" if s.jour else "SÉRIE", Serie.LONGUEUR, t / 60, t % 60, ", RECORD !" if s.record() else ""]
	Serie.cours = null
	s.queue_free()
	monde.combat.calculer_stats(false)


# ---------------------------------------------------------------- se battre

func combattre(r: Dictionary) -> void:
	if Reseau.actif:
		Reseau.salle.lancer(r)
	else:
		jouer(r)


func jouer(r: Dictionary) -> void:
	if occupe:
		return
	fermer()
	_prepare = false
	for x in [monde.menu, monde.forge, monde.fiche]:
		if x.visible:
			x.fermer()
	occupe = true
	_en_combat = false
	await _partir()
	combat = r.duplicate()
	resultat = ""
	Qualite.o.difficulte = clampi(int(r.difficulte), 0, 3)
	Difficulte.regler_alertes()
	if not Serie.en_cours():
		_soigner()                           # dans une série, on garde ses blessures
	if r.id == "lune":
		await _chez_lui()
	else:
		await Arene.entrer(monde, r.id, int(r.get("forme", 1)))
	_depuis = Time.get_ticks_msec()
	_en_combat = true
	occupe = false


## Quitter ce combat, sans rien perdre
func quitter_le_combat() -> void:
	fermer()
	if occupe or not en_combat():
		return
	occupe = true
	await _partir()
	occupe = false


func en_combat() -> bool:
	return Arene.dedans != null or monde.envers.chez_lune


func _partir() -> void:
	if Arene.dedans:
		await Arene.dedans.sortir()
	elif monde.en_bas:
		monde.envers.sortir()


## Lui se bat chez lui, de l'autre côté : pas d'arène à bâtir, mais la ville du dessous, la première fois
func _chez_lui() -> void:
	var e := monde.envers
	e.occupe = true
	monde.heros.fige = true
	if e.voile.k > 1.99:
		e.voile.k = 0.0
	await e.voile.aller(1.0, 0.4)
	await e.batir()
	e.entrer()
	e.entrer_face()
	e.voile.aller(2.0, 0.8)


## Le boss est tombé : ni récompense ni suite de l'histoire, on revient choisir
func vaincu(a: Arene) -> void:
	var s := (Time.get_ticks_msec() - _depuis) / 1000
	resultat = "%s VAINCU EN %s%s" % [String(a.boss.fiche.nom).to_upper(), "%d MIN %02d" % [s / 60, s % 60] if s >= 60 else "%d SECONDES" % s, "" if a.essais == 0 else ", APRÈS %d CHUTE%s" % [a.essais, "S" if a.essais > 1 else ""]]
	if Serie.en_cours():
		_serie_vaincu()
	else:
		_soigner()
	monde.ecran.hitstop(0.25)
	Bruits.jouer(monde.heros, "victoire", monde.heros.global_position, 1.0, 2.0)
	monde.interface.annoncer("BOSS VAINCU", a.boss.fiche.couleur, String(a.boss.fiche.nom).to_upper())
	await get_tree().create_timer(3.6, false).timeout
	if is_instance_valid(a) and Arene.dedans == a:
		a.sortir()
