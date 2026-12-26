class_name Cite
extends Node3D
## LA VILLE DU DESSOUS : deux kilomètres de pente où l'on va où l'on veut. Sept quartiers (Secteur), chacun tourné à sa façon ;
## entre eux, de la nature (Nature) : bois luisant, collines aux cerisiers, cimetière des machines, canyon, toundra, cristaux ;
## des routes les relient. Le plan est dans Plan ; ici on bâtit tout et on sait dire, en tout point, le sol et le lieu.

const BORD := Plan.BORD
static var CHANTIER := Plan.en(3, 38.0, -200.0)                 # la cour du colosse, dans les Ateliers
static var BELVEDERE := Plan.en(6, 0.0, -Plan.fond(6) - 62.0, BORD)      # la place du dragon
const TOUR := Vector3(-38.0, 172.0, -168.0)  # le toit de la Tour Zéro, au cœur du Centre Néon : Tetsuryū nous y dépose
const TOUR_HAUT := 64.0                  # le morceau du sommet, qui peut disparaître
## les gratte-ciel autour d'elle, sur des îlots où ne passe aucun circuit : [x, z, altitude du sommet]
const GRATTE_CIEL := [[-168.0, -296.0, 222.0], [38.0, -296.0, 196.0], [-38.0, -360.0, 236.0], [168.0, -360.0, 268.0], [168.0, -232.0, 210.0], [-168.0, -360.0, 250.0]]
static var LUNE := Vector3(-330.0, BELVEDERE.y - BORD, -1510.0)          # l'observatoire de Monsieur Lune

var secteurs: Array[Secteur] = []
var nature: Nature
var lampes: Array[OmniLight3D] = []
var rails: Array = []                    # barres à glisser, dans le repère de la ville
var places: Array = []                   # [centre, rayon] : lieux dégagés (robots, éclats)
static var neuve := false                # la ville neuve est bâtie au-delà du belvédère
var fond: Array[AABB] = []               # emprise des tours du fond
var tour_haut: StaticBody3D
var rng := RandomNumberGenerator.new()


# ================================================================ le sol, partout

## Altitude de la chaussée le long de l'axe central (l'intro s'y promène)
static func pente(z: float) -> float:
	return Plan.pente(0, z) if z > -Plan.fond(0) else sol(0.0, z)


## Lieu où l'on se trouve : 0 à 6 les quartiers, 7 à 12 la nature (Plan.LIEUX)
static func zone(x: float, z: float) -> int:
	if x < -240.0 and x > -380.0 and z < -1455.0:
		return 6                             # l'observatoire
	var i := Plan._case(x, z)
	return int(Plan.lieu[i]) if i >= 0 and Plan.fait else 6


static func _dalle_en(x: float, z: float) -> float:
	if neuve and z < -1518.0 and absf(x) <= 110.0:
		var n := VilleNeuve.sol(x, z)
		if n < INF:
			return n
	if absf(x) < 62.0 and z >= 0.0 and z < 70.0:
		return 0.0                           # l'esplanade de l'ascenseur
	if absf(x) < 104.0 and z < -1434.0 and z > -1544.0:
		return BELVEDERE.y - BORD
	if Vector2(x - LUNE.x, z - LUNE.z).length() < 34.0 or x > LUNE.x and x < Plan.JETEE.x + 4.0 and absf(z - LUNE.z) < 7.0:
		return LUNE.y
	return INF


## Altitude du sol en un point quelconque : avenue, rue, lot, route ou terre
static func sol(x: float, z: float) -> float:
	return _sol(x, z, 0.0)


## Le même, trottoirs et terrasses compris (zones d'attaque, débris, gemmes)
static func sol_net(x: float, z: float) -> float:
	return _sol(x, z, BORD)


