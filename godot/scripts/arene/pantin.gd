class_name Pantin
extends Node3D
## Un modèle low poly en pièces détachées (tools/blender/make_lowpoly.py), animé par code façon dessin animé.
## Chaque pièce (corps, tete, bras_g, pied_d, aile_g…) a son pivot sur l'articulation. L'animation donne une
## pose CIBLE (rotation, décalage, échelle) ; la pièce la suit par un ressort amorti mais un peu mou : elle dépasse,
## revient, rebondit (les têtes, ailes, queues et écharpes sont plus molles et traînent derrière le mouvement).
## Le pantin entier a aussi un ressort d'écrasement-étirement (impact(), atterrissage, coup reçu…).

const RAIDEUR := {"corps": 320.0, "tete": 150.0, "aile_g": 220.0, "aile_d": 220.0, "queue": 90.0, "echarpe": 70.0, "baton": 200.0}
const RAIDEUR_DEF := 260.0
const AMORTI := 0.42            # < 1 : ça dépasse un peu (1 = pile sans rebond)
## pièces portées par le corps : quand le corps s'écrase ou s'étire, elles montent et descendent avec lui
const PORTEES := ["tete", "bras_g", "bras_d", "echarpe", "aile_g", "aile_d", "queue"]

static var _scenes := {}

var pieces := {}            # nom -> Node3D
var _repos := {}            # nom -> Transform3D
var _etat := {}             # nom -> {r, vr, d, vd, e, ve, rc, dc, ec}
var saccade := false
var _flash := 0.0
var _mats_flash: Array[MeshInstance3D] = []
static var _mat_blanc: StandardMaterial3D
# écrasement global : s > 0 étiré, s < 0 écrasé
var _s := 0.0
var _vs := 0.0
var _base_scale := Vector3.ONE
var _penche := Vector3.ZERO
var _vpenche := Vector3.ZERO
var tour := Vector3.ZERO             # rotation du corps entier (toupie, roulade…), sans ressort
var leve := Vector3.ZERO             # déplacement du corps entier
var pivot := 0.5                     # hauteur du centre de rotation
var penche_cible := Vector3.ZERO     # inclinaison globale (vitesse, coup reçu)


const NOMS_PIECES := ["corps", "tete", "bras_g", "bras_d", "avant_g", "avant_d", "pied_g", "pied_d", "aile_g", "aile_d", "queue", "echarpe", "baton",
	"patte_ag", "patte_ad", "patte_arg", "patte_ard", "yeux", "langue",
	"patte0_g", "patte0_d", "patte1_g", "patte1_d", "patte2_g", "patte2_d", "patte3_g", "patte3_d", "fil0", "fil1", "fil2", "fil3", "fil4", "fil5"]


func charger(nom: String, toon := true, dossier := "res://assets/arsenal/lowpoly", pixels := 0.0) -> bool:
	var chemin := "%s/%s.glb" % [dossier, nom]
	if not _scenes.has(chemin):
		if not ResourceLoader.exists(chemin):
			return false
		_scenes[chemin] = load(chemin)
	var m: Node3D = (_scenes[chemin] as PackedScene).instantiate()
	add_child(m)
	for n in m.find_children("*", "Node3D", true, false):
		var nn := String(n.name)
		if nn in NOMS_PIECES:
			pieces[nn] = n
			_repos[nn] = (n as Node3D).transform
			_etat[nn] = {"r": Vector3.ZERO, "vr": Vector3.ZERO, "d": Vector3.ZERO, "vd": Vector3.ZERO, "e": Vector3.ONE, "ve": Vector3.ZERO,
				"rc": Vector3.ZERO, "dc": Vector3.ZERO, "ec": Vector3.ONE}
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		_mats_flash.append(mi)
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if toon:
		Toon.appliquer(m, 0.012, false, true, pixels)
	return true


