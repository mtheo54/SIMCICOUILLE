extends "base.gd"
# Les boss de duel dans leur arène : PART=reveil|soleil (combat complet), cadran (la quête secrète), *_vues (photos)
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
		"soleil": await soleil()
		"soleil_b": await soleil_b()
		"cadran": await cadran()
		"tableaux": await tableaux()
		"geant": await geant()
		"theme": await theme()
		"theme_vues": await theme_vues()
		"seuil": await seuil()
		"eveil": await eveil()
		"eveil_vues": await eveil(true)
		"geant_b": await geant_b()
		"geant_vues": await geant_vues()
		"entree": await entree()
		"mesure": await mesure()
		"cadran_vues": await cadran_vues()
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

func regler(a, quoi, t := 60.0):       # attend que « quoi » soit vrai
	var x = 0.0
	while x < t and not quoi.call(): await att(0.1); x += 0.1
	return quoi.call()
func theme():                          # BOSS=id[,id] : l'arène d'un boss du monde, de l'entrée à la victoire
	for id in OS.get_environment("BOSS").split(","):
		var a = await entrer(id); var b = a.boss; var ch0 = 0
		v("%s : son arène, il attend" % id, a is ArenaTheme and a.etat == "attente" and b.etat == "dort" and h.cam.current); await att(1.0); v("  il ne se réveille pas tout seul", b.etat == "dort")
		h.global_position = a.centre() + Vector3(0, 0.4, 24); await att(0.4); v("  le combat commence", a.etat == "combat" and b.etat == "combat"); c.invincible = false
		var acts = {}; var sub = 0.0; var ang = 0.0; var loin = 0.0
		for tab in 3:
			if tab > 0: b.pv = b.pv_max * (0.6 if tab == 1 else 0.3); if b.pv < b.pv_max * 0.5: b.fureur = true
			for k in 110:
				await att(0.1); acts[b.action] = 1; sub += maxf(c.pv_max - c.pv, 0.0); c.pv = c.pv_max; ang += 0.02; loin = maxf(loin, (b.global_position - a.centre()).slide(Vector3.UP).length())
				var q = a.centre() + Vector3(sin(ang), 0, cos(ang)) * 17.0; h.global_position = Vector3(q.x, a.sol(q.x, q.z) + 0.2, q.z); h.velocity = Vector3.ZERO
			v("  tableau %d" % tab, a.num == tab)
		v("  attaques variées, et il touche", (acts.size() >= 4 or b is BossHydre) and sub > 20.0); v("  il reste sur le sol", (loin < 45.0 or b.espece == "ver") and (b is BossChaine or b.global_position.y > a.centre().y - 9.0)); print("  ", id, " ", acts.keys(), " dégâts ", int(sub), " éloignement ", int(loin))
		c.invincible = true; b.pv = 1.0; b.subir(b.pv_max, Vector3.ZERO, b.milieu()); if not b.mort: b.succomber()
		for k in 160:
			await att(0.1); m.envers._passer = true
			if Arene.dedans == null and not m.envers.occupe: break
		v("  vaincu, retour au monde", c.boss_vaincus.has(id) and Arene.dedans == null and not h.fige and h.pesanteur == 1.0); await att(0.5)
func theme_vues():
	var id = OS.get_environment("BOSS"); Arene.entrer(m, id); await att(4.6); await photo("th_%s_e1" % id); m.envers._passer = true; await att(2.2); await photo("th_%s_e2" % id); m.envers._passer = true; await att(1.6); m.envers._passer = true; await att(1.5); await photo("th_%s_e3" % id)
	for k in 60:
		if not m.envers.occupe and not h.fige: break
		m.envers._passer = true; await att(0.1)
	var a = Arene.dedans; var b = a.boss; h.global_position = a.centre() + Vector3(0, 0.4, 24); c.invincible = true; await att(2.5); await photo("th_%s_0" % id)
	for i in [1, 2]: b.pv = b.pv_max * (0.6 if i == 1 else 0.3); await att(4.5); h.global_position = a.centre() + Vector3(0, 0.4, 25); h.velocity = Vector3.ZERO; h.yaw_cam = 0.0; h.pitch_cam = 0.02; await att(0.7); await photo("th_%s_%d" % [id, i])
