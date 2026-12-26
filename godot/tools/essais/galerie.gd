extends "base.gd"
# la galerie des boss : écran, sauvegarde intacte, secrets cachés, et chaque boss dans son arène à chaque partie
# PART=ecran | a | b | c | d (des boss) | vues (images, avec --image) | portraits (assets/galerie, avec --image) ; QUI=ryu,nuit
const GROUPES := {"a": ["roi_gobelin", "chene", "hydre", "ver"], "b": ["yeti", "colosse", "kitsune", "ryu"], "c": ["reveil", "soleil"], "d": ["nuit", "dragon"], "e": ["lune"], "f": ["meduse", "titan"]}
var bon := 0; var faux := 0; var g: Galerie
func v(t, x):
	if x: bon += 1; print("OK   ", t)
	else: faux += 1; print("FAUX ", t)
func _ready():
	Partie.preparer_galerie(); super()
func jusque(f: Callable, t := 20.0) -> bool:
	while t > 0.0 and not f.call(): await get_tree().process_frame; t -= get_process_delta_time()
	return f.call()
func libre(): return not g.occupe and not m.envers.occupe
func scenario():
	g = m.galerie
	Qualite.o.difficulte = 1
	match OS.get_environment("PART"):
		"ecran": await ecran()
		"vues": await vues()
		"portraits": await portraits()
		var x: await boss(GROUPES[x] if not OS.has_environment("QUI") else Array(OS.get_environment("QUI").split(",")))
	print("== %d bons, %d faux" % [bon, faux])
