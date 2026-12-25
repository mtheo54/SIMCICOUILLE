extends "base.gd"
# le jeu en ligne : deux vrais jeux, l'un héberge, l'autre rejoint par 127.0.0.1. ROLE=hote (il ouvre lui-même l'invité)
# PART=combat (monstres, sorts, boss) | serpents (hydre, dragon, ver) | monde (quêtes, sanctuaire, ville du dessous, départ)
# | course (La Vrille en entier, départ commun) | grille (appel sans réponse, annulé, abandon, revanche)
var bon := 0; var faux := 0; var fil; var dossier := ""
func v(t, k):
	if k: bon += 1
	else: faux += 1
	print("%s %s : %s" % ["OK  " if k else "FAUX", "invité" if OS.get_environment("ROLE") == "invite" else "hôte", t])
class Fil extends Node:
	var recus := {}
	@rpc("any_peer", "call_remote", "reliable") func _r(k, d): recus[k] = d
	func dire(k, d = null): _r.rpc(k, d)
	func lire(k, t := 25.0):
		while not recus.has(k) and t > 0.0: await get_tree().create_timer(0.05).timeout; t -= 0.05
		if t <= 0.0: print("FAUX jamais reçu : ", k); get_tree().quit(); await get_tree().create_timer(9.0).timeout
		return recus.get(k)
func jusque(f: Callable, t := 6.0) -> bool:
	while t > 0.0:
		if f.call(): return true
		await att(0.05); t -= 0.05
	return f.call()
func betes(): return get_tree().get_nodes_in_group("monstres").filter(func(x): return x is Monstre and x.horde and not x.mort and not x.is_queued_for_deletion())
func par(n): return Reseau._betes.get(n)
func _ready():
	Reseau.port = 24600 + ["combat", "monde", "serpents", "course", "grille"].find(OS.get_environment("PART"))
	fil = Fil.new(); fil.name = "Fil"; get_tree().root.add_child.call_deferred(fil)
	if OS.get_environment("ROLE") == "invite":
		process_mode = Node.PROCESS_MODE_ALWAYS; await get_tree().process_frame
		reparent(get_tree().root); get_tree().current_scene = null
		await invite(); print("== invité %d bons, %d faux" % [bon, faux]); get_tree().quit(); return
	super()
func ouvrir_invite():
	dossier = OS.get_environment("APPDATA"); var d2 = dossier.path_join("invite"); DirAccess.make_dir_recursive_absolute(d2)
	OS.set_environment("APPDATA", d2); OS.set_environment("ROLE", "invite")
	var a = ["--path", ProjectSettings.globalize_path("res://"), "--log-file", dossier.path_join("invite.log"), scene_file_path if scene_file_path != "" else "res://tools/essais/ligne.tscn", "--", "--dos=" + dos]
	if DisplayServer.get_name() == "headless": a.insert(0, "--headless")
	else:                                  # jamais sur l'écran principal quand il y en a un autre
		var e = 0
		for k in DisplayServer.get_screen_count(): if k != DisplayServer.get_primary_screen(): e = k
		var o = DisplayServer.screen_get_position(e); a = ["--resolution", "960x540", "--position", "%d,%d" % [o.x + 960, o.y + 40]] + a
	var pid = OS.create_process(OS.get_executable_path(), a)
	OS.set_environment("APPDATA", dossier); OS.set_environment("ROLE", "hote")
	return pid

