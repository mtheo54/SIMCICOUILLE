extends SceneTree
func _init():
	for s in ["brick-bakery-shop","eiffel-tower"]:
		var ps:PackedScene = load("res://assets/buildings/%s.glb" % s)
		if ps == null:
			print("ECHEC ", s); continue
		var n = ps.instantiate()
		var mi:MeshInstance3D = n.find_children("*","MeshInstance3D",true,false)[0]
		var mat = mi.mesh.surface_get_material(0)
		print(s, " aabb=", mi.mesh.get_aabb(), " albedo=", mat.albedo_texture != null, " normal=", mat.normal_enabled, " rough=", mat.roughness_texture != null)
	quit()
