class_name ArenaReve
extends Arene
## Les arènes des boss du monde : on s'endort chez eux, on se bat dans leur rêve. Un sol en morceaux au milieu du ciel, et trois
## tableaux : le décor change aux deux tiers puis au tiers de la vie du boss. Chaque boss a son thème (THEMES) ; les deux dragons
## ont leur propre arène, bâtie sur celle-ci (ArenaCiel, ArenaTour).

## sol : couleur du dessus, de la roche ; liseré ; lum : [angle, couleur, force, ambiance, force ambiance, brume] ; ciel : uniformes
const CHUTE := 0.5                       # part de la vie perdue en tombant de l'arène
const PIERRE := Color(0.55, 0.53, 0.5)

var sol_: Morceaux
var reve: EffetReve
var num := 0
var chutes := 0
var tableaux: Array = []                 # un dictionnaire par tableau, voir tableau()
var _ciel: ShaderMaterial
var _so_: DirectionalLight3D
var _folie := 0.0
var _bascule := 0.0
var _u := 1.0                            # fondu du ciel et de la lumière
var _de := {}
var _vers := {}
var _dessus: StandardMaterial3D
var _roche: StandardMaterial3D
var _lisere: StandardMaterial3D
var R0 := 8.0
var R1 := 19.0
var R2 := 28.0


func centre() -> Vector3:
	return Vector3(-6000, 1500, 0)


func sol(x: float, z: float) -> float:
	return sol_.sol(x, z, heros.global_position.y + 3.0 if heros else INF) if sol_ else centre().y


func depart() -> Vector3:
	return centre() + Vector3(0, 0.3, 22.5)


func _batir() -> void:
	rayon = 60.0
	Alerte.etage = 12.0
	_poser_ciel()
	sol_ = Morceaux.new()
	add_child(sol_)
	reve = EffetReve.new()
	add_child(reve)
	_construire()
	sol_.forme = _forme.bind(0)
	sol_.poser()


func _poser_ciel() -> void:
	env = Cite.environnement()
	_ciel = ShaderMaterial.new()
	_ciel.shader = load("res://shaders/ciel_reve.gdshader")
	env.sky = env.sky.duplicate()
	env.sky.sky_material = _ciel
	env.tonemap_exposure = 1.0
	env.fog_density = 0.0004
	env.glow_bloom = 0.02
	env.ssao_enabled = true


## À remplir : matières, morceaux, décor, et la liste des tableaux
func _construire() -> void:
	_matieres(PIERRE, PIERRE.darkened(0.4), Color(0.9, 0.7, 0.3))
	_couronnes()
	tableaux = [{}, {}, {}]


func _matieres(dessus: Color, roche: Color, lisere: Color, brille := 0.4) -> void:
	_dessus = StandardMaterial3D.new()
	_dessus.albedo_color = dessus
	_dessus.roughness = 0.85
	var bruit := NoiseTexture2D.new()
	bruit.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.012
	fn.fractal_octaves = 5
	bruit.noise = fn
	var gr := Gradient.new()
	gr.set_color(0, Color(0.62, 0.62, 0.66))
	gr.set_color(1, Color(1.12, 1.1, 1.05))
	bruit.color_ramp = gr
	_dessus.albedo_texture = bruit
	_dessus.uv1_triplanar = true
	_dessus.uv1_scale = Vector3.ONE * 0.09
	_roche = _dessus.duplicate() as StandardMaterial3D
	_roche.albedo_color = roche
	_lisere = StandardMaterial3D.new()
	_lisere.albedo_color = lisere
	_lisere.roughness = 0.4
	_lisere.emission_enabled = true
	_lisere.emission = lisere
	_lisere.emission_energy_multiplier = brille


## Le sol : un moyeu, six parts, dix parts au bord
func _couronnes(n1 := 6, n2 := 10) -> void:
	for i in 1 + n1 + n2:
		var p: Array
		var genre := "moyeu"
		var am := 0.0
		if i == 0:
			p = Morceaux.part(0.0, R0, 0.0, TAU)
		elif i <= n1:
			genre = "milieu"
			am = (i - 1) * TAU / n1
			p = Morceaux.part(R0, R1, am - PI / n1, am + PI / n1)
		else:
			genre = "bord"
			am = (i - 1 - n1) * TAU / n2
			p = Morceaux.part(R1, R2, am - PI / n2, am + PI / n2)
		_morceau(genre, p[0], p[1], am, i)


func _morceau(genre: String, poly: PackedVector2Array, c: Vector2, am: float, graine: int, ep := 6.0, en_plus := [], murs := []) -> Morceaux.Morceau:
	var l := [[Morceaux.roche(poly, ep, graine), _roche], [_dalle(poly), _dessus]]
	l.append_array(en_plus)
	var m := sol_.ajouter(genre, l, poly, murs)
	m.pos = Vector3(c.x, 0, c.y)
	m.n.set_meta("angle", am)
	m.n.set_meta("base", Vector3(c.x, 0, c.y))
	return m


