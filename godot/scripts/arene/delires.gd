class_name Delires
extends RefCounted
## Les formules oubliées : douze sorts plus fous que les autres. On en trouve les pages dans les mines et dans la nature, ou on
## tombe dessus en essayant des runes à la Forge (le grand livre les note alors). Voir Runes.OUBLIES et docs/MAGIE.md.
## Tous passent par Sorts.toucher et Sorts.souffle : chez un ami en ligne, le même sort se rejoue sans blesser deux fois.

const PIERRE := Color(0.5, 0.45, 0.42)


## Vrai si la combinaison est l'un d'eux (et il est parti)
static func lancer(m: Magie, r: Dictionary, depart: Vector3, dir: Vector3, point: Vector3, k: float) -> bool:
	match String(r.combo):
		"Avalanche":
			avalanche(m, r, dir, k)
		"Chute vers le ciel":
			renversement(m, r, point, k)
		"Boule à facettes":
			facettes(m, r, point, k)
		"Poing de géant":
			poing(m, r, point, k)
		"Phénix":
			phenix(m, r, depart, k)
		"Golem":
			golem(m, r, point, k)
		"Meute":
			meute(m, r, k)
		"Aimant géant":
			aimant(m, r, point, k)
		"Arrêt du temps":
			arret(m, r, point, k)
		"Feu d'artifice":
			artifice(m, r, point, k)
		"Geysers":
			geysers(m, r, point, k)
		"Bulles":
			bulles(m, r, depart, k)
		_:
			return false
	return true


# ---------------------------------------------------------------- outils

## Un point fixe au sol, sauf sur le dos d'un dragon : là, il reste sur le verrou visé
static func _ici(m: Magie, point: Vector3) -> Magie.Ancre:
	var o := m.ancre(point)
	o.vitesse = 0.0
	return o


static func _p(r: Dictionary, k: float) -> float:
	return float(r.puissance) * k


static func _apres(m: Magie, t: float, f: Callable) -> void:
	m.get_tree().create_timer(t, false).timeout.connect(func() -> void:
		if is_instance_valid(m) and m.is_inside_tree():
			f.call())


static func matiere(c: Color, rugueux := 0.9, lueur := 0.0) -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.albedo_color = c
	s.roughness = rugueux
	if lueur > 0.0:
		s.emission_enabled = true
		s.emission = c
		s.emission_energy_multiplier = lueur
	return s


static func piece(parent: Node3D, mesh: Mesh, mat: Material, p := Vector3.ZERO, rot := Vector3.ZERO, ech := Vector3.ONE) -> MeshInstance3D:
	var x := MeshInstance3D.new()
	x.mesh = mesh
	x.material_override = mat
	x.position = p
	x.rotation = rot
	x.scale = ech
	parent.add_child(x)
	return x


## Un bloc de pierre taillé à la hache : une boule à peu de faces, aplatie
static func caillou(faces := 7) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = faces
	s.rings = 3
	return s


static func boite(t: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = t
	return b


static func _ennemis(m: Magie, p: Vector3, R: float) -> Array:
	return m.sorts.dans_sphere(p, R).filter(func(c: Object) -> bool: return c is Cible and c != m.lanceur and not (c as Cible).mort)


static func _frapper(m: Magie, c: Cible, deg: float, elan: Vector3) -> void:
	m.sorts.toucher(c, deg, elan, c.point_proche(c.global_position))


static func _bruit(m: Magie, nom: String, p: Vector3, ton := 1.0, vol := 0.0) -> void:
	Bruits.jouer(m, nom, p, ton, vol)


## Il s'en va : il rapetisse, puis disparaît
static func _partir(n: Node3D, t := 0.35) -> void:
	if not is_instance_valid(n):
		return
	var tw := n.create_tween()
	tw.tween_property(n, "scale", n.scale * 0.01, t).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	tw.tween_callback(n.queue_free)


## Quelque chose qui vit un moment : chaque image, « vivre » reçoit (lui, dt, temps écoulé) ; à la fin, « fin »
class Chose extends Node3D:
	var vie := 3.0
	var t := 0.0
	var vivre := Callable()
	var fin := Callable()
	var _finie := false

	func _physics_process(dt: float) -> void:
		if _finie:
			return
		t += dt
		if vivre.is_valid():
			vivre.call(self, dt, t)
		if t >= vie:
			finir()

	func finir() -> void:
		if _finie:
			return
		_finie = true
		if fin.is_valid():
			fin.call(self)
		else:
			Delires._partir(self)


static func chose(m: Node3D, p: Vector3, vie: float) -> Chose:
	var c := Chose.new()
	c.vie = vie
	m.add_child(c)
	c.global_position = p
	return c


# ---------------------------------------------------------------- Avalanche : une boule de neige qui grossit et ramasse tout

static func avalanche(m: Magie, r: Dictionary, dir: Vector3, k: float) -> void:
	var p := _p(r, k)
	var d := dir.slide(Vector3.UP).normalized()
	var n: int = r.nombre
	for i in n:
		var di := d.rotated(Vector3.UP, (i - (n - 1) * 0.5) * 0.4)
		var o: Vector3 = m.lanceur.global_position + di * 1.8
		var c := chose(m, o, 2.6 * float(r.duree))
		var boule := piece(c, caillou(9), matiere(Color(0.9, 0.95, 1.0), 0.7, 0.12))
		var g := RandomNumberGenerator.new()
		g.seed = i + 5
		for j in 9:                              # des cailloux et des bouts de glace pris dedans
			var q := Vector3(g.randf_range(-1, 1), g.randf_range(-1, 1), g.randf_range(-1, 1)).normalized()
			piece(boule, caillou(5), matiere(PIERRE if j % 2 else Color(0.62, 0.86, 1.0), 0.6), q * 0.45, Vector3(j, j * 2, 0), Vector3.ONE * g.randf_range(0.16, 0.3))
		var coups := {}
		var gros := 1.9 * float(r.zone) * (0.8 if n > 1 else 1.0)
		c.vivre = func(x: Chose, dt: float, t: float) -> void:
			var R := lerpf(0.55, gros, clampf(t / 1.8, 0.0, 1.0))
			var v := (9.0 + 5.0 * minf(t, 1.5)) * float(r.vitesse)
			var q: Vector3 = x.global_position + di * v * dt
			var s := m.sol_pres(q + Vector3.UP * 1.2, x.global_position.y - R + 1.0)
			var mur := m.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(x.global_position, q + di * R * 0.7, 1))
			if t > 0.2 and not mur.is_empty() and (mur.normal as Vector3).y < 0.45:
				x.finir()
				return
			x.global_position = Vector3(q.x, lerpf(x.global_position.y, s.y + R * 0.9, 1.0 - exp(-dt * 14.0)), q.z)
			boule.scale = Vector3.ONE * R * 2.0
			boule.rotate(Vector3.UP.cross(di).normalized(), v * dt / R)
			if Engine.get_physics_frames() % 5 == 0:
				Vfx.gerbe(m, s + Vector3.UP * 0.2, "glace", 6, R * 0.45, Color(0.9, 0.96, 1.0))
			for e in _ennemis(m, x.global_position, R + 0.5):
				(e as Cible).attirer(di * v * 0.35)
				if t - float(coups.get(e, -9.0)) > 0.45:
					coups[e] = t
					_frapper(m, e, 13.0 * p, di * 7.0 + Vector3.UP * 2.0)
					_bruit(m, "choc", x.global_position, 1.1)
		c.fin = func(x: Chose) -> void:
			var q := x.global_position
			_bruit(m, "boum", q, 1.2, 2.0)
			for j in 9:
				var a := j * TAU / 9.0
				m._pic(m.sorts.sol(q + Vector3(cos(a), 0.5, sin(a)) * gros * 0.8), randf_range(0.9, 1.9), 0.3, 1.6, Vector3(cos(a) * 0.5, 1, sin(a) * 0.5))
			Vfx.gerbe(m, q, "glace", 70, gros * 0.7, Color(0.92, 0.97, 1.0))
			m.sorts.souffle(q, gros * 2.2, 12.0 * sqrt(p), 34.0 * p, false, 0.6, true)
			for e in _ennemis(m, q, gros * 2.2):
				(e as Cible).geler(1.8)
			x.queue_free()


