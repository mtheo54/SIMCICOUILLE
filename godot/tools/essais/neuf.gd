extends "base.gd"
# ce qui est arrivé le 27/12 (Panthéon, Paradis, éveil, FKC, véhicules, familiers, tenues, formes des boss)
# photos : PART=formes QUI=chene | tenues | vehicules | familiers | lieux | parcours | ecrans     mesures : PART=chiffres     contrôles : PART=regles
var bon := 0; var faux := 0; var cam: Camera3D; var sol_: Node3D
func v(t, k):
	if k: bon += 1; print("OK    ", t)
	else: faux += 1; print("FAUX  ", t)
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dos="): dos = a.substr(6)
	DirAccess.make_dir_recursive_absolute(dos)
	Partie.graine = 1234; Partie.duo = ["magicien", "combattant"]; Partie.classe = "magicien"
	m = load("res://scenes/monde.tscn").instantiate(); add_child(m); c = m.combat; h = m.heros; m.menaces.actif = false; await att(1.0)
	await call(OS.get_environment("PART")); print("== %d bons, %d faux" % [bon, faux]); get_tree().quit()
func duo(un, deux := "combattant"):
	if c.duo[1] == un: c.changer_duo(1, "medecin" if un != "medecin" else "combattant")
	c.changer_duo(0, un)
	if deux != un: c.changer_duo(1, deux)
	h.changer_classe(un)
func studio(p := Vector3(0, 420, 0), r := 90.0):
	sol_ = StaticBody3D.new(); m.add_child(sol_); sol_.global_position = p; var x = CollisionShape3D.new(); var b = BoxShape3D.new(); b.size = Vector3(r * 2, 2, r * 2); x.shape = b; x.position.y = -1.0; sol_.add_child(x)
	var mi = MeshInstance3D.new(); var bm = BoxMesh.new(); bm.size = b.size; mi.mesh = bm; mi.position.y = -1.0; var mat = StandardMaterial3D.new(); mat.albedo_color = Color(0.42, 0.52, 0.44); mi.material_override = mat; sol_.add_child(mi)
	cam = Camera3D.new(); m.add_child(cam); cam.far = 3000.0; cam.fov = 45.0; cacher(); h.global_position = p + Vector3(0, 0.2, 0); c.invincible = true
func cadre(p, but): cam.global_position = p; cam.look_at(but); cam.make_current()
func formes():
	studio(); var qui = OS.get_environment("QUI"); h.global_position += Vector3(0, 0, 60); h.visible = false
	if m.familier: m.familier.visible = false
	for f in (OS.get_environment("FO") if OS.has_environment("FO") else "1,2,3,4,5").split(","):
		var b = Boss.creer(qui); b.forme = int(f); m.add_child(b); b.global_position = sol_.global_position + Vector3(0, 0.3, 0); b.preparer(qui, 20, h); b.monde = m.gen; b.magie = m.magie; b.maison = b.global_position; b._reveil(); await att(2.2)
		b._cri = 0.0; b._attente = 99.0; b.action = ""; await att(0.8); b._attente = 99.0; cacher()
		var t = maxf(float(b.fiche.taille[1]), float(b.fiche.taille[0]) * 1.4); var o = b.global_position; var gr = {"hydre": 2.0, "ver": 2.2, "dragon": 2.4, "ryu": 5.0, "ryu_acier": 5.0}.get(qui, 1.0); t *= gr; var d = b._dir if b.get("_dir") and b._dir.length() > 0.5 else Vector3.BACK
		cadre(o + d.rotated(Vector3.UP, 0.45) * t * 1.75 + Vector3.UP * t * 0.75, o + Vector3.UP * t * 0.5); await att(0.1); await photo("nf_%s_%s" % [qui, f]); b.queue_free(); await att(0.2)
func tenues():
	studio(); h.actif = false
	for cl in ["conducteur", "floriste", "furry", "hors_la_loi", "samourai", "magicien"]: duo(cl); await tenue_("cl_" + cl)
	duo("combattant", "magicien")
	for s in ["fkc", "mcdon", "gigachad", "gigachat", "banane", "cone", "sus"]: h._appliquer_skin(s); await tenue_("skin_" + s)
	h._appliquer_skin("defaut"); h.changer_classe("furry"); h.activer_loup_garou(10.0); await att(0.6); await tenue_("loup", 1.6)
