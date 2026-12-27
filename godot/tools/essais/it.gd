extends Node
# l'introduction. PART=joue|passe|accueil
var bon := 0; var faux := 0
func v(t, c):
	if c: bon += 1; print("OK   ", t)
	else: faux += 1; print("FAUX ", t)
func att(s): await get_tree().create_timer(s).timeout
func touche(k, p):
	var e = InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = p; Input.parse_input_event(e)
func premier(n): return n.find_children("*", "Control", true, false).filter(func(x): return x is ItemMenu and x.is_visible_in_tree())[0]
func boutons(n): return n.find_children("*", "Control", true, false).filter(func(x): return x is ItemMenu).map(func(x): return x.libelle)
func scene(): return get_tree().current_scene.scene_file_path if get_tree().current_scene else ""
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	Qualite.charger()
	await get_tree().process_frame
	reparent(get_tree().root); get_tree().current_scene = null
	await call(OS.get_environment("PART"))
	print("== %d bons, %d faux" % [bon, faux]); get_tree().quit()
func ouvrir(s): get_tree().change_scene_to_file(s); await get_tree().process_frame; await get_tree().process_frame; await get_tree().process_frame
func joue():
	Qualite.o.intro_vue = false; Intro.suite = Intro.ACCUEIL
	await ouvrir(Intro.SCENE)
	var i = get_tree().current_scene
	v("quinze tableaux", i._plans.size() == 15)
	var ok = true; var avant = 0.0; var texte = ""
	for p in i._plans:
		ok = ok and is_equal_approx(p.debut, avant) and p.voix > p.debut and p.fin_voix > p.voix and p.fin > p.fin_voix; avant = p.fin; texte += Intro.TEXTE[p.id].to_lower() + " "
	v("le film est vraiment à l'écran (%s dans %s)" % [i._film.size, i._cadre.size], i._cadre.size.x > 100 and i._film.size.x >= i._cadre.size.x - 0.5 and i._film.size.y >= i._cadre.size.y - 0.5)
	v("minutage continu", ok)
	v("la voix dure autant que les images (%.1f / %.1f)" % [i._voix.stream.get_length(), avant], absf(i._voix.stream.get_length() - avant) < 0.5 and absf(i._ambiance.stream.get_length() - avant) < 0.5)
	v("le film dure autant (%.1f) et tourne" % i._film.get_stream_length(), absf(i._film.get_stream_length() - avant) < 0.5 and i._film.is_playing() and i._film.get_video_texture().get_size() == Vector2(1920, 864))
	v("aucun secret dit (ni Monsieur Lune, ni le dormeur)", not "lune" in texte and not "ton corps" in texte and not " lit " in texte)
	v("voix sur sa piste", i._voix.bus == "Voix" and i._voix.playing and AudioServer.get_bus_index("Voix") > 0)
	i.horloge_libre = true; var debords = 0; var lu = {}
	var t = 0.0
	while t < avant:
		i._peindre(t); t += 0.25
		if i._texte.modulate.a > 0.9: lu[i._texte.text] = i._texte.get_line_count()
	for z in [Vector2(1600, 900), Vector2(1000, 900), Vector2(2560, 700)]:
		i._cadre.size = z; i._cadrer(); if i._film.size.x < i._cadre.size.x - 0.5 or i._film.size.y < i._cadre.size.y - 0.5: debords += 1
	v("le film couvre le cadre sur tous les formats d'écran", debords == 0)
	v("quinze phrases affichées, sur une ligne (%s)" % str(lu.values().max()), lu.size() == 15 and lu.values().max() == 1)
	i._voix.stop(); i.temps = avant - 0.4; i.horloge_libre = false; await att(1.8)
	v("elle finit toute seule et mène à la suite", scene() == Intro.ACCUEIL)
	v("retenue comme vue, dans le fichier", Qualite.o.intro_vue and "intro_vue=true" in FileAccess.get_file_as_string(Qualite.FICHIER))
