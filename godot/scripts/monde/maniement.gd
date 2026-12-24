class_name Maniement
extends Node3D
## Les armes en action : les coups de chaque genre (lame, masse, poings, tir, obus, arc) et les sept techniques.
## Une arme est la fiche rendue par Armes.compiler. Chez un ami en ligne (combat nul, sorts « fantômes »), les mêmes
## fonctions rejouent la technique sans blesser personne.

var heros: Heros
var sorts: Sorts
var magie: Magie
var combat: Combat
var _main := 0                          # les revolvers tirent l'un après l'autre
var _file: Array = []                   # [instant, action] : la suite d'une technique
var _t := 0.0


func preparer(h: Heros, s: Sorts, m: Magie, c: Combat = null) -> void:
	heros = h
	sorts = s
	magie = m
	combat = c


func _physics_process(dt: float) -> void:
	_t += dt
	while not _file.is_empty() and _file[0][0] <= _t:
		var a: Callable = _file.pop_front()[1]
		if a.is_valid() and is_instance_valid(heros) and heros.is_inside_tree():
			a.call()


func _dans(delai: float, a: Callable) -> void:
	var quand := _t + delai
	var i := _file.size()
	while i > 0 and _file[i - 1][0] > quand:
		i -= 1
	_file.insert(i, [quand, a])


# ================================================================ toucher

## Un coup porté : critique, vie volée, étourdissement
func _un_coup(c: Cible, f: Dictionary, deg: float, impulsion: Vector3, p: Vector3) -> void:
	if randf() < float(f.critique):
		deg *= 2.0
		magie.etoile(p, Color(1.0, 0.95, 0.6), 2.0, 0.22)
	sorts.toucher(c, deg, impulsion * float(f.poids), p)
	if combat:
		if f.siphon > 0.0:
			combat.soigner(deg * float(f.siphon))
		if f.pieces.contrepoids > 0:
			etourdir(c, 0.25 * f.pieces.contrepoids)


func etourdir(c: Cible, t: float) -> void:
	if combat and Reseau.dirige(c):
		combat.talents._sonner(c, t)


## L'éclat du noyau : l'élément de l'arme explose là ; sans élément, une simple onde de choc
func eclat(f: Dictionary, p: Vector3, R: float, deg: float, force := 7.0) -> void:
	var tot := 0.0
	if f.element == "":
		Vfx.onde(sorts, p + Vector3.UP * 0.25, f.couleur, R * 1.3, 0.32)
		Vfx.gerbe(sorts, p + Vector3.UP * 0.3, "etincelles", 24, R * 0.4)
		tot = sorts.souffle(p, R, force * float(f.poids), deg, false, 0.45, true)
	else:
		tot = magie._element(f.element, p, R, force * float(f.poids), deg, true)
		if magie.ecoute.is_valid():
			magie.ecoute.call(p, [f.element])
	if combat and tot > 0.0:
		combat.soigner(tot * (float(f.siphon) + (0.12 if f.element == "sang" else 0.0)))


func _devant(portee: float, angle := 1.0) -> Array:
	var o := heros.global_position + heros.grav.y * 0.9
	var av := heros.avant_monde()
	return sorts.dans_sphere(o + av * portee * 0.55, portee * 0.75).filter(func(c: Object) -> bool:
		return c is Cible and not (c as Cible).mort and ((c as Cible).point_proche(o) - o).normalized().dot(av) > cos(angle * 1.6))


func _vise(point: Vector3, collider: Object = null) -> Cible:
	return magie.viser(heros.bout_arme(), point, collider)


# ================================================================ coups simples

## i : place dans l'enchaînement (le 3e est le plus fort)
func frapper(f: Dictionary, i: int, deg: float, point: Vector3, duree: float) -> void:
	match f.genre:
		"tir":
			_main = 1 - _main if f.famille == "hors_la_loi" else 0
			heros.coup(-1, duree)
			_balle(f, deg, point, 0.011)
		"obus":
			heros.coup(-1, duree)
			_obus(f, deg, point)
		"arc":
			heros.coup(-1, duree)
			_dans(duree * 0.35, _fleche.bind(f, deg, point, true))
		_:
			heros.coup(i, duree)
			Bruits.jouer(heros, "lame", heros.global_position + Vector3.UP, (0.75 if i == 2 else 1.0) * (0.7 if f.genre == "masse" else 1.0))
			_dans(duree * 0.4, _porter.bind(f, i, deg, point))