func tenue_(nom, k := 1.0): await att(0.5); cacher(); var a = h.avant_monde(); var o = h.global_position; cadre(o + a.rotated(Vector3.UP, 0.5) * 3.6 * k + Vector3.UP * 1.7 * k, o + Vector3.UP * 1.05 * k); await att(0.05); await photo("nf_" + nom)
func vehicules():
	studio()
	for cl in ["conducteur", "ingenieur", "hors_la_loi", "magicien", "furry", "scientifique", "policier", "samourai", "pilote", "medecin", "floriste", "combattant"]:
		duo(cl, "combattant" if cl != "combattant" else "magicien"); await att(0.2); h.skate.basculer(); await att(0.5); h.skate.vit = 9.0; await att(0.35); cacher()
		var a = h.avant_monde(); var o = h.global_position; cadre(o + a.rotated(Vector3.UP, 0.75) * 4.6 + Vector3.UP * 1.7, o + Vector3.UP * 0.85); await get_tree().process_frame; await photo("nf_veh_" + cl); h.skate.basculer(); h.global_position = sol_.global_position + Vector3.UP * 0.2; h.velocity = Vector3.ZERO; await att(0.3)
func familiers():
	studio()
	for cl in ["conducteur", "furry", "combattant", "floriste", "magicien", "hors_la_loi", "ingenieur", "samourai"]:
		duo(cl, "medecin"); await att(1.6); cacher()
		var f = m.familier; var o = h.global_position + Vector3.UP * 1.4 if cl == "samourai" else f.global_position; cadre(o + Vector3(0.9, 0.5, 1.2) * (2.6 if cl == "samourai" else 1.3), o); await get_tree().process_frame; await photo("nf_fam_" + cl)
func lieux():
	studio(Vector3(0, 700, 0), 5.0); var r = m.pantheon_rush; var fk = m.fkc
	await voir(r._autel.global_position, 9.0, "autel"); await voir(fk._employe.global_position, 13.0, "fkc", fk._employe.global_position.direction_to(fk._employe.global_position * 2.0 - fk.get_child(0).global_position)); await voir(fk._employe.global_position, 3.6, "employe"); await voir(fk._gerard.global_position, 3.8, "gerard")
	fk._lancer_mini_boss(); await att(0.4); await voir(fk._boss.global_position, 4.6, "gerard_boss", Vector3(sin(fk._boss.rotation.y), 0, cos(fk._boss.rotation.y)))
func voir(o, d, nom, de := Vector3(0.7, 0, 0.7)): h.global_position = o + de.normalized() * (d + 6.0) + Vector3.UP * 0.5; await att(0.5); cacher(); cadre(o + de.normalized().rotated(Vector3.UP, 0.3) * d + Vector3.UP * d * 0.4, o + Vector3.UP * d * 0.16); await att(0.1); await photo("nf_" + nom)
func parcours():
	studio(Vector3(0, 700, 0), 5.0); var r = m.pantheon_rush; r._demarrer(); await att(0.6); var p = r._paradis; cacher()
	cadre(Vector3(34, 292, 132), Vector3(0, 262, 74)); await att(0.1); await photo("nf_paradis"); h.cam.make_current(); await att(0.5); m.interface.visible = true; await photo("nf_paradis_jeu"); cacher()
	for i in [0, 3]: var g = p._gardes[i]; g.set_physics_process(false); var o = g.global_position; cadre(o + Vector3(2.0, 1.6, 3.4) * (1.35 if i else 1.0), o + Vector3.UP * (1.7 if i else 1.3)); await att(0.1); await photo("nf_garde_%d" % i)
	h.global_position = p._gardes[3].global_position + Vector3(0, 0.3, 7); h.yaw_cam = 0.0; h.cam.make_current(); p._gardes[3].set_physics_process(true); await att(1.75); m.interface.visible = true; await photo("nf_garde_jeu"); p.arreter()
	r.entrer_arene(); await att(2.0); cacher(); cadre(Vector3(30, 285, 44), Vector3(0, 262, -6)); await att(0.1); await photo("nf_pantheon")
	r.actif = false; if is_instance_valid(r._boss_courant): r._boss_courant.queue_free()
	var i_ = IntroEveil.new(); m.add_child(i_); i_.preparer(m); i_.demarrer(m, Vector3(0, 30, 32)); h.yaw_cam = 0.0; h.cam.make_current(); m.interface.visible = true; await att(1.2); await photo("nf_eveil_jeu"); cacher(); cadre(Vector3(262, 276, 56), Vector3(240, 262, 12)); await att(0.1); await photo("nf_eveil")
