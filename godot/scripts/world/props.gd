class_name Props
extends RefCounted
## Accessoires réalistes Poly Haven (CC0) préparés par tools/blender/prep_polyhaven.py :
## mobilier urbain (bancs, poubelles, bornes incendie, lampadaires anciens) et nature (rochers, roches moussues,
## souches, fougères, buissons). Dessinés par lots (MultiMesh) découpés en secteurs, avec une distance d'affichage.

# (« rocher » : 26 000 triangles, la réduction bute sur ses coutures ; « rocher_long » : granit orangé qui jure avec
# la montagne. Les deux ne se posent qu'à la main.)
const ROCKS := ["roche_mousse_1", "roche_mousse_2", "roche_mousse_3", "roche_mousse_4", "roche_mousse_5",
	"roche_mousse_6", "roche_mousse_7", "roche_mousse_8", "roche_mousse_9", "roche_mousse_10", "roche_mousse_11", "roche_mousse_12", "roche_mousse_13"]
const SHRUBS := ["buisson_a", "buisson_b", "buisson_c", "buisson_d"]
const FERNS := ["fougere_a", "fougere_b", "fougere_c", "fougere_d"]
# distance d'affichage par accessoire (m)
const RANGE := {"fougere": 110.0, "buisson_rampant": 110.0, "buisson": 260.0, "souche": 200.0, "roche": 450.0, "rocher": 550.0,
	"banc": 200.0, "poubelle": 150.0, "borne": 120.0, "lampadaire": 500.0}

static var _cache := {}


static func mesh(name: String) -> Mesh:
	if not _cache.has(name):
		var scene := load("res://assets/props/%s.glb" % name) as PackedScene
		var root := scene.instantiate()
		var m: Mesh
		for n in root.find_children("*", "MeshInstance3D", true, false):
			m = (n as MeshInstance3D).mesh
		root.free()
		if name.begins_with("roche"):
			# les roches moussues Poly Haven sont d'un grès clair et chaud : on les accorde à la roche grise
			# de la montagne (sinon elles ressortent en taches orangées de loin)
			m = m.duplicate()
			for i in m.get_surface_count():
				var mt := (m.surface_get_material(i) as StandardMaterial3D).duplicate() as StandardMaterial3D
				mt.albedo_color = Color(0.66, 0.66, 0.66)
				m.surface_set_material(i, mt)
		_cache[name] = m
	return _cache[name]


static func range_of(name: String) -> float:
	for k: String in RANGE:
		if name.begins_with(k):
			return RANGE[k]
	return 200.0


## items : liste de [nom, Transform3D]
static func batch(parent: Node3D, items: Array, sector := 160.0, shadows := true) -> int:
	var groups := {}
	for it in items:
		var t: Transform3D = it[1]
		var key := "%s|%d|%d" % [it[0], int(floor(t.origin.x / sector)), int(floor(t.origin.z / sector))]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(t)
	for key: String in groups:
		var nm := key.split("|")[0]
		var list: Array = groups[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh(nm)
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.visibility_range_end = range_of(nm)
		mmi.visibility_range_end_margin = 20.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		# ombres : seulement pour ce qui est gros et proche (les rochers lointains n'en ont pas besoin)
		var small := nm.begins_with("fougere") or nm.begins_with("buisson_rampant") or range_of(nm) > 400.0
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows and not small else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mmi)
	return items.size()


static func _place(name: String, p: Vector3, yaw: float, sc: float, tilt := Vector3.ZERO) -> Array:
	var b := Basis(Vector3.UP, yaw)
	if tilt != Vector3.ZERO:
		b = Basis(tilt.normalized(), tilt.length()) * b
	return [name, Transform3D(b.scaled(Vector3(sc, sc, sc)), p)]


## Nature de la campagne : sous-bois (fougères, souches, roches moussues), buissons dans les prés,
## blocs de rocher dans les pentes et sur la montagne.
static func scatter_nature(parent: Node3D, world) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var items := []
	var step := 6.0
	var z := -Land.HALF + 12.0
	while z < Land.HALF - 12.0:
		var x := -Land.HALF + 12.0
		while x < Land.HALF - 12.0:
			var px := x + rng.randf_range(-2.5, 2.5)
			var pz := z + rng.randf_range(-2.5, 2.5)
			x += step
			if not Land.is_wild(px, pz, 26.0) or Land.water_distance(px, pz) < 5.0:
				continue
			var h: float = world.ground_height(px, pz)
			var hx: float = world.ground_height(px + 2.0, pz)
			var hz: float = world.ground_height(px, pz + 2.0)
			var grad := Vector2(hx - h, hz - h) / 2.0
			var slope := grad.length()
			var tilt := Vector3(grad.y, 0, -grad.x) * 0.6      # on couche un peu l'objet dans le sens de la pente
			var dens := Land.forest_density(px, pz, h)
			var r := rng.randf()
			var yaw := rng.randf() * TAU
			if slope > 0.45 or h > 170.0:
				# pentes raides et montagne : gros blocs (souvent enfoncés), éboulis
				if r < 0.09:
					var sc := rng.randf_range(1.2, 4.5)
					var nm: String = ROCKS[rng.randi() % ROCKS.size()]
					items.append(_place(nm, Vector3(px, h - 0.35 * sc, pz), yaw, sc, tilt))
			elif dens > 0.35:
				# sous-bois
				if r < 0.42:
					# les fougères Poly Haven font 0,2 à 0,4 m : on les porte à 0,6 à 1 m, la taille d'une fougère aigle
					var sc := rng.randf_range(2.2, 3.2)
					items.append(_place(FERNS[rng.randi() % FERNS.size()], Vector3(px, h - 0.05, pz), yaw, sc, tilt))
				elif r < 0.47:
					var sc := rng.randf_range(0.8, 1.6)
					items.append(_place(ROCKS[rng.randi() % ROCKS.size()], Vector3(px, h - 0.3 * sc, pz), yaw, sc, tilt))
				elif r < 0.49:
					items.append(_place("souche", Vector3(px, h - 0.08, pz), yaw, rng.randf_range(0.8, 1.2), tilt))
				elif r < 0.53:
					items.append(_place(SHRUBS[rng.randi() % SHRUBS.size()], Vector3(px, h - 0.1, pz), yaw, rng.randf_range(0.7, 1.2), tilt))
			else:
				# prés : buissons en bouquets, quelques blocs erratiques, plantes rampantes
				var clump := (Land.forest_density(px * 1.7 + 300.0, pz * 1.7, h) + 0.15)
				if r < 0.035 * clump * 4.0:
					items.append(_place(SHRUBS[rng.randi() % SHRUBS.size()], Vector3(px, h - 0.12, pz), yaw, rng.randf_range(0.8, 1.6), tilt))
				elif r < 0.045 * clump * 4.0:
					items.append(_place("buisson_rampant", Vector3(px, h - 0.03, pz), yaw, rng.randf_range(1.5, 3.0), tilt))
				elif r < 0.05 * clump * 4.0:
					var sc := rng.randf_range(0.7, 2.0)
					items.append(_place(ROCKS[rng.randi() % ROCKS.size()], Vector3(px, h - 0.3 * sc, pz), yaw, sc, tilt))
		z += step
	return batch(parent, items, 110.0)