## Le dessus d'un morceau, d'une autre matière que la roche, avec une petite marche au bord
static func _dalle(poly: PackedVector2Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var tri := Geometry2D.triangulate_polygon(poly)
	var aire := 0.0
	for k in poly.size():
		aire += poly[k].cross(poly[(k + 1) % poly.size()])
	for k in range(0, tri.size(), 3):
		var t := [poly[tri[k]], poly[tri[k + 1]], poly[tri[k + 2]]]
		if (t[1] - t[0]).cross(t[2] - t[0]) < 0.0:
			t.reverse()
		for q in t:
			st.add_vertex(Vector3(q.x, 0.02, q.y))
	for k in poly.size():
		var a := poly[k]
		var b := poly[(k + 1) % poly.size()]
		if aire < 0.0:
			var x := a
			a = b
			b = x
		for q in [Vector3(a.x, 0.02, a.y), Vector3(a.x, -0.7, a.y), Vector3(b.x, 0.02, b.y), Vector3(b.x, 0.02, b.y), Vector3(a.x, -0.7, a.y), Vector3(b.x, -0.7, b.y)]:
			st.add_vertex(q)
	st.generate_normals()
	return st.commit()


func _poser(m: Mesh, mat: Material, p: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = p
	mi.rotation = rot
	add_child(mi)
	return mi


# ---------------------------------------------------------------- les tableaux

## Où va le morceau m, au temps t, dans le tableau i : [position, lacet, présent]
func _forme(m: Morceaux.Morceau, _t: float, _i: int) -> Array:
	return [m.n.get_meta("base"), 0.0, true]


## Un tableau : ciel {uniforme: valeur}, lum [angle, couleur, force, ambiance, force, brume], folie, bascule, pesanteur, agite,
## fond (EffetReve), alors (Callable, ce qui se passe en plus)
func tableau(i: int) -> void:
	var avant := num
	num = i
	var x: Dictionary = tableaux[mini(i, tableaux.size() - 1)]
	_de = _vers if not _vers.is_empty() else x
	_vers = x
	_u = 0.0 if i != avant else 1.0
	sol_.changer(_forme.bind(i), float(x.get("allure", 2.0)))
	sol_.agite = float(x.get("agite", 0.0))
	heros.pesanteur = float(x.get("pesanteur", 1.0))
	reve.fond = x.get("fond", {})
	if i != avant:
		reve.bascule(1.0)
		reve.coup({"miroir": 1.0}, 1.0)
		monde.ecran.secousse(0.9)
		Bruits.jouer(heros, "boum", heros.global_position, 0.45, 6.0)
	if x.has("alors") and i != avant:
		(x.alors as Callable).call()
	_teinter()


func _teinter() -> void:
	if _so_ == null or _vers.is_empty() or _ciel == null:
		return
	var u := smoothstep(0.0, 1.0, _u)
	for k in _vers.get("ciel", {}):
		var b = _vers.ciel[k]
		var a = (_de.get("ciel", {}) as Dictionary).get(k, b)
		_ciel.set_shader_parameter(k, lerp(a, b, u))
	var l2: Array = _vers.lum
	var l1: Array = _de.get("lum", l2)
	_so_.rotation = (l1[0] as Vector3).lerp(l2[0], u)
	_so_.light_color = (l1[1] as Color).lerp(l2[1], u)
	_so_.light_energy = lerpf(l1[2], l2[2], u)
	env.ambient_light_color = (l1[3] as Color).lerp(l2[3], u)
	env.ambient_light_energy = lerpf(l1[4], l2[4], u)
	env.fog_light_color = (l1[5] as Color).lerp(l2[5], u)


func _eclairer(so: DirectionalLight3D) -> void:
	_so_ = so
	so.directional_shadow_max_distance = 120.0
	_teinter()


## Le tableau où l'on devrait être, d'après la vie du boss
func _rang_du_boss() -> int:
	var r := boss.pv / boss.pv_max
	return 0 if r > 0.66 else (1 if r > 0.33 else 2)


func _vivre(dt: float) -> void:
	if _u < 1.0:
		_u = minf(_u + dt / 2.5, 1.0)
		_teinter()
	var x := _vers
	_folie = lerpf(_folie, float(x.get("folie", 0.0)), 1.0 - exp(-dt * 0.8))
	_bascule = lerpf(_bascule, float(x.get("bascule", 0.0)), 1.0 - exp(-dt * 0.5))
	if _ciel:
		_ciel.set_shader_parameter("folie", _folie)
		_ciel.set_shader_parameter("bascule", _bascule)
	if etat == "combat" and is_instance_valid(boss) and not boss.mort:
		var r := _rang_du_boss()
		if r > num:
			tableau(r)


func effondrer_sous(p: Vector3, delai: float, retour := 8.0) -> void:
	var m := sol_.sous(p + Vector3.UP * 2.0)
	if m and sol_.solides().size() > 3:
		sol_.effondrer(m, delai, retour)


## Tomber coûte la moitié de sa vie (sans jamais tuer) et l'on revient sur le sol le plus proche
func _repecher(h: Vector3) -> void:
	chutes += 1
	var m := sol_.proche(h)
	_ramener((m.n.global_position if m else centre() + Vector3.UP * 2.0) + Vector3.UP * 1.2)


func _ramener(p: Vector3) -> void:
	heros.global_position = p
	heros.velocity = Vector3.ZERO
	heros.arreter_tout()
	heros.sans_lissage()
	heros.pivot_cam.global_position = p + Vector3.UP * 1.55
	if etat == "combat" and not monde.combat.invincible:
		monde.combat.pv = maxf(monde.combat.pv - monde.combat.pv_max * CHUTE, 1.0)
		monde.combat._sans_coup = 1.0
	monde.combat._invuln = 1.4
	reve.coup({"inverse": 0.7, "tranches": 0.6}, 0.35)
	Bruits.jouer(heros, "sonnette", p, 0.6, 0.0)


func _creer_boss() -> Boss:
	num = 0
	_folie = 0.0
	_bascule = 0.0
	_vers = {}
	tableau(0)
	sol_.poser()
	return Boss.creer(id)


## Vaincu : le rêve se referme
func _finir() -> void:
	reve.bascule(1.0)
	sortir()
