extends "ligne.gd"
# la galerie des boss à deux : l'hôte lance, l'invité suit. QUI=reveil,yeti… ; les deux jeux doivent voir le même combat
var g: Galerie
func _ready():
	Partie.preparer_galerie()
	OS.set_environment("PART", "combat")
	Reseau.port = 24700 + hash(OS.get_environment("QUI")) % 200
	fil = Fil.new(); fil.name = "Fil"; get_tree().root.add_child.call_deferred(fil)
	var p = Reseau.port
	if OS.get_environment("ROLE") == "invite":
		Partie.galerie = false                 # il arrive de l'aventure
		process_mode = Node.PROCESS_MODE_ALWAYS; await get_tree().process_frame
		reparent(get_tree().root); get_tree().current_scene = null
		await invite(); print("== invité %d bons, %d faux" % [bon, faux]); get_tree().quit(); return
	Reseau.port = p; await _debut()
func _debut():
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args(): if a.begins_with("--dos="): dos = a.substr(6)
	Partie.graine = 1234; Partie.duo = ["magicien", "combattant"]; Partie.classe = "magicien"
	m = load("res://scenes/monde.tscn").instantiate(); add_child(m)
	c = m.combat; h = m.heros; g = m.galerie; m.herbe.visible = false; Qualite.o.difficulte = 1
	await att(0.5); await scenario(); get_tree().quit()
func qui(): return OS.get_environment("QUI").split(",")
func pret(): return not g.occupe and not m.envers.occupe and Arene.dedans != null
func suivre(b, l): # note chaque coup lancé
	var vu = -1
	while is_instance_valid(b) and not b.mort:
		if b is BossDuel and b.action != "" and b._sort.seed != vu: vu = b._sort.seed; l.append([b.action, vu])
		elif not b is BossDuel and b.get("action") != "" and (l.is_empty() or l[-1][0] != b.action): l.append([b.action, 0])
		await get_tree().process_frame
func scenario():
	Reseau.pseudo = "Hote"; Reseau.heberger("ip"); var pid = ouvrir_invite()
	v("un ami arrive dans la galerie", await jusque(func(): return Reseau.joueurs.size() == 2, 90.0))
	if Reseau.joueurs.size() < 2: OS.kill(pid); return
	var autre = Reseau.joueurs.keys().max(); await fil.lire("pret"); c.invincible = true
	v("seul lui se bat seul : pas de lui ici", not g.liste().has("lune"))
	for id in qui():
		var k = id + "_"
		g.combattre({"id": id, "niveau": 9, "phase": 0, "difficulte": 1})
		v(id + " : arrivé", await jusque(pret, 60.0)); var a = Arene.dedans
		v("tout le monde est là", await jusque(func(): return Reseau.salle.tous_la(), 60.0)); await fil.lire(k + "la"); v("on se voit", await jusque(func(): return Reseau.compagnons[autre].visible, 8.0))
		var b = a.boss; await att(0.6); v("personne ne commence tout seul", a.etat == "attente" and b.etat == "dort"); fil.dire(k + "va")
		v("l'invité sort du cercle : ça commence", await jusque(func(): return b.etat == "combat" and a.etat == "combat", 10.0))
		h.global_position += (a.centre() - h.global_position).slide(Vector3.UP).normalized() * 7.0
		var l = []; suivre(b, l); await att(12.0); fil.dire(k + "coups", l.duplicate())
		v("il attaque (%d coups)" % l.size(), l.size() >= 1 or not b is BossDuel)
		var pv = b.pv; fil.dire(k + "frappe"); v("les coups de l'invité comptent", await jusque(func(): return b.pv < pv, 12.0)); await fil.lire(k + "frappe_ok")
		if b is BossDuel:
			var ph = a._phase()
			if id == "reveil": b._casser(); await att(6.5)
			else: b.pv = b.pv_max * (0.79 if id == "soleil" else 0.83); b._voir_la_vie(); await att(4.0)
			v("nouvelle partie (%d)" % a._phase(), a._phase() == ph + 1); fil.dire(k + "phase", [a._phase(), b.pv / b.pv_max]); await fil.lire(k + "phase_ok")
		fil.dire(k + "tombe"); v("il tombe, on le sait", await jusque(func(): return Reseau.salle.terre.has(autre), 10.0))
		await att(1.0); v("le boss s'en prend à nous", b.joueur == h or b.action != ""); v("le combat continue", a.etat == "combat" and a.boss == b)
		v("il se relève", await jusque(func(): return not Reseau.salle.terre.has(autre), 14.0)); await fil.lire(k + "debout")
		var e = Reseau.salle.essai; fil.dire(k + "tous"); c._tomber()
		v("tous à terre : on reprend", await jusque(func(): return Reseau.salle.essai == e + 1, 16.0)); await att(0.6)
		v("à l'entrée, nouveau boss", a.etat == "attente" and is_instance_valid(a.boss) and a.boss != b and Reseau.salle.terre.is_empty() and not h.fige and h.global_position.distance_to(a.depart()) < 4.0)
		fil.dire(k + "repris", a._phase()); await fil.lire(k + "repris_ok"); h.global_position += (a.centre() - h.global_position).slide(Vector3.UP).normalized() * 7.0
		b = a.boss; v("on repart", await jusque(func(): return b.etat == "combat", 10.0)); await att(2.0)
		if id == qui()[-1]:
			fil.dire(k + "fin", "quitte"); g.quitter_le_combat()
		else:
			fil.dire(k + "fin", "gagne"); b.pv = 0.0; b.succomber()
		v("retour à la galerie", await jusque(func(): return g.ecran.visible and Arene.dedans == null, 20.0)); await fil.lire(k + "rentre"); g.fermer()
	fil.dire("fini"); await att(2.0); Reseau.quitter(); await att(1.0)
	for l in FileAccess.get_file_as_string(dossier.path_join("invite.log")).split("\n", false): if l.begins_with("OK") or l.begins_with("FAUX") or l.contains("ERROR") or l.begins_with("==") or l.contains("at: ") or l.begins_with("  "): print(l)
