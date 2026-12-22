extends Node
## Autoload `Sfx` : bruitages du jeu.
## Les sons viennent du pack « Cymatics - Ultimate Percussion Vol 1 », copiés dans assets/audio/cymatics/
## par tools/import_cymatics.py (ils ne sont pas dans le dépôt Git : licence non redistribuable).
## S'ils sont absents, toutes les fonctions ne font simplement rien.
##
## Un « groupe » est un préfixe : play("tree") tire au hasard parmi tree_1.wav, tree_2.wav…

const DIR := "res://assets/audio/cymatics/"

# volume de chaque groupe (dB) : les échantillons du pack n'ont pas tous le même niveau
const VOL := {
	"ui_tap": -10.0, "ui_switch": -14.0, "chime": -6.0,
	"build": -9.0, "road": -12.0, "tree": -6.0, "erase": -8.0, "move": -6.0, "rotate": -10.0, "deny": -12.0,
	"step": -7.0, "land": -6.0, "car_in": -8.0, "car_out": -8.0, "plaza": -4.0,
}

var _groups := {}                 # groupe -> Array[AudioStream]
var _flat: Array[AudioStreamPlayer] = []
var _spatial: Array[AudioStreamPlayer3D] = []
var _next_flat := 0
var _next_spatial := 0
var _last_ui := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 2024
	var n := _load_all()
	if n == 0:
		print("Sons : pack Cymatics absent (voir tools/import_cymatics.py), jeu sans bruitages")
		return
	print("Sons : %d bruitages Cymatics" % n)
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = "Interface"
		add_child(p)
		_flat.append(p)
	for i in 12:
		var p3 := AudioStreamPlayer3D.new()
		p3.bus = "Effets"
		p3.unit_size = 6.0
		p3.max_distance = 60.0
		add_child(p3)
		_spatial.append(p3)
	# tous les boutons de l'interface font un petit « tac »
	get_tree().node_added.connect(_on_node_added)


func _load_all() -> int:
	var d := DirAccess.open(DIR)
	if d == null:
		return 0
	var n := 0
	for f in d.get_files():
		var file := f.trim_suffix(".import").trim_suffix(".remap")
		if not file.ends_with(".wav") or not ResourceLoader.exists(DIR + file):
			continue
		var g := file.get_basename()
		g = g.substr(0, g.rfind("_"))
		if not _groups.has(g):
			_groups[g] = []
		var list: Array = _groups[g]
		if list.any(func(s: AudioStream) -> bool: return s.resource_path == DIR + file):
			continue
		list.append(load(DIR + file))
		n += 1
	return n


func has(group: String) -> bool:
	return _groups.has(group)


func _pick(group: String) -> AudioStream:
	var list: Array = _groups.get(group, [])
	if list.is_empty():
		return null
	return list[_rng.randi() % list.size()]


## Son « dans la tête » (interface, construction vue de haut).
func play(group: String, pitch_var := 0.08, db := 0.0) -> void:
	var s := _pick(group)
	if s == null:
		return
	var p := _flat[_next_flat]
	_next_flat = (_next_flat + 1) % _flat.size()
	p.stream = s
	p.volume_db = float(VOL.get(group, -8.0)) + db
	p.pitch_scale = 1.0 + _rng.randf_range(-pitch_var, pitch_var)
	p.play()


## Son placé dans le monde (pas, voitures).
func play_at(group: String, pos: Vector3, pitch_var := 0.1, db := 0.0) -> void:
	var s := _pick(group)
	if s == null:
		return
	var p := _spatial[_next_spatial]
	_next_spatial = (_next_spatial + 1) % _spatial.size()
	p.stream = s
	p.global_position = pos
	p.volume_db = float(VOL.get(group, -8.0)) + db
	p.pitch_scale = 1.0 + _rng.randf_range(-pitch_var, pitch_var)
	p.play()


## Sons d'interface : jamais deux à la fois (un clic sur un outil déclenche bouton + changement d'outil).
func ui(group := "ui_tap") -> void:
	var now := Time.get_ticks_msec()
	if now - _last_ui < 70:
		return
	_last_ui = now
	play(group, 0.05)


func _on_node_added(n: Node) -> void:
	if n is BaseButton:
		(n as BaseButton).pressed.connect(ui)


## Musicien de rue : enchaîne les boucles de percussions du groupe `group`, avec un silence entre deux morceaux.
func busker(parent: Node3D, pos: Vector3, group := "plaza") -> void:
	if not has(group):
		return
	var p := AudioStreamPlayer3D.new()
	p.bus = "Effets"
	p.name = "MusicienDeRue"
	p.unit_size = 10.0
	p.max_distance = 90.0
	p.volume_db = float(VOL.get(group, -6.0))
	p.attenuation_filter_cutoff_hz = 6000.0
	parent.add_child(p)
	p.position = pos
	var order: Array = (_groups[group] as Array).duplicate()
	var state := {"i": 0}
	var next := func() -> void:
		var i: int = state["i"]
		p.stream = order[i % order.size()]
		state["i"] = i + 1
		p.play()
	p.finished.connect(func() -> void:
		get_tree().create_timer(_rng.randf_range(2.5, 6.0)).timeout.connect(next))
	next.call()
