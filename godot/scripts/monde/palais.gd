class_name Palais
extends Secret
## Chapitre 2, premier acte. Tout en haut du ciel, un grand palace ouvert, en ruine : trois prétendants ont mis Monsieur Soleil à terre
## et l'emploient comme valet. On arrive par la plaque (Plaque), on traverse ce qui reste (vide, dalles qui lâchent, pierres qui
## tombent, deux cours tenues par des archanges), on pousse la Porte du ciel, et on défie les prétendants l'un après l'autre.
## Rien de réaliste : pierre et feu en gros pixels, image entière à peine pixelisée (l'interface reste nette).
## Une cour vidée fait remonter la suite du chemin. Tomber ramène au dernier drapeau, sans rien perdre.

const OR := Color(1.0, 0.82, 0.38)
const RS := 30.0                           # la salle du trône
const SALLE := Vector3(0, 20, -285)
const PORTE := Vector3(0, 20, -232)
const DEMI := 12.0                         # largeur d'un battant
const PHRASES := [
	"« Attention où tu marches, je viens de balayer. Enfin. J'avais balayé avant que le plafond tombe. »",
	"« Bombance a glissé du trône. Je nettoierai demain. Le suivant, c'est l'oiseau. Ne lui dis surtout pas que c'est un oiseau. »",
	"« Il a perdu ? Il a roucoulé ? Il ne reste que Sa Majesté. C'est ma lampe qu'il a dans la main. Elle me manque un peu. »",
	"« Tu m'as rendu ma lampe. Je peux enlever le tablier, alors ? Viens. Plus haut, il y a des gens qui se battent pour de vrai. »",
]
const APRES := ["« J'ai… plus faim. C'est la première fois. »", "« Rrrou… Pardon. Je voulais dire : bien joué. »", "« Le trône ! Le trône a perdu, pas moi ! Notez-le quelque part ! »"]

static var porte := false                  # on arrive par la plaque : la fin de la montée se joue ici

var phase := "ruines"                      # ruines, salle, combat, gagne
var cours: Array = []                      # {c, r, qui, suite, etat, vivants, nom}
var rangs: Array = []                      # les prétendants assis au fond : [Pantin, …]
var _sols: Array = []                      # [centre du dessus, demi x, demi z, rayon (rond) ou 0, troncon]
var _lachent: Array = []                   # dalles qui tombent sous les pieds
var _troncons := {}                        # nom -> [nœud, sorti (0 à 1)]
var _repere := Vector3.ZERO
var _reperes: Array = []                   # [place, drapeau]
var _chutes: Array = []                    # gros morceaux qui tombent au loin
var _battants: Array[Node3D] = []
var _ouverte := false
var _soleil: Acteur
var _soleil_t := 0.0
var _pierre_t := 2.0
var _quai: Node3D
var _r := RandomNumberGenerator.new()


func centre() -> Vector3:
	return Vector3(9000, 1900, 6000)


func depart() -> Vector3:
	return centre() + (SALLE + Vector3(0, 0.6, RS - 4.0) if monde.combat.porte_ciel else Vector3(0, 0.6, 0))


func niveau() -> float:
	return centre().y + (SALLE.y if phase in ["salle", "combat", "gagne"] else 0.0)


func sol(x: float, z: float) -> float:
	var c := centre()
	var y := -INF
	for s: Array in _sols:
		var p: Vector3 = s[0]
		var d := Vector2(x - c.x - p.x, z - c.z - p.z)
		if (d.length() < s[3]) if float(s[3]) > 0.0 else (absf(d.x) < s[1] and absf(d.y) < s[2]):
			if s[4] == "" or float(_troncons[s[4]][1]) >= 1.0:
				y = maxf(y, p.y)
	return c.y + (y if y > -INF else -300.0)


func _recul() -> float:
	return 8.0


# ---------------------------------------------------------------- bâtir

func _construire() -> void:
	name = "Palais"
	_r.seed = 77
	ciel(env)
	Ruines.pixels = 0.12
	Ruines.pave = 3.1
	add_child(ecran_pixels())
	for n: String in ["cour1", "cour2"]:
		var x := Node3D.new()
		add_child(x)
		_troncons[n] = [x, 0.0]
		x.position.y = -70.0
	# le quai, et le pont brisé
	_quai = Plaque.disque()
	add_child(_quai)
	_rond_de(Vector3.ZERO, 11.0, 5.0)
	_dalle(Vector3(0, 0, -16.5), 9, 8)
	_dalle(Vector3(2.6, 0.7, -28), 7, 7)
	_dalle(Vector3(-2.4, 1.3, -39), 6.4, 6.4, "", true)
	_dalle(Vector3(1.6, 2.0, -49.5), 6.4, 6.4, "", true)
	_dalle(Vector3(0, 2.6, -60), 8, 7)
	# la cour des offrandes
	_dalle(Vector3(0, 3, -83), 32, 30)
	cours.append({"c": Vector3(0, 3, -83), "r": 13.0, "qui": [["archange", -6, -5], ["archange", 6, -5], ["cherubin", 0, -9]], "suite": "cour1", "etat": 0, "vivants": [], "nom": "LA COUR DES OFFRANDES"})
	# l'escalier effondré, qui part de côté et revient
	_dalle(Vector3(9, 3.8, -105), 7, 7, "cour1")
	_dalle(Vector3(15.5, 4.9, -115), 6, 6, "cour1", true)
	_dalle(Vector3(17, 6.0, -125), 6, 6, "cour1")
	_dalle(Vector3(13, 7.1, -135), 6, 6, "cour1", true)
	_dalle(Vector3(5, 8.2, -143), 8, 7, "cour1")
	# la cour des cloches
	_dalle(Vector3(0, 9, -167), 36, 32)
	cours.append({"c": Vector3(0, 9, -167), "r": 14.5, "qui": [["archange", -9, -3], ["archange", 9, -3], ["cherubin", -6, -10], ["cherubin", 6, -10], ["chef", 0, -8]], "suite": "cour2", "etat": 0, "vivants": [], "nom": "LA COUR DES CLOCHES"})
	# le grand escalier : large, solide, et le plafond qui tombe dessus
	for k in 8:
		_dalle(Vector3((_r.randf_range(-1.2, 1.2)), 10.2 + 1.24 * k, -187.0 - 4.1 * k), 17.0 + 0.6 * k, 4.0, "cour2")
	_dalle(Vector3(0, 20, -226), 44, 14)
	_batir_porte()
	_dalle(Vector3(0, 20, -244), 15, 22)
	batir_salle(self, SALLE)
	_sols.append([SALLE, 0.0, 0.0, RS, ""])
	_reperes_poser([Vector3(0, 0.6, 0), Vector3(0, 3.4, -71), Vector3(0, 9.4, -154), Vector3(0, 20.4, -223), SALLE + Vector3(0, 0.6, RS - 4.0)])
	_repere = depart() - centre()
	_decor()
	Ruines.pixels = 0.0
	Ruines.pave = 1.9
	if monde.combat.porte_ciel:
		_ouverte = true
		phase = "salle"
		for i in 2:
			_battants[i].rotation.y = [1.75, -1.75][i]
		(_battants[0].get_parent().get_node("verrou") as Node).queue_free()
		_quai.position = SALLE + Vector3(0, 0, RS - 4.0)
	# le valet
	_soleil = Acteur.new()
	add_child(_soleil)
	_soleil.installer("samourai")
	_soleil.scale = Vector3.ONE * 1.5
	valet(_soleil)
	_soleil.position = SALLE + Vector3(12, 0, 12)
	rangs = asseoir(self, SALLE, monde.combat.pretendants)