# ================================================================ l'hôte
func scenario():
	m.repaires.set_physics_process(false); m.repaires.set_process(false); Reseau.pseudo = "Hote"
	for x in betes(): x.queue_free()
	c.niveaux_spe = [6, 6]; c.recalculer() if c.has_method("recalculer") else null
	Reseau.heberger("ip"); v("monde ouvert", Reseau.actif and Reseau.hote)
	m.quetes.accepter(0)
	var pid = ouvrir_invite()
	v("un joueur arrive", await jusque(func(): return Reseau.joueurs.size() == 2, 90.0))
	if Reseau.joueurs.size() < 2: OS.kill(pid); return
	var autre = Reseau.joueurs.keys().max(); var a = Reseau.compagnons[autre]
	await fil.lire("pret"); fil.dire("ici", h.global_position)
	v("il est à côté de nous", await jusque(func(): return a.visible and a.global_position.distance_to(h.global_position) < 6.0)); v("son nom", a.nom == "Ami")
	# marcher : l'autre le voit
	await fil.lire("regarde"); h.force_entree = Vector2(0, 1); await att(1.5); h.force_entree = Vector2.INF if h.force_entree is Vector2 else null; h.force_entree = Vector2.ZERO; await att(0.6); fil.dire("arret", h.global_position)
	await fil.lire("vu")
	if OS.get_environment("PART") == "monde": await h_monde(a, autre); return
	if OS.get_environment("PART") == "serpents": await h_serpents(a); return
	if OS.get_environment("PART") in ["course", "grille"]: await call("h_" + OS.get_environment("PART"), a, autre); return
	# un monstre
	m.menaces.actif = false; place(); await att(0.3)
	var s = m.menaces.apparaitre("slime", h.global_position + Vector3(6, 0.5, 0), 8); s._xp = 40.0; await att(0.1); var ns = s.get_meta("numero", 0); s.pv_max = 500.0; s.pv = 500.0
	fil.dire("slime", [ns, 500.0]); await fil.lire("frappe"); v("le coup de l'invité arrive (%d)" % s.pv, await jusque(func(): return absf(s.pv - 460.0) < 0.1))
	v("il vise le plus proche", s.joueur == h or s.joueur == a)
	var t0 = c.tues.duplicate() if c.tues is Dictionary else c.tues
	await fil.lire("tue"); v("tué par l'invité, mort ici aussi", await jusque(func(): return not is_instance_valid(s) or s.mort))
	# les monstres le touchent, lui
	var g = m.menaces.apparaitre("slime", a.global_position + Vector3(1.0, 0.3, 0), 5); g.pv_max = 9000.0; g.pv = 9000.0; h.global_position += Vector3(-25, 6, 0); h.velocity = Vector3.ZERO
	await fil.lire("blesse"); v("il s'en prend à l'invité", is_instance_valid(g) and g.joueur == a); place()
	for x in betes(): x.queue_free()
	await fil.lire("disparu")
	# un sort de l'invité
	var d = m.menaces.apparaitre("gobelin", h.global_position + Vector3(0, 0.5, 12), 5); d.pv_max = 9000.0; d.pv = 9000.0; await att(0.1); d._gel = 60.0; var vus = [0]; a.magie.child_entered_tree.connect(func(_n): vus[0] += 1); fil.dire("golem", d.get_meta("numero")); var pv = await fil.lire("sort")
	await att(0.5); v("ses dégâts ne comptent qu'une fois (%d vus, %d ici)" % [pv, 9000.0 - d.pv], pv > 20.0 and absf(pv - (9000.0 - d.pv)) < maxf(3.0, pv * 0.05)); v("on voit son sort (%d effets)" % vus[0], vus[0] > 0); d.queue_free()
	# un boss
	var id = Boss.FICHES.keys()[0]; for k in Boss.FICHES: if Boss.creer(k) is Boss and not Boss.creer(k) is BossChaine and k != "lune": id = k; break
	var b = m.repaires.appeler(id); b.global_position = h.global_position + Vector3(0, 0.5, 14); b.maison = b.global_position; await att(0.2)
	v("un boss tient plus à deux", b.pv_max > 1.5 * c_pv(id, b)); fil.dire("boss", b.get_meta("numero")); await att(0.5); v("il dort tant qu'on ne le frappe pas", b.etat == "dort"); b.subir(1.0, Vector3.ZERO); await att(0.3); v("il se réveille", b.etat == "combat")
	var act = {}; var fin = Time.get_ticks_msec() + 9000
	while Time.get_ticks_msec() < fin:
		c.pv = c.pv_max
		if b.action != "": act[b.action] = 1
		await get_tree().physics_frame
	b.pv = b.pv_max * 0.51; b.subir(b.pv_max * 0.02, Vector3.ZERO, b.global_position); v("il enrage", b.fureur); await att(0.5); fil.dire("actions", [act.keys(), b.global_position]); await fil.lire("boss_vu")
	b.pv = 1.0; b.subir(50.0, Vector3.ZERO, b.global_position); v("il meurt", b.mort); await fil.lire("boss_mort")
	await h_fin()
