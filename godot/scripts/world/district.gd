class_name District
extends Node3D
## Le quartier d'un membre : 24 x 24 tuiles de 6 m. Contient des bâtiments du catalogue, des routes,
## des chemins piétons et des arbres. La disposition est stockée dans Game.layouts[membre] :
##   {"t":"b", "id":..., "x":..., "z":..., "r":0..3}   bâtiment (x, z = tuile du coin, r = quart de tour)
##   {"t":"road", "x":..., "z":...}                     route
##   {"t":"path", "x":..., "z":...}                     chemin
##   {"t":"tree", "sp":..., "x":..., "z":...}           arbre

const N := Game.PLOT_TILES
const T := Game.TILE

var member_id := ""
var slot := Vector2i.ZERO
var grid := {}                     # Vector2i -> index de l'élément qui occupe la tuile
var _content: Node3D
var _sign: Label3D

static var _scenes := {}
static var _offsets := {}


func setup(id: String) -> void:
	member_id = id
	slot = Game.slots[id]
	position = Game.slot_center(slot)
	name = "Quartier_" + id.validate_node_name()
	if not Game.layouts.has(id) or (Game.layouts[id] as Array).is_empty():
		Game.layouts[id] = starter_layout(Game.member(id))
	rebuild()


func items() -> Array:
	return Game.layouts[member_id]


## Coin (tuile) -> position locale du centre d'une emprise.
static func tile_center(x: float, z: float, w := 1, d := 1) -> Vector3:
	return Vector3((x + w * 0.5 - N * 0.5) * T, 0.0, (z + d * 0.5 - N * 0.5) * T)


static func footprint(it: Dictionary) -> Vector2i:
	if it.t != "b":
		return Vector2i.ONE
	var m: Dictionary = Game.cat_by_id.get(it.id, {})
	var w := int(m.get("tw", 1))
	var d := int(m.get("td", 1))
	return Vector2i(d, w) if int(it.get("r", 0)) % 2 == 1 else Vector2i(w, d)


func _index_grid() -> void:
	grid.clear()
	var list := items()
	for i in list.size():
		var it: Dictionary = list[i]
		var fp := footprint(it)
		for dx in fp.x:
			for dz in fp.y:
				grid[Vector2i(int(it.x) + dx, int(it.z) + dz)] = i


func can_place(x: int, z: int, fp: Vector2i) -> bool:
	if x < 0 or z < 0 or x + fp.x > N or z + fp.y > N:
		return false
	for dx in fp.x:
		for dz in fp.y:
			if grid.has(Vector2i(x + dx, z + dz)):
				return false
	return true


func add_item(it: Dictionary) -> bool:
	var fp := footprint(it)
	if not can_place(int(it.x), int(it.z), fp):
		return false
	items().append(it)
	rebuild()
	return true


func remove_at(x: int, z: int) -> bool:
	var k := Vector2i(x, z)
	if not grid.has(k):
		return false
	items().remove_at(grid[k])
	rebuild()
	return true


func item_at(x: int, z: int) -> Dictionary:
	var k := Vector2i(x, z)
	return items()[grid[k]] if grid.has(k) else {}


func kind_at(x: int, z: int) -> String:
	var it := item_at(x, z)
	return str(it.get("t", ""))


# ---------------------------------------------------------------- rendu
func rebuild() -> void:
	_index_grid()
	if _content:
		_content.queue_free()
	_content = Node3D.new()
	add_child(_content)
	var road := Geo.new_st()
	var curb := Geo.new_st()
	var paint := Geo.new_st()
	var path := Geo.new_st()
	var trees := []
	var rng := RandomNumberGenerator.new()
	for it in items():
		match it.t:
			"b":
				_building(it)
			"road":
				_road_tile(road, curb, paint, int(it.x), int(it.z))
			"path":
				_path_tile(path, int(it.x), int(it.z))
			"tree":
				rng.seed = hash(Vector2i(int(it.x), int(it.z)))
				var c := tile_center(int(it.x), int(it.z)) + Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-1.2, 1.2))
				var sc := rng.randf_range(0.75, 1.05) * (0.8 if str(it.sp).begins_with("sapin") else 1.0)
				trees.append([str(it.sp), Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), c)])
	Geo.commit(road, Geo.mat("road_plain"), _content, false, true)
	Geo.commit(curb, Geo.mat("curb"), _content, true, true)
	Geo.commit(paint, Geo.mat("marble"), _content, false)
	Geo.commit(path, Geo.mat("bricks"), _content, false, true)
	if not trees.is_empty():
		Trees.make_batch(_content, trees, 1000.0)
	_make_sign()
	var world := get_parent()
	if world and world.has_method("paint_district_ground"):
		world.paint_district_ground(self)


