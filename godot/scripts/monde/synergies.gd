class_name Synergies
extends Node3D
## Attaques combinées de Double Classe (Alt, bouton latéral de la souris, ou garde tenue + croix gauche à la manette ; recharge 30 s) :
## Animation de préparation stylée (double cercle de runes, élévation, ralenti) puis déchaînement puissant
## combinant les deux classes (Train Arcanique, Six Griffes Temporelles, Orage d'Argent, ou Fusion dynamique).

const RECHARGE := 30.0

var monde: Monde
var cd := 0.0
var _arme := false                       # Alt enfoncé seul : ça part quand on le relâche (Alt + Tab ne lance rien)
var _en_cours := false


func preparer(m: Monde) -> void:
	monde = m


func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_arme = false


func _input(e: InputEvent) -> void:
	if monde == null or not is_instance_valid(monde.heros) or monde.libre or not monde.heros.actif or get_viewport().gui_get_focus_owner() is LineEdit:
		return
	if e is InputEventJoypadButton and monde.combat.parade and Touches.appui(e, "classes"):
		get_viewport().set_input_as_handled()    # garde tenue : le bouton des classes les réunit
		_essayer()
		return
	if e is InputEventKey and Touches.de("synergie") == KEY_ALT:
		if (e as InputEventKey).physical_keycode != KEY_ALT:
			_arme = false
		elif e.pressed:
			_arme = true
		elif _arme:
			_arme = false
			_essayer()
	elif Touches.appui(e, "synergie") or (e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]):
		_essayer()


func _essayer() -> void:
	if not _en_cours and monde.heros.actif and monde.heros.actif_combat() and not monde.heros.fige and monde.combat.pv > 0.0:
		lancer()


func _physics_process(dt: float) -> void:
	cd = maxf(cd - dt, 0.0)
	if monde == null or monde.heros == null or not is_instance_valid(monde.heros) or get_tree().paused:
		return


func _duo_contient(a: String, b: String) -> bool:
	var d: Array = monde.combat.duo
	return (a in d) and (b in d)


func lancer() -> bool:
	if _en_cours:
		return false
	if cd > 0.0:
		monde.ecran.message("Fusion : encore %d s" % ceili(cd), Color(1.0, 0.85, 0.45))
		return false
	var h := monde.heros
	var c := monde.combat
	var niv_k := c.maitres.puissance() * 1.3         # la même échelle que le coup de maître
	cd = RECHARGE
	_en_cours = true
	var p := h.global_position
	var col1: Color = Specialites.LISTE[c.duo[0]].couleur
	var col2: Color = Specialites.LISTE[c.duo[1]].couleur
	var mix_c := col1.lerp(col2, 0.5)
	# --- Phase 1 : Préparation cinématique (0,55 s) ---
	h.art("m_fusion", 1.35, "lame")
	c._invuln = maxf(c._invuln, 1.55)
	c.arene.ralentir(0.32)
	c.arene.assombrir(0.45, 0.12, 1.1)
	Bruits.jouer(h, "charge", p, 0.9, 6.0)
	monde.magie.cercle_runes(p, 4.2, col1, 1.35)
	monde.magie.cercle_runes(p + Vector3.UP * 0.15, 2.6, col2, 1.35, 0.25)
	Vfx.gerbe(monde, p + Vector3.UP * 1.1, "magie", 36, 1.6, mix_c)
	Vfx.onde(monde, p + Vector3.UP * 0.2, col1, 6.0, 0.45)
	var titre := "FUSION : %s × %s !" % [Specialites.nom(c.duo[0]).to_upper(), Specialites.nom(c.duo[1]).to_upper()]
	if _duo_contient("conducteur", "magicien"):
		titre = "SYNERGIE : TRAIN ARCANIQUE !"
	elif _duo_contient("furry", "samourai"):
		titre = "SYNERGIE : SIX GRIFFES TEMPORELLES !"
	elif _duo_contient("hors_la_loi", "scientifique"):
		titre = "SYNERGIE : ORAGE D'ARGENT !"
	monde.ecran.message(titre, mix_c.lightened(0.2))
	# --- Phase 2 : Déchaînement (à 0,55 s) ---
	get_tree().create_timer(0.55, false).timeout.connect(func() -> void:
		if not is_instance_valid(self) or not is_instance_valid(monde) or not is_instance_valid(monde.heros):
			_en_cours = false
			return
		_dechainement(niv_k, col1, col2, mix_c))
	get_tree().create_timer(1.38, false).timeout.connect(func() -> void:
		_en_cours = false)
	return true


