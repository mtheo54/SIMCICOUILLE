extends SceneTree
## Fabrique les arbres du jeu : godot --headless --path . -s tools/arbres/cuire.gd
## Trois maillages par espèce dans assets/monde/arbres : complet (3 600 triangles au plus), _moyen (~420), _loin (~60).
const E := preload("res://tools/arbres/especes.gd")

const N := 14

func _init() -> void:
	await process_frame
	for nom in E.ESPECES.keys() + ["sapin_neige"]:
		var a: CosmoTreeGen = E.arbre(nom)
		root.add_child(a)
		a.generate()
		var plein := _tri(a.get_meshes()[0].mesh)
		var profil := _profil(a.get_meshes()[0].mesh)
		var petit: bool = nom.begins_with("buisson")
		var vises := [8000.0 if nom == "chene_geant" else (1300.0 if petit else 3600.0), 170.0 if petit else 420.0, 34.0 if petit else (230.0 if nom == "chene_geant" else 60.0)]
		var texte := ""
		a.generate_lod = true
		for lod in 3:
			var m: ArrayMesh
			if vises[lod] >= plein:
				m = a.get_meshes(0)[0].mesh.duplicate()
			else:
				ProjectSettings.set_setting("cosmo_tree_gen/generator/lod1_ratio", vises[lod] / plein)
				a.lod_trunk_share = [0.33, 0.3, 0.5 if nom == "chene_geant" else 0.3][lod]
				a.generate()
				m = a.get_meshes(1)[0].mesh.duplicate()
			if lod > 0:
				m = _contenir(m, profil)
			for s in m.get_surface_count():
				var mat: ShaderMaterial = m.surface_get_material(s).duplicate()
				mat.set_shader_parameter("complet", 1.0 if lod == 0 else 0.0)
				if lod > 0 and mat.shader.resource_path.ends_with("feuillage.gdshader"):
					mat.set_shader_parameter("feuilles", load("res://assets/monde/arbres/bouquet%s.png" % ("_aiguilles" if nom.begins_with("sapin") else "")))
				m.surface_set_material(s, mat)
			ResourceSaver.save(m, "res://assets/monde/arbres/%s%s.res" % [nom, ["", "_moyen", "_loin"][lod]], ResourceSaver.FLAG_COMPRESS)
			texte += " %d" % _tri(m)
		print("arbre ", nom, " :", texte, " triangles, ", a.get_meshes(0)[0].mesh.get_aabb().size.snapped(Vector3.ONE * 0.1))
		a.free()
	quit()

## Rayon et axe de l'arbre complet, par tranche de hauteur
func _profil(m: ArrayMesh) -> Dictionary:
	var h := m.get_aabb().end.y
	var r := PackedFloat32Array()
	r.resize(N)
	for s in m.get_surface_count():
		for v: Vector3 in m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
			var k := clampi(int(v.y / h * N), 0, N - 1)
			r[k] = maxf(r[k], Vector2(v.x, v.z).length())
	return {"h": h, "bas": m.get_aabb().position.y, "r": r}


## Les cartes agrandies des versions simplifiées ne sortent pas de la silhouette
func _contenir(m: ArrayMesh, p: Dictionary) -> ArrayMesh:
	var n := ArrayMesh.new()
	for s in m.get_surface_count():
		var ar := m.surface_get_arrays(s)
		var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
		for i in vs.size():
			var v := vs[i]
			v.y = clampf(v.y, p.bas, p.h)
			var r: float = p.r[clampi(int(v.y / p.h * N), 0, N - 1)]
			var d := Vector2(v.x, v.z)
			if d.length() > r:
				d = d.normalized() * r
			vs[i] = Vector3(d.x, v.y, d.y)
		ar[Mesh.ARRAY_VERTEX] = vs
		n.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
		n.surface_set_material(s, m.surface_get_material(s))
	return n


func _tri(m: Mesh) -> int:
	var t := 0
	for s in m.get_surface_count():
		t += (m as ArrayMesh).surface_get_array_index_len(s) / 3
	return t
