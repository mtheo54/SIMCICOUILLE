class_name FailleGeante
extends Node3D
## Une faille ouverte par Tetsuryū (shaders/faille_geante.gdshader) : grande pour y passer, petite pour y tirer.

var taille := 70.0
var couleur := Color(0.62, 0.32, 1.0)
var _mat: ShaderMaterial
var _lum: OmniLight3D


static func ouvrir(parent: Node, p: Vector3, dir: Vector3, taille_: float, duree := 0.0, c := Color(0.62, 0.32, 1.0)) -> FailleGeante:
	var f := FailleGeante.new()
	f.taille = taille_
	f.couleur = c
	parent.add_child(f)
	f.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP if absf(dir.normalized().y) < 0.98 else Vector3.RIGHT), p)
	f._ouvrir(duree)
	return f


func _ouvrir(duree: float) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * taille * 2.4
	mi.mesh = q
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/faille_geante.gdshader")
	_mat.set_shader_parameter("couleur", couleur)
	_mat.set_shader_parameter("graine", randf() * 50.0)
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_lum = OmniLight3D.new()
	_lum.light_color = couleur
	_lum.light_energy = 0.0
	_lum.omni_range = taille * 2.6
	add_child(_lum)
	var tw := create_tween()
	tw.tween_method(_regler, 0.0, 1.0, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	if duree > 0.0:
		tw.tween_interval(duree)
		tw.tween_callback(fermer)


func _regler(x: float) -> void:
	_mat.set_shader_parameter("ouverture", x)
	_lum.light_energy = x * (3.0 + taille * 0.25)


func fermer() -> void:
	var tw := create_tween()
	tw.tween_method(_regler, 1.0, 0.0, 0.35).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)