## Le coup de mêlée arrive
func _porter(f: Dictionary, i: int, deg: float, point: Vector3) -> void:
	var fort := i == 2
	deg *= 1.7 if fort else 1.0
	var av := heros.avant_monde()
	var o := heros.global_position + heros.grav.y * 0.9
	var n := 0
	for c in _devant(f.portee, 2.0 if fort else 1.0):
		var p := (c as Cible).point_proche(o + av * float(f.portee) * 0.5) if c is Boss else (c as Node3D).global_position + Vector3.UP * 0.6
		_un_coup(c, f, deg, (av + Vector3.UP * 0.3) * (9.0 if fort else 5.0), p)
		magie.etoile(p, (f.couleur as Color).lerp(Color(1, 0.85, 0.5), 0.4), 1.5 if fort else 0.9, 0.2)
		if f.famille == "policier" and fort:
			etourdir(c, 0.7)
		n += 1
	for e in get_tree().get_nodes_in_group("ecailles_plantees") if combat else []:      # les écailles d'un dragon géant
		var ec := ((e as Node3D).global_position - heros.global_position).slide(Vector3.UP)
		if ec.length() < float(f.portee) + 2.6 and ec.normalized().dot(av) > 0.2:
			(e.get_meta("renvoi") as Callable).call()
			n += 1
	if n > 0:
		Bruits.jouer(heros, "touche", o + av, 0.75 if fort else 1.0)
		heros.secouer(0.3 if fort else 0.15)
		if combat:
			combat.a_touche(f, fort)
	if fort:
		if f.element != "" or f.famille == "batisseur" or int(f.maitrise) >= 3:
			eclat(f, sorts.sol(o + av * float(f.portee) * 0.7), 2.3 * float(f.zone), deg * 0.35)
	if f.famille == "samourai" or Arene.porte_loin() > 1.0:      # le katana tranche l'air à chaque coup ; face à un géant hors d'atteinte, toutes les armes
		_lancer_croissant(f, deg * 0.4, point, [0.45, -0.45, 0.0][i], 11.0, 0.62)


## Une balle : elle touche tout de suite, un trait de lumière la montre
func _balle(f: Dictionary, deg: float, point: Vector3, ecart: float, large := 0.035) -> void:
	var o := heros.bout_arme(_main)
	# la balle part de la poitrine et le trait du canon : à bout portant, le canon est déjà derrière la bête
	var de := heros.global_position + heros.grav.y * 1.15
	var d := ((point - de).normalized() + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * ecart).normalized()
	var fin := de + d * float(f.portee) * Arene.porte_loin()
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, fin, 1 | 4 | 8))
	var c: Cible = Cible.de(h.collider) if not h.is_empty() else null
	if Arene.dedans:                         # debout en plein sur un verrou de dragon, le tir partirait de l'intérieur
		var v := sorts._plus_proche(de, 0.3, {})
		if v is EcailleGeant:
			c = v
			h = {"position": v.point_proche(de), "collider": v, "normal": Vector3.UP}
	if not h.is_empty():
		fin = h.position
	magie.faisceau(o, fin, large, f.couleur, 0.09, 3.0)
	Vfx.gerbe(sorts, o, "etincelles", 4, 0.25)
	Vfx.flash(sorts, o, f.couleur, 2.0, 4.0, 0.07)
	Bruits.jouer(heros, "laser" if f.famille == "scientifique" else "impact", o, 1.5 if f.famille == "scientifique" else 2.2, -7.0)
	if h.is_empty():
		return
	Vfx.gerbe(sorts, fin, "etincelles", 6, 0.35)
	if c and not c.mort:
		_un_coup(c, f, deg, d * 2.5, fin)
		if combat:
			combat.a_touche(f, false)
		if f.element != "" and randf() < 0.12 * float(f.duree) / 0.16:
			eclat(f, fin, 1.6 * float(f.zone), deg * 0.6)
	elif h.collider is RigidBody3D:
		(h.collider as RigidBody3D).apply_central_impulse(d * 2.0)


func _fusee(f: Dictionary, depart: Vector3, dir: Vector3, vitesse: float, but: Cible, fin: Callable) -> Sorts.Projectile:
	var p := sorts._projectile(depart, dir * vitesse, 0.11, f.couleur, 0.0, fin)
	p.but = but
	p.virage = 4.5
	p.vie = 2.4
	return p


func _obus(f: Dictionary, deg: float, point: Vector3) -> void:
	var o := heros.bout_arme()
	Vfx.gerbe(sorts, o, "fumee", 6, 0.35)
	Bruits.jouer(heros, "tir", o, 0.8, 2.0)
	heros.secouer(0.12)
	_fusee(f, o, (point - o).normalized(), 34.0, null, func(p: Vector3) -> void:
		Bruits.jouer(heros, "impact", p, 1.0, 2.0)
		if f.element == "":
			Vfx.boule(sorts, p, Color(1.0, 0.5, 0.12), 1.3, 0.3)
			Vfx.gerbe(sorts, p, "fumee", 8, 0.7)
		eclat(f, p, 2.7 * float(f.zone), deg)
		if combat:
			combat.a_touche(f, false))


func _fleche(f: Dictionary, deg: float, point: Vector3, son := false, depart := Vector3.INF) -> void:
	var o := heros.bout_arme() if depart == Vector3.INF else depart
	if son:
		Bruits.jouer(heros, "lame", o, 1.7, 2.0)
	var d := (point - o).normalized()
	var p := Sorts.Projectile.new()
	p.vitesse = d * 62.0
	p.vie = 1.2
	p.but = _vise(point) if depart == Vector3.INF else null
	p.virage = 1.6
	p.exclu = [heros.get_rid()]
	p.sur_impact = func(q: Vector3) -> void:
		var c := sorts._plus_proche(q, 1.0, {})
		Vfx.gerbe(sorts, q, "etincelles", 8, 0.4)
		if c:
			_un_coup(c, f, deg, d * 6.0, q)
			Bruits.jouer(heros, "touche", q, 1.2)
			if combat:
				combat.a_touche(f, false)
		if f.element != "":
			eclat(f, q, 1.5 * float(f.zone), deg * 0.25)
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.05, 0.05, 0.95)
	m.mesh = b
	var col: Color = f.couleur
	m.material_override = Vfx.mat_lumiere(Color(col.r * 2.0, col.g * 2.0, col.b * 2.0))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(m)
	sorts.add_child(p)
	p.global_position = o
	p.look_at(o + d, Vector3.UP if absf(d.y) < 0.99 else Vector3.FORWARD)
	magie.trainee(p, col, 0.12, 18, 0.22)