static func _sol(x: float, z: float, bord: float) -> float:
	var d := _dalle_en(x, z)
	if d < INF:
		return d + (0.0 if d == LUNE.y and x < -200.0 else bord)
	var v := Plan.ville(x, z)
	if v < 0:
		return Plan.sol(x, z) if Plan.fait else z * 0.155
	var l := Plan.local(v, x, z)
	var y0: float = Plan.VILLES[v][2]
	var t := fposmod(-l.y, Plan.RANG)
	for a in Plan.VILLES[v][3]:
		var e := absf(l.x - float(a[0]))
		if e < float(a[1]) * 0.5:
			return y0 + Plan.pente(v, l.y) + (bord if e > float(a[1]) * 0.5 - float(a[2]) and (t > Plan.RUE or t < 3.4 or t > Plan.RUE - 3.4) else 0.0)
	var r := int(-l.y / Plan.RANG)
	if t < Plan.RUE:
		return y0 + Plan.niveaux[v][r] + (0.0 if t > 3.4 and t < Plan.RUE - 3.4 else bord)
	return y0 + Plan.niveaux[v][r if t < Plan.RUE + Plan.ILOT * 0.5 else r + 1] + bord


## Vrai au milieu d'un îlot bâti
static func dans_ilot(x: float, z: float) -> bool:
	var v := Plan.ville(x, z)
	if v < 0:
		return false
	var l := Plan.local(v, x, z)
	if fposmod(-l.y, Plan.RANG) < Plan.RUE:
		return false
	for a in Plan.VILLES[v][3]:
		if absf(l.x - float(a[0])) < float(a[1]) * 0.5:
			return false
	return true


# ================================================================ construction

func construire() -> void:
	for e in etapes():
		e.call()


## La construction en petits morceaux, à appeler dans l'ordre (voir Envers.avancer)
func etapes() -> Array[Callable]:
	rng.seed = 5
	var l: Array[Callable] = [_plan]
	for v in Plan.VILLES.size():
		var s := Secteur.new()
		add_child(s)
		secteurs.append(s)
		s.nommer(self, v)
		l.append(s.preparer)
		l.append_array(s.etapes())
		l.append(_recueillir.bind(s))
	nature = Nature.new()
	add_child(nature)
	nature.cite = self
	l.append_array(nature.etapes())
	l.append_array([_observatoire, _horizon, _tour_zero] as Array[Callable])
	return l


func _plan() -> void:
	Plan.calculer()
	for k in [["cite_carte", Plan.image_quartiers()], ["cite_misere", Plan.image_misere()]]:
		var t := ImageTexture.create_from_image(k[1])
		_cartes.append(t)
		RenderingServer.global_shader_parameter_set(k[0], t)


static var _cartes := []                 # gardées en vie : les matières les lisent


## Barres et lieux d'un quartier, remis dans le repère de la ville
func _recueillir(s: Secteur) -> void:
	for r in s.rails:
		rails.append([s.transform * (r[0] as Vector3), s.transform * (r[1] as Vector3)])
	for p in s.places:
		places.append([s.transform * (p[0] as Vector3), p[1]])


func lampe(p: Vector3, c: Color, portee := 19.0, force := 48.0) -> void:
	lampes.append(Secteur.lumiere(self, p, c, portee, force))


## La plate-forme d'où l'on regarde Monsieur Lune dans les yeux, au bout de son éperon
func _observatoire() -> void:
	var m := Matieres.modele("observatoire")
	var mi := MeshInstance3D.new()
	mi.mesh = m[0]
	mi.position = LUNE
	add_child(mi)
	var c := StaticBody3D.new()
	c.position = LUNE
	add_child(c)
	var f := CollisionShape3D.new()
	f.shape = m[1]
	c.add_child(f)
	for k in 6:
		var a := (k + 0.5) * TAU / 6.0
		lampe(LUNE + Vector3(cos(a) * 29.0, 1.6, sin(a) * 29.0), Color(1.0, 0.86, 0.62), 15.0, 26.0)
	var pts := []
	for k in 25:
		var a := 0.24 + (TAU - 0.48) * k / 24.0
		pts.append(LUNE + Vector3(cos(a) * 33.5, 1.12, sin(a) * 33.5))
	for k in 24:
		rails.append([pts[k], pts[k + 1]])
	for s in [-1.0, 1.0]:
		rails.append([LUNE + Vector3(33.0, 1.12, s * 6.75), LUNE + Vector3(84.0, 1.12, s * 6.75)])


