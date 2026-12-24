extends "base.gd"
## Habitants, conversations et missions. PARTIE = haut | chaque | bas | images

var d: Dialogue
var g: Habitants
var mi: Missions
var lui: Habitant


func _ready() -> void:
	Partie.dev = OS.get_environment("DEV") != ""
	super()


func dit(ok: bool, t: String) -> void:
	print("%s %s" % ["OK  " if ok else "FAUX", t])


func touche(k: Key) -> void:
	for p in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = p
		Input.parse_input_event(e)
	await att(0.06)


func pres(id: String, r := 2.0) -> void:
	lui = g.gens[id]
	var f = lui.face
	h.global_position = lui.global_position + Vector3(sin(f), 0, cos(f)) * r + Vector3.UP * 0.9
	h.velocity = Vector3.ZERO
	var v = lui.global_position - h.global_position
	h.yaw_cam = atan2(-v.x, -v.z)
	await att(0.5)


## avance dans la conversation jusqu'aux réponses, ou jusqu'à la fermeture
func lire() -> void:
	for i in 40:
		if not d.visible or (d._ecrit() and not d._choix.is_empty()):
			break
		d._t = 1.0
		await touche(KEY_E)
	await att(0.2)


func repondre(debut: String) -> bool:
	for k in d._choix.size():
		if String(d._choix[k][0]).begins_with(debut):
			d._i = k
			d._t_choix = 1.0
			await touche(KEY_E)
			await att(0.15)
			return true
	return false


func prendre(id: String) -> void:
	var m = mi._trouver(id)
	mi.faites = {}
	for x in Paroles.MISSIONS:
		if x.qui == m.qui and x.id < id:
			mi.faites[x.id] = 1
	mi.accepter(m)
	await att(0.3)


func scenario() -> void:
	m.trame.n = Trame.CHAPITRES.size()         # l'histoire principale a son propre banc (trame)
	d = m.dialogue
	g = m.habitants
	mi = m.missions
	m.quetes.monde = m
	await att(0.5)
	match OS.get_environment("PARTIE"):
		"chaque": await _chaque()
		"bas": await _bas()
		"images": await _images()
		"scenes": await _scenes()
		_: await _haut()


func _haut() -> void:
	dit(g.gens.size() == 9 and g.passants.size() == 8, "%d habitants et %d passants en haut" % [g.gens.size(), g.passants.size()])
	var mal = []
	for id in g.gens:
		var p: Vector3 = g.gens[id].global_position
		var esp = m.get_world_3d().direct_space_state
		var q = PhysicsRayQueryParameters3D.create(p + Vector3.UP * 30.0, p + Vector3.UP * 2.2, 1)
		if absf(p.y - m.gen.hauteur(p.x, p.z)) > 0.05 or not esp.intersect_ray(q).is_empty():
			mal.append(id)
	dit(mal.is_empty(), "chacun a les pieds au sol et rien sur la tête %s" % [mal])
	await pres("maud")
	dit("MAUD" in g.invite() and "MAUD" in m.interface.invite, "près de Maud : « %s »" % m.interface.invite)
	await touche(KEY_E)
	await att(0.3)
	dit(d.visible and m.get_tree().paused and not m.interface.visible, "E ouvre la conversation, le monde se met en pause")
	await lire()
	dit(d._choix.size() >= 5, "%d réponses proposées" % d._choix.size())
	dit(await repondre("Un conseil"), "on lui demande un conseil")
	await lire()
	dit(await repondre("Mission"), "on demande la mission")
	await lire()
	dit(await repondre("J'accepte"), "on l'accepte")
	dit(mi.active != null and mi.active.id == "maud_1" and not d.visible and not m.get_tree().paused, "la mission commence, le jeu reprend")
	dit(mi.chrono > 70.0 and mi.cible().distance_to(g.gens.ysolde.global_position) < 1.0, "le temps court et mène chez Ysolde (%d m)" % roundi(h.global_position.distance_to(mi.cible())))
	var n0: float = c.xp[0] + 1000.0 * c.niveaux_spe[0]
	await pres("ysolde")
	await touche(KEY_E)
	await att(0.2)
	await lire()
	dit(mi.active == null and mi.faites.has("maud_1") and mi.renommee == 1 and c.xp[0] + 1000.0 * c.niveaux_spe[0] > n0, "livrée à temps : expérience et renommée")
	await repondre("Au revoir")
	dit(not d.visible, "« Au revoir » ferme")
	# la quête du tableau, de la bouche de celle qui la donne
	await pres("maud")
	await touche(KEY_E)
	await lire()
	dit(await repondre("« La lune"), "Maud parle de son avis au tableau")
	await lire()
	await repondre("J'y vais")
	await lire()
	dit(m.quetes.acceptee(0), "la quête du tableau s'accepte aussi en parlant")
	await touche(KEY_ESCAPE)
	await att(0.2)
	dit(not d.visible, "Échap ferme la conversation")
	# trop tard
	await prendre("colin_1")
	mi.chrono = 0.1
	await att(0.4)
	dit(mi.active == null and not mi.faites.has("colin_1"), "temps écoulé : mission à refaire")
	# renommée
	mi.renommee = 0
	mi.reves = {}
	c.calculer_stats()
	var v0 = c.pv_max
	mi.renommee = 20
	mi.reves = {"chene": true}
	c.calculer_stats()
	dit(is_equal_approx(c.pv_max / v0, 1.15) and mi.mult_degats() > 1.04 and mi.mult_talent() < 1.0, "renommée 20 et un rêve rendu : vie x%.2f" % (c.pv_max / v0))
	var s = mi.etat()
	mi.charger(JSON.parse_string(JSON.stringify(s)))
	dit(mi.renommee == 20 and mi.reves.has("chene"), "tout se retrouve après sauvegarde")
	# un passant
	var p: Habitant = g.passants[0]
	h.global_position = p.global_position + Vector3(1.2, 0.9, 0)
	await att(0.4)
	await touche(KEY_E)
	dit(p.bulle != "" and not d.visible, "un passant répond sans ouvrir de fenêtre")