## Le ciel et la brume du palais
static func ciel(e: Environment) -> void:
	e.background_mode = Environment.BG_SKY
	var s := Sky.new()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ciel_palais.gdshader")
	s.sky_material = m
	s.radiance_size = Sky.RADIANCE_SIZE_32
	s.process_mode = Sky.PROCESS_MODE_QUALITY
	e.sky = s
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.78, 0.66, 0.86)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	e.fog_light_color = Color(0.95, 0.68, 0.56)
	e.fog_density = 0.0008
	e.fog_sky_affect = 0.0
	e.glow_enabled = true
	e.glow_intensity = 0.4


static func ecran_pixels() -> CanvasLayer:
	var l := CanvasLayer.new()
	l.layer = 3                              # sous les effets du combat et l'interface
	var b := BackBufferCopy.new()
	b.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	l.add_child(b)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/pixels_ecran.gdshader")
	r.material = m
	l.add_child(r)
	return l


func _eclairer(so: DirectionalLight3D) -> void:
	eclairer(so)


static func eclairer(so: DirectionalLight3D) -> void:
	so.light_energy = 1.08
	so.light_color = Color(1.0, 0.84, 0.66)
	so.rotation = Vector3(-0.82, 0.62, 0)
	so.directional_shadow_max_distance = 130.0


func _dalle(p: Vector3, sx: float, sz: float, troncon := "", lache := false) -> void:
	var h := 1.6
	var b := Ruines.dalle(_troncons[troncon][0] if troncon != "" else self, p - Vector3.UP * h * 0.5, Vector3(sx, h, sz), lache)
	b.set_meta("relief", true)
	_sols.append([p, sx * 0.5, sz * 0.5, 0.0, troncon])
	if lache:                                 # les dalles sombres lâchent : on le voit avant d'y poser le pied
		_lachent.append({"n": b, "p": b.position, "h": p, "x": sx * 0.5, "z": sz * 0.5, "t": 0.0, "troncon": troncon})


## Un sol rond, en secteurs : plancher plein, anneau d'or, rocher dessous
func _rond_de(p: Vector3, r: float, trou := 0.0) -> void:
	rond(self, p, r, trou)
	_sols.append([p, 0.0, 0.0, r, ""])


static func rond(parent: Node3D, p: Vector3, r: float, trou := 0.0) -> void:
	var t := Ruines.Tas.new()
	var clair := Ruines.mat(Ruines.MARBRE)
	var fonce := Ruines.mat(Ruines.MARBRE_2)
	var or_ := Ruines.mat(Ruines.OR)
	var couronnes := maxi(roundi((r - trou) / 3.2), 1)
	for a in couronnes:
		var r0 := trou + (r - trou) * a / couronnes
		var r1 := trou + (r - trou) * (a + 1) / couronnes - 0.12
		var m := maxi(roundi(TAU * r1 / 3.6), 6)
		for k in m:
			var g0 := (k + 0.015 + 0.5 * (a % 2)) * TAU / m
			var g1 := (k + 0.985 + 0.5 * (a % 2)) * TAU / m
			var y := -0.02 if (k * 7 + a * 3) % 5 else -0.07
			var bas := PackedVector3Array([Vector3(cos(g0) * r0, -0.6, sin(g0) * r0), Vector3(cos(g1) * r0, -0.6, sin(g1) * r0), Vector3(cos(g1) * r1, -0.6, sin(g1) * r1), Vector3(cos(g0) * r1, -0.6, sin(g0) * r1)])
			var haut := PackedVector3Array()
			for q in bas:
				haut.append(Vector3(q.x, y, q.z))
			t.prisme(or_ if a == couronnes - 1 and k % 3 == 0 else (clair if (k * 5 + a) % 4 else fonce), bas, haut)
	t.tour(fonce, Vector3(0, -1.6, 0), r * 0.96, r * 0.995, 1.35, 28)
	t.tour(Ruines.mat(Ruines.ROCHE), Vector3(0, -r * 0.24 - 1.6, 0), r * 0.5, r * 0.92, r * 0.24, 13)
	t.tour(Ruines.mat(Ruines.ROCHE), Vector3(0, -r * 0.62 - 1.6, 0), r * 0.08, r * 0.5, r * 0.38, 9)
	var s := StaticBody3D.new()
	s.set_meta("relief", true)
	var f := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = 3.0
	f.shape = c
	f.position.y = -1.5
	s.add_child(f)
	s.add_child(t.rendre())
	Toon.appliquer(s, 0.02, false, true, Ruines.pixels)
	parent.add_child(s)
	s.position = p