func _dechainement(niv_k: float, col1: Color, col2: Color, mix_c: Color) -> void:
	var h := monde.heros
	var c := monde.combat
	var p := h.global_position
	var ennemis: Array = c.talents._ennemis(p, 30.0)
	var cible_p := p + h.avant_monde() * 12.0 + Vector3.UP
	if not ennemis.is_empty():
		var e0: Cible = ennemis[0]
		cible_p = e0.point_proche(p) if e0 is Boss else e0.milieu()
	h.regarder(cible_p)
	c.arene.flash_ecran(0.4)
	c.arene.hitstop(0.08)
	var prev_el := Sorts.element_courant
	if _duo_contient("conducteur", "magicien"):
		Sorts.element_courant = "lumiere"
		Bruits.jouer(h, "sonnette", p, 0.72, 10.0)
		Bruits.jouer(h, "laser", p, 0.7, 8.0)
		# Mini BB-26000 arcanique qui plonge du ciel + 6 colonnes de lumière
		var tr := Node3D.new()
		var tm: Node3D = (load("res://assets/monde/bb26000_corail.glb") as PackedScene).instantiate()
		tm.rotation.y = PI
		tm.scale = Vector3.ONE * 0.75
		tr.add_child(tm)
		monde.add_child(tr)
		var dep := cible_p + Vector3.UP * 20.0 - h.avant_monde() * 14.0
		tr.global_position = dep
		tr.look_at(cible_p, Vector3.UP)
		var tw := tr.create_tween()
		tw.tween_property(tr, "global_position", cible_p, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void:
			if is_instance_valid(tr):
				tr.queue_free())
		for k in 6:
			var a := float(k) * TAU / 6.0
			var q := cible_p + Vector3(cos(a), 0, sin(a)) * 4.8
			monde.magie.faisceau(q + Vector3.UP * 26.0, q - Vector3.UP, 0.55, col1 if k % 2 == 0 else col2, 0.65, 5.5)
		Vfx.onde(monde, cible_p + Vector3.UP * 0.3, mix_c, 12.0, 0.5)
		for e: Cible in ennemis:
			monde.sorts.toucher(e, 275.0 * niv_k, Vector3.UP * 8.0, e.milieu())
	elif _duo_contient("furry", "samourai"):
		Sorts.element_courant = "vent"
		Bruits.jouer(h, "lame", p, 0.55, 10.0)
		var f_lame := c.arme().duplicate()
		f_lame.couleur = mix_c
		for ang: float in [-0.55, -0.33, -0.11, 0.11, 0.33, 0.55]:
			c.maniement._lancer_croissant(f_lame, 82.0 * niv_k, cible_p, ang, 32.0, 2.2)
		Vfx.onde(monde, p + Vector3.UP * 0.4, col1, 10.0, 0.45)
		for e: Cible in ennemis:
			var m := e.point_proche(p) if e is Boss else e.milieu()
			monde.magie.faisceau(m - Vector3(2, -2, 2), m + Vector3(2, -2, 2), 0.1, col2, 0.45, 5.0)
			monde.sorts.toucher(e, 140.0 * niv_k, (m - p).slide(Vector3.UP).normalized() * 10.0 + Vector3.UP * 4.0, m)
	elif _duo_contient("hors_la_loi", "scientifique"):
		Sorts.element_courant = "foudre"
		Bruits.jouer(h, "tir", p, 1.15, 8.0)
		Bruits.jouer(h, "laser", p, 1.1, 6.0)
		for e: Cible in ennemis:
			var q := e.point_proche(p) if e is Boss else e.milieu()
			for k in 3:
				var off := Vector3(randf_range(-0.6, 0.6), randf_range(-0.4, 0.6), randf_range(-0.6, 0.6))
				monde.magie.faisceau(p + Vector3.UP * 1.4, q + off, 0.14, Color(0.75, 0.95, 1.0) if k % 2 == 0 else col1, 0.35, 6.0)
			monde.sorts.toucher(e, 260.0 * niv_k, (q - p).normalized() * 10.0 + Vector3.UP * 4.0, q)
			e.geler(2.2)
		Vfx.onde(monde, cible_p, Color(0.4, 0.9, 1.0), 11.0, 0.5)
	else:
		var aff: Array = Specialites.LISTE[c.duo[0]].affinites
		Sorts.element_courant = String(aff[0]) if not aff.is_empty() else "arcane"
		Vfx.onde(monde, p + Vector3.UP * 0.3, col1, 14.0, 0.55)
		Vfx.onde(monde, p + Vector3.UP * 0.7, col2, 11.0, 0.5)
		Vfx.boule(monde, cible_p, mix_c, 4.5, 0.45)
		Vfx.gerbe(monde, cible_p, "etincelles", 55, 2.4, mix_c)
		Bruits.jouer(h, "boum", cible_p, 0.78, 9.0)
		monde.magie.faisceau(p + Vector3.UP * 1.2, cible_p, 0.55, col1, 0.45, 5.0)
		monde.magie.faisceau(cible_p + Vector3.UP * 22.0, cible_p, 0.55, col2, 0.5, 5.0)
		for e: Cible in ennemis:
			var q := e.point_proche(p) if e is Boss else e.milieu()
			monde.sorts.toucher(e, 245.0 * niv_k, (q - p).slide(Vector3.UP).normalized() * 11.0 + Vector3.UP * 5.0, q)
	Sorts.element_courant = prev_el
	h.secouer(0.55)
