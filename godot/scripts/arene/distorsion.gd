class_name Distorsion
extends ColorRect
## Les distorsions qui montrent la puissance des sorts, à deux niveaux :
##  - la vision (plein écran, sous l'interface) : ondes de choc, pincements gravitationnels, tourbillons,
##    séparation des couleurs sur les très gros coups ;
##  - la carte (dans le monde) : anneau qui fait onduler le sol, dôme de choc, brume de chaleur.
## Sans en abuser : rien pour les petits sorts, au plus 6 ondes à la fois, plus rien après DUREE_MAX (voulu par le créateur :
## un éclair de distorsion, jamais une image qui reste tordue ; seul l'air chaud au-dessus des flammes continue), et un réglage
## global (touche F : coupée, douce, forte).

const DUREE_MAX := 0.12                  # secondes réelles
const NIVEAUX := [0.0, 1.0, 1.6]
const NOMS := ["coupée", "douce", "forte"]

static var reglage := 1.0
static var _instance: Distorsion
static var _bruit: NoiseTexture2D

var _mat: ShaderMaterial
var _ondes: Array = []        # {pos, noeud, rayon, force, duree, t}
var _pinces: Array = []
var _tourbillons: Array = []
var _lentilles: Array = []
var _aberration := 0.0


func _ready() -> void:
	_instance = self
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/distorsion_ecran.gdshader")
	material = _mat
	visible = false


static func changer_reglage() -> String:
	var i := NIVEAUX.find(reglage)
	i = (i + 1) % NIVEAUX.size()
	reglage = NIVEAUX[i]
	return NOMS[i]


static func nom_reglage() -> String:
	var i := NIVEAUX.find(reglage)
	return NOMS[maxi(i, 0)]


# ---------------------------------------------------------------- vision (écran)

## Onde de choc : un anneau qui déforme l'image en s'élargissant jusqu'à « rayon » mètres
static func onde(pos: Vector3, rayon: float, force: float, duree := 0.55) -> void:
	if _instance == null or reglage <= 0.0 or force <= 0.0:
		return
	if _instance._ondes.size() >= 6:
		_instance._ondes.pop_front()
	_instance._ondes.append({"pos": pos, "noeud": null, "rayon": rayon, "force": force, "duree": minf(duree, DUREE_MAX), "t": 0.0})


## Pincement gravitationnel : l'image est aspirée vers le point (ou vers un nœud qu'on suit)
static func pince(pos: Vector3, rayon: float, force: float, duree: float, noeud: Node3D = null) -> void:
	if _instance == null or reglage <= 0.0:
		return
	if _instance._pinces.size() >= 4:
		_instance._pinces.pop_front()
	_instance._pinces.append({"pos": pos, "noeud": noeud, "rayon": rayon, "force": force, "duree": minf(duree, DUREE_MAX), "t": 0.0})


## Lentille gravitationnelle : une « masse » invisible courbe l'image autour d'elle, comme une planète ou un
## trou noir. masse = rayon d'Einstein en mètres (taille de l'anneau), influence = jusqu'où ça déforme.
## montee : temps pour atteindre toute sa force (la main qui se charge, l'astre qui grossit).
static func lentille(pos: Vector3, influence: float, masse: float, duree: float, noeud: Node3D = null, montee := 0.25, coeur_opaque := false) -> Dictionary:
	if _instance == null or reglage <= 0.0:
		return {}
	if _instance._lentilles.size() >= 4:
		_instance._lentilles.pop_front()
	var e := {"pos": pos, "noeud": noeud, "rayon": influence, "force": masse, "duree": minf(duree, DUREE_MAX), "t": 0.0, "montee": minf(montee, DUREE_MAX * 0.3), "opaque": coeur_opaque}
	_instance._lentilles.append(e)
	return e


## Arrête une lentille plus tôt (en douceur)
static func relacher(e: Dictionary, fin := 0.2) -> void:
	if e.is_empty():
		return
	e.duree = minf(e.duree, e.t + fin)


