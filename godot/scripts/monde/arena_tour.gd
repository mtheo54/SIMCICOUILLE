class_name ArenaTour
extends ArenaDragon
## Le toit de Tetsuryū : il nous a attrapé par le col et posé là. Une dalle au sommet d'une tour, la ville allumée tout en bas.
## Puis le toit se disloque au-dessus du vide ; puis il n'y a plus de tour, et une deuxième ville pend du ciel, la tête en bas.

const COTE := 15.0                       # côté d'une dalle

var _neon: StandardMaterial3D
var _rose: StandardMaterial3D
var _acier: StandardMaterial3D
var _ville: MultiMeshInstance3D
var _envers: MultiMeshInstance3D
var _fut: MeshInstance3D
var _pluie: GPUParticles3D


func _bord() -> float:
	return COTE * 1.5


func depart() -> Vector3:
	return centre() + Vector3(0, 0.3, 19.0)


func _construire() -> void:
	_matieres(Color(0.24, 0.25, 0.29), Color(0.13, 0.13, 0.17), Color(0.62, 0.4, 1.0), 2.4)
	_dessus.roughness = 0.35                 # le béton est mouillé
	_dessus.metallic = 0.1
	_neon = _lumiere(Color(0.55, 0.35, 1.0), 3.0)
	_rose = _lumiere(Color(1.0, 0.25, 0.45), 3.0)
	_acier = Reveil._metal(Color(0.3, 0.32, 0.38), 0.6, 0.4)
	for i in 9:
		var x := (i % 3 - 1) * COTE
		var z := (i / 3 - 1) * COTE
		var en_plus := []
		var murs := []
		var boite := func(t: Vector3, c: Vector3, mat: Material, solide := false) -> void:
			en_plus.append([Reveil._boite(t.x, t.y, t.z), mat, Transform3D(Basis.IDENTITY, c)])
			if solide:
				murs.append([t, c])
		# le garde-corps lumineux, côté vide ; jamais du côté où il se range (x > 0)
		if i % 3 == 0:
			boite.call(Vector3(0.12, 0.12, COTE - 0.6), Vector3(-COTE * 0.5 + 0.15, 0.1, 0), _neon)
		if i / 3 == 0:
			boite.call(Vector3(COTE - 0.6, 0.12, 0.12), Vector3(0, 0.1, -COTE * 0.5 + 0.15), _neon)
		if i % 3 == 2:
			boite.call(Vector3(0.5, 0.05, COTE - 0.6), Vector3(COTE * 0.5 - 0.6, 0.03, 0), _rose)
		if i == 0:
			boite.call(Vector3(5.0, 3.0, 3.6), Vector3(-3.4, 1.5, -3.6), _acier, true)
			for k in 2:
				en_plus.append([Reveil._tube(1.0, 0.25, 1.0, 20), _dessus, Transform3D(Basis.IDENTITY, Vector3(-4.6 + k * 2.4, 3.1, -3.6))])
		if i == 6:
			boite.call(Vector3(3.2, 2.2, 3.2), Vector3(-4.0, 1.1, 4.0), _acier, true)
			en_plus.append([Reveil._tube(0.16, 13.0, 0.06, 8), _acier, Transform3D(Basis.IDENTITY, Vector3(-4.0, 8.5, 4.0))])
			en_plus.append([Reveil._tube(0.22, 0.5, 0.22, 8), _rose, Transform3D(Basis.IDENTITY, Vector3(-4.0, 15.2, 4.0))])
		if i == 4:                             # l'aire d'atterrissage
			en_plus.append([Reveil._tore(5.6, 5.95), _lisere, Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0))])
			boite.call(Vector3(0.6, 0.05, 4.4), Vector3(-1.4, 0.03, 0), _lisere)
			boite.call(Vector3(0.6, 0.05, 4.4), Vector3(1.4, 0.03, 0), _lisere)
			boite.call(Vector3(2.4, 0.05, 0.6), Vector3(0, 0.03, 0), _lisere)
		_morceau("moyeu" if i == 4 else ("bord" if i % 2 == 0 else "milieu"), Morceaux.rectangle(COTE - 0.08, COTE - 0.08), Vector2(x, z), 0.0, i, 3.0, en_plus, murs)
	# le fût de la tour, sous le toit
	_fut = _poser(Reveil._boite(COTE * 3.0 - 2.0, 420.0, COTE * 3.0 - 2.0), _facade(1.0), Vector3(0, -214.0, 0))
	_ville = _tours(420, 1.0)
	_ville.position.y = -430.0
	_envers = _tours(420, 7.0)
	_envers.position.y = 520.0
	_envers.rotation.x = PI
	_envers.visible = false
	_pluie = _pleuvoir()
	var nuit := {"haut": Color(0.012, 0.012, 0.035), "bas": Color(0.2, 0.09, 0.24), "nuit": 0.15, "dessous_": 1.0, "astre": Vector3(0.6, 0.5, -1.0), "astre_c": Color(0.75, 0.7, 1.0), "astre_r": 0.0, "anneaux": 0.0}
	var casse := {"haut": Color(0.05, 0.01, 0.12), "bas": Color(0.45, 0.1, 0.42), "nuit": 0.6, "dessous_": 1.0, "astre": Vector3(0.6, 0.5, -1.0), "astre_c": Color(0.75, 0.6, 1.0), "astre_r": 0.0, "anneaux": 0.35}
	var fin := {"haut": Color(0.35, 0.2, 0.7), "bas": Color(0.08, 0.02, 0.14), "nuit": 1.0, "dessous_": 1.0, "astre": Vector3(0.6, 0.5, -1.0), "astre_c": Color(0.75, 0.6, 1.0), "astre_r": 0.0, "anneaux": 0.9}
	tableaux = [
		{"ciel": nuit, "lum": [Vector3(-0.9, 0.7, 0), Color(0.66, 0.7, 1.0), 1.1, Color(0.4, 0.38, 0.62), 1.0, Color(0.13, 0.07, 0.17)]},
		{"ciel": casse, "lum": [Vector3(-0.7, 1.2, 0), Color(0.95, 0.6, 1.0), 1.2, Color(0.46, 0.32, 0.62), 1.1, Color(0.2, 0.06, 0.2)],
			"folie": 0.5, "pesanteur": 0.72, "agite": 0.5, "fond": {"couleurs": 0.3}, "allure": 1.2, "alors": func() -> void: monde.ecran.message("Le toit se disloque", Color(0.7, 0.5, 1.0))},
		{"ciel": fin, "lum": [Vector3(-1.1, 0.3, 0), Color(0.8, 0.72, 1.0), 1.5, Color(0.5, 0.36, 0.75), 1.2, Color(0.2, 0.1, 0.32)],
			"folie": 0.9, "pesanteur": 0.7, "fond": {"onde": 0.12, "couleurs": 0.4}, "alors": _derniere_course}]