func ecran():
	v("héros au plus haut", c.niveau_heros() == Specialites.NIVEAU_MAX * 2 - 1 and c.maitrise.tout_debloque and not c.mana_illimitee)
	var avant := FileAccess.get_file_as_string(Partie.FICHIER); c.tues += 5; c.sauver()
	v("la partie n'est pas touchée", FileAccess.get_file_as_string(Partie.FICHIER) == avant)
	v("l'équipement est retenu à part", FileAccess.file_exists(Partie.EQUIPEMENT))
	g.ouvrir(); await get_tree().process_frame
	v("l'écran s'ouvre et fige le jeu", g.ecran.visible and get_tree().paused and m.ecran_ouvert())
	c.boss_vaincus.clear(); m.trame.vus.clear()
	v("tous les boss sont là, même jamais rencontrés", g.liste() == Galerie.LISTE and g.liste().size() == 15)
	# son niveau et celui de ses sorts
	v("sorts au plus haut au départ", c.maitrise.niveau(c.recettes[0].nom) == 10)
	g.ecran._page(true); await get_tree().process_frame; var cles = g.ecran._lignes.get_children().map(func(n): return n.get_meta("cle", ""))
	v("une ligne par classe, par sort et pour l'arme (%d)" % cles.size(), cles.has("classe0") and cles.has("classe1") and cles.has("m:" + c.recettes[0].nom) and cles.has("m:" + c.nom_arme()))
	var vie = c.pv_max; g.niveau_classe(0, 3); g.niveau_classe(1, 5); v("niveau 3 et 5 : moins de vie (%d, %d)" % [vie, c.pv_max], c.niveau_heros() == 7 and c.pv_max < vie and c.pv == c.pv_max)
	var fo = c.maitrise.appliquer(c.recettes[0]).puissance; var n0 = String(c.recettes[0].nom); g.maitrise(n0, 2); v("ce sort au niveau 2 frappe moins", c.maitrise.appliquer(c.recettes[0]).puissance < fo * 0.6 and c.maitrise.niveau(c.recettes[1].nom) == 10)
	c.gagner_xp(9999.0); c.maitrise.gagner(n0, 9999.0); v("se battre ne les change pas", c.niveau_heros() == 7 and c.maitrise.niveau(n0) == 2)
	Partie.preparer_galerie(); c.niveaux_spe = [1, 1]; g._reprendre_niveaux(); v("retenus d'une fois sur l'autre", c.niveau_heros() == 7 and c.maitrise.niveau(n0) == 2)
	g.ecran._tout(4.0); await get_tree().process_frame; v("tout à la fois", c.maitrise.niveau(n0) == 4 and c.maitrise.niveau("N'importe quoi") == 4)
	await bouton(JOY_BUTTON_B); v("B revient au combat", g.ecran.visible and not g.ecran._mes_niveaux)
	g.niveau_classe(0, 20); g.niveau_classe(1, 20); g.maitrise("", 10)
	g.ecran.choisir("ryu"); v("choisir règle le niveau", g.ecran.reglage.niveau == 18 and g.ecran._combat().id == "ryu")
	var tout := true
	for x in Galerie.LISTE: tout = tout and EcranGalerie.CONSEILS.has(x) and Galerie.parties(x).size() >= 1
	v("un conseil pour chacun", tout)
	c.duo = ["samourai", "combattant"]; g.ecran._actualiser(); v("pas de Forge sans magicien", not g.ecran._lignes.get_children().any(func(n): return n.get_meta("cle", "") == "sorts"))
	c.duo = ["magicien", "combattant"]; g.ecran._actualiser(); v("la Forge avec lui", g.ecran._lignes.get_children().any(func(n): return n.get_meta("cle", "") == "sorts"))
	g.se_preparer("classes"); await get_tree().process_frame; v("la fiche s'ouvre", m.fiche.visible and not g.ecran.visible)
	m.fiche.fermer(); await get_tree().process_frame; await get_tree().process_frame; v("puis on revient à la galerie", g.ecran.visible)
	c.changer_duo(1, "athlete"); v("une autre classe est au maximum aussi", int(c.niveaux_spe[1]) == Specialites.NIVEAU_MAX)
	g.se_preparer("armes"); await get_tree().process_frame; v("l'atelier s'ouvre", m.forge.visible and m.forge.en_atelier())
	m.forge.atelier.fermer(); await get_tree().process_frame; await get_tree().process_frame; v("et se referme", g.ecran.visible)
	g.fermer(); v("fermée, le jeu reprend", not get_tree().paused)
	m.menu.ouvrir(); v("tuile dans la pause", m.menu._tuiles[6].nom == "GALERIE" if "nom" in m.menu._tuiles[6] else true); m.menu._ouvrir_galerie(); await get_tree().process_frame; v("elle rouvre l'écran", g.ecran.visible); g.fermer()
	# à la manette : RB change de boss, la croix se déplace, A lance
	g.ouvrir(); g.ecran.choisir("yeti"); await bouton(JOY_BUTTON_RIGHT_SHOULDER); v("RB : le boss suivant", g.ecran._combat().id == "colosse"); await bouton(JOY_BUTTON_LEFT_SHOULDER); v("LB : le précédent", g.ecran._combat().id == "yeti")
	var f0 = get_viewport().gui_get_focus_owner(); await bouton(JOY_BUTTON_DPAD_UP); var f1 = get_viewport().gui_get_focus_owner(); v("la croix se déplace", f0 != null and f1 != null and f0 != f1)
	g.ecran._lancer_.grab_focus(); await bouton(JOY_BUTTON_A); v("A lance le combat", await jusque(func(): return libre() and Arene.dedans != null)); g.quitter_le_combat(); await jusque(func(): return g.ecran.visible)
	await bouton(JOY_BUTTON_B); v("B ferme", not g.ecran.visible)
	# perdre, puis renoncer
	g.combattre({"id": "yeti", "niveau": 30, "phase": 1, "difficulte": 2}); await jusque(func(): return libre() and Arene.dedans != null)
	var a = Arene.dedans; h.global_position = a.centre() + Vector3(0, 0.5, 10); await att(0.5); c.invincible = false
	v("difficulté de la galerie", int(Qualite.o.difficulte) == 2 and a.boss.niveau == 30 and a.etat == "combat")
	c._tomber(); c.mort.passer(); await att(0.4)
	v("tombé : on reprend à la partie choisie (%.2f)" % (a.boss.pv / a.boss.pv_max), a.etat == "attente" and a.boss.pv / a.boss.pv_max < 0.67 and h.global_position.distance_to(a.depart()) < 4.0)
	a.agir(); await jusque(func(): return g.ecran.visible); v("renoncer ramène à la galerie", Arene.dedans == null and g.ecran.visible and not m.en_bas)
	g.fermer(); m.remove_child(g); v("la difficulté du joueur est rendue", int(Qualite.o.difficulte) == g._difficulte); g.free(); m.galerie = null
func bouton(i):
	for s in [true, false]:
		var e = InputEventJoypadButton.new(); e.button_index = i; e.pressed = s; Input.parse_input_event(e); await get_tree().create_timer(0.08, true, false, true).timeout