func eveil(vues := false):              # le premier matin : nouvelle partie seulement, une seule fois, et on rend la main
	Partie.nouvelle = false; v("pas d'éveil en reprenant une partie", not Eveil.a_jouer(m)); Partie.nouvelle = true; Partie.dev = true; v("ni en mode développeur", not Eveil.a_jouer(m)); Partie.dev = false; v("mais pour une nouvelle partie", Eveil.a_jouer(m))
	Partie.dev = true; h.global_position = Vector3(0, m.gen.hauteur(0, 32) + 1.0, 32); var so = m._soleil.rotation; var e = Eveil.new(); m.add_child(e); e.jouer(m); await att(0.3)
	v("le héros est figé, tout est noir", h.fige and m.envers.occupe and not m.interface.visible and e._ouvert == 0.0)
	var t = 0.0; var ouvert = 0.0; var k = 0; var debout = false; var couche = false
	while is_instance_valid(e) and t < 60.0:
		await att(0.1); t += 0.1; if not is_instance_valid(e): break
		ouvert = maxf(ouvert, e._ouvert); if h.visible and h._anim == "couche": couche = true
		if vues and k < 26 and t > 8.0 + k * 1.1: await photo("ev_%02d" % k); k += 1
	v("les yeux s'ouvrent seuls si l'on ne touche à rien", ouvert > 1.0); v("il était couché, il se relève", couche and h._anim != "couche"); v("on reprend la main", not h.fige and not m.envers.occupe and m.interface.visible and h.cam.current and h.visible and not m.trame._occupe)
	v("le jour est normal", m._soleil.rotation.is_equal_approx(so)); v("il ne rejoue pas", m.trame.vus.has("eveil") and not Eveil.a_jouer(m)); print("  durée ", int(t), " s"); if vues: await att(0.5); await photo("ev_fin")
func seuil():                          # du repaire à l'arène, et retour en renonçant (ZONE=haut|bas)
	Arene.actives = true; var bas = env("ZONE", "haut") == "bas"; var r
	if bas: var e = m.envers; e.entrer(); e.arriver(e.cab_depart); await att(0.2); r = e.rondes
	else: r = m.repaires; m.menaces.actif = true
	for id in (["colosse", "dragon"] if bas else ["roi_gobelin", "ryu"]):
		var o = r.repaires[id] if bas else r.lieux[id]; c.pv = c.pv_max; c.invincible = true
		h.global_position = o + (Vector3(0, 0.6, 52.0) if bas else Vector3(-o.x, 0, -o.z).normalized() * 52.0 + Vector3.UP * 3.0); h.velocity = Vector3.ZERO; if not bas: h.global_position.y = m.gen.hauteur(h.global_position.x, h.global_position.z) + 0.5
		await att(1.8); var b = r.boss.get(id) if bas else r.vivants.get(id)
		v("%s dort dans son repaire" % id, b != null and b.etat == "dort" and Arene.dedans == null); if b == null: continue
		v("  à sa vraie taille" if id in ["ryu", "dragon"] else "  comme avant", (b is BossGeant) == (id in ["ryu", "dragon"])); if OS.has_environment("IMAGE"): h.yaw_cam = atan2(h.global_position.x - o.x, h.global_position.z - o.z); h.pitch_cam = 0.1; await att(0.6); await photo("se_" + id)
		h.global_position = o + (Vector3(0, 0.6, 20.0) if bas else Vector3(-o.x, 0, -o.z).normalized() * 20.0 + Vector3.UP * 2.0); if not bas: h.global_position.y = m.gen.hauteur(h.global_position.x, h.global_position.z) + 0.5
		await att(0.3)
		for k in 200:
			await att(0.1); m.envers._passer = true
			if Arene.dedans and not m.envers.occupe and not h.fige: break
		v("  s'approcher nous emmène dans son arène", Arene.dedans != null and Arene.dedans.id == id); if Arene.dedans == null: continue
		await att(0.4); v("  on peut renoncer", Arene.dedans.agir()); for k in 60: if Arene.dedans or m.envers.occupe: await att(0.1)
		var reel = Time.get_ticks_msec(); while Time.get_ticks_msec() - reel < 8000: await att(0.2)      # en temps réel : la mémoire du seuil se compte en vraies secondes
		v("  revenu chez lui, il ne nous reprend pas aussitôt", Arene.dedans == null and not h.fige and h.global_position.distance_to(o) < 40.0 and m.en_bas == bas)
