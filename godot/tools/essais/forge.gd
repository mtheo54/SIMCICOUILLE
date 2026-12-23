extends "base.gd"
# la Forge à la vraie souris (événements envoyés à la fenêtre) : DEV=1 en mode développeur
var bon := 0; var faux := 0
func v(t, x):
	if x: bon += 1; print("OK   ", t)
	else: faux += 1; print("FAUX ", t)
func _ready():
	Partie.dev = OS.has_environment("DEV"); super()
func img(k):
	for i in k: await get_tree().process_frame
func clic(q: Vector2, b := MOUSE_BUTTON_LEFT):
	var t = get_viewport().get_final_transform(); var mv = InputEventMouseMotion.new(); mv.position = t * q; mv.global_position = mv.position; mv.relative = Vector2(9, 0); Input.parse_input_event(mv); await img(2)
	for oui in [true, false]:
		var e = InputEventMouseButton.new(); e.button_index = b; e.pressed = oui; e.position = t * q; e.global_position = e.position; Input.parse_input_event(e); await img(2)
func touche(k):
	for oui in [true, false]:
		var e = InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = oui; Input.parse_input_event(e); await img(2)
func recette(nom):
	for z in m.forge._zones_recettes:
		if z[1] == nom: return (z[0] as Rect2).get_center()
	print("  recette absente : ", nom); return Vector2.ZERO
func scenario():
	var f = m.forge
	await touche(KEY_TAB); await img(5); print("  forge ", f.size, " écran ", f.get_viewport_rect().size, " souris ", Input.mouse_mode, " pause ", get_tree().paused)
	v("Tab ouvre la Forge", f.visible); v("elle couvre l'écran", f.size.x > 1000.0 and f.size.y > 600.0)
	await touche(KEY_1); f.queue_redraw(); await img(4)
	await clic(recette("Tornade glacée")); v("une recette se charge", c.recettes[0].nom == "Tornade glacée"); print("  ", c.recettes[0].nom)
	await clic(f._zones_emplacements[2][0].get_center()); v("changer d'emplacement", f.emplacement == 2)
	await touche(KEY_DELETE); v("vider", f.emplacement == 2 and c.grilles[2].is_empty())
	await clic((f._zones_runes["foudre"] as Rect2).get_center()); v("choisir une rune", f.rune_choisie == "foudre")
	var o = f._centre_grille()
	await clic(o + Runes.vers_pixel(Runes.SOURCE, f.TAILLE_HEX)); v("la poser", c.grilles[2].get(Runes.SOURCE, "") == "foudre")
	await clic(o + Runes.vers_pixel(Runes.SOURCE, f.TAILLE_HEX), MOUSE_BUTTON_RIGHT); v("la retirer", c.grilles[2].is_empty())
	if Partie.dev: await clic(recette("Éclipse éternelle")); v("un parchemin aussi", c.recettes[2].nom == "Éclipse éternelle" and c.maitrise.debloque(c.recettes[2]))
	else: await clic(recette("Éclipse éternelle")); v("un parchemin reste caché", c.grilles[2].is_empty())
	# avec chacun des sorts chargé, toutes les recettes restent à l'écran
	var courtes = []
	for x in Runes.RECETTES:
		c.grilles[2] = Runes.grille_de(x.nom); c.recompiler(); f.queue_redraw(); await img(2)
		if f._zones_recettes.size() != Runes.RECETTES.size(): courtes.append(x.nom)
	v("toutes les recettes restent affichées " + str(courtes), courtes.is_empty())
	if OS.has_environment("IMAGES"): await photo("forge")
	await touche(KEY_TAB); v("Tab ferme", not f.visible and not get_tree().paused)
	print("bilan ", bon, " bons, ", faux, " faux")
