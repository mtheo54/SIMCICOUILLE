class_name Galerie
extends CanvasLayer
## La galerie des boss (accueil, « GALERIE DES BOSS ») : on choisit le boss, son niveau, la partie du combat où commencer et la
## difficulté ; le héros est au niveau maximum, tous les sorts et toutes les armes sont ouverts. On se bat dans la vraie arène.
## Rien ne s'écrit dans la partie : seules les classes, les armes et les sorts choisis ici sont retenus, à part (Partie.EQUIPEMENT).
## F2, ou la tuile GALERIE de la pause, rouvre l'écran à tout moment. À plusieurs, l'hôte choisit pour tous (reseau/salle.gd).

## Dans l'ordre où l'aventure les fait rencontrer
const LISTE := ["roi_gobelin", "chene", "hydre", "ver", "yeti", "colosse", "kitsune", "ryu", "dragon", "reveil", "lune", "soleil", "nuit"]
## Ceux-là n'existent pas tant qu'on ne les a pas rencontrés : pas un mot, pas une case vide
const SECRETS := ["lune", "soleil", "nuit"]
const SEUL := ["lune"]                    # se bat toujours seul, même quand on est plusieurs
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
	c.niveaux_spe = [Specialites.NIVEAU_MAX, Specialites.NIVEAU_MAX]
	c.xp = [0.0, 0.0]
	for s in Specialites.LISTE:              # en changeant de classe aussi, on reste au plus haut
		c.memoire[s] = [Specialites.NIVEAU_MAX, 0.0]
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


## Les boss qu'on peut choisir. « -- --tout » au lancement : tous, pour le créateur
func liste() -> Array:
	var tout := "--tout" in OS.get_cmdline_user_args()
	return LISTE.filter(func(x: String) -> bool:
		if x in SECRETS and not tout and not monde.combat.boss_vaincus.has(x) and not monde.trame.vus.has(x):
			return false
		return not (Reseau.actif and x in SEUL))


func _process(_dt: float) -> void:
	if monde == null or occupe:
		return
	if _prepare and not (monde.forge.visible or monde.fiche.visible):
		_prepare = false
		ouvrir()
	if _en_combat and Arene.dedans == null and not monde.envers.occupe and not monde.envers.chez_lune:
		_en_combat = false
		Reseau.salle.fermer()
		if monde.en_bas:
			monde.envers.sortir()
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
	_soigner()
	if r.id == "lune":
		await _chez_lui()
	else:
		await Arene.entrer(monde, r.id)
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
	_soigner()
	monde.ecran.hitstop(0.25)
	monde.interface.annoncer("BOSS VAINCU", a.boss.fiche.couleur, String(a.boss.fiche.nom).to_upper())
	await get_tree().create_timer(3.6, false).timeout
	if is_instance_valid(a) and Arene.dedans == a:
		a.sortir()