func geant():                          # BOSS=ryu|dragon : attaques, montée, transport, écailles, tableaux, fin
	var id = OS.get_environment("BOSS"); var a = await entrer(id); var b = a.boss
	v("on entre dans son arène, il attend", a is ArenaDragon and b is BossGeant and a.etat == "attente" and h.cam.current); v("plus d'un kilomètre", b.N * b.ECART > 1200.0)
	h.global_position = a.centre() + Vector3(0, 0.3, 8); await att(0.4); v("le combat commence", a.etat == "combat" and b.etat == "combat"); c.invincible = true
	for x in (["souffle", "foudre", "croc", "dessous"] if id == "ryu" else ["rayon", "foudre", "croc", "dessous", "salve"]):
		h.global_position = a.centre() + Vector3(0, 0.3, 8); h.velocity = Vector3.ZERO; b._suite = 0; b._nouvelle(x); var ann = false; var t = 0.0; var touche = 0
		while t < 9.0 and b.action == x:
			await att(0.1); t += 0.1; ann = ann or not Alerte.menaces(h).is_empty(); touche += int(c._sans_coup < 0.11)
			if touche == 0: c._invuln = 0.0
		v("%s : annoncé, et touche qui ne bouge pas" % x, ann and touche > 0)
func geant_b():
	var id = OS.get_environment("BOSS"); var a = await entrer(id); var b = a.boss; h.global_position = a.centre() + Vector3(0, 0.3, 8); await att(0.4); c.invincible = true
	b._nouvelle("approche"); v("il vient se ranger", await regler(a, func(): return b.action == "pose", 40.0)); var q = a.centre() + Vector3(b.bord + 4.0, 0, 0); v("son dos est à hauteur du bord", absf(b.hauteur_dos(q.x, q.z, q.y) - a.centre().y) < 1.4); print("  dos ", b.hauteur_dos(q.x, q.z, q.y) - a.centre().y)
	h.global_position = a.centre() + Vector3(b.bord - 3.0, 0.3, 0); h.yaw_cam = -PI / 2; h.force_entree = Vector2(0, 1); await att(1.1); h.force_entree = Vector2.ZERO; await att(0.5); v("on monte dessus en marchant", b.porte_h)
	var u0 = b._u; await att(1.5); v("il nous porte sans glisser", b.porte_h and absf(b._u - u0) < 0.05)
	c.invincible = false; c._invuln = 0.0; c.pv = c.pv_max; b._dos_t = 99.0; await att(3.0); v("sa peau boit la vie", c.pv < c.pv_max * 0.985 and c.pv > c.pv_max * 0.8); print("  en 3 s ", 100.0 * (1.0 - c.pv / c.pv_max), " %"); c.invincible = true
	v("il s'envole avec nous", await regler(a, func(): return b.action == "vol", 8.0)); b._dos_t = 99.0; await att(8.0); v("toujours sur son dos, loin de l'île", b.porte_h and h.global_position.distance_to(a.centre()) > 90.0); print("  loin ", h.global_position.distance_to(a.centre()), " anneau ", b._u, " de ", u0, " vitesse ", b._allure)
	for x in (["jets", "foudre"] if id == "ryu" else ["decharge", "salve"]):
		b._ordre = [x]; b._dos_t = 0.0; var ann = false; var touche = 0
		for k in 45: await att(0.1); b._dos_t = 99.0; ann = ann or not Alerte.menaces(h).is_empty(); touche += int(c._sans_coup < 0.2); c._invuln = 0.0 if touche == 0 else c._invuln
		v("%s sur le dos : annoncé et touche" % x, ann and touche > 0); print("  ", x, " ", ann, " ", touche, " porté ", b.porte_h, " ", b.action)
	var e = b.ecailles[0]; var p1 = b.pv; b.subir(100.0, Vector3.ZERO); var peau = p1 - b.pv; p1 = b.pv; e.subir(100.0, Vector3.ZERO); v("l'écaille cède bien plus que la peau", p1 - b.pv > peau * 2.5); c.pv = c.pv_max * 0.5; p1 = b.pv; e.subir(1e6, Vector3.ZERO); v("brisée : gros dégâts et un peu de vie rendue", e.mort and b.pv < p1 - b.pv_max * 0.05 and c.pv > c.pv_max * 0.6 or b.mort)
	b.pv = b.pv_max * 0.9; b.etat = "combat"
	c.invincible = false; c._invuln = 0.0; c.pv = c.pv_max; b._ordre = ["secoue"]; b._dos_t = 0.0; await att(2.4); v("secoué sans parer : éjecté", not b.porte_h or a.chutes > 0); c.invincible = true; b._dos_t = 99.0; await regler(a, func(): return a.chutes > 0, 8.0); await att(0.3); v("et ramené sur l'île", h.global_position.distance_to(a.centre()) < 40.0 and a.sol_.sous(h.global_position + Vector3.UP) != null)
	b.pv = b.pv_max * 0.6; await att(4.0); v("deux tiers : l'île se défait", a.num == 1 and a.sol_.solides().size() < a.sol_.l.size() and a.sol_.solides().size() > 4)
	b.pv = b.pv_max * 0.3; await att(4.0); v("un tiers : plus d'île, on est sur son dos", a.num == 2 and b.toujours and b.porte_h and a.sol_.solides().is_empty()); await att(6.0); v("et l'on y tient", b.porte_h)
	b.pv = 1.0; b._perdre(10.0); await att(0.3); v("vaincu", b.mort and c.boss_vaincus.has(id))
	for k in 160:
		await att(0.1); m.envers._passer = true
		if Arene.dedans == null and not m.envers.occupe: break
	v("retour au monde", Arene.dedans == null and not h.fige and h.cam.current and Alerte.etage == 0.0 and h.pesanteur == 1.0)
