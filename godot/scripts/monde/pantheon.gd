class_name PantheonRush
extends Node3D
## Chapitre 2 — Le Panthéon du Roi Soleil (réservé au mode EN LIGNE, dans son arène céleste dédiée !) :
## - Sur la place du marché : un autel céleste en marbre et or (pantheon_autel.glb, DA Onirique).
## - Activer l'autel (E) en ligne téléporte le joueur dans l'ARÈNE DU PANTHÉON (arene_pantheon.glb, R=32 m)
##   haut dans le ciel — les boss n'apparaissent JAMAIS dans la ville !
## - Histoire : bâti par le Roi Soleil, qui fut détrôné et relégué à la 2e place de son propre sanctuaire.
## - Enchaîne 5 gardiens (Grosh -> Vieux Chêne -> Yéti -> Kitsune -> Basalte), +40 % PV entre chaque manche,
##   puis ramène proprement le joueur devant l'autel de la ville (+3000 XP à la victoire).

const ORDRE := ["roi_gobelin", "chene", "yeti", "kitsune", "titan"]
const ARENE_POS := Vector3(0.0, 260.0, 0.0)
const ARENE_RAYON := 32.0

var monde: Monde
var actif := false
var manche := 0
var chrono := 0.0
var _autel: Node3D
var _arene: Node3D
var _paradis: ParadisRuine
var _boss_courant: Boss
var _retour_pos := Vector3.ZERO
var _e_tenu := false
var _t_inv := 0.0


func preparer(m: Monde) -> void:
	monde = m
	_creer_autel()


func _creer_autel() -> void:
	if is_instance_valid(_autel):
		_autel.queue_free()
	var p2 := Vector2(18, 28)
	_autel = (load("res://assets/monde/pantheon_autel.glb") as PackedScene).instantiate()
	Toon.appliquer(_autel, 0.012, false)
	add_child(_autel)
	_autel.global_position = Vector3(p2.x, monde.gen.hauteur(p2.x, p2.y), p2.y)
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 1.9
	cy.height = 1.8
	cs.shape = cy
	cs.position.y = 0.9
	sb.add_child(cs)
	_autel.add_child(sb)


func _construire_arene() -> void:
	if is_instance_valid(_arene):
		return
	_arene = Node3D.new()
	_arene.top_level = true
	add_child(_arene)
	_arene.global_position = ARENE_POS
	var vis: Node3D = (load("res://assets/monde/arene_pantheon.glb") as PackedScene).instantiate()
	Toon.appliquer(vis, 0.02, false)
	_arene.add_child(vis)
	# Sol solide plat (R = 32 m) + mur invisible de bordure pour ne jamais tomber dans le vide
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = ARENE_RAYON
	cy.height = 1.0
	cs.shape = cy
	cs.position.y = -0.5
	sb.add_child(cs)
	for k in 16:
		var a := float(k) * TAU / 16.0
		var w := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(13.2, 8.0, 1.0)
		w.shape = bx
		w.position = Vector3(cos(a) * (ARENE_RAYON - 0.6), 4.0, sin(a) * (ARENE_RAYON - 0.6))
		w.rotation.y = -a + PI * 0.5
		sb.add_child(w)
	# Podium nord solide (1re place vide + Trône du Roi Soleil en 2e place)
	var pod := CollisionShape3D.new()
	var pbx := BoxShape3D.new()
	pbx.size = Vector3(16.0, 2.2, 6.2)
	pod.shape = pbx
	pod.position = Vector3(3.6, 1.1, -22.5)
	sb.add_child(pod)
	_arene.add_child(sb)


func _physics_process(dt: float) -> void:
	if monde == null or monde.heros == null or not is_instance_valid(monde.heros):
		return
	_t_inv = maxf(_t_inv - dt, 0.0)
	if not actif and is_instance_valid(_autel):
		var d := monde.heros.global_position.distance_to(_autel.global_position)
		var appui_e := Input.is_key_pressed(KEY_E)
		if d < 5.0 and Arene.dedans == null:
			if appui_e and not _e_tenu:
				if not Reseau.actif:
					Bruits.jouer(monde.heros, "erreur", monde.heros.global_position, 1.0, -4.0)
					monde.ecran.message("Panthéon du Roi Soleil : disponible uniquement EN LIGNE (Pause → EN LIGNE).", Color(1.0, 0.65, 0.35))
				else:
					_demarrer()
			elif _t_inv <= 0.0:
				_t_inv = 5.5
				if Reseau.actif:
					monde.ecran.message("[E] Entrer au Panthéon du Roi Soleil (5 gardiens · Arène céleste)", Color(1.0, 0.88, 0.35))
				else:
					monde.ecran.message("Autel du Panthéon (EN LIGNE uniquement · Pause → EN LIGNE)", Color(0.75, 0.82, 0.96))
		_e_tenu = appui_e
	elif actif:
		chrono += dt
		# Garde-fou : si jamais le héros glisse trop bas, il est ramené au centre de l'arène
		if monde.heros.global_position.y < ARENE_POS.y - 12.0:
			monde.heros.global_position = ARENE_POS + Vector3(0.0, 1.5, 16.0)
			monde.heros.velocity = Vector3.ZERO
		if monde.combat.pv <= 0.0:
			_terminer(false)


