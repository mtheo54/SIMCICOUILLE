class_name ArenaSoleil
extends Arene
## Chez Monsieur Soleil : un cadran solaire de marbre posé sur la mer de nuages… qui ne tient que parce qu'il y pense.
## Cinq parties de trois tableaux (tableau(i), appelé par BossSoleil) :
##   aube    le cadran, qui se casse et tourne
##   midi    l'Avenue : une route sans fin qui défile, un mur de lumière derrière soi ; puis les toits ; puis les galeries à traverser
##   soir    l'archipel, la chambre d'enfant géante, le tapis roulant vers le couchant
##   nuit    la Tour, qu'on escalade pendant que la lumière monte ; son sommet ; le ciel à l'envers
##   minuit  le sol clignote, tout tombe, presque plus rien
## Le sol est fait de Morceaux. Tomber, ou se faire rattraper par la lumière, coûte la moitié de la vie.

const LUMIERES := [                       # [angle du soleil, couleur, force, ambiance, force de l'ambiance, brume]
	[Vector3(-0.22, 0.6, 0), Color(1.0, 0.68, 0.52), 1.5, Color(0.62, 0.52, 0.72), 0.55, Color(0.9, 0.55, 0.5)],
	[Vector3(-0.75, 0.6, 0), Color(1.0, 0.94, 0.84), 1.6, Color(0.55, 0.66, 0.9), 0.55, Color(0.68, 0.8, 0.95)],
	[Vector3(-1.45, 0.4, 0), Color(1.0, 0.98, 0.92), 1.9, Color(0.72, 0.78, 0.9), 0.5, Color(0.95, 0.93, 0.88)],
	[Vector3(-0.16, -0.8, 0), Color(1.0, 0.45, 0.18), 2.0, Color(0.5, 0.3, 0.5), 0.5, Color(0.95, 0.36, 0.14)],
	[Vector3(-0.7, 0.1, 0), Color(0.6, 0.66, 1.0), 0.5, Color(0.26, 0.26, 0.46), 0.6, Color(0.07, 0.05, 0.13)],
	[Vector3(-0.9, 0.5, 0), Color(0.62, 0.72, 1.0), 0.7, Color(0.3, 0.36, 0.6), 0.6, Color(0.08, 0.11, 0.25)],
]

const JOURS := [0.0, 0.3, 0.8, 1.7, 2.0, 2.2, 2.6, 2.9, 3.0, 3.3, 3.5, 3.8, 4.0, 4.0, 4.0, 5.0]
## tableau -> réglages du cadran d'origine (forme, folie, poussières…) ; -1 : l'Avenue et la Tour ont les leurs
const FORMES := [0, 1, 2, -1, -1, -1, 4, 5, 6, -1, 8, 7, 9, 10, 11, 12]
const FIN := 15
const AVENUE := [3, 4, 5]
const TOUR := 9
const LONG := 28.0                       # longueur d'un pâté de maisons ; il y en a douze, qui reviennent sans fin
const PATES := 12
const MUR := 37.0                        # où se tient le mur de lumière, derrière soi
const MER := -9.0                        # à la Tour, la lumière monte jusque-là
const HAUTEURS := [5.0, 8.0, 11.0, 7.0, 9.0, 5.0, 12.0, 8.0, 5.0, 10.0, 7.0, 11.0]
const R0 := 6.8                          # le moyeu, la couronne du milieu, celle du bord
const R1 := 17.0
const R2 := 27.0
const MEUBLES := ["lit", "table", "livre", "livre_2", "porte", "porte_2", "reveil"]

var sol_: Morceaux
var reve: EffetReve
var num := 0                             # le tableau en cours
var chutes := 0
var _ciel: ShaderMaterial
var _jour := 0.0
var _but := 0.0
var _so_: DirectionalLight3D
var _cols: Array[Node3D] = []
var _levees := 0
var _lignes: StandardMaterial3D
var _marbre: StandardMaterial3D
var _sombre: StandardMaterial3D
var _or: StandardMaterial3D
var _poussieres: MultiMeshInstance3D
var _poussieres_v := 0.0
var _folie := 0.0
var _folie_but := 0.0
var _bascule_but := 0.0
var _bascule := 0.0
var _vent := Vector3.ZERO
var _theiere: Node3D
var _debris: Array = []
var rattrape := 0                        # combien de fois la lumière l'a rattrapé
var _defile := 0.0                       # de combien l'avenue a défilé (ou la Tour descendu)
var _allure := 0.0
var _course := 8.0                       # avant la prochaine course
var _court := false
var _mur: MeshInstance3D
var _mur_mat: ShaderMaterial
var _ville: MultiMeshInstance3D
var _fut: StaticBody3D
var _bagues: Array = []
var _vitres: StandardMaterial3D
var _drap: StandardMaterial3D


func centre() -> Vector3:
	return Vector3(-6000, 1500, 0)


func sol(x: float, z: float) -> float:
	return sol_.sol(x, z, heros.global_position.y + 3.0 if heros else INF) if sol_ else centre().y


func depart() -> Vector3:
	return centre() + Vector3(0, 0.3, 22.5)


func _batir() -> void:
	rayon = 60.0                            # on peut tomber : ce n'est pas un mur qui arrête
	Alerte.etage = 14.0
	env = Cite.environnement()
	_ciel = ShaderMaterial.new()
	_ciel.shader = load("res://shaders/ciel_soleil.gdshader")
	env.sky = env.sky.duplicate()
	env.sky.sky_material = _ciel
	env.tonemap_exposure = 1.0
	env.fog_density = 0.0004
	env.glow_bloom = 0.02
	env.ssao_enabled = true
	_marbre = StandardMaterial3D.new()
	_marbre.albedo_color = Color(0.86, 0.82, 0.76)
	_marbre.roughness = 0.42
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
	_marbre.albedo_texture = veine
	_marbre.uv1_triplanar = true
	_marbre.uv1_scale = Vector3.ONE * 0.05
	_sombre = _marbre.duplicate() as StandardMaterial3D
	_sombre.albedo_color = Color(0.5, 0.45, 0.46)
	_or = Reveil._metal(Color(1.0, 0.72, 0.26), 0.55, 0.28)
	_lignes = StandardMaterial3D.new()
	_lignes.albedo_color = Color(0.75, 0.48, 0.14)
	_lignes.metallic = 0.5
	_lignes.roughness = 0.35
	_lignes.emission_enabled = true
	_lignes.emission = Color(1.0, 0.62, 0.2)
	_lignes.emission_energy_multiplier = 0.15
	sol_ = Morceaux.new()
	add_child(sol_)
	_cadran()
	_meubler()
	_avenue()
	_decor()
	_alentours()
	for i in 5:
		_cols.append(_colonne(_marbre, _or))
	reve = EffetReve.new()
	add_child(reve)
	sol_.forme = _forme.bind(0)
	sol_.poser()