## Une pièce fabriquée par code (BossTitan) ; à la fin, « habiller » pose le contour et le clignotement sur l'ensemble
func ajouter(nom: String, n: Node3D, sur: Node3D = null) -> void:
	(sur if sur else racine()).add_child(n)
	pieces[nom] = n
	_repos[nom] = n.transform
	_etat[nom] = {"r": Vector3.ZERO, "vr": Vector3.ZERO, "d": Vector3.ZERO, "vd": Vector3.ZERO, "e": Vector3.ONE, "ve": Vector3.ZERO,
		"rc": Vector3.ZERO, "dc": Vector3.ZERO, "ec": Vector3.ONE}


## Le premier enfant porte tout le corps : c'est lui que l'écrasement et les tours déplacent
func racine() -> Node3D:
	if get_child_count() == 0:
		add_child(Node3D.new())
	return get_child(0)


func habiller(pixels: float) -> void:
	for mi in find_children("*", "MeshInstance3D", true, false):
		_mats_flash.append(mi)
	if pixels > 0.0:
		Toon.appliquer(self, 0.012, false, true, pixels)


## Compatibilité : l'animation est maintenant continue (toujours vrai), le clignotement se gère ici
func tic(dt: float) -> bool:
	if _flash > 0.0:
		_flash -= dt
		if _flash <= 0.0:
			for mi in _mats_flash:
				mi.material_overlay = null
	return true


## Pose cible d'une pièce (le ressort l'y amène)
func poser(nom: String, rot := Vector3.ZERO, decal := Vector3.ZERO, echelle := Vector3.ONE) -> void:
	if not _etat.has(nom):
		return
	var e: Dictionary = _etat[nom]
	e.rc = rot
	e.dc = decal
	e.ec = echelle


## Pose immédiate, sans ressort
func figer(nom: String, rot := Vector3.ZERO, decal := Vector3.ZERO, echelle := Vector3.ONE) -> void:
	poser(nom, rot, decal, echelle)
	if _etat.has(nom):
		var e: Dictionary = _etat[nom]
		e.r = rot
		e.d = decal
		e.e = echelle


## Coup d'écrasement (force < 0) ou d'étirement (force > 0) sur tout le pantin
func impact(force: float) -> void:
	_vs += force


## Secousse d'inclinaison (coup reçu : on part en arrière)
func secouer(v: Vector3) -> void:
	_vpenche += v


var _saute := randi() % 3
var _dette := 0.0
const LOIN := [625.0, 1600.0, 2025.0, 3600.0]      # carré de cette distance, selon la qualité