func _make_sign() -> void:
	var m := Game.member(member_id)
	var role := Game.role_of(m)
	if _sign == null:
		_sign = Label3D.new()
		_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_sign.font_size = 72
		_sign.pixel_size = 0.03
		_sign.outline_size = 18
		_sign.no_depth_test = false
		_sign.fixed_size = false
		_sign.position = Vector3(0, 34, 0)
		_sign.visibility_range_end = 900.0
		add_child(_sign)
	_sign.text = "%s\n%s · niv. %d" % [m.get("name", member_id), role.get("name", ""), int(m.get("level", 1))]
	_sign.modulate = Color.from_string(str(role.get("color", "#ffffff")), Color.WHITE).lightened(0.25)
	_sign.outline_modulate = Color(0.05, 0.04, 0.08, 0.85)


func _road_tile(road: SurfaceTool, curb: SurfaceTool, paint: SurfaceTool, x: int, z: int) -> void:
	var c := tile_center(x, z)
	var y := 0.05
	Geo.box(road, c + Vector3(0, y * 0.5, 0), Vector3(T, y, T), true)
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var linked := []
	for d: Vector2i in dirs:
		var nx := x + d.x
		var nz := z + d.y
		var to_street := nx < 0 or nz < 0 or nx >= N or nz >= N
		var link := to_street or kind_at(nx, nz) == "road"
		linked.append(link)
		var dv := Vector3(d.x, 0, d.y)
		if link:
			# marquage : tiret central vers le voisin
			Geo.box(paint, c + dv * T * 0.25 + Vector3(0, y + 0.005, 0), Vector3(0.18 if d.x == 0 else 1.6, 0.01, 1.6 if d.x == 0 else 0.18), true)
			if to_street:
				# raccord : la chaussée traverse le trottoir de la rue
				Geo.box(road, c + dv * (T * 0.5 + 1.5) + Vector3(0, 0.17, 0), Vector3(T if d.x == 0 else 3.2, 0.02, 3.2 if d.x == 0 else T), true)
		else:
			# bordure de trottoir du côté fermé
			Geo.box(curb, c + dv * (T * 0.5 - 0.25) + Vector3(0, 0.08, 0), Vector3(T if d.x == 0 else 0.5, 0.16, 0.5 if d.x == 0 else T))


func _path_tile(st: SurfaceTool, x: int, z: int) -> void:
	var c := tile_center(x, z)
	var w := 2.6
	var y := 0.07
	Geo.box(st, c + Vector3(0, y * 0.5, 0), Vector3(w, y, w), true)
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nx := x + d.x
		var nz := z + d.y
		var k := kind_at(nx, nz)
		var edge := nx < 0 or nz < 0 or nx >= N or nz >= N
		if k == "path" or k == "road" or edge:
			var dv := Vector3(d.x, 0, d.y)
			var length := T * 0.5 - w * 0.5 + (1.5 if edge else 0.0)
			var cc := c + dv * (w * 0.5 + length * 0.5) + Vector3(0, y * 0.5, 0)
			Geo.box(st, cc, Vector3(w if d.x == 0 else length, y, length if d.x == 0 else w), true)


func _building(it: Dictionary) -> void:
	var node := instance_building(str(it.id))
	if node == null:
		return
	var fp := footprint(it)
	var holder := Node3D.new()
	holder.position = tile_center(int(it.x), int(it.z), fp.x, fp.y)
	holder.rotation.y = int(it.get("r", 0)) * PI * 0.5
	holder.add_child(node)
	_content.add_child(holder)
	# collision simple (boîte) pour marcher autour des bâtiments sans passer au travers
	var m: Dictionary = Game.cat_by_id.get(it.id, {})
	var size: Array = m.get("size", [6, 6, 6])
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(float(size[0]), float(size[1]), float(size[2]))
	cs.shape = bs
	cs.position.y = float(size[1]) * 0.5
	body.add_child(cs)
	holder.add_child(body)