# ---------------------------------------------------------------- Chute vers le ciel : la pesanteur se retourne, puis revient

static func renversement(m: Magie, r: Dictionary, point: Vector3, k: float) -> void:
	var p := _p(r, k)
	var R := 5.5 * float(r.zone)
	var t := 1.7 * float(r.duree)
	var col: Color = r.couleur
	m.cercle_runes(point, R, col, t + 0.6)
	_bruit(m, "charge", point, 0.7, 3.0)
	Distorsion.pince(point + Vector3.UP * 3.0, R * 1.1, 0.3, t)
	var c := chose(m, point, t)
	var o := _ici(m, point)
	var pris := {}
	for i in 16:                                # des mottes et des pierres s'arrachent et montent
		var a := i * 2.4
		var q := Vector3(cos(a), 0, sin(a)) * R * sqrt((i + 0.5) / 16.0)
		var cail := piece(c, caillou(6), matiere(PIERRE.lerp(col, 0.15)), m.sorts.sol(point + q + Vector3.UP) - point, Vector3(i, i * 2, 0), Vector3.ONE * randf_range(0.25, 0.7))
		var tw := cail.create_tween().set_parallel()
		tw.tween_property(cail, "position:y", cail.position.y + randf_range(3.5, 6.5), t).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(cail, "rotation", cail.rotation + Vector3(3, 4, 2), t)
	c.vivre = func(_x: Chose, _dt: float, u: float) -> void:
		if Engine.get_physics_frames() % 6 == 0:
			Vfx.onde(m, o.p + Vector3.UP * fmod(u * 4.0, 6.0), col, R * 0.9, 0.35)
			for e in _ennemis(m, o.p + Vector3.UP * 2.0, R + 1.0):
				if not pris.has(e):
					pris[e] = true
					(e as Cible).envoler(t - u + 0.05, 5.0)
			for e in m.sorts.dans_sphere(o.p + Vector3.UP * 2.0, R):
				if e is RigidBody3D:
					(e as RigidBody3D).sleeping = false
					(e as RigidBody3D).linear_velocity.y = 5.0
	c.fin = func(x: Chose) -> void:
		for q in x.get_children():
			(q as Node3D).create_tween().tween_property(q, "position:y", 0.0, 0.14).set_ease(Tween.EASE_IN)
		for e in pris:
			if is_instance_valid(e) and not (e as Cible).mort:
				(e as Cible).envol = 0.0
				(e as Cible).velocity.y = -26.0
		_apres(m, 0.15, func() -> void:
			_bruit(m, "boum", o.p, 0.9, 6.0)
			Distorsion.choc(m, o.p, R, 0.9)
			Vfx.gerbe(m, o.p + Vector3.UP * 0.3, "poussiere", 60, R * 0.4)
			Danger.piques(m, o.p, R * 0.9, PIERRE.lerp(col, 0.3), 12, 1.3, 0.7)
			m.sorts.souffle(o.p, R * 1.1, 6.0, 52.0 * p, true, 0.4, true)
			if is_instance_valid(x):
				x.queue_free())


# ---------------------------------------------------------------- Boule à facettes : tout le monde danse