# ================================================================ les techniques

const DUREES := {"croissant": 0.62, "tourbillon": 0.95, "salve": 0.85, "percee": 0.55, "seisme": 0.8, "titan": 1.05, "vague": 1.15}


## Lance la technique de l'arme. deg : dégâts d'un coup simple ; la force de la technique est dans la fiche.
func technique(f: Dictionary, deg: float, point: Vector3) -> void:
	var total := deg * float(f.force_art)
	heros.regarder(point)
	heros.art(f.art, DUREES[f.art], f.genre)
	call("_art_" + f.art, f, total, point)
	if _croissant_genre(f) and AU_LOIN.has(f.art) and _geant_loin():
		_vers_le_geant(f, total * 0.75, point)


## Techniques de mêlée qui, face à un géant hors d'atteinte, partent aussi vers lui : [nombre, taille, décalage]
const AU_LOIN := {"seisme": [4, 1.5, 0.45], "tourbillon": [5, 1.2, 0.2], "percee": [1, 2.6, 0.2], "salve": [7, 0.8, 0.1], "vague": [3, 2.4, 0.3]}


## Un dragon géant file trop loin pour une lame
func _geant_loin() -> bool:
	if Arene.porte_loin() <= 1.0 or not Arene.dedans.boss is BossGeant:
		return false
	var b := Arene.dedans.boss as BossGeant
	return not is_instance_valid(b.museau) and b.point_proche(heros.global_position).distance_to(heros.global_position) > 14.0


## Le séisme arrache des blocs au sol et les jette ; les autres lancent des lames d'air
func _vers_le_geant(f: Dictionary, deg: float, point: Vector3) -> void:
	var r: Array = AU_LOIN[f.art]
	var n: int = r[0] + (int(f.nombre) if r[0] > 1 else 0)
	for i in n:
		_dans(float(r[2]) + 0.6 * i / n, func() -> void:
			_lancer_croissant(f, deg / n, point, [0.0, 0.8, -0.8, 1.5][i % 4], 30.0, float(r[1]) * float(f.zone), f.art == "seisme"))


func _croissant_genre(f: Dictionary) -> bool:
	return f.genre in ["lame", "masse", "poings"]


## Lame d'air : une posture, un éclair d'acier, et des croissants qui traversent tout
func _art_croissant(f: Dictionary, deg: float, point: Vector3) -> void:
	var n: int = 1 + int(f.nombre) + int(f.famille == "samourai")
	_dans(0.26, func() -> void:
		Vfx.flash(sorts, heros.bout_arme(), f.couleur, 6.0, 9.0, 0.2)
		Bruits.jouer(heros, "lame", heros.global_position + Vector3.UP, 0.6, 8.0)
		heros.secouer(0.25))
	for i in n:
		_dans(0.28 + i * 0.12, _lancer_croissant.bind(f, deg / n * (1.0 + 0.12 * (n - 1)), point, [0.12, 0.75, -0.75, 1.5, 0.35][i % 5], 30.0, 1.55 * float(f.zone)))


func _lancer_croissant(f: Dictionary, deg: float, point: Vector3, roulis: float, portee: float, taille: float, bloc := false) -> void:
	var c := Bloc.new() if bloc else Croissant.new()
	c.m = self
	c.f = f
	c.deg = deg
	c.elan = Arene.porte_loin()
	if c.elan > 1.0 and Arene.dedans.boss is BossGeant:
		c.proie = Arene.dedans.boss
	c.reste = portee if c.elan <= 1.0 else maxf(portee * c.elan, 150.0)
	c.taille = taille
	c.roulis = roulis
	var o := heros.global_position + heros.grav.y * 1.05 + heros.avant_monde() * 0.7
	c.dir = (point - o).normalized()
	add_child(c)
	c.top_level = true
	c.global_position = o
	c.partir()