static func feu(parent: Node3D, p: Vector3, k: float, lampe := false) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = hash(p)
	for i in 22:
		var a := r.randf() * TAU
		var pied := Vector2(cos(a), sin(a)) * r.randf_range(0.05, 0.62)
		var c := Color(r.randf(), r.randf(), r.randf() * (1.0 - pied.length()))
		var t := r.randf_range(0.17, 0.34)
		for f: Array in [[Vector3.RIGHT, Vector3.UP], [Vector3.LEFT, Vector3.UP], [Vector3.UP, Vector3.BACK], [Vector3.BACK, Vector3.UP], [Vector3.FORWARD, Vector3.UP]]:
			var n: Vector3 = f[0]
			var u: Vector3 = f[1]
			var v := n.cross(u)
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				st.set_color(c)
				st.set_uv2(pied)
				st.set_normal(n)
				st.add_vertex(Vector3(pied.x, 0, pied.y) + (n + u * q.x + v * q.y) * t * 0.5)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/feu_pixel.gdshader")
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-1.5, -0.5, -1.5), Vector3(3, 4, 3))
	mi.position = p
	mi.scale = Vector3.ONE * k
	parent.add_child(mi)
	if lampe:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.5, 0.16)
		l.light_energy = 2.6
		l.omni_range = 7.0 * k
		parent.add_child(l)
		l.position = p + Vector3.UP * 1.2 * k


func _reperes_poser(l: Array) -> void:
	for p: Vector3 in l:
		var n := Node3D.new()
		add_child(n)
		n.position = p + Vector3(6.4, -0.5, -1.5)
		_maille(Reveil._tube(0.09, 3.6, 0.09, 6), Ruines.mat(Ruines.OR), Vector3(0, 1.8, 0), n)
		var d := _maille(Reveil._boite(1.4, 0.85, 0.08), _mat(Color(0.36, 0.38, 0.6)), Vector3(-0.72, 3.1, 0), n)
		_reperes.append([p, d])


## La Porte du ciel : deux tours, un fronton fendu, un soleil décroché, deux battants de barreaux d'or ; celui de droite pend
func _batir_porte() -> void:
	var t := Ruines.Tas.new()
	var clair := Ruines.mat(Ruines.MARBRE)
	var fonce := Ruines.mat(Ruines.MARBRE_2)
	var or_ := Ruines.mat(Ruines.OR)
	for s: float in [-1.0, 1.0]:
		var h := 46.0 if s < 0.0 else 38.0
		var x := s * (DEMI + 4.6)
		for k in int(h / 4.6):
			var l := 9.0 - 0.28 * k
			t.bloc(clair if k % 3 else fonce, Vector3(x, 4.6 * k + 2.3, 0), Vector3(l, 4.5, l), Basis.IDENTITY, 0.98)
			if k % 3 == 0:
				t.bloc(or_, Vector3(x, 4.6 * k + 0.4, 0), Vector3(l + 0.8, 0.7, l + 0.8), Basis.IDENTITY, 1.0)
		if s < 0.0:                             # la tour debout garde sa flèche ; l'autre est cassée net
			t.bloc(or_, Vector3(x, h + 0.6, 0), Vector3(9.6, 1.2, 9.6))
			t.tour(clair, Vector3(x, h + 1.2, 0), 4.2, 3.6, 6.0, 8)
			t.tour(or_, Vector3(x, h + 7.2, 0), 4.6, 0.1, 9.0, 8)
		else:
			t.bloc(clair, Vector3(x - 1.4, h - 0.4, 1.0), Vector3(4.6, 5.0, 4.4), Basis.from_euler(Vector3(0.1, 0.3, 0.14)), 0.7)
			t.bloc(fonce, Vector3(x + 2.0, h - 1.4, -1.6), Vector3(3.0, 3.2, 3.6), Basis.from_euler(Vector3(-0.2, 0.8, -0.2)), 0.6)
	# l'arc : des claveaux, il en manque quatre
	for k in 13:
		if k in [8, 9, 10, 11]:
			continue
		var a := PI - (k + 0.5) * PI / 13.0
		t.bloc(or_ if k == 6 else (clair if k % 2 else fonce), Vector3(cos(a) * (DEMI + 1.6), 28.0 + sin(a) * (DEMI + 1.6), 0), Vector3(4.0, 3.5, 5.0), Basis(Vector3.BACK, a - PI * 0.5).rotated(Vector3.UP, 0.0), 0.92)
	var n := Node3D.new()
	add_child(n)
	n.position = PORTE
	n.add_child(t.rendre())
	# le soleil du fronton : il ne tient plus que par un rayon
	var st := Ruines.Tas.new()
	var b := Basis(Vector3.RIGHT, PI * 0.5)
	st.tour(or_, Vector3(0, 0, -0.5), 4.4, 4.4, 1.2, 14, b)
	st.tour(Ruines.mat(Color(1.0, 0.86, 0.45)), Vector3(0, 0, 0.6), 3.4, 3.1, 0.6, 14, b)
	for k in 14:
		if k in [3, 4, 9]:
			continue
		var a := k * TAU / 14.0
		st.bloc(or_, Vector3(cos(a), sin(a), 0) * (6.4 if k % 2 else 5.8), Vector3(0.95, 3.4 if k % 2 else 2.2, 0.9), Basis(Vector3.BACK, a - PI * 0.5), 0.3)
	for s: float in [-1.0, 1.0]:                # deux croix à la place des yeux
		for u: float in [-1.0, 1.0]:
			st.bloc(fonce, Vector3(1.35 * s, 0.75, 1.2), Vector3(1.5, 0.36, 0.3), Basis(Vector3.BACK, u * PI * 0.25), 1.0)
	st.bloc(fonce, Vector3(0, -1.35, 1.2), Vector3(2.0, 0.36, 0.3), Basis(Vector3.BACK, 0.2), 1.0)
	var so := st.rendre()
	so.position = Vector3(1.6, 37.5, 2.6)
	so.rotation.z = -0.38
	n.add_child(so)
	for s: float in [-1.0, 1.0]:                # les battants
		var g := Ruines.Tas.new()
		var lx := DEMI - 0.2
		for y: float in [0.6, 9.0, 18.0, 27.0]:
			g.bloc(or_, Vector3(-s * lx * 0.5, y, 0), Vector3(lx, 0.8 if y > 1.0 else 1.2, 0.8), Basis.IDENTITY, 1.0)
		for k in 7:
			var x := -s * (0.4 + k * (lx - 0.8) / 6.0)
			var h := 27.0 + (3.6 * sin((k + 1) * 0.42) if k < 6 else 2.4)
			if s > 0.0 and k == 3:
				h = 12.0                          # un barreau arraché
			g.tour(or_, Vector3(x, 0, 0), 0.36, 0.3, h, 6)
			if h > 13.0:
				g.tour(or_, Vector3(x, h, 0), 0.6, 0.02, 1.9, 6)
		g.tour(or_, Vector3(-s * lx * 0.55, 13.6, -0.3), 3.0, 3.0, 0.7, 12, b)
		g.tour(clair, Vector3(-s * lx * 0.55, 13.6, -0.45), 2.2, 2.2, 1.0, 12, b)
		var v := StaticBody3D.new()
		n.add_child(v)
		v.position = Vector3(s * DEMI, 0, 0)
		if s > 0.0:
			v.rotation.z = -0.07
		v.add_child(g.rendre())
		_battants.append(v)
	Toon.appliquer(n, 0.03, false, true, 0.16)
	var ver := StaticBody3D.new()
	ver.name = "verrou"
	var f := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(DEMI * 2.0, 40, 1.4)
	f.shape = bx
	f.position.y = 20.0
	ver.add_child(f)
	n.add_child(ver)
	for s: float in [-1.0, 1.0]:
		var c := StaticBody3D.new()
		var fc := CollisionShape3D.new()
		var bc := BoxShape3D.new()
		bc.size = Vector3(9.2, 44, 9.2)
		fc.shape = bc
		c.add_child(fc)
		c.set_meta("relief", true)
		n.add_child(c)
		c.position = Vector3(s * (DEMI + 4.6), 22, 0)
	feu(n, Vector3(DEMI + 4.0, 38.5, 1.0), 4.2, true)
	feu(n, Vector3(-DEMI - 8.5, 0, 6.5), 1.9, true)


