class_name Parure
extends Node3D
## Ce que portent les boss dans leurs formes II à V : le corps change de couleurs, puis des cristaux lui poussent
## sur les épaules et le dos (II), le crâne (III), des éclats tournent autour de lui (IV), une couronne de lames
## se lève derrière lui (V). Les cristaux sont plantés sur la vraie surface de chaque pièce, donc ils suivent ses
## mouvements, même sur un serpent ou une hydre.

const PALETTES := {
	2: [Color(0.13, 0.17, 0.33), Color(0.4, 0.55, 0.8), Color(0.45, 0.9, 1.0)],      # givre
	3: [Color(0.23, 0.09, 0.3), Color(0.58, 0.28, 0.68), Color(1.0, 0.42, 0.9)],     # améthyste
	4: [Color(0.2, 0.05, 0.07), Color(0.6, 0.15, 0.14), Color(1.0, 0.5, 0.14)],      # braise
	5: [Color(0.07, 0.07, 0.12), Color(0.24, 0.22, 0.34), Color(1.0, 0.8, 0.28)],    # éclipse
}

var _tourne: Array[Node3D] = []
var _t := 0.0


static func poser(b: Boss) -> void:
	if not PALETTES.has(b.forme):
		return
	var pal: Array = PALETTES[b.forme]
	var pieces: Array[MeshInstance3D] = []
	for n in b.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh and mi.is_visible_in_tree() and not mi.top_level:
			pieces.append(mi)
			_teindre(mi, pal)
	if b is BossGeant:
		var peau: ShaderMaterial = (b as BossGeant)._peau
		peau.set_shader_parameter("fond", pal[0])
		peau.set_shader_parameter("bord", pal[1])
		peau.set_shader_parameter("armure_c", pal[2])
		peau.set_shader_parameter("feu", pal[2])
		return
	var m := StandardMaterial3D.new()
	m.albedo_color = pal[2]
	m.emission_enabled = true
	m.emission = pal[2]
	m.emission_energy_multiplier = 0.28
	var socle := StandardMaterial3D.new()
	socle.albedo_color = (pal[0] as Color).lerp(pal[1], 0.35)
	_planter(b, pieces, m, socle)
	if b is BossChaine or b is BossHydre:
		return                                  # leur corps passe partout : rien ne flotte autour
	if b.forme >= 4:
		var p := Parure.new()
		b.add_child(p)
		p._orbite(b, m, socle)


## Les couleurs du corps suivent la palette : l'ombre, le milieu, et l'accent pour ce qui brille
static func _teindre(mi: MeshInstance3D, pal: Array) -> void:
	for s in mi.mesh.get_surface_count():
		var src := mi.get_active_material(s)
		var c: Color
		var brille := false
		if src is StandardMaterial3D:
			c = (src as StandardMaterial3D).albedo_color
			brille = (src as StandardMaterial3D).emission_enabled
		elif src is ShaderMaterial and (src as ShaderMaterial).get_shader_parameter("couleur") is Color:
			c = (src as ShaderMaterial).get_shader_parameter("couleur")
			var f = (src as ShaderMaterial).get_shader_parameter("force_lueur")
			brille = f != null and float(f) > 0.0
		else:
			continue
		var l := c.get_luminance()
		if not brille and (l < 0.03 or (l > 0.8 and c.s < 0.12)):
			continue                             # pupilles, dents, blanc des yeux
		var ton: Color = pal[2] if brille else (pal[0] as Color).lerp(pal[1], smoothstep(0.02, 0.45, l)).lerp(Color.WHITE, smoothstep(0.5, 1.0, l) * 0.45)
		ton = c.lerp(ton, 0.82)
		ton.a = c.a
		var d := src.duplicate() as Material
		if d is StandardMaterial3D:
			(d as StandardMaterial3D).albedo_color = ton
			if brille:
				(d as StandardMaterial3D).emission = ton
		else:
			(d as ShaderMaterial).set_shader_parameter("couleur", ton)
			(d as ShaderMaterial).set_shader_parameter("teinte_ombre", (pal[0] as Color).lerp(Color(0.4, 0.3, 0.65), 0.35))
			if brille:
				(d as ShaderMaterial).set_shader_parameter("lueur", ton)
		if mi.material_override:
			mi.material_override = d
		else:
			mi.set_surface_override_material(s, d)


## Un cristal : prisme à six pans, penché, taillé en pointe. Posé en (0,0,0), debout.
static func _cristal(t: Ruines.Tas, m: Material, p: Vector3, axe: Vector3, h: float, r: float) -> void:
	var base := Basis(Quaternion(Vector3.UP, axe.normalized() if axe.normalized().y > -0.999 else Vector3(0.01, -1, 0).normalized()))
	t.tour(m, p - axe.normalized() * h * 0.15, r * 0.8, r, h * 0.7, 6, base)
	t.tour(m, p + axe.normalized() * h * 0.55, r, 0.004, h * 0.45, 6, base)


