class_name Vfx
extends RefCounted
## Effets visuels de l'arène : gerbes de particules GPU (feu, fumée, étincelles, magie, glace, poussière),
## flashs de lumière, ondes de choc, éclairs en zigzag. Tout est créé à la volée puis se détruit seul.

const F := preload("res://scripts/arene/flammes.gd")

static var _tex_doux: Texture2D
static var _mats := {}


## texture ronde et douce (dégradé radial) pour les particules
static func tex_doux() -> Texture2D:
	if _tex_doux == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.55))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 128
		t.height = 128
		_tex_doux = t
	return _tex_doux


## matériau de particule : additif (ce qui brille) ou mélangé (fumée, poussière)
static func mat_particule(additif: bool) -> StandardMaterial3D:
	var k := "add" if additif else "mix"
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additif else BaseMaterial3D.BLEND_MODE_MIX
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = tex_doux()
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_mats[k] = m
	return _mats[k]


static func _rampe(c0: Color, c1: Color, a0 := 1.0) -> GradientTexture1D:
	var g := Gradient.new()
	g.set_color(0, Color(c0.r, c0.g, c0.b, a0))
	g.set_color(1, Color(c1.r, c1.g, c1.b, 0.0))
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


static func _courbe(debut: float, fin: float) -> CurveTexture:
	var c := Curve.new()
	c.max_value = maxf(debut, fin) * 1.2 + 0.01
	c.add_point(Vector2(0, debut))
	c.add_point(Vector2(1, fin))
	var t := CurveTexture.new()
	t.curve = c
	return t


## Une gerbe de particules. kind : "feu", "fumee", "etincelles", "magie", "glace", "poussiere", "boule"
static func gerbe(parent: Node, pos: Vector3, kind: String, quantite := 40, echelle := 1.0, couleur := Color(1, 0.6, 0.2)) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	var quad := QuadMesh.new()
	var additif := true
	var matiere: Material = null            # le feu et la fumée ont leur shader (flammes.gd)
	var vie := 1.0
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 180.0
	match kind:
		"feu", "boule":
			pm.initial_velocity_min = 2.0 * echelle
			pm.initial_velocity_max = 7.0 * echelle
			pm.gravity = Vector3(0, 2.0, 0)
			pm.damping_min = 3.0
			pm.damping_max = 5.0
			pm.scale_min = 0.7
			pm.scale_max = 1.25
			pm.scale_curve = _courbe(0.75, 1.25)
			quad.size = Vector2.ONE * 1.5 * echelle
			matiere = F.matiere(couleur, false, 1.2)
			quantite = maxi(int(quantite * 0.6), 4)
			vie = 0.75
		"fumee":
			additif = false
			pm.initial_velocity_min = 0.5 * echelle
			pm.initial_velocity_max = 2.5 * echelle
			pm.gravity = Vector3(0, 1.2, 0)
			pm.damping_min = 0.8
			pm.damping_max = 1.4
			pm.angle_min = -180.0
			pm.angle_max = 180.0
			pm.scale_curve = _courbe(0.6, 1.6)
			quad.size = Vector2.ONE * 2.2 * echelle
			matiere = F.matiere(couleur, true)
			quantite = maxi(int(quantite * 0.7), 4)
			vie = 2.6
		"etincelles":
			pm.initial_velocity_min = 4.0 * echelle
			pm.initial_velocity_max = 14.0 * echelle
			pm.gravity = Vector3(0, -9.8, 0)
			pm.color_ramp = _rampe(Color(3.5, 2.2, 0.8), Color(1.6, 0.45, 0.08))
			pm.scale_curve = _courbe(1.0, 0.2)
			quad.size = Vector2.ONE * 0.12 * echelle
			vie = 0.9
		"magie":
			pm.initial_velocity_min = 1.0 * echelle
			pm.initial_velocity_max = 6.0 * echelle
			pm.damping_min = 2.0
			pm.damping_max = 3.0
			pm.color_ramp = _rampe(Color(couleur.r * 3.0, couleur.g * 3.0, couleur.b * 3.0), couleur)
			pm.scale_curve = _courbe(1.0, 0.0)
			quad.size = Vector2.ONE * 0.35 * echelle
			vie = 0.8
		"glace":
			pm.initial_velocity_min = 1.0
			pm.initial_velocity_max = 5.0 * echelle
			pm.gravity = Vector3(0, -3.0, 0)
			pm.color_ramp = _rampe(Color(2.2, 2.8, 3.2), Color(0.5, 0.8, 1.0))
			pm.scale_curve = _courbe(1.0, 0.3)
			quad.size = Vector2.ONE * 0.25 * echelle
			vie = 1.4
		"ninja":                                  # un nuage sombre qui gonfle vite et se dissipe aussitôt
			additif = false
			pm.initial_velocity_min = 0.6 * echelle
			pm.initial_velocity_max = 3.2 * echelle
			pm.gravity = Vector3(0, 1.6, 0)
			pm.damping_min = 2.0
			pm.damping_max = 3.5
			pm.color_ramp = _rampe(couleur, couleur.lightened(0.18), 0.9)
			pm.scale_min = 0.6
			pm.scale_max = 1.2
			pm.scale_curve = _courbe(0.7, 1.7)
			quad.size = Vector2.ONE * 1.1 * echelle
			vie = 1.0
		"poussiere":
			additif = false
			pm.direction = Vector3(0, 0.2, 0)
			pm.spread = 90.0
			pm.initial_velocity_min = 3.0 * echelle
			pm.initial_velocity_max = 9.0 * echelle
			pm.damping_min = 2.5
			pm.damping_max = 4.0
			pm.color_ramp = _rampe(Color(0.45, 0.4, 0.34), Color(0.55, 0.5, 0.45), 0.6) if not Danger.face else _rampe(Color(0.07, 0.072, 0.085), Color(0.03, 0.032, 0.04), 0.26)
			pm.scale_curve = _courbe(0.8, 2.0)
			quad.size = Vector2.ONE * 1.6 * echelle
			vie = 1.8
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.3 * echelle
	quad.material = matiere if matiere else mat_particule(additif)
	p.process_material = pm
	p.draw_pass_1 = quad
	p.amount = quantite
	p.lifetime = vie
	p.one_shot = true
	p.explosiveness = 0.95
	p.randomness = 0.6
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 80, 80))
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.get_tree().create_timer(vie + 0.5).timeout.connect(p.queue_free)
	return p


