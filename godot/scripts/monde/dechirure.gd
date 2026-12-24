class_name Dechirure
extends CanvasLayer
## Le monde n'était qu'une image : on photographie l'écran, puis cette image se déchire comme du papier et tombe, et derrière il y a
## autre chose. Sert à l'illusion de la Nuit blanche (ArenaNuit) : l'image tient le temps que l'autre monde se mette en place.
##   var d := await Dechirure.figer(monde)      l'écran est figé, on peut tout changer derrière
##   d.ceder(0.6)                               il se déchire ; d s'efface tout seul

const BORD := Color(0.98, 0.96, 0.9)

var tension := 0.0                       # 0 : l'image est entière ; 1 : elle va céder
var _tex: Texture2D
var _l: Array = []                       # [contour, contour du papier, centre, vitesse, tour, retard]
var _t := -1.0
var _duree := 0.7
var _d: Control
var _v := Vector2(1920, 1080)
var _h := RandomNumberGenerator.new()


static func figer(monde: Node, coupes := 4, devant := false) -> Dechirure:
	var d := Dechirure.new()
	d.layer = 11 if devant else 5
	var hud: CanvasItem = monde.interface
	var vu := hud.visible
	if DisplayServer.get_name() != "headless":
		hud.visible = devant and vu            # en plein combat, l'interface ne fait pas partie de l'image
		await RenderingServer.frame_post_draw
		if not is_instance_valid(monde) or not monde.is_inside_tree():
			return null
		var im: Image = monde.get_viewport().get_texture().get_image()
		if im and not im.is_empty():
			d._tex = ImageTexture.create_from_image(im)
		hud.visible = vu
	monde.add_child(d)
	d._decouper(coupes)
	return d


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_d = Control.new()
	_d.set_anchors_preset(Control.PRESET_FULL_RECT)
	_d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_d.draw.connect(_dessiner)
	add_child(_d)
	_v = _d.get_viewport_rect().size


## Des lignes brisées traversent l'image ; chacune coupe en deux tout ce qu'elle rencontre
func _decouper(coupes: int) -> void:
	_h.randomize()
	var pieces: Array = [PackedVector2Array([Vector2(-8, -8), Vector2(_v.x + 8, -8), _v + Vector2(8, 8), Vector2(-8, _v.y + 8)])]
	var c := _v * Vector2(_h.randf_range(0.42, 0.58), _h.randf_range(0.38, 0.55))
	var a0 := _h.randf_range(0.2, 0.7)
	for i in coupes:
		var d := Vector2.from_angle(a0 + i * PI / coupes + _h.randf_range(-0.16, 0.16))
		var n := d.orthogonal()
		var o := c + n * _h.randf_range(-70.0, 70.0)
		var bord := PackedVector2Array()
		for k in 61:
			var u := (k - 30) * 48.0
			bord.append(o + d * (u + _h.randf_range(-12, 12)) + n * (_h.randf_range(-13, 13) + 26.0 * sin(u * 0.006 + i * 2.0)))
		var moitie := bord.duplicate()
		moitie.append(o + d * 3000.0 + n * 4000.0)
		moitie.append(o - d * 3000.0 + n * 4000.0)
		var suite: Array = []
		for p in pieces:
			for q in Geometry2D.intersect_polygons(p, moitie) + Geometry2D.clip_polygons(p, moitie):
				if q.size() >= 3 and not Geometry2D.is_polygon_clockwise(q):
					suite.append(q)
		pieces = suite
	for p: PackedVector2Array in pieces:
		var m := Vector2.ZERO
		for q in p:
			m += q
		m /= p.size()
		var dehors := (m - c).normalized()
		var local := PackedVector2Array()
		for q in p:
			local.append(q - m)
		var papier := local
		var g := Geometry2D.offset_polygon(local, 7.0)      # le papier dépasse de l'image, tout autour
		if not g.is_empty():
			papier = Decoupe.froisser(g[0], _h.randi() % 999, 4.0)
			for essai: PackedVector2Array in [g[0], local]:      # froissé, un bord très fin peut se croiser : on le garde alors lisse
				if Geometry2D.triangulate_polygon(papier).is_empty():
					papier = essai
		_l.append([local, papier, m, dehors * _h.randf_range(500, 1100) + Vector2(0, _h.randf_range(-260, 60)), _h.randf_range(-1.6, 1.6), _h.randf_range(0.0, 0.22)])


func ceder(duree := 0.7) -> void:
	if _t < 0.0:
		_t = 0.0
		_duree = duree


func _process(dt: float) -> void:
	if _t >= 0.0:
		_t += dt
		if _t > _duree * 1.25:
			queue_free()
			return
	_d.queue_redraw()


func _dessiner() -> void:
	if _tex == null:
		return
	for x in _l:
		var u := clampf((_t / _duree - float(x[5])) / 0.95, 0.0, 1.0) if _t >= 0.0 else 0.0
		var m: Vector2 = x[2]
		var ecart: Vector2 = (x[3] as Vector2).normalized() * 9.0 * tension + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 1.6 * tension
		var p := m + ecart + (x[3] as Vector2) * u * _duree * 1.5 + Vector2(0, 2600.0) * u * u * _duree
		var e := 1.0 + 0.55 * u * (1.0 if float(x[4]) > 0.0 else -0.35)
		var trans := Transform2D(float(x[4]) * u * 1.2, Vector2(e, e * (1.0 - 0.45 * u * absf(float(x[4])))), 0.0, p)
		if u > 0.0 or tension > 0.02:
			_d.draw_set_transform_matrix(trans.translated(Vector2(10, 14)))
			_d.draw_colored_polygon(x[1], Color(0, 0, 0, 0.3 * (1.0 - u)))
			_d.draw_set_transform_matrix(trans)
			_d.draw_colored_polygon(x[1], BORD)
		_d.draw_set_transform_matrix(trans)
		var uv := PackedVector2Array()
		for q in x[0]:
			uv.append((q + m) / _v)
		_d.draw_colored_polygon(x[0], Color.WHITE, uv, _tex)
	_d.draw_set_transform_matrix(Transform2D.IDENTITY)