# ---------------------------------------------------------------- le cadran, en vingt et un morceaux

func _cadran() -> void:
	var romains := ["VI", "VII", "VIII", "IX", "X", "XI", "XII", "I", "II", "III", "IV", "V"]
	for i in 21:
		var p: Array
		var genre := "moyeu"
		if i == 0:
			p = Morceaux.part(0.0, R0, 0.0, TAU)
		elif i < 9:
			genre = "milieu"
			p = Morceaux.part(R0, R1, (i - 1.5) * TAU / 8.0, (i - 0.5) * TAU / 8.0)
		else:
			genre = "bord"
			p = Morceaux.part(R1, R2, (i - 9.5) * TAU / 12.0, (i - 8.5) * TAU / 12.0)
		var poly: PackedVector2Array = p[0]
		var c: Vector2 = p[1]
		var l := [[Morceaux.roche(poly, 5.0 if i else 9.0, i), _marbre]]
		# les lignes d'or gravées : elles se recollent quand le cadran est entier
		var am := 0.0 if i == 0 else ((i - 1) * TAU / 8.0 if i < 9 else (i - 9) * TAU / 12.0)
		var d := Vector3(sin(am), 0, -cos(am))
		var o := Vector3(c.x, 0, c.y)
		var tourne := Basis(Vector3.UP, -am)
		if i == 0:
			l.append([Reveil._tore(R0 - 0.5, R0 - 0.34), _lignes, Transform3D(Basis.IDENTITY, Vector3.ZERO)])
			l.append([Reveil._tore(2.0, 2.14), _lignes, Transform3D(Basis.IDENTITY, Vector3.ZERO)])
			for k in 12:
				var a := k * TAU / 12.0
				l.append([Reveil._boite(0.1, 0.03, 3.6), _lignes, Transform3D(Basis(Vector3.UP, -a), Vector3(sin(a), 0, -cos(a)) * 4.2 + Vector3.UP * 0.012)])
		elif i < 9:
			l.append([Reveil._boite(0.2, 0.03, R1 - R0 - 1.0), _lignes, Transform3D(tourne, Vector3.UP * 0.012)])
			for k in 5:
				var a := am + (k - 2) * TAU / 48.0
				l.append([Reveil._boite(0.5, 0.03, 0.14), _lignes, Transform3D(Basis(Vector3.UP, -a), Vector3(sin(a), 0, -cos(a)) * (R1 - 0.7) - o + Vector3.UP * 0.012)])
		else:
			var t := TextMesh.new()
			t.font = ThemeOnirique.gras()
			t.text = romains[(i - 9 + 6) % 12]
			t.font_size = 64
			t.pixel_size = 0.042
			t.depth = 0.04
			l.append([t, _lignes, Transform3D(tourne * Basis(Vector3.RIGHT, -PI * 0.5), d * 0.6 + Vector3.UP * 0.02)])
			for k in 7:
				var a := am + (k - 3) * TAU / 84.0
				l.append([Reveil._boite(1.72, 0.16, 0.5), _or, Transform3D(Basis(Vector3.UP, -a), Vector3(sin(a), 0, -cos(a)) * (R2 - 0.32) - o + Vector3.UP * 0.02)])
		var m := sol_.ajouter(genre, l, poly)
		m.pos = Vector3(c.x, 0, c.y)
		m.n.set_meta("angle", am)
		m.n.set_meta("base", Vector3(c.x, 0, c.y))


# ---------------------------------------------------------------- la chambre : des meubles d'enfant, pour un géant

func _meubler() -> void:
	var bois := StandardMaterial3D.new()
	bois.albedo_color = Color(0.62, 0.36, 0.2)
	bois.roughness = 0.55
	var clair := bois.duplicate() as StandardMaterial3D
	clair.albedo_color = Color(0.86, 0.66, 0.42)
	var drap := bois.duplicate() as StandardMaterial3D
	drap.albedo_color = Color(0.93, 0.92, 0.97)
	drap.roughness = 0.95
	var bleu := drap.duplicate() as StandardMaterial3D
	bleu.albedo_color = Color(0.2, 0.32, 0.66)
	var rouge := drap.duplicate() as StandardMaterial3D
	rouge.albedo_color = Color(0.75, 0.16, 0.16)
	var b := func(t: Vector3, c: Vector3, m: Material) -> Array:
		return [Reveil._boite(t.x, t.y, t.z), m, Transform3D(Basis.IDENTITY, c)]
	for g in MEUBLES:
		var l := []
		var poly: PackedVector2Array
		var murs := []
		match g:
			"lit":
				poly = Morceaux.rectangle(13.0, 19.0)
				l = [b.call(Vector3(13, 2.6, 19), Vector3(0, -1.3, 0), drap), b.call(Vector3(13.4, 1.5, 11.5), Vector3(0, -0.72, 3.9), bleu), b.call(Vector3(14, 2.4, 20), Vector3(0, -3.7, 0), bois),
					b.call(Vector3(14, 11, 1.0), Vector3(0, 0.5, -10.2), bois), b.call(Vector3(14, 6, 1.0), Vector3(0, -2.4, 10.2), bois), b.call(Vector3(9.0, 1.3, 4.0), Vector3(0, 0.35, -7.0), drap)]
				for x in [-6.2, 6.2]:
					for z in [-10.2, 10.2]:
						l.append([Reveil._tube(0.7, 9.0, 0.5, 10), bois, Transform3D(Basis.IDENTITY, Vector3(x, -7.5, z))])
				murs = [[Vector3(14, 11, 1.0), Vector3(0, 0.5, -10.2)], [Vector3(9.0, 1.3, 4.0), Vector3(0, 0.35, -7.0)]]
			"table":
				poly = Morceaux.rectangle(12.0, 12.0)
				l = [b.call(Vector3(12, 0.9, 12), Vector3(0, -0.45, 0), clair)]
				for x in [-5.2, 5.2]:
					for z in [-5.2, 5.2]:
						l.append(b.call(Vector3(0.9, 13, 0.9), Vector3(x, -7.2, z), bois))
			"livre", "livre_2":
				poly = Morceaux.rectangle(8.0, 11.0)
				l = [b.call(Vector3(8, 0.35, 11), Vector3(0, -0.17, 0), rouge if g == "livre" else bleu), b.call(Vector3(7.5, 1.3, 10.4), Vector3(0.1, -1.0, 0), drap), b.call(Vector3(8, 0.35, 11), Vector3(0, -1.8, 0), rouge if g == "livre" else bleu), b.call(Vector3(0.4, 2.0, 11), Vector3(-3.9, -1.0, 0), rouge if g == "livre" else bleu),
					b.call(Vector3(5.0, 0.03, 0.25), Vector3(0.4, 0.02, -3.0), _lignes), b.call(Vector3(3.6, 0.03, 0.25), Vector3(0.4, 0.02, -2.2), _lignes)]
			"porte", "porte_2":
				poly = Morceaux.rectangle(7.0, 15.0)
				l = [b.call(Vector3(7, 0.8, 15), Vector3(0, -0.4, 0), clair)]
				for z in [-3.9, 3.4]:
					l.append(b.call(Vector3(5.0, 0.12, 5.6), Vector3(0, 0.0, z), bois))
				l.append([Reveil._tube(0.42, 0.7, 0.3, 12), _or, Transform3D(Basis.IDENTITY, Vector3(2.8, 0.25, 0))])
			"reveil":
				p_rond(l, bleu, drap)
				poly = Morceaux.part(0.0, 5.0, 0.0, TAU)[0]
		var m := sol_.ajouter(g, l, poly, murs)
		m.etat = "loin"
		m.n.set_meta("angle", 0.0)
		m.n.set_meta("base", Vector3.ZERO)


