class_name Ascenseur
extends Node3D
## L'ascenseur de verre : portes télescopiques qui s'ouvrent quand on approche, cabine où l'on entre vraiment.
## Au village il est logé dans sa gare (toit courbe, enseigne) ; en bas, la cabine est posée sur le quai.

const POLICE := "res://assets/fonts/dela_lat.ttf"
const POLICE_JP := "res://assets/fonts/dela_jp.ttf"

var vers := "envers"                     # envers, village, depart
var heros: Heros
var bloque := false                      # portes tenues fermées (trajet)
var ouvert := 0.0
var cabine: Node3D
var lampe: OmniLight3D
var _portes: Array[Node3D] = []
var _corps_portes: CollisionShape3D
var _t := 0.0


static func police() -> Font:
	var f: FontFile = load(POLICE)
	if f.fallbacks.is_empty():
		f.fallbacks = [load(POLICE_JP)]
	return f


static func texte(t: String, taille: float, c: Color) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = police()
	l.font_size = 96
	l.pixel_size = taille / 96.0
	l.outline_size = 0
	l.modulate = c
	l.double_sided = false
	l.shaded = false
	return l


func preparer(h: Heros, dest: String, gare: bool) -> void:
	heros = h
	vers = dest
	cabine = (load("res://assets/envers/cabine.glb") as PackedScene).instantiate()
	add_child(cabine)
	habiller(cabine)
	_portes = [cabine.find_child("porte_g", true, false), cabine.find_child("porte_d", true, false)]
	_solide(cabine, ["cabine", "verre"])
	var sb := StaticBody3D.new()
	cabine.add_child(sb)
	_corps_portes = CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(2.7, 2.7, 0.12)
	_corps_portes.shape = b
	_corps_portes.position = Vector3(0, 1.5, 1.46)
	sb.add_child(_corps_portes)
	lampe = OmniLight3D.new()
	lampe.position = Vector3(0, 2.5, 0)
	lampe.omni_range = 9.0
	lampe.light_energy = 1.6
	lampe.light_color = Color(0.7, 0.8, 1.0)
	cabine.add_child(lampe)
	if gare:
		var g: Node3D = (load("res://assets/envers/station.glb") as PackedScene).instantiate()
		add_child(g)
		habiller(g)
		_solide(g, ["station"])
		_rampe()
		var t := texte("昇降機  ↓", 0.36, Color(0.45, 0.95, 1.0))
		t.position = Vector3(0, 3.5, 2.23)
		add_child(t)
		for f in 2:
			var e := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(1.2, 2.4)
			e.mesh = q
			e.material_override = panneau(12 if f else 1)
			e.position = Vector3(-3.55, 3.2, 2.62 + (0.145 if f == 0 else -0.145))
			e.rotation.y = 0.0 if f == 0 else PI
			add_child(e)
		var o := OmniLight3D.new()
		o.position = Vector3(0, 3.6, 3.6)
		o.omni_range = 9.0
		o.light_energy = 1.3
		o.light_color = Color(0.45, 0.5, 1.0)
		add_child(o)
		var d: Node3D = (load("res://assets/envers/distributeur.glb") as PackedScene).instantiate()
		d.position = Vector3(2.75, 0.03, 2.9)
		d.rotation.y = -0.25
		add_child(d)
		habiller(d)
		_solide(d, ["distributeur"])
	else:
		var t := texte({"village": "地上 ↑ VILLAGE", "depart": "始点 ↑ DÉPART"}[dest], 0.34, Color(0.45, 0.95, 1.0) if dest == "village" else Color(0.8, 0.5, 1.0))
		t.position = Vector3(0, 3.42, 1.52)
		cabine.add_child(t)


## Pente douce devant le socle : la place n'est jamais tout à fait plate
func _rampe() -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(6.4, 0.3, 3.4)
	mi.mesh = b
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.2, 0.2, 0.36)
	mi.material_override = Toon._toon(sm, b, 0.01, false, true)
	var a := atan2(0.75, 3.3)
	mi.rotation.x = a
	mi.position = Vector3(0, 0.03, 4.2) + Vector3(0, -sin(a), cos(a)) * 1.7 - Vector3(0, cos(a), sin(a)) * 0.15
	add_child(mi)
	var corps := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = b.size
	cs.shape = f
	corps.add_child(cs)
	mi.add_child(corps)