static func facettes(m: Magie, r: Dictionary, point: Vector3, k: float) -> void:
	var p := _p(r, k)
	var R := 7.0 * float(r.zone)
	var c := chose(m, point + Vector3.UP * 11.0, 4.2 * float(r.duree))
	var s := SphereMesh.new()
	s.radius = 0.95
	s.height = 1.9
	s.radial_segments = 18
	s.rings = 11
	var tuiles := ShaderMaterial.new()
	tuiles.shader = load("res://shaders/facettes.gdshader")
	var boule := piece(c, s, tuiles)
	piece(c, boite(Vector3(0.05, 14.0, 0.05)), matiere(Color(0.7, 0.72, 0.8), 0.3), Vector3.UP * 7.9)
	var tours := Node3D.new()
	c.add_child(tours)
	var teintes := [Color(1.0, 0.25, 0.6), Color(0.25, 0.8, 1.0), Color(1.0, 0.85, 0.25), Color(0.5, 1.0, 0.45), Color(0.65, 0.4, 1.0), Color(1.0, 0.5, 0.2)]
	var ronds: Array[MeshInstance3D] = []
	for i in 8:
		var a := i * TAU / 8.0
		var au_sol := Vector3(cos(a), 0, sin(a)) * R * (0.85 if i % 2 else 0.45) + Vector3.DOWN * 5.0
		var cy := CylinderMesh.new()
		cy.top_radius = 0.06
		cy.bottom_radius = 0.75
		cy.height = 1.0
		cy.radial_segments = 10
		cy.cap_top = false
		cy.cap_bottom = false
		var rai := piece(tours, cy, Vfx.mat_lumiere(teintes[i % 6], 0.16))
		rai.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rai.transform = Transform3D(Basis(Quaternion(Vector3.DOWN, au_sol.normalized())) * Basis.from_scale(Vector3(1, au_sol.length(), 1)), au_sol * 0.5)
		var di := CylinderMesh.new()
		di.top_radius = 1.05
		di.bottom_radius = 1.05
		di.height = 0.03
		var rond := piece(tours, di, Vfx.mat_lumiere(teintes[i % 6], 0.5), au_sol)
		rond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ronds.append(rond)
	var lum := OmniLight3D.new()
	lum.omni_range = R * 1.6
	lum.light_energy = 3.0
	c.add_child(lum)
	var o := _ici(m, point)
	c.create_tween().tween_method(func(y: float) -> void: c.global_position = o.p + Vector3.UP * y, 11.0, 5.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BOUNCE)
	var temps := [0]
	c.vivre = func(_x: Chose, dt: float, t: float) -> void:
		boule.rotation.y += dt * 1.6
		tours.rotation.y -= dt * 0.9
		if t < 0.7 or t < 0.7 + temps[0] * 0.44:
			return
		var b: int = temps[0]                    # le rythme : grosse caisse, puis charleston
		temps[0] += 1
		lum.light_color = teintes[b % 6]
		_bruit(m, "impact" if b % 2 == 0 else "maracas", o.p, 1.0 if b % 2 == 0 else 1.6, 2.0)
		_bruit(m, "gemme", o.p, [0.5, 0.6, 0.75, 0.6, 0.67, 0.5, 0.89, 0.75][b % 8], -4.0)
		Vfx.onde(m, o.p + Vector3.UP * 0.2, teintes[b % 6], R, 0.4)
		for e in _ennemis(m, o.p, R):
			(e as Cible).danser(0.8)
			_frapper(m, e, (4.0 if b % 2 == 0 else 2.5) * p, Vector3.ZERO)
	c.fin = func(x: Chose) -> void:
		_bruit(m, "cristal", x.global_position, 0.7, 6.0)
		m.eclats_visuels(x.global_position, Color(0.9, 0.95, 1.0), 26, R)
		m.sorts.souffle(o.p, R, 11.0, 30.0 * p, false, 0.6, true)
		x.queue_free()


# ---------------------------------------------------------------- Poing de géant

## Un poing fermé, grand comme une charrette, tourné vers le bas
static func _poing(parent: Node3D, col: Color) -> Node3D:
	var g := Node3D.new()
	parent.add_child(g)
	var pierre := matiere(PIERRE.lerp(col, 0.12))
	var clair := matiere(PIERRE.lightened(0.18).lerp(col, 0.12))
	var raie := Vfx.mat_lumiere(col * 1.5)
	piece(g, boite(Vector3(2.5, 1.7, 1.9)), pierre, Vector3(0, 1.5, 0))
	piece(g, boite(Vector3(1.7, 2.8, 1.4)), clair, Vector3(0, 3.5, 0), Vector3(0, 0.1, 0))
	piece(g, boite(Vector3(1.95, 0.22, 1.65)), raie, Vector3(0, 2.6, 0))
	for i in 4:                                 # quatre doigts repliés : deux phalanges chacun
		var x := -0.96 + i * 0.64
		piece(g, boite(Vector3(0.58, 0.95, 0.8)), clair, Vector3(x, 0.5, 0.42), Vector3(0.12, 0.03 * i, 0))
		piece(g, boite(Vector3(0.56, 0.62, 1.0)), pierre, Vector3(x, 0.42, -0.4), Vector3(-0.1, 0, 0.03))
		piece(g, boite(Vector3(0.12, 0.05, 1.0)), raie, Vector3(x, 0.0, 0.0))
	piece(g, boite(Vector3(0.62, 0.6, 1.7)), clair, Vector3(1.42, 0.95, 0.2), Vector3(0, 0.5, 0.2))
	return g


static func poing(m: Magie, r: Dictionary, point: Vector3, k: float) -> void:
	var p := _p(r, k)
	var R := 3.6 * float(r.zone)
	var n: int = 1 + int(r.nombre)
	var o := m.ancre(point)
	o.porter(m.cercle_runes(point, R, r.couleur, 0.5 + n * 0.55))
	_bruit(m, "incante", point, 0.7, 2.0)
	for i in n:
		_apres(m, 0.35 + i * 0.55, func() -> void:
			var dq := (Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * R * 0.5 if i > 0 else Vector3.ZERO)
			var c := chose(m, o.p + dq + Vector3.UP * 15.0, 30.0)
			c.rotation.y = randf() * TAU
			var g := _poing(c, r.couleur)
			g.scale = Vector3.ONE * R / 2.6 * (1.25 if i == n - 1 else 0.85)
			var tw := c.create_tween()
			tw.tween_method(func(y: float) -> void: c.global_position = o.p + dq + Vector3.UP * y, 15.0, -0.3, 0.17).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tw.tween_callback(func() -> void:
				var q := o.p + dq
				_bruit(m, "boum", q, 1.1 - 0.1 * i, 5.0)
				Distorsion.choc(m, q, R, 0.6)
				Vfx.gerbe(m, q + Vector3.UP * 0.2, "poussiere", 40, R * 0.5)
				Danger.piques(m, q, R, PIERRE, 9, 1.0, 0.6)
				m.sorts.souffle(q, R * 1.15, 11.0 * sqrt(p), (72.0 if i == n - 1 else 46.0) * p / sqrt(float(n)), i == n - 1, 0.8, true)
				for e in _ennemis(m, q, R):
					(e as Cible).geler(0.6))
			tw.tween_interval(0.3)
			tw.tween_method(func(y: float) -> void: c.global_position = o.p + dq + Vector3.UP * y, -0.3, 16.0, 0.4).set_ease(Tween.EASE_IN)
			tw.tween_callback(c.queue_free))


# ---------------------------------------------------------------- Phénix : il tourne autour de toi, pique, et te relève une fois

