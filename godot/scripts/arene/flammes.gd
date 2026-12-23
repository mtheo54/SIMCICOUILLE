class_name Flammes
extends RefCounted
## Tout le feu du jeu : langues déchirées à cœur blanc, volutes de fumée, braises qui tourbillonnent, lueur qui tremble.
## Dessin et code originaux. Une couleur suffit : le cœur, le corps et le bord s'en déduisent.

static var _bruit: ImageTexture
static var _mats := {}


static func bruit() -> ImageTexture:
	if _bruit == null:
		var n := FastNoiseLite.new()
		n.seed = 11
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.022
		n.fractal_octaves = 4
		n.fractal_gain = 0.5
		var im := n.get_seamless_image(192, 192)
		im.generate_mipmaps()
		_bruit = ImageTexture.create_from_image(im)
	return _bruit


## Teintes déduites d'une couleur : [cœur, corps, bord]
static func teintes(c: Color) -> Array:
	var t := c.h
	var froid := t > 0.45 and t < 0.8
	# le feu vire vers le rouge quand il refroidit ; les flammes froides, vers l'indigo
	var bord := Color.from_hsv(fposmod(t + (0.05 if froid else -0.055), 1.0), minf(c.s * 1.15, 1.0), c.v * 0.72)
	var coeur := Color.from_hsv(fposmod(t + (-0.03 if froid else 0.045), 1.0), c.s * 0.38, 1.0)
	return [coeur, c, bord]


## Couleur ramenée à un pas régulier : une charge donne des teintes continues, la réserve de matières reste petite
static func _arrondie(c: Color) -> Color:
	return Color(snappedf(c.r, 0.03125), snappedf(c.g, 0.03125), snappedf(c.b, 0.03125))


static func _teindre(m: ShaderMaterial, couleur: Color) -> void:
	var t := teintes(couleur)
	m.set_shader_parameter("coeur", t[0])
	m.set_shader_parameter("corps", t[1])
	m.set_shader_parameter("bord", t[2])


static func matiere(couleur: Color, fumee := false, allonge := 1.0, vitesse := 0.9, chaleur := 1.0) -> ShaderMaterial:
	couleur = _arrondie(couleur)
	var cle := [couleur.to_rgba32(), fumee, allonge, vitesse, chaleur]
	if not _mats.has(cle):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/flamme.gdshader")
		m.set_shader_parameter("bruit", bruit())
		_teindre(m, couleur)
		m.set_shader_parameter("fumee", 1.0 if fumee else 0.0)
		m.set_shader_parameter("allonge", allonge)
		m.set_shader_parameter("vitesse", vitesse * (0.35 if fumee else 1.0))
		m.set_shader_parameter("chaleur", chaleur)
		if fumee:
			m.render_priority = -1
		_mats[cle] = m
	return _mats[cle]


static func _courbe(pts: Array) -> CurveTexture:
	var c := Curve.new()
	for p in pts:
		c.max_value = maxf(c.max_value, p.y)
	for p in pts:
		c.add_point(p)
	var t := CurveTexture.new()
	t.curve = c
	return t


static func _systeme(parent: Node3D, m: Material, cote: float, nombre: int, vie: float, pm: ParticleProcessMaterial, taille: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * cote
	q.material = m
	p.process_material = pm
	p.draw_pass_1 = q
	p.amount = nombre
	p.lifetime = vie
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-3, -2, -3) * taille, Vector3(6, 9, 6) * taille)
	parent.add_child(p)
	return p


## Un feu qui brûle. taille : environ la hauteur des flammes en mètres ; rayon : largeur du foyer (0 : selon la taille).
## Le nœud rendu est la flamme ; fumée, braises et lueur sont ses enfants.
static func brasier(parent: Node3D, taille := 1.5, couleur := Color(1.0, 0.45, 0.07), fumee := true, braises := true, lueur := true, rayon := 0.0) -> GPUParticles3D:
	var r := rayon if rayon > 0.0 else taille * 0.07
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = r
	pm.direction = Vector3.UP
	pm.spread = 10.0
	pm.initial_velocity_min = taille * 0.65
	pm.initial_velocity_max = taille * 1.15
	pm.gravity = Vector3(0, taille * 0.55, 0)
	pm.scale_min = 0.75
	pm.scale_max = 1.2
	pm.scale_curve = _courbe([Vector2(0, 0.3), Vector2(0.45, 0.95), Vector2(1, 1.1)])
	var f := _systeme(parent, matiere(couleur, false, 1.45), taille * 0.56 + r * 0.6, 20, 1.0, pm, taille)
	f.randomness = 0.35
	if fumee:
		var ps := ParticleProcessMaterial.new()
		ps.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		ps.emission_sphere_radius = r
		ps.direction = Vector3.UP
		ps.spread = 10.0
		ps.initial_velocity_min = taille * 0.75
		ps.initial_velocity_max = taille * 1.05
		ps.gravity = Vector3(taille * 0.12, taille * 0.05, 0)
		ps.angle_min = -180.0
		ps.angle_max = 180.0
		ps.angular_velocity_min = -25.0
		ps.angular_velocity_max = 25.0
		ps.scale_curve = _courbe([Vector2(0, 0.25), Vector2(0.4, 0.75), Vector2(1, 1.45)])
		_systeme(f, matiere(couleur, true), taille * 0.75, 13, 2.1, ps, taille)
	if braises:
		var pb := ParticleProcessMaterial.new()
		pb.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pb.emission_sphere_radius = r * 1.3
		pb.direction = Vector3.UP
		pb.spread = 22.0
		pb.initial_velocity_min = taille * 0.9
		pb.initial_velocity_max = taille * 1.9
		pb.gravity = Vector3(0, taille * 0.2, 0)
		pb.turbulence_enabled = true
		pb.turbulence_noise_strength = 0.7
		pb.turbulence_noise_scale = 3.0
		pb.scale_min = 0.4
		pb.scale_max = 1.1
		pb.scale_curve = _courbe([Vector2(0, 1), Vector2(0.7, 0.8), Vector2(1, 0)])
		_systeme(f, _braise(couleur), 0.035 * sqrt(taille), 14, 1.7, pb, taille)
	if lueur:
		var l := Lueur.new()
		l.light_color = couleur.lerp(Color.WHITE, 0.15)
		l.force = 1.1 * sqrt(taille)
		l.omni_range = taille * 3.4
		l.position.y = taille * 0.45
		f.add_child(l)
	return f


