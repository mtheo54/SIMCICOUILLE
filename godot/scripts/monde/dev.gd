class_name ModeDev
extends CanvasLayer
## Mode développeur (accueil, « MODE DÉVELOPPEUR ») : voler, aller partout, tout lancer, faire apparaître des créatures et
## regarder comment elles réagissent. F2 ouvre le panneau, F3 fait voler ; à la manette, tuile DÉVELOPPEUR de la pause.
## Tant que Partie.dev est vrai, rien ne s'écrit dans la sauvegarde.

const ROUGE := Color(1.0, 0.3, 0.22)
const VERT := Color(0.3, 0.95, 0.55)

var monde: Monde
var ecran: EcranDev
var invincible := true:
	set(v):
		invincible = v
		monde.combat.invincible = v
var infos := false                       # étiquettes au-dessus des créatures
var figes := false                       # les créatures ne bougent plus
var occupe := false                      # un voyage est en cours
var _toile: Control
var _t := 0.0


func preparer(m: Monde) -> void:
	monde = m
	layer = 19
	process_mode = Node.PROCESS_MODE_ALWAYS
	_toile = Control.new()
	_toile.set_anchors_preset(Control.PRESET_FULL_RECT)
	_toile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toile.draw.connect(_dessin)
	add_child(_toile)
	ecran = EcranDev.new()
	ecran.dev = self
	add_child(ecran)
	invincible = true
	monde.combat.mana_illimitee = true
	monde.combat.maitrise.tout_debloque = true


func _exit_tree() -> void:
	Monstre.aveugle = false
	Cible.force = 1.0


func _process(dt: float) -> void:
	_t += dt
	if monde == null or monde.heros == null:
		return
	monde.heros.dash_charges = float(monde.heros.charges_max)
	for n: Node3D in get_tree().get_nodes_in_group("monstres"):
		var voulu := Node.PROCESS_MODE_DISABLED if figes else Node.PROCESS_MODE_INHERIT
		if n.process_mode != voulu:
			(n as CollisionObject3D).disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
			n.process_mode = voulu
	_toile.visible = not (ecran.visible or monde.menu.visible or monde.forge.visible or monde.fiche.visible or monde.journal.visible or monde.grimoire.visible or monde.carnet.visible or monde.ecran_clan.visible)
	_toile.queue_redraw()


func _input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	if e.physical_keycode == KEY_F2:
		if ecran.visible:
			fermer()
		else:
			ouvrir()
		get_viewport().set_input_as_handled()
	elif e.physical_keycode == KEY_F3 and not get_tree().paused:
		voler(not monde.heros.vol)
		get_viewport().set_input_as_handled()


func ouvrir() -> void:
	if occupe or monde.envers.occupe or monde.menu.visible or monde.forge.visible or monde.fiche.visible or monde.journal.visible or monde.grimoire.visible or monde.ecran_clan.visible:
		return
	monde.combat.relacher()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ecran.ouvrir()


func fermer() -> void:
	ecran.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func voler(oui: bool) -> void:
	if monde.envers.occupe or (oui and monde.heros.fige):
		return
	if monde.libre:
		monde.basculer_libre()
	monde.heros.voler(oui)
	dire("VOL     %s monter, %s descendre, %s vite" % [Touches.nom("saut"), Touches.nom("glisse"), Touches.nom("dash")] if oui else "Pieds sur terre")


func dire(t: String) -> void:
	monde.ecran.message(t, VERT)


# ---------------------------------------------------------------- voyages

func _poser(p: Vector3) -> void:
	var h := monde.heros
	h.arreter_tout()
	h.global_position = p
	h.sans_lissage()
	h.pivot_cam.global_position = p + Vector3.UP * 1.55


func aller_haut(p: Vector2) -> void:
	if occupe or monde.envers.occupe:
		return
	if monde.en_bas:
		monde.envers.sortir()
	var y := maxf(monde.gen.hauteur(p.x, p.y), GenMonde.NIVEAU_EAU)
	_poser(Vector3(p.x, y + 1.0, p.y))
	monde.herbe.suivre(monde.heros.global_position, true)


## p : dans le repère de la ville du dessous. La première fois, elle se construit derrière l'écran noir.
func aller_bas(lieu: Callable) -> void:
	var e := monde.envers
	if occupe or e.occupe:
		return
	occupe = true
	e.occupe = true
	monde.heros.fige = true
	if not monde.en_bas:
		if e.voile.k > 1.99:
			e.voile.k = 0.0
		await e.voile.aller(1.0, 0.25)
		await e.batir()
		e.entrer()
	elif e.chez_lune:
		e._quitter_face()
	e._remettre()                          # quitte la piste : sinon le circuit y ramène le héros
	var p: Vector3 = lieu.call()
	e._sur = p
	monde.heros.fige = false
	_poser(e.to_global(p + Vector3.UP * 0.6))
	e.occupe = false
	occupe = false
	if e.voile.k > 0.0 and e.voile.k < 2.0:
		e.voile.aller(2.0, 0.4)