func p_rond(l: Array, m: Material, face: Material) -> void:
	l.append([Reveil._tube(5.0, 2.2, 5.0, 40), m, Transform3D(Basis.IDENTITY, Vector3(0, -1.15, 0))])
	l.append([Reveil._tube(4.5, 0.06, 4.5, 40), face, Transform3D(Basis.IDENTITY, Vector3(0, -0.03, 0))])
	for k in 12:
		var a := k * TAU / 12.0
		l.append([Reveil._boite(0.2, 0.03, 0.9), _lignes, Transform3D(Basis(Vector3.UP, -a), Vector3(sin(a), 0, -cos(a)) * 3.8 + Vector3.UP * 0.015)])
	l.append([Reveil._boite(0.24, 0.04, 2.6), _or, Transform3D(Basis(Vector3.UP, 0.7), Vector3(-0.8, 0.03, -0.95))])
	l.append([Reveil._boite(0.18, 0.04, 3.4), _or, Transform3D(Basis(Vector3.UP, -1.9), Vector3(1.5, 0.03, 0.5))])


# ---------------------------------------------------------------- alentour

func _decor() -> void:
	# l'aiguille du cadran : cassée net, le reste couché dans les nuages
	var p := PrismMesh.new()
	p.size = Vector3(13.0, 8.0, 0.9)
	p.left_to_right = 0.0
	var g := _poser(p, _or, Vector3(0, 3.6, -R2 - 22.0))
	_debris.append(g)
	g.rotation.y = PI * 0.5
	for i in 9:
		var a := lerpf(0.7, TAU - 0.7, i / 8.0)
		var f := _poser(Reveil._tube(1.6 + (i % 3) * 0.7, 9.0 + (i * 5) % 7, 1.3), _marbre if i % 2 else _sombre, Vector3(sin(a), 0, -cos(a)) * (R2 + 22.0 + (i * 7) % 17) + Vector3(0, -3.0 - (i * 3) % 6, 0))
		f.rotation = Vector3(0.18 * sin(i * 2.3), i, 0.2 * cos(i * 1.7))
		_debris.append(f)
	# des éclats de marbre qui dérivent tout autour ; ils se multiplient et s'affolent avec les tableaux
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Morceaux.roche(PackedVector2Array([Vector2(-1, -0.7), Vector2(0.8, -0.9), Vector2(1.1, 0.5), Vector2(-0.4, 0.9)]), 1.0, 5)
	mm.instance_count = 420
	var h := RandomNumberGenerator.new()
	h.seed = 8
	for i in 420:
		var a := h.randf() * TAU
		var r := h.randf_range(44, 150)
		var e := h.randf_range(0.3, 2.6) * (1.0 if r < 80 else 2.2)
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(h.randf() * TAU, h.randf() * TAU, 0)).scaled(Vector3.ONE * e), Vector3(sin(a) * r, h.randf_range(-60, 60), cos(a) * r)))
	_poussieres = MultiMeshInstance3D.new()
	_poussieres.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """shader_type spatial;
render_mode cull_disabled;
uniform float monte = 0.0;
uniform float part = 0.2;
varying float k;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float n = float(INSTANCE_ID);
	k = fract(n * 0.6180339);
	float a = TIME * (0.2 + k * 0.5) + n;
	VERTEX = mat3(vec3(cos(a), 0.0, sin(a)), vec3(0.0, 1.0, 0.0), vec3(-sin(a), 0.0, cos(a))) * VERTEX * step(k, part);
	NORMAL = mat3(vec3(cos(a), 0.0, sin(a)), vec3(0.0, 1.0, 0.0), vec3(-sin(a), 0.0, cos(a))) * NORMAL;
	vec4 w = MODEL_MATRIX * vec4(VERTEX, 1.0);
	vec3 base = NODE_POSITION_WORLD;
	float h = o.y - base.y + 60.0;
	float h2 = mod(h + monte * (0.6 + k * 0.8), 120.0);
	w.y += h2 - h + sin(TIME * 0.5 + n) * 0.8;
	VERTEX = (inverse(MODEL_MATRIX) * w).xyz;
}
void fragment() { ALBEDO = mix(vec3(0.86, 0.82, 0.76), vec3(0.9, 0.62, 0.24), step(0.86, k)); ROUGHNESS = 0.5; }"""
	_poussieres.material_override = mat
	_poussieres.custom_aabb = AABB(Vector3(-180, -90, -180), Vector3(360, 180, 360))
	add_child(_poussieres)
	# sa table à thé, où il attend
	_theiere = Node3D.new()
	add_child(_theiere)
	_theiere.position = Vector3(-3.4, 0, -1.0)
	for x in [[Reveil._tube(1.5, 0.12, 1.5, 28), _marbre, Vector3(0, 1.9, 0)], [Reveil._tube(0.16, 1.9, 0.12, 12), _or, Vector3(0, 0.95, 0)], [Reveil._tube(0.8, 0.1, 0.5, 20), _or, Vector3(0, 0.05, 0)],
			[Reveil._tube(0.42, 0.6, 0.3, 18), _or, Vector3(-0.4, 2.3, 0.1)], [Reveil._tube(0.14, 0.18, 0.2, 14), _marbre, Vector3(0.55, 2.06, 0.3)], [Reveil._tube(0.14, 0.18, 0.2, 14), _marbre, Vector3(0.3, 2.06, -0.6)]]:
		var mi := MeshInstance3D.new()
		mi.mesh = x[0]
		mi.material_override = x[1]
		mi.position = x[2]
		_theiere.add_child(mi)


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


# ---------------------------------------------------------------- l'Avenue et la Tour

