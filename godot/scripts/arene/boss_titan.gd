class_name BossTitan
extends Boss
## BASALTE, la montagne qui s'est levée : un géant de pierres qui flottent les unes au-dessus des autres, tenues par un orage enfermé
## dans sa poitrine. Ses pierres sont faites par code  et portées par le même pantin que les autres boss.
## poing : il écrase devant lui ; eboulis : des rochers tombent autour du héros ; failles : le sol s'ouvre en étoile ;
## orage : la foudre frappe d'abord à ses pieds, puis tout autour. On passe de l'un à l'autre.

const PIERRE := Color(0.66, 0.64, 0.72)
var _coeur: StandardMaterial3D
var _eclats: Array = []                  # petites pierres en orbite


func _modeler() -> void:
	pantin = Pantin.new()
	add_child(pantin)
	pantin.scale = Vector3.ONE * _g
	var roche := StandardMaterial3D.new()
	roche.albedo_color = PIERRE
	roche.roughness = 0.95
	roche.emission_enabled = true            # souvent à contre-jour : ses pierres gardent un peu de clarté à elles
	roche.emission = Color(0.16, 0.14, 0.15)
	var mousse := StandardMaterial3D.new()
	mousse.albedo_color = Color(0.3, 0.42, 0.24)
	mousse.roughness = 1.0
	_coeur = StandardMaterial3D.new()
	_coeur.albedo_color = fiche.couleur
	_coeur.emission_enabled = true
	_coeur.emission = fiche.couleur
	_coeur.emission_energy_multiplier = 3.0
	# nom, place de l'articulation, [décalage, largeur, épaisseur, hauteur] de chaque pierre
	for x in [["corps", Vector3(0, 2.5, 0), [[Vector3(0, 0.55, 0), 1.25, 0.95, 0.75], [Vector3(0, -0.45, 0), 0.8, 0.6, 0.6]]],
			["tete", Vector3(0, 3.75, 0.2), [[Vector3(0, 0.3, 0), 0.52, 0.55, 0.6]]],
			["bras_g", Vector3(1.45, 3.2, 0), [[Vector3(0.15, -0.1, 0), 0.55, 0.55, 0.7], [Vector3(0.3, -1.0, 0), 0.38, 0.38, 0.75]]],
			["bras_d", Vector3(-1.45, 3.2, 0), [[Vector3(-0.15, -0.1, 0), 0.55, 0.55, 0.7], [Vector3(-0.3, -1.0, 0), 0.38, 0.38, 0.75]]],
			["pied_g", Vector3(0.6, 1.1, 0), [[Vector3(0, -0.1, 0), 0.42, 0.42, 0.6], [Vector3(0, -0.8, 0.12), 0.55, 0.65, 0.5]]],
			["pied_d", Vector3(-0.6, 1.1, 0), [[Vector3(0, -0.1, 0), 0.42, 0.42, 0.6], [Vector3(0, -0.8, 0.12), 0.55, 0.65, 0.5]]]]:
		var n := Node3D.new()
		n.position = x[1]
		for k in (x[2] as Array).size():
			var q: Array = x[2][k]
			_pierre(n, q[0], q[1], q[2], q[3], roche, hash(x[0]) % 900 + k * 7)
			if k == 0 and x[0] in ["corps", "bras_g", "bras_d"]:
				_pierre(n, (q[0] as Vector3) + Vector3.UP * float(q[3]) * 0.52, float(q[1]) * 0.8, float(q[2]) * 0.8, 0.12, mousse, k + 31)
		pantin.ajouter(x[0], n)
	# les poings, plus gros que tout, au bout de bras que rien ne tient
	for c: float in [1.0, -1.0]:
		_pierre(pantin.pieces["bras_g" if c > 0.0 else "bras_d"], Vector3(0.35 * c, -1.95, 0.1), 0.72, 0.72, 0.85, roche, 60 + int(c))
	_boule(pantin.pieces.corps, Vector3(0, 0.1, 0.45), 0.55)
	for c: float in [1.0, -1.0]:
		_boule(pantin.pieces.tete, Vector3(0.2 * c, 0.36, 0.52), 0.1)
	for i in 9:
		var e := Node3D.new()
		_pierre(e, Vector3.ZERO, 0.16 + 0.05 * (i % 3), 0.16, 0.2, roche, i + 200)
		pantin.racine().add_child(e)
		_eclats.append(e)
	pantin.habiller(0.075 / (_g * 0.6))


