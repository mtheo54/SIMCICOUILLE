class_name Mist
extends RefCounted
## Brume locale (brouillard volumétrique de Godot, volumes FogVolume) :
##  - nappes au ras du sol dans les forêts, déchirées par un bruit 3D ;
##  - écharpes de nuages accrochées aux pentes de la montagne ;
##  - voile sur le lac et l'étang.
## Le brouillard volumétrique ne se calcule qu'autour de la caméra (voir world.gd) ; au-delà, c'est le brouillard
## de distance et d'altitude de l'environnement qui prend le relais.

static func _noise_tex(sd: int, freq: float) -> NoiseTexture3D:
	var fn := FastNoiseLite.new()
	fn.seed = sd
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = freq
	fn.fractal_octaves = 3
	var t := NoiseTexture3D.new()
	t.width = 64
	t.height = 32
	t.depth = 64
	t.seamless = true
	t.noise = fn
	# on creuse : des nappes séparées par des trouées, plutôt qu'un voile uniforme
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0))
	g.set_color(1, Color(1, 1, 1))
	g.set_offset(0, 0.42)
	g.set_offset(1, 0.78)
	t.color_ramp = g
	return t


static func _mat(density: float, falloff: float, albedo: Color, tex: NoiseTexture3D) -> FogMaterial:
	var m := FogMaterial.new()
	m.density = density
	m.height_falloff = falloff
	m.edge_fade = 0.6
	m.albedo = albedo
	m.density_texture = tex
	return m


static func build(parent: Node3D, world) -> int:
	var forest := _mat(0.07, 0.11, Color(0.86, 0.89, 0.92), _noise_tex(11, 0.045))
	var mountain := _mat(0.045, 0.035, Color(0.9, 0.92, 0.95), _noise_tex(23, 0.03))
	var water := _mat(0.09, 0.22, Color(0.9, 0.93, 0.96), _noise_tex(37, 0.05))
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	var n := 0
	var cell := 200.0
	var z := -Land.HALF + cell * 0.5
	while z < Land.HALF:
		var x := -Land.HALF + cell * 0.5
		while x < Land.HALF:
			var hs := 0.0
			var dens := 0.0
			var hmin := 1e9
			for k in 9:
				var px := x + (k % 3 - 1) * cell * 0.33
				var pz := z + (floori(k / 3.0) - 1) * cell * 0.33
				var h: float = world.ground_height(px, pz)
				hs += h
				hmin = minf(hmin, h)
				dens += Land.forest_density(px, pz, h)
			hs /= 9.0
			dens /= 9.0
			var mnt := smoothstep(-450.0, -900.0, z)
			if Land.is_wild(x, z, 40.0):
				if dens > 0.28:
					# nappe de sous-bois : dense au sol, s'éclaircit vers les cimes
					n += _volume(parent, Vector3(x, hmin + 6.0, z), Vector3(cell * 1.25, 26.0 + (hs - hmin), cell * 1.25), forest, rng)
				elif mnt > 0.4 and hs > 120.0:
					# écharpe de nuage sur la pente, à mi-hauteur du relief local
					n += _volume(parent, Vector3(x, hs + rng.randf_range(-10.0, 25.0), z), Vector3(cell * 1.4, 70.0, cell * 1.4), mountain, rng)
			x += cell
		z += cell
	for w: Array in [[Land.LAKE, Land.LAKE_R, Land.LAKE_LEVEL], [Land.POND, Land.POND_R, Land.POND_LEVEL]]:
		var c: Vector2 = w[0]
		var r: float = w[1]
		n += _volume(parent, Vector3(c.x, float(w[2]) + 2.0, c.y), Vector3(r * 2.6, 16.0, r * 2.6), water, rng)
	return n


static func _volume(parent: Node3D, pos: Vector3, size: Vector3, mat: FogMaterial, rng: RandomNumberGenerator) -> int:
	var v := FogVolume.new()
	v.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	v.size = size
	v.material = mat
	v.position = pos
	v.rotation.y = rng.randf() * TAU
	parent.add_child(v)
	return 1