func geant_vues():                     # le dragon BOSS : au loin, attaques, rangé, sur le dos, tableaux 2 et 3
	var id = OS.get_environment("BOSS"); var a = await entrer(id); var b = a.boss; c.invincible = true; await att(1.0); await photo("ge_%s_00" % id)
	h.global_position = a.centre() + Vector3(0, 0.3, 8); await att(1.0); var quoi = OS.get_environment("QUOI")
	if quoi == "ile":
		var l = {"souffle": 2.9, "foudre": 1.9, "croc": 2.5, "dessous": 2.6} if id == "ryu" else {"rayon": 3.2, "salve": 1.9, "croc": 2.5, "dessous": 2.6}
		for x in l: h.global_position = a.centre() + Vector3(0, 0.3, 8); b._nouvelle("ronde"); await att(1.5); b._nouvelle(x); await att(l[x]); h.yaw_cam = atan2(h.global_position.x - b._tete_p.x, h.global_position.z - b._tete_p.z); h.pitch_cam = 0.12; await att(0.05); await photo("ge_%s_%s" % [id, x])
		return
	if quoi == "tab": a.tableau(1); await att(4.0); await photo("ge_%s_t1" % id); a.tableau(2); await att(1.2); await photo("ge_%s_t2a" % id); await att(5.0); await photo("ge_%s_t2b" % id); h.yaw_cam += 1.2; h.pitch_cam = -0.35; await att(4.0); await photo("ge_%s_t2c" % id); return
	b._nouvelle("approche"); print("  rangé ", await regler(a, func(): return b.action == "pose", 40.0)); h.global_position = a.centre() + Vector3(b.bord - 5.0, 0.4, 2.0); h.yaw_cam = -1.2; h.pitch_cam = -0.1; await att(1.0); await photo("ge_%s_pose" % id)
	h.global_position = b.dos(9.6, 0.0, 1.0); await att(0.6); h.yaw_cam = atan2(-b._repere(b._c, 9.0).basis.z.x, -b._repere(b._c, 9.0).basis.z.z) + PI; await att(0.2); print("  porté ", b.porte_h); await photo("ge_%s_dos" % id)
	await regler(a, func(): return b.action == "vol", 10.0); await att(6.0); print("  porté en vol ", b.porte_h, " à ", h.global_position.distance_to(a.centre())); await photo("ge_%s_vol" % id); b._ordre = ["secoue"]; b._dos_t = 0.0; await att(1.0); await photo("ge_%s_vol2" % id)
