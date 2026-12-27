class_name Rapide
extends CanvasLayer
## Le mode rapide, choisi en créant un monde : quinze minutes pour battre les douze boss. Pas de missions, pas d'histoire : la liste
## (touche du journal) mène droit au boss choisi. Le grappin est là dès le début, l'expérience va très vite. Quand le temps est écoulé,
## rien ne s'arrête : chaque boss gagne 0,5 % de vie et de force toutes les dix secondes, même en plein combat. Ce monde a sa propre
## sauvegarde. Monsieur Lune, Monsieur Soleil et la Nuit blanche n'en font pas partie : ils restent dans l'histoire.

const TEMPS := 900.0
const PAS := 10.0
const PLUS := 0.005
const RECORD := "user://rapide_record.json"
const OR := Color(1.0, 0.82, 0.35)
const ROUGE := Color(1.0, 0.25, 0.2)

static var courant: Rapide
static var k := 1.0                      # force des boss en ce moment (1 : normale)

var monde: Monde
var reste := TEMPS                       # négatif : temps en trop
var total := 0.0                         # temps joué, pour le record
var fini := false
var lance := false
var ecran: Control
var _grille: GridContainer
var _portraits := {}
var _garde := 0.0


static func liste() -> Array:
	return Galerie.LISTE.filter(func(x: String) -> bool: return not x in ["lune", "soleil", "nuit"] and not x in BossPretendant.QUI)


static func pour(id: String) -> float:
	return 1.0 if id in ["lune", "soleil", "nuit"] or Olympiens.existe(id) or id in BossPretendant.QUI else k


## Ce que reçoit le héros, face à un boss
static func recu() -> float:
	return k if k > 1.0 and Arene.dedans and pour(Arene.dedans.id) > 1.0 else 1.0


func preparer(m: Monde) -> void:
	monde = m
	courant = self
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	var d: Dictionary = Partie.reprise.get("rapide", {})
	reste = float(d.get("reste", TEMPS))
	total = float(d.get("total", 0.0))
	fini = bool(d.get("fini", false))
	k = _force()
	ecran = Control.new()
	ecran.set_anchors_preset(Control.PRESET_FULL_RECT)
	ecran.visible = false
	ecran.draw.connect(_dessiner)
	add_child(ecran)
	_grille = GridContainer.new()
	_grille.columns = 2
	_grille.add_theme_constant_override("h_separation", 40)
	_grille.add_theme_constant_override("v_separation", 12)
	_grille.position = Vector2(110, 330)
	ecran.add_child(_grille)


func _exit_tree() -> void:
	k = 1.0
	courant = null


func etat() -> Dictionary:
	return {"reste": reste, "total": total, "fini": fini}


func partir() -> void:
	lance = true
	if total < 1.0:
		monde.interface.annoncer("QUINZE MINUTES", OR, "DOUZE BOSS. LA LISTE : %s" % Touches.nom("journal"))


func battus() -> int:
	return liste().filter(func(x: String) -> bool: return monde.combat.boss_vaincus.has(x)).size()


func _force() -> float:
	return 1.0 + PLUS * floorf(maxf(-reste, 0.0) / PAS)


func _process(dt: float) -> void:
	if monde == null or not lance or get_tree().paused or fini or monde.envers.occupe:
		return
	var avant := reste
	reste -= dt
	total += dt
	_garde += dt
	if _garde > 60.0 and not Arene.dedans:
		_garde = 0.0
		monde.combat.sauver()
	if avant > 0.0 and reste <= 0.0:
		monde.interface.annoncer("TEMPS ÉCOULÉ", ROUGE, "LES BOSS GRANDISSENT. TOUTES LES DIX SECONDES, ENCORE UN PEU")
		Bruits.jouer(monde.heros, "sonnette", monde.heros.global_position, 0.4, 4.0)
	var f := _force()
	if f > k:
		grandir(f)
	if battus() >= liste().size():
		_gagner()


## Tous les boss debout grandissent, et gardent la même part de vie
func grandir(f: float) -> void:
	var r := f / k
	k = f
	for b in get_tree().get_nodes_in_group("monstres"):
		if b is Boss and not b.mort and pour(b.espece) > 1.0:
			b.pv_max *= r
			b.pv *= r


