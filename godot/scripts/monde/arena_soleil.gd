class_name ArenaSoleil
extends Arene
## Chez Monsieur Soleil : un cadran solaire de marbre posé sur la mer de nuages. La lumière suit l'heure du combat (passer_a).
## À midi des colonnes se lèvent : leur ombre est le seul abri.

const LUMIERES := [                       # [angle du soleil, couleur, force, ambiance, force de l'ambiance, brume]
	[Vector3(-0.22, 0.6, 0), Color(1.0, 0.68, 0.52), 1.5, Color(0.62, 0.52, 0.72), 0.55, Color(0.9, 0.55, 0.5)],
	[Vector3(-0.75, 0.6, 0), Color(1.0, 0.94, 0.84), 1.6, Color(0.55, 0.66, 0.9), 0.55, Color(0.68, 0.8, 0.95)],
	[Vector3(-1.45, 0.4, 0), Color(1.0, 0.98, 0.92), 1.9, Color(0.72, 0.78, 0.9), 0.5, Color(0.95, 0.93, 0.88)],
	[Vector3(-0.16, -0.8, 0), Color(1.0, 0.45, 0.18), 2.0, Color(0.5, 0.3, 0.5), 0.5, Color(0.95, 0.36, 0.14)],
	[Vector3(-0.7, 0.1, 0), Color(0.6, 0.66, 1.0), 0.5, Color(0.26, 0.26, 0.46), 0.6, Color(0.07, 0.05, 0.13)],
	[Vector3(-0.9, 0.5, 0), Color(0.62, 0.72, 1.0), 0.7, Color(0.3, 0.36, 0.6), 0.6, Color(0.08, 0.11, 0.25)],
]

var _ciel: ShaderMaterial
var _jour := 0.0
var _but := 0
var _so_: DirectionalLight3D
var _cols: Array[Node3D] = []
var _levees := 0
var _lignes: StandardMaterial3D


func centre() -> Vector3:
	return Vector3(-6000, 1500, 0)


