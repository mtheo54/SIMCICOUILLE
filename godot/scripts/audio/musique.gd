class_name Musique
extends Node
## Musiques du jeu. Il suffit de déposer un fichier .ogg, .mp3 ou .wav dans assets/musique/ avec le bon nom :
## accueil, monde, combat, sanctuaire, envers. Un fichier absent : silence, sans erreur.

const DOSSIER := "res://assets/musique/"

static var _moi: Musique
static var _air := ""
var _a := [null, null]
var _i := 0


static func jouer(arbre: SceneTree, nom: String, fondu := 1.5) -> void:
	if nom == _air:
		return
	_air = nom
	if _moi == null or not is_instance_valid(_moi):
		_moi = Musique.new()
		_moi.process_mode = Node.PROCESS_MODE_ALWAYS
		for k in 2:
			_moi._a[k] = AudioStreamPlayer.new()
			_moi._a[k].bus = "Musique"
			_moi.add_child(_moi._a[k])
		arbre.root.add_child.call_deferred(_moi)
	_moi._passer.call_deferred(trouver(nom), fondu)


static func trouver(nom: String) -> AudioStream:
	for ext in ["ogg", "mp3", "wav"]:
		if ResourceLoader.exists(DOSSIER + nom + "." + ext):
			var s: AudioStream = load(DOSSIER + nom + "." + ext)
			if "loop" in s:
				s.set("loop", true)
			return s
	return null


func _passer(s: AudioStream, fondu: float) -> void:
	var vieux: AudioStreamPlayer = _a[_i]
	_i = 1 - _i
	var neuf: AudioStreamPlayer = _a[_i]
	var tw := create_tween().set_parallel(true)
	if vieux.playing:
		tw.tween_property(vieux, "volume_db", -60.0, fondu)
		tw.chain().tween_callback(vieux.stop)
	if s:
		neuf.stream = s
		neuf.volume_db = -40.0
		neuf.play()
		create_tween().tween_property(neuf, "volume_db", 0.0, fondu)
	elif not vieux.playing:
		tw.tween_interval(0.01)
