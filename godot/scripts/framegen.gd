extends Node
## Génération d'images universelle (×2) par flux optique GPU : fonctionne sur TOUS les GPU (GTX 1050, AMD RX, Intel).
## Sur 1 image sur 2 (image générée), le rendu 3D lourd est sauté (cull_mask = 0) et remplacé par une interpolation
## GPU ultra-rapide entre les deux dernières images capturées dans deux SubViewports (100 % GPU, zéro lecture CPU).
## L'interface / HUD (CanvasLayer) reste au-dessus à pleine fréquence.

var _couche: CanvasLayer
var _ecran: ColorRect
var _mat: ShaderMaterial
var _vp_a: SubViewport
var _vp_b: SubViewport
var _rect_a: TextureRect
var _rect_b: TextureRect
var _parite := 0
var _index_curr := 0
var _pret := 0
var _cam_sauvee: Camera3D
var _masque_sauve := 0
var _taille := Vector2i.ZERO


func _ready() -> void:
	if DisplayServer.get_name() == "headless" or OS.has_environment("ONIRIQUE_ESSAI"):
		set_process(false)
		return
	process_priority = 100
	_couche = CanvasLayer.new()
	_couche.layer = -1               # sous le HUD (CanvasLayer >= 0), au-dessus de la scène 3D
	add_child(_couche)
	_ecran = ColorRect.new()
	_ecran.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ecran.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ecran.visible = false
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/framegen.gdshader")
	_ecran.material = _mat
	_couche.add_child(_ecran)
	get_tree().node_removed.connect(_si_noeud_retire)


func _assurer_tampons(sz: Vector2i) -> void:
	if _vp_a == null:
		var vp_pair := _creer_tampon()
		_vp_a = vp_pair[0]
		_rect_a = vp_pair[1]
		var vp_pair2 := _creer_tampon()
		_vp_b = vp_pair2[0]
		_rect_b = vp_pair2[1]
		_taille = Vector2i.ZERO
	if sz != _taille:
		_taille = sz
		_vp_a.size = sz
		_vp_b.size = sz
		_pret = 0


func _liberer_tampons() -> void:
	if is_instance_valid(_vp_a):
		_vp_a.queue_free()
	if is_instance_valid(_vp_b):
		_vp_b.queue_free()
	_vp_a = null
	_vp_b = null
	_rect_a = null
	_rect_b = null
	_taille = Vector2i.ZERO
	_pret = 0


func _creer_tampon() -> Array:
	var sv := SubViewport.new()
	sv.disable_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	sv.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
	sv.size = Vector2i(1280, 720)
	add_child(sv)
	var tr := TextureRect.new()
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	sv.add_child(tr)
	return [sv, tr]


func _si_noeud_retire(n: Node) -> void:
	if n == _cam_sauvee:
		_cam_sauvee = null


func _restaurer_cam() -> void:
	if is_instance_valid(_cam_sauvee):
		_cam_sauvee.cull_mask = _masque_sauve
	_cam_sauvee = null


func _exit_tree() -> void:
	_restaurer_cam()


func _process(_dt: float) -> void:
	var mode := int(Qualite.o.get("framegen", 0))
	if mode <= 0 or get_tree().paused:
		_restaurer_cam()
		if _ecran and _ecran.visible:
			_ecran.visible = false
		if mode <= 0 and _vp_a != null:
			_liberer_tampons()
		_pret = 0
		return
	var root_vp := get_viewport()
	if root_vp == null:
		return
	var cam := root_vp.get_camera_3d()
	if cam == null or not is_instance_valid(cam):
		_restaurer_cam()
		_ecran.visible = false
		_pret = 0
		return
	var sz := Vector2i(root_vp.get_visible_rect().size)
	if sz.x < 64 or sz.y < 64:
		return
	_assurer_tampons(sz)
	var root_tex := root_vp.get_texture()
	if _rect_a.texture != root_tex:
		_rect_a.texture = root_tex
		_rect_b.texture = root_tex
	_parite = 1 - _parite
	if _parite == 0 or _pret < 2:
		# Image réelle : on restaure la caméra 3D, on masque l'overlay et on capture l'image courante sur GPU
		_restaurer_cam()
		_ecran.visible = false
		if _index_curr == 0:
			_vp_a.render_target_update_mode = SubViewport.UPDATE_ONCE
		else:
			_vp_b.render_target_update_mode = SubViewport.UPDATE_ONCE
		_index_curr = 1 - _index_curr
		_pret = mini(_pret + 1, 2)
	else:
		# Image générée (×2) : on coupe le rendu 3D lourd et le shader GPU interpole entre T-1 et T
		if _cam_sauvee != cam:
			_restaurer_cam()
			_cam_sauvee = cam
			_masque_sauve = cam.cull_mask
		cam.cull_mask = 0
		var tex_curr := _vp_b.get_texture() if _index_curr == 0 else _vp_a.get_texture()
		var tex_prev := _vp_a.get_texture() if _index_curr == 0 else _vp_b.get_texture()
		_mat.set_shader_parameter("tex_prev", tex_prev)
		_mat.set_shader_parameter("tex_curr", tex_curr)
		_mat.set_shader_parameter("mode", mode)
		_mat.set_shader_parameter("facteur", 0.5)
		_mat.set_shader_parameter("nettete", clampf(float(Qualite.o.get("nettete", 0.5)) * 0.6, 0.0, 0.5))
		_ecran.visible = true