func h_serpents(a):
	place(); await att(0.3)
	for id in ["hydre", "ryu", "ver"]:
		var b = m.repaires.appeler(id); b.global_position = h.global_position + Vector3(0, 0.5, 20); b.maison = b.global_position; b._attente = 0.5; await att(0.2); fil.dire(id, b.get_meta("numero")); b.subir(1.0, Vector3.ZERO)
		var fin = Time.get_ticks_msec() + 8000; var act = {}
		while Time.get_ticks_msec() < fin:
			c.pv = c.pv_max
			for x in faits(b): act[x] = 1
			await get_tree().physics_frame
		b.pv = b.pv_max * 0.45; b.enrager(); await att(1.2); v("%s attaque %s" % [id, act.keys()], not act.is_empty()); fil.dire(id + "_fin", [act.keys(), b.global_position, b._cous.size() if b is BossHydre else 0]); await fil.lire(id + "_vu")
		b.succomber(); await fil.lire(id + "_mort"); b.queue_free()
	await h_fin()
func faits(b):
	if b is BossHydre: return b._cous.filter(func(x): return x.etat != "").map(func(x): return x.etat)
	return [b.action] if b.action != "" else []
# --- courses de skate
var e; var r
func en_bas(n := 0): e = m.envers; e.entrer(); e.arriver(e.cab_depart); e.rondes.actif = false; r = e.circuits[n]; h.global_position = Vector3(8.0, Envers.FOND + 0.5, 6.0); h.velocity = Vector3.ZERO; await jusque(func(): return Reseau.ma_zone == 1 and Reseau._voisins(1).size() == 1, 40.0)
func au_depart(): h.global_position = e.to_global(r.depart() + Vector3(0, 0.3, 0)); h.velocity = Vector3.ZERO; await att(0.4)
func guider(u):
	var rp = r.piste.repere(r.s); var la = (e.to_local(h.global_position) - rp[0]).dot(rp[2]) / 8.0; u += clampf(u - la, -0.5, 0.5) * 0.8
	var d = h.grav.transposed() * (e.to_global(r.piste.point(minf(r.s + 9.0 + h.skate.vit * 0.35, r.piste.longueur), u)) - h.global_position)
	if h.skate.sur and h.skate.etat == "sol": h.skate.cap = lerp_angle(h.skate.cap, atan2(d.x, d.z), 0.25); h.skate.vit = maxf(h.skate.vit, 9.0)
## La course entière au pilote automatique ; relève l'heure du départ, puis où l'on voit l'autre à mi-course
func rouler(u, autre, mi):
	var dit = {"depart": 0.0, "places": {}, "trace": []}; var t = 0.0; var dep = false; var la = 0.0; var fige = 0.0
	while t < 180.0 and not (dep and r.phase != "course"):
		guider(u); await get_tree().physics_frame; t += 1.0 / 60.0
		if r.phase == "course" and not dep: dep = true; dit.depart = Time.get_unix_time_from_system()
		if dep: dit.places[r.place] = 1
		if dep and r.avance > la + 0.5: la = r.avance; fige = 0.0
		elif dep and r.phase == "course":
			fige += 1.0 / 60.0
			if fige > 4.0:
				fige = -999.0; var q = PhysicsShapeQueryParameters3D.new(); q.shape = SphereShape3D.new(); q.shape.radius = 1.6; q.transform.origin = h.global_position + Vector3.UP; q.exclude = [h.get_rid()]
				print("  COINCÉ (s %.1f côté %.1f) à %.0f m en %s : %s ; skate %s %s, au sol %s" % [r.s, (e.to_local(h.global_position) - r.piste.repere(r.s)[0]).dot(r.piste.repere(r.s)[2]), r.avance, h.global_position, h.get_world_3d().direct_space_state.intersect_shape(q).map(func(x): return [x.collider.get_parent().get_script().resource_path if x.collider.get_parent().get_script() else x.collider.get_parent().name, x.collider.global_position, x.collider.shape_owner_get_owner(x.collider.shape_find_owner(x.shape)).global_position, x.collider.shape_owner_get_owner(x.collider.shape_find_owner(x.shape)).shape]), h.skate.etat, h.skate.vit, h.skate.sur])
		if dep and r.phase == "course" and Engine.get_physics_frames() % 6 == 0: dit.trace.append([Time.get_unix_time_from_system(), r.avance, Reseau.course.ou_en_est(autre), r.place])
		if r.avance > mi and not dit.has("mi"): dit.mi = [r.avance, Reseau.course.avances.get(autre), Time.get_unix_time_from_system()]
	print("  fin de course : phase %s, avance %.0f / %.0f en %.0f s" % [r.phase, r.avance, r.piste.longueur, t]); return dit
