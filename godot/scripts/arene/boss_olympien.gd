class_name BossOlympien
extends BossDuel
## Un combattant de l'Olympia (Olympiens) : un corps d'homme ou de monstre, les coups communs du duel, et les siens.
## relais : quatre traversées ; rouleau : trois vagues ; volee : des tirs venus du bord ; regard : des rayons qui tournent ;
## damier : des lignes, puis les lignes de travers ; enclumes : des masses qui roulent ; maree : des anneaux qui s'étendent ;
## jugement : toute l'arène, sauf un cercle doré.

const SIENS := {"relais": 3.5, "rouleau": 2.9, "volee": 3.1, "regard": 5.6, "damier": 3.1, "enclumes": 3.4, "maree": 3.7, "jugement": 4.6}
## part de la vie qu'enlève un grand coup, un petit ; selon la difficulté, avant le rang
const FORT := [0.26, 0.4, 0.55, 0.75]
const FAIBLE := [0.12, 0.2, 0.28, 0.38]

var rang := 9
var _choisi := -1
var _abri := Vector3.ZERO


func _tenue() -> String:
	rang = Olympiens.rang(espece)
	garde_max = 3 + (9 - rang) / 3
	tempo = 0.95 + (9 - rang) * 0.035
	var t := String(fiche.tenue)
	return t if t != "" else (joueur.classe if joueur is Heros else "aventurier")


func _habiller() -> void:
	vetir(corps, fiche)


