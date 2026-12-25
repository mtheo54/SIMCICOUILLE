extends "ligne.gd"
# combats entre joueurs, avec de vrais jeux ouverts en même temps. PART=duel | equipes (JOUEURS=n, 8 au plus) | assaut ; ROLE=hote
var nb := 2; var num := 0
func _ready():
	nb = maxi(int(OS.get_environment("JOUEURS")), 2); num = int(OS.get_environment("NUM"))
	super()
	Reseau.port = 24620 + ["duel", "equipes", "assaut"].find(OS.get_environment("PART"))
func ouvrir(k):
	dossier = OS.get_environment("APPDATA") if dossier == "" else dossier; var d2 = dossier.path_join("invite%d" % k); DirAccess.make_dir_recursive_absolute(d2)
	OS.set_environment("APPDATA", d2); OS.set_environment("ROLE", "invite"); OS.set_environment("NUM", str(k))
	var a = ["--path", ProjectSettings.globalize_path("res://"), "--log-file", dossier.path_join("invite%d.log" % k), "res://tools/essais/lice.tscn", "--", "--dos=" + dos]
	if DisplayServer.get_name() == "headless": a.insert(0, "--headless")
	else: a = ["--resolution", "960x540", "--position", "-960,%d" % (40 + 520 * (k - 1))] + a
	var pid = OS.create_process(OS.get_executable_path(), a); OS.set_environment("APPDATA", dossier); OS.set_environment("ROLE", "hote"); return pid
func du(): return Reseau.duel
func viser(id): return du().lice.rivaux.get(id)
func dedans(): return await jusque(func(): return du().etat == "decompte", 45.0)
## Frapper le premier adversaire debout avec l'arme, collé à lui
func attaquer():
	var l = du().lice; if l == null or not bool(du().vies.get(Reseau.moi, false)): return
	for id in l.rivaux:
		var q = l.rivaux[id]
		if is_instance_valid(q) and not q.mort:
			var d = (h.global_position - q.global_position).slide(Vector3.UP); d = d.normalized() if d.length() > 0.1 else Vector3.BACK
			h.global_position = q.global_position + d * (1.6 if id else 2.2) + Vector3.UP * 0.1; h.velocity = Vector3.ZERO; c.vise_force = q.milieu() if id else q.global_position + Vector3.UP * 1.2; h.yaw_cam = atan2(d.x, d.z); c.frapper(); return
func tester_retour(p0): v("de retour là où l'on était", await jusque(func(): return Arene.dedans == null and not m.envers.occupe and Reseau.ma_zone == 0, 25.0)); await att(0.4); v("à sa place (%.1f m), en vie" % h.global_position.distance_to(p0), h.global_position.distance_to(p0) < 4.0 and c.pv == c.pv_max and not h.fige and h.actif); v("la caméra est la nôtre", h.cam.current)
# ---------------------------------------------------------------- hôte
func scenario():
	m.repaires.set_physics_process(false); m.repaires.set_process(false); Reseau.pseudo = "Hote"; m.menaces.actif = false; c.duo = ["combattant", "samourai"]; c.niveaux_spe = [9, 9]; c.calculer_stats(true); c.recompiler()
	Reseau.clans.fonder("LES VEILLEURS", "epee", 5); Reseau.heberger("ip"); var pids = []
	for k in range(1, nb): pids.append(ouvrir(k))
	v("%d joueurs dans la partie" % nb, await jusque(func(): return Reseau.joueurs.size() == nb, 150.0))
	if Reseau.joueurs.size() < nb: for x in pids: OS.kill(x); return
	for k in range(1, nb): await fil.lire("pret%d" % k, 60.0)
	place(); await att(0.5); var p0 = h.global_position; var autre = Reseau.joueurs.keys().max()
	await call("h_" + OS.get_environment("PART"), p0, autre)
	fil.dire("fin"); await jusque(func(): return Reseau.joueurs.size() == 1, 15.0); v("tout le monde est parti proprement", Reseau.joueurs.size() == 1); Reseau.quitter(); await att(1.0)
	for k in range(1, nb): for l in FileAccess.get_file_as_string(dossier.path_join("invite%d.log" % k)).split("\n", false): if not l.contains("leaked") and not l.contains("string_name") and not l.contains("Unreferenced"): print(l)
	print("bilan ", bon, " bons, ", faux, " faux")