## Les autres villes au loin : plantées dans la brume du vide, et derrière les falaises qui ferment celle-ci
func _horizon() -> void:
	var tailles := [Vector3(34, 330, 30), Vector3(26, 420, 26), Vector3(48, 270, 24), Vector3(22, 360, 40), Vector3(40, 520, 34), Vector3(30, 300, 30)]
	for k in 6:
		var m := _bloc(tailles[k], "fac_" + ["a", "b", "c", "d", "e", "f"][k], k)
		var ts := []
		for j in 54:
			var p := Vector3.ZERO
			if j % 3 == 0:
				p = Vector3(rng.randf_range(1040.0, 1500.0) * (1.0 if j % 2 else -1.0), 0, rng.randf_range(-1700, 500))
				p.y = p.z * 0.155 + rng.randf_range(-120.0, 60.0)
			else:
				p = Vector3(rng.randf_range(-1500, 1500), 0, rng.randf_range(-2600, -1690))
				p.y = -250.0 - (tailles[k] as Vector3).y * rng.randf_range(0.35, 0.95)
			# rien entre la lunette de l'observatoire et la lune
			if p.z < LUNE.z and absf(p.x - LUNE.x - 15.0 - (LUNE.z + 20.0 - p.z) * Lune.DIR.x / -Lune.DIR.z) < 95.0:
				continue
			ts.append(Transform3D(Basis(Vector3.UP, rng.randi() % 4 * PI * 0.5), p))
			var g: Vector3 = (ts[-1].basis * (tailles[k] as Vector3)).abs()
			fond.append(AABB(p - Vector3(g.x * 0.5, 0, g.z * 0.5), g))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m
		mm.instance_count = ts.size()
		for j in ts.size():
			mm.set_instance_transform(j, ts[j])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)


## Elle avale son îlot tout entier, comme les gratte-ciel qui l'entourent
func _tour_zero() -> void:
	for i in GRATTE_CIEL.size():
		var g: Array = GRATTE_CIEL[i]
		var t := Vector3(43.5, float(g[2]) + 80.0, 43.5)
		var b := StaticBody3D.new()
		b.position = Vector3(g[0], -80.0, g[1])
		var mi := MeshInstance3D.new()
		mi.mesh = _bloc(t, "fac_" + ["c", "a", "e", "b", "d", "f"][i], i, [0.7, 0.2, 0.1])
		b.add_child(mi)
		var y := 0.0
		for e in 3:
			var cs := CollisionShape3D.new()
			var f := BoxShape3D.new()
			f.size = Vector3(43.5 * pow(0.76, e), t.y * [0.7, 0.2, 0.1][e], 43.5 * pow(0.76, e))
			cs.shape = f
			cs.position.y = y + f.size.y * 0.5
			y += f.size.y
			b.add_child(cs)
		add_child(b)
		fond.append(AABB(b.position - Vector3(22, 0, 22), t))
	fond.append(AABB(Vector3(TOUR.x - 26.0, -80.0, TOUR.z - 26.0), Vector3(52.0, TOUR.y + 95.0, 52.0)))      # et la place de se battre au-dessus
	for p in places:                         # une patrouille ne naît pas dans un mur : elle sort dans la rue
		for g in GRATTE_CIEL + [[TOUR.x, TOUR.z, 0.0]]:
			if absf(p[0].x - float(g[0])) < 24.0 and absf(p[0].z - float(g[1])) < 24.0:
				var z := roundf((float(g[1]) + 40.0) / Plan.RANG) * Plan.RANG - Plan.RUE * 0.5
				p[0] = Vector3(p[0].x, sol(p[0].x, z), z)
	for x in [[Vector3(43.0, TOUR.y - TOUR_HAUT + 40.0, 43.0), -40.0], [Vector3(43.0, TOUR_HAUT - 3.0, 43.0), TOUR.y - TOUR_HAUT]]:
		var b := StaticBody3D.new()
		b.position = Vector3(TOUR.x, x[1], TOUR.z)
		var mi := MeshInstance3D.new()
		mi.mesh = _bloc(x[0], "fac_b", 0, [1.0])
		b.add_child(mi)
		var cs := CollisionShape3D.new()
		var f := BoxShape3D.new()
		f.size = x[0]
		cs.shape = f
		cs.position.y = (x[0] as Vector3).y * 0.5
		b.add_child(cs)
		add_child(b)
		tour_haut = b