static func _aile(cote: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bord := [Vector3(0, 0, -0.35), Vector3(0.7, 0.14, -0.5), Vector3(1.5, 0.08, -0.25), Vector3(2.1, -0.08, 0.25), Vector3(1.5, 0, 0.32), Vector3(1.25, 0, 0.75), Vector3(0.9, 0, 0.45), Vector3(0.6, 0, 0.9), Vector3(0.3, 0, 0.5), Vector3(0, 0, 0.6)]
	for i in range(1, bord.size() - 1):
		for v in [bord[0], bord[i], bord[i + 1]]:
			var u: float = v.x / 2.1
			st.set_color(Color(1.0, lerpf(0.85, 0.3, u), lerpf(0.35, 0.04, u)))
			st.add_vertex(Vector3(v.x * cote, v.y, v.z))
	return st.commit()


static func phenix(m: Magie, r: Dictionary, depart: Vector3, k: float) -> void:
	var p := _p(r, k)
	var h: Node3D = m.lanceur
	for x in m.get_children():                  # un seul à la fois
		if x is Chose and x.has_meta("phenix"):
			(x as Chose).finir()
	var c := chose(m, depart, 11.0 * float(r.duree))
	c.set_meta("phenix", true)
	var corps := Node3D.new()
	c.add_child(corps)
	var plumes := Vfx.mat_lumiere(Color(1.25, 1.1, 1.0))
	plumes.vertex_color_use_as_albedo = true
	plumes.cull_mode = BaseMaterial3D.CULL_DISABLED
	plumes.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	var or_ := matiere(Color(1.0, 0.55, 0.1), 0.6, 1.6)
	piece(corps, caillou(8), or_, Vector3.ZERO, Vector3.ZERO, Vector3(0.55, 0.5, 1.3))
	piece(corps, caillou(7), or_, Vector3(0, 0.24, -0.75), Vector3.ZERO, Vector3(0.34, 0.34, 0.42))
	piece(corps, caillou(4), matiere(Color(1.0, 0.9, 0.4), 0.5, 1.0), Vector3(0, 0.2, -1.02), Vector3.ZERO, Vector3(0.12, 0.12, 0.34))
	var ailes: Array[MeshInstance3D] = []
	for s in [-1.0, 1.0]:
		ailes.append(piece(corps, _aile(s), plumes, Vector3(s * 0.15, 0.1, 0)))
	for i in 3:                                 # la queue
		piece(corps, _aile(1.0), plumes, Vector3(0, 0, 0.5), Vector3(0, -PI * 0.5 + (i - 1) * 0.35, 0), Vector3(0.75, 1, 0.3))
	m.trainee(c, Color(1.0, 0.5, 0.12), 0.5, 70, 0.6)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.6, 0.25)
	l.light_energy = 2.2
	l.omni_range = 8.0
	c.add_child(l)
	_bruit(m, "souffle_feu", depart, 1.6, 2.0)
	var e := {"but": null, "attente": 0.8, "pique": -1.0, "de": Vector3.ZERO}
	if h and h.get("combat") and h.combat:
		h.combat.phenix = c
	c.vivre = func(x: Chose, dt: float, t: float) -> void:
		if not is_instance_valid(h):
			x.finir()
			return
		var bat := sin(t * 11.0)
		ailes[0].rotation.z = -bat * 0.65
		ailes[1].rotation.z = bat * 0.65
		var avant := x.global_position
		var rond: Vector3 = h.global_position + Vector3(cos(t * 1.9) * 2.6, 2.7 + sin(t * 2.6) * 0.35, sin(t * 1.9) * 2.6)
		if float(e.pique) >= 0.0:
			e.pique = float(e.pique) + dt * 2.4
			var b: Vector3 = e.de
			if is_instance_valid(e.but) and not (e.but as Cible).mort:
				b = (e.but as Cible).point_proche(e.de) + Vector3.UP * 0.6
				e.dernier = b
			b = e.get("dernier", b)
			var u: float = e.pique
			if u < 1.0:
				x.global_position = (e.de as Vector3).lerp(b, u * u) + Vector3.UP * sin(u * PI) * 1.2
			else:
				e.pique = -1.0
				e.attente = 0.75 / float(r.vitesse)
				m._element("feu", b, 2.0 * float(r.zone), 6.0, 17.0 * p, true)
				_bruit(m, "souffle_feu", b, 1.9)
		else:
			x.global_position = x.global_position.lerp(rond, 1.0 - exp(-dt * 5.0))
			e.attente = float(e.attente) - dt
			if float(e.attente) <= 0.0:
				e.but = m.sorts._plus_proche(h.global_position + Vector3.UP, 17.0, {})
				e.attente = 0.3
				if e.but:
					e.pique = 0.0
					e.de = x.global_position
			if h.get("combat") and h.combat and Engine.get_physics_frames() % 60 == 0 and h.combat.pv < h.combat.pv_max:
				h.combat.soigner(h.combat.pv_max * 0.012)
		var v := x.global_position - avant
		if v.length() > 0.01:
			corps.basis = corps.basis.slerp(Basis.looking_at(v.normalized(), Vector3.UP if absf(v.normalized().y) < 0.97 else Vector3.FORWARD), 1.0 - exp(-dt * 9.0)).orthonormalized()
	c.fin = func(x: Chose) -> void:
		Vfx.gerbe(m, x.global_position, "boule", 40, 0.8, Color(1.0, 0.5, 0.12))
		x.queue_free()


# ---------------------------------------------------------------- Golem : un tas de pierres qui se bat pour toi