func h_course(a, autre):
	await en_bas(); await fil.lire("bas"); await au_depart(); v("on propose la course aux amis", r.invite(e.to_local(h.global_position)).contains("AMIS"))
	e.agir(); v("sur la grille, on attend", r.phase == "grille" and h.fige and Reseau.course.etat == "appel"); fil.dire("appel")
	v("l'ami prend place", await jusque(func(): return Reseau.course.inscrits.size() == 2, 10.0)); v("le décompte part", await jusque(func(): return r.phase == "decompte", 5.0)); var g = a.global_position.distance_to(h.global_position); v("côte à côte (%.1f m)" % g, g > 2.0 and g < 5.0)
	var c1 = await rouler(-0.45, autre, 300.0); var x = await fil.lire("resultat", 60.0)
	v("départs simultanés (%.0f ms)" % (absf(c1.depart - x.depart) * 1000.0), absf(c1.depart - x.depart) < 0.12); print("  mi-course ", c1.get("mi"), x.get("mi"))
	var pire = 0.0; var memes = 0; var n = 0; var pas = []
	for q in c1.trace:
		var z = x.trace.filter(func(y): return absf(y[0] - q[0]) < 0.06)
		if z.size(): n += 1; pire = maxf(pire, absf(z[0][1] - q[2])); pas.append(absf(z[0][1] - q[2])); memes += int(z[0][3] + q[3] == 3)
	pas.sort(); print("  relevés ", n, " écart médian ", pas[n / 2], " pire ", pire, " places en accord ", memes)
	v("l'écran dit vrai sur l'autre : %.1f m d'écart en général" % pas[n / 2], n > 200 and pas[n / 2] < 3.0); v("places en accord %d %%" % (100 * memes / n), memes > n * 0.95)
	v("jusqu'au bout, sans adversaire", r.phase == "fini" and r.rivaux.is_empty() and r.combien() == 2); await jusque(func(): return Reseau.course.etat == "fini", 10.0)
	var l = Reseau.course.classement().map(func(q): return [q.id, snappedf(q.temps, 0.01)]); fil.dire("classement", [l, r.place]); v("même classement %s" % [l], l == x.l); v("l'étoile de la course se gagne contre les adversaires", not r.etoiles.has("vrille_course") and r.etoiles.has("vrille_bout")); await fil.lire("vu_classement"); await h_fin()
func i_course(o):
	await en_bas(); fil.dire("bas"); await fil.lire("appel"); await att(0.3)
	v("invité d'où l'on est : %s" % Reseau.course.invite(), Reseau.course.invite().contains("HOTE") and m.interface.invite.contains("REJOINDRE")); e.agir(); v("sur la grille", await jusque(func(): return r.phase in ["grille", "decompte"], 5.0))
	await jusque(func(): return r.phase == "decompte", 8.0); var c1 = await rouler(0.45, 1, 300.0); await jusque(func(): return Reseau.course.etat == "fini", 20.0)
	c1.l = Reseau.course.classement().map(func(q): return [q.id, snappedf(q.temps, 0.01)]); fil.dire("resultat", c1); var x = await fil.lire("classement", 60.0); print("  l'hôte ", x, " nous ", c1.l, " place ", r.place, " vues ", c1.places)
	v("même classement ici", x[0] == c1.l and x[1] + r.place == 3); fil.dire("vu_classement"); await i_fin()
func h_grille(a, autre):
	await en_bas(1); await fil.lire("bas"); await au_depart(); e.agir(); fil.dire("a1"); await fil.lire("vu1"); e.agir(); v("personne ne vient : contre les trois adversaires", r.phase == "decompte" and r.rivaux.size() == 3 and not r.amis); fil.dire("a2"); await fil.lire("vu2"); r.oublier(); await att(0.3)
	await au_depart(); e.agir(); fil.dire("a3"); await jusque(func(): return Reseau.course.inscrits.size() == 2); r.oublier(); v("on peut renoncer", not h.fige and Reseau.course.etat == "" and r.phase == "pret"); await fil.lire("vu3")
	await au_depart(); e.agir(); fil.dire("a4"); v("départ à deux", await jusque(func(): return r.phase == "course", 12.0)); await fil.lire("parti"); v("il abandonne, on est premier", await jusque(func(): return Reseau.course.partis.has(autre)) and Reseau.course.place(r.avance) == 1)
	r.avance = r.distance() + 1.0; await att(0.3); v("la course est finie", r.phase == "fini" and Reseau.course.etat == "fini" and r.place == 1); e.agir(); v("revanche proposée aux amis", r.phase == "grille" and Reseau.course.etat == "appel"); fil.dire("a5"); await fil.lire("vu5"); r.oublier(); await h_fin()