func passe():
	Qualite.o.intro_vue = false; Intro.suite = Intro.ACCUEIL
	await ouvrir(Intro.SCENE); var i = get_tree().current_scene
	await att(0.6); touche(KEY_SPACE, true); await att(0.3); touche(KEY_SPACE, false); await att(0.7)
	v("un appui court ne passe pas, l'aide s'affiche", scene() == Intro.SCENE and not i.fini and i._passer.modulate.a > 0.5)
	touche(KEY_ESCAPE, true); await att(1.1); touche(KEY_ESCAPE, false); await att(1.2)
	v("tenir Échap passe", scene() == Intro.ACCUEIL and not Intro.a_voir())
func accueil():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://partie.json")); Qualite.o.intro_vue = false
	await ouvrir(Intro.ACCUEIL); var a = get_tree().current_scene; var P = a._ecrans.principal
	v("premier lancement : JOUER, sans progression ni « revoir » %s" % str(boutons(P)), "JOUER" in boutons(P) and not "PROGRESSION" in boutons(P) and not "REVOIR L'INTRODUCTION" in boutons(P))
	v("le premier choix a le focus", premier(P).has_focus())
	a._jouer(); await att(1.0)
	v("première partie : l'introduction d'abord, puis le monde", scene() == Intro.SCENE and Intro.suite == Intro.MONDE)
	Qualite.o.intro_vue = true
	Partie.ecrire({"niveaux": [5, 3], "boss": {"yeti": 1}, "duo": ["magicien", "combattant"], "graine": 5})
	await ouvrir(Intro.ACCUEIL); a = get_tree().current_scene; P = a._ecrans.principal
	v("ensuite : CONTINUER, PROGRESSION, REVOIR %s" % str(boutons(P)), "CONTINUER" in boutons(P) and "PROGRESSION" in boutons(P) and "REVOIR L'INTRODUCTION" in boutons(P))
	Partie.rapide = true; Partie.ecrire({"niveaux": [2, 1], "duo": ["samourai", "combattant"], "graine": 9, "rapide": {"reste": 300.0}}); Partie.rapide = false; await ouvrir(Intro.ACCUEIL); a = get_tree().current_scene; P = a._ecrans.principal; v("le mode rapide se reprend, sans toucher à l'aventure", "REPRENDRE LE MODE RAPIDE" in boutons(P) and int(Partie.lire().graine) == 5)
	a._aller("heros"); await att(0.8); var H = a._ecrans.heros; v("la page du héros tient (%d)" % (H.position.y + H.size.y), H.position.y + H.size.y <= 960)
	if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://tools/essais/captures/acc_heros.png"); a._aller("principal"); await att(0.9); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://tools/essais/captures/acc_menu.png")
	a._aller("principal"); await att(0.7); v("tout tient en hauteur (%d)" % (P.position.y + P.size.y), P.position.y + P.size.y <= 890)
	var f = P.find_children("*", "Label", true, false).filter(func(x): return "NIVEAU" in x.text)[0]; v("niveau et pourcentage affichés (%s)" % f.text, "NIVEAU 7" in f.text and "%" in f.text)
	a._progression(Partie.lire()); await att(0.4); v("la page s'ouvre", a._progres.visible and not P.visible)
	touche(KEY_ESCAPE, true); await att(0.1); touche(KEY_ESCAPE, false); await att(0.4)
	v("Échap revient au menu", not a._progres.visible and P.visible and a._ecran == "principal" and premier(P).has_focus())
	a._revoir(); await att(1.0); v("revoir l'introduction, puis retour à l'accueil", scene() == Intro.SCENE and Intro.suite == Intro.ACCUEIL)
	await ouvrir(Intro.ACCUEIL); a = get_tree().current_scene; a._jouer(); await att(0.1); v("les parties suivantes ne la relancent pas", a._charge.text == "Création du monde…")