static func _braise(c: Color) -> StandardMaterial3D:
	c = _arrondie(c)
	var cle := ["braise", c.to_rgba32()]
	if not _mats.has(cle):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		var k: Color = (teintes(c)[0] as Color).lerp(c, 0.5)
		m.albedo_color = Color(k.r * 1.8, k.g * 1.8, k.b * 1.8)
		_mats[cle] = m
	return _mats[cle]


## Boule de feu tenue dans la main : le nœud est de rayon 1, son échelle fait la taille ; sa couleur change d'un coup.
class Boule extends Node3D:
	var _m: ShaderMaterial
	var _noyau: MeshInstance3D
	var _mn := StandardMaterial3D.new()
	var _f: GPUParticles3D

	func _init() -> void:
		_noyau = MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.46
		sm.height = 0.92
		_noyau.mesh = sm
		_mn.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mn.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA      # sans profondeur : les langues passent devant
		_mn.render_priority = -1
		_noyau.material_override = _mn
		_noyau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_noyau)
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = 0.55
		pm.direction = Vector3.UP
		pm.spread = 35.0
		pm.initial_velocity_min = 0.8
		pm.initial_velocity_max = 2.0
		pm.gravity = Vector3(0, 2.5, 0)
		pm.scale_min = 0.75
		pm.scale_max = 1.2
		pm.scale_curve = Flammes._courbe([Vector2(0, 0.55), Vector2(0.4, 1.0), Vector2(1, 0.8)])
		_m = Flammes.matiere(Color(1.0, 0.45, 0.07), false, 1.25).duplicate()
		_m.set_shader_parameter("chaleur", 0.7)
		_f = Flammes._systeme(self, _m, 1.75, 30, 0.62, pm, 1.5)
		_f.local_coords = true                      # les langues grossissent avec la boule

	func teindre(c: Color) -> void:
		Flammes._teindre(_m, c)
		var k: Color = (Flammes.teintes(c)[0] as Color).lerp(c, 0.45)
		_mn.albedo_color = Color(k.r * 1.25, k.g * 1.25, k.b * 1.25)

	func allumer(oui: bool) -> void:
		visible = oui
		if oui:
			_f.restart()
		_f.emitting = oui


## Lumière de foyer : elle tremble sans jamais clignoter
class Lueur extends OmniLight3D:
	var force := 1.0
	var _t := randf() * 50.0

	func _process(dt: float) -> void:
		_t += dt
		light_energy = force * (1.0 + 0.16 * sin(_t * 9.1) + 0.1 * sin(_t * 17.3 + 1.0) + 0.06 * sin(_t * 31.0))


