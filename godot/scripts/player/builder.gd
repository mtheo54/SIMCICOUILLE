class_name Builder
extends Node3D
## Outils de construction dans son propre quartier : poser des bâtiments (avec aperçu et rotation),
## tracer routes et chemins (glisser), planter des arbres (pinceau), effacer, déménager son quartier.

signal tool_changed(tool: String)
signal info(text: String)

var world: Node3D
var tool := "look"
var building_id := ""
var rot := 0
var tree_sp := "hetre"

var _ghost: Node3D
var _ghost_id := ""
var _marks: MultiMeshInstance3D
var _plot_mark: MeshInstance3D
var _plot_mat: StandardMaterial3D
var _drag := false
var _drag_start := Vector2i(-1, -1)
var _hover := Vector2i(-1, -1)
var _hover_ok := false
var _painted := {}

const OK_COL := Color(0.35, 1.0, 0.5, 0.45)
const BAD_COL := Color(1.0, 0.3, 0.3, 0.5)
const ERASE_COL := Color(1.0, 0.55, 0.2, 0.5)


func _ready() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var pm := PlaneMesh.new()
	pm.size = Vector2(Game.TILE - 0.4, Game.TILE - 0.4)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.no_depth_test = false
	pm.material = m
	mm.mesh = pm
	mm.instance_count = 1200
	mm.visible_instance_count = 0
	_marks = MultiMeshInstance3D.new()
	_marks.multimesh = mm
	_marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_marks)
	_plot_mark = MeshInstance3D.new()
	var pp := PlaneMesh.new()
	pp.size = Vector2(Game.PLOT, Game.PLOT)
	var pmat := m.duplicate()
	pmat.albedo_color = Color(1, 1, 1, 1)
	pp.material = pmat
	_plot_mat = pmat
	_plot_mark.mesh = pp
	_plot_mark.visible = false
	_plot_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_plot_mark)


func set_tool(t: String) -> void:
	if t != tool:
		Sfx.ui("ui_switch")
	tool = t
	_drag = false
	_clear_ghost()
	_marks.multimesh.visible_instance_count = 0
	_plot_mark.visible = false
	tool_changed.emit(t)


func choose_building(id: String) -> void:
	building_id = id
	set_tool("build")


func district() -> District:
	return world.districts.get(Game.me)


# ---------------------------------------------------------------- souris -> tuile
func _ground_point() -> Variant:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return null
	var mp := get_viewport().get_mouse_position()
	var o := cam.project_ray_origin(mp)
	var d := cam.project_ray_normal(mp)
	if absf(d.y) < 0.0001:
		return null
	var t := (Game.CITY_H - o.y) / d.y
	if t < 0.0:
		return null
	return o + d * t


func _tile_of(p: Vector3) -> Vector2i:
	var dist := district()
	var local := p - dist.position
	return Vector2i(int(floor(local.x / Game.TILE + District.N * 0.5)), int(floor(local.z / Game.TILE + District.N * 0.5)))


func _in_plot(t: Vector2i) -> bool:
	return t.x >= 0 and t.y >= 0 and t.x < District.N and t.y < District.N


# ---------------------------------------------------------------- entrée
func _unhandled_input(e: InputEvent) -> void:
	if tool == "look" or tool == "walk":
		return
	if e is InputEventKey and e.pressed and not e.echo:
		var k := (e as InputEventKey).physical_keycode
		if k == KEY_R:
			rot = (rot + 1) % 4
			Sfx.play("rotate")
			_update_hover()
		elif k == KEY_ESCAPE:
			set_tool("look")
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_press()
			else:
				_release()
			get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion:
		_update_hover()
		if _drag and (tool == "tree" or tool == "erase"):
			_paint(_hover)


func _press() -> void:
	_update_hover()
	match tool:
		"build":
			if _hover_ok:
				var it := {"t": "b", "id": building_id, "x": _hover.x, "z": _hover.y, "r": rot}
				if district().add_item(it):
					Sfx.play("build")
					_changed("Bâtiment posé : " + str(Game.cat_by_id[building_id].name))
			else:
				Sfx.play("deny")
		"road", "path":
			if _in_plot(_hover):
				_drag = true
				_drag_start = _hover
				_update_hover()
		"tree", "erase":
			_drag = true
			_painted.clear()
			_paint(_hover)
		"move":
			var s: Variant = _slot_under_mouse()
			if s != null and Game.slot_free(s):
				Game.move_member(Game.me, s)
				world.relocate(Game.me)
				Sfx.play("move")
				_changed("Quartier déménagé")
				set_tool("look")


func _release() -> void:
	if not _drag:
		return
	_drag = false
	if tool == "road" or tool == "path":
		var dist := district()
		var n := 0
		for t in _line(_drag_start, _hover):
			if dist.can_place(t.x, t.y, Vector2i.ONE):
				dist.items().append({"t": tool, "x": t.x, "z": t.y})
				n += 1
		if n > 0:
			Sfx.play("road")
			dist.rebuild()
			_changed("%d tuile(s) de %s" % [n, "route" if tool == "road" else "chemin"])
	elif tool == "tree" or tool == "erase":
		if not _painted.is_empty():
			_changed("%d %s" % [_painted.size(), "arbre(s) planté(s)" if tool == "tree" else "élément(s) effacé(s)"])
	_update_hover()