func ecrans():
	c.invincible = true; duo("conducteur", "magicien"); await att(1.5); await photo("nf_hud"); m.emotes.ouverte = true; m.emotes._toile.visible = true; m.emotes._toile.queue_redraw(); await att(0.2); await photo("nf_emotes"); m.emotes.ouverte = false; m.emotes._toile.visible = false
	m.journal.page = 3; m.journal.ouvrir(); m.journal.page = 3; await att(0.6); await photo("nf_journal"); m.journal.fermer(); await att(0.3); m.menu.ouvrir(); await att(0.8); await photo("nf_pause"); m.menu.fermer()
class Sac extends Cible:                    # il encaisse, et compte
	var total := 0.0
	func subir(d, _i, _p := Vector3.INF): total += d
	func milieu(): return global_position + Vector3.UP
	func point_proche(_p): return milieu()
	func geler(_t): pass
	func projeter(_i): pass
	func attirer(_v): pass
	func _physics_process(_d): pass
func chiffres():
	studio(); cacher()
	for niv in [int(OS.get_environment("NIV"))]:
		for cl in OS.get_environment("CL").split(","):
			var autre = "medecin" if cl != "medecin" else "ingenieur"; duo(cl, autre); for i in 2: c.niveaux_spe[i] = niv
			c.calculer_stats(); var r = []
			for quoi in ["arme", "talent", "maitre", "synergie"]:
				h.global_position = sol_.global_position + Vector3.UP * 0.1; h.velocity = Vector3.ZERO; var s = Sac.new(); var x = CollisionShape3D.new(); var k = CapsuleShape3D.new(); k.radius = 0.7; k.height = 2.0; x.shape = k; x.position.y = 1.0; s.add_child(x); s.collision_layer = 4; m.add_child(s); s.global_position = h.global_position + Vector3(0, 0, -2.2); s.add_to_group("cibles"); s.pv_max = 1e9; s.pv = 1e9; h.regarder(s.global_position); h.yaw_cam = 0.0; await att(0.3); s.total = 0.0
				match quoi:
					"arme":
						for i in 150: c.frapper(); await get_tree().physics_frame
					"talent": c.talents.call("_" + cl, c.talents.puissance(cl)); await att(5.0)
					"maitre": c.maitres.fougue = 1.0; c.maitres.lancer(); await att(3.2 if cl != "floriste" else 7.0)
					"synergie": m.synergies.cd = 0.0; m.synergies._en_cours = false; m.synergies.lancer(); await att(2.5)
				r.append(s.total); s.queue_free(); await att(0.2)
			if h.loup_garou_t > 0.0: h._fin_loup_garou()
			print("CHIFFRE niv %d %-13s arme/s %7.0f  talent %8.0f  maitre %8.0f  synergie %8.0f  pv %5.0f" % [c.niveau_heros(), cl, r[0] / (150.0 / 30.0), r[1], r[2], r[3], c.pv_max])
func cacher():
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false): n.visible = false

func touche_(code, bas := true):
	var e = InputEventKey.new(); e.physical_keycode = code; e.keycode = code; e.pressed = bas; Input.parse_input_event(e)