## Plusieurs maillages en un seul, pour une même matière
static func _fondre(l: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in l:
		st.append_from(x[0], 0, x[1])
	return st.commit()


## Douze pâtés de maisons qui reviennent sans fin : la route, un immeuble de chaque côté, et des galeries qui l'enjambent
func _avenue() -> void:
	_vitres = StandardMaterial3D.new()
	_vitres.albedo_color = Color(0.55, 0.42, 0.24)
	_vitres.metallic = 0.6
	_vitres.roughness = 0.15
	_vitres.emission_enabled = true
	_vitres.emission = Color(1.0, 0.72, 0.32)
	_vitres.emission_energy_multiplier = 0.7
	_drap = StandardMaterial3D.new()
	_drap.albedo_color = Color(0.72, 0.13, 0.1)
	_drap.roughness = 0.95
	for q in PATES:
		var m := _route(q)
		_rang(m, q, 0.0, 0.0)
		for c in [-1.0, 1.0]:
			var h: float = HAUTEURS[(q + (5 if c > 0.0 else 0)) % PATES]
			_rang(_immeuble(h, c, q * 2 + int(c > 0.0)), q, c, h)
		if q % 2 == 1:
			_rang(_passage(q), q, 0.0, 13.0)


func _rang(m: Morceaux.Morceau, q: int, cote: float, h: float) -> void:
	m.etat = "loin"
	m.n.set_meta("angle", 0.0)
	m.n.set_meta("base", Vector3(cote * 20.0, h, 0))
	m.n.set_meta("rang", q)


func _route(q: int) -> Morceaux.Morceau:
	var poly := Morceaux.rectangle(58.0, LONG - 0.1)
	var or_ := []
	var tirets := []
	for k in 4:
		tirets.append([Reveil._boite(0.3, 0.03, 3.4), Transform3D(Basis.IDENTITY, Vector3(0, 0.05, (k - 1.5) * 7.0))])
	for x in [-9.6, 9.6]:
		tirets.append([Reveil._boite(0.16, 0.03, LONG - 0.1), Transform3D(Basis.IDENTITY, Vector3(x, 0.05, 0))])
	for x in [-10.6, 10.6]:                  # les réverbères de laiton
		var z := 7.0 if (q % 2 == 0) == (x > 0.0) else -7.0
		or_.append([Reveil._tube(0.14, 5.0, 0.08, 8), Transform3D(Basis.IDENTITY, Vector3(x, 2.5, z))])
		or_.append([Reveil._tube(0.34, 0.4, 0.2, 8), Transform3D(Basis.IDENTITY, Vector3(x, 0.2, z))])
		tirets.append([Reveil._tube(0.38, 0.75, 0.24, 8), Transform3D(Basis.IDENTITY, Vector3(x, 5.3, z))])
	return sol_.ajouter("route", [[Morceaux.roche(poly, 8.0, q + 40), _marbre], [Reveil._boite(19.0, 0.06, LONG - 0.1), _sombre, Transform3D(Basis.IDENTITY, Vector3(0, 0.005, 0))],
		[_fondre(tirets), _lignes], [_fondre(or_), _or]], poly)


## Le dessus est à zéro, le trottoir à -h : un rez-de-chaussée ouvert sur la rue, des étages pleins, et des marches pour monter
func _immeuble(h: float, c: float, graine: int) -> Morceaux.Morceau:
	var w := 17.0
	var l := 21.0
	var poly := Morceaux.rectangle(w, l)
	var murs := []
	var clair := []
	var fonce := []
	var or_ := []
	var vitres := []
	var plein := func(liste: Array, t: Vector3, p: Vector3) -> void:
		liste.append([Reveil._boite(t.x, t.y, t.z), Transform3D(Basis.IDENTITY, p)])
		murs.append([t, p])
	var corps := maxf(h - 4.6, 0.9)          # épaisseur des étages
	plein.call(clair, Vector3(w, corps, l), Vector3(0, -corps * 0.5 - 0.01, 0))
	plein.call(fonce, Vector3(w, 0.5, l), Vector3(0, -h - 0.27, 0))
	plein.call(clair, Vector3(0.7, h, l), Vector3(c * (w * 0.5 - 0.35), -h * 0.5 - 0.02, 0))
	for k in 5:
		var z := (k - 2) * (l - 1.6) / 4.0
		clair.append([Reveil._tube(0.6, h - corps, 0.5, 12), Transform3D(Basis.IDENTITY, Vector3(-c * (w * 0.5 - 0.8), -h + (h - corps) * 0.5, z))])
		or_.append([Reveil._tube(0.75, 0.35, 0.75, 12), Transform3D(Basis.IDENTITY, Vector3(-c * (w * 0.5 - 0.8), -h + 0.17, z))])
		if k % 2 == 0:
			murs.append([Vector3(1.0, h - corps, 1.0), Vector3(-c * (w * 0.5 - 0.8), -h + (h - corps) * 0.5, z)])
	for y in [-0.12, -corps + 0.15]:         # deux cordons dorés
		or_.append([Reveil._boite(w + 0.5, 0.24, l + 0.5), Transform3D(Basis.IDENTITY, Vector3(0, y - 0.03, 0))])
	var et := int((corps - 0.8) / 2.9)
	for e in et:
		for k in 6:
			var z := (k - 2.5) * 3.3
			var y := -1.9 - e * 2.9
			if (k * 7 + e * 3 + graine) % 5 > 0:
				vitres.append([Reveil._boite(0.12, 1.9, 1.7), Transform3D(Basis.IDENTITY, Vector3(-c * (w * 0.5 + 0.02), y, z))])
		for k in 4:
			for s2 in [-1.0, 1.0]:
				vitres.append([Reveil._boite(1.8, 1.9, 0.12), Transform3D(Basis.IDENTITY, Vector3((k - 1.5) * 4.0, -1.9 - e * 2.9, s2 * (l * 0.5 + 0.02)))])
	var drap := []                           # de longues bannières entre les fenêtres
	for z in [-5.0, 5.0]:
		drap.append([Reveil._boite(0.1, minf(corps + 1.6, h - 2.6), 1.5), Transform3D(Basis.IDENTITY, Vector3(-c * (w * 0.5 + 0.14), -minf(corps + 1.6, h - 2.6) * 0.5 - 0.3, z))])
	# les marches, dans la ruelle
	var n := int(h / 2.4)
	for k in mini(n, 4):
		var haut := (k + 1) * h / (n + 1.0)
		plein.call(fonce, Vector3(2.6, haut, 3.0), Vector3(-c * (w * 0.5 - 1.6 - k * 2.7), -h + haut * 0.5, l * 0.5 + 1.7))
	var st := [[_fondre(clair), _marbre], [_fondre(fonce), _sombre], [_fondre(or_), _or], [Morceaux.roche(poly, 5.0, graine + 60), _sombre, Transform3D(Basis.IDENTITY, Vector3(0, -h - 0.5, 0))]]
	st.append([_fondre(drap), _drap])
	if not vitres.is_empty():
		st.append([_fondre(vitres), _vitres])
	return sol_.ajouter("immeuble", st, poly, murs)


## Une galerie : l'avenue passe dedans, sous onze mètres de voûte ; à midi, c'est là qu'il y a de l'ombre
func _passage(q: int) -> Morceaux.Morceau:
	var h := 13.0
	var l := 21.0
	var poly := Morceaux.rectangle(58.0, l)
	var murs := []
	var clair := []
	var or_ := []
	var lum := []
	var vitres := []
	for c in [-1.0, 1.0]:
		clair.append([Reveil._boite(17.0, h - 0.02, l), Transform3D(Basis.IDENTITY, Vector3(c * 20.5, -h * 0.5 - 0.02, 0))])
		murs.append([Vector3(17.0, h - 0.02, l), Vector3(c * 20.5, -h * 0.5 - 0.02, 0)])
		for k in 4:
			var z := (k - 1.5) * 5.6
			clair.append([Reveil._tube(0.8, h - 2.4, 0.65, 14), Transform3D(Basis.IDENTITY, Vector3(c * 10.4, -h + (h - 2.4) * 0.5, z))])
			or_.append([Reveil._tube(1.05, 0.5, 1.05, 14), Transform3D(Basis.IDENTITY, Vector3(c * 10.4, -h + 0.25, z))])
			or_.append([Reveil._tube(0.8, 0.6, 1.15, 14), Transform3D(Basis.IDENTITY, Vector3(c * 10.4, -2.7, z))])
			murs.append([Vector3(1.4, h - 2.4, 1.4), Vector3(c * 10.4, -h + (h - 2.4) * 0.5, z)])
			lum.append([Reveil._tube(0.5, 0.9, 0.3, 10), Transform3D(Basis.IDENTITY, Vector3(c * 5.0, -4.6, z))])
			or_.append([Reveil._tube(0.04, 1.9, 0.04, 6), Transform3D(Basis.IDENTITY, Vector3(c * 5.0, -3.3, z))])
		for e in 3:
			for k in 4:
				for s2 in [-1.0, 1.0]:
					vitres.append([Reveil._boite(1.9, 2.2, 0.14), Transform3D(Basis.IDENTITY, Vector3(c * (14.6 + k * 3.7), -2.6 - e * 3.5, s2 * (l * 0.5 + 0.03)))])
	clair.append([Reveil._boite(24.0, 2.4, l), Transform3D(Basis.IDENTITY, Vector3(0, -1.22, 0))])
	murs.append([Vector3(24.0, 2.4, l), Vector3(0, -1.22, 0)])
	for s2 in [-1.0, 1.0]:                   # une horloge au-dessus de chaque entrée
		var z: float = s2 * (l * 0.5 + 0.25)
		or_.append([Reveil._tore(2.5, 2.9), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, -1.0, z))])
		clair.append([Reveil._tube(2.6, 0.3, 2.6, 28), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, -1.0, z))])
		or_.append([Reveil._boite(0.16, 2.1, 0.1), Transform3D(Basis(Vector3.BACK, q * 0.9), Vector3(0, -1.0, z + s2 * 0.22))])
		or_.append([Reveil._boite(0.2, 1.4, 0.1), Transform3D(Basis(Vector3.BACK, q * 0.9 + 2.0), Vector3(0, -1.0, z + s2 * 0.22))])
	or_.append([Reveil._boite(58.5, 0.3, l + 0.5), Transform3D(Basis.IDENTITY, Vector3(0, -0.2, 0))])
	return sol_.ajouter("passage", [[_fondre(clair), _marbre], [_fondre(or_), _or], [_fondre(lum), _lignes], [_fondre(vitres), _vitres]], poly, murs)


