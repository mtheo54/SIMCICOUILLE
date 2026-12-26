extends "base.gd"
# L'histoire principale et le fil d'or. PART=haut|bas|vues
var bon := 0; var faux := 0
func v(t, k):
	if k: bon += 1; print("OK   ", t)
	else: faux += 1; print("FAUX ", t)
# la balise de l'histoire est-elle allumée, au bon endroit ?
func balise(nom := "histoire", ou = null) -> bool:
	await att(0.9); var f = m.trame.fil; var t = f._traits[nom]; if ou == null: ou = m.trame.cible()
	return t[0].visible and t[2] > 0.9 and t[3].distance_to(ou) < 4.0
func scenario():
	var t = m.trame; var part = OS.get_environment("PART")
	c.boss_vaincus.clear(); await att(0.6)
	if part == "haut": await haut(t)
	elif part == "bas": await bas(t)
	else: await vues(t)
func haut(t):
	v("premier chapitre : Maud", t.n == 0 and t.attend("maud") and m.habitants.signe("maud") == "F")
	v("le but est Maud", t.cible().distance_to(m.habitants.gens.maud.global_position) < 0.1)
	v("sa balise est plantée chez elle", await balise())
	t.fil.poser(Vector2(120, -260)); v("le joueur pose la sienne, au ras du sol", await balise("point", t.fil.point()) and absf(t.fil.point().y - maxf(m.gen.hauteur(120, -260), GenMonde.NIVEAU_EAU)) < 0.1)
	t.fil.poser(Vector2(125, -262)); v("un deuxième clic l'enlève", t.fil.point() == Vector3.INF)
	m.ouvrir_carte(true); await att(0.2); var i = m.interface; var but = Vector2(-300, 210); i.curseur = i._cadre_carte.position + (but - i._monde_carte.position) / i._monde_carte.size * i._cadre_carte.size; i.poser_point()
	v("un clic sur la carte la pose au bon endroit", Vector2(t.fil.point().x, t.fil.point().z).distance_to(but) < 1.0 and not h.actif); m.ouvrir_carte(false); h.actif = false
	h.global_position = t.fil.point() + Vector3(1, 0.5, 1); await att(0.6); v("arrivé dessus, elle s'éteint", t.fil.point() == Vector3.INF); place(); await att(0.3)
	m.habitants.parler(m.habitants.gens.maud); await att(0.1); v("elle parle du fil", m.dialogue.visible and String(m.dialogue._pages[0]).contains("fil"))
	for k in 12: if m.dialogue.visible: m.dialogue._avancer(); await att(0.3)
	v("chapitre suivant : Zélie", t.n == 1 and t.attend("zelie") and not m.dialogue.visible)
	t.entendu("berthe"); v("un autre ne fait rien", t.n == 1); t.entendu("zelie"); v("puis Grosh", t.n == 2 and t.niveau_requis() == 4)
	var sig = func(p): return m.habitants.gens.values().any(func(x): return x.global_position.distance_to(p) < 0.1 and m.habitants.signe(x.id) == "!")
	await att(0.5); v("pas de taille : un niveau est conseillé", t.consigne().contains("niveau 4") and t.consigne().contains("conseillé")); print("  ", t.consigne()); v("le fil mène quand même chez Grosh", t.cible().distance_to(m.repaires.lieux.roi_gobelin) < 0.1)
	m.missions.accepter(m.missions._trouver("berthe_1")); await att(0.5); v("pendant une mission aussi", t.cible().distance_to(m.repaires.lieux.roi_gobelin) < 0.1); m.missions.abandonner()
	c.niveaux_spe = [20, 20]; c.calculer_stats(); m.missions.faites = {"essai": 20}; await att(0.5); v("assez fort : chez Grosh", t.manque() == "" and t.cible().distance_to(m.repaires.lieux.roi_gobelin) < 0.1)
	v("la balise se plante chez Grosh", await balise())
	c.boss_vaincus.roi_gobelin = 1; await att(0.5); v("Grosh battu : le Chêne", t.n == 3)
	c.boss_vaincus.hydre = 1; c.boss_vaincus.chene = 1; await att(0.5); v("le Chêne battu : Odilon", t.attend("odilon"))
	t.entendu("odilon"); await att(0.5); v("l'Hydre déjà battue compte : Berthe", t.attend("berthe")); t.entendu("berthe")
	v("puis l'ascenseur", t.chapitre().genre == "descendre" and t.cible().distance_to(m.envers.gare.global_position) < 4.0)
	v("sauvegardé avec le héros", c.etat_partie().trame.n == t.n and "trame" in Partie.HEROS)
	var perdu = m.repaires.lieux.get("ryu"); t.n = t._rang("ryu"); m.repaires.lieux.erase("ryu"); await att(0.5); v("un boss absent de ce monde est passé", t.n == t._rang("dragon"))
	if perdu != null: m.repaires.lieux.ryu = perdu
	v("en haut, un but d'en bas mène à l'ascenseur", t.cible().distance_to(m.envers.gare.global_position) < 4.0)
	Qualite.o.fil_or = false; await att(0.8); v("réglage : balise éteinte", not t.fil._traits.histoire[0].visible); Qualite.o.fil_or = true
	m.journal.ouvrir(); v("journal : la page de l'histoire d'abord", m.journal.page == 2); m.journal._tourner(0); m.journal._tourner(1); m.journal.fermer()