func entree():
	Arene.entrer(m, OS.get_environment("BOSS")); await att(float(env("T0", "2.0")))
	for k in int(env("N", "8")): await photo("en_%s_%d" % [OS.get_environment("BOSS"), k]); await att(float(env("PAS", "2.6")))
func essayer(a, b, x, duree := 7.0, loin := 12.0):
	calme(b); await att(0.3); b._attente = 0.0; b.suite = [x]; var ann = false; var touche = 0; var t0 = 0.0
	h.global_position = a.centre() + Vector3(0, 0.1, loin); h.velocity = Vector3.ZERO
	while t0 < duree and (t0 < 0.5 or b.action != "" or touche == 0):
		await att(0.1); t0 += 0.1; if touche == 0: c._invuln = 0.0
		if not Alerte.menaces(h).is_empty(): ann = true
		if c._sans_coup < 0.11: touche += 1
		b._attente = 9.0
	return [ann, touche]
func soleil():
	c.boss_vaincus.lune = 1; Qualite.o.difficulte = 1; var a = await entrer("soleil"); v("on entre chez lui", a is ArenaSoleil and h.cam.current and a.boss.etat == "dort")
	var b = await combattre(a); v("le combat commence", a.etat == "combat" and b.heure == 0 and b.acte == 0); c.invincible = true
	b._vitesse = 0.0
	for x in OS.get_environment("COUPS").split("-") if OS.has_environment("COUPS") else ["triple", "rais", "lames", "couronne", "fente", "derriere", "petits", "saut", "pluie", "zenith", "ombres", "riposte", "horloge", "damier", "comete", "astre", "spirale", "mirages", "effondre"]:
		b.global_position = a.centre(); a.sol_.poser(); if x == "riposte": h.global_position = a.centre() + Vector3(0, 0.1, 5)
		var r = await essayer(a, b, x, 7.0, 5.0 if x == "riposte" else 12.0); v("%s : annoncé, et touche qui ne bouge pas" % x, r[0] and r[1] > 0)