## La ville au loin, le mur de lumière, le fût de la Tour
func _alentours() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var tour := []
	tour.append([Reveil._boite(1.0, 1.0, 1.0), Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0))])
	tour.append([Reveil._boite(0.7, 0.3, 0.7), Transform3D(Basis.IDENTITY, Vector3(0, 1.15, 0))])
	tour.append([Reveil._tube(0.3, 0.35, 0.0, 4), Transform3D(Basis.IDENTITY, Vector3(0, 1.47, 0))])
	mm.mesh = _fondre(tour)
	var g := RandomNumberGenerator.new()
	g.seed = 21
	var ts := []
	for k in 26:                             # un motif de cent vingt mètres, répété quatre fois
		var x := g.randf_range(52, 210) * (1.0 if k % 2 else -1.0)
		var t := Vector3(g.randf_range(12, 26), g.randf_range(40, 120), g.randf_range(12, 26))
		var y := g.randf_range(-70, -20)
		var z := g.randf_range(0, 120)
		for r2 in 4:
			ts.append(Transform3D(Basis.from_scale(t), Vector3(x, y, z - r2 * 120.0)))
	mm.instance_count = ts.size()
	for k in ts.size():
		mm.set_instance_transform(k, ts[k])
	_ville = MultiMeshInstance3D.new()
	_ville.multimesh = mm
	_ville.material_override = _marbre
	_ville.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ville.visible = false
	add_child(_ville)
	_mur = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(150, 80)
	_mur.mesh = q
	_mur_mat = ShaderMaterial.new()
	_mur_mat.shader = load("res://shaders/mur_lumiere.gdshader")
	_mur.material_override = _mur_mat
	_mur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mur.visible = false
	add_child(_mur)
	_fut = StaticBody3D.new()
	_fut.collision_layer = 0
	_fut.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 6.4
	cy.height = 120.0
	cs.shape = cy
	_fut.add_child(cs)
	var mi := MeshInstance3D.new()
	mi.mesh = Reveil._tube(6.4, 160.0, 6.4, 40)
	mi.material_override = _marbre
	_fut.add_child(mi)
	for k in 9:                              # des étages qui descendent : c'est eux qui donnent l'impression de monter
		var n := Node3D.new()
		var vit := []
		for j in 10:
			var a := j * TAU / 10.0
			vit.append([Reveil._boite(1.7, 3.4, 0.3), Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * 6.35 + Vector3.UP * 3.6)])
		for x in [[Reveil._tube(7.0, 0.7, 7.0, 40), _or], [_fondre(vit), _vitres]]:
			var m2 := MeshInstance3D.new()
			m2.mesh = x[0]
			m2.material_override = x[1]
			n.add_child(m2)
		_fut.add_child(n)
		_bagues.append(n)
	_fut.visible = false
	add_child(_fut)