## Tourbillon : l'image tourne autour du point (tornades)
static func tourbillon(noeud: Node3D, rayon: float, angle: float, duree: float) -> void:
	if _instance == null or reglage <= 0.0:
		return
	if _instance._tourbillons.size() >= 4:
		_instance._tourbillons.pop_front()
	_instance._tourbillons.append({"pos": noeud.global_position, "noeud": noeud, "rayon": rayon, "force": angle, "duree": minf(duree, DUREE_MAX), "t": 0.0})


## Séparation des couleurs, brève (très gros coups seulement)
static func aberration(a: float) -> void:
	if _instance == null or reglage <= 0.0:
		return
	_instance._aberration = maxf(_instance._aberration, a * 0.012)


## Le « choc » d'un sort selon sa puissance (0 à 1) : rien en dessous de 0,25, puis le sol ondule,
## puis la vision, puis dôme et couleurs pour les plus forts.
static func choc(parent: Node, pos: Vector3, rayon: float, intensite: float) -> void:
	if reglage <= 0.0 or intensite < 0.25:
		return
	var k := clampf(intensite, 0.0, 1.0)
	anneau_sol(parent, pos, rayon * (1.6 + k), 0.55 + 0.3 * k, 0.045 + 0.05 * k)
	if k >= 0.45:
		onde(pos + Vector3.UP, rayon * (1.8 + k * 1.5), 0.5 + 0.7 * k, 0.45 + 0.25 * k)
	if k >= 0.75:
		dome(parent, pos + Vector3.UP * 0.5, rayon * (1.2 + k), 0.5, 0.05 * k)
		aberration(k)
		# la masse d'énergie s'effondre un instant sur elle-même : l'espace se creuse autour de l'impact
		lentille(pos + Vector3.UP * 1.2, rayon * 2.2, rayon * 0.22 * k, 0.45, null, 0.06)


func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var vp := get_viewport_rect().size
	# calque toujours plein écran (sous un CanvasLayer, les ancres seules peuvent le laisser à taille nulle)
	position = Vector2.ZERO
	size = vp
	# en secondes réelles : le ralenti et l'arrêt sur image ne la prolongent pas
	dt /= maxf(Engine.time_scale, 0.001)
	_aberration = maxf(_aberration - dt * 0.012 / DUREE_MAX, 0.0)
	var o := _maj(_ondes, dt, cam, vp, true)
	var p := _maj(_pinces, dt, cam, vp, false)
	var t := _maj(_tourbillons, dt, cam, vp, false)
	var l := _maj(_lentilles, dt, cam, vp, false, true)
	visible = reglage > 0.0 and (not _ondes.is_empty() or not _pinces.is_empty() or not _tourbillons.is_empty() or not _lentilles.is_empty() or _aberration > 0.0005)
	if not visible:
		return
	_mat.set_shader_parameter("ondes", _remplir(o, 6))
	_mat.set_shader_parameter("pinces", _remplir(p, 4))
	_mat.set_shader_parameter("tourbillons", _remplir(t, 4))
	_mat.set_shader_parameter("lentilles", _remplir(l, 4))
	_mat.set_shader_parameter("aberration", _aberration * reglage)
	_mat.set_shader_parameter("ratio", vp.x / maxf(vp.y, 1.0))


## Fait vivre une liste d'effets et la traduit en coordonnées d'écran
func _maj(liste: Array, dt: float, cam: Camera3D, vp: Vector2, grandit: bool, lentille_ := false) -> Array:
	var res := []
	for e in liste.duplicate():
		e.t += dt
		if e.t >= e.duree or (e.noeud != null and not is_instance_valid(e.noeud)):
			liste.erase(e)
			continue
		if e.noeud != null:
			e.pos = (e.noeud as Node3D).global_position
		if cam == null or cam.is_position_behind(e.pos):
			continue
		var u: float = e.t / e.duree
		var c := cam.unproject_position(e.pos)
		var bord := cam.unproject_position(e.pos + cam.global_basis.x * float(e.rayon))
		var r := c.distance_to(bord) / maxf(vp.y, 1.0)
		var f: float = e.force * reglage
		if lentille_:
			# la masse se convertit elle aussi en taille d'écran (rayon d'Einstein)
			var bord_m := cam.unproject_position(e.pos + cam.global_basis.x * float(e.force))
			var te := c.distance_to(bord_m) / maxf(vp.y, 1.0) * reglage
			te *= minf(e.t / maxf(float(e.montee), 0.01), 1.0) * minf((e.duree - e.t) / 0.05, 1.0)
			res.append(Vector4(c.x / vp.x, c.y / vp.y, -r if e.get("opaque", false) else r, maxf(te, 0.0)))
			continue
		if grandit:
			r *= 1.0 - pow(1.0 - u, 3.0)          # l'anneau s'élargit vite puis ralentit
			f *= pow(1.0 - u, 1.5)
		else:
			f *= minf(e.t / 0.03, 1.0) * minf((e.duree - e.t) / 0.05, 1.0)
		res.append(Vector4(c.x / vp.x, c.y / vp.y, r, f))
	return res


