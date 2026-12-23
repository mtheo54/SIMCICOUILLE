extends Node
# le module Steam répond-il ? (Steam n'est ni réveillé ni connecté) Liste ce que salon.gd appelle et vérifie que cela existe
func _ready():
	if not Engine.has_singleton("Steam"): print("module absent : voir tools/import_steam.py"); get_tree().quit(); return
	var s = Engine.get_singleton("Steam"); var p = ClassDB.instantiate("SteamMultiplayerPeer"); var t = FileAccess.get_file_as_string("res://scripts/reseau/salon.gd"); var bon = true
	var re = RegEx.create_from_string("\\b(steam|p)\\.(\\w+)(\\(|\\.connect)")
	for x in re.search_all(t):
		var o = s if x.get_string(1) == "steam" else p; var n = x.get_string(2); var ok = o.has_signal(n) if x.get_string(3) != "(" else o.has_method(n)
		if not ok: print("MANQUE ", x.get_string(1), ".", n); bon = false
	print("OK   tout ce que salon.gd appelle existe" if bon else "FAUX"); print("Steam ouvert : ", s.isSteamRunning()); print("connexion possible" if s.isSteamRunning() else "message montré : Ouvre Steam, puis reviens ici."); get_tree().quit()