func soleil_b():
	c.boss_vaincus.lune = 1; Qualite.o.difficulte = 1; var a = await entrer("soleil"); var b = await combattre(a); c.invincible = true; b._vitesse = 0.0; var debut = b.pv_max
	calme(b); b._dissiper(); b._elan_d = []; b._perche_but = 0.0; await att(0.6); a.sol_.poser()
	b._attente = 0.0; b.suite = ["zenith"]; await att(1.0); var col = a.colonnes(); v("des colonnes se lèvent", col.size() >= 3)
	var u = (col[0][0] - a.centre()).slide(Vector3.UP).normalized(); h.global_position = col[0][0] + u * 3.0 + Vector3.UP * 0.1; h.velocity = Vector3.ZERO; c._sans_coup = 5.0; c._invuln = 0.0; await att(3.2)
	v("à l'ombre, on ne brûle pas", c._sans_coup > 3.0); await att(1.5)
	calme(b); b._ouvert_t = 0.0; b._garde_t = 1.0; var p0 = b.pv; b.subir(100.0, Vector3.ZERO, b.milieu()); v("il pare", b.pv == p0 and b.pares > 0); b._garde_t = 0.0
	b._esquive_ = 1.0; b.subir(100.0, Vector3.ZERO, b.milieu()); v("il esquive", b.pv == p0); b._esquive_ = 0.0
	b._renvoi_r = 0.0; b._avaler(Color.RED); b.subir(100.0, Vector3.ZERO, b.milieu()); await att(1.4); var t = b.get_tree().get_nodes_in_group("menace").filter(func(x): return x is Danger.Tir and x.has_meta("echanges")); v("un sort avalé revient", b.pv == p0 and t.size() == 1 and t[0].degats > b._degats)
	h.global_position = a.centre() + Vector3(0, 0.1, 12); b.global_position = a.centre(); b._attente = 99.0; var nn = c.parades_nettes
	if t.size(): t[0].global_position = h.global_position + Vector3(0, 0.9, -5); t[0].v = Vector3(0, 0, 15); await att(0.12); c._invuln = 0.0; c.parer()
	var t2 = 0
	for k in 40: await att(0.04); t2 += b.get_tree().get_nodes_in_group("menace").filter(func(x): return x is Danger.Tir and x.has_meta("echanges") and x.get_meta("echanges") == 1).size()
	c.parade = false; v("paré, il le reprend au vol", c.parades_nettes > nn and t2 > 0)
	for x in b.get_tree().get_nodes_in_group("menace"): x.queue_free()
	calme(b); b.pv = b.pv_max * 0.9; b._seau = 0.0; b.subir(1e9, Vector3.ZERO, b.milieu()); v("un coup absurde ne prend presque rien", b.pv > b.pv_max * 0.895); print("  un coup absurde enlève %.2f %%" % (100.0 * (0.9 - b.pv / b.pv_max)))
	b._seau = b.pv_max; calme(b); c.invincible = false; c.pv = c.pv_max; await att(0.2); var pvb = b.pv; b.frapper(0.3, Vector3.FORWARD); await att(0.1); v("chaque coup le soigne", b.pv > pvb)
	b.ouvrir(1.0); v("ouvert, mais jamais épuisé", b.action == "ouvert" and b._ouvert_t > 0.0)
	Qualite.o.difficulte = 3; await att(1.2); calme(b); c.pv = c.pv_max; c._invuln = 0.0; c.parade = false; c.dons.erase("reste"); var e0 = a.essais; b.frapper(1.2, Vector3.FORWARD); await att(0.2); v("en Cauchemar, un grand coup tue", h._tapis_t > 0.0 or a.essais > e0); await att(3.0); Qualite.o.difficulte = 1; b = a.boss
	b = await combattre(a); c.invincible = true; await att(0.3)
	h.global_position = a.centre() + Vector3(45, 0.1, 0); c.invincible = false; c.pv = c.pv_max; await att(2.6); v("tomber coûte, sans tuer, et on revient sur le sol", a.chutes == 1 and c.pv < c.pv_max * 0.9 and a.sol_.sous(h.global_position + Vector3.UP) != null); c.invincible = true
	for i in range(1, 12):
		calme(b); b._ouvert_t = 0.0; b._passage_t = 0.0; b._garde_t = 0.0; b._avale_t = 0.0; b._esquive_ = 0.0; b._absent = false; b._seau = -b.pv_max; h.global_position = a.centre() + Vector3(0, 1.5, 5); b.subir(b.pv - b.pv_max * (1.0 - i / 12.0) + b.pv_max * 0.002, Vector3.ZERO, b.milieu()); await att(0.2)
		v("tableau %d, heure %s" % [i, BossSoleil.PHASES[i / 3].nom], b.acte == i and b.heure == i / 3 and a.num == i and b._passage_t > 0.0); b._attente = 99.0; await att(2.2); v("  on y tient debout", a.sol_.solides().size() >= 3)
	b._passage_t = 0.0; c.invincible = false; c.pv = 5.0; b._attente = 99.0; h.subir(500.0, Vector3.ZERO, true); await att(3.0); b = a.boss; v("tombé : on reprend au début de la phase", b.heure == 3 and b.acte == 9 and a.etat == "attente")
	b = await combattre(a); c.invincible = true; calme(b); b._passage_t = 0.0; b._ouvert_t = 0.0; b.pv = 1.0; b._seau = -b.pv_max; b._garde_t = 0.0; b._esquive_ = 0.0; b._avale_t = 0.0; b.subir(b.pv_max, Vector3.ZERO, b.milieu()); await att(0.5); v("il se couche", b.mort and c.boss_vaincus.has("soleil"))
	for k in 200:
		await att(0.1); m.envers._passer = true
		if Arene.dedans == null and not m.envers.occupe: break
	v("retour, et le cœur de Soleil est à l'atelier", Arene.dedans == null and not h.fige and h.cam.current and Alerte.etage == 0.0 and Armes.compiler("combattant", {Vector2i.ZERO: "soleil"}, 5, false).element == "lumiere"); print("  vie du boss ", debut)