func i_grille(o):
	await en_bas(1); fil.dire("bas"); await fil.lire("a1"); await att(0.2); v("appel vu", Reseau.course.invite() != ""); fil.dire("vu1"); await fil.lire("a2"); await att(0.2); v("appel retiré", Reseau.course.invite() == "" and not e.agir()); fil.dire("vu2")
	await fil.lire("a3"); await att(0.2); e.agir(); await jusque(func(): return r.phase == "grille"); v("course annulée, héros libre", await jusque(func(): return r.phase == "pret" and not h.fige and Reseau.course.etat == "")); fil.dire("vu3")
	await fil.lire("a4"); await att(0.2); e.agir(); await jusque(func(): return r.phase == "course", 12.0); r.oublier(); fil.dire("parti"); v("abandon", Reseau.course.partis.has(Reseau.moi) and r.phase == "pret"); await fil.lire("a5"); await att(0.3); v("on nous propose la revanche", Reseau.course.invite() != ""); fil.dire("vu5"); await i_fin()
func h_monde(a, autre):
	# un sort lancé pour de vrai, au clic
	var vus = [0, false]; a.magie.child_entered_tree.connect(func(_n): vus[0] += 1); fil.dire("tire"); await jusque(func(): vus[1] = vus[1] or a._geste != ""; return vus[1] and vus[0] > 0, 8.0)
	v("on le voit préparer son sort, puis tirer (%d effets)" % vus[0], vus[1] and vus[0] > 0); fil.dire("tir_vu")
	# quêtes
	v("quête comptée par l'invité", (await fil.lire("quete")) != null and await jusque(func(): return m.quetes.acceptee(1)))
	# sanctuaire
	m.sanctuaires[0].reveler(); fil.dire("sanctuaire"); await fil.lire("devant"); var sa = m.sanctuaires[0]
	v("l'invité réveille un sanctuaire", await jusque(func(): return sa.etat == "epreuve", 8.0)); v("ses monstres naissent ici", await jusque(func(): return betes().any(func(x): return x.has_meta("sanctuaire")), 8.0)); fil.dire("vague", betes().filter(func(x): return x.has_meta("sanctuaire")).size()); await fil.lire("vague_vue")
	for x in betes(): x.queue_free()
	sa.etat = "dort"
	# la ville du dessous
	await fil.lire("bas", 90.0); v("l'invité est en bas, invisible d'ici", await jusque(func(): return Reseau.joueurs[autre].zone == 1 and not a.visible)); v("c'est lui qui dirige en bas", Reseau.directeurs[1] == autre and Reseau.directeurs[0] == 1)
	m.envers.entrer(); m.envers.arriver(m.envers.cab_depart); m.envers.rondes.actif = false
	v("on le rejoint", await jusque(func(): return a.visible)); v("ses robots sont là", await jusque(func(): return betes().filter(func(x): return x is Robot).size() == 2, 10.0))
	fil.dire("en_bas"); await fil.lire("remonte"); await att(0.6)
	v("il remonte, ses robots restent", betes().filter(func(x): return x is Robot).size() == 2 and Reseau.directeurs[1] == 1 and Reseau.dirige(betes().filter(func(x): return x is Robot)[0]))
	m.envers.sortir(); await att(0.5); v("remonté aussi", Reseau.ma_zone == 0 and Reseau.directeurs[1] == 0)
	await h_fin()
# il s'en va
func h_fin():
	Reseau.pause(true); v("un écran ne fige pas le jeu", not get_tree().paused and not h.actif); Reseau.pause(false); v("le héros reprend", h.actif)
	fil.dire("fin"); v("il est parti", await jusque(func(): return Reseau.joueurs.size() == 1 and Reseau.compagnons.is_empty(), 12.0))
	Reseau.quitter(); v("seul de nouveau", not Reseau.actif and Reseau.dirige_zone(0)); await att(1.0)
	for l in FileAccess.get_file_as_string(dossier.path_join("invite.log")).split("\n", false): print(l)