func _chaque() -> void:
	c.niveaux_spe = [6, 6]
	c.calculer_stats()
	m.menaces.actif = false
	Monstre.aveugle = true
	# compter
	await prendre("berthe_1")
	for i in 5:
		mi.compter("parer", "")
	dit(mi.a_rendre() == "berthe", "cinq parades : retour voir Berthe")
	await pres("berthe")
	await touche(KEY_E)
	await lire()
	dit(mi.active == null and mi.faites.has("berthe_1"), "Berthe donne la récompense")
	await repondre("Au revoir")
	await prendre("anselme_2")
	for i in 4:
		m.quetes.compter("tuer", "epouvantail")
	dit(mi.a_rendre() == "anselme", "quatre épouvantails : compté par les vrais combats")
	# ramasser
	await prendre("maud_2")
	dit(mi._objets.size() == 5 and mi._objets.all(func(x): return m.gen.biome_en(x[1].x, x[1].z) == GenMonde.B.FORET), "cinq champignons, tous en forêt")
	for i in 5:
		h.global_position = mi.cible() + Vector3.UP
		await att(0.15)
	dit(mi.a_rendre() == "maud", "ramassés en suivant le repère")
	await prendre("zelie_1")
	h.global_position = mi.cible() + Vector3.UP * 2.0
	await att(0.2)
	dit(mi.a_rendre() == "zelie", "le sommet est atteint")
	# moutons
	await prendre("anselme_1")
	for i in 3:
		h.global_position = mi.cible() + Vector3(1.5, 1.0, 0)
		await att(0.3)
	dit(mi._suiveuses() == 3, "les trois moutons suivent")
	await pres("anselme", 3.0)
	await att(3.0)
	dit(mi.a_rendre() == "anselme", "ramenés à Anselme")
	# chasse
	await prendre("berthe_3")
	h.global_position = mi.cible() + Vector3(20, 3, 0)
	await att(0.6)
	var x = mi._proie
	dit(is_instance_valid(x) and x.elite and Elite.nom(x) == "CROC-DE-BRUME" and m.gen.biome_en(x.global_position.x, x.global_position.z) == GenMonde.B.FORET, "Croc-de-Brume attend dans la forêt (niveau %d)" % (x.niveau if x else 0))
	x.elite.blindage = 0.0
	x.subir(1e7, Vector3.ZERO)
	await att(0.5)
	dit(mi.a_rendre() == "berthe", "vaincu : retour voir Berthe")
	# vagues
	await prendre("berthe_2")
	h.global_position = mi.cible() + Vector3(0, 1.0, 0)
	var max_n = 0
	for i in 60:
		await att(0.25)
		c.pv = c.pv_max
		max_n = maxi(max_n, mi._troupe.size())
		for t in mi._troupe:
			if is_instance_valid(t) and not t.mort:
				if t.elite:
					t.elite.blindage = 0.0
				t.subir(1e7, Vector3.ZERO)
		if mi.phase == "rendre":
			break
	dit(mi.a_rendre() == "berthe" and max_n >= 4, "trois vagues tenues devant la porte (jusqu'à %d à la fois)" % max_n)
	# les moitiés d'une gelée comptent dans la troupe
	var mere = m.menaces.apparaitre("slime", h.global_position + Vector3(6, 0.5, 0), 3, 20.0)
	mi._troupe.append(mere)
	mere.subir(1e7, Vector3.ZERO)
	await att(0.3)
	var moities = mi._troupe.filter(func(q): return is_instance_valid(q) and q.petit)
	dit(moities.size() == 2, "gelée séparée : %d moitiés comptées dans la troupe" % moities.size())
	for q in moities:
		q.queue_free()
	# escorte
	await prendre("anselme_3")
	dit(mi._charrette != null and mi._longueur() > 250.0, "la charrette part pour %d m" % roundi(mi._longueur()))
	Engine.time_scale = 6.0
	var bloque = false
	for i in 400:
		h.global_position = mi._charrette.global_position + Vector3(3, 1.2, 0) if mi._charrette else h.global_position
		await att(0.6)
		bloque = bloque or mi._bloquee()
		# comme un joueur : il abat la troupe, et tout rôdeur qui barre la route
		for t in get_tree().get_nodes_in_group("monstres"):
			if not t.mort and mi._charrette and (t in mi._troupe or t.global_position.distance_to(mi._charrette.global_position) < 18.0):
				if t.elite:
					t.elite.blindage = 0.0
				t.subir(1e7, Vector3.ZERO)
		if mi.phase != "cours":
			break
	Engine.time_scale = 1.0
	if mi.a_rendre() != "anselme" or not bloque:
		print("   escorte : phase ", mi.phase, " fait ", roundi(mi._fait), " sur ", roundi(mi._longueur()), " bloquée une fois ", bloque, " vie ", roundi(c.pv))
		for t in get_tree().get_nodes_in_group("monstres"):
			if mi._charrette and not t.mort and t.global_position.distance_to(mi._charrette.global_position) < 20.0:
				print("     ", t.espece, " à ", snappedf(t.global_position.distance_to(mi._charrette.global_position), 0.1), " m, de la troupe : ", t in mi._troupe)
	dit(mi.a_rendre() == "anselme" and bloque, "arrivée au hameau malgré les embuscades")
	var ct = mi._contrat(7)
	dit(ct.dit[0] != "" and mi._trouver("contrat_7").nom == ct.nom, "contrats sans fin de Berthe : %s, %s" % [ct.nom, ct.espece])