func tableaux():
	c.boss_vaincus.lune = 1; var a = await entrer("soleil"); var b = await combattre(a); c.invincible = true
	for ii in OS.get_environment("TAB").split("-"):
		var i = int(ii); calme(b); b._elan_d = []; b._dissiper(); if i > 0: b.pv = b.pv_max * (1.0 - i / 12.0) - 1.0; b._changer(i)
		await att(5.5); calme(b); var mo = a.sol_.sous(a.centre() + Vector3(0, 9, 11)); mo = mo if mo else a.sol_.proche(a.centre() + Vector3(0, 0, 14)); h.global_position = mo.n.global_position + Vector3.UP * 0.4; h.velocity = Vector3.ZERO
		b.global_position = a.centre(); h.yaw_cam = atan2(h.global_position.x - a.centre().x, h.global_position.z - a.centre().z); h.pitch_cam = -0.1; await att(0.5)
		b.suite = [["fente", "effondre", "horloge", "zenith", "mirages", "astre", "comete", "spirale", "ombres", "damier", "astre", "triple"][i]]; b._attente = 0.0; await att([0.6, 1.0, 1.6, 2.9, 1.5, 1.9, 1.0, 2.0, 2.2, 1.0, 1.9, 0.6][i]); await photo("st_%02d" % i)
func cadran():
	var k = m.trame.cadran; v("le cadran est dans les murs, loin de la place", k.lieu.length() < 78 and Vector2(k.lieu.x, k.lieu.z - 18).length() > 25.0)
	for x in Cadran.HEURES: print("  ", x, " ", k._places[x])
	v("l'aube est au sommet du pays", k._places.aube.y > 30.0); v("minuit attend", not k._visible("minuit"))
	h.global_position = k.lieu + Vector3(2.2, 0.5, 0); h.velocity = Vector3.ZERO; await att(0.5); v("on peut le lire", m.interface.invite.contains("LIRE LE CADRAN"))
	m.trame.agir(); await att(0.3); v("il se lit", h.fige); for q in 60: if m.trame._occupe: m.envers._passer = true; await att(0.2)
	v("et rend la main", not h.fige and h.cam.current)
	c.boss_vaincus.lune = 1
	for x in Cadran.HEURES: h.global_position = k._places[x] + Vector3(0.5, 0.2, 0); h.velocity = Vector3.ZERO; await att(0.6); v("prise : " + x, k.trouvees.has(x))
	v("gardé avec le héros", c.etat_partie().trame.cadran.heures.size() == 4)
	h.global_position = k.lieu + Vector3(2.2, 0.5, 0); h.velocity = Vector3.ZERO; await att(0.5); v("on redresse l'aiguille", m.interface.invite.contains("REDRESSER")); m.trame.agir(); await att(1.5); v("et on monte", Arene.dedans is ArenaSoleil)
	var tx = JSON.stringify(Progres.calculer(c.etat_partie())).to_lower(); v("rien dans la progression", not "monsieur soleil" in tx and not "cadran" in tx)
func cadran_vues():
	var k = m.trame.cadran; c.boss_vaincus.lune = 1; var f = k.global_basis.z
	h.global_position = k.lieu + f * 3.6 + Vector3.UP * 0.4; h.yaw_cam = k.rotation.y; h.pitch_cam = -0.2; await att(1.4); await photo("cadran_1")
	for x in ["aube", "midi", "soir"]: h.global_position = k._places[x] + Vector3(0, 0.3, 6); h.velocity = Vector3.ZERO; h.yaw_cam = 0.0; h.pitch_cam = -0.1; await att(1.6); await photo("cadran_" + x)
	for x in Cadran.HEURES: k.trouvees[x] = true
	k._mettre_a_jour(); h.global_position = k.lieu + f * 3.6 + Vector3.UP * 0.4; h.yaw_cam = k.rotation.y; h.pitch_cam = -0.2; await att(1.2); await photo("cadran_2")