static func golem(m: Magie, r: Dictionary, point: Vector3, k: float) -> void:
	var p := _p(r, k)
	for x in m.get_children():
		if x is Chose and x.has_meta("golem"):
			(x as Chose).finir()
	var col := Runes.ELEMENTS.lumiere.couleur as Color
	var c := chose(m, point, 13.0 * float(r.duree))
	c.set_meta("golem", true)
	var g := Node3D.new()
	c.add_child(g)
	g.scale = Vector3.ONE * 1.15 * float(r.zone)
	var roc := matiere(PIERRE)
	var roc2 := matiere(PIERRE.lightened(0.15))
	var oeil := Vfx.mat_lumiere(col * 1.6)
	piece(g, caillou(8), roc, Vector3(0, 1.75, 0), Vector3(0, 0.3, 0), Vector3(1.9, 1.5, 1.35))
	piece(g, caillou(6), roc2, Vector3(0, 1.0, 0), Vector3.ZERO, Vector3(1.1, 0.7, 0.9))
	var tete := piece(g, caillou(6), roc2, Vector3(0, 2.62, 0.18), Vector3(0, 0.2, 0), Vector3(0.85, 0.7, 0.8))
	for s in [-1.0, 1.0]:
		piece(tete, caillou(5), oeil, Vector3(s * 0.2, 0.02, 0.42), Vector3.ZERO, Vector3(0.16, 0.13, 0.12))
	piece(g, caillou(5), oeil, Vector3(0, 1.85, 0.62), Vector3.ZERO, Vector3(0.34, 0.34, 0.2))
	var bras: Array[Node3D] = []
	var jambes: Array[Node3D] = []
	for s in [-1.0, 1.0]:
		var b := Node3D.new()
		b.position = Vector3(s * 1.12, 2.1, 0)
		g.add_child(b)
		piece(b, caillou(6), roc2, Vector3(s * 0.08, -0.35, 0), Vector3.ZERO, Vector3(0.55, 0.95, 0.55))
		piece(b, caillou(7), roc, Vector3(s * 0.12, -1.2, 0.1), Vector3.ZERO, Vector3(0.85, 0.95, 0.85))
		bras.append(b)
		var j := Node3D.new()
		j.position = Vector3(s * 0.48, 0.85, 0)
		g.add_child(j)
		piece(j, caillou(6), roc, Vector3(0, -0.45, 0.05), Vector3.ZERO, Vector3(0.6, 0.95, 0.7))
		jambes.append(j)
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 1.4
	l.omni_range = 5.0
	l.position = Vector3(0, 2.0, 1.0)
	g.add_child(l)
	m.cercle_runes(point, 2.6, col, 1.2)
	Vfx.gerbe(m, point + Vector3.UP * 0.4, "poussiere", 50, 1.4)
	_bruit(m, "craque", point, 0.5, 5.0)
	g.position.y = -3.2
	g.create_tween().tween_property(g, "position:y", 0.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	var e := {"coup": -1.0, "main": 0, "repos": 0.3, "but": null}
	c.vivre = func(x: Chose, dt: float, t: float) -> void:
		if t < 0.75:
			return
		if not is_instance_valid(e.but) or (e.but as Cible).mort:
			e.but = m.sorts._plus_proche(x.global_position + Vector3.UP, 18.0, {})
		var vers := Vector3.ZERO
		var portee := 2.7 * g.scale.x
		if is_instance_valid(e.but):
			vers = ((e.but as Cible).point_proche(x.global_position) - x.global_position).slide(Vector3.UP)
		elif is_instance_valid(m.lanceur):
			vers = (m.lanceur.global_position - x.global_position).slide(Vector3.UP)
			portee = 4.5
			if vers.length() > 40.0:
				x.finir()
				return
		var marche := vers.length() > portee and float(e.coup) < 0.0
		if vers.length() > 0.2:
			g.rotation.y = lerp_angle(g.rotation.y, atan2(vers.x, vers.z), 1.0 - exp(-dt * 6.0))
		if marche:
			var q: Vector3 = x.global_position + vers.normalized() * 5.2 * dt
			if m.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(x.global_position + Vector3.UP * 1.3, q + Vector3.UP * 1.3 + vers.normalized() * 0.8, 1)).is_empty():
				x.global_position = m.sol_pres(q, x.global_position.y)
		var pas := sin(t * 7.0) if marche else 0.0
		for i in 2:
			jambes[i].rotation.x = pas * (0.55 if i == 0 else -0.55)
			if float(e.coup) < 0.0 or i != int(e.main):
				bras[i].rotation.x = lerpf(bras[i].rotation.x, -pas * (0.4 if i == 0 else -0.4), 1.0 - exp(-dt * 9.0))
		if marche and Engine.get_physics_frames() % 27 == 0:
			_bruit(m, "pas", x.global_position, 0.45, 6.0)
		e.repos = float(e.repos) - dt
		if float(e.coup) < 0.0 and float(e.repos) <= 0.0 and is_instance_valid(e.but) and vers.length() <= portee + 0.4:
			e.coup = 0.0
			e.main = 1 - int(e.main)
		if float(e.coup) >= 0.0:
			var avant: float = e.coup
			e.coup = avant + dt * 1.9 * float(r.vitesse)
			var u: float = e.coup
			bras[e.main].rotation.x = lerpf(0.0, -2.7, smoothstep(0.0, 0.5, u)) if u < 0.55 else lerpf(-2.7, 0.35, smoothstep(0.55, 0.72, u))
			if avant < 0.7 and u >= 0.7:
				var q: Vector3 = m.sorts.sol(x.global_position + Vector3(sin(g.rotation.y), 0.6, cos(g.rotation.y)) * 2.0 * g.scale.x)
				_bruit(m, "boum", q, 1.6, 0.0)
				Danger.piques(m, q, 1.7, PIERRE, 6, 0.9, 0.5)
				Vfx.onde(m, q + Vector3.UP * 0.2, col, 3.2, 0.3)
				m.sorts.souffle(q + Vector3.UP * 0.5, 2.9 * float(r.zone), 8.0, 24.0 * p, false, 0.5, true)
			if u >= 1.0:
				e.coup = -1.0
				e.repos = 0.35
	c.fin = func(x: Chose) -> void:
		_bruit(m, "craque", x.global_position, 0.6, 4.0)
		for i in 5:
			m._rocher(x.global_position + Vector3.UP * 1.5, 1.6)
		Vfx.gerbe(m, x.global_position + Vector3.UP, "poussiere", 40, 1.2)
		x.queue_free()


# ---------------------------------------------------------------- Meute : des loups d'ombre et de cristal