## Tourbillon : le héros tourne, tout ce qui est près est haché, et le dernier tour libère le noyau
func _art_tourbillon(f: Dictionary, deg: float, _point: Vector3) -> void:
	var n: int = 5 + 2 * int(f.nombre)
	var R: float = (3.3 if _croissant_genre(f) else 4.2) * float(f.zone) * (1.0 + 0.04 * int(f.forme))
	for i in n:
		_dans(0.12 + 0.78 * i / n, func() -> void:
			var o := heros.global_position + heros.grav.y * 0.9
			heros.cercle_arme(R, f.couleur)
			if f.element == "feu":
				for k in 3:
					Vfx.gerbe(sorts, o + Vector3.UP.cross(heros.avant_monde()).rotated(Vector3.UP, k * TAU / 3.0 + i) * R * 0.8, "feu", 14, 0.7, f.couleur)
			if not _croissant_genre(f):
				for k in 5:
					magie.faisceau(o, o + Vector3.FORWARD.rotated(Vector3.UP, i * 0.5 + k * TAU / 5.0) * R * 1.6, 0.04, f.couleur, 0.1, 3.0)
			var tot := sorts.souffle(o, R, 3.0 * float(f.poids), deg * 0.72 / n * 1.6, false, 0.35, true)
			if combat and tot > 0.0:
				combat.soigner(tot * float(f.siphon))
				combat.arene.hitstop(0.02)
			Bruits.jouer(heros, "lame", o, 1.0 + i * 0.06, 2.0))
	_dans(0.92, func() -> void: eclat(f, sorts.sol(heros.global_position + Vector3.UP), R * 1.15, deg * 0.45, 10.0))


## Salve : une pluie de coups, de balles, de flèches ou de fusées sur la même cible
func _art_salve(f: Dictionary, deg: float, point: Vector3) -> void:
	var n: int = 7 + 3 * int(f.nombre)
	var but := _vise(point)
	var proie := [but]                       # dans un tableau : la bête peut disparaître pendant la salve
	var ou := func() -> Vector3: return (proie[0].milieu() if not proie[0] is Boss else proie[0].point_proche(point)) if is_instance_valid(proie[0]) and not proie[0].mort else point
	match f.genre:
		"tir":
			for i in n + 4:
				_dans(0.06 + 0.7 * i / (n + 4), func() -> void:
					_main = i % 2 if f.famille == "hors_la_loi" else 0
					heros.coup(-1, 0.12)
					heros.regarder(ou.call())
					_balle(f, deg / (n + 4), ou.call(), 0.02, 0.06))
		"obus":
			for i in n:
				_dans(0.08 + 0.09 * i, func() -> void:
					heros.coup(-1, 0.14)
					var o := heros.bout_arme()
					var d := ((ou.call() as Vector3) - o).normalized()
					d = (d + Vector3.UP * 0.7 + d.cross(Vector3.UP) * randf_range(-0.8, 0.8)).normalized()
					Bruits.jouer(heros, "tir", o, 1.2)
					var fu := _fusee(f, o, d, 24.0, proie[0] if is_instance_valid(proie[0]) else null, func(p: Vector3) -> void: eclat(f, p, 2.0 * float(f.zone), deg / n))
					fu.virage = 11.0)
		"arc":
			for i in n + 3:                    # elles montent, puis retombent en pluie
				_dans(0.3 + 0.06 * i, func() -> void:
					var c: Vector3 = ou.call() + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * (0.4 if i % 2 == 0 else 1.8)
					_fleche(f, deg / (n + 1), c, i % 3 == 0, c + Vector3(randf_range(-2, 2), 15, randf_range(-2, 2))))
		_:
			# il bondit au contact, puis frappe si vite qu'on ne voit plus ses mains
			if but and combat:
				_au_contact(ou.call(), 9.0)
			for i in n:
				_dans(0.08 + 0.66 * i / n, func() -> void:
					var dernier := i == n - 1
					heros.regarder(ou.call())
					heros.coup(2 if dernier else i % 2, 0.2 if dernier else 0.12)
					var av := heros.avant_monde()
					var o := heros.global_position + heros.grav.y * randf_range(0.7, 1.5) + av * randf_range(0.9, float(f.portee))
					Vfx.onde(sorts, o, f.couleur, 0.9, 0.14, av)
					for c in _devant(float(f.portee) * 1.15):
						_un_coup(c, f, deg * 0.8 / n, av * (1.0 if not dernier else 9.0) + Vector3.UP, (c as Cible).point_proche(o))
						if combat:
							combat.arene.hitstop(0.015)
					Bruits.jouer(heros, "touche" if i % 2 == 0 else "lame", o, 0.9 + i * 0.05)
					if dernier:
						eclat(f, o, 2.4 * float(f.zone), deg * 0.3, 9.0))


## Rejoint sa cible d'un trait, sans traverser les murs
func _au_contact(vise: Vector3, portee: float) -> void:
	var de := heros.global_position
	var e := (vise - de).slide(Vector3.UP)
	if e.length() < 1.6 or e.length() > portee:
		return
	_filer(vise - e.normalized() * 1.3)


func _filer(a: Vector3) -> float:
	var de := heros.global_position
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de + Vector3.UP * 0.9, Vector3(a.x, de.y + 0.9, a.z), 1))
	if not h.is_empty():
		a = (h.position as Vector3) - (a - de).slide(Vector3.UP).normalized() * 0.7
	a.y = de.y
	var s := magie.sol_pres(a, de.y)
	if absf(s.y - de.y) < 3.0:
		a.y = maxf(s.y + 0.05, de.y if not heros.au_sol else s.y + 0.05)
	heros.global_position = a
	heros.velocity = Vector3.ZERO
	return de.distance_to(a)