func _gagner() -> void:
	fini = true
	var record := meilleur()
	var neuf := record <= 0.0 or total < record
	if neuf:
		var f := FileAccess.open(RECORD, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify({"temps": total}))
	monde.combat.sauver()
	await get_tree().create_timer(5.0).timeout
	monde.interface.annoncer("TOUS BATTUS EN %s" % ecrit(total), OR, "NOUVEAU RECORD" if neuf else "TON RECORD : %s" % ecrit(record))


static func meilleur() -> float:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(RECORD)) if FileAccess.file_exists(RECORD) else null
	return float(d.get("temps", 0.0)) if d is Dictionary else 0.0


static func ecrit(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]


# ---------------------------------------------------------------- la liste

func ouvrir() -> void:
	if ecran.visible or Arene.dedans or monde.envers.occupe or monde.ecran_ouvert():
		return
	monde.combat.relacher()
	for n in _grille.get_children():
		_grille.remove_child(n)
		n.queue_free()
	var premier: Control
	for id: String in liste():
		var f := Formes.fiche(id, 1)
		var bat: bool = monde.combat.boss_vaincus.has(id)
		var b := EcranReglages.BoutonPapier.new("%s   %s" % [String(f.nom).to_upper(), "BATTU" if bat else "NIV %d" % int(f.niveau)], _aller.bind(id))
		b.custom_minimum_size = Vector2(620, 62)
		b.modulate.a = 0.4 if bat else 1.0
		_grille.add_child(b)
		if premier == null and not bat:
			premier = b
	ecran.visible = true
	Reseau.pause(true)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if Touches.manette else Input.MOUSE_MODE_VISIBLE
	if premier:
		premier.grab_focus.call_deferred()
	ecran.queue_redraw()


func fermer() -> void:
	if ecran.visible:
		ecran.visible = false
		Reseau.pause(false)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _aller(id: String) -> void:
	if monde.combat.boss_vaincus.has(id):
		ThemeOnirique.son(get_tree().root, 220.0, 0.14)
		return
	fermer()
	monde.defi.ouvrir(id)


func _input(e: InputEvent) -> void:
	if ecran and ecran.visible and (e.is_action_pressed("ui_cancel") or Touches.appui(e, "journal") or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_B)):
		fermer()
		get_viewport().set_input_as_handled()


func _dessiner() -> void:
	var vp := ecran.get_viewport_rect().size
	ecran.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.03, 0.02, 0.07, 0.88))
	Decoupe.etiquette(ecran, Vector2(110, 150), "MODE RAPIDE", 76, Decoupe.NOIR, Decoupe.BLANC, 0.0, 701, 0, OR)
	Decoupe.etiquette(ecran, Vector2(114, 222), "CHOISIS TON PROCHAIN BOSS. TU PARS TOUT DE SUITE.", 26, Decoupe.BLANC, Decoupe.NOIR, 0.0, 702)
	Decoupe.etiquette(ecran, Vector2(114, 268), ligne(), 26, Decoupe.NOIR, OR if reste > 0.0 else ROUGE, 0.0, 703)


func ligne() -> String:
	var t := "%d SUR %d" % [battus(), liste().size()]
	if fini:
		return "TOUS BATTUS EN %s" % ecrit(total)
	return "%s   ·   %s" % [ecrit(reste), t] if reste > 0.0 else "BOSS +%s %%   ·   %s" % [String.num((k - 1.0) * 100.0, 1).replace(".", ","), t]


## Toujours visible, même en combat
func afficher(ci: Control, vp: Vector2, pas: int) -> void:
	if fini or not lance:
		return
	var presse := reste < 60.0 and fmod(reste, 1.0) > 0.5
	Decoupe.etiquette(ci, Vector2(vp.x * 0.5, vp.y - 34.0), ligne(), 30, Decoupe.BLANC if reste <= 0.0 else Decoupe.NOIR, ROUGE if reste <= 0.0 or presse else OR, 0.5, 710, pas)