# un pilote qui avance, frappe, et pare PARE % des coups au bon moment (il n'esquive jamais) : BOSS= CLASSE= AVEC= NIV= PARE= SECS= HEURE=
func env(n, d): return OS.get_environment(n) if OS.has_environment(n) else d
func mesure():
	seed(5); var niv = int(env("NIV", "26")); var id = env("CLASSE", "samourai"); var av = env("AVEC", "combattant"); var secs = float(env("SECS", "50")); var pare = float(env("PARE", "50")) / 100.0
	c.maitrise.tout_debloque = true; var g = ["Grosse boule de feu", "Cristaux", "Pilier de roche", "Tapis de feu", "Rayon écarlate", "Jugement"]
	for i in 6: c.grilles[i] = R.grille_de(g[i])
	c.recompiler()
	for cl in [id, av]: c.maitrise.sorts[Combat.cle_arme(cl)] = {"niv": 8, "xp": 0.0}
	for rc in c.recettes: c.maitrise.sorts[String(rc.nom)] = {"niv": 8, "xp": 0.0}
	c.duo = [id, av]; c.niveaux_spe = [niv, niv]; c.calculer_stats(true); c.recompiler(); c.pv = c.pv_max
	var a = await entrer(env("BOSS", "soleil")); var b = await combattre(a); await att(1.5); var hh = int(env("HEURE", "0"))
	if hh > 0 and b is BossSoleil: b.reprendre_a(hh)
	var p0 = b.pv; var t = 0.0; var recu = 0.0; var vies = 0; var garde = 0.0; var st = 0.0; var pv = c.pv; var dit = false
	Cible.force = float(env("FORCE", "1"))
	while t < secs and is_instance_valid(b) and not b.mort and Arene.dedans:
		await get_tree().physics_frame; t += 1.0 / 60.0
		if not is_instance_valid(b) or b != a.boss: b = a.boss; p0 = b.pv; vies += 1; h.global_position = a.centre() + Vector3(0, 0.4, 12); continue
		if c.pv < pv: recu += pv - c.pv
		if c.pv < c.pv_max * 0.35: c.pv = c.pv_max; vies += 1
		pv = c.pv; var w = (b.global_position - h.global_position).slide(Vector3.UP); var d = w.length(); h.yaw_cam = atan2(-w.x, -w.z); c.vise_force = b.milieu(); garde -= 1.0 / 60.0; st -= 1.0 / 60.0
		var l = Alerte.menaces(h)
		if garde < -0.25 and not l.is_empty() and l[0][2] < 0.2:
			if randf() < pare: garde = 0.3; c.parer()
			else: garde = 0.0
		if c.parade:
			if garde <= 0.0: c.parade = false
			continue
		var loin = {"tir": 40.0, "obus": 40.0, "arc": 40.0}.get(c.arme().genre, c.arme().portee + 0.8)
		if d > loin: h.velocity += w.normalized() * 1.6
		if c.avec_magie() and c.charge >= 0.0: c.relacher(); continue
		if st <= 0.0:
			st = 0.5
			if c.avec_magie():
				for q in 6:
					if c.attente(String(c.recettes[q].nom)) <= 0.0 and c.mana >= c.cout_sort(c.recettes[q]): c.choisir(q); c.lancer(); break
			elif d < maxf(loin, 7.0):
				for q in 6:
					if c.attente(c.cle_technique(q)) <= 0.0 and c.manque_arme(c.fiche_arme(c.emplacement_arme(q)[0], c.emplacement_arme(q)[1])) == "": c.choisir(q); c.technique(); break
		if d < loin and c.charge < 0.0: c.frapper()
	var fait = (p0 - (b.pv if is_instance_valid(b) else 0.0))
	if b is BossSoleil: print("  parés %d, renvois %d, soins %.0f, chutes %d" % [b.pares, b.renvois, b.soins, a.chutes])
	print("  MESURE %s h%d %s+%s pare %d%% : %d dégâts/s, il faudrait %.1f min ; vies perdues par minute %.1f (en %.0f s)" % [env("BOSS", "soleil"), hh, id, av, pare * 100, fait / t, (b.pv_max if is_instance_valid(b) else p0) / maxf(fait / t, 0.1) / 60.0, vies * 60.0 / t, t])