## Une case de la planche d'enseignes, lumineuse
static func panneau(i: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = load("res://assets/envers/enseignes.png")
	m.uv1_scale = Vector3(0.125, 0.25, 1)
	m.uv1_offset = Vector3((i % 8) * 0.125, (i / 8) * 0.25, 0)
	m.albedo_color = Color(1.15, 1.15, 1.15)
	return m


static var _verre: StandardMaterial3D


## Dessin animé pour tout le kit ; les vitres deviennent du vrai verre teinté
static func habiller(n: Node3D, contour := 0.018) -> void:
	if _verre == null:
		_verre = StandardMaterial3D.new()
		_verre.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_verre.albedo_color = Color(0.3, 0.55, 1.0, 0.16)
		_verre.roughness = 0.05
		_verre.metallic_specular = 0.9
		_verre.cull_mode = BaseMaterial3D.CULL_DISABLED
	Toon.appliquer(n, contour, false)
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var nom: String = mi.mesh.surface_get_material(i).resource_name if mi.mesh.surface_get_material(i) else ""
			if nom == "ev_vitre":
				mi.set_surface_override_material(i, _verre)


static func _solide(n: Node3D, noms: Array) -> void:
	var corps := StaticBody3D.new()
	for nom in noms:
		var mi := n.find_child(nom, true, false) as MeshInstance3D
		if mi == null:
			continue
		var cs := CollisionShape3D.new()
		var f := mi.mesh.create_trimesh_shape()
		f.backface_collision = true
		cs.shape = f
		cs.transform = mi.transform
		corps.add_child(cs)
	n.add_child(corps)


func local(p: Vector3) -> Vector3:
	return cabine.global_transform.affine_inverse() * p


func dedans() -> bool:
	var q := local(heros.global_position)
	return absf(q.x) < 1.3 and absf(q.z) < 1.3 and q.y > -0.5 and q.y < 2.0


func pret() -> bool:
	return not bloque and dedans()


func _physics_process(dt: float) -> void:
	_t += dt
	var veut := not bloque and is_visible_in_tree() and heros.global_position.distance_to(cabine.global_position) < 7.5
	var avant := ouvert
	ouvert = move_toward(ouvert, 1.0 if veut else 0.0, dt * 1.9)
	if avant == 0.0 and ouvert > 0.0 or avant == 1.0 and ouvert < 1.0:
		Bruits.jouer(self, "porte", cabine.global_position + Vector3.UP)
	if avant != ouvert:
		var k := ouvert * ouvert * (3.0 - 2.0 * ouvert)
		for i in 2:
			var s := -1.0 if i == 0 else 1.0
			_portes[i].position.x = s * 1.3 * 0.9 * k
			_portes[i].scale.x = 1.0 - 0.9 * k
		_corps_portes.disabled = ouvert > 0.6


## Rideau de transition : des lames bleues et violettes qui traversent l'écran
class Voile extends Control:
	var k := 0.0                         # 0 ouvert, 1 fermé, 2 ouvert de l'autre côté

	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func aller(vers_k: float, duree: float) -> void:
		var tw := create_tween()
		tw.tween_property(self, "k", vers_k, duree)
		await tw.finished

	func _process(_dt: float) -> void:
		visible = k > 0.001 and k < 1.999
		if visible:
			queue_redraw()

	func _draw() -> void:
		var v := get_viewport_rect().size
		var cs := [Color(0.3, 0.9, 1.0), Color(0.15, 0.3, 1.0), Color(0.5, 0.15, 1.0), Color(0.035, 0.03, 0.12)]
		var n := 7
		for c in 4:
			for i in n:
				var a := clampf((k - 0.09 * c - 0.05 * i) / 0.45, 0.0, 1.0)
				var b := clampf((k - 1.0 - 0.09 * (3 - c) - 0.05 * i) / 0.45, 0.0, 1.0)
				if k >= 1.0:
					a = 1.0
				a = a * a * (3.0 - 2.0 * a)
				b = b * b * (3.0 - 2.0 * b)
				if a <= b:
					continue
				var h := v.y / n
				var y := h * i
				var w := v.x + 260.0
				var sens := 1.0 if i % 2 == 0 else -1.0
				var x0 := -130.0 + w * b
				var x1 := -130.0 + w * a
				if sens < 0.0:
					var t := x0
					x0 = v.x + 130.0 - w * a
					x1 = v.x + 130.0 - w * b
				draw_colored_polygon(PackedVector2Array([Vector2(x0, y - 1), Vector2(x1 + 60, y - 1), Vector2(x1, y + h + 1), Vector2(x0 - 60, y + h + 1)]), cs[c])
