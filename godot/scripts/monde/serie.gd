class_name Serie
extends CanvasLayer
## La série (galerie des boss) : cinq boss à la suite, de plus en plus forts, avec une seule vie. Entre deux combats on choisit un bonus
## parmi trois, qui se garde jusqu'au bout. Le défi du jour est la même série pour tout le monde, tirée de la date, avec sa règle.
## Les combats secrets n'y sont pas : elle ne les annonce à personne. Seul pour l'instant.

const LONGUEUR := 5
const BOSS := ["roi_gobelin", "chene", "hydre", "ver", "yeti", "colosse", "kitsune", "ryu", "dragon", "meduse", "titan"]
const REPOS := 0.35                      # vie rendue entre deux combats
## bonus : nom, effet, valeur (s'ajoute si on le reprend)
const BONUS := {
	"force": ["Poing serré", "Tes dégâts : +20 %", 0.2],
	"vie": ["Cœur large", "Ta vie maximum : +25 %", 0.25],
	"cuir": ["Cuir épais", "Tu encaisses 15 % de moins", 0.15],
	"vampire": ["Soif", "Chaque gros coup te rend un peu de vie", 0.012],
	"talent": ["Impatience", "Tes talents se rechargent 30 % plus vite", 0.3],
	"garde": ["Garde de fer", "Une parade nette te rend 6 % de ta vie", 0.06],
	"geste": ["Beau geste", "Les gestes de tes classes : moitié plus forts", 0.5],
	"fureur": ["Dos au mur", "Sous 40 % de vie, dégâts +60 %", 0.6],
	"soin": ["Grand repas", "Rend toute ta vie, tout de suite", 0.0],
	"souffle": ["Deuxième souffle", "Une fois, tu te relèves à la moitié de ta vie", 1.0],
}
## règle du défi du jour : nom, effet, dégâts infligés, dégâts reçus, niveau des boss en plus
const REGLES := [["Verre", "Tu frappes deux fois plus fort, tu encaisses deux fois plus.", 2.0, 2.0, 0], ["Montagne", "Les boss ont dix niveaux de plus, et tu frappes 40 % plus fort.", 1.4, 1.0, 10],
	["Patience", "Tu encaisses 40 % de moins, tu frappes 25 % moins fort.", 0.75, 0.6, 0], ["Pure", "Aucune règle : rien que toi et eux.", 1.0, 1.0, 0], ["Orage", "Tout le monde frappe 50 % plus fort.", 1.5, 1.5, 0]]

static var cours: Serie                  # la série en cours

var galerie: Galerie
var jour := false
var ordre: Array = []
var rang := 0                            # combien de boss battus
var pris := {}
var regle: Array = REGLES[3]
var niveau := 12
var difficulte := 1
var temps := 0.0
var _de := RandomNumberGenerator.new()
var _nettes := 0
var _boutons: VBoxContainer
var _dessin: Control
var _choix: Array = []


static func en_cours() -> bool:
	return is_instance_valid(cours)


static func k(nom: String) -> float:
	return float(cours.pris.get(nom, 0.0)) if en_cours() else 0.0


static func mult_degats(b: Combat) -> float:
	return (1.0 + k("force")) * float(cours.regle[2]) * (1.0 + (k("fureur") if b.pv < b.pv_max * 0.4 else 0.0)) if en_cours() else 1.0


static func mult_recus() -> float:
	return maxf(1.0 - k("cuir"), 0.3) * float(cours.regle[3]) if en_cours() else 1.0


## Dégâts infligés : la soif
static func a_blesse(b: Combat, d: float) -> void:
	if en_cours() and d > 20.0 and k("vampire") > 0.0 and b.pv > 0.0:
		b.pv = minf(b.pv + b.pv_max * k("vampire") * minf(d / 200.0, 1.0), b.pv_max)


## Il allait tomber : le deuxième souffle le garde debout, une fois
static func releve(b: Combat) -> bool:
	if k("souffle") <= 0.0:
		return false
	cours.pris["souffle"] = float(cours.pris.souffle) - 1.0
	b.pv = b.pv_max * 0.5
	b._invuln = 2.0
	b.arene.message("DEUXIÈME SOUFFLE", Color(0.6, 1.0, 0.7))
	b.arene.flash_ecran(0.5)
	Bruits.jouer(b.heros, "niveau", b.heros.global_position)
	return true


static func date() -> String:
	return Time.get_date_string_from_system()


static func regle_du_jour() -> Array:
	return REGLES[date().hash() % REGLES.size()]


static func boss_connus() -> Array:
	return BOSS.filter(func(x: String) -> bool: return x in Galerie.LISTE)


func preparer(g: Galerie, du_jour: bool, diff: int) -> void:
	galerie = g
	jour = du_jour
	difficulte = 1 if jour else diff
	layer = 21
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	if jour:
		_de.seed = date().hash()
		regle = regle_du_jour()
	else:
		_de.randomize()
	var l := boss_connus()
	for i in LONGUEUR:
		ordre.append(l.pop_at(_de.randi() % l.size()))
	ordre.sort_custom(func(a: String, b: String) -> bool: return int(Boss.fiche_de(a).niveau) < int(Boss.fiche_de(b).niveau))
	niveau = clampi(int(g.monde.combat.niveau_heros() * 0.4), 2, 30)
	cours = self
	_nettes = g.monde.combat.parades_nettes