func _bas() -> void:
	c.niveaux_spe = [6, 6]
	c.calculer_stats()
	Monstre.aveugle = true
	m.envers.entrer()
	await att(1.5)
	var n = g.gens.values().filter(func(x): return x.bas).size()
	dit(n == 12, "%d habitants sur 12 en bas" % n)
	for id in g.gens:
		if g.gens[id].bas:
			var p: Vector3 = m.envers.to_local(g.gens[id].global_position)
			print("   %-9s zone %d (voulue %d) à %d m de l'arrivée, sol %.2f" % [id, Cite.zone(p.x, p.z), Paroles.GENS[id].zone, roundi(p.distance_to(Envers.PORTE)), p.y - Cite.sol(p.x, p.z)])
	var mal = g.gens.values().filter(func(x): return x.bas and Cite.zone(m.envers.to_local(x.global_position).x, m.envers.to_local(x.global_position).z) != int(x.fiche.zone))
	dit(mal.is_empty(), "chacun dans son quartier")
	await pres("mira")
	dit("MIRA" in m.interface.invite, "près de Mira : « %s »" % m.interface.invite)
	await touche(KEY_E)
	await lire()
	dit(await repondre("Mission"), "Mira a une mission")
	await lire()
	await repondre("J'accepte")
	for i in 6:
		m.quetes.compter("tuer", "limier")
	dit(mi.a_rendre() == "mira", "six limiers comptés")
	await prendre("mira_2")
	var ok: bool = mi._objets.size() == 5
	for i in 5:
		h.global_position = mi.cible() + Vector3.UP
		await att(0.15)
	dit(ok and mi.a_rendre() == "mira", "cinq cellules ramassées au Centre Néon")
	await prendre("mira_3")
	h.global_position = mi.cible() + Vector3(12, 2, 0)
	await att(0.6)
	dit(is_instance_valid(mi._proie) and mi._proie.elite, "Molosse attend aux Ateliers")
	if is_instance_valid(mi._proie):
		mi._proie.elite.blindage = 0.0
		mi._proie.subir(1e7, Vector3.ZERO)
	await att(0.5)
	dit(mi.a_rendre() == "mira", "Molosse vaincu")
	await prendre("hana_2")
	h.global_position = mi.cible() + Vector3(1.5, 1.0, 1.5)
	for i in 60:
		await att(0.25)
		c.pv = c.pv_max
		for t in mi._troupe:
			if is_instance_valid(t) and not t.mort:
				if t.elite:
					t.elite.blindage = 0.0
				t.subir(1e7, Vector3.ZERO)
		if mi.phase == "rendre":
			break
	dit(mi.a_rendre() == "hana", "l'étal de Hana a tenu")
	# un rêve
	mi.abandonner()
	await pres("noe")
	dit(g.signe("noe") == "", "Noé n'attend rien tant que Grosh est debout")
	c.boss_vaincus["roi_gobelin"] = 1
	dit(g.signe("noe") == "R", "Grosh vaincu : son rêve peut lui être rendu")
	await touche(KEY_E)
	await lire()
	dit(await repondre("Lui rendre"), "on lui rend")
	await lire()
	dit(mi.reves.has("roi_gobelin") and g.gens.noe.reve_rendu and g.signe("noe") == "", "Noé a retrouvé son rêve")