## Sert aussi aux statues du parvis
static func vetir(a: Acteur, f: Dictionary, statue := false) -> void:
	var c: Color = f.couleur
	var peau: Color = f.corps
	if statue:
		a.teindre({"*": Color(0.8, 0.79, 0.76)})
	else:
		a.teindre({"*": peau, "noir": peau.darkened(0.55), "or": Color(c, 0.7), "jaune": Color(c, 0.7), "blanc": peau.lightened(0.35)}, 0.012)
	for o: String in f.os:
		if a._idx.has(o):
			a.squelette.set_bone_pose_scale(a._idx[o], Vector3.ONE * float(f.os[o]))
	var lum := StandardMaterial3D.new()
	lum.albedo_color = Color(0.8, 0.79, 0.76) if statue else c
	if not statue:
		lum.emission_enabled = true
		lum.emission = c
		lum.emission_energy_multiplier = 1.8
	var dur := StandardMaterial3D.new()
	dur.albedo_color = Color(0.7, 0.69, 0.66) if statue else peau.darkened(0.35)
	dur.roughness = 0.6
	var haut := _os(a, "tete")
	var dos := _os(a, "torse")
	match String(f.marque):
		"ailes":                             # des éclats de vitesse, derrière elle
			for x: float in [-1.0, 1.0]:
				for k in 3:
					_piece(dos, Reveil._boite(0.05, 0.75 - 0.16 * k, 0.16), lum, Vector3(0.26 * x + 0.14 * k * x, 0.2 - 0.12 * k, -0.28), Vector3(0.5, 0, -0.9 * x - 0.25 * k * x))
		"cornes":
			for x: float in [-1.0, 1.0]:
				_piece(haut, Reveil._tube(0.13, 0.55, 0.01, 7), dur, Vector3(0.3 * x, 0.42, 0), Vector3(0, 0, -0.9 * x))
				_piece(dos, Reveil._boite(0.42, 0.3, 0.5), dur, Vector3(0.42 * x, 0.36, 0), Vector3(0, 0, 0.3 * x))
			_piece(dos, Reveil._boite(0.34, 0.1, 0.08), lum, Vector3(0, 0.12, 0.26))
		"oeil":
			_piece(haut, Reveil._tore(0.13, 0.19), lum, Vector3(0.14, 0.24, 0.34), Vector3(PI * 0.5, 0, 0))
			_piece(haut, Reveil._boite(0.62, 0.06, 0.62), dur, Vector3(0, 0.44, 0.06))
			_piece(dos, Reveil._tube(0.12, 0.8, 0.14, 8), dur, Vector3(0.2, 0.15, -0.3), Vector3(0, 0, 0.4))
		"yeux":
			for k in 26:
				var g := k * 2.4
				var y := 0.62 - 0.045 * k
				var s := SphereMesh.new()
				s.radius = 0.035 + 0.02 * (k % 3)
				s.height = s.radius * 2.0
				s.radial_segments = 8
				s.rings = 4
				_piece(haut if k < 12 else dos, s, lum, Vector3(sin(g) * 0.33, y - (0.0 if k < 12 else -0.35), cos(g) * 0.33))
		"rubans":
			for k in 5:
				_piece(dos, Reveil._tore(0.42 + 0.13 * k, 0.45 + 0.13 * k), lum, Vector3(0, 0.1, -0.1), Vector3(0.5 * k, 0.8 * k, 0.4))
		"epaules":
			for x: float in [-1.0, 1.0]:
				_piece(dos, Reveil._boite(0.5, 0.24, 0.56), dur, Vector3(0.46 * x, 0.42, 0))
				_piece(dos, Reveil._boite(0.3, 0.16, 0.34), dur, Vector3(0.46 * x, 0.6, 0))
				_piece(dos, Reveil._boite(0.52, 0.05, 0.58), lum, Vector3(0.46 * x, 0.52, 0))
			_piece(haut, Reveil._boite(0.5, 0.12, 0.1), lum, Vector3(0, 0.26, 0.32))
		"vagues":
			for k in 4:
				_piece(dos, Reveil._tore(0.5 + 0.12 * k, 0.56 + 0.12 * k), lum, Vector3(0, -0.2 - 0.22 * k, 0), Vector3(0.12 * sin(k * 2.0), 0, 0.14))
			_piece(haut, Reveil._tube(0.3, 0.5, 0.02, 7), lum, Vector3(0, 0.62, -0.1), Vector3(-0.4, 0, 0))
		"fendu":                             # un masque coupé en deux, et la médaille d'argent
			_piece(haut, Reveil._boite(0.24, 0.5, 0.05), lum, Vector3(0.13, 0.2, 0.36))
			_piece(haut, Reveil._boite(0.24, 0.5, 0.05), dur, Vector3(-0.13, 0.2, 0.36))
			_piece(dos, Reveil._tube(0.13, 0.05, 0.13, 14), lum, Vector3(0, 0.05, 0.28), Vector3(PI * 0.5, 0, 0))
		"couronne":
			for k in 9:
				var g := k * TAU / 9.0
				_piece(haut, Reveil._tube(0.045, 0.36 if k % 2 else 0.54, 0.005, 5), lum, Vector3(sin(g) * 0.3, 0.6, cos(g) * 0.3), Vector3(cos(g) * 0.3, 0, -sin(g) * 0.3))
			_piece(dos, Reveil._tore(0.8, 0.86), lum, Vector3(0, 0.5, -0.35), Vector3(PI * 0.5, 0, 0))
			for k in 12:
				var g := k * TAU / 12.0
				_piece(dos, Reveil._boite(0.05, 0.3, 0.04), lum, Vector3(sin(g) * 1.05, 0.5 + cos(g) * 1.05, -0.35), Vector3(0, 0, -g))


static func _os(a: Acteur, nom: String) -> Node3D:
	var ba := BoneAttachment3D.new()
	a.squelette.add_child(ba)
	ba.bone_name = nom
	var n := Node3D.new()
	ba.add_child(n)
	var r := a.squelette.get_bone_global_rest(a._idx[nom])
	n.transform = Transform3D(r.basis.orthonormalized().inverse(), Vector3.ZERO)
	return n


