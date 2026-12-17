extends Node
## Données globales du jeu (autoload « Game ») : membres du serveur, catalogue des bâtiments,
## disposition de la ville et sauvegarde.

# --- Disposition de la ville (en mètres) ---
const TILE := 6.0                 # taille d'une tuile de quartier
const PLOT_TILES := 24            # un quartier fait 24 x 24 tuiles
const PLOT := TILE * PLOT_TILES   # 144 m
const STREET := 16.0              # largeur d'une rue (chaussée + trottoirs)
const PITCH := PLOT + STREET      # distance entre deux quartiers voisins
const GRID := 3                   # cases de -3 à 3 : grille de 7 x 7 emplacements
const CITY_H := 20.0              # altitude du plateau de la ville
const CITY_HALF := (GRID + 0.5) * PITCH  # demi-largeur de la ville
const SAVE_PATH := "user://ville.json"

var server := {}
var roles := {}
var members: Array = []
var catalogue: Array = []          # bâtiments disponibles (data/buildings.json)
var cat_by_id := {}
var me := ""                       # identifiant du membre joué
var slots := {}                    # identifiant de membre -> Vector2i (case de la grille)
var layouts := {}                  # identifiant de membre -> Array de placements

signal layout_changed(member_id: String)


func _ready() -> void:
	server = _json("res://data/server.json")
	for r in server.get("roles", []):
		roles[r.id] = r
	members = server.get("members", [])
	members.sort_custom(func(a, b): return _rank(a) < _rank(b) or (_rank(a) == _rank(b) and int(a.get("level", 0)) > int(b.get("level", 0))))
	for m in _json("res://data/buildings.json").get("models", []):
		var size: Array = m.get("size", [10, 10, 10])
		# un bâtiment doit tenir dans un quartier (sinon : stades, tours géantes, réservés à plus tard)
		var w := int(ceil(float(size[0]) / TILE))
		var d := int(ceil(float(size[2]) / TILE))
		if w > PLOT_TILES - 2 or d > PLOT_TILES - 2:
			continue
		m["tw"] = max(1, w)
		m["td"] = max(1, d)
		catalogue.append(m)
		cat_by_id[m.id] = m
	_load()
	_assign_slots()


func _json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Fichier introuvable : " + path)
		return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}


func _rank(m: Dictionary) -> int:
	return int(roles.get(m.get("role", ""), {}).get("rank", 9))


func member(id: String) -> Dictionary:
	for m in members:
		if m.id == id:
			return m
	return {}


func role_of(m: Dictionary) -> Dictionary:
	return roles.get(m.get("role", ""), {"name": "Membre", "color": "#a59fb8", "rank": 9})


func slot_center(s: Vector2i) -> Vector3:
	return Vector3(s.x * PITCH, CITY_H, s.y * PITCH)


func slot_free(s: Vector2i) -> bool:
	if s == Vector2i.ZERO or abs(s.x) > GRID or abs(s.y) > GRID:
		return false
	return not slots.values().has(s)


func owner_of(s: Vector2i) -> String:
	for id in slots:
		if slots[id] == s:
			return id
	return ""


## Place chaque membre sans emplacement sur la case libre la plus proche du centre (les plus gradés d'abord).
func _assign_slots() -> void:
	var order: Array[Vector2i] = []
	for x in range(-GRID, GRID + 1):
		for z in range(-GRID, GRID + 1):
			if x != 0 or z != 0:
				order.append(Vector2i(x, z))
	order.sort_custom(func(a, b): return _slot_score(a) < _slot_score(b))
	for m in members:
		if slots.has(m.id):
			continue
		for s in order:
			if slot_free(s):
				slots[m.id] = s
				break


func _slot_score(s: Vector2i) -> float:
	return max(abs(s.x), abs(s.y)) * 10.0 + Vector2(s).length() + (0.1 if s.y > 0 else 0.0)


func move_member(id: String, s: Vector2i) -> bool:
	if not slot_free(s):
		return false
	slots[id] = s
	save()
	return true


# --- Sauvegarde ---
func save() -> void:
	var sl := {}
	for id in slots:
		sl[id] = [slots[id].x, slots[id].y]
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"version": 1, "me": me, "slots": sl, "layouts": layouts}))


func _load() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not d is Dictionary:
		return
	me = str(d.get("me", ""))
	for id in d.get("slots", {}):
		var v = d.slots[id]
		slots[id] = Vector2i(int(v[0]), int(v[1]))
	layouts = d.get("layouts", {})