func _remplir(l: Array, n: int) -> PackedVector4Array:
	var r := PackedVector4Array()
	for v in l:
		if r.size() < n:
			r.append(v)
	while r.size() < n:
		r.append(Vector4(0, 0, 0, 0))
	return r


# ---------------------------------------------------------------- carte (monde)

static func _materiau(mode: int, force: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/refraction.gdshader")
	m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("force", force * reglage)
	m.set_shader_parameter("bruit", _texture_bruit())
	# dessinée avant les autres effets transparents : elle déforme le décor sans masquer flammes et anneaux
	m.render_priority = -20
	return m


## Le sol se tord en un anneau qui s'élargit
static func anneau_sol(parent: Node, pos: Vector3, rayon: float, duree: float, force := 0.05) -> void:
	if reglage <= 0.0:
		return
	duree = minf(duree, DUREE_MAX)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	mi.mesh = pm
	var mat := _materiau(2, force)
	mat.set_shader_parameter("avance", 0.0)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = Vector3(pos.x, maxf(pos.y - 0.6, 0.0) + 0.04, pos.z)
	mi.scale = Vector3.ONE * rayon
	var tw := mi.create_tween().set_parallel(true).set_ignore_time_scale()
	tw.tween_method(func(v: float): mat.set_shader_parameter("avance", v), 0.0, 0.92, duree).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_method(func(v: float): mat.set_shader_parameter("fondu", v), 1.0, 0.0, duree).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(mi.queue_free)


## Dôme de choc : une sphère invisible qui tord ce qu'il y a derrière ses bords en gonflant
static func dome(parent: Node, pos: Vector3, rayon: float, duree: float, force := 0.04) -> void:
	if reglage <= 0.0:
		return
	duree = minf(duree, DUREE_MAX)
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 32
	s.rings = 16
	mi.mesh = s
	var mat := _materiau(1, force)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = pos
	mi.scale = Vector3.ONE * rayon * 0.2
	var tw := mi.create_tween().set_parallel(true).set_ignore_time_scale()
	tw.tween_property(mi, "scale", Vector3.ONE * rayon, duree).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_method(func(v: float): mat.set_shader_parameter("fondu", v), 1.0, 0.0, duree).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(mi.queue_free)


## Brume de chaleur : l'air ondule au-dessus du feu. Suit son parent ; duree <= 0 : jusqu'à ce qu'on le supprime.
static func chaleur(parent: Node3D, decalage: Vector3, largeur: float, hauteur: float, duree := 0.0, force := 0.012) -> MeshInstance3D:
	if reglage <= 0.0:
		return null
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(largeur, hauteur)
	mi.mesh = q
	var mat := _materiau(0, force * 1.5)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.position = decalage + Vector3.UP * hauteur * 0.5
	mat.set_shader_parameter("fondu", 0.0)
	var tw := mi.create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("fondu", v), 0.0, 1.0, 0.4)
	if duree > 0.0:
		tw.tween_interval(duree)
		tw.tween_method(func(v: float): mat.set_shader_parameter("fondu", v), 1.0, 0.0, 0.8)
		tw.tween_callback(mi.queue_free)
	return mi


static func _texture_bruit() -> NoiseTexture2D:
	if _bruit == null:
		var nt := NoiseTexture2D.new()
		nt.seamless = true
		nt.width = 128
		nt.height = 128
		var fn := FastNoiseLite.new()
		fn.frequency = 0.04
		fn.fractal_octaves = 2
		nt.noise = fn
		_bruit = nt
	return _bruit