func h_duel(p0, autre):
	v("seul contre personne : refusé", du().proposer({"mode": "duel", "egal": true, "manches": 1, "contre": 99}) != "" and du().proposer({"mode": "clans", "egal": true, "manches": 1, "contre": ""}) != "")
	v("défi lancé", du().proposer({"mode": "duel", "egal": true, "manches": 1, "contre": autre}) == ""); fil.dire("defi"); await fil.lire("non"); v("refusé par l'autre, on est libre", await jusque(func(): return du().etat == "")); await att(0.3)
	du().proposer({"mode": "duel", "egal": true, "manches": 2, "contre": autre}); fil.dire("defi2"); v("dans la lice", await dedans()); v("arène et zone", Arene.dedans is Lice and Reseau.ma_zone == Reseau.LICE and m.interface.visible)
	v("face à face (%.0f m)" % h.global_position.distance_to(Reseau.compagnons[autre].global_position), h.global_position.distance_to(Reseau.compagnons[autre].global_position) > 20.0 and h.fige); fil.dire("place")
	v("le combat part", await jusque(func(): return du().etat == "combat", 6.0) and not h.fige); if OS.has_environment("IMAGES"): await att(0.5); await photo("lice_duel")
	# un coup : la vie baisse chez lui, et on la voit baisser
	await att(0.6); c.sans_repos = true; var q = viser(autre); v("il est visé", is_instance_valid(q) and not q.mort)
	for k in 5: attaquer(); await att(0.4)
	v("mes coups lui prennent de la vie (%.2f)" % du().part_de(autre), await jusque(func(): return du().part_de(autre) < 0.97, 3.0))
	fil.dire("pare"); await fil.lire("pret_pare"); var n0 = du().part_de(autre)
	for k in 8: attaquer(); await att(0.25)
	var pn = await fil.lire("parades"); v("il pare (%d)" % pn, pn > 0); fil.dire("reprend")
	var t0 = Time.get_ticks_msec()
	while du().etat == "combat" and Time.get_ticks_msec() - t0 < 70000: attaquer(); await att(0.12)
	v("première manche gagnée en %.0f s %s" % [(Time.get_ticks_msec() - t0) / 1000.0, du().scores], du().scores == [1, 0]); if OS.has_environment("IMAGES"): await photo("lice_manche")
	v("la deuxième commence", await jusque(func(): return du().etat == "combat" and du().manche == 2, 12.0)); v("vie pleine, à sa place", c.pv == c.pv_max and c.repos.is_empty())
	c.sans_repos = false; fil.dire("a_toi"); v("je tombe", await jusque(func(): return not bool(du().vies.get(Reseau.moi, true)) or du().etat != "combat", 70.0)); v("un partout %s" % [du().scores], await jusque(func(): return du().scores == [1, 1], 4.0))
	v("la troisième", await jusque(func(): return du().etat == "combat" and du().manche == 3, 12.0)); c.sans_repos = true; t0 = Time.get_ticks_msec()
	while du().etat == "combat" and Time.get_ticks_msec() - t0 < 70000: attaquer(); await att(0.12)
	v("victoire", await jusque(func(): return du().etat == "fin" and du().gagnant == 0, 8.0)); if OS.has_environment("IMAGES"): await photo("lice_fin")
	await tester_retour(p0); v("un combat gagné au compteur", Reseau.clans.duels == [1, 0]); c.sans_repos = false
	# il s'en va en plein combat
	await fil.lire("rentre", 30.0); du().proposer({"mode": "duel", "egal": false, "manches": 1, "contre": autre}); fil.dire("defi3"); await dedans(); await jusque(func(): return du().etat == "combat", 8.0); fil.dire("abandonne"); v("il abandonne : gagné", await jusque(func(): return du().etat == "fin" and du().gagnant == 0, 8.0)); await tester_retour(p0)