static func _piece(n: Node3D, m: Mesh, mat: Material, p: Vector3, rot := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = p
	mi.rotation = rot
	n.add_child(mi)


func _sommeil(dt: float) -> void:
	corps.vivre(dt, Vector3.ZERO, _cap, true)


func frapper(k: float, d: Vector3) -> void:
	var avant := _degats
	_degats = _force_de(k)
	_porter(k, d)
	_degats = avant


## Plus le rang est haut, plus ça coûte cher, quel que soit le niveau du héros
func _force_de(k: float) -> float:
	return _mesure(k, FORT, FAIBLE) * (1.0 + (9 - rang) * 0.045)


## Le combat dure ce qu'il doit durer : de une minute (9e) à trois (1er), au plus vite
func debit() -> float:
	return pv_max / (55.0 + (9 - rang) * 15.0)


func subir(degats: float, i: Vector3, p := Vector3.INF) -> void:
	_brut = degats
	super(degats, i, p)


func _fragilite() -> float:
	var f := super()
	return f * _part_qui_passe(1.7 if action == "repos" else 1.0) if f > 0.0 else 0.0


func _choix(_plat: float) -> Array:
	if _depuis >= 5 - (1 if rang > 6 else 0):
		return ["repos"]                     # il reprend son souffle : c'est là qu'on frappe
	var l: Array = fiche.coups
	var i := randi() % l.size()
	if i == _choisi:
		i = (i + 1) % l.size()
	_choisi = i
	return (l[i] as Array).duplicate()


func lancer(a: String, d := 0.0, graine := -1) -> void:
	super(a, d if d > 0.0 else float(SIENS.get(a, 0.0)), graine)


func enrager() -> void:
	super()
	tempo *= 1.14


func _pause() -> float:
	return randf_range(0.45, 0.9) / tempo


# ---------------------------------------------------------------- ses coups

func _a_relais(_dt: float, vers: Vector3, plat: float) -> void:
	for i in 4:
		if _passe(0.05 + 0.75 * i):
			_dir = vers
			corps.art("percee", 0.7 / tempo, "lame")
			var a := global_position
			var l := clampf(plat + 9.0, 14.0, 30.0)
			var b := maison + (a + vers * l - maison).slide(Vector3.UP).limit_length(rayon_arene - _rayon() - 0.5)
			couloir(a, vers, l, 0.55 * _g + 0.35, 0.55, 1.0, func(_q: Vector3) -> void:
				elan(b, 0.12)
				Bruits.jouer(self, "dash", a, 1.0 + 0.1 * i, 4.0)
				if magie:
					magie.faisceau(a + Vector3.UP * _g, b + Vector3.UP * _g, 0.2 * _g, _eclat(), 0.3))


func _a_rouleau(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	for i in 3:
		if _passe(0.0 + 0.8 * i):
			corps.art("seisme", 0.95 / tempo, "masse")
		if _passe(0.55 + 0.8 * i):
			_choc_sol(global_position, 3.0)
			onde(global_position, 0.9, 13.0 + 1.5 * i)


func _a_volee(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	if _passe(0.0):
		corps.art("titan", 1.2 / tempo, "lame")
	for i in 6:
		if _passe(0.25 + 0.36 * i):
			var g := _sort.randf() * TAU
			var h := Danger.au_sol(joueur.global_position)
			var a := maison + Vector3(sin(g), 0, cos(g)) * rayon_arene
			var d := (h - a).slide(Vector3.UP).normalized()
			couloir(a, d, rayon_arene * 2.0, 0.9, 0.8, 0.9, func(q: Vector3) -> void:
				if magie:
					magie.faisceau(q + Vector3.UP * 1.2, q + d * rayon_arene * 2.0 + Vector3.UP * 1.2, 0.35, _eclat(), 0.25)
				Bruits.jouer(self, "lame", h, 1.5, 3.0))


func _a_regard(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	if _passe(0.0):
		corps.art("tourbillon", 1.6 / tempo, "lame")
		Bruits.jouer(self, "charge", milieu(), 0.6, 4.0)
		var s := 1.0 if _sort.randf() < 0.5 else -1.0
		var n := 3 if fureur else 2
		var bras := []
		for i in n:
			bras.append(rayon_arene)
		balai(global_position, bras, 0.85 * s * tempo, 3.8, 1.2, 0.9)


func _a_damier(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	for v in 2:
		if _passe(0.1 + 1.25 * v):
			corps.art("croissant", 0.8 / tempo, "lame")
			var d := Vector3.FORWARD.rotated(Vector3.UP, _sort.randf() * PI) if v == 0 else (get_meta("fil") as Vector3).cross(Vector3.UP)
			set_meta("fil", d)
			var w := d.cross(Vector3.UP)
			var ec := 6.2 if not fureur else 5.4
			var dec := (joueur.global_position - maison).dot(w)
			for i in range(-4, 5):
				var x := fposmod(dec, ec) + i * ec
				if absf(x) < rayon_arene:
					couloir(maison + w * x - d * rayon_arene, d, rayon_arene * 2.0, 1.15, 1.05, 0.95)
			Bruits.jouer(self, "cristal", milieu(), 1.2, 3.0)


func _a_enclumes(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	for i in 3:
		if _passe(0.1 + 0.95 * i):
			corps.art("percee", 0.8 / tempo, "masse")
			var c := vers.cross(Vector3.UP)
			for q in ([-9.0, 0.0, 9.0] if i % 2 == 0 else [-4.5, 4.5]):
				roule(global_position + c * float(q), vers, _masse(), 2.1, 1.9, 21.0 * tempo, 0.85, 1.1)
			Bruits.jouer(self, "metal", milieu(), 0.45, 6.0)


func _masse() -> Node3D:
	var n := Node3D.new()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.2, 0.19, 0.24)
	m.metallic = 0.5
	m.roughness = 0.4
	var l := StandardMaterial3D.new()
	l.albedo_color = fiche.couleur
	l.emission_enabled = true
	l.emission = fiche.couleur
	l.emission_energy_multiplier = 2.0
	_piece(n, Reveil._tube(2.0, 2.6, 2.0, 10), m, Vector3.ZERO, Vector3(0, 0, PI * 0.5))
	for x: float in [-1.0, 1.0]:
		_piece(n, Reveil._tore(1.7, 2.1), l, Vector3(1.1 * x, 0, 0), Vector3(0, 0, PI * 0.5))
	return n


func _a_maree(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	if _passe(0.0):
		corps.art("tourbillon", 2.0 / tempo, "lame")
		set_meta("source", global_position)
	var large := 6.0
	for i in 6:
		if _passe(0.15 + 0.42 * i):
			var r := i * large
			cercle(get_meta("source"), r + large, 0.95, 0.95, func(q: Vector3) -> void:
				Vfx.onde(get_parent(), q + Vector3.UP * 0.4, _eclat(), r + large, 0.3)
				Bruits.jouer(self, "impact", q, 0.7), r)


func _a_jugement(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	for i in 2:
		if _passe(0.1 + 2.1 * i):
			corps.art("titan", 1.6 / tempo, "lame")
			Bruits.jouer(self, "charge", milieu(), 0.5, 7.0)
			# à portée de course, jamais là où l'on est déjà
			var g := _sort.randf() * TAU
			var h := joueur.global_position
			_abri = maison + (h + Vector3(sin(g), 0, cos(g)) * _sort.randf_range(8.0, 12.0) - maison).slide(Vector3.UP).limit_length(rayon_arene - 5.0)
			if _abri.distance_to(h) < 6.0:
				_abri = maison + (maison - h).slide(Vector3.UP).normalized() * 4.0
			var m := MeshInstance3D.new()
			m.mesh = Reveil._tore(3.7, 4.0)
			m.material_override = Vfx.mat_lumiere(Color(1.0, 0.85, 0.35), 1.0)
			get_parent().add_child(m)
			m.global_position = Danger.au_sol(_abri) + Vector3.UP * 0.15
			get_tree().create_timer(1.75 / tempo).timeout.connect(m.queue_free)
			cercle(_abri, rayon_arene * 2.2, 1.75, 1.2, _souffle.bind(rayon_arene), 4.0)