func _derniere_course() -> void:
	_plus_d_ile()


func tableau(i: int) -> void:
	super(i)
	_fut.visible = i == 0
	_envers.visible = i == 2
	if i == 2:
		_envers.position.y = 900.0
		create_tween().tween_property(_envers, "position:y", 500.0, 6.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _lumiere(c: Color, k: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = k
	return m


## Une façade de verre, la moitié des fenêtres allumées
func _facade(graine: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = """shader_type spatial;
uniform float graine = 0.0;
varying vec3 p;
varying vec3 nn;
varying flat float id;
varying vec3 ech;
float h(vec2 v) { uvec2 k = uvec2(ivec2(v) + 4000) * uvec2(1597334673u, 3812015801u); return float((k.x ^ k.y) * 1597334673u) / 4294967295.0; }
void vertex() {
	ech = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	p = VERTEX * ech;
	nn = abs(NORMAL);
	id = float(INSTANCE_ID) + graine * 31.0;
}
void fragment() {
	vec2 q = nn.x > 0.5 ? p.zy : p.xy;
	vec2 g = q / vec2(2.6, 3.4) + 0.5;
	vec2 i = floor(g), f = fract(g);
	float k = h(i + vec2(id * 13.0, id * 7.0));
	float etage = h(vec2(id, i.y));
	float vitre = step(0.12, f.x) * step(f.x, 0.88) * step(0.2, f.y) * step(f.y, 0.86);
	float d = clamp(-VERTEX.z / 900.0, 0.0, 1.0);
	vec3 c = mix(vec3(1.0, 0.72, 0.4), mix(vec3(0.5, 0.65, 1.0), vec3(1.0, 0.35, 0.75), step(0.5, h(vec2(id, 3.0)))), step(0.72, h(vec2(id, 9.0)) * 0.6 + k * 0.4));
	float al = step(0.6, k * 0.7 + etage * 0.4) * vitre;
	float cote = 1.0 - step(0.5, nn.y);
	ALBEDO = vec3(0.05, 0.05, 0.075);
	METALLIC = 0.3;
	ROUGHNESS = 0.35;
	float bande = step(0.8, h(vec2(id, 21.0))) * (1.0 - smoothstep(0.2, 0.5, abs(abs(nn.x > 0.5 ? p.z : p.x) - 0.42 * (nn.x > 0.5 ? ech.z : ech.x))));
	EMISSION = cote * (c * al * (0.35 + 0.8 * k) * mix(1.0, 0.7, d) + c * bande * 1.6);
}"""
	m.set_shader_parameter("graine", graine)
	return m


func _tours(n: int, graine: float) -> MultiMeshInstance3D:
	var h := RandomNumberGenerator.new()
	h.seed = int(graine) + 40
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var b := BoxMesh.new()
	mm.mesh = b
	mm.instance_count = n
	for i in n:
		var a := i * 2.39996
		var r := 90.0 + 46.0 * sqrt(float(i)) * 1.15
		var l := h.randf_range(26, 58)
		var haut_ := h.randf_range(90, 270) * (1.25 if h.randf() < 0.12 else 1.0) * (0.72 if r < 420.0 else 1.0)       # il lui faut la place de voler
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, floorf(h.randf() * 4.0) * 0.4).scaled_local(Vector3(l, haut_, l * h.randf_range(0.7, 1.2))), Vector3(cos(a) * r, haut_ * 0.5, sin(a) * r)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _facade(graine)
	add_child(mi)
	return mi


func _pleuvoir() -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.amount = 700
	g.lifetime = 0.9
	g.preprocess = 1.0
	g.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(22, 1, 22)
	pm.direction = Vector3(0.12, -1, 0)
	pm.spread = 1.0
	pm.initial_velocity_min = 24.0
	pm.initial_velocity_max = 30.0
	pm.gravity = Vector3.ZERO
	g.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.018, 0.75)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.7, 0.75, 1.0, 0.22)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	q.material = m
	g.draw_pass_1 = q
	g.visibility_aabb = AABB(Vector3(-30, -40, -30), Vector3(60, 60, 60))
	add_child(g)
	return g