func _forme_avenue(m: Morceaux.Morceau, t: float, i: int) -> Array:
	var b: Vector3 = m.n.get_meta("base")
	var q: int = m.n.get_meta("rang")
	if not i in AVENUE:
		return [b, 0.0, false]
	var tour := PATES * LONG
	var z := fposmod(q * LONG + _defile, tour) - tour + 60.0
	var la := z > -tour + 90.0 and z < 50.0
	var galerie := q % 6 == 3 if i == 3 else (i == 5 and q % 2 == 1)      # ce pâté est-il une galerie ?
	match m.genre:
		"route":
			return [Vector3(0, 0, z), 0.0, la and i != 4]
		"passage":
			return [Vector3(0, b.y, z), 0.0, la and galerie]
	if i == 4:                                 # les toits, rapprochés, chacun à sa hauteur
		var s2 := signf(b.x)
		return [Vector3(b.x - s2 * (4.5 + 2.5 * sin(q * 2.3)), b.y * 0.55 - 2.0 + sin(t * 0.5 + q * 1.9 + s2) * 0.5, z + s2 * 4.0), 0.0, la]
	return [Vector3(b.x, b.y, z), 0.0, la and not galerie]


## Les morceaux du cadran font un escalier en vis autour du fût, qui descend sans fin
func _forme_tour(m: Morceaux.Morceau, b: Vector3, an: float) -> Array:
	var k := m.i
	if k == 0 or k > 20:
		return [b, 0.0, false]
	var y := fposmod((k - 1) * 1.9 - _defile, 38.0) - 13.0
	var a := (k - 1) * TAU * 3.0 / 20.0
	return [Vector3(sin(a), 0, -cos(a)) * 13.0 + Vector3.UP * y, an - a, y > MER - 0.8 and y < 23.0]


## L'avenue avance, la Tour descend : doucement, puis par à-coups annoncés
func _defiler(dt: float) -> void:
	if not (num in AVENUE or num == TOUR):
		return
	var h := heros.global_position - centre()
	if etat == "combat":
		_course -= dt
		if _course <= 0.0:
			_court = not _court
			_course = 7.0 if _court else [13.0, 15.0, 10.0][num % 3]
			if _court:
				monde.ecran.message("GRIMPE !" if num == TOUR else "COURS !", Color(1.0, 0.55, 0.2))
				Bruits.jouer(heros, "sirene", heros.global_position, 1.5, 2.0)
				reve.coup({"couleurs": 0.4}, 0.6)
	var but: float = 0.0
	if etat == "combat" and is_instance_valid(boss) and not boss.mort:
		but = {3: [2.6, 7.6], 4: [1.8, 4.6], 5: [3.2, 8.2], 9: [0.55, 1.15]}[num][int(_court)]
	_allure = move_toward(_allure, but, dt * (4.0 if num != TOUR else 0.8))
	_defile += _allure * dt
	_ville.position.z = fposmod(_defile * 0.8, 120.0)
	for k in _bagues.size():
		(_bagues[k] as Node3D).position.y = fposmod(k * 12.0 - _defile, 108.0) - 40.0
	var danger := 0.0
	if num == TOUR:
		danger = 1.0 - clampf((h.y - MER) / 16.0, 0.0, 1.0)
	else:
		danger = 1.0 - clampf((MUR - h.z) / 26.0, 0.0, 1.0)
	_mur_mat.set_shader_parameter("pres", danger)
	if etat == "combat" and not heros.fige and (h.y < MER if num == TOUR else h.z > MUR):
		rattrape += 1
		monde.ecran.flash_ecran(0.6)
		_ramener(_refuge(heros.global_position))


func derive() -> Vector3:
	return Vector3.ZERO if num != TOUR and not num in AVENUE else (Vector3.DOWN if num == TOUR else Vector3.BACK) * _allure


func hors_des_murs(p: Vector3) -> Vector3:
	if num != TOUR:
		return p
	var e := (p - centre()).slide(Vector3.UP)
	return p if e.length() > 10.5 else Vector3(centre().x, p.y, centre().z) + (e.normalized() if e.length() > 0.1 else Vector3.BACK) * 10.5


func niveau() -> float:
	return heros.global_position.y if num == TOUR and heros else centre().y


## Vrai s'il y a un toit au-dessus de cette tête
func a_l_ombre(p: Vector3) -> bool:
	return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2, p + Vector3.UP * 40.0, 1)).is_empty()


# ---------------------------------------------------------------- les tableaux