## Un endroit dégagé du quartier ou du biome i, le plus près de son milieu
func lieu_bas(i: int) -> Vector3:
	var l: Array = monde.envers.cite.places.filter(func(x: Array) -> bool: return Cite.zone(x[0].x, x[0].z) == i)
	if l.is_empty():
		return Vector3(0, Cite.sol(0, 12), 12)
	var c := Vector3.ZERO
	for x: Array in l:
		c += (x[0] as Vector3) / l.size()
	return _plus_proche(c, l, 0.0)


func pres_du_boss(id: String) -> Vector3:
	return _plus_proche(monde.envers.to_local(monde.envers.rondes.repaires[id]), monde.envers.cite.places, 34.0)


func _plus_proche(c: Vector3, l: Array, mini_: float) -> Vector3:
	var mieux: Vector3 = l[0][0]
	var d := INF
	for x: Array in l:
		var k := (x[0] as Vector3).distance_to(c)
		if k >= mini_ and k < d:
			d = k
			mieux = x[0]
	return mieux


# ---------------------------------------------------------------- créatures

func especes() -> Array:
	return Robot.MODELES.keys() if monde.en_bas else Monstre.ESPECES.keys()


## Devant le héros, en éventail
func apparaitre(esp: String, n: int) -> void:
	var h := monde.heros
	var q: Node = monde.envers.rondes if monde.en_bas else monde.menaces
	var avant := Vector3(-sin(h.yaw_cam), 0, -cos(h.yaw_cam))
	for i in n:
		var p := h.global_position + avant.rotated(Vector3.UP, (i - (n - 1) * 0.5) * 0.3) * (11.0 + 1.5 * (i % 2))
		p.y = Danger.sol(p.x, p.z) + (3.4 if esp == "guetteur" else 0.15)
		q.apparaitre(esp, p, q.niveau(p))


func vider() -> void:
	for n in get_tree().get_nodes_in_group("monstres"):
		if not n is Boss:
			n.queue_free()


func relever_boss() -> void:
	monde.repaires._morts.clear()
	if monde.envers.rondes:
		for id in monde.envers.rondes.repaires:
			monde.envers.rondes._vides.erase(id)


func naturels(oui: bool) -> void:
	monde.menaces.actif = oui
	if monde.envers.rondes:
		monde.envers.rondes.actif = oui


func niveau(v: int) -> void:
	var c := monde.combat
	c.niveaux_spe = [v, v]
	c.xp = [0.0, 0.0]
	c.calculer_stats(true)


# ---------------------------------------------------------------- à l'écran

func _etat(m: Monstre) -> Array:
	if m.mort:
		return ["VAINCU", Color(0.6, 0.6, 0.65)]
	if m is Boss:
		var e: String = (m as Boss).etat
		return ["DORT" if e == "dort" else e.to_upper(), VERT if e == "dort" else ROUGE]
	return ["T'A VU", ROUGE] if m.alerte else ["TRANQUILLE", VERT]


func _dessin() -> void:
	var vp := _toile.size
	var h := monde.heros
	var cam := get_viewport().get_camera_3d()
	var gras := ThemeOnirique.gras()
	var p := monde.envers.to_local(h.global_position) if monde.en_bas else h.global_position
	var ou: String = Plan.LIEUX[Cite.zone(p.x, p.z)][1] if monde.en_bas else String(GenMonde.NOMS[monde.gen.biome_en(p.x, p.z)]).to_upper()
	var t := "DÉV   %s   x %d  y %d  z %d   %d img/s   F2 PANNEAU   F3 %s" % [ou, int(p.x), int(p.y), int(p.z), Engine.get_frames_per_second(), "ATTERRIR" if h.vol else "VOLER"]
	Decoupe.etiquette(_toile, Vector2(vp.x * 0.5, vp.y - 14), t, 19, Decoupe.BLANC, Color(Decoupe.NOIR, 0.85), 0.5, 3)
	if not infos or cam == null:
		return
	var pris: Array[Rect2] = []
	for m: Monstre in get_tree().get_nodes_in_group("monstres"):
		var d := m.global_position.distance_to(cam.global_position)
		var haut := m.global_position + Vector3.UP * (2.4 if not m is Boss else 8.0)
		if d > 110.0 or cam.is_position_behind(haut):
			continue
		var c := cam.unproject_position(haut)
		var e := _etat(m)
		# le nom et la jauge sont déjà au-dessus d'elle : on n'ajoute que ce qui ne se voit pas
		var l := "%s   %d / %d PV   %d m" % [e[0], int(maxf(m.pv, 0.0)), int(m.pv_max), int(m.global_position.distance_to(h.global_position))]
		if m is Boss or d > 45.0:
			l = "%s   %s" % [(m as Boss).fiche.nom if m is Boss else Monstre.NOMS.get(m.espece, m.espece), l]
		var w := gras.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var r := Rect2(c + Vector2(-w * 0.5, -62), Vector2(w, 22))
		for essai in 8:
			for x: Rect2 in pris:
				if x.intersects(r):
					r.position.y = x.position.y - 23.0
		pris.append(r)
		_toile.draw_line(c + Vector2(0, -34), Vector2(c.x, r.end.y + 2.0), Color(e[1], 0.6), 2.0)
		var o := r.position + Vector2(0, 18)
		_toile.draw_string_outline(gras, o, l, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 7, Color(0, 0, 0, 0.9))
		_toile.draw_string(gras, o, l, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, e[1])