## La salle du trône : ronde, ouverte sur le ciel, des colonnes tout autour, un fronton éventré au fond
static func batir_salle(parent: Node3D, p: Vector3) -> void:
	rond(parent, p, RS)
	for k in 14:
		var a := (k + 0.5) * TAU / 14.0
		if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.3:      # le passage
			continue
		Ruines.colonne(parent, p + Vector3(cos(a), 0, sin(a)) * (RS + 3.4) + Vector3.DOWN * 1.2, [26.0, 11.0, 24.0, 17.0, 27.0][k % 5], 1.7, k % 5 in [1, 3])
	var t := Ruines.Tas.new()
	for k in 7:                                 # trois marches et leur tapis, au fond
		var z := -RS - 6.0 - k * 2.2
		t.bloc(Ruines.mat(Ruines.MARBRE if k % 2 else Ruines.MARBRE_2), Vector3(0, -2.0 + k * 1.25, z), Vector3(46.0 - k * 2.0, 3.6, 2.4), Basis.IDENTITY, 0.99)
		t.bloc(Ruines.mat(Color(0.7, 0.13, 0.2)), Vector3(0, -0.12 + k * 1.25, z + 0.05), Vector3(6.0, 0.16, 2.3), Basis.IDENTITY, 1.0)
	t.bloc(Ruines.mat(Ruines.MARBRE), Vector3(0, 5.2, -RS - 28.0), Vector3(52, 5.0, 15.0))
	var mi := t.rendre()
	var n := Node3D.new()
	n.add_child(mi)
	Toon.appliquer(n, 0.02, false, true, Ruines.pixels)
	parent.add_child(n)
	n.position = p
	for q: Array in [[Vector3(-21, 0, -14), 1.8], [Vector3(23, 0, -8), 1.4], [Vector3(-24, 0, 8), 1.3], [Vector3(20, 7.6, -58), 3.4], [Vector3(-22, 7.6, -56), 2.8]]:
		feu(parent, p + q[0], q[1], true)


## Les prétendants pas encore battus attendent, assis au fond, de plus en plus haut
static func asseoir(parent: Node3D, p: Vector3, battus: int, sauf := "") -> Array:
	var l := []
	for i in 3:
		if i < battus or BossPretendant.QUI[i] == sauf:
			l.append(null)
			continue
		var n := Pantin.new()
		parent.add_child(n)
		n.charger(BossPretendant.QUI[i], true, "res://assets/arsenal/lowpoly/palais", 0.045)
		n.scale = Vector3.ONE * 2.5
		n.position = p + Vector3([-16.0, 16.0, 0.0][i], 7.7, -RS - [26.0, 26.0, 29.0][i])
		n.rotation.y = [0.28, -0.28, 0.0][i]
		l.append(n)
	return l


## Monsieur Soleil, mais en tablier, et un balai à la place de la canne
static func valet(a: Acteur) -> void:
	BossSoleil._vetir(a)
	for m in a.squelette.find_children("*", "BoneAttachment3D", true, false):
		if (m as BoneAttachment3D).bone_name == "main_d":
			(m as Node3D).visible = false
	var bal := Node3D.new()
	var bois := Ruines.mat(Color(0.45, 0.28, 0.14))
	var paille := Ruines.mat(Color(0.86, 0.66, 0.25))
	BossOlympien._piece(bal, Reveil._tube(0.03, 1.7, 0.03, 6), bois, Vector3(0, -0.25, 0))
	BossOlympien._piece(bal, Reveil._boite(0.42, 0.42, 0.12), paille, Vector3(0, -1.2, 0))
	BossOlympien._piece(bal, Reveil._boite(0.24, 0.12, 0.13), Ruines.mat(Color(0.8, 0.2, 0.2)), Vector3(0, -0.96, 0))
	a.empoigner(0, bal)
	bal.rotation.z += 0.25
	var torse := BossOlympien._os(a, "torse")
	var tissu := Ruines.mat(Color(0.94, 0.93, 0.97))
	BossOlympien._piece(torse, Reveil._boite(0.42, 0.42, 0.05), tissu, Vector3(0, 0.1, 0.2))
	BossOlympien._piece(torse, Reveil._boite(0.58, 0.62, 0.05), tissu, Vector3(0, -0.42, 0.22))
	BossOlympien._piece(torse, Reveil._boite(0.62, 0.08, 0.5), Ruines.mat(Color(0.8, 0.2, 0.2)), Vector3(0, -0.13, 0))
	BossOlympien._piece(torse, Reveil._boite(0.26, 0.2, 0.06), Ruines.mat(Color(0.8, 0.2, 0.2)), Vector3(0, -0.45, 0.24))


