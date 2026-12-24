extends "base.gd"
# le singe : il joue n'importe comment pendant SECS secondes de jeu (touches, sorts, talents, menus, conversations, missions, haut et bas).
# GR = graine ; signale : héros hors du monde, touches mortes, nœuds qui s'accumulent. Les erreurs de script se lisent dans la sortie.
const TOUCHES = [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SPACE, KEY_SHIFT, KEY_R, KEY_T, KEY_G, KEY_E, KEY_K, KEY_J, KEY_I, KEY_TAB, KEY_ESCAPE, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_ENTER, KEY_F]
var tenues = {}


func _ready():
	Partie.dev = true
	super()


func touche(k, bas):
	var e = InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = bas
	Input.parse_input_event(e)
	if bas:
		tenues[k] = true
	else:
		tenues.erase(k)


func _exit_tree():
	print("SINGE sorti de la scène")


func ouverts() -> String:
	var l = []
	for n in ["menu", "forge", "fiche", "journal", "dialogue"]:
		var x = m.get(n)
		if x and x.get("visible"):
			l.append(n)
	return "ouverts %s, pause %s, occupé %s, figé %s, actif %s, bas %s, vie %d, skate %s, temps %s" % [l, get_tree().paused, m.envers.occupe, h.fige, h.actif, m.en_bas, c.pv, h.skate.sur, Engine.time_scale]


func tout_lacher():
	for k in tenues.keys():
		touche(k, false)
	c.force_clic = false


func scenario():
	var r = RandomNumberGenerator.new()
	r.seed = int(OS.get_environment("GR"))
	seed(r.seed)
	var secs = float(OS.get_environment("SECS")) if OS.has_environment("SECS") else 240.0
	m.menaces.actif = true
	var t = 0.0
	var etape = 0
	var fait = {}
	var depart = get_tree().get_node_count()
	while t < secs:
		var d = r.randf_range(0.05, 0.5)
		await att(d)
		t += d
		etape += 1
		var a = r.randi() % 100
		if a < 55:
			var k = TOUCHES[r.randi() % TOUCHES.size()]
			if k == KEY_ENTER and m.menu.visible:
				continue                      # il quitterait la partie
			touche(k, not tenues.has(k))
		elif a < 63:
			h.yaw_cam += r.randf_range(-2.0, 2.0)
			h.pitch_cam = r.randf_range(-0.7, 0.3)
		elif a < 73:
			c.choisir(r.randi() % 6)
			c.lancer()
		elif a < 78:
			c.frapper()
		elif a < 81:
			c.grilles[r.randi() % 6] = R.grille_de(R.RECETTES[r.randi() % R.RECETTES.size()].nom)
			c.recompiler()
		elif a < 83:
			var l = Specialites.LISTE.keys()
			c.changer_duo(r.randi() % 2, l[r.randi() % l.size()])
		elif a < 86 and not m.missions == null:
			var mi = Paroles.MISSIONS[r.randi() % Paroles.MISSIONS.size()]
			if bool(mi.get("bas", false)) == bool(m.en_bas):
				m.missions.accepter(mi)
				fait["missions"] = int(fait.get("missions", 0)) + 1
		elif a < 89:
			var g = m.habitants.gens.values().filter(func(x): return x.bas == bool(m.en_bas))
			if not g.is_empty() and h.actif_combat():
				h.global_position = g[r.randi() % g.size()].global_position + Vector3(1.2, 0.4, 1.2)
				fait["gens"] = int(fait.get("gens", 0)) + 1
		elif a < 92 and not m.en_bas and h.actif_combat():
			var ou = Vector2.from_angle(r.randf() * TAU) * r.randf_range(90, 620)
			h.global_position = Vector3(ou.x, m.gen.hauteur(ou.x, ou.y) + 1.0, ou.y)
		elif a < 93:
			m.menaces.apparaitre(["gobelin", "slime", "loup", "champignon", "cactus", "tortue"][r.randi() % 6], h.global_position + Vector3(4, 1, 0), 8, 20.0, ["", "chef", "vif", "fer"][r.randi() % 4]) if not m.en_bas else null
		elif a == 93 and etape > 60 and not m.envers.occupe:
			tout_lacher()
			fait["bas" if not m.en_bas else "haut"] = int(fait.get("bas" if not m.en_bas else "haut", 0)) + 1
			if m.en_bas:
				m.dev.aller_haut(Vector2(0, 40))
			else:
				m.dev.aller_bas(m.dev.lieu_bas.bind(r.randi() % 6))
			await att(3.0)
		if etape % 100 == 0:
			if ouverts().count("\"") > 2:
				print("SINGE écrans empilés, étape ", etape, " : ", ouverts())
		if etape % 40 == 0:
			tout_lacher()
			var q = h.global_position
			if not q.is_finite() or q.length() > 6000.0:
				print("SINGE hors du monde ", q, " à ", snappedf(t, 0.1), " s")
				place()
			elif not m.en_bas and q.y < m.gen.hauteur(q.x, q.z) - 3.0:
				print("SINGE sous le sol ", q, " sol ", m.gen.hauteur(q.x, q.z), " à ", snappedf(t, 0.1), " s")
				place()
			if not is_finite(c.pv) or not is_finite(c.mana):
				print("SINGE vie ou mana invalide ", c.pv, " ", c.mana)
	tout_lacher()
	# il doit encore pouvoir jouer : tout fermer, puis marcher
	for i in 6:
		if get_tree().paused or not h.actif_combat() or m.dialogue.visible:
			touche(KEY_ESCAPE, true)
			await att(0.15)
			touche(KEY_ESCAPE, false)
			await att(1.2)
	if not h.actif_combat():
		print("SINGE bloqué : ", ouverts())
	print("SINGE fini : %d étapes, %s, pause %s, héros libre %s, nœuds %d (départ %d), orphelins %d, mémoire %d Mo" % [etape, fait, get_tree().paused, h.actif_combat(), get_tree().get_node_count(), depart, Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), OS.get_static_memory_usage() / 1048576])