## Une pierre taillée à facettes : largeur, épaisseur et hauteur sont des rayons
func _pierre(n: Node3D, p: Vector3, l: float, e: float, h: float, mat: Material, graine: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = graine
	var pts := []
	for i in 5:
		var rang := []
		var a := PI * i / 4.0
		for k in 7:
			var b := k * TAU / 7.0 + i * 0.45
			var g := 1.0 if i in [0, 4] else r.randf_range(0.86, 1.14)
			rang.append(Vector3(sin(a) * cos(b) * l, signf(cos(a)) * pow(absf(cos(a)), 0.7) * h * 0.62, sin(a) * sin(b) * e) * g)
		pts.append(rang)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)                  # facettes franches
	for i in 4:
		for k in 7:
			var q := [pts[i][k], pts[i][(k + 1) % 7], pts[i + 1][(k + 1) % 7], pts[i + 1][k]]
			for t in ([[0, 2, 1], [0, 3, 2]] if i > 0 and i < 3 else ([[0, 3, 2]] if i == 0 else [[0, 2, 1]])):
				for j in t:
					st.add_vertex(q[j])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.position = p
	n.add_child(mi)


func _boule(n: Node3D, p: Vector3, r: float) -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 14
	s.rings = 7
	mi.mesh = s
	mi.material_override = _coeur
	mi.position = p
	mi.set_meta("sans_contour", true)
	n.add_child(mi)


func animer(vit: float) -> void:
	var p := pantin
	var a := _at
	_phase += (_t - _t_phase) * (1.5 + vit * 1.2 / _g)
	_t_phase = _t
	var pas := sin(_phase)
	var marche := clampf(vit / 2.5, 0.0, 1.0)
	var cote := signf(cos(_phase))
	if cote != _cote:
		_cote = cote
		if marche > 0.5 and action == "":
			pas_lourd(cote)
	var dort := 1.0 if etat == "dort" else 0.0
	var bas := Vector3(0, -1.0 * dort, 0)
	var souffle := sin(_t * 1.3) * 0.06
	var arme := 0.0
	var leve := 0.0
	match action:
		"poing": arme = PosesBoss._c(0.0, 0.7, 0.95, 1.05, a)
		"eboulis": leve = PosesBoss._c(0.0, 0.5, 2.2, 2.8, a)
		"failles": arme = PosesBoss._c(0.0, 0.5, 0.6, 0.72, a)
		"orage": leve = PosesBoss._c(0.0, 0.6, 2.6, 3.2, a)
	p.poser("corps", Vector3(0.1 * marche - 0.25 * arme + 0.35 * dort, pas * 0.1 * marche, 0), bas + Vector3(0, souffle + 0.4 * leve, 0))
	p.poser("tete", Vector3(0.5 * dort - 0.3 * leve, sin(_t * 0.6) * 0.2, 0), bas * 1.2 + Vector3(0, souffle * 1.8 + 0.6 * leve, 0))
	p.poser("bras_g", Vector3(pas * 0.45 * marche - 2.5 * arme - 2.7 * leve, 0, 0.12 + 0.35 * leve), bas * 1.1 + Vector3(0.1 * leve, souffle * 1.4, 0))
	p.poser("bras_d", Vector3(-pas * 0.45 * marche - 2.5 * arme - 2.7 * leve, 0, -0.12 - 0.35 * leve), bas * 1.1 + Vector3(-0.1 * leve, souffle * 1.4, 0))
	p.poser("pied_g", Vector3(-pas * 0.5 * marche, 0, 0), Vector3(0, maxf(pas, 0.0) * 0.3 * marche, -pas * 0.35 * marche))
	p.poser("pied_d", Vector3(pas * 0.5 * marche, 0, 0), Vector3(0, maxf(-pas, 0.0) * 0.3 * marche, pas * 0.35 * marche))
	for i in _eclats.size():
		var g := i * TAU / _eclats.size() + _t * (0.5 + leve * 2.0)
		(_eclats[i] as Node3D).position = Vector3(cos(g) * (2.1 + 0.3 * sin(i * 2.0)), 2.6 + sin(_t * 0.9 + i) * 0.8 + bas.y, sin(g) * 2.0)
		(_eclats[i] as Node3D).rotation = Vector3(_t * 0.6 + i, _t * 0.4, 0)
	_coeur.emission_energy_multiplier = 0.4 if dort > 0.0 else 2.4 + sin(_t * (9.0 if fureur else 3.0)) * 0.8 + 4.0 * maxf(leve, arme)