static func _planter(b: Boss, pieces: Array[MeshInstance3D], m: Material, socle: Material) -> void:
	var haut := maxf(float(b.fiche.taille[1]), float(b.fiche.taille[0]) * 1.4)
	var inv := b.global_transform.affine_inverse()
	var pts: Array = []                          # [pièce, point et normale dans la pièce, point et normale dans le boss]
	for mi in pieces:
		var tr := inv * mi.global_transform
		if mi.skeleton != NodePath() and mi.skin:
			continue
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] else PackedVector3Array()
			if ns.size() != vs.size():
				continue
			for i in range(0, vs.size(), maxi(vs.size() / 160, 1)):
				pts.append([mi, vs[i], ns[i], tr * vs[i], (tr.basis * ns[i]).normalized()])
	if pts.is_empty():
		return
	var mini_ := INF
	var maxi_ := -INF
	for p in pts:
		mini_ = minf(mini_, p[3].y)
		maxi_ = maxf(maxi_, p[3].y)
	var etendue := maxf(maxi_ - mini_, 0.1)
	var chaine := b is BossChaine or b is BossHydre
	var taille := haut * (0.16 + 0.025 * b.forme) * (0.8 if chaine else 1.0)
	var combien: int = [5, 8, 10, 13][b.forme - 2] * (2 if chaine else 1)
	var pris: Array[Vector3] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([b.espece, b.forme])
	for k in combien:
		var mieux: Array = []
		var note := -INF
		var crane := b.forme >= 3 and k % 4 == 3
		for p: Array in pts:
			var q: Vector3 = p[3]
			var n: Vector3 = p[4]
			var y := (q.y - mini_) / etendue
			if n.y < 0.15 or (y < 0.45 and not chaine):
				continue
			if n.z > 0.25 or (not crane and not chaine and q.z > haut * 0.04):                          # jamais sur le visage ni la poitrine : on doit lire ses gestes
				continue
			var loin := INF
			for d in pris:
				loin = minf(loin, d.distance_to(q))
			var e: float = minf(loin / haut, 0.5) * 2.4 + n.y * 0.5 + rng.randf() * 0.12
			e += y * 1.5 if crane else (absf(q.x) / haut * 0.8 - n.z * 0.4 - maxf(y - 0.85, 0.0) * 2.0)
			if e > note:
				note = e
				mieux = p
		if mieux.is_empty():
			return
		pris.append(mieux[3])
		var axe: Vector3 = (mieux[4] + Vector3.UP * 0.55 + Vector3.FORWARD * 0.25).normalized()
		var t := Ruines.Tas.new()
		var h := taille * rng.randf_range(0.75, 1.2)
		t.tour(socle, -axe * h * 0.12, h * 0.24, h * 0.13, h * 0.2, 7, Basis(Quaternion(Vector3.UP, axe)))
		_cristal(t, m, Vector3.ZERO, axe, h, h * 0.15)
		for j in 2 + int(b.forme >= 4):
			var cote := axe.cross(Vector3.RIGHT if absf(axe.x) < 0.8 else Vector3.BACK).normalized().rotated(axe, j * 2.3 + rng.randf())
			_cristal(t, m, cote * h * 0.17, axe + cote * 0.75, h * rng.randf_range(0.42, 0.62), h * 0.1)
		var bout := Node3D.new()
		var ici: MeshInstance3D = mieux[0]
		bout.add_child(t.rendre())
		Toon.appliquer(bout, 0.02, false)
		ici.add_child(bout)
		# orienté et dimensionné comme le boss, pas comme la pièce (les pantins sont mis à l'échelle)
		bout.global_transform = Transform3D(b.global_transform.basis.orthonormalized(), ici.global_transform * (mieux[1] as Vector3))


## Éclats qui tournent (IV) et couronne de lames dans le dos (V)
func _orbite(b: Boss, m: Material, socle: Material) -> void:
	var r := float(b.fiche.taille[0])
	var h := maxf(float(b.fiche.taille[1]), r * 1.4)
	var ronde := Node3D.new()
	add_child(ronde)
	ronde.position.y = h * 0.34          # à la taille : le visage et les gestes restent lisibles
	ronde.rotation.z = 0.14
	var tas := Ruines.Tas.new()
	var n := 6 if b.forme == 4 else 9
	for k in n:
		var u := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / n)
		var c := u * maxf(r * 1.55, h * 0.45) + Vector3.UP * sin(k * 2.1) * h * 0.06
		_cristal(tas, m if k % 3 else socle, c, u.cross(Vector3.UP) + Vector3.UP * 0.35, h * (0.15 if k % 2 else 0.1), h * 0.026)
	ronde.add_child(tas.rendre())
	_tourne.append(ronde)
	if b.forme >= 5:
		var roue := Node3D.new()
		add_child(roue)
		roue.position = Vector3(0, h * 0.74, -r * 1.05)
		var t := Ruines.Tas.new()
		for k in 24:
			var a := TAU * k / 24.0
			var u := Vector3(cos(a), sin(a), 0)
			var w := Vector3(cos(a + TAU / 24.0), sin(a + TAU / 24.0), 0)
			t.bloc(socle, (u + w) * 0.5 * h * 0.33, Vector3(h * 0.05, h * 0.092, h * 0.04), Basis(Vector3.BACK, a + TAU / 48.0), 1.0)
			if k % 2 == 0:
				_cristal(t, m, u * h * 0.35, u, h * (0.26 if k % 4 == 0 else 0.15), h * 0.026)
		roue.add_child(t.rendre())
	Toon.appliquer(self, 0.012, false)


func _process(dt: float) -> void:
	_t += dt
	for n in _tourne:
		n.rotation.y += dt * 0.9
		n.position.y += sin(_t * 1.6) * dt * 0.12