## Percée : il disparaît, il est déjà derrière ; l'entaille s'ouvre un battement plus tard
func _art_percee(f: Dictionary, deg: float, point: Vector3) -> void:
	if not _croissant_genre(f):
		_dans(0.2, func() -> void:             # à distance : un trait qui perce tout ce qu'il rencontre
			var o := heros.bout_arme()
			var d := (point - o).normalized()
			var fin := o + d * 46.0
			var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, fin, 1))
			if not h.is_empty():
				fin = h.position
			magie.faisceau(o, fin, 0.28 * float(f.zone), f.couleur, 0.4, 4.0)
			magie.faisceau(o, fin, 0.1, Color.WHITE, 0.25, 4.0)
			Vfx.flash(sorts, o, f.couleur, 9.0, 12.0, 0.25)
			Bruits.jouer(heros, "tonnerre", o, 1.5, 2.0)
			heros.secouer(0.45)
			for c in magie.le_long(o, fin, 0.9 * float(f.zone)):
				if c is Cible and not (c as Cible).mort:
					_un_coup(c, f, deg * 0.85, d * 9.0, (c as Cible).point_proche(o))
			eclat(f, fin, 2.4 * float(f.zone), deg * 0.3))
		return
	_dans(0.16, func() -> void:
		var de := heros.global_position
		var d := (point - de).slide(Vector3.UP).normalized()
		if combat:
			combat._invuln = maxf(combat._invuln, 0.55)
			_filer(de + d * minf(9.5 * float(f.zone), 16.0))
		var a := heros.global_position if combat else de + d * 9.0
		var y := heros.grav.y * 1.0
		for k in 3 + int(f.nombre):
			var e := Vector3(randf_range(-0.5, 0.5), randf_range(-0.6, 0.6), randf_range(-0.5, 0.5))
			magie.faisceau(de + y + e, a + y - e, 0.05, f.couleur if k > 0 else Color.WHITE, 0.32, 3.5)
		Bruits.jouer(heros, "dash", a, 1.4, 4.0)
		_dans(0.14, func() -> void:
			Bruits.jouer(heros, "lame", a, 0.6, 8.0)
			var n := 0
			for c in magie.le_long(de + y, a + y, 1.7 * float(f.zone)):
				if c is Cible and not (c as Cible).mort:
					var p := (c as Cible).point_proche(de.lerp(a, 0.5) + y)
					_un_coup(c, f, deg * 0.9, Vector3.UP * 4.0 + d * 2.0, p)
					for k in 2:
						var t := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized() * 1.5
						magie.faisceau(p - t, p + t, 0.05, f.couleur, 0.2, 4.0)
					n += 1
			if f.element != "":
				eclat(f, sorts.sol(de.lerp(a, 0.6) + Vector3.UP), 2.8 * float(f.zone), deg * 0.3)
			if n > 0:
				heros.secouer(0.35)
				if combat:
					combat.arene.hitstop(0.09)))


## Séisme : le sol se fend en avançant
func _art_seisme(f: Dictionary, deg: float, point: Vector3) -> void:
	var n: int = 6 + 2 * int(f.nombre)
	_dans(0.42, func() -> void:
		var de := heros.global_position
		var d := (point - de).slide(Vector3.UP).normalized()
		heros.secouer(0.6)
		Bruits.jouer(heros, "boum", de, 1.3, 2.0)
		Distorsion.choc(sorts, de + d * 1.5, 4.0, 0.45)
		var deja := {}
		for i in n:
			_dans(0.055 * i, func() -> void:
				var q := magie.sol_pres(de + d * (1.6 + 1.65 * i * float(f.zone)), de.y)
				var R := (1.9 + 0.1 * i) * float(f.zone)
				Danger.piques(sorts, q, R, (f.couleur as Color).lerp(Color(0.42, 0.34, 0.28), 0.45), 6, 1.5 + 0.12 * i, 0.55)
				Vfx.gerbe(sorts, q + Vector3.UP * 0.2, "poussiere", 10, 1.0)
				Bruits.jouer(heros, "choc", q, 0.8 + 0.04 * i)
				for c in sorts.dans_sphere(q + Vector3.UP * 0.5, R):
					if c is Cible and not (c as Cible).mort and not deja.has(c):
						deja[c] = true
						_un_coup(c, f, deg * 0.8, Vector3.UP * 7.0 + d * 3.0, (c as Cible).point_proche(q))
						etourdir(c, 0.9)
				if i == n - 1:
					eclat(f, q, 3.0 * float(f.zone), deg * 0.35, 9.0)))