## Instancie un bâtiment du catalogue, recentré : base au sol, centre de l'emprise à l'origine.
static func instance_building(id: String) -> Node3D:
	if not _scenes.has(id):
		var path := "res://assets/buildings/%s.glb" % id
		if not ResourceLoader.exists(path):
			return null
		_scenes[id] = load(path)
	var node: Node3D = (_scenes[id] as PackedScene).instantiate()
	if not _offsets.has(id):
		var box := _aabb(node, Transform3D.IDENTITY)
		_offsets[id] = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
	node.position = _offsets[id]
	return node


static func _aabb(n: Node, xf: Transform3D) -> AABB:
	var t := xf
	if n is Node3D:
		t = xf * (n as Node3D).transform
	var box := AABB()
	var first := true
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		box = t * (n as MeshInstance3D).mesh.get_aabb()
		first = false
	for ch in n.get_children():
		var b := _aabb(ch, t)
		if b.size == Vector3.ZERO:
			continue
		box = b if first else box.merge(b)
		first = false
	return box


# ---------------------------------------------------------------- quartier de départ
## Disposition de départ selon le niveau : une rue en croix, des maisons, des arbres.
static func starter_layout(m: Dictionary) -> Array:
	var out: Array = []
	var level := int(m.get("level", 1))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(m.get("id", "x")))
	var mid := N / 2
	for i in N:
		out.append({"t": "road", "x": mid, "z": i})
		if i != mid:
			out.append({"t": "road", "x": i, "z": mid})
	var used := {}
	for it in out:
		used[Vector2i(int(it.x), int(it.z))] = true
	var pool := {"res": [], "com": [], "pub": [], "cul": [], "off": []}
	for b in Game.catalogue:
		if pool.has(b.cat) and int(b.tw) <= 4 and int(b.td) <= 4:
			pool[b.cat].append(b)
	var wanted := 3 + level / 3
	var placed := 0
	var tries := 0
	while placed < wanted and tries < 400:
		tries += 1
		var cat: String = "res" if rng.randf() < 0.6 else ("com" if rng.randf() < 0.6 else ["pub", "cul", "off"][rng.randi() % 3])
		if (pool[cat] as Array).is_empty():
			continue
		var b: Dictionary = pool[cat][rng.randi() % pool[cat].size()]
		var r := rng.randi() % 4
		var w := int(b.td) if r % 2 == 1 else int(b.tw)
		var d := int(b.tw) if r % 2 == 1 else int(b.td)
		# le long d'une rue : on choisit un côté de route et on colle le bâtiment
		var along := rng.randi_range(1, N - 2 - max(w, d))
		var side := rng.randi() % 4
		var x := 0
		var z := 0
		match side:
			0: x = mid + 1; z = along
			1: x = mid - w; z = along
			2: x = along; z = mid + 1
			3: x = along; z = mid - d
		var ok := x >= 0 and z >= 0 and x + w <= N and z + d <= N
		for dx in w:
			for dz in d:
				if used.has(Vector2i(x + dx, z + dz)):
					ok = false
		if not ok:
			continue
		# façade vers la rue
		r = [3, 1, 0, 2][side] if int(b.tw) == int(b.td) else r
		w = int(b.td) if r % 2 == 1 else int(b.tw)
		d = int(b.tw) if r % 2 == 1 else int(b.td)
		if side == 1:
			x = mid - w
		if side == 3:
			z = mid - d
		ok = x >= 0 and z >= 0 and x + w <= N and z + d <= N
		for dx in w:
			for dz in d:
				if used.has(Vector2i(x + dx, z + dz)):
					ok = false
		if not ok:
			continue
		for dx in w:
			for dz in d:
				used[Vector2i(x + dx, z + dz)] = true
		out.append({"t": "b", "id": b.id, "x": x, "z": z, "r": r})
		placed += 1
	# arbres en bosquets
	for k in 28:
		var x := rng.randi() % N
		var z := rng.randi() % N
		if used.has(Vector2i(x, z)):
			continue
		used[Vector2i(x, z)] = true
		out.append({"t": "tree", "sp": ["hetre", "hetre2", "jeune", "sapin"][rng.randi() % 4], "x": x, "z": z})
	return out