## Ce qu'on ne touche pas : ailes éventrées, amas qui flottent et brûlent, statues couchées, nuages en cubes
func _decor() -> void:
	for i in 14:                               # deux colonnades géantes, de part et d'autre, de plus en plus hautes vers la Porte
		var s := -1.0 if i % 2 else 1.0
		var z := -34.0 - (i / 2) * 30.0
		var x := s * (31.0 + 4.0 * sin(i * 1.7))
		var y := -4.0 + -z * 0.06
		_ilot(Vector3(x, y, z), 9.0 + 2.0 * (i % 3))
		Ruines.colonne(self, Vector3(x, y, z), 22.0 + 1.6 * (i / 2) if i % 5 != 2 else 11.0, 1.9, i % 5 == 2)
		if i % 3 == 0:
			feu(self, Vector3(x - s * 3.4, y, z + 2.0), 2.2, i % 2 == 0)
	for q: Array in [[Vector3(-11, 3, -90), 1.5], [Vector3(12, 3, -74), 1.2], [Vector3(-15, 9, -160), 1.7], [Vector3(15, 9, -177), 1.4], [Vector3(-17, 20, -224), 1.6], [Vector3(3.6, 0.7, -30.5), 0.9]]:
		feu(self, q[0], q[1], true)
	for q: Array in [[Vector3(-13.5, 3, -72), 9.0, false], [Vector3(13.5, 3, -94), 5.0, true], [Vector3(-15.5, 9, -154), 6.0, true], [Vector3(15.5, 9, -154), 11.0, false], [Vector3(-15.5, 9, -180), 11.0, false], [Vector3(-7.5, 0, 6), 6.0, false], [Vector3(7.5, 0, 6), 3.4, true]]:
		Ruines.colonne(self, q[0], q[1], 0.95, q[2])
	Ruines.eboulis(self, -20, -210, 60, 15.0)
	# deux grandes cloches tombées, dans la cour qui porte leur nom
	var t := Ruines.Tas.new()
	for q: Array in [[Vector3(-11, 9, -178), 0.0, 2.6], [Vector3(12, 10.4, -164), 1.5, 2.0]]:
		var b := Basis(Vector3.BACK, q[1])
		var k: float = q[2]
		var m := Ruines.mat(Color(0.85, 0.58, 0.16))
		t.tour(m, q[0], k, k * 0.86, k * 0.3, 10, b)
		t.tour(m, q[0] + b * Vector3(0, k * 0.3, 0), k * 0.82, k * 0.5, k * 1.2, 10, b)
		t.tour(m, q[0] + b * Vector3(0, k * 1.5, 0), k * 0.5, k * 0.15, k * 0.3, 10, b)
	# les nuages : des tas de cubes, tout autour et loin dessous
	var c1 := _mat(Color(1.0, 0.9, 0.84))
	var c2 := _mat(Color(0.93, 0.74, 0.78))
	var nu := Ruines.Tas.new()
	for i in 46:
		var a := _r.randf() * TAU
		var d := _r.randf_range(48, 260)
		var o := Vector3(sin(a) * d, _r.randf_range(-60, -20), -120 + cos(a) * d)
		for k in 6:
			var g := _r.randf_range(7, 17) * (1.0 - 0.1 * k)
			nu.bloc(c1 if k % 2 else c2, o + Vector3(_r.randf_range(-14, 14), _r.randf_range(-3, 4), _r.randf_range(-10, 10)), Vector3(g, g * 0.5, g * 0.8), Basis.IDENTITY, 1.0)
	var mn := nu.rendre()
	mn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mn)
	var n := Node3D.new()
	n.add_child(t.rendre())
	Toon.appliquer(n, 0.02, false, true, 0.12)
	add_child(n)
	for i in 9:                                # ce qui tombe, au loin
		var b := Ruines.Tas.new()
		var g := _r.randf_range(2.2, 5.0)
		if i % 3 == 0:
			b.tour(Ruines.mat(Ruines.MARBRE), Vector3(0, -g, 0), g * 0.4, g * 0.38, g * 2.2, 10)
		else:
			b.bloc(Ruines.mat(Ruines.MARBRE if i % 2 else Ruines.MARBRE_2), Vector3.ZERO, Vector3(g, g * 0.7, g * 1.3), Basis.IDENTITY, 0.8)
		var x := Node3D.new()
		x.add_child(b.rendre())
		Toon.appliquer(x, 0.02, false, true, 0.12)
		if i % 2 == 0:
			feu(x, Vector3(0, g * 0.3, 0), g * 0.6)
		add_child(x)
		_chutes.append([x, Vector3(_r.randf_range(-1, 1), _r.randf_range(0.3, 1), _r.randf_range(-1, 1)).normalized(), _r.randf_range(9, 17)])
		_relacher(_chutes[-1], _r.randf_range(-60, 90))


func _ilot(p: Vector3, l: float) -> void:
	var t := Ruines.Tas.new()
	t.bloc(Ruines.mat(Ruines.MARBRE_2), Vector3(0, -0.6, 0), Vector3(l, 1.2, l), Basis.IDENTITY, 1.0)
	Ruines._rocher(t, _r, Vector3(0, -1.1, 0), Vector3(l, 1, l))
	var n := Node3D.new()
	n.add_child(t.rendre())
	Toon.appliquer(n, 0.02, false, true, 0.12)
	add_child(n)
	n.position = p


func _relacher(c: Array, y := 95.0) -> void:
	(c[0] as Node3D).position = Vector3((-1.0 if _r.randf() < 0.5 else 1.0) * _r.randf_range(27, 85), y, _r.randf_range(-250, -20))


# ---------------------------------------------------------------- arriver

func _presenter() -> void:
	if porte and not monde.combat.porte_ciel:
		await _arrivee()
	porte = false
	monde.interface.annoncer("LE PALAIS DU CIEL", OR, "CHAPITRE 2" if monde.combat.pretendants == 0 else "ENCORE %d PRÉTENDANT%s" % [3 - monde.combat.pretendants, "S" if monde.combat.pretendants < 2 else ""])
	monde.ecran.message("Quelqu'un a fait descendre le soleil. La porte est tout au fond." if phase == "ruines" else PHRASES[mini(monde.combat.pretendants, 3)], OR)