## Où va le morceau m au temps t, dans le tableau i : [position, lacet, présent]
func _forme(m: Morceaux.Morceau, t: float, i: int) -> Array:
	var b: Vector3 = m.n.get_meta("base")
	var an: float = m.n.get_meta("angle")
	var k := m.i
	var meuble := k > 20
	if m.genre in ["route", "immeuble", "passage"]:
		return _forme_avenue(m, t, i)
	if i in AVENUE:
		return [b, 0.0, false]
	if i == TOUR:
		return _forme_tour(m, b, an)
	i = FORMES[i]
	match i:
		0, 3, 12:                              # entier (à midi, le bord a déjà des trous)
			return [b, 0.0, not meuble and not (i == 3 and k > 8 and k % 3 == 0)]
		1:                                     # le bord se décroche et respire
			if k > 8:
				return [b * 1.12 + Vector3.UP * sin(t * 0.7 + k * 1.3) * 0.9, 0.0, not meuble and k % 2 == 0]
			return [b, 0.0, true]
		2:                                     # le mécanisme : les couronnes tournent à contresens
			if meuble or k == 0:
				return [b, 0.0, not meuble]
			var w := t * (0.085 if k < 9 else -0.06)
			var e := 1.03 if k < 9 else 1.2
			return [b.rotated(Vector3.UP, -w) * e + Vector3.UP * (0.0 if k < 9 else (0.9 if k % 2 else -0.4)), -w, true]
		4:                                     # l'archipel : tout s'écarte, des portes font les ponts
			if k == 25 or k == 26:
				var a := (0.6 if k == 25 else 3.7) + t * 0.03
				return [Vector3(sin(a), 0, -cos(a)) * 13.0 + Vector3.UP * (0.5 + sin(t * 0.6 + k)), -a, true]
			if meuble:
				return [b, 0.0, false]
			return [b * (1.34 if k < 9 else 1.3) + Vector3.UP * sin(t * 0.55 + k * 2.1) * 1.3, sin(t * 0.3 + k) * 0.08, k < 9 or k % 2 == 1]
		5:                                     # la chambre
			match m.genre:
				"moyeu":
					return [b, t * 0.05, true]
				"lit":
					return [Vector3(-16.5, 1.2 + sin(t * 0.5) * 0.4, -6), 0.35, true]
				"table":
					return [Vector3(14.5, 2.4 + sin(t * 0.4 + 1.0) * 0.4, -10), 0.5, true]
				"livre":
					return [Vector3(4.0, 0.9 + sin(t * 0.7) * 0.5, 14.5), 0.9 + t * 0.03, true]
				"livre_2":
					return [Vector3(17.5, 1.0 + sin(t * 0.6 + 2.0) * 0.5, 6.5), -0.4, true]
				"porte":
					return [Vector3(-10.5, 0.4 + sin(t * 0.6 + 3.0) * 0.3, 12.5), -0.9, true]
				"porte_2":
					return [Vector3(-1.0, 1.2 + sin(t * 0.5 + 4.0) * 0.4, -17.0), 1.45, true]
				"reveil":
					return [Vector3(26.0, 2.0, -1.5), t * 0.15, true]
			return [b, 0.0, false]
		6:                                     # le tapis roulant : tout part vers le couchant
			if meuble or k == 0:
				return [b, 0.0, false]
			var q := k - 1
			var col := q / 4
			var x := fposmod(col * 15.2 + (q % 2) * 7.6 + 38.0 - t * 2.3, 76.0) - 38.0
			var bout := smoothstep(28.0, 38.0, absf(x))
			return [Vector3(x, sin(q * 1.7) * 0.7 - bout * 26.0, ((q % 4) - 1.5) * 11.0), (PI * 0.5 * q) if k < 9 else 0.0, bout < 0.75]
		7:                                     # le ciel a basculé : trois étages, et l'on pèse moins lourd
			if meuble:
				return [b, 0.0, k == 25 or k == 26] if k != 25 and k != 26 else [Vector3(12.0 if k == 25 else -12.0, 8.6 + sin(t * 0.5 + k) * 0.5, 0), PI * 0.5, true]
			if k == 0 or k < 9:
				return [b * 1.08 + Vector3.UP * (0.0 if k == 0 else sin(t * 0.5 + k) * 0.8), 0.0, k == 0 or k % 2 == 1]
			var a2 := t * 0.07
			return [b.rotated(Vector3.UP, a2) * 0.98 + Vector3.UP * (4.3 if k % 2 else 0.6), a2, k % 4 != 0]
		8:                                     # une vague fait le tour du cadran
			if meuble:
				return [b, 0.0, false]
			return [b * (1.0 if k < 9 else 1.05) + Vector3.UP * (0.0 if k == 0 else sin(an * 2.0 - t * 0.9) * (1.1 if k < 9 else 2.2)), 0.0, true]
		9:                                     # minuit : le sol clignote, un morceau sur deux
			if meuble:
				return [b, 0.0, false]
			var tour := int(t / 6.5) % 2
			var reste := fposmod(t, 6.5)
			var mien := (k % 2) == tour
			return [b * 1.02 + Vector3.UP * (0.25 * sin(k * 2.0)), 0.0, k == 0 or mien or reste < 1.6]
		10:                                    # la chute : tout tombe en même temps que toi
			if meuble:
				return [Vector3(sin(k * 2.2), 0, cos(k * 2.2)) * 20.0 + Vector3.UP * (1.0 + sin(t * 1.3 + k) * 1.2), t * 0.12 + k, k != 21]
			return [b * (1.16 if k < 9 else 1.3) + Vector3(sin(t * 0.9 + k * 3.0), sin(t * 1.5 + k * 1.7) * 1.4, cos(t * 0.8 + k)) * (0.0 if k == 0 else 1.0), sin(t * 0.6 + k) * 0.12, k < 9 or k % 3 == 0]
		11:                                    # le dernier carré : il s'en va à mesure qu'il faiblit
			if k > 8:
				return [b, 0.0, false]
			var vie := float((boss as BossSoleil).barres()[0]) * 3.0 if is_instance_valid(boss) else 1.0
			return [b, 0.0, k == 0 or k % 2 == 1 or vie > 0.25 + k * 0.08]
	return [b, 0.0, not meuble]


func tableau(i: int) -> void:
	var avant := num
	num = i
	_but = JOURS[i]
	var f: int = FORMES[i]
	var av := i in AVENUE
	coucher_colonnes()
	sol_.arrive = -26.0 if i == TOUR else 30.0
	sol_.changer(_forme.bind(i), 6.0 if av or i == TOUR else 2.2)
	sol_.agite = 0.0 if f < 0 else [0.0, 0.3, 0.2, 0.0, 0.3, 0.0, 0.2, 0.2, 0.4, 0.6, 1.4, 0.8, 0.0][f]
	_folie_but = 0.12 if f < 0 else [0.0, 0.05, 0.1, 0.0, 0.25, 0.35, 0.15, 0.5, 0.6, 0.35, 1.0, 0.7, 0.0][f]
	_bascule_but = 0.0 if f < 0 else [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, PI, 0.0, 0.0, 0.5, 0.0, 0.0][f]
	_poussieres_v = 2.0 if f < 0 else [0.4, 0.8, 1.0, 0.5, 1.2, 0.8, 1.5, 3.0, 4.0, 2.0, 46.0, 6.0, 0.4][f]
	(_poussieres.material_override as ShaderMaterial).set_shader_parameter("part", 0.4 if f < 0 else [0.15, 0.3, 0.4, 0.4, 0.55, 0.35, 0.6, 0.7, 0.8, 0.6, 1.0, 1.0, 0.3][f])
	heros.pesanteur = 1.0 if f < 0 else [1.0, 1.0, 1.0, 1.0, 0.9, 0.9, 1.0, 0.55, 0.9, 1.0, 0.6, 1.0, 1.0][f]
	_vent = Vector3(-1.0, 0, 0) if f == 6 else Vector3.ZERO
	reve.fond = {"couleurs": 0.12} if f < 0 else [{}, {}, {}, {}, {"onde": 0.12}, {"onde": 0.2, "couleurs": 0.25}, {}, {"onde": 0.15, "couleurs": 0.3}, {"couleurs": 0.4}, {"couleurs": 0.25, "delave": 0.35}, {"couleurs": 0.7, "onde": 0.2}, {"delave": 0.75}, {}][f]
	_theiere.visible = i == 0
	_course = 7.0
	_court = false
	_allure = 0.0
	_mur.visible = av or i == TOUR
	_ville.visible = av
	_fut.visible = i == TOUR
	_fut.collision_layer = 1 if i == TOUR else 0
	for x in _debris:
		x.visible = not av and i != TOUR
	if is_instance_valid(boss):
		(boss as BossSoleil).rayon_arene = 46.0 if av else (26.0 if i == TOUR else 34.0)
	if i == TOUR:
		_mur.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, MER - 1.0, 0))
	else:
		_mur.transform = Transform3D(Basis.IDENTITY, Vector3(0, 20.0, MUR + 1.0))
	if i != avant and i < FIN:
		reve.bascule(0.55 + 0.45 * float(i % 3 == 0))
		monde.ecran.secousse(0.8)
		if i % 3 == 0 or i in [4, 7, 11, 13]:
			reve.coup({"miroir": 1.0}, 1.1)
		Bruits.jouer(heros, "boum", centre(), 0.45, 6.0)
		if av or i == TOUR:
			monde.ecran.message({3: "L'Avenue avance. Ne te laisse pas rattraper", 4: "La route tombe : saute de toit en toit", 5: "À midi pile, cache-toi sous un toit", 9: "La lumière monte : grimpe !"}[i], Color(1.0, 0.85, 0.45))