func _bloc(t: Vector3, fac: String, k: int, parts := [0.62, 0.25, 0.13]) -> ArrayMesh:
	var m := ArrayMesh.new()
	var a := SurfaceTool.new()
	var b := SurfaceTool.new()
	a.begin(Mesh.PRIMITIVE_TRIANGLES)
	b.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y := 0.0
	var ech := 1.0
	for e in parts.size():
		var h: float = t.y * float(parts[e])
		var x := t.x * 0.5 * ech
		var z := t.z * 0.5 * ech
		var c := [Vector3(-x, 0, z), Vector3(x, 0, z), Vector3(x, 0, -z), Vector3(-x, 0, -z)]
		var u := 0.0
		for i in 4:
			var p: Vector3 = c[i]
			var q: Vector3 = c[(i + 1) % 4]
			var l := p.distance_to(q)
			var pts := [p + Vector3(0, y, 0), p + Vector3(0, y + h, 0), q + Vector3(0, y + h, 0), q + Vector3(0, y, 0)]
			var uv := [Vector2(u, -y), Vector2(u, -y - h), Vector2(u + l, -y - h), Vector2(u + l, -y)]
			for j in [0, 1, 2, 0, 2, 3]:
				a.set_uv(uv[j])
				a.add_vertex(pts[j])
			# liseré lumineux au sommet de chaque gradin
			var o := (q - p).cross(Vector3.UP).normalized() * -0.4
			var lis := [p + o + Vector3(0, y + h - 1.2, 0), p + o + Vector3(0, y + h, 0), q + o + Vector3(0, y + h, 0), q + o + Vector3(0, y + h - 1.2, 0)]
			for j in [0, 1, 2, 0, 2, 3]:
				b.add_vertex(lis[j])
			u += l
		for j in [0, 3, 2, 0, 2, 1]:
			a.set_uv(Vector2(c[j].x, c[j].z) * 0.02)
			a.add_vertex(c[j] + Vector3(0, y + h, 0))
		y += h
		ech *= 0.76
	a.generate_normals()
	a.generate_tangents()
	b.generate_normals()
	a.commit(m)
	b.commit(m)
	m.surface_set_material(0, Matieres.mat(fac))
	m.surface_set_material(1, Matieres.mat("neon_c" if k % 2 else "neon_v"))
	return m


# ================================================================ lumière

static func environnement() -> Environment:
	var e := Environment.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/cite/ciel.gdshader")
	var nt := NoiseTexture2D.new()
	nt.width = 512
	nt.height = 512
	nt.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.012
	fn.fractal_octaves = 5
	nt.noise = fn
	sm.set_shader_parameter("grain", nt)
	var ciel := Sky.new()
	ciel.sky_material = sm
	ciel.radiance_size = Sky.RADIANCE_SIZE_128
	ciel.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	e.background_mode = Environment.BG_SKY
	e.sky = ciel
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.2, 0.26, 0.6)
	e.ambient_light_energy = 0.7
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.5
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	e.fog_light_color = Color(0.05, 0.07, 0.2)
	e.fog_density = 0.004
	e.fog_sky_affect = 0.0
	e.glow_enabled = true
	e.glow_intensity = 0.5
	e.glow_strength = 0.95
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.1
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT if false else Environment.GLOW_BLEND_MODE_SCREEN
	return e
