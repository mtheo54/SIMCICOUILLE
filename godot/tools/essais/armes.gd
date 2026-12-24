extends "base.gd"
# les armes : règles de l'atelier, sorts réservés au magicien, recharge, sauvegarde ; PART=regles | coups (CLASSES=a,b…) : chaque classe frappe et place les sept techniques
func v(n, b): print(("OK   " if b else "RATÉ "), n)


func _duo(a, b, n := 1):
	c.duo = [a, b]; c.niveaux_spe = [n, n]; c.repos.clear(); c._coup_t = 0.0
	c.calculer_stats(true); c.recompiler(); c.choisir(0)


func scenario():
	Monstre.aveugle = true
	if OS.get_environment("PART") == "coups": await _coups()
	else: await _regles()


func _touche(k, appuie := true):
	var e := InputEventMouseButton.new(); e.button_index = k; e.pressed = appuie
	c.entree(e)


func _regles():
	# pas de sorts sans magicien
	_duo("combattant", "samourai")
	c.choisir(0); c.lancer(); v("sans magicien, aucun sort ne part", c.incante <= 0.0 and h._geste == "")
	_touche(MOUSE_BUTTON_LEFT); v("clic gauche : il frappe", c._coup_t > 0.0 and c.incante <= 0.0); _touche(MOUSE_BUTTON_LEFT, false)
	await att(1.0); var mana = c.mana
	_touche(MOUSE_BUTTON_RIGHT); v("clic droit : la technique, contre de la mana", h._art == "tourbillon" and c.mana < mana)
	await att(1.3); h._art = ""; mana = c.mana; c._coup_t = 0.0; c.technique()
	v("la technique se recharge", c.attente(c.cle_technique()) > 2.0 and h._art == "")
	c.choisir(3); v("emplacement 4 : l'arme de la seconde classe en main", h.arme_cle[0] == "samourai" and c.arme().famille == "samourai")
	c.technique(); v("chaque arme a sa propre recharge", h._art == "croissant")
	await att(1.0)
	_duo("scientifique", "magicien")
	c.lancer(); v("avec un magicien, le sort part", c.incante > 0.0)
	await att(2.0); var nom = c.recettes[0].nom; c.lancer(); v("le sort se recharge aussi", c.attente(nom) > 0.0 or c.incante > 0.0)
	c.sans_repos = true; v("mode développeur : « sans attente » lève les recharges", c.attente(nom) == 0.0); c.sans_repos = false
	# l'atelier
	_duo("athlete", "pilote")
	m.forge.ouvrir(); await att(0.2)
	var at = m.forge.atelier
	v("sans magicien, la Forge ouvre l'atelier", m.forge.visible and at.visible and at.nombre_places() == 6)
	at.basculer(); v("et la Forge de sorts reste fermée", at.visible)
	at._choisir_place(0); at.poser(Vector2i(1, 0), "tranchant"); at.poser(Vector2i(-1, 0), "tranchant"); at.poser(Vector2i(2, 2), "ressort")
	v("une pièce se pose à côté du noyau, pas dans le vide", at.grille().size() == 3 and at.fiche_arme().equilibre == 1)
	at.poser(Vector2i(0, 1), "braise"); v("un cœur va toujours au centre", at.grille()[Armes.CENTRE] == "braise" and at.grille().size() == 3)
	at.poser(Armes.CENTRE, "ressort"); v("le centre n'accepte qu'un cœur", at.grille()[Armes.CENTRE] == "braise")
	at.poser(Vector2i(0, 1), "vague"); at.poser(Vector2i(0, -1), "titan"); v("une seule technique par arme", at.fiche_arme().art == "titan" and not at.grille().has(Vector2i(0, 1)))
	at.poser(Vector2i(2, 0), "viseur"); at.retirer(Vector2i(1, 0)); v("retirer une pièce emporte ce qu'elle tenait", not at.grille().has(Vector2i(2, 0)))
	at.fermer(); await att(0.2); v("fermer l'atelier rend la main", not m.forge.visible and not get_tree().paused)
	# rangs et légendes
	var leg = Armes.grille_de(Armes.plans("athlete")[-1], "athlete")
	c.armes_de("athlete")[0] = leg; c.recompiler(); c.choisir(0)
	v("dix pièces : l'arme légendaire porte son nom", c.arme().legende and c.arme().nom == Armes.LEGENDES.athlete[0])
	c._coup_t = 0.0; c.frapper(); v("trop puissante au niveau 1 : verrouillée", c.manque_arme(c.arme()) != "" and h._coup == -2)
	c.niveaux_spe = [12, 12]; c.calculer_stats(); v("sans parchemin, pas de légende", c.manque_arme(c.arme()) != "")
	c.duo = ["athlete", "scientifique"]; c.calculer_stats(); c.recompiler(); v("le scientifique la fabrique", c.manque_arme(c.arme()) == "")
	var sans = Armes.compiler("athlete", leg, 1, false); v("et ses pièces sont plus fortes", c.arme().degats > sans.degats * 1.03)
	for f in Armes.FAMILLES:
		var g = Armes.grille_de(Armes.plans(f)[-1], f)
		var x = Armes.compiler(f, g, 10)
		if not x.legende or g.size() != 10 or x.forme != 4 or Armes.FAMILLES[f].noms.size() != 5: v("plan légendaire de " + f, false)
	v("quatorze familles, cinq formes, quatorze légendes", Armes.FAMILLES.size() == 14 and Armes.LEGENDES.size() == 14 and Specialites.LISTE.keys().all(func(s): return Armes.FAMILLES.has(s) and Talents.LISTE.has(s) and Heros.CLASSES.has(s)))
	# évolution
	_duo("athlete", "pilote", 5); var avant = h.arme_cle.duplicate(); c._dernier = c.nom_arme()
	c._xp_arme(5000.0); v("la maîtrise fait évoluer l'arme dans sa main", h.arme_cle[1] > avant[1] and c.arme().nom != "Gants de boxe")
	# sauvegarde
	c.armes_de("athlete")[1] = leg.duplicate(); c.choix_arme["athlete"] = 1
	var d = JSON.parse_string(JSON.stringify(c.etat_partie())); d.maitrise["Arme : Épée"] = {"niv": 6, "xp": 1.0}; d.memoire["policier"] = [3, 0.0]
	c.armes = {}; c.choix_arme = {}; c.maitrise = Maitrise.new(); c._charger_partie(d); c.recompiler()
	v("les armes et leur maîtrise se retrouvent", c.armes_de("athlete")[1] == leg and c.choix_arme.athlete == 1 and c.maitrise.niveau("Arme : Athlète") > 1)
	v("l'ancienne maîtrise de l'épée est rendue", c.maitrise.niveau("Arme : Policier") == 6 and not c.maitrise.sorts.has("Arme : Épée"))