## Titan : l'arme, grande comme une tour, tombe du ciel là où l'on vise
func _art_titan(f: Dictionary, deg: float, point: Vector3) -> void:
	var but := _vise(point)
	var o := heros.global_position
	var e := (point - o).slide(Vector3.UP)
	var p := o + e.limit_length(32.0)
	if is_instance_valid(but):
		p = but.global_position
	p = magie.sol_pres(p + Vector3.UP, maxf(p.y, o.y - 4.0) if not is_instance_valid(but) else p.y)
	var R := 4.6 * float(f.zone)
	magie.cercle_runes(p, R, f.couleur, 1.0)
	var geant := Node3D.new()
	add_child(geant)
	geant.top_level = true
	var paire := ModeleArme.faire(f.famille, f.forme, f.coeur, f.legende)
	var arme: Node3D = paire[0] if paire[0] else paire[1]
	if paire[0] and paire[1]:
		(paire[1] as Node3D).free()
	geant.add_child(arme)
	var tire: bool = not _croissant_genre(f)
	var col: Color = f.couleur
	var mat := Vfx.mat_lumiere(Color(col.r * 0.9, col.g * 0.9, col.b * 0.9), 0.0)
	for mi in arme.find_children("*", "MeshInstance3D", true, false):
		var voile := (mi as MeshInstance3D).duplicate() as MeshInstance3D      # un voile de lumière par-dessus l'acier
		voile.material_override = mat
		voile.scale = Vector3.ONE * 1.03
		mi.add_child(voile)
	# la pointe vers le bas : l'arme regarde +Z, le bâton +Y
	arme.basis = Basis(Vector3.RIGHT, PI if f.famille == "magicien" else PI * 0.5)
	var long: float = (ModeleArme.lame(f.famille, f.forme)[1] as Vector3).length()
	var k := 7.5 / maxf(long, 0.6) * (1.0 + 0.1 * int(f.nombre))
	geant.scale = Vector3.ONE * 0.1
	geant.global_position = p + Vector3.UP * 17.0
	geant.rotation.y = randf() * TAU
	var tw := geant.create_tween()
	tw.tween_property(geant, "scale", Vector3.ONE * k, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(geant, "rotation:y", geant.rotation.y + 2.5, 0.42)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.55, 0.2)
	if not tire:
		tw.tween_interval(0.02)
		tw.tween_property(geant, "global_position", p + Vector3.UP * (long * k * 0.72), 0.13).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_interval(0.75)
	else:
		tw.tween_interval(0.7)
	tw.tween_property(geant, "scale", Vector3(0.01, k * 1.4, 0.01), 0.22).set_ease(Tween.EASE_IN)
	tw.tween_callback(geant.queue_free)
	Bruits.jouer(heros, "incante", o, 1.2, 2.0)
	_dans(0.58, func() -> void:
		if tire:
			magie.faisceau(p + Vector3.UP * 15.0, p, R * 0.4, col, 0.5, 4.0)
			magie.faisceau(p + Vector3.UP * 15.0, p, R * 0.18, Color.WHITE, 0.35, 4.0)
		Bruits.jouer(heros, "boum", p, 0.9, 6.0)
		heros.secouer(0.85)
		Distorsion.choc(sorts, p, R * 1.2, 0.8)
		Vfx.flash(sorts, p + Vector3.UP * 2.0, col, 14.0, R * 4.0, 0.35)
		Vfx.gerbe(sorts, p + Vector3.UP * 0.3, "poussiere", 40, 2.2)
		Danger.piques(sorts, p, R * 0.95, Color(0.4, 0.35, 0.32), 11, 1.5, 0.8)
		if combat:
			combat.arene.hitstop(0.1)
		eclat(f, p, R, deg, 12.0))


## Grande vague : l'arme se charge, puis une déferlante haute comme une maison part devant
func _art_vague(f: Dictionary, deg: float, point: Vector3) -> void:
	heros.charger_arme(f.couleur, 0.62, f.element == "feu")
	Bruits.jouer(heros, "souffle_feu" if f.element == "feu" else "incante", heros.global_position, 1.3, 3.0)
	_dans(0.62, func() -> void:
		var o := heros.global_position
		var d := (point - o).slide(Vector3.UP).normalized()
		heros.secouer(0.75)
		Bruits.jouer(heros, "boum", o, 1.2, 5.0)
		Vfx.flash(sorts, o + d * 2.0 + Vector3.UP * 1.5, f.couleur, 14.0, 22.0, 0.4)
		Distorsion.choc(sorts, o + d * 2.0, 5.0, 0.6)
		if combat:
			heros.velocity -= d * 5.0
		for i in 1 + int(f.nombre):
			_dans(0.17 * i, func() -> void:
				var v := Deferlante.new()
				v.m = self
				v.f = f
				v.deg = deg * (0.85 if i == 0 else 0.3)
				v.dir = d
				v.large = (5.0 - i) * float(f.zone)
				v.haut = (3.4 - 0.5 * i) * (1.0 + 0.08 * int(f.forme))
				add_child(v)
				v.top_level = true
				v.global_position = o + d * 1.5
				v.partir()))


# ================================================================ ce qui part de l'arme

