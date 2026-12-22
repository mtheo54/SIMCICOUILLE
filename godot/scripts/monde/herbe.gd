class_name Herbe
extends Node3D
## Herbe DENSE autour du joueur : de vrais brins (touffes de 3 brins) de tailles et de couleurs différentes,
## posés par tuiles de 24 m qui se chargent autour de la caméra et se déchargent derrière elle (au plus
## deux tuiles par image, pour ne jamais saccader). Chaque tuile est toujours la même au même endroit.
## Couleurs et hauteurs selon le biome ; blé doré dans les champs ; rien sur l'eau, la roche, les routes, la neige.

const TUILE := 24.0
var rayon := 4                    # tuiles autour de la caméra (9 × 9 en ultra)
var densite := 1.0
const DENSITE := [6.0, 2.6, 1.1]  # touffes de 5 brins par m² : tuiles proches, moyennes, lointaines

var gen: GenMonde
var _tuiles := {}                 # Vector2i -> MultiMeshInstance3D
var _attente: Array[Vector2i] = []
var _mesh: ArrayMesh
var _mat: ShaderMaterial

## [couleurs de base], hauteur min, hauteur max, densité relative
const STYLE := {
	GenMonde.B.PRAIRIE: [[Color(0.42, 0.72, 0.24), Color(0.55, 0.8, 0.28), Color(0.33, 0.6, 0.2), Color(0.7, 0.78, 0.3)], 0.25, 0.75, 1.0],
	GenMonde.B.FORET: [[Color(0.24, 0.52, 0.2), Color(0.3, 0.6, 0.22), Color(0.4, 0.55, 0.2)], 0.2, 0.6, 0.95],
	GenMonde.B.MARAIS: [[Color(0.42, 0.5, 0.22), Color(0.5, 0.55, 0.25), Color(0.3, 0.42, 0.2)], 0.4, 1.2, 1.0],
	GenMonde.B.DESERT: [[Color(0.82, 0.72, 0.4), Color(0.7, 0.66, 0.35)], 0.2, 0.45, 0.06],
	GenMonde.B.TOUNDRA: [[Color(0.7, 0.75, 0.6), Color(0.55, 0.65, 0.5)], 0.15, 0.35, 0.25],
	GenMonde.B.MONTAGNE: [[Color(0.4, 0.6, 0.28), Color(0.5, 0.65, 0.3), Color(0.58, 0.62, 0.35)], 0.2, 0.55, 0.95],
	GenMonde.B.ENCHANTEE: [[Color(0.55, 0.45, 0.85), Color(0.35, 0.75, 0.75), Color(0.85, 0.5, 0.8), Color(0.45, 0.6, 0.9)], 0.25, 0.8, 1.0],
}


func regler(r: int, d: float) -> void:
	if r == rayon and is_equal_approx(d, densite):
		return
	rayon = r
	densite = d
	for t in _tuiles.values():
		(t as Node).queue_free()
	_tuiles.clear()
	_attente.clear()


func preparer(g: GenMonde) -> void:
	gen = g
	for t in _tuiles.values():
		(t as Node).queue_free()
	_tuiles.clear()
	_attente.clear()
	if _mesh == null:
		_mesh = _touffe()
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/herbe_brins.gdshader")


## Une touffe de 3 brins effilés (hauteur 1, mise à l'échelle par instance)
func _touffe() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for b in 5:
		var a := b * TAU / 5.0 + rng.randf_range(-0.4, 0.4)
		var o := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.03, 0.1)
		var cote := Vector3(-sin(a), 0, cos(a)) * 0.06
		var pench := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.1, 0.25)
		var h := rng.randf_range(0.75, 1.0)
		var p0 := o - cote
		var p1 := o + cote
		var p2 := o + pench * 0.5 - cote * 0.6 + Vector3.UP * h * 0.55
		var p3 := o + pench * 0.5 + cote * 0.6 + Vector3.UP * h * 0.55
		var p4 := o + pench + Vector3.UP * h
		for v in [p0, p1, p2, p1, p3, p2, p2, p3, p4]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	return st.commit()


func suivre(pos: Vector3, tout_de_suite := false) -> void:
	if gen == null:
		return
	var c := Vector2i(int(floor(pos.x / TUILE)), int(floor(pos.z / TUILE)))
	var voulues := {}
	for dj in range(-rayon, rayon + 1):
		for di in range(-rayon, rayon + 1):
			var t := c + Vector2i(di, dj)
			voulues[t] = true
			if not _tuiles.has(t) and not _attente.has(t):
				_attente.append(t)
	for t in _tuiles.keys():
		if not voulues.has(t):
			(_tuiles[t] as Node).queue_free()
			_tuiles.erase(t)
	_attente = _attente.filter(func(t): return voulues.has(t))
	# les plus proches d'abord
	_attente.sort_custom(func(a, b): return (a - c).length_squared() < (b - c).length_squared())
	var n := _attente.size() if tout_de_suite else mini(2, _attente.size())
	for i in n:
		var t: Vector2i = _attente.pop_front()
		var dist := (t - c).length()
		_tuiles[t] = _construire(t, 0 if dist <= 1.5 else (1 if dist <= 3.0 else 2))
	_attente = _attente


func _construire(t: Vector2i, niveau: int) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(t) ^ gen.graine
	var x0 := t.x * TUILE
	var z0 := t.y * TUILE
	var n := int(TUILE * TUILE * float(DENSITE[niveau]) * densite)
	var ts: Array[Transform3D] = []
	var cs: Array[Color] = []
	for i in n:
		var x := x0 + rng.randf() * TUILE
		var z := z0 + rng.randf() * TUILE
		var k := gen.idx(x, z)
		var m: int = gen.marque[k]
		if m == 1 or m == 2 or m == 3 or m == 5:
			continue
		var hh := gen.hauteur(x, z)
		if hh < GenMonde.NIVEAU_EAU + 0.2 or hh > 64.0:
			continue
		var b: int = gen.biome[k]
		var st: Array = STYLE[b]
		if rng.randf() > float(st[3]):
			continue
		var col: Color
		var haut: float
		if m == 4:
			# champ : blé doré haut, ou pousses vertes
			var dore: bool = (gen.couleur[k] as Color).r > 0.8
			col = Color(0.95, 0.78, 0.3) if dore else Color(0.5, 0.78, 0.25)
			haut = rng.randf_range(0.7, 1.15) if dore else rng.randf_range(0.25, 0.45)
		else:
			if gen.pente(x, z) > 0.8:
				continue
			var base: Array = st[0]
			col = base[rng.randi() % base.size()]
			haut = rng.randf_range(float(st[1]), float(st[2]))
			# quelques grandes herbes au milieu des petites
			if rng.randf() < 0.08:
				haut *= 1.7
		col = Color.from_hsv(fposmod(col.h + rng.randf_range(-0.025, 0.025), 1.0), clampf(col.s * rng.randf_range(0.85, 1.15), 0.0, 1.0),
			clampf(col.v * rng.randf_range(0.8, 1.15), 0.0, 1.0))
		var l := haut * rng.randf_range(0.8, 1.2)
		var bs := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(l * 0.9, haut, l * 0.9))
		ts.append(Transform3D(bs, Vector3(x, hh - 0.05, z)))
		cs.append(col.srgb_to_linear())
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _mesh
	mm.instance_count = ts.size()
	for i in ts.size():
		mm.set_instance_transform(i, ts[i])
		mm.set_instance_color(i, cs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mmi