func _batir() -> void:
	env = Cite.environnement()
	_ciel = ShaderMaterial.new()
	_ciel.shader = load("res://shaders/ciel_soleil.gdshader")
	env.sky = env.sky.duplicate()
	env.sky.sky_material = _ciel
	env.tonemap_exposure = 1.0
	env.fog_density = 0.0004
	env.glow_bloom = 0.02
	env.ssao_enabled = true
	var marbre := StandardMaterial3D.new()
	marbre.albedo_color = Color(0.86, 0.82, 0.76)
	marbre.roughness = 0.42
	var veine := NoiseTexture2D.new()
	veine.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.008
	fn.domain_warp_enabled = true
	fn.domain_warp_amplitude = 40.0
	fn.fractal_octaves = 5
	veine.noise = fn
	var gr := Gradient.new()
	gr.set_color(0, Color(0.6, 0.55, 0.52))
	gr.add_point(0.42, Color(0.9, 0.87, 0.82))
	gr.set_color(gr.get_point_count() - 1, Color(1.0, 0.98, 0.95))
	veine.color_ramp = gr
	marbre.albedo_texture = veine
	marbre.uv1_triplanar = true
	marbre.uv1_scale = Vector3.ONE * 0.05
	var sombre := marbre.duplicate() as StandardMaterial3D
	sombre.albedo_color = Color(0.5, 0.45, 0.46)
	var or_ := Reveil._metal(Color(1.0, 0.72, 0.26), 0.55, 0.28)
	_lignes = StandardMaterial3D.new()
	_lignes.albedo_color = Color(0.75, 0.48, 0.14)
	_lignes.metallic = 0.5
	_lignes.roughness = 0.35
	_lignes.emission_enabled = true
	_lignes.emission = Color(1.0, 0.62, 0.2)
	_lignes.emission_energy_multiplier = 0.15
	_poser(Reveil._tube(rayon + 2.0, 2.2, rayon - 0.5, 96), marbre, Vector3(0, -1.1, 0))
	_poser(Reveil._tube(rayon - 2.0, 4.0, 10.0, 96), sombre, Vector3(0, -4.2, 0))
	_poser(Reveil._tube(10.0, 9.0, 0.4, 64), marbre, Vector3(0, -10.5, 0))
	_poser(Reveil._tore(rayon + 1.0, rayon + 2.1), or_, Vector3.ZERO)
	for r in [rayon - 6.5, 6.5]:
		_poser(Reveil._tore(r, r + 0.14), _lignes, Vector3.ZERO)
	# les lignes d'heures d'un cadran solaire, toutes tirées du même point
	var romains := ["VI", "VII", "VIII", "IX", "X", "XI", "XII", "I", "II", "III", "IV", "V", "VI"]
	for i in 13:
		var a := lerpf(-PI * 0.5, PI * 0.5, i / 12.0)
		var d := Vector3(sin(a), 0, -cos(a))
		var l := _poser(Reveil._boite(0.1 if i % 3 else 0.22, 0.03, rayon - 13.0), _lignes, d * (6.5 + (rayon - 13.0) * 0.5) + Vector3.UP * 0.01)
		l.rotation.y = -a
		var t := TextMesh.new()
		t.font = ThemeOnirique.gras()
		t.text = romains[i]
		t.font_size = 64
		t.pixel_size = 0.03
		t.depth = 0.04
		var m := _poser(t, _lignes, d * (rayon - 3.6) + Vector3.UP * 0.02)
		m.basis = Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, -PI * 0.5)
	for i in 24:
		var a := i * TAU / 24.0
		var m := _poser(Reveil._boite(0.5, 0.03, 0.5), _lignes, Vector3(sin(a), 0, -cos(a)) * (rayon + 0.1) + Vector3.UP * 0.01)
		m.rotation.y = -a + PI * 0.25
	# l'aiguille du cadran : cassée net, le reste couché dans les nuages
	var p := PrismMesh.new()
	p.size = Vector3(13.0, 8.0, 0.9)
	p.left_to_right = 0.0
	var g := _poser(p, or_, Vector3(0, 3.6, -rayon - 9.0))
	g.rotation.y = PI * 0.5
	for i in 7:
		var a := lerpf(0.9, TAU - 0.9, i / 6.0)
		var f := _poser(Reveil._tube(1.6 + (i % 3) * 0.7, 9.0 + (i * 5) % 7, 1.3), marbre if i % 2 else sombre, Vector3(sin(a), 0, -cos(a)) * (rayon + 12.0 + (i * 7) % 11) + Vector3(0, -3.0 - (i * 3) % 6, 0))
		f.rotation = Vector3(0.18 * sin(i * 2.3), i, 0.2 * cos(i * 1.7))
	var s := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(80, 4, 80)
	cs.shape = b
	cs.position.y = -2.0
	s.add_child(cs)
	add_child(s)
	for i in 5:
		_cols.append(_colonne(marbre, or_))