func _forme(m: Morceaux.Morceau, t: float, i: int) -> Array:
	var b: Vector3 = m.n.get_meta("base")
	var k := m.i
	match i:
		1:                                     # les dalles s'écartent et flottent ; deux manquent ; celles du quai tiennent
			var e := b * (1.0 if b.x > 1.0 else 1.13)
			return [e + Vector3.UP * (sin(t * 0.55 + k * 1.7) * (0.3 if b.x > 1.0 else 1.5)), (0.0 if b.x > 1.0 else sin(t * 0.25 + k) * 0.12), k != 1 and k != 6]
		2:
			return [b, 0.0, false]
	return [b, 0.0, true]


func _physics_process(dt: float) -> void:
	super(dt)
	var b := _dragon()
	if b == null or dedans != self:
		return
	_pluie.global_position = heros.cam.global_position + Vector3.UP * 14.0 if heros.cam.current else centre() + Vector3.UP * 14.0
	if b.etat == "scene":
		var l: Array = b.get_meta("route")
		var but := centre() + (l[0] as Vector3)
		if l.size() > 1 and b._tete_p.distance_to(but) < 70.0:
			l.pop_front()
		b._vers(dt, but, b.get_meta("allure"), 0.9, 1.4)
	elif b.etat == "dort":
		b._tourner(dt, heros.global_position)


func _presenter() -> void:
	var b := _dragon()
	b.poser_le_long(centre() + Vector3(-260, -190, -300), Vector3(0.5, 0.75, 0.4).normalized())
	b.etat = "scene"
	b.set_meta("route", [Vector3(-60, 60, -190), Vector3(180, 90, -120), Vector3(240, 70, 120), Vector3(0, 80, 260), Vector3(-240, 70, 60)])
	b.set_meta("allure", 85.0)
	await Entree.jouer(monde, "dragon", "TOIT DE LA TOUR ZÉRO", global_transform, [
		[Vector3(70, 40, 120), Vector3(60, 46, 100), Vector3(-90, -10, -200), func() -> void: b._cri_boss(0.9), 0.6],
		[Vector3(-14, 2.0, 16), Vector3(-9, 2.4, 17), Vector3(40, 60, -70)],
		[Vector3(40, 60, 60), Vector3(24, 70, 66), Vector3(0, -30, 0)],
		[Vector3(-36, 26, 66), Vector3(-28, 24, 58), Vector3(10, 34, -40), func() -> void:
			b.poser_le_long(centre() + Vector3(20, 62, -215), Vector3(0.12, -0.05, 1).normalized())
			b.set_meta("route", [Vector3(24, 58, -180)])
			b.set_meta("allure", 5.0)
			b._regard = centre() + Vector3(-30, 20, 60)
			b._gueule = 1.0
			b._cri_boss(1.0), 1.4]],
		["Il t'a attrapé par le col, comme on ramasse un chat.",
		"Un kilomètre de blindage tourne autour de la tour.",
		"Il t'a posé sur le toit. Il n'y a pas d'escalier."])
	if is_instance_valid(b):
		b.etat = "dort"
		b._regard = Vector3.INF
		b._gueule = 0.0
