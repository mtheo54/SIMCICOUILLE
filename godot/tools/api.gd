extends SceneTree
func _init():
	for c in ["Terrain3DUtil","Terrain3DData","Terrain3DMaterial","Terrain3DTextureAsset","Terrain3D"]:
		var names := []
		for m in ClassDB.class_get_method_list(c, true): names.append(m.name)
		print(c, ": ", ", ".join(names))
	var props := []
	for p in ClassDB.class_get_property_list("Terrain3D", true): props.append(p.name)
	print("Terrain3D props: ", ", ".join(props))
	quit()