func boss(l):
	c.invincible = true
	for id in l:
		var n := Galerie.parties(id).size()
		for ph in ([0, n - 1] if n > 1 else [0]):
			g.combattre({"id": id, "niveau": 7 + ph, "phase": ph, "difficulte": 1})
			var la: bool = await jusque(func(): return libre() and g.en_combat(), 60.0)
			var b = Arene.dedans.boss if Arene.dedans else m.envers.rondes.boss.get("lune")
			v("%s, partie %d : dans son arène, niveau %d" % [id, ph + 1, b.niveau if b else -1], la and b != null and b.niveau == 7 + ph)
			if b == null: continue
			var part: float = b.pv / b.pv_max
			v("  sa vie : %.2f" % part, part > 0.99 if ph == 0 else part < 0.45)
			if Arene.dedans:
				var a = Arene.dedans; v("  le héros a pied", h.global_position.distance_to(a.depart()) < 6.0 and not h.fige)
				var p0 = h.global_position; h.global_position += (a.centre() - p0).slide(Vector3.UP).normalized() * 6.0; await att(3.0)
				v("  le combat commence", is_instance_valid(b) and b.etat == "combat" and a.etat == "combat")
				if id in ["reveil", "soleil", "nuit"]: v("  bonne partie (%d)" % a._phase(), a._phase() == ph)
				await att(3.0)
				if not is_instance_valid(b): v("  il vit encore", false); continue
				if ph == 0:
					b.pv = 0.0; b.succomber()
					var fin: bool = await jusque(func(): return g.ecran.visible, 25.0)
					v("  vaincu : retour à la galerie, « %s »" % g.resultat, fin and g.resultat != "" and Arene.dedans == null and not m.en_bas and not c.boss_vaincus.has(id))
				else:
					g.quitter_le_combat(); v("  on peut quitter", await jusque(func(): return g.ecran.visible, 12.0) and Arene.dedans == null)
			else:
				await att(8.0); v("  il se lève", b.etat == "combat")
				g.quitter_le_combat(); v("  on peut quitter", await jusque(func(): return g.ecran.visible, 12.0) and not m.en_bas)
			g.fermer()
func vues():
	for id in ["roi_gobelin", "ryu", "reveil"]:
		g.ecran.choisir(id); g.ouvrir(); await att(0.6); await photo("galerie_" + id); g.fermer()
	g.ecran.choisir("soleil"); g.ouvrir(); g.niveau_classe(0, 12); g.maitrise(c.recettes[1].nom, 4); g.ecran._page(true); await att(0.6); await photo("galerie_niveaux"); g.fermer()
func portraits():
	# chaque boss de face, dans son arène, cadré sur lui
	c.invincible = true; m.interface.visible = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/galerie"))
	for id in (Galerie.LISTE if not OS.has_environment("QUI") else Array(OS.get_environment("QUI").split(","))):
		g.combattre({"id": id, "niveau": 4, "phase": 1 if id == "reveil" and OS.has_environment("DEUX") else 0, "difficulte": 0, "forme": int(OS.get_environment("FO")) if OS.has_environment("FO") else 1})
		if not await jusque(func(): return libre() and g.en_combat(), 60.0): print("pas là : ", id); continue
		m.interface.visible = false
		var b = Arene.dedans.boss if Arene.dedans else m.envers.rondes.boss.get("lune")
		if Arene.dedans and not id in ["soleil", "nuit", "ryu", "dragon"]: h.global_position += (Arene.dedans.centre() - h.global_position).slide(Vector3.UP).normalized() * 6.0
		await att(10.0 if id == "lune" else 2.4)
		var cam := Camera3D.new(); m.add_child(cam); cam.fov = 42.0; cam.far = 4000.0; cam.make_current()
		var but: Vector3 = b.milieu(); var t: float = float(b.fiche.taille[1])
		if id in ["soleil", "nuit"]: b.corps.visible = true; t *= 0.85
		if b is BossGeant:
			b.set_physics_process(false); b.poser_le_long(Arene.dedans.centre() + Vector3(20, 46, -130), Vector3(0.75 if id == "ryu" else 0.12, -0.1, 1).normalized()); b._gueule = 1.0
			but = b._tete_p + Vector3(0, 0, -18); t = 74.0
		if id == "lune": t = 78.0
		if id == "ver": t *= 3.2
		if id == "hydre": t *= 1.6
		if id == "kitsune": t *= 1.2
		var de: Vector3 = (h.global_position - but).slide(Vector3.UP).normalized()
		cam.global_position = but + de.rotated(Vector3.UP, 0.35) * maxf(t * (1.55 if id in ["lune", "reveil"] else 2.05), 4.0) + Vector3.UP * t * 0.12
		cam.look_at(but); h.visible = false
		for n in get_tree().root.find_children("*", "CanvasLayer", true, false): n.set_meta("vu", n.visible); n.visible = false
		await get_tree().process_frame; await get_tree().process_frame; await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		var w := im.get_width(); var hh := im.get_height(); var l := int(hh * 1.62)
		im = im.get_region(Rect2i((w - l) / 2, 0, l, hh)); im.resize(720, 444, Image.INTERPOLATE_LANCZOS); im.convert(Image.FORMAT_RGB8)
		im.save_jpg(ProjectSettings.globalize_path("res://assets/galerie/%s.jpg" % (id + ("_" + OS.get_environment("FO") if OS.has_environment("FO") else ""))), 0.86); print("portrait ", id)
		for n in get_tree().root.find_children("*", "CanvasLayer", true, false): n.visible = n.get_meta("vu", true)
		cam.queue_free(); h.visible = true; h.cam.make_current()
		g.quitter_le_combat(); await jusque(func(): return g.ecran.visible, 15.0); g.fermer()