## Demandé par le boss : le morceau sous ce point s'en va
func effondrer_sous(p: Vector3, delai: float) -> void:
	var m := sol_.sous(p + Vector3.UP * 2.0)
	if m and sol_.solides().size() > 3:
		sol_.effondrer(m, delai, 6.0 if num < 12 else 9.0)


func places() -> Array:
	return sol_.solides().map(func(m: Morceaux.Morceau) -> Array: return [m.n.global_position, m.r])


## Tomber coûte la moitié de sa vie (sans jamais tuer) et l'on revient sur le sol le plus proche
func _repecher(h: Vector3) -> void:
	chutes += 1
	_ramener(_refuge(h))


## Où remettre le héros : sur l'avenue, assez loin devant le mur ; à la Tour, au-dessus de la lumière
func _refuge(h: Vector3) -> Vector3:
	var m: Morceaux.Morceau
	if num in AVENUE or num == TOUR:
		var vise := centre() + (Vector3(0, 0, -16) if num != TOUR else Vector3.UP * 8.0)
		var d := INF
		for x: Morceaux.Morceau in sol_.solides():
			var e := x.n.global_position - vise
			if x.chute > 1.0 or x.genre == "passage" or (num == TOUR and x.n.global_position.y < centre().y + 4.0):
				continue
			var l := absf(e.y) if num == TOUR else e.slide(Vector3.UP).length()
			if l < d:
				d = l
				m = x
	else:
		m = sol_.proche(h)
	return (m.n.global_position if m else centre() + Vector3.UP * 2.0) + Vector3.UP * 1.2


func _ramener(p: Vector3) -> void:
	heros.global_position = p
	heros.velocity = Vector3.ZERO
	heros.arreter_tout()
	heros.sans_lissage()
	heros.pivot_cam.global_position = p + Vector3.UP * 1.55
	if etat == "combat" and not monde.combat.invincible:
		monde.combat.pv = maxf(monde.combat.pv - monde.combat.pv_max * ArenaReve.CHUTE, 1.0)
		monde.combat._sans_coup = 1.0
		if is_instance_valid(boss):
			(boss as BossSoleil)._pv_vu = monde.combat.pv
	monde.combat._invuln = 1.6
	reve.coup({"inverse": 0.7, "tranches": 0.6}, 0.35)
	Bruits.jouer(heros, "sonnette", p, 0.6, 0.0)


## Le grappin est prêté par le combat : les toits et la Tour en ont besoin
func grappin_prete() -> bool:
	return true


func _eclairer(so: DirectionalLight3D) -> void:
	_so_ = so
	so.directional_shadow_max_distance = 110.0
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
	_jour = 0.0
	num = 0
	_folie = 0.0
	_bascule = 0.0
	if _so_:
		_teinter(0.0)
	tableau(0)
	sol_.poser()
	return BossSoleil.new()


## Tombé au combat : on reprend au début de la phase où l'on était. En Cauchemar, on recommence tout.
func recommencer() -> void:
	var ph := (boss as BossSoleil).heure if is_instance_valid(boss) and etat == "combat" else 0
	super()
	if etat != "gagne" and ph > 0 and int(Qualite.o.difficulte) < 3 and is_instance_valid(boss):
		(boss as BossSoleil).reprendre_a(ph)


func _vivre(dt: float) -> void:
	_defiler(dt)
	if absf(_jour - _but) > 0.001:
		_jour = move_toward(_jour, _but, dt * (0.55 if _but < 5.0 else 0.3))
		_teinter(_jour)
	_folie = lerpf(_folie, _folie_but, 1.0 - exp(-dt * 0.8))
	_bascule = lerpf(_bascule, _bascule_but, 1.0 - exp(-dt * 0.5))
	_ciel.set_shader_parameter("folie", _folie)
	_ciel.set_shader_parameter("bascule", _bascule)
	var m := _poussieres.material_override as ShaderMaterial
	var x = m.get_shader_parameter("monte")
	m.set_shader_parameter("monte", fposmod((float(x) if x != null else 0.0) + _poussieres_v * dt, 12000.0))
	if num == 13 and Engine.get_physics_frames() % 5 == 0:
		Vfx.gerbe(self, heros.global_position + Vector3(randf_range(-14, 14), -9, randf_range(-14, 14)), "poussiere", 5, 1.2)


func _recul() -> float:
	return 5.5 if num in AVENUE or num == TOUR else 4.2


## Son entrée. Il attendait : la table est mise pour deux.
func _presenter() -> void:
	var b := boss as BossSoleil
	var frere: bool = monde.combat.boss_vaincus.has("lune")
	b._cap = PI
	b._dir = Vector3(0, 0, -1)
	await Entree.jouer(monde, "soleil", "LE CADRAN", global_transform, [
		[Vector3(26, 17, 58), Vector3(14, 11, 46), Vector3(0, 2, -6)],
		[Vector3(-7.5, 2.2, -8.5), Vector3(-6.2, 2.6, -6.5), Vector3(-1.2, 3.0, 0)],
		[Vector3(2.6, 1.0, 8.5), Vector3(1.6, 1.4, 7.0), Vector3(0, 4.0, 0), func() -> void:
			b._cap = 0.0
			b._dir = Vector3(0, 0, 1)
			Bruits.jouer(heros, "sonnette", centre(), 0.7, 6.0)],
		[Vector3(1.4, 4.0, 7.6), Vector3(0.9, 4.2, 6.2), Vector3(0, 4.3, 0)],
		[Vector3(0, 9, 22), Vector3(0, 12, 30), Vector3(0, 3, 0), func() -> void:
			b.corps.art("seisme", 1.6, "lame")
			reve.bascule(1.0)
			reve.coup({"miroir": 1.0}, 1.4)
			sol_.agite = 2.0
			Vfx.onde(self, centre() + Vector3.UP, Color(1.0, 0.85, 0.4), 40.0, 1.2)
			Bruits.jouer(heros, "boum", centre(), 0.4, 9.0), 1.6],
		[Vector3(-2.4, 1.2, 9.5), Vector3(-1.8, 1.6, 8.0), Vector3(0.6, 3.6, 0), func() -> void: sol_.agite = 0.0]],
		["Il n'y a pas d'ombre, ici. Il n'y en a jamais eu.",
		"Une table. Deux tasses. L'une est froide depuis cent ans.",
		"« Ah. Vous voilà. Je vous avais aperçu, l'autre jour, avec le dragon. »" if monde.combat.boss_vaincus.has("ryu") else "« Ah. Vous avez pris l'escalier. Personne ne prend jamais l'escalier. »",
		"« Vous avez couché mon frère. C'est gentil. Moi, voyez-vous, je ne me couche pas. »" if frere else "« On me dit qu'il faut dormir. Je n'ai jamais essayé. »",
		"« Alors nous allons rester debout. Tous les deux. Longtemps. »"])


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