func h_equipes(p0, _autre):
	v("défi à tous", du().proposer({"mode": "equipes", "egal": true, "manches": 1, "contre": 0}) == ""); fil.dire("defi"); v("tous dans la lice, %d contre %d" % [nb - nb / 2, nb / 2], await dedans()); var e = du().cfg.equipes; print("  équipes ", e)
	v("équipes égales", absi(e[0].size() - e[1].size()) <= 1 and e[0].size() + e[1].size() == nb); await jusque(func(): return du().etat == "combat", 8.0); await att(0.5); if OS.has_environment("IMAGES"): await photo("lice_equipes")
	v("autant d'adversaires que prévu", du().lice.rivaux.size() == e[1 - du().nous()].size()); var t0 = Time.get_ticks_msec(); var im = 0
	while du().etat == "combat" and Time.get_ticks_msec() - t0 < 125000: attaquer(); await att(0.15)
	v("quelqu'un gagne %s en %.0f s" % [du().scores, (Time.get_ticks_msec() - t0) / 1000.0], du().scores.max() == 1); fil.dire("scores", du().scores.duplicate()); await tester_retour(p0)
func h_assaut(p0, autre):
	await fil.lire("camp"); v("le camp de l'autre clan existe ici", Reseau.clans.plante("LES RENARDS") and Reseau.clans.camp("LES RENARDS").batis.size() == 3); v("défi lancé", du().proposer({"mode": "assaut", "egal": true, "manches": 1, "contre": "LES RENARDS"}) == ""); fil.dire("defi"); v("dans la lice", await dedans())
	var l = du().lice; v("le camp est rebâti, sa tour aussi", l._tours.size() == 1); v("la bannière et son défenseur", l.rivaux.size() == 2 and l.rivaux.has(0)); await jusque(func(): return du().etat == "combat", 8.0); if OS.has_environment("IMAGES"): await photo("lice_assaut"); await att(0.2)
	# les tours tirent
	h.global_position = l.centre() + Lice.CAMP + Vector3(8, 0.3, 14); var tire = false; c.invincible = true
	for k in 90:
		await att(0.05); tire = tire or get_tree().get_nodes_in_group("menace").any(func(x): return x is Danger.Tir)
	v("la tour tire", tire); if OS.has_environment("IMAGES"): await photo("lice_tour")
	c.invincible = false; c._invuln = 0.0; c.subir(1e6, Vector3.ZERO); await att(0.3); v("à terre", not du().vies[Reseau.moi] and c.pv <= 0.0); await att(2.6); v("au balcon", h.global_position.distance_to(l.centre() + l._gradin) < 14.0); if OS.has_environment("IMAGES"): await photo("lice_balcon")
	v("on revient se battre", await jusque(func(): return bool(du().vies[Reseau.moi]) and c.pv == c.pv_max, 9.0)); c.sans_repos = true; c.invincible = true; var b = l.rivaux[0]; var t0 = Time.get_ticks_msec(); l.rivaux[autre].queue_free(); l.rivaux.erase(autre)
	while du().etat == "combat" and Time.get_ticks_msec() - t0 < 150000: attaquer(); await att(0.12)
	v("la bannière tombe en %.0f s" % ((Time.get_ticks_msec() - t0) / 1000.0), du().scores == [1, 0]); c.invincible = false; await jusque(func(): return du().etat == "fin", 8.0); v("gloire du clan", await jusque(func(): return int(Reseau.clans.camp("LES VEILLEURS").get("gloire", 0)) == 6, 4.0)); await tester_retour(p0); v("son vrai camp n'a rien", Reseau.clans.camp("LES RENARDS").batis.size() == 3)
# ---------------------------------------------------------------- invités
func invite():
	Reseau.pseudo = "Ami%d" % num; var duo = [["combattant", "athlete"], ["policier", "medecin"], ["samourai", "ingenieur"], ["pilote", "batisseur"], ["artiste", "survivaliste"], ["scientifique", "entrepreneur"], ["hors_la_loi", "combattant"]][num - 1]
	Partie.duo = duo; Partie.graine = 777; Partie.ecrire({"duo": duo, "graine": 777, "niveaux": [2 + num, 3], "xp": [0, 0], "grilles": [], "maitrise": {}, "parchemins": [], "quetes": {"etat": {}, "suivi": -1, "pris": {}}, "clan": {"nom": "LES RENARDS", "blason": "flamme", "teinte": 0}})
	await att(0.5 * num); Reseau.rejoindre_ip("127.0.0.1"); v("%d entré" % num, await jusque(func(): return Reseau.monde != null and Reseau.joueurs.has(Reseau.moi) and Reseau.compagnons.size() >= 1, 120.0))
	m = Reseau.monde; c = m.combat; h = m.heros; m.herbe.visible = false; await jusque(func(): return Reseau.joueurs.size() == nb, 90.0); await att(0.3 * num); v("mon clan suit", Reseau.clans.mien.nom == "LES RENARDS" and Reseau.clans.membres("LES RENARDS").size() == nb - 1); var p0 = h.global_position
	fil.dire("pret%d" % num); await call("i_" + OS.get_environment("PART"), p0); await fil.lire("fin", 60.0); Reseau.quitter(); await att(0.3)
