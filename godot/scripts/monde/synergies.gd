class_name Synergies
extends Node3D
## Attaques combinées de Double Classe (touche V, recharge 25 s) :
## Fusionne tes deux classes en un coup secret (Train Arcanique, Six Griffes Temporelles, Pluie de Balles Électriques,
## ou Fusion élémentaire dynamique pour n'importe quel autre duo).

const RECHARGE := 25.0

var monde: Monde
var cd := 0.0
var _v_tenu := false


func preparer(m: Monde) -> void:
	monde = m


func _physics_process(dt: float) -> void:
	cd = maxf(cd - dt, 0.0)
	if monde == null or monde.heros == null or not is_instance_valid(monde.heros) or get_tree().paused:
		return
	var v_now := Input.is_key_pressed(KEY_V)
	if v_now and not _v_tenu and monde.heros.actif and monde.heros.actif_combat():
		lancer()
	_v_tenu = v_now


func _duo_contient(a: String, b: String) -> bool:
	var d: Array = monde.combat.duo
	return (a in d) and (b in d)


func lancer() -> bool:
	if cd > 0.0:
		monde.ecran.message("Synergie (V) : encore %d s" % ceili(cd), Color(1.0, 0.85, 0.45))
		return false
	var h := monde.heros
	var c := monde.combat
	var niv_k := 1.0 + 0.22 * float(c.niveau_heros() - 1)
	cd = RECHARGE
	var p := h.global_position
	var ennemis: Array = c.talents._ennemis(p, 26.0)
	var cible_p := p + h.avant_monde() * 10.0 + Vector3.UP
	if not ennemis.is_empty():
		var e0: Cible = ennemis[0]
		cible_p = e0.point_proche(p) if e0 is Boss else e0.milieu()
	h.regarder(cible_p)
	var col1: Color = Specialites.LISTE[c.duo[0]].couleur
	var col2: Color = Specialites.LISTE[c.duo[1]].couleur
	var prev_el := Sorts.element_courant
	if _duo_contient("conducteur", "magicien"):
		Sorts.element_courant = "lumiere"
		monde.ecran.message("★ SYNERGIE : TRAIN ARCANIQUE !", col1.lerp(col2, 0.5))
		Bruits.jouer(h, "sonnette", p, 0.78, 8.0)
		Bruits.jouer(h, "laser", p, 0.75, 6.0)
		for k in 5:
			var a := float(k) * TAU / 5.0
			var q := cible_p + Vector3(cos(a), 0, sin(a)) * 4.0
			monde.magie.faisceau(q + Vector3.UP * 22.0, q - Vector3.UP, 0.45, col1 if k % 2 == 0 else col2, 0.55, 5.0)
		for e: Cible in ennemis:
			monde.sorts.toucher(e, 145.0 * niv_k, Vector3.UP * 6.0, e.milieu())
	elif _duo_contient("furry", "samourai"):
		Sorts.element_courant = "vent"
		monde.ecran.message("★ SYNERGIE : SIX GRIFFES TEMPORELLES !", col1.lerp(col2, 0.5))
		c.arene.ralentir(0.3)
		Bruits.jouer(h, "lame", p, 0.65, 8.0)
		var f_lame := c.arme().duplicate()
		f_lame.couleur = col1.lerp(col2, 0.5)
		for ang: float in [-0.5, -0.3, -0.1, 0.1, 0.3, 0.5]:
			c.maniement._lancer_croissant(f_lame, 55.0 * niv_k, cible_p, ang, 28.0, 1.8)
	elif _duo_contient("hors_la_loi", "scientifique"):
		Sorts.element_courant = "foudre"
		monde.ecran.message("★ SYNERGIE : PLUIE DE BALLES ÉLECTRIQUES !", Color(0.55, 0.85, 1.0))
		Bruits.jouer(h, "tir", p, 1.2, 6.0)
		for e: Cible in ennemis:
			var q := e.point_proche(p) if e is Boss else e.milieu()
			monde.magie.faisceau(p + Vector3.UP * 1.3, q, 0.12, Color(0.65, 0.92, 1.0), 0.3, 6.0)
			monde.sorts.toucher(e, 130.0 * niv_k, (q - p).normalized() * 8.0 + Vector3.UP * 3.0, q)
			e.geler(1.5)
	else:
		var aff: Array = Specialites.LISTE[c.duo[0]].affinites
		Sorts.element_courant = String(aff[0]) if not aff.is_empty() else "arcane"
		var nom_f := "★ FUSION : %s × %s !" % [Specialites.nom(c.duo[0]).to_upper(), Specialites.nom(c.duo[1]).to_upper()]
		monde.ecran.message(nom_f, col1.lerp(col2, 0.5))
		Vfx.onde(monde, p + Vector3.UP * 0.3, col1, 12.0, 0.5)
		Vfx.onde(monde, p + Vector3.UP * 0.6, col2, 9.0, 0.45)
		Vfx.gerbe(monde, p + Vector3.UP, "etincelles", 40, 2.0, col1.lerp(col2, 0.5))
		Bruits.jouer(h, "boum", p, 0.9, 6.0)
		for e: Cible in ennemis:
			var q := e.point_proche(p) if e is Boss else e.milieu()
			monde.magie.faisceau(q + Vector3.UP * 18.0, q, 0.35, col2, 0.4, 4.0)
			monde.sorts.toucher(e, 120.0 * niv_k, (q - p).slide(Vector3.UP).normalized() * 9.0 + Vector3.UP * 4.0, q)
	Sorts.element_courant = prev_el
	h.secouer(0.4)
	return true