func _paint(t: Vector2i) -> void:
	if not _in_plot(t) or _painted.has(t):
		return
	var dist := district()
	if tool == "tree":
		if dist.can_place(t.x, t.y, Vector2i.ONE):
			dist.add_item({"t": "tree", "sp": tree_sp, "x": t.x, "z": t.y})
			_painted[t] = true
			Sfx.play("tree", 0.15)
	elif tool == "erase":
		if dist.remove_at(t.x, t.y):
			_painted[t] = true
			Sfx.play("erase", 0.12)


## Tracé en L : d'abord le long de l'axe le plus long, puis l'autre.
func _line(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	b = Vector2i(clampi(b.x, 0, District.N - 1), clampi(b.y, 0, District.N - 1))
	var corner := Vector2i(b.x, a.y) if absi(b.x - a.x) >= absi(b.y - a.y) else Vector2i(a.x, b.y)
	for seg in [[a, corner], [corner, b]]:
		var p: Vector2i = seg[0]
		var q: Vector2i = seg[1]
		var step := (q - p).sign()
		out.append(p)
		while p != q:
			p += step
			out.append(p)
	return out


func _changed(msg: String) -> void:
	Game.save()
	Game.layout_changed.emit(Game.me)
	info.emit(msg)


# ---------------------------------------------------------------- aperçu
func _process(_dt: float) -> void:
	if tool != "look" and tool != "walk":
		_update_hover()


func _update_hover() -> void:
	var p = _ground_point()
	if p == null or district() == null:
		return
	var dist := district()
	if tool == "move":
		_show_move(p)
		return
	_hover = _tile_of(p)
	var marks: Array = []   # [tuile, couleur]
	match tool:
		"build":
			var it := {"t": "b", "id": building_id, "r": rot}
			var fp := District.footprint(it)
			# la souris vise le centre de l'emprise
			_hover -= Vector2i((fp.x - 1) / 2, (fp.y - 1) / 2)
			_hover_ok = dist.can_place(_hover.x, _hover.y, fp)
			for dx in fp.x:
				for dz in fp.y:
					marks.append([_hover + Vector2i(dx, dz), OK_COL if _hover_ok else BAD_COL])
			_place_ghost(dist.position + District.tile_center(_hover.x, _hover.y, fp.x, fp.y), fp)
		"road", "path":
			if _drag:
				for t in _line(_drag_start, _hover):
					marks.append([t, OK_COL if dist.can_place(t.x, t.y, Vector2i.ONE) else BAD_COL])
			elif _in_plot(_hover):
				marks.append([_hover, OK_COL if dist.can_place(_hover.x, _hover.y, Vector2i.ONE) else BAD_COL])
		"tree":
			if _in_plot(_hover):
				marks.append([_hover, OK_COL if dist.can_place(_hover.x, _hover.y, Vector2i.ONE) else BAD_COL])
		"erase":
			if _in_plot(_hover):
				var it2 := dist.item_at(_hover.x, _hover.y)
				if it2.is_empty():
					marks.append([_hover, Color(1, 1, 1, 0.25)])
				else:
					var fp2 := District.footprint(it2)
					for dx in fp2.x:
						for dz in fp2.y:
							marks.append([Vector2i(int(it2.x) + dx, int(it2.z) + dz), ERASE_COL])
	var mm := _marks.multimesh
	var n := mini(marks.size(), mm.instance_count)
	for i in n:
		var t: Vector2i = marks[i][0]
		var c := dist.position + District.tile_center(t.x, t.y) + Vector3(0, 0.35, 0)
		mm.set_instance_transform(i, Transform3D(Basis(), c))
		mm.set_instance_color(i, marks[i][1])
	mm.visible_instance_count = n


func _place_ghost(pos: Vector3, _fp: Vector2i) -> void:
	if _ghost_id != building_id:
		_clear_ghost()
		var node := District.instance_building(building_id)
		if node == null:
			return
		_ghost = Node3D.new()
		_ghost.add_child(node)
		add_child(_ghost)
		_ghost_id = building_id
		_set_transparency(_ghost, 0.35)
	_ghost.position = pos
	_ghost.rotation.y = rot * PI * 0.5


func _set_transparency(n: Node, a: float) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).transparency = a
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_set_transparency(c, a)


func _clear_ghost() -> void:
	if _ghost:
		_ghost.queue_free()
	_ghost = null
	_ghost_id = ""


# ---------------------------------------------------------------- déménagement
func _slot_under_mouse() -> Variant:
	var p = _ground_point()
	if p == null:
		return null
	var s := Vector2i(roundi(p.x / Game.PITCH), roundi(p.z / Game.PITCH))
	if absi(s.x) > Game.GRID or absi(s.y) > Game.GRID:
		return null
	return s


func _show_move(_p: Vector3) -> void:
	_marks.multimesh.visible_instance_count = 0
	var s = _slot_under_mouse()
	if s == null:
		_plot_mark.visible = false
		return
	_plot_mark.visible = true
	_plot_mark.position = Game.slot_center(s) + Vector3(0, 0.4, 0)
	var ok := Game.slot_free(s)
	var col := OK_COL if ok else BAD_COL
	_plot_mat.albedo_color = Color(col.r, col.g, col.b, 0.3)