## La plaque perce la mer de nuages, et la Porte apparaît
func _arrivee() -> void:
	var e: Envers = monde.envers
	e._passer = false
	var cam := Camera3D.new()
	add_child(cam)
	cam.far = 3200.0
	cam.fov = 60.0
	cam.make_current()
	monde.interface.visible = false
	var pied := depart()
	heros._cap = PI
	var t := 0.0
	const D := 6.4
	while t < D and is_inside_tree() and not (e._passer and t > 0.4):
		var y := -46.0 * pow(1.0 - minf(t / 3.6, 1.0), 2.2)
		_quai.position.y = y
		heros.global_position = pied + Vector3.UP * y
		var u := smoothstep(0.0, 1.0, t / D)
		cam.position = Vector3(lerpf(-7.0, -2.2, u), lerpf(-34.0, 5.2, smoothstep(0.0, 0.72, t / D)), lerpf(17.0, 13.0, u))
		cam.look_at(global_position + Vector3(0, lerpf(-22.0, 14.0, smoothstep(0.1, 0.8, t / D)), -60.0))
		await get_tree().process_frame
		t += get_process_delta_time()
	if not is_inside_tree():
		return
	e._passer = false
	_quai.position.y = 0.0
	heros.global_position = pied
	Bruits.jouer(heros, "metal", pied, 0.4, 6.0)
	monde.ecran.secousse(0.5)
	monde.interface.visible = true
	heros.sans_lissage()
	heros.pivot_cam.global_position = pied + Vector3.UP * 1.55
	heros.cam.make_current()
	cam.queue_free()


# ---------------------------------------------------------------- vivre

func _physics_process(dt: float) -> void:
	if dedans != self or _fermee:
		return
	if not is_instance_valid(boss):
		boss = null
	_t += dt
	var h := heros.global_position
	var l := h - centre()
	for c: Array in _chutes:
		var n: Node3D = c[0]
		n.position.y -= float(c[2]) * dt
		n.rotate(c[1], dt * 0.5)
		if n.position.y < -110.0:
			_relacher(c)
	for i in rangs.size():
		if rangs[i]:
			var p: Pantin = rangs[i]
			p.poser("tete", Vector3(sin(_t * 1.1 + i) * 0.06, sin(_t * 0.6 + i * 2.0) * 0.25, 0))
			p.poser("corps", Vector3.ZERO, Vector3.ZERO, Vector3(1, 1.0 + sin(_t * 1.7 + i) * 0.015, 1))
			p.poser("bras_g", Vector3(-0.35, 0, 0.1))
			p.poser("bras_d", Vector3(-0.3 + sin(_t * 1.3 + i) * 0.05, 0, -0.1))
	_balayer(dt, l)
	heros.face_boss = boss != null and phase == "combat"
	heros.recul_boss = _recul()
	if monde.envers.occupe or heros.fige:
		return
	if phase == "ruines":
		_traverser(dt, l)
	else:
		_dans_la_salle(l)
	monde.interface.invite = _dire() if not monde.ecran_ouvert() else ""


## Monsieur Soleil balaie, d'un bout à l'autre, sans fin ; si l'on approche, il s'arrête et regarde
func _balayer(dt: float, l: Vector3) -> void:
	if _soleil == null:
		return
	var d := (l - _soleil.position).slide(Vector3.UP)
	if d.length() < 5.0:
		_soleil.vivre(dt, Vector3.ZERO, atan2(d.x, d.z), true)
		return
	_soleil_t += dt
	var k := fmod(_soleil_t, 16.0)
	var v := Vector3.ZERO
	var cap := 0.0
	if k < 7.0:
		cap = -PI * 0.5 + sin(k * 3.0) * 0.5
		v = Vector3(-1.2, 0, 0)
	elif k > 8.0 and k < 15.0:
		cap = PI * 0.5 + sin(k * 3.0) * 0.5
		v = Vector3(1.2, 0, 0)
	else:
		cap = PI
	_soleil.position += v * dt
	_soleil.vivre(dt, v, cap, true)


func _traverser(dt: float, l: Vector3) -> void:
	for i in _reperes.size():
		var p: Vector3 = _reperes[i][0]
		if p.z < _repere.z - 1.0 and (l - p).slide(Vector3.UP).length() < 7.0 and absf(l.y - p.y) < 3.0 and heros.au_sol:
			_repere = p
			(_reperes[i][1] as MeshInstance3D).material_override = _mat(OR, 0.6)
			Bruits.jouer(heros, "gemme", heros.global_position, 0.9, 4.0)
			Vfx.onde(self, heros.global_position, OR, 6.0, 0.4)
	for d: Dictionary in _lachent:               # elles tremblent, tombent, puis reviennent
		var n: Node3D = d.n
		var q: Vector3 = d.h
		var dessus := heros.au_sol and absf(l.x - q.x) < float(d.x) + 0.3 and absf(l.z - q.z) < float(d.z) + 0.3 and absf(l.y - q.y) < 0.9
		if d.t == 0.0 and dessus and (d.troncon == "" or float(_troncons[d.troncon][1]) >= 1.0):
			d.t = 0.001
			Bruits.jouer(heros, "craque", heros.global_position, 1.1, 1.0)
		elif d.t > 0.0:
			d.t += dt
			var e: float = d.t
			n.position = (d.p as Vector3) + (Vector3(sin(e * 50.0) * 0.07, 0, 0) if e < 1.1 else Vector3.DOWN * pow(e - 1.1, 2.0) * 13.0)
			if e > 3.6:
				d.t = 0.0
				n.position = d.p
	for nom: String in _troncons:                # un morceau du chemin qui remonte
		var x: Array = _troncons[nom]
		if float(x[1]) > 0.0 and float(x[1]) < 1.0:
			x[1] = minf(float(x[1]) + dt / 1.8, 1.0)
			(x[0] as Node3D).position.y = -70.0 * pow(1.0 - float(x[1]), 2.0)
	for c: Dictionary in cours:
		_vivre_cour(c, l)
	# le plafond tombe sur le grand escalier, et un peu sur le pont : toujours annoncé
	var danger := l.z < -186.0 and l.z > -218.0 or l.z < -20.0 and l.z > -58.0
	_pierre_t -= dt
	if danger and _pierre_t <= 0.0:
		_pierre_t = 1.7 if l.z < -100.0 else 2.6
		_pierre(heros.global_position + heros.velocity.slide(Vector3.UP).limit_length(9.0) * 0.8 + Vector3(_r.randf_range(-2, 2), 0, _r.randf_range(-2, 2)))
	if l.y < _hauteur_proche(l) - 12.0:
		monde.ecran.flash_ecran(0.3)
		_mettre_en(_repere)


