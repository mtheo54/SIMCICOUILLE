extends Node
# tous les scripts du jeu et des essais se compilent
var rates := []
func f(d):
	for x in DirAccess.get_directories_at(d): f(d + "/" + x)
	for x in DirAccess.get_files_at(d):
		if x.ends_with(".gd") and x != "comp.gd":
			var s = load(d + "/" + x)
			if s == null or not s.can_instantiate(): rates.append(x)
func _ready():
	f("res://scripts"); f("res://tools/essais")
	print("OK   tout se compile" if rates.is_empty() else "FAUX %s" % [rates]); get_tree().quit()