## Souffle de dragon : un jet continu qui sort serré de la gueule, s'ouvre, roule en volutes et noircit au bout.
## viser() à chaque image ; couper() arrête le jet et laisse mourir ce qui vole encore.
class Souffle extends Node3D:
	const COUCHES := 3
	var portee := 30.0
	var _jets: Array[GPUParticles3D] = []
	var _pm: Array[ParticleProcessMaterial] = []
	var _lum: Array = []
	var _ech := 1.0
	var _fin := -1.0

	## ech : rayon de la gueule en mètres
	func monter(couleur: Color, ech: float) -> void:
		_ech = ech
		top_level = true
		# le cœur, presque blanc et rapide ; le corps, qui s'ouvre ; la fumée, qui traîne derrière
		var fiches := [
			{"n": 70, "vie": 0.62, "cote": 1.5, "ouv": 2.5, "v": 1.12, "all": 2.3, "chaud": 1.35, "courbe": [Vector2(0, 0.35), Vector2(0.5, 0.9), Vector2(1, 1.1)]},
			{"n": 130, "vie": 0.85, "cote": 2.6, "ouv": 6.5, "v": 1.0, "all": 1.7, "chaud": 0.85, "courbe": [Vector2(0, 0.22), Vector2(0.4, 0.95), Vector2(1, 1.75)]},
			{"n": 46, "vie": 1.7, "cote": 3.0, "ouv": 9.0, "v": 0.72, "all": 1.0, "chaud": 1.0, "courbe": [Vector2(0, 0.15), Vector2(0.35, 0.8), Vector2(1, 2.4)]}]
		for i in COUCHES:
			var f: Dictionary = fiches[i]
			var pm := ParticleProcessMaterial.new()
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			pm.emission_sphere_radius = ech * 0.3
			pm.direction = Vector3.BACK
			pm.spread = f.ouv
			pm.particle_flag_align_y = i < 2
			pm.gravity = Vector3(0, 2.2 + i * 2.6, 0) * ech
			pm.turbulence_enabled = i > 0
			pm.turbulence_noise_strength = 0.9
			pm.turbulence_noise_scale = 2.2
			pm.turbulence_influence_min = 0.008
			pm.turbulence_influence_max = 0.03
			pm.scale_min = 0.7
			pm.scale_max = 1.25
			pm.scale_curve = Flammes._courbe(f.courbe)
			if i == 2:
				pm.angle_min = -180.0
				pm.angle_max = 180.0
				pm.angular_velocity_min = -40.0
				pm.angular_velocity_max = 40.0
			var m := Flammes.matiere(couleur, i == 2, f.all, 1.5, f.chaud).duplicate() as ShaderMaterial
			m.set_shader_parameter("jet", 1.0 if i < 2 else 0.0)
			var p := Flammes._systeme(self, m, float(f.cote) * ech, f.n, f.vie, pm, 1.0)
			p.visibility_aabb = AABB(Vector3(-20, -20, -8) * ech, Vector3(40, 40, 90) * ech)
			p.randomness = 0.25
			p.set_meta("v", f.v)
			_jets.append(p)
			_pm.append(pm)
		var pb := ParticleProcessMaterial.new()
		pb.direction = Vector3.BACK
		pb.spread = 11.0
		pb.gravity = Vector3(0, -5.0, 0)
		pb.turbulence_enabled = true
		pb.turbulence_noise_strength = 1.4
		pb.turbulence_influence_min = 0.01
		pb.turbulence_influence_max = 0.04
		pb.scale_min = 0.4
		pb.scale_max = 1.3
		pb.scale_curve = Flammes._courbe([Vector2(0, 1), Vector2(0.7, 0.8), Vector2(1, 0)])
		var b := Flammes._systeme(self, Flammes._braise(couleur), 0.11 * ech, 90, 1.5, pb, 1.0)
		b.visibility_aabb = _jets[0].visibility_aabb
		b.set_meta("v", 0.8)
		_jets.append(b)
		_pm.append(pb)
		for k in 3:
			var l := Lueur.new()
			l.light_color = couleur.lerp(Color(1.0, 0.7, 0.35), 0.35)
			l.force = [5.0, 6.0, 9.0][k]
			l.omni_range = ech * [7.0, 9.0, 12.0][k]
			add_child(l)
			_lum.append(l)

	func viser(bouche: Vector3, but: Vector3) -> void:
		var d := but - bouche
		portee = maxf(d.length(), 1.0)
		var h := Vector3.UP if absf(d.normalized().y) < 0.97 else Vector3.BACK
		global_transform = Transform3D(Basis.looking_at(d, h, true), bouche)
		for i in _jets.size():
			# la flamme arrive au bout quand elle s'éteint, un peu au-delà pour lécher le sol
			var v: float = portee * 1.12 / _jets[i].lifetime * float(_jets[i].get_meta("v")) * (1.0 if i != 2 else 1.5)
			_pm[i].initial_velocity_min = v * 0.88
			_pm[i].initial_velocity_max = v * 1.08
		for k in 3:
			(_lum[k] as Node3D).position = Vector3(0, 0.4 * _ech, portee * [0.12, 0.5, 0.92][k])

	func couper() -> void:
		if _fin < 0.0:
			_fin = 0.0
			for p in _jets:
				p.emitting = false

	func _process(dt: float) -> void:
		if _fin >= 0.0:
			_fin += dt
			for l in _lum:
				(l as Lueur).force *= exp(-dt * 6.0)
			if _fin > 2.0:
				queue_free()


## Sol qui brûle un moment après le passage du souffle, puis s'éteint
static func trainee(parent: Node3D, p: Vector3, taille: float, couleur: Color, duree := 1.6) -> void:
	var n := Node3D.new()
	parent.add_child(n)
	n.global_position = p
	var f := brasier(n, taille, couleur, true, true, false, taille * 0.35)
	var t := n.create_tween()
	t.tween_interval(duree)
	t.tween_callback(func() -> void:
		f.emitting = false
		for g in f.get_children():
			if g is GPUParticles3D:
				g.emitting = false)
	t.tween_interval(2.2)
	t.tween_callback(n.queue_free)