## La hauteur du morceau de chemin le plus proche : douze mètres dessous, c'est une chute
func _hauteur_proche(l: Vector3) -> float:
	var y := 0.0
	var mieux := INF
	for s: Array in _sols:
		if s[4] != "" and float(_troncons[s[4]][1]) < 1.0:
			continue
		var p: Vector3 = s[0]
		var r: float = maxf(maxf(s[1], s[2]), s[3])
		var d := Vector2(l.x - p.x, l.z - p.z).length() - r
		if d < mieux:
			mieux = d
			y = p.y
	return y


func _pierre(p: Vector3) -> void:
	var o := Danger.au_sol(p)
	if o.y < centre().y - 100.0:
		return
	var b := Ruines.Tas.new()
	b.bloc(Ruines.mat(Ruines.MARBRE_2), Vector3.ZERO, Vector3(2.6, 2.2, 2.4), Basis.IDENTITY, 0.75)
	var n := Node3D.new()
	n.add_child(b.rendre())
	Toon.appliquer(n, 0.02, false, true, 0.12)
	add_child(n)
	n.global_position = o + Vector3.UP * 46.0
	n.rotation = Vector3(_r.randf(), _r.randf() * TAU, _r.randf())
	var tw := n.create_tween()
	tw.tween_property(n, "global_position", o + Vector3.UP * 0.8, 1.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(n.queue_free)
	Danger.zone(self, o, 2.3, 1.25, 15.0 * Difficulte.degats(monde.combat.niveau_heros()), heros, func(q: Vector3) -> void:
		Vfx.gerbe(self, q + Vector3.UP * 0.5, "poussiere", 26, 1.4)
		Bruits.jouer(heros, "impact", q, 0.6, 2.0))


func _vivre_cour(c: Dictionary, l: Vector3) -> void:
	var o: Vector3 = c.c
	if c.etat == 0 and (l - o).slide(Vector3.UP).length() < float(c.r) + 1.0 and absf(l.y - o.y) < 3.0:
		c.etat = 1
		monde.interface.annoncer(c.nom, OR, "VIDE-LA, ET LE CHEMIN REMONTERA")
		for q: Array in c.qui:
			var g: Vigile = Cherubin.new() if q[0] == "cherubin" else Vigile.new()
			g.calme = true
			g.cour = centre() + o
			g.rayon_cour = c.r
			add_child(g)
			g.preparer(monde, centre() + o + Vector3(q[1], 0, q[2]), q[0] == "chef", {"cherubin": "Chérubin", "chef": "Le Carillonneur"}.get(q[0], "Archange"))
			c.vivants.append(g)
			Vfx.boule(self, g.milieu(), Color(1.0, 0.9, 0.6), 2.2, 0.3)
		Bruits.jouer(heros, "sonnette", heros.global_position, 0.6, 4.0)
	elif c.etat == 1:
		c.vivants = c.vivants.filter(func(g: Variant) -> bool: return is_instance_valid(g) and not g.mort)
		if c.vivants.is_empty():
			c.etat = 2
			_troncons[c.suite][1] = 0.001
			Bruits.jouer(heros, "craque", heros.global_position, 0.5, 6.0)
			monde.ecran.secousse(0.7)
			monde.ecran.message("Le chemin remonte des nuages.", OR)


func _dans_la_salle(l: Vector3) -> void:
	var e := (l - SALLE).slide(Vector3.UP)
	if l.y < SALLE.y - 9.0:
		_mettre_en(SALLE + Vector3(0, 0.6, RS - 4.0))
	if phase == "combat" and e.length() > RS - 0.8:                       # un combat ne se quitte pas en reculant
		var p := centre() + SALLE + e.normalized() * (RS - 0.8)
		heros.global_position = Vector3(p.x, heros.global_position.y, p.z)
	if boss and phase == "combat":
		var b := (boss.global_position - centre() - SALLE).slide(Vector3.UP)
		if b.length() > RS - 5.0:
			var p := centre() + SALLE + b.normalized() * (RS - 5.0)
			boss.global_position = Vector3(p.x, boss.global_position.y, p.z)


func _a_la_porte(l: Vector3) -> bool:
	return not _ouverte and absf(l.x) < 9.0 and l.z < PORTE.z + 9.0 and l.y > 15.0


func _pres_du_valet() -> bool:
	return phase == "salle" and _soleil and heros.global_position.distance_to(_soleil.global_position) < 4.6


func _peut_defier(l: Vector3) -> bool:
	return phase == "salle" and monde.combat.pretendants < 3 and (l - SALLE).slide(Vector3.UP).length() < 16.0


func pres_de_l_entree() -> bool:
	return (heros.global_position - depart()).slide(Vector3.UP).length() < 4.6


func _dire() -> String:
	var l := heros.global_position - centre()
	var b := Touches.nom("agir")
	if phase in ["combat", "gagne"]:
		return ""
	if _pres_du_valet():
		return "%s : %s" % [b, "LE SUIVRE À L'OLYMPIA" if monde.combat.pretendants >= 3 else "PARLER AU BALAYEUR"]
	if _peut_defier(l):
		return "%s : DÉFIER %s" % [b, String(Boss.fiche_de(BossPretendant.QUI[monde.combat.pretendants]).nom).to_upper()]
	if _a_la_porte(l):
		return "%s : POUSSER LA PORTE DU CIEL" % b
	if pres_de_l_entree():
		return "%s : REDESCENDRE EN VILLE" % b
	return ""


func agir() -> bool:
	if monde.envers.occupe or heros.fige or monde.ecran_ouvert() or phase in ["combat", "gagne"]:
		return false
	var l := heros.global_position - centre()
	if _pres_du_valet():
		if monde.combat.pretendants >= 3:
			_vers_l_olympia()
		else:
			monde.ecran.message(PHRASES[monde.combat.pretendants], OR)
	elif _peut_defier(l):
		monde.defi.ouvrir(BossPretendant.QUI[monde.combat.pretendants])
	elif _a_la_porte(l):
		_pousser()
	elif pres_de_l_entree():
		sortir()
	else:
		return false
	return true


func _vers_l_olympia() -> void:
	var m := monde
	await sortir()
	Arene.entrer(m, "olympia")


## La Porte s'ouvre, et le palais avec
func _pousser() -> void:
	_ouverte = true
	heros.fige = true
	heros.velocity = Vector3.ZERO
	monde.envers.occupe = true
	monde.envers._passer = false
	monde.interface.invite = ""
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 62.0
	cam.far = 3200.0
	cam.make_current()
	Bruits.jouer(heros, "craque", heros.global_position, 0.4, 8.0)
	monde.ecran.secousse(1.0)
	var t := 0.0
	const D := 4.6
	while t < D and is_inside_tree() and not (monde.envers._passer and t > 0.4):
		var u := smoothstep(0.3, 3.6, t)
		_battants[0].rotation.y = 1.75 * u
		_battants[1].rotation.y = -1.75 * u
		cam.position = PORTE + Vector3(0, lerpf(3.0, 9.0, u), lerpf(26.0, 12.0, smoothstep(0.0, D, t)))
		cam.look_at(global_position + PORTE + Vector3(0, lerpf(17.0, 7.0, u), -30.0))
		await get_tree().process_frame
		t += get_process_delta_time()
	if not is_inside_tree():
		return
	_battants[0].rotation.y = 1.75
	_battants[1].rotation.y = -1.75
	(_battants[0].get_parent().get_node("verrou") as Node).queue_free()
	monde.combat.porte_ciel = true
	monde.combat.sauver()
	phase = "salle"
	_repere = SALLE + Vector3(0, 0.6, RS - 4.0)
	heros.cam.make_current()
	cam.queue_free()
	monde.envers.occupe = false
	heros.fige = false
	monde.interface.annoncer("LA SALLE DU TRÔNE", OR, "TROIS PRÉTENDANTS, ET CELUI QUI BALAIE")
	monde.ecran.message(PHRASES[0], OR)


# ---------------------------------------------------------------- les prétendants

## Depuis l'écran du défi : la difficulté est choisie, le combat commence
func defier(difficulte: int) -> void:
	if _difficulte < 0:
		_difficulte = int(Qualite.o.difficulte)
	Qualite.o.difficulte = clampi(difficulte, 0, 3)
	Difficulte.regler_alertes()
	Note.debut(monde.combat)
	var i: int = monde.combat.pretendants
	_poser_champion(BossPretendant.QUI[i])
	if rangs[i]:
		(rangs[i] as Node3D).visible = false
	_soleil.visible = false                    # il se met à l'abri, avec son balai
	phase = "combat"
	etat = "combat"
	if (heros.global_position - boss.global_position).slide(Vector3.UP).length() < 14.0:
		_mettre_en(SALLE + Vector3(0, 0.6, 14.0))
	boss.attend = false
	boss._reveil()
	monde.interface.annoncer(String(boss.fiche.nom).to_upper(), boss.fiche.couleur, String(boss.fiche.titre).to_upper())


func _poser_champion(nom: String) -> void:
	if is_instance_valid(boss):
		boss.queue_free()
	for n in get_tree().get_nodes_in_group("menace"):
		(n as Node).queue_free()
	boss = Boss.creer(nom)
	boss.magie = monde.combat.magie
	boss.set_meta("sanctuaire", true)
	boss.maison = centre() + SALLE
	boss.attend = true
	add_child(boss)
	boss.global_position = centre() + SALLE + Vector3(0, 0.1, -10)
	boss.preparer(nom, int(Boss.fiche_de(nom).niveau), heros)
	boss.vaincu.connect(monde.combat.ennemi_vaincu)
	boss.vaincu.connect(func(_c: Cible) -> void: _gagne())
	boss.enrage.connect(func(x: Boss) -> void: monde.ecran.message("%s s'enrage !" % x.fiche.nom, x.fiche.couleur))


func _gagne() -> void:
	etat = "gagne"
	phase = "gagne"
	heros.face_boss = false
	var c: Combat = monde.combat
	var i: int = c.pretendants
	var f := Boss.fiche_de(BossPretendant.QUI[i])
	c.pretendants = mini(i + 1, 3)
	c.gagner_xp(float(f.xp) * float(Difficulte.d().xp))
	c.pv = c.pv_max
	c.mana = c.mana_max
	c.sauver()
	Bruits.jouer(heros, "victoire", heros.global_position, 1.0, 2.0)
	Note.montrer(monde, BossPretendant.QUI[i], essais)
	essais = 0
	monde.ecran.message(APRES[i], f.couleur)
	await _attendre(5.0)
	if not is_inside_tree() or dedans != self or _fermee:
		return
	_rendre_difficulte()
	etat = "attente"
	phase = "salle"
	_soleil.visible = true
	monde.ecran.message(PHRASES[c.pretendants], OR)
	if c.pretendants >= 3:
		monde.interface.annoncer("LE PALAIS EST LIBRE", OR, "LE BALAYEUR A QUELQUE CHOSE À TE MONTRER")


## La vie est tombée à zéro
func recommencer() -> void:
	if phase == "gagne":
		return
	monde.combat.pv = monde.combat.pv_max
	monde.combat.mana = monde.combat.mana_max
	monde.ecran.flash_ecran(0.5)
	if phase == "combat":
		essais += 1
		if is_instance_valid(boss):
			boss.queue_free()
		boss = null
		for n in get_tree().get_nodes_in_group("menace"):
			(n as Node).queue_free()
		if rangs[monde.combat.pretendants]:
			(rangs[monde.combat.pretendants] as Node3D).visible = true
		_soleil.visible = true
		_rendre_difficulte()
		etat = "attente"
		phase = "salle"
		_mettre_en(SALLE + Vector3(0, 0.6, 14.0))
		monde.ecran.message("« Relève-toi. J'ai gardé ta place, et j'ai balayé autour. »", OR)
		return
	for c: Dictionary in cours:                  # la cour où l'on est tombé se remplit à nouveau
		if c.etat == 1:
			for g in c.vivants:
				if is_instance_valid(g):
					g.queue_free()
			c.vivants = []
			c.etat = 0
	_mettre_en(_repere)


func _mettre_en(p: Vector3) -> void:
	heros.global_position = centre() + p
	heros.velocity = Vector3.ZERO
	heros.arreter_tout()
	heros.sans_lissage()
	heros.pivot_cam.global_position = heros.global_position + Vector3.UP * 1.55


func ranger() -> void:
	porte = false
	super()
