extends "base.gd"
# L'histoire principale et le fil d'or. PART=haut|bas|vues
var bon := 0; var faux := 0
func v(t, k):
	if k: bon += 1; print("OK   ", t)
	else: faux += 1; print("FAUX ", t)
func fil_pret(t := 25.0):
	var f = m.trame.fil; var a = 0.0
	while a < t and (f._tache >= 0 or f.chemin.is_empty() or f._pour.distance_to(f.but) > 3.0): await att(0.1); a += 0.1
	return a
# le fil passe-t-il là où l'on marche ? ni mur, ni marche de plus d'un mètre et demi
func praticable(bas):
	var l = m.trame.fil.chemin; var mur = 0; var saut = 0; var esp = h.get_world_3d().direct_space_state
	for i in range(1, l.size()):
		if absf(l[i].y - l[i - 1].y) > 2.6: saut += 1
		var q = PhysicsRayQueryParameters3D.create(l[i - 1] + Vector3.UP * 1.3, l[i] + Vector3.UP * 1.3, 1)
		var r = esp.intersect_ray(q)
		if not r.is_empty() and not r.collider is CharacterBody3D and absf(r.normal.y) < 0.5: mur += 1
	print("  ", l.size(), " points, ", mur, " murs, ", saut, " marches, ", int(m.trame.fil._reste[0]) if l.size() else 0, " m")
	return [mur, saut]
func scenario():
	var t = m.trame; var part = OS.get_environment("PART")
	c.boss_vaincus.clear(); await att(0.6)
	if part == "haut": await haut(t)
	elif part == "bas": await bas(t)
	else: await vues(t)
func haut(t):
	v("premier chapitre : Maud", t.n == 0 and t.attend("maud") and m.habitants.signe("maud") == "F")
	v("le but est Maud", t.cible().distance_to(m.habitants.gens.maud.global_position) < 0.1)
	await fil_pret(); await att(0.4); v("le fil se trace", t.fil.chemin.size() > 10 and t.fil._mi.visible)
	v("il finit chez elle", t.fil.chemin[-1].distance_to(t.cible()) < 6.0)
	var r = praticable(false); v("il ne traverse pas les murs du village", r[0] <= 2)
	m.habitants.parler(m.habitants.gens.maud); await att(0.1); v("elle parle du fil", m.dialogue.visible and String(m.dialogue._pages[0]).contains("fil"))
	for k in 12: if m.dialogue.visible: m.dialogue._avancer(); await att(0.3)
	v("chapitre suivant : Zélie", t.n == 1 and t.attend("zelie") and not m.dialogue.visible)
	t.entendu("berthe"); v("un autre ne fait rien", t.n == 1); t.entendu("zelie"); v("puis Grosh", t.n == 2 and t.niveau_requis() == 4)
	var sig = func(p): return m.habitants.gens.values().any(func(x): return x.global_position.distance_to(p) < 0.1 and m.habitants.signe(x.id) == "!")
	await att(0.5); v("pas de taille : on nous le dit", t.consigne().contains("niveau 4") and t.consigne().contains("2 missions")); print("  ", t.consigne()); v("le fil mène à quelqu'un qui a du travail", sig.call(t.cible()))
	m.missions.accepter(m.missions._trouver("berthe_1")); await att(0.5); v("pendant une mission, le fil se tait", t.cible() == Vector3.INF); m.missions.abandonner()
	c.niveaux_spe = [20, 20]; c.calculer_stats(); m.missions.faites = {"essai": 20}; await att(0.5); v("assez fort : chez Grosh", t.manque() == "" and t.cible().distance_to(m.repaires.lieux.roi_gobelin) < 0.1)
	await att(0.4); await fil_pret(); r = praticable(false); v("le fil sort par une porte", r[0] <= 3 and t.fil.chemin[-1].distance_to(m.repaires.lieux.roi_gobelin) < 25.0)
	c.boss_vaincus.roi_gobelin = 1; await att(0.5); v("Grosh battu : le Chêne", t.n == 3)
	c.boss_vaincus.hydre = 1; c.boss_vaincus.chene = 1; await att(0.5); v("le Chêne battu : Odilon", t.attend("odilon"))
	t.entendu("odilon"); await att(0.5); v("l'Hydre déjà battue compte : Berthe", t.attend("berthe")); t.entendu("berthe")
	v("puis l'ascenseur", t.chapitre().genre == "descendre" and t.cible().distance_to(m.envers.gare.global_position) < 4.0)
	v("sauvegardé avec le héros", c.etat_partie().trame.n == t.n and "trame" in Partie.HEROS)
	var perdu = m.repaires.lieux.get("ryu"); t.n = t._rang("ryu"); m.repaires.lieux.erase("ryu"); await att(0.5); v("un boss absent de ce monde est passé", t.n == t._rang("dragon"))
	if perdu != null: m.repaires.lieux.ryu = perdu
	v("en haut, un but d'en bas mène à l'ascenseur", t.cible().distance_to(m.envers.gare.global_position) < 4.0)
	Qualite.o.fil_or = false; await att(0.8); v("réglage : fil éteint", not t.fil._mi.visible); Qualite.o.fil_or = true
	m.journal.ouvrir(); v("journal : la page de l'histoire d'abord", m.journal.page == 2); m.journal._tourner(0); m.journal._tourner(1); m.journal.fermer()
