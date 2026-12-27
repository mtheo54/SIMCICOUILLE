extends "base.gd"
# tout le jeu à la manette : héros, écrans, réglages, noms des boutons
var bon := 0
func v(t, k): bon += int(k); print("OK   " if k else "RATÉ ", t)
func b(i, tenu := 0.05):
	for s in [true, false]:
		var e = InputEventJoypadButton.new(); e.button_index = i; e.pressed = s; Input.parse_input_event(e); await att(tenu)
func axe(a, x):
	var e = InputEventJoypadMotion.new(); e.axis = a; e.axis_value = x; Input.parse_input_event(e); await att(0.03)
func cle(k):
	for s in [true, false]:
		var e = InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = s; Input.parse_input_event(e); await att(0.05)
func scenario():
	h.fige = false; h.actif = true
	await b(JOY_BUTTON_LEFT_SHOULDER); await b(JOY_BUTTON_RIGHT_SHOULDER)
	v("les écrans parlent manette (%s, %s)" % [Touches.nom("saut"), Touches.nom("sort")], Touches.manette and Touches.nom("saut") == "A" and Touches.nom("sort") == "RT")
	var a = h.global_position; await axe(JOY_AXIS_LEFT_Y, -1.0); await att(1.0); await axe(JOY_AXIS_LEFT_Y, 0.0)
	v("le stick gauche fait marcher (%.1f m)" % a.distance_to(h.global_position), a.distance_to(h.global_position) > 2.0)
	var y = h.yaw_cam; await axe(JOY_AXIS_RIGHT_X, 1.0); await att(0.4); await axe(JOY_AXIS_RIGHT_X, 0.0)
	v("le stick droit tourne la caméra", absf(h.yaw_cam - y) > 0.4)
	await att(0.4); a = h.global_position.y; await b(JOY_BUTTON_A, 0.2); v("A saute", h.global_position.y > a + 0.5); await att(1.2)
	await b(JOY_BUTTON_LEFT_STICK); v("clic gauche : skate", h.skate.sur); await b(JOY_BUTTON_LEFT_STICK); await att(0.3)
	var ch = c.choix; await b(JOY_BUTTON_RIGHT_SHOULDER); v("RB : sort suivant", c.choix == (ch + 1) % 6)
	# Forge
	c.choisir(0); await b(JOY_BUTTON_DPAD_UP); await att(0.1); var f = m.forge
	v("croix haut : la Forge, curseur posé", f.visible and f._curseur != Vector2.ZERO)
	await b(JOY_BUTTON_BACK); v("bouton Vue : grille vidée", f.grille().is_empty())
	f._viser(f._zones_runes[R.ELEMENTS.keys()[1]].get_center()); await b(JOY_BUTTON_A); await b(JOY_BUTTON_A)
	v("A choisit la rune, va au noyau et la pose (%s)" % f.grille(), f.grille().get(R.SOURCE) == R.ELEMENTS.keys()[1])
	await b(JOY_BUTTON_Y); f._viser(f._zones_runes[R.FORMES.keys()[0]].get_center()); await b(JOY_BUTTON_A); await b(JOY_BUTTON_A)
	v("une deuxième rune à côté", f.grille().size() == 2)
	await b(JOY_BUTTON_X); v("X la retire", f.grille().size() == 1)
	# tout est-il atteignable à la croix, de proche en proche ?
	var pts = f._cibles(); var vus = {0: true}; var file = [0]
	while file.size():
		var i = file.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var j = Manette.voisin(pts[i], d, pts)
			if j >= 0 and not vus.has(j): vus[j] = true; file.append(j)
	v("toute la Forge atteignable (%d / %d)" % [vus.size(), pts.size()], vus.size() == pts.size())
	if OS.has_environment("PHOTO"): await b(JOY_BUTTON_Y); await photo("pad_forge")
	await b(JOY_BUTTON_B); v("B ferme la Forge", not f.visible and not get_tree().paused)
	# fiche
	ch = c.choix; await b(JOY_BUTTON_DPAD_RIGHT); v("croix droite : sort précédent", c.choix == (ch + 5) % 6)
	await b(JOY_BUTTON_LEFT_SHOULDER, 0.02); v("LB relâché : garde baissée", not c.parade)
	await cle(KEY_I); await att(0.1); var fi = m.fiche; var duo = c.duo.duplicate()
	for k in 8:                            # jusqu'à la carte d'une autre classe
		if fi._survol != "" and not fi._survol in c.duo: break
		await b(JOY_BUTTON_DPAD_RIGHT if k % 2 else JOY_BUTTON_DPAD_DOWN)
	if OS.has_environment("PHOTO"): await photo("pad_fiche")
	await b(JOY_BUTTON_X); v("la fiche change la seconde spécialité (%s → %s)" % [duo, c.duo], fi.visible and c.duo != duo); await b(JOY_BUTTON_B)
	# menu, réglages
	await b(JOY_BUTTON_START); var me = m.menu; v("Menu ouvre le menu", me.visible)
	me._voir_reglages(); await att(0.2); var g = me._reglages; g.aller(3); await att(0.1)
	var li = g._lignes.get_children().filter(func(x): return x is LigneReglage and x.action == "saut")[0]; li.grab_focus(); await att(0.1)
	await b(JOY_BUTTON_A); await axe(JOY_AXIS_TRIGGER_LEFT, 1.0); await axe(JOY_AXIS_TRIGGER_LEFT, 0.0)
	v("un bouton se redéfinit, l'autre action échange (%s, %s)" % [Touches.nom("saut"), Touches.nom("arme")], Touches.nom("saut") == "LT" and Touches.nom("arme") == "A")
	if OS.has_environment("PHOTO"): await photo("pad_reglages")
	Qualite.sauver(); Touches.remettre(); Qualite._charge = false; Qualite.charger(); v("retenu dans le fichier", Touches.nom("saut") == "LT"); Touches.remettre()
	# la qualité de départ suit la carte graphique, une seule fois, et jamais contre un choix du joueur
	var cartes = {"NVIDIA GeForce GTX 860M": 0, "NVIDIA GeForce GTX 1050": 0, "NVIDIA GeForce GTX 1050 Ti": 0, "GeForce 940M": 0, "NVIDIA GeForce MX450": 0, "NVIDIA GeForce GTX 1060 6GB": 1, "NVIDIA GeForce GTX 1650": 1, "AMD Radeon RX 580 Series": 1, "NVIDIA GeForce RTX 3060 Laptop GPU": 2, "NVIDIA GeForce RTX 4070": 2, "AMD Radeon RX 6700 XT": 2, "NVIDIA GeForce GTX 1660 SUPER": 2,
		"AMD Radeon(TM) 860M Graphics": 0, "AMD Radeon 780M": 0, "AMD Radeon(TM) Graphics": 0, "AMD Radeon RX 560 Series": 0, "NVIDIA GeForce GTX 660M": 0, "Intel(R) Iris(R) Xe Graphics": 0, "Intel(R) UHD Graphics 620": 0, "Intel(R) Arc(TM) A770 Graphics": 2, "AMD Radeon(TM) 8060S Graphics": 1, "AMD Radeon RX 9060 XT": 2}
	var gn := {"AMD Radeon RX 9060 XT": true, "AMD Radeon(TM) 860M Graphics": true, "AMD Radeon 780M Graphics": true, "Radeon RX 580 Series": false, "NVIDIA GeForce RTX 4060": true, "NVIDIA GeForce RTX 5070 Ti": true, "NVIDIA GeForce RTX 3060": false, "NVIDIA GeForce GTX 1050": false, "Intel(R) Iris(R) Xe Graphics": false}
	v("images générées : proposées aux seules cartes qui savent", gn.keys().all(func(x): return Materiel.generation({"carte": x, "famille": Materiel.famille(x), "systeme": "Windows"})[0] == gn[x]))
	var av := [Qualite.o.ips_max, Qualite.o.fenetre, Qualite.o.synchro]; Qualite.o.ips_max = 0; Qualite.o.fenetre = 0; Qualite.o.synchro = 1
	v("images générées : place pour doubler, sans synchro, et rien ne change une fois coupé", Qualite.affichage(165.0, true, "rdna4") == [81, 1, 0] and Qualite.affichage(144.0, true, "rdna2") == [71, 2, 0] and Qualite.affichage(165.0, false) == [0, 0, 1])
	Qualite.o.ips_max = av[0]; Qualite.o.fenetre = av[1]; Qualite.o.synchro = av[2]
	v("les cartes graphiques sont reconnues", cartes.keys().all(func(x): return Materiel.puissance(x) == cartes[x]))
	var garde = [Qualite.niveau, Qualite.o.duplicate(), Qualite.detail.duplicate()]; Qualite.niveau = 2; Qualite.detail.clear(); Qualite.o.methode = "auto"; Qualite.o.carte_vue = ""; Qualite.o.allege = false
	Qualite.selon_carte("GTX 860M", [0, "fsr1", 1]); v("une petite carte démarre en qualité basse", Qualite.niveau == 0 and Qualite.o.methode == "fsr1")
	Qualite.niveau = 2; Qualite.selon_carte("GTX 860M", [0, "fsr1", 1]); v("ensuite, le choix du joueur est gardé", Qualite.niveau == 2)
	Qualite.niveau = garde[0]; Qualite.o = garde[1]; Qualite.detail = garde[2]
	me._voir_reglages(); me.fermer(); await att(0.2)
	await cle(KEY_F9); v("retour au clavier : les écrans disent %s" % Touches.nom("saut"), not Touches.manette and Touches.nom("saut") == "ESPACE")
