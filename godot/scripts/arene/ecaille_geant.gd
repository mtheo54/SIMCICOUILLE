class_name EcailleGeant
extends Cible
## Un verrou du bouclier, planté dans le dos d'un dragon géant : il luit, on le voit de loin. Les deux brisés, le bouclier éclate.

var boss: BossGeant
var u := 0.0
var a := 0.0
var _n: Node3D
var _mat: StandardMaterial3D
var _lum: OmniLight3D
var _t := 0.0


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	hostile = true
	joueur = boss.joueur
	niveau = boss.niveau
	pv_max = boss.pv_max * 0.022
	pv = pv_max
	ragdoll = Ragdoll.new(null, self)
	collision_layer = COUCHE
	collision_mask = 0
	_forme = CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 3.2
	_forme.shape = s
	_forme.position.y = 0.8
	add_child(_forme)
	add_to_group("cibles")
	# trois plaques soulevées autour d'un cœur brûlant
	_n = Node3D.new()
	_n.scale = Vector3.ONE * 1.35
	add_child(_n)
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(1.0, 0.75, 0.4)
	_mat.emission_enabled = true
	_mat.emission = Color(1.0, 0.55, 0.18)
	_mat.emission_energy_multiplier = 3.0
	var c := SphereMesh.new()
	c.radius = 1.5
	c.height = 2.2
	c.radial_segments = 14
	c.rings = 6
	_piece(c, _mat, Transform3D(Basis.IDENTITY, Vector3(0, 0.2, 0)))
	var noir := StandardMaterial3D.new()
	noir.albedo_color = Color(0.06, 0.06, 0.09) if boss.espece == "ryu" else Color(0.3, 0.32, 0.4)
	noir.roughness = 0.35
	noir.metallic = 0.0 if boss.espece == "ryu" else 0.7
	for k in 6:
		var b := Basis(Vector3.UP, k * TAU / 6.0)
		var p := PrismMesh.new()
		p.size = Vector3(2.6, 3.4, 0.35)
		_piece(p, noir, Transform3D(b * Basis(Vector3.RIGHT, -0.75), b * Vector3(0, 0.7, -2.1)))
	_lum = OmniLight3D.new()
	_lum.light_color = Color(1.0, 0.6, 0.25)
	_lum.light_energy = 6.0
	_lum.omni_range = 16.0
	_lum.position.y = 3.0
	_n.add_child(_lum)
	# un trait de lumière : on la voit de loin, d'un bout à l'autre du dos
	var q := CylinderMesh.new()
	q.top_radius = 0.1
	q.bottom_radius = 0.7
	q.height = 34.0
	q.radial_segments = 8
	var m := _piece(q, Vfx.mat_lumiere(Color(1.0, 0.6, 0.2), 0.28), Transform3D(Basis.IDENTITY, Vector3(0, 17.5, 0)))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _piece(me: Mesh, ma: Material, t: Transform3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = me
	mi.material_override = ma
	mi.transform = t
	_n.add_child(mi)
	return mi


func vive() -> bool:
	return not mort


func placer(ou: float, angle: float) -> void:
	u = ou
	a = angle
	suivre()


func suivre() -> void:
	var r := boss._repere(boss._c, u)
	global_transform = Transform3D(r.basis * Basis(Vector3.BACK, -a), r * (Vector3(sin(a), cos(a), 0) * (boss._rayon_en(u) - 0.1)))


func milieu() -> Vector3:
	return global_position + global_basis.y * 1.0


func point_proche(p: Vector3) -> Vector3:
	var m := milieu()
	return m + (p - m).limit_length(3.0)


func subir(degats: float, _impulsion: Vector3, _point := Vector3.INF) -> void:
	if mort or degats <= 0.0 or boss.etat != "combat" or not boss.bouclier:
		return
	degats = minf(degats * 1.4 * force, pv)
	pv -= degats
	_cumul += degats
	if _t_chiffre <= 0.0:
		Vfx.nombre(get_parent().get_parent(), milieu() + Vector3.UP * 2.2, _cumul)
		_cumul = 0.0
		_t_chiffre = 0.25
	_t = 1.0
	boss._perdre(degats * 0.3)
	if pv <= 0.01 and not mort:
		eteindre()
		boss.briser(self)


func eteindre() -> void:
	mort = true
	remove_from_group("cibles")
	collision_layer = 0
	for x in _n.get_children():
		if x is OmniLight3D or (x is MeshInstance3D and ((x as MeshInstance3D).mesh is SphereMesh or (x as MeshInstance3D).mesh is CylinderMesh)):
			(x as Node3D).visible = false


func _physics_process(dt: float) -> void:
	_t_chiffre -= dt
	_t = maxf(_t - dt * 4.0, 0.0)
	_mat.emission_energy_multiplier = 2.4 + sin(Time.get_ticks_msec() * 0.006 + u) * 0.8 + _t * 8.0


func projeter(_i: Vector3) -> void:
	pass


func geler(_t2: float) -> void:
	pass


func endormir(_d: float) -> void:
	pass


func attirer(_v: Vector3) -> void:
	pass