func regles():
	h.actif = true; m.interface.visible = true; m.menaces.actif = false; m.evenements._timer = 999.0; await att(0.3)
	# emotes
	var sort0 = c.magie_choisie if "magie_choisie" in c else null
	touche_(KEY_Y); await att(0.1); touche_(KEY_Y, false); v("Y ouvre la barre", m.emotes.ouverte)
	touche_(KEY_3); await att(0.1); touche_(KEY_3, false); v("3 joue la troisième emote (%s)" % m.emotes.active, m.emotes.active != "" and not m.emotes.ouverte); m.emotes.arreter()
	c.pv = c.pv_max * 0.5; m.emotes.lancer(4); await att(0.3); v("le seau ne soigne pas d'avance", c.pv < c.pv_max * 0.55); m.emotes.temps = m.emotes.duree; await att(0.2); var a1 = c.pv; v("il soigne une fois fini (%.2f)" % (c.pv / c.pv_max), c.pv >= c.pv_max * 0.64)
	m.emotes.lancer(4); await att(0.1); m.emotes.temps = m.emotes.duree; await att(0.2); v("pas deux fois de suite", c.pv < a1 + c.pv_max * 0.1); m.emotes.arreter()
	# fusion
	m.synergies.cd = 0.0; touche_(KEY_ALT); await att(0.05); touche_(KEY_F9); touche_(KEY_F9, false); touche_(KEY_ALT, false); await att(0.1); v("Alt+Tab ne lance pas la fusion", m.synergies.cd <= 0.0)
	touche_(KEY_ALT); await att(0.05); touche_(KEY_ALT, false); await att(0.1); v("Alt la lance", m.synergies.cd > 20.0); await att(1.8)
	# gains
	c.niveaux_spe = [5, 5]; var g5 = m.evenements.part(0.1); c.niveaux_spe = [40, 40]; v("les gains suivent le niveau (%d, %d)" % [g5, m.evenements.part(0.1)], m.evenements.part(0.1) > g5 * 5.0 and m.pantheon_rush.recompense() > 0.0); c.niveaux_spe = [5, 5]
	# FKC
	h.global_position = m.fkc._employe.global_position + Vector3(1.5, 0.5, 0); await att(0.2); v("on parle à l'employé (%s)" % m.fkc.invite(), m.fkc.invite() != "" and m.fkc.agir()); await att(2.7); print([Arene.dedans, m.en_bas, m.envers.occupe, h.actif, Danger.suspendu, m.fkc.etat, m.fkc.a_objet, get_tree().paused, h.global_position])
	v("Gérard arrive", m.fkc.etat == "boss" and is_instance_valid(m.fkc._boss)); c.invincible = true
	if is_instance_valid(m.fkc._boss): h.regarder(m.fkc._boss.global_position); await att(1.0)
	if is_instance_valid(m.fkc._boss): c.sorts.toucher(m.fkc._boss, 1e7, Vector3.FORWARD, m.fkc._boss.milieu())
	await att(1.5); v("battu une fois pour toutes (%s)" % m.fkc.etat, m.fkc.etat == "fini" and m.trame.vus.has("fkc"))
	# Panthéon
	Partie.dev = false; var P = m.pantheon_rush; h.global_position = P._autel.global_position + Vector3(2.5, 0.5, 0); await att(0.2); v("fermé hors ligne (%s)" % P.invite(), P.invite() != "" and P.agir() and (P._paradis == null or not P._paradis.actif))
	Partie.dev = true; h.global_position = P._autel.global_position + Vector3(2.5, 0.5, 0); await att(0.1); P.agir(); await att(0.4); v("le parcours commence", P._paradis.actif and h.global_position.y > 200.0)
	await att(0.8); v("on tient debout sur la dalle", h.is_on_floor()); v("on peut redescendre", P.invite() != "")
	var ga = P._paradis._gardes[0]; c._invuln = 0.0; c.invincible = false; h.global_position = ga.global_position + Vector3(0, 0.4, 6.0); var vu = false; var dore = 9.0
	for k in 240:
		await get_tree().physics_frame
		var pr = ga.presse(h)
		if not pr.is_empty(): vu = true; dore = minf(dore, pr[1])
		if vu and pr.is_empty(): break
	v("la fente du garde est annoncée jusqu'au contact (%.2f s)" % dore, vu and dore < 0.2 and ga.is_in_group("menace")); c.pv = c.pv_max; c.invincible = true
	P._paradis.arreter(); P.entrer_arene(); await att(2.5); var b = P._boss_courant
	v("le sol des attaques est celui de l'arène", is_equal_approx(Danger.sol(0.0, 0.0), 260.0) or absf(Danger.sol(0.0, 0.0) - P.ARENE_POS.y) < 0.5); v("le gardien reste dessus (%.1f)" % (b.global_position.y - P.ARENE_POS.y), absf(b.global_position.y - P.ARENE_POS.y) < 1.5)
	P._terminer(false); await att(0.7); v("retour en ville, sol rendu", is_nan(Danger.suspendu) and h.global_position.y < 200.0); Partie.dev = false
	# parures et tenues
	studio(); var rates = []
	for q in ["chene", "yeti", "kitsune", "hydre", "ver", "colosse", "meduse", "dragon", "ryu"]:
		var x = Boss.creer(q); x.forme = 5; m.add_child(x); x.global_position = sol_.global_position + Vector3(0, 0.3, -30); x.preparer(q, 10, h); x.monde = m.gen; x.magie = m.magie; await att(0.1)
		if x.get("_peau") == null and x.find_children("*", "Parure", true, false).is_empty() and not (x is BossChaine or x is BossHydre): rates.append(q)
		x.queue_free(); await att(0.05)
	v("chaque boss a sa cinquième forme %s" % str(rates), rates.is_empty())
	rates = []
	for cl in Specialites.LISTE.keys():
		h._skin_nom = "banane"; h.changer_classe(cl if ResourceLoader.exists("res://assets/heros/heros_%s.glb" % cl) else "aventurier"); await get_tree().physics_frame
		if h.squelette == null or h.squelette.find_bone("main_d") < 0: rates.append(cl)
	v("la tenue va à toutes les classes %s" % str(rates), rates.is_empty())