func _coups():
	c.mana_illimitee = true; c.maitrise.tout_debloque = true; c.sans_repos = true; c.invincible = true
	for f in OS.get_environment("CLASSES").split(","):
		var rate := []
		_duo(f, "policier" if f != "policier" else "medecin", 6)
		for a in ["coup"] + Armes.ARTS.keys():
			for co in (["acier", "braise"] if a == "coup" else [Armes.COEURS.keys()[(Armes.ARTS.keys().find(a) + Armes.FAMILLES.keys().find(f)) % 9]]):
				c.armes_de(f)[0] = {Armes.CENTRE: co, Vector2i(0, -1): a} if a != "coup" else {Armes.CENTRE: co}
				c.recompiler(); c.choisir(0); place(); h._art = ""; c._coup_t = 0.0
				var x = m.menaces.apparaitre("gobelin", Vector3(p.x, 0, p.y - (1.7 if a in ["coup", "tourbillon"] else 5.0)), 30, 20.0, "")
				await att(0.25)
				var pv = x.pv; c.vise_force = x.global_position + Vector3.UP * 0.7
				if a == "coup": c.frapper()
				else: c.technique()
				var t := 0.0
				while t < 2.0 and is_instance_valid(x) and x.pv >= pv: await att(0.1); t += 0.1
				if is_instance_valid(x) and x.pv >= pv: rate.append(a + "/" + co)
				if is_instance_valid(x): x.queue_free()
				await att(0.5)
		v("%s : ses coups et ses sept techniques portent %s" % [f, rate], rate.is_empty())