func i_duel(p0):
	await fil.lire("defi"); await att(0.3); v("défi reçu : %s" % du().invite(), du().etat == "appel" and m.interface.invite.contains("RELEVER")); du().refuser(); v("refusé", du().etat == ""); fil.dire("non"); await fil.lire("defi2"); await att(0.3); v("agir l'accepte", du().agir()); v("dans la lice", await dedans()); await fil.lire("place"); await jusque(func(): return du().etat == "combat", 8.0); c.sans_repos = true
	await fil.lire("pare", 40.0); c.pv = c.pv_max; var n0 = c.parades_nettes; fil.dire("pret_pare"); var t = 0.0
	while t < 2.2: c.parade = false; c._parade_repos = 0.0; c._etourdi = 0.0; c.parer(); await att(0.2); t += 0.2
	c.parade = false; fil.dire("parades", c.parades_nettes - n0); await fil.lire("reprend"); v("je perds", await jusque(func(): return du().scores == [1, 0], 80.0)); await jusque(func(): return du().etat == "combat" and du().manche == 2, 12.0); await fil.lire("a_toi"); var t0 = Time.get_ticks_msec()
	while du().etat == "combat" and Time.get_ticks_msec() - t0 < 70000: attaquer(); await att(0.12)
	v("je gagne à mon tour", await jusque(func(): return du().scores == [1, 1], 4.0)); v("défaite à la fin", await jusque(func(): return du().etat == "fin" and du().gagnant == 0, 100.0)); await tester_retour(p0); v("un combat perdu", Reseau.clans.duels == [0, 1]); fil.dire("rentre")
	await fil.lire("defi3"); await att(0.3); du().accepter(); await dedans(); await fil.lire("abandonne"); du().abandonner(); await tester_retour(p0)
func i_equipes(p0):
	await fil.lire("defi"); await att(0.3); v("%d accepte" % num, du().agir()); v("%d dans la lice" % num, await dedans()); c.sans_repos = true; await jusque(func(): return du().etat == "combat", 8.0); var t0 = Time.get_ticks_msec()
	while du().etat == "combat" and Time.get_ticks_msec() - t0 < 125000: attaquer(); await att(0.15)
	var s = await fil.lire("scores", 60.0); v("%d : même score %s" % [num, s], await jusque(func(): return du().scores == s or du().etat == "", 4.0)); await tester_retour(p0)
func i_assaut(p0):
	var k = Reseau.clans; var ok = false
	for r in range(130, 600, 14):
		for a in 24:
			var z = Vector2.from_angle(a * TAU / 24.0) * r
			if k.refus_camp(z, "LES RENARDS") == "":
				var c2 = {"p": [z.x, z.y], "batis": [], "gloire": 0}
				if [["tour", 10.0, 0.0, 0.0], ["rempart", 0.0, 14.0, 0.0], ["maison", -12.0, 0.0, 0.0]].all(func(b): return k.refus_bati(c2, b) == ""): k.demander("planter", [z.x, z.y]); ok = true; break
		if ok: break
	v("l'invité plante son camp chez l'hôte", ok and await jusque(func(): return k.plante("LES RENARDS")))
	for b in [["tour", 10.0, 0.0, 0.0], ["rempart", 0.0, 14.0, 0.0], ["maison", -12.0, 0.0, 0.0]]: k.demander("batir", b)
	v("et le bâtit", await jusque(func(): return k.camp("LES RENARDS").batis.size() == 3)); fil.dire("camp"); await fil.lire("defi"); await att(0.3); du().agir(); v("dans la lice", await dedans()); v("je défends", du().nous() == 1 and du().lice.rivaux.size() == 1); v("la bannière est tombée ici aussi", await jusque(func(): return du().scores == [1, 0], 200.0)); await tester_retour(p0)