func bas(t):
	c.niveaux_spe = [20, 20]; c.calculer_stats(); m.missions.faites = {"essai": 20}; var e = m.envers; t.n = t._rang("descente"); e.entrer(); e.arriver(e.cab_depart); await att(1.2)
	v("descendre suffit", t.n == t._rang("hana") and m.habitants.gens.has("hana"))
	e.rondes.actif = false
	v("la balise mène à Hana", await balise("histoire", m.habitants.gens.hana.global_position))
	var pl = Cite.BELVEDERE + Vector3(0, 0, 20); var g = e.to_global(pl); t.fil.poser(Vector2(g.x, g.z)); v("en bas aussi, le joueur pose la sienne", await balise("point", g))
	t.entendu("hana"); await att(0.8); v("la chambre est là", t._lit != null and t._lit.visible and t._lit_ou.distance_to(m.habitants.gens.hana.global_position) < 220.0)
	h.global_position = t._lit_ou + Vector3(0, 0.3, 0.6); h.velocity = Vector3.ZERO; await att(0.5); v("invite", m.interface.invite.contains("VOILE")); print("  ", m.interface.invite)
	v("on soulève", t.agir()); await att(0.5); v("la scène commence", h.fige and not h.visible)
	for k in 60: if t._occupe: e._passer = true; await att(0.2)
	v("et rend la main", not h.fige and h.visible and h.cam.current and t.attend("irene"))
	v("jusqu'à Irène", await balise("histoire", m.habitants.gens.irene.global_position))
	t.entendu("irene"); v("Kaitaï-09", t.chapitre().boss == "colosse");
	t.n = t._rang("ryu"); v("Kokuryū est en haut : ascenseur", t.cible().distance_to(e.cab_depart.global_position) < 5.0 or t.cible().distance_to(e.cab_village.global_position) < 5.0)
	t.n = t._rang("reveil"); await att(0.6); v("le remontoir au bout du belvédère", t._remontoir != null and t._remontoir.visible);
	h.global_position = t.lieu_reveil() + Vector3(0, 0.4, 2.0); h.velocity = Vector3.ZERO; await att(0.5); v("invite à remonter", m.interface.invite.contains("REMONTER LE")); print("  ", m.interface.invite)
func vues(t):
	c.niveaux_spe = [20, 20]; c.calculer_stats(); m.missions.faites = {"essai": 20}
	await att(1.2); await photo("trame_1")
	h.global_position = Vector3(0, m.gen.hauteur(0, 32) + 0.3, 32); h.yaw_cam = 0.0; await att(0.8); await photo("trame_2")
	t.n = 2; await att(0.4); await face(t.cible(), 380.0); await photo("trame_3"); await face(t.cible(), 60.0); await photo("trame_3b"); t.fil.poser(Vector2(-300, 210))
	m.ouvrir_carte(true); await att(0.3); await photo("trame_carte"); m.ouvrir_carte(false)
	m.journal.ouvrir(); await att(1.2); await photo("trame_journal"); m.journal.fermer()
	var e = m.envers; t.n = t._rang("hana"); e.entrer(); e.arriver(e.cab_depart); await att(1.5); e.rondes.actif = false
	await face(t.cible(), 200.0, true); await photo("trame_bas")
	t.n = t._rang("lit"); await att(1.0); h.global_position = t._lit_ou + Vector3(1.5, 0.4, 3.5); h.yaw_cam = 0.3; await att(1.2); await photo("trame_lit")
	h.global_position = t._lit_ou + Vector3(0, 0.4, 0.4); await att(0.4); t.agir(); await att(2.0); await photo("trame_lit_1"); e._passer = true; await att(1.6); await photo("trame_lit_2"); e._passer = true; await att(2.0); await photo("trame_lit_3")
	for k in 60: if t._occupe: e._passer = true; await att(0.2)
	t.n = t._rang("reveil"); await att(0.5); h.global_position = t.lieu_reveil() + Vector3(0, 0.4, 3.0); h.yaw_cam = 0.0; await att(1.5); await photo("trame_remontoir")
	var f = EcranFin.new(); f.monde = m; f.complet = true; add_child(f); await att(1.6); await photo("fin_choix"); f.prendre(2); await att(3.5); await photo("fin_mots")
func face(ou: Vector3, d: float, bas := false):         # se place à d mètres du but, tourné vers lui
	var dir = (h.global_position - ou).slide(Vector3.UP).normalized(); var q = ou + dir * d
	if bas: var l = m.envers.to_local(q); q = m.envers.to_global(Vector3(l.x, Cite.sol(l.x, l.z), l.z))
	else: q.y = m.gen.hauteur(q.x, q.z)
	h.global_position = q + Vector3.UP * 0.5; h.velocity = Vector3.ZERO; h.yaw_cam = atan2(dir.x, dir.z); h.pitch_cam = 0.12; await att(1.8)