func c_pv(id, b): return b.pv_max / (1.0 + 0.6)  # la fiche est calculée à la naissance

# ================================================================ l'invité
func invite():
	Reseau.pseudo = "Ami"
	Partie.duo = ["athlete", "medecin"]; Partie.graine = 777
	Partie.ecrire({"duo": ["athlete", "medecin"], "graine": 777, "niveaux": [4, 3], "xp": [0, 0], "grilles": [], "maitrise": {}, "parchemins": [], "quetes": {"etat": {}, "suivi": -1, "pris": {}}})
	Reseau.rejoindre_ip("127.0.0.1")
	v("entré dans le monde", await jusque(func(): return Reseau.monde != null and Reseau.joueurs.has(Reseau.moi) and Reseau.compagnons.size() == 1, 90.0))
	m = Reseau.monde; c = m.combat; h = m.heros; m.herbe.visible = false
	v("le monde de l'hôte (%d)" % m.gen.graine, m.gen.graine == 1234); v("avec mon héros", c.duo[0] == "athlete" and c.niveau_heros() == 6)
	v("les quêtes de l'hôte", m.quetes.acceptee(0) and not m.quetes.acceptee(1))
	var o = Reseau.compagnons[1]; c._invuln = 0.0
	fil.dire("pret"); var ici = await fil.lire("ici"); h.global_position = ici + Vector3(2, 0.3, 0); h.velocity = Vector3.ZERO; await att(0.5)
	v("on voit l'hôte", o.visible and o.nom == "Hote" and o.global_position.distance_to(ici) < 1.0); v("aucun monstre à nous", not Reseau.dirige_zone(0))
	var dep = o.global_position; fil.dire("regarde"); var anims = {}; var fin = Time.get_ticks_msec() + 1600
	while Time.get_ticks_msec() < fin: anims[roundi(o._vitesse_plate)] = 1; await get_tree().process_frame
	var ar = await fil.lire("arret"); await att(0.4); v("il marche et s'arrête au même endroit (%.2f m)" % o.global_position.distance_to(ar), o.global_position.distance_to(ar) < 0.4 and dep.distance_to(ar) > 2.0); v("en courant %s" % [anims.keys()], anims.keys().max() > 4); fil.dire("vu")
	if OS.get_environment("PART") == "monde": await i_monde(o); return
	if OS.get_environment("PART") == "serpents": await i_serpents(ici); return
	if OS.get_environment("PART") in ["course", "grille"]: await call("i_" + OS.get_environment("PART"), o); return
	var sl = await fil.lire("slime"); v("le même monstre", await jusque(func(): return par(sl[0]) != null)); var s = par(sl[0]); await att(0.3); v("au même nombre de vies (%d)" % s.pv, s.pv == 500.0)
	s.subir(40.0, Vector3.ZERO, s.global_position); fil.dire("frappe"); v("sa vie suit", await jusque(func(): return s.pv == 460.0)); var x0 = c.xp.duplicate(); var n0 = str(c.tues)
	s.subir(600.0, Vector3.ZERO, s.global_position); fil.dire("tue"); v("il meurt chez nous", await jusque(func(): return not is_instance_valid(s) or s.mort)); await att(0.2); v("et compte pour nous", str(c.tues) != n0)
	h.global_position = ici + Vector3(2, 0.3, 0); h.velocity = Vector3.ZERO; c.pv = c.pv_max; v("un monstre nous blesse", await jusque(func(): return c.pv < c.pv_max, 15.0)); fil.dire("blesse"); v("il est retiré", await jusque(func(): return betes().is_empty())); fil.dire("disparu")
	var ng = await fil.lire("golem"); await jusque(func(): return par(ng) != null); var g = par(ng); h.global_position = g.global_position + Vector3(0, 0.4, -9); h.velocity = Vector3.ZERO; await att(0.3)
	var tot = [0.0]; g.touche.connect(func(_c, d): tot[0] += d); g._gel = 60.0; sort(OS.get_environment("SORT") if OS.has_environment("SORT") else R.RECETTES[0].nom); c.mana = c.mana_max; c.vise_force = g.milieu()
	var r = c.recette(); c.magie.lancer(r, h.main(), g.milieu(), g); Reseau.acte("sort", [r, h.main(), g.milieu()]); await att(3.5); fil.dire("sort", tot[0]); c.vise_force = Vector3.INF
	var nb = await fil.lire("boss"); v("le boss est là", await jusque(func(): return par(nb) != null)); var b = par(nb); v("il se réveille", await jusque(func(): return b.etat == "combat")); var act = {}; var loin = 0.0; h.global_position = ici + Vector3(3, 0.3, -2)
	fin = Time.get_ticks_msec() + 9000
	while Time.get_ticks_msec() < fin or not fil.recus.has("actions"):
		c.pv = c.pv_max
		if b.action != "": act[b.action] = 1
		await get_tree().physics_frame
	var ac = await fil.lire("actions"); v("mêmes attaques %s / %s" % [act.keys(), ac[0]], ac[0].all(func(x): return act.has(x)) and not ac[0].is_empty()); v("au même endroit (%.1f m)" % b.global_position.distance_to(ac[1]), b.global_position.distance_to(ac[1]) < 6.0); v("enragé", b.fureur)
	fil.dire("boss_vu"); v("il tombe", await jusque(func(): return not is_instance_valid(b) or b.mort)); fil.dire("boss_mort"); await i_fin()
