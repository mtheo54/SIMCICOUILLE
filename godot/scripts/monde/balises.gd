class_name Balises
extends Node3D
## Les balises : de grands traits de lumière dans le ciel, visibles de partout. Un pour la suite de l'histoire (doré), un pour la
## mission en cours, un pour le service de la tournée, et un que le joueur pose lui-même en cliquant sur la carte (M).
## Leur largeur suit la distance : de loin le trait reste fin mais net ; à quelques mètres il s'efface pour ne pas gêner.

const HAUTEUR := 520.0
const LOIN := 1500.0                     # au-delà, on la montre à cette distance, dans la bonne direction
const POINT := Color(0.2, 0.95, 1.0)     # la balise du joueur

var monde: Node
var but := Vector3.INF                   # la suite de l'histoire (Trame)
var points := {}                         # zone (0 en haut, 1 en bas) → le point posé par le joueur
var _traits := {}                        # nom → [MeshInstance3D, matériau, force, dernier endroit]
var _t := 0.0


func _ready() -> void:
	top_level = true
	for x in [["histoire", Color(1.0, 0.76, 0.12)], ["mission", Missions.OR], ["service", Tournee.BLEU], ["point", POINT]]:
		_traits[x[0]] = _trait(x[1])


func _trait(c: Color) -> Array:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 1.0)
	q.center_offset = Vector3(0, 0.5, 0)
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-40, -5, -40), Vector3(80, HAUTEUR + 10, 80))
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/balise.gdshader")
	m.set_shader_parameter("teinte", c)
	m.set_shader_parameter("hauteur", HAUTEUR)
	mi.material_override = m
	mi.visible = false
	add_child(mi)
	return [mi, m, 0.0, Vector3.INF]


## Le point du joueur dans le monde où il est
func point() -> Vector3:
	return points.get(1 if monde.en_bas else 0, Vector3.INF)


## Pose le point (x, z du monde) ; un deuxième clic au même endroit l'enlève. Rend vrai s'il est posé.
func poser(p: Vector2, tolerance := 22.0) -> bool:
	var z := 1 if monde.en_bas else 0
	var v := point()
	if v != Vector3.INF and Vector2(v.x, v.z).distance_to(p) < tolerance:
		points.erase(z)
		Bruits.jouer(monde.heros, "cristal", monde.heros.global_position, 0.7)
		return false
	if monde.en_bas:
		var l: Vector3 = monde.envers.to_local(Vector3(p.x, 0, p.y))
		points[z] = monde.envers.to_global(Vector3(l.x, Cite.sol(l.x, l.z), l.z))
	else:
		points[z] = Vector3(p.x, maxf(monde.gen.hauteur(p.x, p.y), GenMonde.NIVEAU_EAU), p.y)
	Bruits.jouer(monde.heros, "gemme", monde.heros.global_position, 1.2)
	return true


func oublier() -> void:
	points.clear()


## Tout ce qui se montre en ce moment : nom → endroit
func montrees() -> Dictionary:
	var d := {}
	if monde.heros.face_boss or monde.libre or monde.envers.occupe or Arene.dedans or monde.en_bas and monde.envers.chez_lune:
		return d
	if bool(Qualite.o.fil_or) and but != Vector3.INF:
		d["histoire"] = but
	var v: Vector3 = monde.missions.cible()
	if v != Vector3.INF:
		d["mission"] = v
	if monde.en_bas:
		v = monde.tournee.cible()
		if v != Vector3.INF:
			d["service"] = v
	v = point()
	if v != Vector3.INF:
		d["point"] = v
	return d


func _process(dt: float) -> void:
	if monde == null or monde.heros == null or not is_instance_valid(monde.heros):
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var d := montrees()
	var o := cam.global_position
	for nom in _traits:
		var t: Array = _traits[nom]
		var mi: MeshInstance3D = t[0]
		if d.has(nom):
			if t[3] != Vector3.INF and (t[3] as Vector3).distance_to(d[nom]) > 30.0:
				t[2] = 0.0                       # le but a changé : une nouvelle balise s'allume là-bas
			t[3] = d[nom]
		t[2] = move_toward(t[2], 1.0 if d.has(nom) else 0.0, dt * 1.6)
		mi.visible = t[2] > 0.01 and t[3] != Vector3.INF
		if not mi.visible:
			continue
		var p: Vector3 = t[3]
		var plat := Vector2(p.x - o.x, p.z - o.z)
		var dist := plat.length()
		if dist > LOIN:
			plat *= LOIN / dist
			p = Vector3(o.x + plat.x, p.y, o.z + plat.y)
		mi.global_position = p
		(t[1] as ShaderMaterial).set_shader_parameter("force", t[2])
		(t[1] as ShaderMaterial).set_shader_parameter("jour", 0.0 if monde.en_bas else 1.0)
	# arrivé à son propre point : il a servi, il s'éteint
	_t -= dt
	if _t <= 0.0:
		_t = 0.3
		var v := point()
		if v != Vector3.INF and Vector2(v.x - monde.heros.global_position.x, v.z - monde.heros.global_position.z).length() < 4.0:
			points.erase(1 if monde.en_bas else 0)
			monde.ecran.message("Tu y es.", POINT)