func bas(t):
	c.niveaux_spe = [20, 20]; c.calculer_stats(); m.missions.faites = {"essai": 20}; var e = m.envers; t.n = t._rang("descente"); e.entrer(); e.arriver(e.cab_depart); await att(1.2)
	v("descendre suffit", t.n == t._rang("hana") and m.habitants.gens.has("hana"))
	e.rondes.actif = false
	await fil_pret(60.0); var r = praticable(true); v("le fil mène à Hana", t.fil.chemin[-1].distance_to(m.habitants.gens.hana.global_position) < 8.0 and r[0] <= 4)
	t.entendu("hana"); await att(0.8); v("la chambre est là", t._lit != null and t._lit.visible and t._lit_ou.distance_to(m.habitants.gens.hana.global_position) < 220.0)
	h.global_position = t._lit_ou + Vector3(0, 0.3, 0.6); h.velocity = Vector3.ZERO; await att(0.5); v("invite", m.interface.invite.contains("VOILE")); print("  ", m.interface.invite)
	v("on soulève", t.agir()); await att(0.5); v("la scène commence", h.fige and not h.visible)
	for k in 60: if t._occupe: e._passer = true; await att(0.2)
	v("et rend la main", not h.fige and h.visible and h.cam.current and t.attend("irene"))
	await fil_pret(60.0); r = praticable(true); v("jusqu'à Irène", t.fil.chemin[-1].distance_to(m.habitants.gens.irene.global_position) < 8.0 and r[0] <= 6)
	t.entendu("irene"); v("Kaitaï-09", t.chapitre().boss == "colosse"); await fil_pret(60.0); praticable(true)
	t.n = t._rang("ryu"); v("Kokuryū est en haut : ascenseur", t.cible().distance_to(e.cab_depart.global_position) < 5.0 or t.cible().distance_to(e.cab_village.global_position) < 5.0)
	t.n = t._rang("reveil"); await att(0.6); v("le remontoir au bout du belvédère", t._remontoir != null and t._remontoir.visible); await fil_pret(60.0); praticable(true)
	h.global_position = t.lieu_reveil() + Vector3(0, 0.4, 2.0); h.velocity = Vector3.ZERO; await att(0.5); v("invite à remonter", m.interface.invite.contains("REMONTER LE")); print("  ", m.interface.invite)
func vues(t):
	c.niveaux_spe = [20, 20]; c.calculer_stats(); m.missions.faites = {"essai": 20}
	await fil_pret(); await att(0.6); await photo("trame_1")
	h.global_position = Vector3(0, m.gen.hauteur(0, 32) + 0.3, 32); h.yaw_cam = 0.0; await fil_pret(); await att(0.8); await photo("trame_2")
	t.n = 2; await att(0.4); await fil_pret(); var l = t.fil.chemin; var i = mini(90, l.size() - 20)
	h.global_position = l[i] + Vector3.UP * 0.4; await att(0.4); var d = l[i + 8] - l[i]; h.yaw_cam = atan2(-d.x, -d.z); await att(1.5); await photo("trame_3")
	m.interface.carte_ouverte = true; await att(0.3); await photo("trame_carte"); m.interface.carte_ouverte = false
	m.journal.ouvrir(); await att(1.2); await photo("trame_journal"); m.journal.fermer()
	var e = m.envers; t.n = t._rang("hana"); e.entrer(); e.arriver(e.cab_depart); await att(1.5); e.rondes.actif = false; await fil_pret(60.0)
	l = t.fil.chemin; h.global_position = l[4] + Vector3.UP * 0.4; d = l[14] - l[4]; h.yaw_cam = atan2(-d.x, -d.z); await att(1.5); await photo("trame_bas")
	i = mini(70, l.size() - 20); h.global_position = l[i] + Vector3.UP * 0.4; d = l[i + 8] - l[i]; h.yaw_cam = atan2(-d.x, -d.z); await att(1.5); await photo("trame_bas2")
	t.n = t._rang("lit"); await att(1.0); h.global_position = t._lit_ou + Vector3(1.5, 0.4, 3.5); h.yaw_cam = 0.3; await att(1.2); await photo("trame_lit")
	h.global_position = t._lit_ou + Vector3(0, 0.4, 0.4); await att(0.4); t.agir(); await att(2.0); await photo("trame_lit_1"); e._passer = true; await att(1.6); await photo("trame_lit_2"); e._passer = true; await att(2.0); await photo("trame_lit_3")
	for k in 60: if t._occupe: e._passer = true; await att(0.2)
	t.n = t._rang("reveil"); await att(0.5); h.global_position = t.lieu_reveil() + Vector3(0, 0.4, 3.0); h.yaw_cam = 0.0; await att(1.5); await photo("trame_remontoir")
	var f = EcranFin.new(); f.monde = m; f.complet = true; add_child(f); await att(1.6); await photo("fin_choix"); f.prendre(2); await att(3.5); await photo("fin_mots")