func _poser(m: Mesh, mat: Material, p: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = p
	add_child(mi)
	return mi


func _colonne(marbre: Material, or_: Material) -> Node3D:
	var n := AnimatableBody3D.new()
	n.sync_to_physics = false
	add_child(n)
	for x in [[Reveil._tube(1.1, 7.0, 1.0, 20), marbre, 3.5], [Reveil._tube(1.45, 0.5, 1.45, 20), or_, 0.25], [Reveil._tube(1.2, 0.6, 1.55, 20), or_, 7.2]]:
		var mi := MeshInstance3D.new()
		mi.mesh = x[0]
		mi.material_override = x[1]
		mi.position.y = x[2]
		n.add_child(mi)
	var cs := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = 1.15
	c.height = 7.5
	cs.shape = c
	cs.position.y = 3.75
	n.add_child(cs)
	n.position.y = -9.0
	n.visible = false
	return n


## n colonnes sortent du marbre, jamais deux fois à la même place
func lever_colonnes(n: int) -> void:
	_levees = mini(n, _cols.size())
	var a0 := randf() * TAU
	for i in _levees:
		var a := a0 + i * TAU / _levees + randf_range(-0.25, 0.25)
		var c := _cols[i]
		c.visible = true
		c.position = Vector3(sin(a) * randf_range(9.0, 14.0), -9.0, -cos(a) * 11.5)
		var tw := c.create_tween()
		tw.tween_interval(i * 0.07)
		tw.tween_property(c, "position:y", 0.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Danger.zone(self, centre() + Vector3(c.position.x, 0, c.position.z), 1.6, 0.35, 0.0, heros)
	Bruits.jouer(heros, "choc", centre(), 0.5, 6.0)


func colonnes() -> Array:
	var l := []
	for i in _levees:
		l.append([centre() + Vector3(_cols[i].position.x, 0, _cols[i].position.z), 1.15])
	return l


func coucher_colonnes() -> void:
	_levees = 0
	for c in _cols:
		if c.visible:
			var tw := c.create_tween()
			tw.tween_property(c, "position:y", -9.0, 0.7).set_ease(Tween.EASE_IN)
			tw.tween_callback(c.set_visible.bind(false))


func passer_a(i: int) -> void:
	_but = i
	if i != 2:
		coucher_colonnes()


func _eclairer(so: DirectionalLight3D) -> void:
	_so_ = so
	so.directional_shadow_max_distance = 90.0
	_teinter(0.0)


func _teinter(j: float) -> void:
	var a: Array = LUMIERES[clampi(floori(j), 0, 5)]
	var b: Array = LUMIERES[clampi(floori(j) + 1, 0, 5)]
	var u := j - floorf(j)
	_so_.rotation = (a[0] as Vector3).lerp(b[0], u)
	_so_.light_color = (a[1] as Color).lerp(b[1], u)
	_so_.light_energy = lerpf(a[2], b[2], u)
	env.ambient_light_color = (a[3] as Color).lerp(b[3], u)
	env.ambient_light_energy = lerpf(a[4], b[4], u)
	env.fog_light_color = (a[5] as Color).lerp(b[5], u)
	_ciel.set_shader_parameter("jour", j)
	_lignes.emission_energy_multiplier = 0.15 + 1.6 * clampf(j - 3.0, 0.0, 1.0)


func _creer_boss() -> Boss:
	_but = 0
	_jour = 0.0
	if _so_:
		_teinter(0.0)
	coucher_colonnes()
	return BossSoleil.new()


func _vivre(dt: float) -> void:
	if absf(_jour - _but) > 0.001:
		_jour = move_toward(_jour, _but, dt * (0.55 if _but < 5 else 0.3))
		_teinter(_jour)


func _recul() -> float:
	return 3.4


func _presenter() -> void:
	await monde.trame.scene("LE CADRAN", global_transform, [
		[Vector3(9, 7.0, 36), Vector3(3, 4.0, 30), Vector3(0, 3, -10)],
		[Vector3(-4, 1.6, 7), Vector3(-2.6, 2.4, 6), Vector3(0, 4.6, 0)],
		[Vector3(1.6, 5.4, 4.6), Vector3(1.2, 5.2, 4.0), Vector3(0, 5.0, 0)]],
		["Il n'y a pas d'ombre, ici. Il n'y en a jamais eu.", "« Ah. Quelqu'un. Asseyez-vous, je vous prie. Il n'y a pas de chaise. »", "« Vous avez couché mon frère. C'est gentil. Moi, voyez-vous, je ne me couche pas. »"] if monde.combat.boss_vaincus.has("lune") else ["Il n'y a pas d'ombre, ici. Il n'y en a jamais eu.", "« Ah. Quelqu'un. Asseyez-vous, je vous prie. Il n'y a pas de chaise. »", "« On me dit qu'il faut dormir. Je n'ai jamais essayé. »"])


## Il ne meurt pas : il se couche. Pour la première fois.
func _finir() -> void:
	var ici := global_transform
	if is_instance_valid(boss):              # là où il s'est couché
		ici.origin = Vector3(boss.global_position.x, centre().y, boss.global_position.z)
	await monde.trame.scene("LE SOIR", ici, [
		[Vector3(5, 2.2, 8), Vector3(3.6, 1.8, 6.6), Vector3(0, 0.8, 0)],
		[Vector3(0, 3.0, 12), Vector3(0, 3.4, 13), Vector3(0, 10.0, -8)]],
		["« Tiens. Il y a des étoiles. Depuis le temps, personne ne m'avait rien dit. »", "« C'est joli, la nuit. Réveillez-moi demain. »"])
	monde.ecran.message("Cœur de Soleil : un nouveau cœur t'attend à l'atelier d'armes", Color(1.0, 0.8, 0.3))
	sortir()