func _physics_process(dt: float) -> void:
	# caché ou lointain : il dort, ou ne bouge qu'un pas sur trois
	if not is_visible_in_tree():
		return
	_saute += 1
	_dette += dt
	var cam := get_viewport().get_camera_3d()
	if cam and _saute % 3 != 0 and cam.global_position.distance_squared_to(global_position) > LOIN[Qualite.niveau] * maxf(global_basis.get_scale().y, 1.0):
		return
	dt = minf(_dette, 1.0 / 20.0)
	_dette = 0.0
	for nom in _etat:
		var e: Dictionary = _etat[nom]
		var k: float = RAIDEUR.get(nom, RAIDEUR_DEF)
		var c := 2.0 * sqrt(k) * AMORTI
		e.vr += ((e.rc - e.r) * k - e.vr * c) * dt
		e.r += e.vr * dt
		# les déplacements suivent plus serré que les rotations (la tête traîne en tournant, pas en hauteur)
		var kd := maxf(k, 300.0)
		var cd := 2.0 * sqrt(kd) * 0.6
		e.vd += ((e.dc - e.d) * kd - e.vd * cd) * dt
		e.d += e.vd * dt
		e.ve += ((e.ec - e.e) * k - e.ve * c) * dt
		e.e += e.ve * dt
	var ec: Vector3 = _etat["corps"].e if _etat.has("corps") else Vector3.ONE
	var dc: Vector3 = _etat["corps"].d if _etat.has("corps") else Vector3.ZERO
	for nom in _etat:
		var e: Dictionary = _etat[nom]
		var r: Transform3D = _repos[nom]
		var sc: Vector3 = e.e
		sc = sc.max(Vector3.ONE * 0.05)
		var b := r.basis * Basis.from_euler(e.r) * Basis.from_scale(sc)
		var o: Vector3 = r.origin + e.d
		if nom in PORTEES and _repos.has("corps"):
			var h: float = r.origin.y - (_repos["corps"] as Transform3D).origin.y
			o.y += (ec.y - 1.0) * h
		(pieces[nom] as Node3D).transform = Transform3D(b, o)
	# écrasement-étirement global, volume conservé
	var ks := 200.0
	_vs += (-_s * ks - _vs * 2.0 * sqrt(ks) * 0.3) * dt
	_s = clampf(_s + _vs * dt, -0.45, 0.6)
	var kp := 140.0
	_vpenche += ((penche_cible - _penche) * kp - _vpenche * 2.0 * sqrt(kp) * 0.4) * dt
	_penche += _vpenche * dt
	for ch in get_children():
		if ch is Node3D and ch.get_child_count() > 0 and not (ch is Timer):
			var n3 := ch as Node3D
			var b := Basis.from_euler(tour)
			var c := Vector3.UP * pivot
			n3.transform = Transform3D(Basis.from_euler(Vector3(_penche.x, 0.0, _penche.z)), Vector3.ZERO) * Transform3D(b, leve + c - b * c)
			n3.scale = Vector3(1.0 - _s * 0.5, 1.0 + _s, 1.0 - _s * 0.5)
			break


## Clignote en blanc (coup reçu)
func flash(duree := 0.08) -> void:
	if _mat_blanc == null:
		_mat_blanc = StandardMaterial3D.new()
		_mat_blanc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_blanc.albedo_color = Color(1, 1, 1, 0.85)
		_mat_blanc.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash = duree
	for mi in _mats_flash:
		mi.material_overlay = _mat_blanc


## Mort : les pièces se détachent et volent en tournoyant, puis rapetissent
func eclater(parent: Node, force: Vector3) -> void:
	for nom in pieces:
		var p: Node3D = pieces[nom]
		var copie := p.duplicate() as Node3D
		parent.add_child(copie)
		copie.global_transform = p.global_transform
		var ech := copie.scale
		var gros := maxf(global_basis.get_scale().y, 1.0)          # les morceaux d'un géant volent plus loin et restent plus longtemps
		var dirn := (p.global_position - global_position + Vector3.UP * 0.6).normalized()
		var v := dirn * randf_range(3.0, 6.0) + force * 0.4 + Vector3.UP * randf_range(2.0, 5.0)
		v *= sqrt(gros)
		var rot := Vector3(randf_range(-12, 12), randf_range(-12, 12), randf_range(-12, 12)) / gros
		var etat := {"v": v, "t": 0.0}
		var tm := Timer.new()
		tm.wait_time = 1.0 / 30.0
		tm.autostart = true
		copie.add_child(tm)
		tm.timeout.connect(func():
			var dt := tm.wait_time
			etat.t += dt
			etat.v.y -= 18.0 * dt
			copie.global_position += etat.v * dt
			var bas := Danger.sol(copie.global_position.x, copie.global_position.z) + 0.05
			if copie.global_position.y < bas:
				copie.global_position.y = bas
				etat.v *= Vector3(0.6, -0.35, 0.6)
			copie.rotation += rot * dt * maxf(1.0 - etat.t / gros, 0.0)
			if etat.t > 0.9 * gros:
				copie.scale = ech * maxf(1.0 - (etat.t - 0.9 * gros) * 2.5, 0.01)
			if etat.t > 0.9 * gros + 0.4:
				copie.queue_free())
	visible = false
