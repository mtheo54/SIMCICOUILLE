extends "base.gd"
# le grand livre : chapitres, secrets cachés, prise en main d'un sort et d'une arme ; IMAGES=1 : les pages
func v(n, b): print(("OK   " if b else "FAUX "), n)
func scenario():
	Monstre.aveugle = true; var g = m.grimoire
	c.duo = ["combattant", "magicien"]; c.niveaux_spe = [12, 12]; c.calculer_stats(); c.recompiler()
	g.ouvrir(0); await att(0.5); v("le livre s'ouvre", g.visible and m.ecran_ouvert())
	var tout = ""
	for ch in 4:
		g._chapitre(ch); await att(0.6); tout += str(g._liste.map(func(x): return x.nom))
		if OS.has_environment("IMAGES"): await photo("livre_%d" % ch)
	v("rien de secret : ni lune, ni soleil", not tout.contains("Croissant de lune") and not tout.contains("Clair de lune") and not tout.contains("\"Lune") and not tout.contains("Dernier jour") and not tout.to_lower().contains("cœur solaire"))
	g._chapitre(1); v("douze formules à trouver", g._liste.size() == 12 and g._liste.all(func(x): return x.cache)); g.choisi = 0; g._prendre(); v("on ne prend pas ce qu'on n'a pas trouvé", g.visible)
	v("chaque formule a sa mine, chaque arme sa cachette", g._liste.all(func(x): return Grimoire.OU.has(x.ou)) and Armes.RELIQUES.all(func(x): return Grimoire.OU.has(x.ou)))
	g.fermer(); await att(0.2); v("trouver une page", c.trouver("page:Golem") and not c.trouver("page:Golem"))
	g.ouvrir(1, "Golem"); await att(0.6)
	if OS.has_environment("IMAGES"): await photo("livre_4")
	g._prendre(); v("Golem prêt à lancer, sans maîtrise de base", c.recette().nom == "Golem" and c.maitrise.debloque(c.recette()) and not g.visible)
	v("la Forge le propose aussi", m.forge._recettes().size() == Runes.RECETTES.size() + 1)
	c.trouver("arme:Farandole"); g.ouvrir(2, "Farandole"); await att(0.6)
	if OS.has_environment("IMAGES"): await photo("livre_5")
	g._prendre(); v("Farandole en main", c.arme().nom == "Farandole" and c.manque_arme(c.arme()) == "")
	c.duo = ["pilote", "samourai"]; c.calculer_stats(); c.recompiler(); c.choisir(4); g.ouvrir(2, "Farandole"); await att(0.3); g._prendre(); v("et pour une autre classe", c.arme().nom == "Farandole" and c.arme().famille == "samourai")
	var e = c.etat_partie(); c.maitrise.trouvailles = {}; c._charger_partie(JSON.parse_string(JSON.stringify(e))); v("les trouvailles se sauvegardent", c.maitrise.trouvailles.has("page:Golem") and c.maitrise.trouvailles.has("arme:Farandole"))
	c.duo = ["combattant", "magicien"]; c.maitrise.trouvailles = {}; c.grilles[0] = Runes.grille_de("Phénix"); c.calculer_stats(); c.recompiler(); c.choisir(0); c.maitrise.tout_debloque = false; c._dernier = ""
	var ev = InputEventKey.new(); ev.physical_keycode = KEY_B; ev.keycode = KEY_B; ev.pressed = true; Input.parse_input_event(ev); await att(0.4); v("la touche B l'ouvre", g.visible); Input.parse_input_event(ev); await att(0.3); v("et le referme", not g.visible)
	m.menu.ouvrir(); await att(0.7)
	if OS.has_environment("IMAGES"): await photo("livre_6")
	m.menu._ouvrir_livre(); await att(0.3); v("le menu de pause l'ouvre", g.visible); g.fermer()