## Feu continu (objet qui brûle) : à arrêter en le supprimant.
static func feu_continu(parent: Node3D, echelle := 1.0, couleur := Color(1.0, 0.45, 0.07)) -> GPUParticles3D:
	return F.brasier(parent, echelle * 1.3, couleur, true, true, false, 0.25 * echelle)


## Flash de lumière qui s'éteint
static func flash(parent: Node, pos: Vector3, couleur: Color, energie: float, portee: float, duree := 0.5) -> void:
	var l := OmniLight3D.new()
	l.light_color = couleur
	l.light_energy = energie
	l.omni_range = portee
	l.shadow_enabled = false
	parent.add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, duree).set_ease(Tween.EASE_OUT)
	tw.tween_callback(l.queue_free)


## Matériau lumineux (émissif, sans ombrage) pour les boules d'énergie, rayons, anneaux
static func mat_lumiere(couleur: Color, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(couleur.r, couleur.g, couleur.b, alpha)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return m


## Onde de choc : anneau au sol qui s'élargit
static func onde(parent: Node, pos: Vector3, couleur: Color, rayon_fin: float, duree := 0.5, axe := Vector3.UP) -> void:
	var m := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.9
	t.outer_radius = 1.0
	t.rings = 48
	m.mesh = t
	var mat := mat_lumiere(Color(couleur.r * 2.0, couleur.g * 2.0, couleur.b * 2.0))
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	m.global_position = pos
	if axe.y < 0.9999:
		m.quaternion = Quaternion(Vector3.UP, axe) if axe.y > -0.9999 else Quaternion(Vector3.RIGHT, PI)
	m.scale = Vector3(0.2, 0.05, 0.2)
	var tw := m.create_tween().set_parallel(true)
	tw.tween_property(m, "scale", Vector3(rayon_fin, 0.05 * rayon_fin, rayon_fin), duree).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(mat, "albedo_color:a", 0.0, duree)
	tw.chain().tween_callback(m.queue_free)


## Boule d'énergie qui gonfle puis s'efface (cœur d'une explosion)
static func boule(parent: Node, pos: Vector3, couleur: Color, rayon: float, duree := 0.45) -> void:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	m.mesh = s
	var mat := mat_lumiere(Color(couleur.r * 2.4, couleur.g * 1.6, couleur.b * 1.0))
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	m.global_position = pos
	m.scale = Vector3.ONE * rayon * 0.2
	var tw := m.create_tween().set_parallel(true)
	tw.tween_property(m, "scale", Vector3.ONE * rayon, duree).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	tw.tween_property(mat, "albedo_color:a", 0.0, duree).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(m.queue_free)


## Éclair en zigzag entre deux points
static func eclair(parent: Node, a: Vector3, b: Vector3, couleur: Color, epaisseur := 0.08, duree := 0.22) -> void:
	var racine := Node3D.new()
	parent.add_child(racine)
	var pts: Array[Vector3] = []
	var n := 12
	for i in n + 1:
		var t := float(i) / n
		var p := a.lerp(b, t)
		if i > 0 and i < n:
			p += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * maxf(0.6, a.distance_to(b) * 0.022)
		pts.append(p)
	var mat := mat_lumiere(Color(couleur.r * 3.0, couleur.g * 3.0, couleur.b * 3.0))
	for i in n:
		var p0 := pts[i]
		var p1 := pts[i + 1]
		var seg := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = epaisseur
		c.bottom_radius = epaisseur
		c.height = p0.distance_to(p1)
		c.radial_segments = 6
		seg.mesh = c
		seg.material_override = mat
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		racine.add_child(seg)
		seg.global_position = (p0 + p1) * 0.5
		var dir := (p1 - p0).normalized()
		if absf(dir.dot(Vector3.UP)) < 0.999:
			seg.global_basis = Basis(Quaternion(Vector3.UP, dir))
	var tw := racine.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, duree)
	tw.tween_callback(racine.queue_free)


## Chiffre de dégâts qui monte et s'efface au-dessus d'une cible
static func nombre(parent: Node, pos: Vector3, valeur: float, couleur := Color(1.0, 0.92, 0.6)) -> void:
	if valeur < 1.0 or not Qualite.o.chiffres:
		return
	var l := Label3D.new()
	l.text = str(int(round(valeur)))
	l.font_size = 72 if valeur < 40.0 else 104
	l.outline_size = 18
	l.outline_modulate = Color(0.1, 0.02, 0.02, 0.9)
	l.modulate = couleur if valeur < 40.0 else Color(1.0, 0.45, 0.25)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = false
	l.pixel_size = 0.0085
	l.render_priority = 30
	l.outline_render_priority = 29
	parent.add_child(l)
	l.global_position = pos + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4))
	l.scale = Vector3.ONE * 0.4
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "global_position", l.global_position + Vector3.UP * 1.3, 0.9).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.35).set_delay(0.6)
	tw.tween_property(l, "outline_modulate:a", 0.0, 0.35).set_delay(0.6)
	tw.chain().tween_callback(l.queue_free)
