class_name ArenaReveil
extends Arene
## Au pied du Réveil : un cadran de pierre et de laiton posé dans le vide, l'horloge géante juste derrière, des engrenages partout.

var horloge: Reveil
var _roues: Array = []
var _rouge: OmniLight3D


func _batir() -> void:
	env = Cite.environnement()
	env.ambient_light_color = Color(0.42, 0.26, 0.4)
	env.ambient_light_energy = 0.5
	env.fog_light_color = Color(0.16, 0.035, 0.05)
	env.fog_density = 0.0035
	var ciel := ShaderMaterial.new()
	ciel.shader = load("res://shaders/cite/ciel_reveil.gdshader")
	env.sky = env.sky.duplicate()
	env.sky.sky_material = ciel
	horloge = Reveil.new()
	add_child(horloge)
	horloge.position = Vector3(0, 40, -92)
	var laiton := Reveil._metal(Color(0.78, 0.5, 0.2), 0.55, 0.36)
	var noir := Reveil._metal(Color(0.13, 0.13, 0.17), 0.35, 0.42)
	var fonte := Reveil._metal(Color(0.3, 0.3, 0.36), 0.5, 0.45)
	_poser(Reveil._tube(rayon + 1.6, 3.0, rayon - 3.0, 96), noir, Vector3(0, -1.5, 0))
	_poser(Reveil._tore(rayon + 0.5, rayon + 1.7), laiton, Vector3(0, 0, 0))
	_poser(Reveil._tube(9.0, 14.0, 2.0, 48), noir, Vector3(0, -10, 0))
	# le cadran gravé : minutes, heures en chiffres romains, deux filets
	var ambre := StandardMaterial3D.new()
	ambre.albedo_color = Color(0.9, 0.6, 0.28)
	ambre.emission_enabled = true
	ambre.emission = Color(1.0, 0.5, 0.18)
	ambre.emission_energy_multiplier = 0.9
	for i in 60:
		var a := i * TAU / 60.0
		var g := i % 5 == 0
		var m := _poser(Reveil._boite(0.34 if g else 0.12, 0.04, 2.0 if g else 0.8), ambre if g else laiton, Vector3(sin(a), 0, -cos(a)) * (rayon - 1.6) + Vector3.UP * 0.01)
		m.rotation.y = -a
	var romains := ["XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
	for i in 12:
		var a := i * TAU / 12.0
		var t := TextMesh.new()
		t.font = ThemeOnirique.gras()
		t.text = romains[i]
		t.font_size = 64
		t.pixel_size = 0.036
		t.depth = 0.04
		var m := _poser(t, ambre, Vector3(sin(a), 0, -cos(a)) * (rayon - 5.0) + Vector3.UP * 0.02)
		m.basis = Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, -PI * 0.5)
	for r in [rayon - 7.6, 8.0, 2.4]:
		_poser(Reveil._tore(r, r + 0.12), laiton, Vector3(0, 0, 0))
	var s := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(80, 4, 80)
	cs.shape = b
	cs.position.y = -2.0
	s.add_child(cs)
	add_child(s)
	# des roues dentées suspendues tout autour, sur plusieurs plans
	var h := RandomNumberGenerator.new()
	h.seed = 12
	for i in 16:
		var a := lerpf(0.75, TAU - 0.75, i / 15.0)
		var d := h.randf_range(44, 95)
		var r := h.randf_range(5, 14)
		var n := BossReveil._roue_dentee(r)
		add_child(n)
		n.position = Vector3(sin(a) * d, h.randf_range(-34, 42), -cos(a) * d)
		n.rotation = Vector3(h.randf_range(-0.3, 0.3), -a + PI * 0.5 + h.randf_range(-0.6, 0.6), h.randf_range(-0.2, 0.2))
		_roues.append([n.get_child(0), h.randf_range(-0.5, 0.5)])
	# le bord : douze bornes de fonte, une lampe sur deux
	for i in 12:
		var a := (i + 0.5) * TAU / 12.0
		var p := Vector3(sin(a), 0, -cos(a)) * (rayon + 1.1)
		_poser(Reveil._tube(0.5, 1.6, 0.36, 12), fonte, p + Vector3.UP * 0.8)
		if i % 2 == 0:
			_poser(Reveil._tube(0.3, 0.5, 0.3, 10), ambre, p + Vector3.UP * 1.8)
			var l := OmniLight3D.new()
			l.position = p * 0.96 + Vector3.UP * 2.4
			l.light_color = Color(1.0, 0.62, 0.32)
			l.light_energy = 2.4
			l.omni_range = 13.0
			add_child(l)
	_rouge = OmniLight3D.new()
	_rouge.position = Vector3(0, 16, -20)
	_rouge.light_color = Color(1.0, 0.3, 0.2)
	_rouge.light_energy = 5.0
	_rouge.omni_range = 60.0
	add_child(_rouge)


func _poser(m: Mesh, mat: Material, p: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = p
	add_child(mi)
	return mi


func _eclairer(so: DirectionalLight3D) -> void:
	so.rotation = Vector3(-0.9, 0.5, 0)
	so.light_color = Color(0.72, 0.78, 1.0)
	so.light_energy = 0.9
	so.directional_shadow_max_distance = 90.0


func _creer_boss() -> Boss:
	horloge.vie = 1.0
	horloge.marteau = 0.0
	return BossReveil.new()


func _vivre(dt: float) -> void:
	for r in _roues:
		(r[0] as Node3D).rotation.x += float(r[1]) * dt * horloge.vie
	if horloge.vie > 0.5:
		horloge.heure += dt / 60.0
	var blanc: bool = is_instance_valid(boss) and (boss as BossReveil).phase != 1
	_rouge.light_color = _rouge.light_color.lerp(Color(0.7, 0.8, 1.0) if blanc else Color(1.0, 0.3, 0.2), minf(dt * 2.0, 1.0))
	env.fog_light_color = env.fog_light_color.lerp(Color(0.05, 0.07, 0.13) if blanc else Color(0.16, 0.035, 0.05), minf(dt * 1.5, 1.0))


func _recul() -> float:
	return 2.2 if is_instance_valid(boss) and (boss as BossReveil).phase == 2 else 6.0


func _presenter() -> void:
	await monde.trame.scene("MINUIT MOINS UNE", global_transform, [
		[Vector3(0, 3.0, 34), Vector3(0, 2.4, 27), Vector3(0, 26, -80)],
		[Vector3(-13, 2.0, 13), Vector3(-10, 1.6, 11), Vector3(0, 4.5, 0)],
		[Vector3(7, 5.0, 24), Vector3(4, 3.4, 23), Vector3(0, 5, -20)]],
		["Il sonne depuis cent ans. Personne ne l'a jamais éteint.", "Son balancier pend au milieu du cadran. Il te regarde.", "Quand il s'arrête, l'œil grand ouvert : frappe."])


func _finir() -> void:
	await monde.trame.denouement()
	sortir()