func invite():
	Reseau.pseudo = "Ami"; Partie.duo = ["athlete", "medecin"]; Partie.graine = 777
	Partie.ecrire({"duo": ["athlete", "medecin"], "graine": 777, "niveaux": [4, 3], "xp": [0, 0], "grilles": [], "maitrise": {}, "parchemins": [], "quetes": {"etat": {}, "suivi": -1, "pris": {}}})
	Reseau.rejoindre_ip("127.0.0.1")
	v("entré", await jusque(func(): return Reseau.monde != null and Reseau.joueurs.has(Reseau.moi) and Reseau.compagnons.size() == 1, 90.0))
	m = Reseau.monde; c = m.combat; h = m.heros; g = m.galerie; m.herbe.visible = false
	v("au niveau maximum, dans sa galerie", g != null and c.niveau_heros() == Specialites.NIVEAU_MAX * 2 - 1); v("ma partie n'a pas bougé", int(Partie.lire().niveaux[0]) == 4)
	c.invincible = true; fil.dire("pret")
	for id in qui():
		var k = id + "_"
		v(id + " : on y est emmené", await jusque(pret, 60.0)); var a = Arene.dedans; var b = a.boss
		v("même boss, même numéro", b.niveau == 9 and b.get_meta("numero", 0) == Salle.NUMERO + Reseau.salle.essai and not Reseau.dirige(b)); fil.dire(k + "la")
		await fil.lire(k + "va"); h.global_position += (a.centre() - h.global_position).slide(Vector3.UP).normalized() * 6.0 + Vector3(2, 0, 0)
		v("ça commence", await jusque(func(): return b.etat == "combat" and a.etat == "combat", 10.0))
		var l = []; suivre(b, l); var lui = await fil.lire(k + "coups"); await att(0.6)
		if b is BossDuel: v("les mêmes coups, au même hasard (%d / %d)" % [lui.filter(func(x): return l.has(x)).size(), lui.size()], lui.size() > 0 and lui.all(func(x): return l.has(x)))
		else: v("il bouge et attaque ici aussi (%d / %d)" % [l.size(), lui.size()], l.size() >= lui.size() - 1)
		await fil.lire(k + "frappe"); var pv = b.pv
		for i in 40:
			if b.pv < pv: break
			b.subir(400.0, Vector3.ZERO, b.milieu()); await att(0.2)
		v("sa vie suit", b.pv < pv); fil.dire(k + "frappe_ok")
		if b is BossDuel:
			var ph = await fil.lire(k + "phase"); v("même partie (%d)" % a._phase(), await jusque(func(): return a._phase() == ph[0], 5.0)); v("même vie", absf(b.pv / b.pv_max - ph[1]) < 0.03); fil.dire(k + "phase_ok")
		await fil.lire(k + "tombe"); c._tomber(); await att(5.0); v("à terre, on attend à l'entrée", Reseau.salle._attend and h.fige and h.global_position.distance_to(a.depart()) < 4.0 and a.boss == b)
		v("debout", await jusque(func(): return not Reseau.salle._attend and not h.fige and c.pv > 1.0, 12.0)); fil.dire(k + "debout")
		await fil.lire(k + "tous"); c._tomber(); var ph2 = await fil.lire(k + "repris"); await att(0.3)
		v("on reprend ensemble, partie %d" % a._phase(), a.boss != b and a._phase() == ph2 and a.boss.get_meta("numero", 0) == Salle.NUMERO + Reseau.salle.essai and not h.fige); fil.dire(k + "repris_ok")
		await fil.lire(k + "fin"); v("retour à la galerie", await jusque(func(): return Arene.dedans == null and g.ecran.visible, 20.0)); g.fermer(); fil.dire(k + "rentre")
	await fil.lire("fini"); c.sauver(); v("ma partie est intacte", int(Partie.lire().niveaux[0]) == 4 and int(Partie.lire().graine) == 777); Reseau.quitter(); await att(0.3)