## Un croissant d'air : il file droit, traverse les ennemis, se brise sur les murs
class Croissant extends Node3D:
	var m: Maniement
	var f: Dictionary
	var deg := 10.0
	var dir := Vector3.FORWARD
	var reste := 26.0
	var elan := 1.0
	var proie: BossGeant                 # un géant qui file à deux cents mètres par seconde : elle s'infléchit vers lui
	var taille := 1.5
	var roulis := 0.0
	var _vus := {}
	var _mat: StandardMaterial3D
	var _t := 0.0

	func partir() -> void:
		global_basis = Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.98 else Vector3.FORWARD) * Basis(Vector3.BACK, roulis)
		var col: Color = f.couleur
		for c in 2:                          # la lame, et son cœur blanc
			var n := MeshInstance3D.new()
			n.mesh = Magie.croissant()
			var ma := Vfx.mat_lumiere(Color(col.r * 1.5, col.g * 1.5, col.b * 1.5) if c == 0 else Color(1.8, 1.8, 1.8), 0.95)
			ma.cull_mode = BaseMaterial3D.CULL_DISABLED
			n.material_override = ma
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.basis = Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)).scaled_local(Vector3(0.75, 1.0, 0.4) * (1.0 if c == 0 else 0.8))
			n.position.z = 0.0 if c == 0 else 0.03
			add_child(n)
		scale = Vector3.ONE * taille * 0.4
		create_tween().tween_property(self, "scale", Vector3.ONE * taille, 0.09)
		if taille > 1.0:
			var l := OmniLight3D.new()
			l.light_color = col
			l.light_energy = 2.5
			l.omni_range = 6.0
			add_child(l)
		if f.element == "feu":
			for s in ([-0.75, 0.0, 0.75] if taille > 1.0 else [0.0]):
				var b := Flammes.brasier(self, 1.5 if taille > 1.0 else 0.6, col, false, taille > 1.0, false)
				b.position = Vector3(s, 0, 0.35 * absf(s))
		elif taille > 1.0:
			m.magie.trainee(self, col, 0.5, 40, 0.3)

	func _physics_process(dt: float) -> void:
		_t += dt
		var a := global_position
		var vite := 34.0 * elan
		if proie and is_instance_valid(proie):
			vite *= 1.7
			var e := (proie.point_proche(a) - a).normalized()
			if e.dot(dir) > 0.4:
				dir = dir.slerp(e, 1.0 - exp(-dt * 9.0)).normalized()
				global_basis = (Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.98 else Vector3.FORWARD) * Basis(Vector3.BACK, roulis)).scaled(scale)
		var pas := dir * vite * dt
		var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + pas, 1))
		reste -= pas.length()
		for c in m.magie.le_long(a, a + pas, maxf(0.75 * taille, 0.6)):
			if _vus.has(c.get_instance_id()):
				continue
			_vus[c.get_instance_id()] = true
			if c is Cible and not (c as Cible).mort:
				var p := (c as Cible).point_proche(a)
				m._un_coup(c, f, deg, dir * 5.0 + Vector3.UP * 1.5, p)
				m.magie.etoile(p, f.couleur, 1.4, 0.2)
				Bruits.jouer(m.heros, "touche", p, 1.2)
				if f.element != "" and taille > 1.0:
					m.eclat(f, p, 1.8, deg * 0.25)
			elif c is RigidBody3D:
				if c.has_method("casser"):
					c.casser(a, 6.0)
				else:
					(c as RigidBody3D).apply_central_impulse(dir * 4.0 * (c as RigidBody3D).mass)
		global_position = a + pas
		if reste <= 0.0 or not h.is_empty():
			if not h.is_empty():
				Vfx.gerbe(m.sorts, h.position, "etincelles", 12, 0.6)
				Vfx.onde(m.sorts, h.position, f.couleur, 1.4 * taille, 0.2, h.normal)
			set_physics_process(false)
			var tw := create_tween()
			tw.tween_property(self, "scale", Vector3.ONE * 0.05, 0.12)
			tw.tween_callback(queue_free)


## Un bloc de roche arraché au sol, lancé vers un géant : même vol, même coup
class Bloc extends Croissant:
	func partir() -> void:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.36, 0.33, 0.32)
		mat.roughness = 0.95
		mat.emission_enabled = true
		mat.emission = f.couleur
		mat.emission_energy_multiplier = 0.35
		for k in 3:
			var mi := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(0.8, 0.6, 0.7) * (1.0 - 0.22 * k)
			mi.mesh = b
			mi.material_override = mat
			mi.transform = Transform3D(Basis.from_euler(Vector3(k * 1.1, k * 2.3, k * 0.7)), Vector3(randf_range(-0.3, 0.3), randf_range(-0.2, 0.3), randf_range(-0.3, 0.3)) * float(k > 0))
			add_child(mi)
		m.magie.trainee(self, f.couleur, 0.6, 40, 0.35)
		scale = Vector3.ONE * taille
		Bruits.jouer(m.heros, "choc", global_position, 1.1)
		Vfx.gerbe(m.sorts, global_position, "poussiere", 14, 1.2)