func _demarrer() -> void:
	_construire_arene()
	if _paradis == null:
		_paradis = ParadisRuine.new()
		add_child(_paradis)
		_paradis.preparer(monde)
	_retour_pos = monde.heros.global_position
	# Direction le PARADIS EN RUINE d'abord (parcours + Gardes Fantômes) avant d'atteindre l'arène !
	_paradis.demarrer()


func entrer_arene() -> void:
	_construire_arene()
	actif = true
	manche = 0
	chrono = 0.0
	var arrivee := ARENE_POS + Vector3(0.0, 1.2, 18.0)
	monde.heros.global_position = arrivee
	monde.heros.velocity = Vector3.ZERO
	monde.heros.regarder(ARENE_POS + Vector3(0.0, 1.5, -20.0))
	Vfx.onde(monde, arrivee, Color(1.0, 0.82, 0.25), 9.0, 0.55)
	Bruits.jouer(monde.heros, "charge", arrivee, 0.8, 6.0)
	monde.ecran.message("★ CHAPITRE 2 — PANTHÉON DU ROI SOLEIL (2e place du trône)", Color(1.0, 0.86, 0.28))
	_invoquer_manche()


func _invoquer_manche() -> void:
	if not actif or not is_instance_valid(monde.heros):
		return
	var esp: String = ORDRE[manche]
	var b := Boss.creer(esp)
	monde.add_child(b)
	var niv := maxi(monde.combat.niveau_heros(), int(Boss.fiche_de(esp).niveau))
	b.preparer(esp, niv, monde.heros)
	b.monde = monde.gen
	b.magie = monde.magie
	var p := ARENE_POS + Vector3(0.0, 0.2, -10.0)
	b.global_position = p
	b.maison = p
	b._reveil()
	_boss_courant = b
	b.vaincu.connect(_boss_tombe)
	monde.ecran.message("★ GARDIEN %d / %d : %s !" % [manche + 1, ORDRE.size(), String(b.fiche.nom).to_upper()], b.fiche.couleur)


func _boss_tombe(_b: Boss) -> void:
	if not actif:
		return
	manche += 1
	if manche >= ORDRE.size():
		_terminer(true)
		return
	monde.combat.soigner(monde.combat.pv_max * 0.4)
	monde.ecran.message("Gardien %d / %d vaincu ! (+40 %% PV) Prochain dans 3 s…" % [manche, ORDRE.size()], Color(0.55, 1.0, 0.65))
	get_tree().create_timer(3.0).timeout.connect(_invoquer_manche)


func _terminer(victoire: bool) -> void:
	actif = false
	if is_instance_valid(_boss_courant):
		_boss_courant.queue_free()
		_boss_courant = null
	if victoire:
		monde.combat.gagner_xp(3000.0)
		Bruits.jouer(monde.heros, "victoire", monde.heros.global_position, 1.0, 6.0)
		monde.ecran.message("★ PANTHÉON VAINCU EN %.1f s ! (+3000 XP · La 1re place t'attend…)" % chrono, Color(1.0, 0.9, 0.3))
	else:
		monde.ecran.message("Panthéon interrompu au gardien %d / %d — retour devant l'autel." % [manche + 1, ORDRE.size()], Color(1.0, 0.4, 0.35))
	if _paradis:
		_paradis.arreter()
	get_tree().create_timer(1.8 if victoire else 0.6).timeout.connect(func() -> void:
		if is_instance_valid(self) and is_instance_valid(monde.heros):
			monde.heros.global_position = _retour_pos + Vector3.UP * 0.5
			monde.heros.velocity = Vector3.ZERO)