func _exit_tree() -> void:
	if cours == self:
		cours = null
	if galerie and is_instance_valid(galerie.monde):
		galerie.monde.combat.calculer_stats(false)


func combat() -> Dictionary:
	return {"id": ordre[rang], "niveau": clampi(niveau + rang * 4 + int(regle[4]), 1, 60), "phase": 0, "difficulte": difficulte}


func _process(dt: float) -> void:
	if get_tree().paused or galerie == null:
		return
	var b := galerie.monde.combat
	if galerie.en_combat() and not galerie.occupe:
		temps += dt
	if b.parades_nettes > _nettes and k("garde") > 0.0:
		b.soigner(b.pv_max * k("garde"))
	_nettes = b.parades_nettes


# ---------------------------------------------------------------- choisir un bonus

func proposer() -> void:
	_choix = BONUS.keys().filter(func(x: String) -> bool: return x != "souffle" or not pris.has(x))
	while _choix.size() > 3:
		_choix.remove_at(_de.randi() % _choix.size())
	if _dessin == null:
		_dessin = Control.new()
		_dessin.set_anchors_preset(Control.PRESET_FULL_RECT)
		_dessin.mouse_filter = Control.MOUSE_FILTER_STOP
		_dessin.draw.connect(_dessiner)
		add_child(_dessin)
		_boutons = VBoxContainer.new()
		_boutons.add_theme_constant_override("separation", 26)
		_dessin.add_child(_boutons)
	for n in _boutons.get_children():
		_boutons.remove_child(n)
		n.queue_free()
	for x: String in _choix:
		var bt := EcranReglages.BoutonPapier.new(BONUS[x][0], prendre.bind(x))
		bt.custom_minimum_size = Vector2(620, 62)
		_boutons.add_child(bt)
	visible = true
	Reseau.pause(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_placer()
	(func() -> void:
		if visible and _boutons.get_child_count() > 0:
			(_boutons.get_child(0) as Control).grab_focus()).call_deferred()


func _placer() -> void:
	var vp := _dessin.get_viewport_rect().size
	_boutons.position = Vector2(vp.x * 0.5 - 560.0, vp.y * 0.42)
	_dessin.queue_redraw()


func _dessiner() -> void:
	var vp := _dessin.get_viewport_rect().size
	_dessin.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.03, 0.02, 0.07, 0.82))
	Decoupe.etiquette(_dessin, Vector2(vp.x * 0.5, vp.y * 0.2), "%d SUR %d" % [rang, LONGUEUR], 84, Decoupe.NOIR, Decoupe.BLANC, 0.5, 501, 0, Color(1.0, 0.8, 0.3))
	Decoupe.etiquette(_dessin, Vector2(vp.x * 0.5, vp.y * 0.28), "Choisis un bonus : il te suit jusqu'au bout.   Ensuite : %s" % String(Boss.fiche_de(ordre[rang]).nom), 30, Decoupe.BLANC, Decoupe.NOIR, 0.5, 502)
	for i in _choix.size():
		var y := _boutons.position.y + i * 88.0 + 42.0
		Decoupe.etiquette(_dessin, Vector2(vp.x * 0.5 + 90.0, y), BONUS[_choix[i]][1], 24, Decoupe.BLANC, Color(Decoupe.NOIR, 0.9), 0.0, 503 + i)
	var l := pris.keys().map(func(x: String) -> String: return String(BONUS[x][0]))
	if not l.is_empty():
		Decoupe.etiquette(_dessin, Vector2(vp.x * 0.5, vp.y * 0.86), "Déjà pris : " + ", ".join(l), 22, Decoupe.BLANC, Color(Decoupe.NOIR, 0.9), 0.5, 510)


func prendre(x: String) -> void:
	if not visible:
		return
	visible = false
	Reseau.pause(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var b := galerie.monde.combat
	pris[x] = float(pris.get(x, 0.0)) + float(BONUS[x][2])
	b.calculer_stats(false)
	if x == "soin":
		pris.erase(x)
		b.pv = b.pv_max
	Bruits.jouer(b.heros, "gemme", b.heros.global_position, 1.0, 6.0)
	galerie.jouer(combat())


## Le meilleur temps, à part de la partie (Partie.reglages)
func record() -> bool:
	var cle := "jour" if jour else "serie"
	var r: Dictionary = Partie.reglages.get("records", {})
	var avant: Array = r.get(cle, ["", 0.0])
	var neuf: bool = float(avant[1]) <= 0.0 or temps < float(avant[1]) or (jour and String(avant[0]) != date())
	if neuf:
		r[cle] = [date(), temps]
		Partie.reglages["records"] = r
		galerie.monde.combat.sauver()
	return neuf