## Une vague haute et large qui court au sol : flammes, glace, éclairs… selon le noyau
class Deferlante extends Node3D:
	var m: Maniement
	var f: Dictionary
	var deg := 40.0
	var dir := Vector3.FORWARD
	var large := 5.0
	var haut := 3.4
	var _fait := 0.0
	var _portee := 24.0
	var _vus := {}
	var _cotes: Array[Node3D] = []
	var _pas := 0.0
	var _arc: MeshInstance3D

	func partir() -> void:
		global_basis = Basis.looking_at(dir, Vector3.UP)
		var col: Color = f.couleur
		var n := 7
		for i in n:
			var c := Node3D.new()
			add_child(c)
			c.position.x = (i / (n - 1.0) - 0.5) * 2.0
			_cotes.append(c)
			var bord := 1.0 - 0.45 * absf(c.position.x)
			if f.element == "feu":
				var b := Flammes.brasier(c, haut * 1.25 * bord, col, i % 3 == 1, i % 2 == 0, i == 3, 0.5)
				b.amount = 26
				b.lifetime = 0.75
			else:
				m.magie.trainee(c, col, 1.3 * bord, 34, 0.45)
		_arc = MeshInstance3D.new()          # la lame géante au cœur de la vague
		_arc.mesh = Magie.croissant()
		var ma := Vfx.mat_lumiere(Color(col.r * 1.3, col.g * 1.3, col.b * 1.3), 0.8)
		ma.cull_mode = BaseMaterial3D.CULL_DISABLED
		_arc.material_override = ma
		_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_arc)
		var l := OmniLight3D.new()
		l.light_color = col
		l.light_energy = 6.0
		l.omni_range = 14.0
		l.position.y = 2.0
		add_child(l)
		_etaler(0.0)

	func _etaler(u: float) -> void:
		var e := lerpf(0.35, 1.0, smoothstep(0.0, 0.35, u)) * large
		for c in _cotes:
			var x := signf(c.position.x) * absf(c.get_index() / 6.0 - 0.5) * 2.0
			c.position.x = x * e
			c.position.z = absf(x) * absf(x) * e * 0.35
			var g := global_transform * Vector3(c.position.x, 0, c.position.z)
			var s := m.magie.sol_pres(g + Vector3.UP * 1.0, global_position.y)
			c.position.y = clampf(s.y - global_position.y, -2.5, 2.5)
		_arc.basis = Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)).scaled_local(Vector3(e * 0.5, e, 3.0))
		_arc.position.y = 0.9 + haut * 0.15

	func _physics_process(dt: float) -> void:
		var pas := 21.0 * dt
		_fait += pas
		var a := global_position
		var b := a + dir * pas
		var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3.UP * 1.6, b + dir * 0.4 + Vector3.UP * 1.6, 1))
		b.y = lerpf(a.y, m.magie.sol_pres(b + Vector3.UP, a.y).y, 0.35)
		global_position = b
		_etaler(_fait / _portee)
		var lat := dir.cross(Vector3.UP).normalized()
		var e: float = _cotes[6].position.x
		for c in m.magie.le_long(b - lat * absf(e) + Vector3.UP, b + lat * absf(e) + Vector3.UP, 1.5):
			if _vus.has(c.get_instance_id()):
				continue
			_vus[c.get_instance_id()] = true
			if c is Cible and not (c as Cible).mort:
				var p := (c as Cible).point_proche(b + Vector3.UP)
				m._un_coup(c, f, deg, dir * 9.0 + Vector3.UP * 4.0, p)
				if _vus.size() < 5:
					m.eclat(f, p, 2.0, deg * 0.15, 3.0)
			elif c is RigidBody3D:
				if c.has_method("casser"):
					c.casser(b, 9.0)
				else:
					(c as RigidBody3D).apply_central_impulse((dir * 7.0 + Vector3.UP * 3.0) * (c as RigidBody3D).mass)
		_pas += pas
		if _pas > 2.2:
			_pas = 0.0
			_sillage(b, lat, absf(e))
		if _fait >= _portee or (not h.is_empty() and (h.normal as Vector3).y < 0.5):
			m.eclat(f, global_position + dir * 0.3, large * 0.7, deg * 0.25, 8.0)
			m.heros.secouer(0.3)
			set_physics_process(false)
			for c in _cotes:
				for p in c.find_children("*", "GPUParticles3D", true, false):
					(p as GPUParticles3D).emitting = false
				for x in c.get_children():
					if x is GPUParticles3D:
						(x as GPUParticles3D).emitting = false
			_arc.visible = false
			get_tree().create_timer(1.2).timeout.connect(queue_free)

	## Ce que la vague laisse derrière elle, selon son élément
	func _sillage(b: Vector3, lat: Vector3, e: float) -> void:
		var q := m.magie.sol_pres(b + lat * randf_range(-e, e) * 0.8 + Vector3.UP, b.y)
		match f.element:
			"glace":
				Danger.piques(m.sorts, b, e * 0.8, Color(0.72, 0.92, 1.0), 9, haut * 0.55, 0.9)
			"terre", "":
				Danger.piques(m.sorts, b, e * 0.8, Color(0.5, 0.42, 0.34), 7, haut * 0.4, 0.5)
				Vfx.gerbe(m.sorts, b, "poussiere", 14, 1.6)
			"foudre":
				for i in 2:
					var x := m.magie.sol_pres(b + lat * randf_range(-e, e) + Vector3.UP, b.y)
					Vfx.eclair(m.sorts, x + Vector3.UP * 9.0, x, f.couleur, 0.09, 0.25)
			"lumiere":
				m.magie.faisceau(q, q + Vector3.UP * 12.0, 0.5, f.couleur, 0.4, 3.5)
			"vent":
				Vfx.onde(m.sorts, b + Vector3.UP * 0.8, f.couleur, e * 1.2, 0.35)
			"feu":
				Flammes.trainee(m.sorts, q, 0.9, f.couleur, 1.2)
			_:
				Vfx.gerbe(m.sorts, q + Vector3.UP * 0.6, "magie", 22, 1.2, f.couleur)