func _titan(_vers: Vector3, plat: float) -> Vector3:
	var foudre: Color = fiche.couleur
	match action:
		"poing":
			for k in (2 if fureur else 1):
				if _passe(0.1 + k * 0.9):
					_dir = Vector3(joueur.global_position.x - global_position.x, 0, joueur.global_position.z - global_position.z).normalized()
					_zone(global_position + _dir * minf(plat, 4.2 * _g), 3.6, 0.95, 1.4, func(q: Vector3): _choc_sol(q, 3.4))
		"eboulis":
			for k in (12 if fureur else 8):
				if _passe(0.6 + k * 0.17):
					var q0 := Danger.au_sol(joueur.global_position + (Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)) * _z if k % 3 else Vector3.ZERO))
					_zone(q0, 2.1, 1.15, 1.0, func(q: Vector3): _choc_sol(q, 1.9), 3.0)
					var bloc := Node3D.new()
					var m := StandardMaterial3D.new()
					m.albedo_color = PIERRE
					_pierre(bloc, Vector3.ZERO, 1.3, 1.2, 1.5, m, k + 400)
					var dt := 1.15 * _l / (1.15 if fureur else 1.0)
					Danger.tir(get_parent(), q0 + Vector3.UP * (4.0 + 9.0 * dt * dt), Vector3.DOWN * 4.0 / dt, 0.0, null, foudre, {"gravite": 18.0, "taille": 0.8, "vie": dt + 0.05, "modele": bloc, "trainee": false})
		"failles":
			for v in (2 if fureur else 1):
				if _passe(0.15 + v * 1.0):
					_dir = Vector3(joueur.global_position.x - global_position.x, 0, joueur.global_position.z - global_position.z).normalized()
					var n := 5 if v == 0 else 4
					for i in n:
						var d := _dir.rotated(Vector3.UP, (i - (n - 1) * 0.5) * 0.42)
						var de := global_position + d * _rayon()
						Danger.bande(get_parent(), de, d, 34.0, 1.5 * _z, 0.95 * _l, _degats * 1.2, joueur, func(q: Vector3):
							for k in 7:
								_piques(Danger.au_sol(q + d * (3.0 + k * 4.6)), 1.2, foudre, 4, 1.8), 1.5)
					Bruits.jouer(self, "craque", global_position, 0.45, 6.0)
		"orage":
			# au plus près d'abord, puis tout autour : on s'éloigne, puis on revient
			if _passe(0.4):
				Bruits.jouer(self, "charge", global_position, 0.6, 5.0)
				_zone(global_position, 7.4, 1.1, 1.4, func(q: Vector3): _foudroyer(q, 5.0, 8), 6.0)
			if _passe(1.7):
				var n := 14
				for i in n:
					var a := i * TAU / n
					_zone(global_position + Vector3(cos(a), 0, sin(a)) * 10.4 * _z, 3.0, 1.1, 1.2, func(q: Vector3): _foudroyer(q, 1.5, 1), 6.0)
			if fureur and _passe(2.6):
				_zone(joueur.global_position, 2.6, 0.9, 1.2, func(q: Vector3): _foudroyer(q, 1.0, 2), 6.0)
	return Vector3.ZERO


func _foudroyer(q: Vector3, r: float, n: int) -> void:
	for i in n:
		var p := q + Vector3(randf_range(-r, r), 0, randf_range(-r, r)) * _z * (0.0 if i == 0 else 1.0)
		if magie:
			magie.faisceau(p + Vector3(randf_range(-4, 4), 38.0, randf_range(-4, 4)), p, 0.5 * _z, fiche.couleur, 0.25, 4.0)
	Vfx.gerbe(get_parent(), q + Vector3.UP * 0.4, "etincelles", 24, 1.4, fiche.couleur)
	Bruits.jouer(self, "tonnerre", q, randf_range(1.2, 1.5), -2.0)
	_trembler(0.5, q)
