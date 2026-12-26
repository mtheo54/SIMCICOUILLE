class_name BossMeduse
extends Boss
## LA DÉRIVANTE, une méduse grande comme une maison, tombée d'une mer que personne n'a jamais vue. Tout son corps est fait par code :
## une cloche qui bat, un liseré de lumière, douze tentacules qui ondulent jusqu'au sol.
## fouet : ses tentacules claquent en ligne droite ; bulles : lentes, elles suivent, et se renvoient d'une parade ;
## maree : des anneaux se referment du large vers elle ; pluie : des filaments de lumière tombent sur le héros.

const HAUT := 3.1
var _cloche: Node3D
var _filaments: Array = []                    # [angle, rayon, segments]
var _mats: Array[StandardMaterial3D] = []
var _bat := 0.0


func _modeler() -> void:
	pantin = Pantin.new()
	add_child(pantin)
	pantin.scale = Vector3.ONE * _g
	_cloche = Node3D.new()
	_cloche.position.y = HAUT
	pantin.racine().add_child(_cloche)
	var c: Color = fiche.couleur
	var peau := _mat(c, 0.5, 0.5)
	var coeur := _mat(Color(1.0, 0.55, 0.85), 0.95, 2.2)
	var lisere := _mat(Color(0.55, 1.0, 0.95), 1.0, 2.6)
	# la cloche : un profil tourné, festonné au bord
	_cloche.add_child(_mi(_profil([[0.02, 1.25], [0.6, 1.17], [1.1, 0.88], [1.42, 0.42], [1.5, 0.0], [1.36, -0.22]], 26, 0.07), peau))
	_cloche.add_child(_mi(_profil([[0.02, 0.8], [0.45, 0.72], [0.8, 0.42], [0.85, 0.1], [0.5, -0.15], [0.02, -0.2]], 16, 0.0), coeur))
	var bord := _mi(Reveil._tore(1.37, 1.47), lisere)
	bord.position.y = -0.14
	_cloche.add_child(bord)
	for i in 8:                              # des taches qui luisent sur le dôme
		var a := i * TAU / 8.0
		var s := SphereMesh.new()
		s.radius = 0.1
		s.height = 0.2
		s.radial_segments = 8
		s.rings = 4
		var t := _mi(s, lisere)
		t.position = Vector3(cos(a) * 1.12, 0.84, sin(a) * 1.12)
		_cloche.add_child(t)
	for i in 12:
		var a := i * TAU / 12.0
		var l: Array[MeshInstance3D] = []
		for k in 8:
			var cy := CylinderMesh.new()
			cy.height = 1.0
			cy.radial_segments = 6
			cy.rings = 1
			cy.top_radius = 0.1 - k * 0.011
			cy.bottom_radius = 0.089 - k * 0.011
			var mi := _mi(cy, lisere if k == 7 else peau)
			pantin.racine().add_child(mi)
			l.append(mi)
		_filaments.append([a, 1.15 if i % 2 else 0.7, l])
	var lum := OmniLight3D.new()
	lum.light_color = c
	lum.light_energy = 2.0
	lum.omni_range = 9.0 * _g
	_cloche.add_child(lum)
	pantin.habiller(0.0)


func _mat(c: Color, alpha: float, eclat: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c, alpha)
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = eclat
	m.rim_enabled = true
	m.rim = 0.8
	m.roughness = 0.2
	_mats.append(m)
	return m