static func meute(m: Magie, r: Dictionary, k: float) -> void:
	var p := _p(r, k)
	var n: int = 2 + int(r.nombre)
	var col: Color = r.couleur
	var h: Node3D = m.lanceur
	_bruit(m, "hurle", h.global_position, 1.1, 5.0)
	for i in n:
		var a := i * TAU / n
		var o := m.sol_pres(h.global_position + Vector3(cos(a), 0.3, sin(a)) * 1.8, h.global_position.y)
		Vfx.gerbe(m, o + Vector3.UP * 0.5, "magie", 18, 0.7, col)
		var c := chose(m, o, 7.5 * float(r.duree))
		var loup := Pantin.new()
		c.add_child(loup)
		loup.charger("loup", false)
		var ombre := Vfx.mat_lumiere(Color(col.r * 0.9, col.g * 0.7, col.b * 0.9), 0.62)
		ombre.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		for x in loup.find_children("*", "MeshInstance3D", true, false):
			(x as MeshInstance3D).material_override = ombre
			(x as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.trainee(c, col, 0.28, 26, 0.4)
		var e := {"but": null, "coup": 0.25 * i, "cap": a}
		c.vivre = func(x: Chose, dt: float, t: float) -> void:
			if not is_instance_valid(e.but) or (e.but as Cible).mort:
				e.but = m.sorts._plus_proche(x.global_position + Vector3.UP, 24.0, {})
			var ou: Vector3 = x.global_position
			if is_instance_valid(e.but):
				ou = (e.but as Cible).point_proche(x.global_position) + Vector3(cos(a), 0, sin(a)) * 1.1
			elif is_instance_valid(h):
				ou = h.global_position + Vector3(cos(a + t * 0.6), 0, sin(a + t * 0.6)) * 2.6
			var v := (ou - x.global_position).slide(Vector3.UP)
			var allure := minf(v.length() * 5.0, 13.0 * float(r.vitesse))
			if v.length() > 0.1:
				loup.rotation.y = lerp_angle(loup.rotation.y, atan2(v.x, v.z), 1.0 - exp(-dt * 10.0))
				x.global_position = m.sol_pres(x.global_position + v.normalized() * allure * dt, maxf(x.global_position.y, ou.y))
			var g := t * 15.0 + i
			loup.tour = Vector3(sin(g) * 0.22, 0, 0) * minf(allure / 8.0, 1.0)
			loup.leve = Vector3.UP * absf(sin(g * 0.5)) * 0.3 * minf(allure / 8.0, 1.0)
			e.coup = float(e.coup) - dt
			if float(e.coup) <= 0.0 and is_instance_valid(e.but) and v.length() < 1.6:
				e.coup = 0.55
				loup.impact(0.35)
				_frapper(m, e.but, 5.0 * p, v.normalized() * 3.0)
				_bruit(m, "grogne", x.global_position, 1.5 + 0.1 * i)
				if h.has_method("soigner"):
					h.soigner(2.5 * p)
		c.fin = func(x: Chose) -> void:
			Vfx.gerbe(m, x.global_position + Vector3.UP * 0.5, "magie", 20, 0.8, col)
			x.queue_free()


# ---------------------------------------------------------------- Aimant géant

static func aimant(m: Magie, r: Dictionary, point: Vector3, k: float) -> void:
	var p := _p(r, k)
	var R := 9.0 * float(r.zone)
	var t := 2.4 * float(r.duree)
	var c := chose(m, point + Vector3.UP * 9.0, t)
	var g := Node3D.new()
	c.add_child(g)
	var rouge := matiere(Color(0.86, 0.12, 0.14), 0.45)
	var blanc := matiere(Color(0.9, 0.9, 0.93), 0.35, 0.15)
	for i in 9:                                  # le fer à cheval : l'arc, puis les deux branches
		var a := PI * i / 8.0
		piece(g, boite(Vector3(0.7, 0.62, 0.7)), rouge, Vector3(cos(a) * 1.3, 1.5 + sin(a) * 1.3, 0), Vector3(0, 0, a))
	for s in [-1.0, 1.0]:
		piece(g, boite(Vector3(0.7, 1.1, 0.7)), rouge, Vector3(s * 1.3, 1.0, 0))
		piece(g, boite(Vector3(0.74, 0.62, 0.74)), blanc, Vector3(s * 1.3, 0.3, 0))
	g.scale = Vector3.ONE * 1.1 * float(r.zone)
	var o := _ici(m, point)
	c.create_tween().tween_method(func(y: float) -> void: c.global_position = o.p + Vector3.UP * y, 9.0, 0.2, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_apres(m, 0.3, func() -> void:
		_bruit(m, "metal", o.p, 0.5, 6.0)
		Vfx.gerbe(m, o.p + Vector3.UP * 0.2, "poussiere", 24, 1.0)
		m.sorts.puits(o.p + Vector3.UP * 0.8, R, 5.0, 30.0 * sqrt(p), t - 0.3, null, true))
	c.vivre = func(_x: Chose, dt: float, u: float) -> void:
		g.rotation.y += dt * 2.2
		if u > 0.3 and Engine.get_physics_frames() % 9 == 0:
			Vfx.onde(m, o.p + Vector3.UP * 1.0, r.couleur, R * 0.5, 0.25)
			for s in [-1.0, 1.0]:
				var bout := g.to_global(Vector3(s * 1.3, 0.1, 0))
				var b := randf() * TAU
				Vfx.eclair(m, bout, m.sorts.sol(o.p + Vector3(cos(b), 0.5, sin(b)) * R * randf_range(0.3, 0.7)), Color(0.45, 0.85, 1.0), 0.05, 0.16)
			_bruit(m, "laser", o.p, 0.5, -6.0)
	c.fin = func(x: Chose) -> void:
		_bruit(m, "tonnerre", o.p, 1.1, 6.0)
		for i in 5:
			Vfx.eclair(m, o.p + Vector3(randf_range(-2, 2), 16.0, randf_range(-2, 2)), o.p + Vector3(randf_range(-1, 1), 0.5, randf_range(-1, 1)), Color(0.5, 0.88, 1.0), 0.16, 0.35)
		Vfx.flash(m, o.p + Vector3.UP * 2.0, Color(0.6, 0.9, 1.0), 14.0, R * 2.5, 0.4)
		Distorsion.choc(m, o.p, R * 0.6, 0.7)
		m.sorts.souffle(o.p + Vector3.UP * 0.6, R * 0.62, 13.0 * sqrt(p), 62.0 * p, true, 0.6, true)
		_partir(x, 0.25)


# ---------------------------------------------------------------- Arrêt du temps : les coups donnés dedans tombent tous à la fin

static func arret(m: Magie, r: Dictionary, point: Vector3, k: float) -> void:
	var p := _p(r, k)
	var R := 6.0 * float(r.zone)
	var t := 3.2 * float(r.duree)
	var col: Color = r.couleur
	var c := chose(m, point, t)
	var o := _ici(m, point)
	var bulle := piece(c, _boule_lisse(), Vfx.mat_lumiere(col, 0.13), Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.1)
	bulle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(bulle.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	bulle.create_tween().tween_property(bulle, "scale", Vector3.ONE * R * 2.0, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	m.cercle_runes(point, R, col, t)
	var clair := Vfx.mat_lumiere(Color(0.85, 0.95, 1.0))
	var cadran := Node3D.new()                  # un cadran couché au sol : douze traits et deux aiguilles
	cadran.position.y = 0.25
	c.add_child(cadran)
	for i in 12:
		var a := i * TAU / 12.0
		piece(cadran, boite(Vector3(0.16, 0.05, 0.9 if i % 3 == 0 else 0.45)), clair, Vector3(sin(a), 0, cos(a)) * R * 0.82, Vector3(0, a, 0))
	var aiguilles: Array[Node3D] = []
	for i in 2:
		var g := Node3D.new()
		cadran.add_child(g)
		piece(g, boite(Vector3(0.16 + 0.1 * i, 0.06, R * (0.72 - 0.24 * i))), clair, Vector3(0, 0.03 * i, R * (0.36 - 0.12 * i)))
		aiguilles.append(g)
	_bruit(m, "sonnette", point, 0.5, 4.0)
	_bruit(m, "incante", point, 0.5, 2.0)
	var pris := {}
	c.vivre = func(_x: Chose, dt: float, u: float) -> void:
		var frein := 1.0 - smoothstep(0.0, 0.5, u) + smoothstep(t - 0.5, t, u) * 2.0
		aiguilles[0].rotation.y -= dt * 22.0 * frein
		aiguilles[1].rotation.y -= dt * 3.0 * frein
		if Engine.get_physics_frames() % 8 == 0:
			for e in _ennemis(m, o.p, R):
				(e as Cible).geler(0.3)
				if not pris.has(e):
					var suivi := func(_c: Cible, d: float) -> void: pris[e] = float(pris.get(e, 0.0)) + d
					pris[e] = 0.0
					(e as Cible).touche.connect(suivi)
					e.set_meta("temps_%d" % c.get_instance_id(), suivi)
		if u > 0.5 and Engine.get_physics_frames() % 30 == 0:
			_bruit(m, "metal", o.p, 2.4, -8.0)
	c.fin = func(x: Chose) -> void:
		_bruit(m, "cristal", o.p, 0.5, 8.0)
		_bruit(m, "boum", o.p, 1.4, 2.0)
		m.eclats_visuels(o.p + Vector3.UP * 2.0, col, 30, R * 1.4)
		Distorsion.choc(m, o.p, R, 0.7)
		for e in pris:
			if not is_instance_valid(e):
				continue
			var cle := "temps_%d" % x.get_instance_id()
			if e.has_meta(cle):
				(e as Cible).touche.disconnect(e.get_meta(cle))
				e.remove_meta(cle)
			if not (e as Cible).mort:
				var d: float = minf(float(pris[e]) * 0.6, 160.0 * p) + 26.0 * p
				m.etoile((e as Cible).milieu(), Color(0.85, 0.95, 1.0), 2.2, 0.3)
				_frapper(m, e, d, ((e as Node3D).global_position - o.p).slide(Vector3.UP).normalized() * 6.0 + Vector3.UP * 3.0)
		x.queue_free()


static func _boule_lisse() -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = 32
	s.rings = 16
	return s


# ---------------------------------------------------------------- Feu d'artifice

static func artifice(m: Magie, r: Dictionary, point: Vector3, k: float) -> void:
	var p := _p(r, k)
	var n: int = 6 + 3 * int(r.nombre)
	var R := 5.0 * float(r.zone)
	var o: Vector3 = m.lanceur.global_position if m.lanceur else point
	var a_suivre := m.ancre(point)
	var de_la := m.marque(o)
	for i in n:
		_apres(m, 0.1 * i, func() -> void:
			var dernier := i == n - 1
			var teinte := Color.from_hsv(fmod(0.02 + i * 0.13, 1.0), 0.75, 1.0)
			var but := a_suivre.p + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * R * 0.75
			var proche := m.sorts._plus_proche(a_suivre.p + Vector3.UP, R * 1.4, {})
			if proche and i % 2 == 0:
				but = proche.global_position
			var haut := but + Vector3.UP * (2.6 if not dernier else 4.0)
			var ecart := but - a_suivre.p
			var de := m.depuis(de_la, o) + Vector3(randf_range(-0.8, 0.8), 1.4, randf_range(-0.8, 0.8))
			var c := chose(m, de, 0.75)
			piece(c, boite(Vector3(0.12, 0.12, 0.5)), matiere(teinte, 0.5, 1.5))
			m.trainee(c, Color(1.0, 0.8, 0.4), 0.16, 34, 0.35)
			_bruit(m, "saut", de, 1.8 + randf() * 0.4, 2.0)
			var vrille := randf() * TAU
			var ici := m.marque(de)
			var monte := haut - but
			c.vivre = func(x: Chose, _dt: float, t: float) -> void:
				var u := clampf(t / 0.75, 0.0, 1.0)
				var q := (ici.global_position if is_instance_valid(ici) else de).lerp(a_suivre.p + ecart + monte, u) + Vector3.UP * sin(u * PI) * 7.0 + Vector3(cos(vrille + t * 16.0), sin(vrille + t * 16.0), 0) * 0.4 * (1.0 - u)
				if q.distance_to(x.global_position) > 0.01:
					x.look_at_from_position(q, q * 2.0 - x.global_position, Vector3.UP if absf((q - x.global_position).normalized().y) < 0.97 else Vector3.FORWARD)
			c.fin = func(x: Chose) -> void:
				but = a_suivre.p + ecart
				haut = but + monte
				_bruit(m, "impact", haut, 1.5 if not dernier else 0.8, 3.0)
				_bruit(m, "crisse", haut, 2.0, -6.0)
				_gerbe_artifice(m, haut, teinte, 1.0 if not dernier else 1.9)
				Vfx.flash(m, haut, teinte, 6.0, 14.0, 0.35)
				m.sorts.souffle(but + Vector3.UP * 0.6, 3.0 * float(r.zone) * (1.0 if not dernier else 1.7), 6.0, (11.0 if not dernier else 36.0) * p, dernier, 0.6, true)
				x.queue_free())


## Une boule d'étincelles qui retombent, comme au quatorze juillet
static func _gerbe_artifice(m: Magie, p: Vector3, c: Color, taille: float) -> void:
	for x in [[c, 46], [c.lerp(Color.WHITE, 0.6), 18]]:
		var g := Vfx.gerbe(m, p, "etincelles", x[1], 1.5 * taille, x[0])
		if g:
			g.lifetime = maxf(g.lifetime, 0.8)
	m.eclats_visuels(p, c, 14, 4.2 * taille)
	Vfx.onde(m, p, c, 2.6 * taille, 0.3, Vector3(randf_range(-1, 1), randf_range(-1, 1), 1).normalized())


# ---------------------------------------------------------------- Geysers

static func geysers(m: Magie, r: Dictionary, point: Vector3, k: float) -> void:
	var p := _p(r, k)
	var o: Vector3 = m.lanceur.global_position if m.lanceur else point
	var e := (point - o).slide(Vector3.UP)
	var d := e.normalized() if e.length() > 0.5 else Vector3.FORWARD
	var n: int = 4 + 2 * int(r.nombre)
	var pas := clampf(e.length() * 1.25 / n, 2.0, 5.0)
	var ici := m.marque(o)
	var but := m.marque(point)
	var pile := clampi(roundi(e.length() / pas) - 1, 0, n - 1)      # celui-là jaillit exactement où l'on vise
	for i in n:
		_apres(m, 0.12 + 0.13 * i, func() -> void:
			var la := m.depuis(ici, o + d * pas * (i + 1))
			var q := m.sol_pres(la, la.y + e.y * minf(pas * (i + 1) / maxf(e.length(), 1.0), 1.0))
			if i == pile:
				q = m.depuis(but, point)
			var pres := m.sorts._plus_proche(q + Vector3.UP, 3.6, {})     # il jaillit sous les pieds
			if pres and not pres is Boss:
				q = m.sol_pres(pres.global_position, pres.global_position.y)
			jet(m, q, 1.15 * float(r.zone), 7.0)
			for x in _ennemis(m, q + Vector3.UP, 2.3 * float(r.zone)):
				_frapper(m, x, 21.0 * p, Vector3.UP * 5.0)
				if is_instance_valid(x) and not (x as Cible).mort:
					(x as Cible).envoler(0.85, 4.2))


## Une colonne d'eau bouillante et de vapeur
static func jet(m: Node3D, q: Vector3, R: float, haut: float) -> void:
	var c := chose(m, q, 1.0)
	var eau := Vfx.mat_lumiere(Color(0.62, 0.86, 1.0), 0.55)
	eau.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	var cols: Array[MeshInstance3D] = []
	for i in 3:
		var cy := CylinderMesh.new()
		cy.top_radius = 0.75 - 0.2 * i
		cy.bottom_radius = 0.42 - 0.1 * i
		cy.height = 1.0
		cy.radial_segments = 9
		cols.append(piece(c, cy, eau if i < 2 else Vfx.mat_lumiere(Color(0.95, 0.98, 1.0), 0.8), Vector3.ZERO, Vector3(0, i, 0), Vector3(R, 0.1, R)))
		cols[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Bruits.jouer(m, "eau", q, 0.9, 5.0)
	Vfx.gerbe(m, q + Vector3.UP * 0.3, "glace", 26, R * 0.6, Color(0.95, 0.98, 1.0))
	Vfx.gerbe(m, q + Vector3.UP * haut * 0.8, "glace", 34, R * 0.9, Color(0.85, 0.95, 1.0))
	c.vivre = func(_x: Chose, dt: float, t: float) -> void:
		var h := haut * smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.55, 1.0, t))
		for i in 3:
			cols[i].scale = Vector3(R * (1.0 + 0.12 * sin(t * 40.0 + i)), maxf(h * (1.0 - 0.08 * i), 0.02), R)
			cols[i].position.y = cols[i].scale.y * 0.5
			cols[i].rotation.y += dt * 9.0
	c.fin = func(x: Chose) -> void: x.queue_free()


# ---------------------------------------------------------------- Bulles

## Enferme une créature dans une bulle, qui monte doucement, puis éclate
static func bulle(m: Node3D, c: Cible, t: float, col := Color(0.6, 0.95, 0.9)) -> void:
	c.envoler(t, 2.8)
	var b := chose(m, c.milieu(), t)
	var taille := 1.3
	if c is Monstre:
		taille = clampf(((c as Monstre)._rayon() + 0.7) * 1.5, 1.2, 5.0)
	var s := piece(b, _boule_lisse(), _savon(col), Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.2)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.create_tween().tween_property(s, "scale", Vector3.ONE * taille * 2.0, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
	b.vivre = func(x: Chose, _dt: float, u: float) -> void:
		if not is_instance_valid(c) or c.mort or c.envol <= 0.0 and u > 0.2:
			x.finir()
			return
		x.global_position = c.milieu()
		s.rotation = Vector3(sin(u * 2.0), u, 0) * 0.4
	b.fin = func(x: Chose) -> void:
		Bruits.jouer(m, "bloup", x.global_position, 1.6, 4.0)
		Vfx.gerbe(m, x.global_position, "magie", 20, taille * 0.5, col)
		x.queue_free()


static func _savon(col: Color) -> ShaderMaterial:
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/bulle.gdshader")
	s.set_shader_parameter("teinte", col)
	return s


static func bulles(m: Magie, r: Dictionary, depart: Vector3, k: float) -> void:
	var p := _p(r, k)
	var n: int = 4 + 2 * int(r.nombre)
	var avant: Vector3 = m.lanceur.avant_monde() if m.lanceur and m.lanceur.has_method("avant_monde") else Vector3.FORWARD
	var prises := {}
	for i in n:
		_apres(m, 0.07 * i, func() -> void:
			var c := chose(m, depart + avant * 0.6, 5.0 * float(r.duree))
			var s := piece(c, _boule_lisse(), _savon(r.couleur), Vector3.ZERO, Vector3.ZERO, Vector3.ONE * randf_range(0.7, 1.15) * float(r.zone))
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_bruit(m, "bloup", depart, 1.2 + 0.08 * i, 0.0)
			var e := {"v": (avant.rotated(Vector3.UP, (i - (n - 1) * 0.5) * 0.32) * 7.0 + Vector3.UP * randf_range(0.5, 2.0)) * float(r.vitesse)}
			c.vivre = func(x: Chose, dt: float, t: float) -> void:
				var but := m.sorts._plus_proche(x.global_position, 16.0, prises)
				if but and t > 0.3:
					e.v = (e.v as Vector3).lerp((but.milieu() - x.global_position).normalized() * 8.0 * float(r.vitesse), 1.0 - exp(-dt * 2.8))
				elif t > 0.6:
					e.v = (e.v as Vector3).lerp(Vector3(sin(t * 2.0 + i), 0.5, cos(t * 1.7 + i)), 1.0 - exp(-dt * 1.5))
				x.global_position += (e.v as Vector3) * dt
				s.scale.y = s.scale.x * (1.0 + 0.08 * sin(t * 9.0 + i))
				if but and but.point_proche(x.global_position).distance_to(x.global_position) < 1.3 + s.scale.x * 0.5:
					prises[but.get_instance_id()] = true
					var tenue := 2.6 * float(r.duree)
					bulle(m, but, tenue, r.couleur)
					_frapper(m, but, 8.0 * p, Vector3.ZERO)
					_apres(m, tenue, func() -> void:
						prises.erase(but.get_instance_id() if is_instance_valid(but) else 0)
						if is_instance_valid(but) and not but.mort:
							m.sorts.souffle(but.milieu(), 2.6 * float(r.zone), 7.0, 26.0 * p, false, 0.5, true))
					x.queue_free()
			c.fin = func(x: Chose) -> void:
				_bruit(m, "bloup", x.global_position, 1.9)
				Vfx.gerbe(m, x.global_position, "magie", 8, 0.4, r.couleur)
				x.queue_free())
