class_name Pantin
extends Node3D
## Un modèle low poly en pièces détachées (tools/blender/make_lowpoly.py), animé par code :
## chaque pièce (corps, tete, bras_g, pied_d, aile_g…) a son pivot sur l'articulation ; on lui applique
## une rotation, un décalage et une échelle par-dessus sa pose de repos.
## Option « image par image » : la pose n'est recalculée que 12 fois par seconde, ce qui donne un mouvement
## un peu saccadé, façon animation en volume (stop-motion), très lisible quand il y a beaucoup de monde.

const IMAGES_PAR_SECONDE := 12.0

static var _scenes := {}

var pieces := {}            # nom -> Node3D
var _repos := {}            # nom -> Transform3D
var saccade := true
var _accu := 0.0
var _flash := 0.0
var _mats_flash: Array[MeshInstance3D] = []
static var _mat_blanc: StandardMaterial3D


func charger(nom: String) -> bool:
	var chemin := "res://assets/arsenal/lowpoly/%s.glb" % nom
	if not _scenes.has(chemin):
		if not ResourceLoader.exists(chemin):
			return false
		_scenes[chemin] = load(chemin)
	var m: Node3D = (_scenes[chemin] as PackedScene).instantiate()
	add_child(m)
	for n in m.find_children("*", "Node3D", true, false):
		var nn := String(n.name)
		if nn in ["corps", "tete", "bras_g", "bras_d", "pied_g", "pied_d", "aile_g", "aile_d", "queue", "echarpe", "baton"]:
			pieces[nn] = n
			_repos[nn] = (n as Node3D).transform
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		_mats_flash.append(mi)
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return true


## Faut-il recalculer la pose à cette image ? (12 fois par seconde si saccade)
func tic(dt: float) -> bool:
	if _flash > 0.0:
		_flash -= dt
		if _flash <= 0.0:
			for mi in _mats_flash:
				mi.material_overlay = null
	if not saccade:
		return true
	_accu += dt
	if _accu >= 1.0 / IMAGES_PAR_SECONDE:
		_accu = fmod(_accu, 1.0 / IMAGES_PAR_SECONDE)
		return true
	return false


func poser(nom: String, rot := Vector3.ZERO, decal := Vector3.ZERO, echelle := Vector3.ONE) -> void:
	if not pieces.has(nom):
		return
	var r: Transform3D = _repos[nom]
	var b := r.basis * Basis.from_euler(rot) * Basis.from_scale(echelle)
	(pieces[nom] as Node3D).transform = Transform3D(b, r.origin + decal)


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
		var dirn := (p.global_position - global_position + Vector3.UP * 0.6).normalized()
		var v := dirn * randf_range(3.0, 6.0) + force * 0.4 + Vector3.UP * randf_range(2.0, 5.0)
		var rot := Vector3(randf_range(-12, 12), randf_range(-12, 12), randf_range(-12, 12))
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
			if copie.global_position.y < 0.05:
				copie.global_position.y = 0.05
				etat.v *= Vector3(0.6, -0.35, 0.6)
			copie.rotation += rot * dt * maxf(1.0 - etat.t, 0.0)
			if etat.t > 0.9:
				copie.scale = Vector3.ONE * maxf(1.0 - (etat.t - 0.9) * 2.5, 0.01)
			if etat.t > 1.3:
				copie.queue_free())
	visible = false