func _mi(mesh: Mesh, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Une surface tournée autour de l'axe : points [rayon, hauteur], du haut vers le bas ; feston : le bord ondule
static func _profil(pts: Array, cotes: int, feston: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := func(i: int, k: int) -> Vector3:
		var a := k * TAU / cotes
		var f := feston * float(i) / (pts.size() - 1) * (1.0 if k % 2 else -1.0)
		return Vector3(cos(a) * float(pts[i][0]), float(pts[i][1]) + f, sin(a) * float(pts[i][0]))
	for i in pts.size() - 1:
		for k in cotes:
			var q: Array = [p.call(i, k), p.call(i, k + 1), p.call(i + 1, k + 1), p.call(i + 1, k)]
			for j in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(q[j])
	st.generate_normals()
	return st.commit()


func animer(vit: float) -> void:
	var dort := 1.0 if etat == "dort" else 0.0
	var a := _at
	_bat += (_t - _t_phase) * (2.0 + vit * 0.25 + (1.2 if fureur else 0.0)) * (0.35 if dort > 0.0 else 1.0)
	_t_phase = _t
	var b := sin(_bat)
	var fouet := 0.0
	var gonfle := 0.0
	match action:
		"fouet": fouet = PosesBoss._c(0.0, 0.5, 2.3, 2.6, a)
		"bulles", "pluie": gonfle = PosesBoss._c(0.0, 0.5, 2.4, 3.0, a)
		"maree": gonfle = PosesBoss._c(0.0, 0.8, 1.0, 1.4, a)
	var haut := HAUT + sin(_t * 0.9) * 0.15 - 1.3 * dort + 0.5 * gonfle + maxf(b, 0.0) * 0.12
	_cloche.position = Vector3(0, haut, 0)
	_cloche.rotation = Vector3(0.1 * clampf(vit / 5.0, 0.0, 1.0) + 0.25 * fouet, 0, sin(_t * 0.7) * 0.05)
	_cloche.scale = Vector3(1.0 - 0.09 * b + 0.15 * gonfle, 1.0 + 0.1 * b, 1.0 - 0.09 * b + 0.15 * gonfle)
	for x in _filaments:
		var an: float = x[0]
		var av := Vector3(cos(an), 0, sin(an))
		var p := Vector3(0, haut - 0.15, 0) + av * float(x[1])
		var l: Array = x[2]
		for k in l.size():
			var f := float(k + 1) / l.size()
			var onde := sin(_t * 2.2 - k * 0.7 + an * 2.0) * 0.32 * f + 0.25 * f * gonfle
			var d := (Vector3.DOWN + av * onde + av.cross(Vector3.UP) * sin(_t * 1.6 - k * 0.6 + an * 3.0) * 0.22 * f + Vector3.BACK * fouet * f * 2.2 * (0.6 + 0.4 * sin(_t * 14.0 + an))).normalized()
			var long := 0.42 * (1.0 - 0.45 * dort)
			var mi: MeshInstance3D = l[k]
			var cote := d.cross(Vector3.RIGHT if absf(d.x) < 0.9 else Vector3.FORWARD).normalized()
			mi.transform = Transform3D(Basis(cote, -d * long, cote.cross(-d)), p + d * long * 0.5)
			p += d * long
	if _mats.size() >= 3:
		_mats[0].emission_energy_multiplier = lerpf(0.55 + 0.25 * b + gonfle, 0.12, dort)
		_mats[1].emission_energy_multiplier = lerpf(2.2 + b + 2.5 * gonfle, 0.3, dort) * (1.5 if fureur else 1.0)


## Elle ne marche pas, elle glisse
func pas_lourd(_cote: float) -> void:
	pass


func _meduse(vers: Vector3, _plat: float) -> Vector3:
	var c := Color(0.55, 1.0, 0.95)
	match action:
		"fouet":
			for k in (4 if fureur else 3):
				if _passe(0.2 + k * 0.6):
					_dir = Vector3(joueur.global_position.x - global_position.x, 0, joueur.global_position.z - global_position.z).normalized()
					var d := _dir
					Danger.bande(get_parent(), global_position + d * _rayon() * 0.6, d, 26.0, 1.7 * _z, 0.75 * _l, _degats * 1.1, joueur, func(q: Vector3):
						Bruits.jouer(self, "lame", q + d * 10.0, 0.55, 7.0)
						for i in 6:
							Vfx.gerbe(get_parent(), Danger.au_sol(q + d * (2.0 + i * 4.4)) + Vector3.UP * 0.4, "magie", 10, 1.1, c), 2.0)
		"bulles":
			for k in (7 if fureur else 5):
				if _passe(0.4 + k * 0.32):
					var a := k * 2.4
					var p0 := global_position + (Vector3(cos(a) * 1.3, HAUT - 0.4, sin(a) * 1.3)) * _g
					Danger.tir(get_parent(), p0, (vers + Vector3(cos(a), 0.3, sin(a)) * 0.8).normalized() * 8.5, _degats * 0.8, joueur, Color(1.0, 0.55, 0.85), {"vie": 7.0, "taille": 0.75, "rayon": 1.35, "guide": 0.95, "tenace": true})
					Bruits.jouer(self, "bloup", p0, 0.5, 5.0)
			return vers.cross(Vector3.UP) * _vitesse * 0.6
		"maree":
			# trois anneaux, du plus loin au plus près : on sort par où il vient de passer
			if _passe(0.5):
				Bruits.jouer(self, "eau", global_position, 0.45, 8.0)
				for x in 3:
					var r := (13.0 - x * 4.4) * _z
					var n := 18 - x * 5
					for i in n:
						var a := i * TAU / n
						_zone(global_position + Vector3(cos(a), 0, sin(a)) * r, 2.25, 0.8 + x * 0.55, 1.1, func(q: Vector3):
							Vfx.gerbe(get_parent(), q + Vector3.UP * 0.3, "magie", 8, 1.4, c)
							if i % 4 == 0:
								Bruits.jouer(self, "eau", q, 0.7, 3.0))
		"pluie":
			for k in (15 if fureur else 10):
				if _passe(0.5 + k * (0.15 if fureur else 0.22)):
					var but := joueur.global_position + (Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)) * _z if k % 2 else (joueur.get("velocity") as Vector3) * 0.35)
					_zone(but, 1.8, 0.85, 0.9, func(q: Vector3):
						if magie:
							magie.faisceau(q + Vector3.UP * 30.0, q, 0.45 * _z, c, 0.35, 3.0)
						Vfx.gerbe(get_parent(), q, "magie", 16, 1.0, c)
						Bruits.jouer(self, "cristal", q, 0.8, 4.0), 20.0)
	return Vector3.ZERO