func _scenes() -> void:
	c.niveaux_spe = [6, 6]
	c.calculer_stats()
	Monstre.aveugle = true
	mi.renommee = 11
	mi.faites = {"maud_1": 1, "berthe_1": 1, "berthe_2": 1, "isaure_1": 1}
	c.boss_vaincus = {"roi_gobelin": 1, "chene": 1}
	mi.reves = {"roi_gobelin": true}
	mi.accepter(mi._trouver("anselme_3"))
	h.global_position = mi._charrette.global_position + Vector3(4.5, 1.2, 3.0)
	await att(0.2)
	var v: Vector3 = mi._charrette.global_position - h.global_position
	h.yaw_cam = atan2(-v.x, -v.z)
	await att(3.0)
	await photo("escorte")
	mi.accepter(mi._trouver("anselme_1"))
	for i in 3:
		h.global_position = mi.cible() + Vector3(1.5, 1.0, 0)
		await att(0.4)
	await att(1.0)
	h.yaw_cam += PI
	h.global_position += Vector3(0, 0.3, 0)
	await att(1.0)
	await photo("moutons")
	mi.accepter(mi._trouver("berthe_2"))
	h.global_position = mi.cible() + Vector3(0, 1.0, 0)
	await att(3.6)
	await photo("vagues")
	m.journal.ouvrir()
	m.journal._tourner(1)
	await att(1.2)
	await photo("journal_missions")
	m.journal._tourner(0)
	await att(0.5)
	await photo("journal_quetes")
	m.journal.fermer()
	mi.accepter(mi._trouver("colin_1"))
	h.global_position = Vector3(2.0, m.gen.hauteur(2.0, 19.0) + 1.0, 19.0)
	h.yaw_cam = PI + 0.45
	h.global_position = Vector3(2.6, m.gen.hauteur(2.6, 20.6) + 1.0, 20.6)
	await att(2.6)
	await photo("tableau")
	m.interface.carte_ouverte = true
	await att(0.3)
	await photo("carte")


func _images() -> void:
	var ids = OS.get_environment("QUI").split(",")
	for id in ids:
		if Paroles.GENS[id].has("zone") and not m.en_bas:
			m.envers.entrer()
			await att(2.0)
		await pres(id, 3.4)
		await att(0.5)
		await photo("%s_loin" % id)
		await pres(id)
		await touche(KEY_E)
		await att(1.2)
		await lire()
		await att(0.6)
		await photo("%s_parle" % id)
		d.fermer()
		await att(0.2)
