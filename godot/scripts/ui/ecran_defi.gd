class_name EcranDefi
extends CanvasLayer
## Avant chaque boss de l'aventure : sa forme, la difficulté de ce combat, la relique qu'on porte. Aucun niveau n'est exigé (demande du
## créateur, 26/12/2026) : l'écran dit seulement celui qu'il conseille. La difficulté choisie ici ne vaut que pour ce combat.

const PLUS := [-3, 0, 4, 9]              # niveau conseillé, selon la difficulté

var monde: Monde
var id := ""
var forme := 1
var difficulte := 1
var _d: Control
var _l: VBoxContainer
var _bouton: Control
var _portraits := {}


func _ready() -> void:
	layer = 21
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_d = Control.new()
	_d.set_anchors_preset(Control.PRESET_FULL_RECT)
	_d.mouse_filter = Control.MOUSE_FILTER_STOP
	_d.draw.connect(_dessiner)
	add_child(_d)
	_l = VBoxContainer.new()
	_l.add_theme_constant_override("separation", 12)
	_d.add_child(_l)


func ouvrir(nom: String) -> void:
	if visible or (Arene.dedans and not Arene.dedans.has_method("defier")) or monde.envers.occupe or monde.ecran_ouvert():
		return
	id = nom
	forme = Formes.ouvertes(monde.combat, id)
	difficulte = int(Qualite.o.difficulte)
	monde.combat.relacher()
	visible = true
	Reseau.pause(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_remplir()


func fermer() -> void:
	if not visible:
		return
	visible = false
	Reseau.pause(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func combattre() -> void:
	if not visible:
		return
	fermer()
	monde.ecran.secousse(0.6)
	if Arene.dedans and Arene.dedans.has_method("defier"):
		Arene.dedans.call("defier", difficulte)
		return
	Arene.entrer(monde, id, forme, difficulte)


func conseille() -> int:
	return maxi(int(Formes.fiche(id, forme).niveau) + int(PLUS[difficulte]), 1)


## Ce que l'on risque, sans jamais interdire
func avis() -> String:
	var e := conseille() - monde.combat.niveau_heros()
	if e <= 0:
		return "Tu es de taille."
	if e <= 4:
		return "Ce sera serré."
	if e <= 10:
		return "Il est bien plus fort que toi."
	return "C'est de la folie. Vas-y quand même, si tu veux."


## La relique en jeu : [id, neuve ou plus forte que la nôtre], ou []
func en_jeu() -> Array:
	if not Reliques.DE_FORME.has(id) or Reliques.DE_FORME[id][forme - 1] == "":
		return []
	var r: String = Reliques.DE_FORME[id][forme - 1]
	return [r, difficulte > int(monde.combat.reliques.get(r, -1))]


func _ligne(l: LigneReglage) -> void:
	l.custom_minimum_size = Vector2(680, 52)
	_l.add_child(l)


func _remplir() -> void:
	for n in _l.get_children():
		_l.remove_child(n)
		n.queue_free()
	if Formes.nombre(id) > 1:
		_ligne(LigneReglage.liste("Forme", Formes.noms(id, Formes.ouvertes(monde.combat, id)), forme - 1, func(v: float) -> void:
			forme = int(v) + 1
			_d.queue_redraw()))
	_ligne(LigneReglage.liste("Difficulté", Difficulte.NOMS, difficulte, func(v: float) -> void:
		difficulte = int(v)
		_d.queue_redraw()))
	var r := Reliques.a_soi(monde.combat)
	if not r.is_empty():
		_ligne(LigneReglage.liste("Relique", ["Aucune"] + r.map(func(x: String) -> String: return Reliques.LISTE[x][0]), r.find(monde.combat.relique) + 1, func(v: float) -> void:
			Reliques.porter(monde.combat, "" if int(v) == 0 else r[int(v) - 1])
			_d.queue_redraw()))
	_bouton = EcranReglages.BoutonPapier.new("COMBATTRE", combattre)
	_bouton.custom_minimum_size = Vector2(680, 66)
	_l.add_child(_bouton)
	var non := EcranReglages.BoutonPapier.new("PAS MAINTENANT", fermer)
	non.custom_minimum_size = Vector2(680, 50)
	_l.add_child(non)
	(func() -> void:
		if visible and is_instance_valid(_bouton) and _bouton.is_inside_tree():
			_bouton.grab_focus()).call_deferred()
	_d.queue_redraw()


func _input(e: InputEvent) -> void:
	if visible and (e.is_action_pressed("ui_cancel") or (e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_B, JOY_BUTTON_START])):
		fermer()
		get_viewport().set_input_as_handled()


func _dessiner() -> void:
	if id == "":
		return
	var vp := _d.get_viewport_rect().size
	var f := Formes.fiche(id, forme)
	var c: Color = f.couleur
	_l.position = Vector2(110, vp.y * 0.43)
	_d.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.03, 0.02, 0.07, 0.86))
	_d.draw_colored_polygon(PackedVector2Array([Vector2(vp.x - 620, -10), Vector2(vp.x - 220, -10), Vector2(vp.x - 480, vp.y + 10), Vector2(vp.x - 880, vp.y + 10)]), Color(c, 0.3))
	Decoupe.etiquette(_d, Vector2(110, vp.y * 0.17), String(f.nom).to_upper(), 76, Decoupe.NOIR, Decoupe.BLANC, 0.0, 601, 0, c)
	Decoupe.etiquette(_d, Vector2(114, vp.y * 0.235), String(f.titre), 26, Decoupe.BLANC, Decoupe.NOIR, 0.0, 602)
	var pret := conseille() <= monde.combat.niveau_heros()
	Decoupe.etiquette(_d, Vector2(114, vp.y * 0.31), "NIVEAU CONSEILLÉ : %d     TOI : %d" % [conseille(), monde.combat.niveau_heros()], 30, Decoupe.NOIR, Color(0.6, 0.95, 0.6) if pret else Color(1.0, 0.6, 0.45), 0.0, 603)
	Decoupe.etiquette(_d, Vector2(114, vp.y * 0.365), avis(), 24, Decoupe.BLANC, Color(Decoupe.NOIR, 0.9), 0.0, 604)
	var x := 870.0
	var l := vp.x - x - 70.0
	var h := l * 0.62
	var im := _portrait()
	if im:
		var cadre := Decoupe.froisser(Decoupe.biais(Vector2(x, 130), l, h, 14), forme + 3, 4.0)
		Decoupe.piece(_d, cadre, Decoupe.NOIR, Decoupe.BLANC, 5.0, c, Vector2(12, 12))
		var uv := PackedVector2Array()
		for p in cadre:
			uv.append(((p - Vector2(x, 130)) / Vector2(l + 14.0, h)).clamp(Vector2.ZERO, Vector2.ONE))
		_d.draw_colored_polygon(cadre, Color.WHITE, uv, im)
	var y := 130.0 + h + 48.0
	_d.draw_multiline_string(ThemeOnirique.gras(), Vector2(x + 14, y), f.get("conseil", EcranGalerie.CONSEILS.get(id, "")), HORIZONTAL_ALIGNMENT_LEFT, l - 20.0, 23, 4, Decoupe.BLANC)
	Decoupe.etiquette(_d, Vector2(x + 10, y + 130), "EXPÉRIENCE ×%s" % String.num(float(Difficulte.TABLE[difficulte].xp) / float(Difficulte.TABLE[1].xp), 1).replace(".", ","), 26, Decoupe.NOIR, Color(1.0, 0.82, 0.35), 0.0, 605)
	var g := en_jeu()
	if not g.is_empty():
		Decoupe.etiquette(_d, Vector2(x + 10, y + 176), ("À GAGNER : %s" if g[1] else "DÉJÀ À TOI : %s") % String(Reliques.LISTE[g[0]][0]).to_upper(), 26, Decoupe.NOIR, Decoupe.BLANC if g[1] else Color(0.7, 0.7, 0.74), 0.0, 606)
		_d.draw_string(ThemeOnirique.normal(), Vector2(x + 14, y + 212), Reliques.texte(g[0], difficulte), HORIZONTAL_ALIGNMENT_LEFT, l, 22, Decoupe.BLANC)
	if monde.combat.relique != "":
		_d.draw_string(ThemeOnirique.normal(), Vector2(114, vp.y - 40), "Tu portes : %s. %s" % [Reliques.LISTE[monde.combat.relique][0], Reliques.texte(monde.combat.relique, int(monde.combat.reliques.get(monde.combat.relique, 1)))], HORIZONTAL_ALIGNMENT_LEFT, vp.x - 240, 22, Color(Decoupe.BLANC, 0.85))


func _portrait() -> Texture2D:
	return portrait(id, forme, _portraits)


static func portrait(boss: String, n: int, garde: Dictionary) -> Texture2D:
	var cle := boss if n <= 1 else "%s_%d" % [boss, n]
	if not garde.has(cle):
		var p := "res://assets/galerie/%s.jpg" % cle
		garde[cle] = load(p) if ResourceLoader.exists(p) else (portrait(boss, n - 1, garde) if n > 1 else null)
	return garde[cle]
