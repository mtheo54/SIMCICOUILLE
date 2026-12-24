extends "base.gd"
# Les boss de duel (Réveil, Soleil) dans leur arène. PART=reveil|reveil_vues|esquive  BOSS=
var bon := 0; var faux := 0
func v(t, k):
	if k: bon += 1; print("OK   ", t)
	else: faux += 1; print("FAUX ", t)
func monter(niv := 26):
	c.niveaux_spe = [niv, niv]; c.calculer_stats(); c.pv = c.pv_max; c.mana = c.mana_max
func entrer(id):
	Arene.entrer(m, id)
	for k in 200:
		await att(0.1); m.envers._passer = true
		if Arene.dedans and not m.envers.occupe and not h.fige: break
	return Arene.dedans
func combattre(a):
	h.global_position = a.centre() + Vector3(0, 0.3, 13); await att(0.3)
	return a.boss
func scenario():
	var part = OS.get_environment("PART"); monter()
	print("  vie ", c.pv_max); match part:
		"reveil": await reveil()
		"reveil_vues": await reveil_vues(true)
		"reveil_vues2": await reveil_vues(false)
func calme(b): b._cri = 0.0; b.action = ""; b.suite.clear(); b._attente = 99.0; b._balayer_menaces()
func reveil():
	var t = m.trame; t.n = t._rang("reveil"); var avant = h.global_position
	var a = await entrer("reveil"); v("on entre au pied du Réveil", a is ArenaReveil and h.cam.current and a.etat == "attente")
	v("rien ne commence à l'entrée", a.boss.etat == "dort"); await att(0.3); v("on peut renoncer", m.interface.invite.contains("RENONCER"))
	var b = await combattre(a); v("le combat commence", a.etat == "combat" and b.etat == "combat" and h.face_boss)
	c.invincible = true; c.pv = c.pv_max
	for x in ["balancier", "aiguilles", "heures", "engrenages", "sonnerie"]:
		calme(b); await att(0.3); b._attente = 0.0; b.suite = [x]; var ann = false; var coups = [0]; var f = func(_n): pass
		var pv0 = c._invuln; var touche = 0; var t0 = 0.0
		h.global_position = a.centre() + Vector3(0, 0.1, 13)
		while t0 < 8.0 and (t0 < 0.5 or b.action != ""):
			await att(0.1); t0 += 0.1; c._invuln = 0.0 if touche == 0 else c._invuln
			if not Alerte.menaces(h).is_empty(): ann = true
			if c._sans_coup < 0.11: touche += 1
			b._attente = 9.0
		v("%s : annoncé, et touche qui ne bouge pas" % x, ann and touche > 0)
	calme(b); await att(0.5); c.invincible = false; c.pv = 5.0; h.subir(500.0, Vector3.ZERO, true); await att(2.6)
	v("tombé : on se relève à l'entrée, boss neuf", a.etat == "attente" and a.essais == 1 and c.pv == c.pv_max and a.boss.pv == a.boss.pv_max and not h.fige and h.global_position.distance_to(a.depart()) < 1.5)
	b = await combattre(a); c.invincible = true; calme(b); b.lancer("repos"); await att(1.2); var pv = b.pv; b.subir(100.0, Vector3.ZERO, b.milieu()); v("arrêté, il prend davantage", pv - b.pv > 150.0)
	b.subir(b.pv - b.pv_max * 0.45, Vector3.ZERO, b.milieu()); await att(0.3); v("à mi-vie le balancier casse", b.phase == 0); b.subir(1000.0, Vector3.ZERO); v("intouchable pendant la chute", absf(b.pv - b.pv_max * 0.5) < 1.0)
	for k in 90: if b.phase != 2: await att(0.1)
	v("la Nuit blanche se lève", b.phase == 2 and b.corps.visible and b.fiche.nom == "La Nuit blanche")
	calme(b); h.global_position = a.centre() + Vector3(0, 0.1, 4); await att(0.3); c.invincible = true
	b._vitesse = 0.0; b.global_position = a.centre(); var g0 = b.garde; var n0 = c.parades_nettes; b.lame(0, 0.5, 6.0, 1.0); await att(0.35); c._invuln = 0.0; c.parer(); await att(0.4); c.parade = false; v("un coup paré net entame sa garde", c.parades_nettes == n0 + 1 and b.garde == g0 + 1)
	b.garde = 3; await att(1.0); b.global_position = a.centre(); h.global_position = a.centre() + Vector3(0, 0.1, 4); b.lame(0, 0.5, 6.0, 1.0); await att(0.35); c._invuln = 0.0; c.parer(); await att(0.4); c.parade = false; v("la quatrième la brise", b.action == "repos")
	calme(b); b.pv = b.pv_max * 0.3; b._attente = 0.0; b._derniere = ""; await att(3.0); v("le cadran se remet à tourner", b._cadrans == 1); print("  tempo ", b.tempo)
	b.subir(b.pv + 10.0, Vector3.ZERO, b.milieu()); await att(0.4); v("elle tombe", b.mort and c.boss_vaincus.has("reveil")); await att(4.5)
	var f = m.find_children("*", "EcranFin", true, false); f = f if not f.is_empty() else get_tree().root.find_children("*", "EcranFin", true, false)
	v("on choisit la fin (deux portes, pas trois)", not f.is_empty() and f[0]._portes.size() == 2)
	f[0].prendre(0); for k in 40: if is_instance_valid(f[0]): f[0]._avancer(); f[0]._avancer(); await get_tree().create_timer(0.12, true, false, true).timeout
	await att(2.5); v("histoire finie, retour au monde", t.finie() and t.fin == "eteindre" and Arene.dedans == null and not h.fige and h.global_position.distance_to(avant) < 3.0 and h.cam.current and not get_tree().paused)
func reveil_vues(un):
	var a = await entrer("reveil"); await att(0.5); await photo("reveil_entree")
	var b = await combattre(a); c.invincible = true; c.pv = c.pv_max; await att(2.2)
	if un: for x in [["balancier", 1.0, "1"], ["balancier", 1.45, "2"], ["aiguilles", 2.8, "3"], ["heures", 1.9, "4"], ["engrenages", 1.8, "5"], ["sonnerie", 2.6, "6"], ["repos", 1.5, "7"]]:
		calme(b); await att(0.4); h.global_position = a.centre() + Vector3(1, 0.1, 15); h.velocity = Vector3.ZERO; h.yaw_cam = 0.0; h.pitch_cam = -0.08; b.suite = [x[0]]; b._attente = 0.0; await att(x[1]); await photo("reveil_" + x[2])
	calme(b); b.pv = b.pv_max * 0.501; b.subir(200.0, Vector3.ZERO, b.milieu()); await att(1.35); await photo("reveil_8"); await att(1.5); h.global_position = a.centre() + Vector3(1, 0.1, 9); await att(0.5); await photo("reveil_9"); await att(3.0)
	if not un: for x in [["fente", 0.55, "a"], ["triple", 0.75, "b"], ["triple", 1.95, "c"], ["saut", 0.6, "d"], ["saut", 1.25, "e"], ["lames", 0.95, "f"], ["couronne", 0.75, "g"], ["pluie", 1.6, "h"], ["cadran", 3.2, "i"]]:
		calme(b); b._elan_d = []; await att(0.3); h.global_position = a.centre() + Vector3(1.5, 0.1, 12); h.velocity = Vector3.ZERO; b.global_position = a.centre() + Vector3(0, 0, 4); h.yaw_cam = 0.0; h.pitch_cam = -0.05; b.suite = [x[0]]; b._attente = 0.0; await att(x[1]); await photo("reveil_" + x[2])