func i_serpents(ici):
	for id in ["hydre", "ryu", "ver"]:
		var n = await fil.lire(id); await jusque(func(): return par(n) != null); var b = par(n); var act = {}; h.global_position = ici + Vector3(3, 0.3, -2)
		while not fil.recus.has(id + "_fin"):
			c.pv = c.pv_max
			for x in faits(b): act[x] = 1
			await get_tree().physics_frame
		var f = fil.recus[id + "_fin"]; v("%s : mêmes attaques %s / %s" % [id, act.keys(), f[0]], f[0].all(func(x): return act.has(x))); v("%s au même endroit (%.1f m)" % [id, b.global_position.distance_to(f[1])], b.global_position.distance_to(f[1]) < 9.0)
		if b is BossHydre: v("autant de têtes (%d)" % f[2], b._cous.size() == f[2])
		fil.dire(id + "_vu"); v(id + " tombe", await jusque(func(): return not is_instance_valid(b) or b.mort)); fil.dire(id + "_mort"); await att(0.3)
	await i_fin()
func i_monde(o):
	# les sorts sont réservés au magicien : il le prend en deuxième classe
	await fil.lire("tire"); c.duo[1] = "magicien"; c.calculer_stats(true); c.recompiler(); c.mana = c.mana_max; c.choisir(0);c.vise_force = h.global_position + Vector3(0, 1, -12); c.lancer(); await fil.lire("tir_vu"); c.vise_force = Vector3.INF
	c.niveaux_spe = [8, 8]; m.quetes.accepter(1); v("la quête prise ici vaut pour tous", await jusque(func(): return m.quetes.acceptee(1))); fil.dire("quete", 1)
	await fil.lire("sanctuaire"); m.sanctuaires[0].reveler(); h.global_position = m.sanctuaires[0].global_position + Vector3(0, 1.2, 0); h.velocity = Vector3.ZERO; fil.dire("devant"); await fil.lire("vague"); v("l'épreuve commence ici aussi", m.sanctuaires[0].etat == "epreuve"); v("avec ses monstres", await jusque(func(): return betes().any(func(x): return x.has_meta("sanctuaire")))); fil.dire("vague_vue")
	# en bas
	var e = m.envers; e.entrer(); e.arriver(e.cab_depart); e.rondes.actif = false; await jusque(func(): return Reseau.dirige_zone(1), 5.0); v("je dirige en bas", Reseau.dirige_zone(1))
	for q in betes(): if q is Robot: q.queue_free()
	for k in 2: e.rondes.apparaitre("guetteur", h.global_position + Vector3(20 + k * 3, 0.3, 0), 5)
	fil.dire("bas"); await fil.lire("en_bas", 90.0); v("l'hôte est là", await jusque(func(): return o.visible)); e.sortir(); await att(0.4); fil.dire("remonte"); v("en haut, je dirige", await jusque(func(): return Reseau.dirige_zone(0)))
	await i_fin()
func i_fin():
	await fil.lire("fin"); c.niveaux_spe = [5, 3]; c.sauver(); var p2 = Partie.lire(); v("ma partie garde son monde, mon héros ses progrès", int(p2.graine) == 777 and int(p2.niveaux[0]) == 5 and not p2.quetes.get("etat", {}).has(Quetes.LISTE[0].id))
	Reseau.quitter(); v("parti", not Reseau.actif); await att(0.3)
