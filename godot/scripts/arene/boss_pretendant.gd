class_name BossPretendant
extends Boss
## Les trois prétendants du palais du ciel (chapitre 2). Ils ont mis Monsieur Soleil à terre et l'emploient comme valet.
## BOMBANCE, un angelot de six tonnes : son pilon éclabousse, il saute, jette ses restes et rote.
## SIRE ROUCOULE, un pigeon en armure : il joute d'un bord à l'autre, fait pleuvoir ses plumes et lâche ses cousins.
## SA MAJESTÉ MOI, un roi minuscule : c'est son trône qui se bat. Sceptre, poings, impôts, et un décret en étoile.

const QUI := ["bombance", "roucoule", "majeste"]


func _modeler() -> void:
	pantin = Pantin.new()
	add_child(pantin)
	pantin.charger(espece, true, "res://assets/arsenal/lowpoly/palais", 0.075 / (_g * 0.6))
	pantin.scale = Vector3.ONE * _g


## Comme _zone, en bande droite
func _bande(p: Vector3, d: Vector3, longueur: float, large: float, delai: float, k: float, fin := Callable()) -> void:
	Danger.bande(get_parent(), p, d, longueur, large * _z, maxf(delai * _l / ((1.15 if fureur else 1.0) * _mult_vitesse_parade()), 0.6), _degats * k * _mult_degats_parade(), joueur, fin)


## Un objet qui vole en cloche jusqu'à sa zone : ce que l'on voit tomber est bien ce qui frappe
func _lancer(q: Vector3, r: float, t: float, k: float, c: Color, objet: Node3D, fin := Callable()) -> void:
	var p0 := milieu() + Vector3.UP * 0.4 * float(fiche.taille[1])
	var vrai := maxf(t * _l / ((1.15 if fureur else 1.0) * _mult_vitesse_parade()), 0.6)
	_zone(q, r, t, k, fin if fin.is_valid() else func(x: Vector3) -> void: _choc_sol(x, r * 0.8))
	Danger.tir(get_parent(), p0, Danger.cloche(p0, q, vrai), 0.0, null, c, {"gravite": 18.0, "taille": 0.7, "vie": vrai + 0.05, "modele": objet, "tourne": 5.0, "trainee": false})


static func _bout(morceaux: Array, k: float) -> Node3D:
	var n := Node3D.new()
	var t := Ruines.Tas.new()
	for m: Array in morceaux:                  # [forme, couleur, place, taille]
		if m[0] == "bloc":
			t.bloc(Ruines.mat(m[1]), m[2] * k, m[3] * k)
		else:
			t.tour(Ruines.mat(m[1]), m[2] * k, m[3].x * k, m[3].z * k, m[3].y * k, 8)
	n.add_child(t.rendre())
	Toon.appliquer(n, 0.015, false, true, 0.1)
	return n


## Ce qu'il reste dans ses poches : une pomme, un gigot, un gâteau, une assiette
func _repas(i: int) -> Node3D:
	match i % 4:
		0: return _bout([["tour", Color(0.85, 0.2, 0.15), Vector3(0, -0.5, 0), Vector3(0.6, 0.9, 0.75)], ["bloc", Color(0.3, 0.5, 0.15), Vector3(0.1, 0.65, 0), Vector3(0.12, 0.4, 0.12)]], 1.5)
		1: return _bout([["tour", Color(0.62, 0.3, 0.12), Vector3(0, -0.2, 0), Vector3(0.65, 1.1, 0.4)], ["tour", Color(0.9, 0.86, 0.72), Vector3(0, -1.2, 0), Vector3(0.16, 1.1, 0.16)]], 1.5)
		2: return _bout([["tour", Color(0.95, 0.85, 0.65), Vector3(0, -0.6, 0), Vector3(0.9, 0.5, 0.9)], ["tour", Color(0.95, 0.5, 0.65), Vector3(0, -0.1, 0), Vector3(0.7, 0.5, 0.6)], ["bloc", Color(1.0, 0.8, 0.2), Vector3(0, 0.6, 0), Vector3(0.12, 0.5, 0.12)]], 1.5)
	return _bout([["tour", Color(0.92, 0.9, 0.86), Vector3(0, 0, 0), Vector3(0.7, 0.18, 1.0)]], 1.5)


func _bombance(vers: Vector3, plat: float) -> Vector3:
	match action:
		"massue":                             # le pilon tombe, et la sauce part en éventail
			if _passe(0.1):
				_zone(global_position + _dir * minf(plat, 4.0 * _g), 3.2, 0.85, 1.25, func(q: Vector3) -> void:
					_choc_sol(q, 3.0)
					for i in (5 if fureur else 3):
						var d := _dir.rotated(Vector3.UP, (i - (2 if fureur else 1)) * 0.55)
						_zone(q + d * 5.6 * _z, 1.9, 0.6 + 0.08 * i, 0.85, func(x: Vector3) -> void: Vfx.gerbe(get_parent(), x + Vector3.UP * 0.5, "poussiere", 18, 1.2 * _z, Color(0.8, 0.25, 0.1))))
		"saut":
			var v := _bondir(0.55, 0.95, 6.0, 5.0, 1.5)
			if _passe(1.52):                      # le ventre rebondit : une vague, à sauter ou à traverser
				for i in 10:
					var a := i * TAU / 10.0
					_zone(global_position + Vector3(cos(a), 0, sin(a)) * 8.4 * _z, 2.2, 0.55, 0.8)
			return v
		"glands":
			for i in (8 if fureur else 5):
				if _passe(0.45 + 0.24 * i):
					var o := joueur.global_position + (Vector3(randf_range(-7, 7), 0, randf_range(-7, 7)) if i % 2 else Vector3.ZERO)
					_lancer(Danger.au_sol(o), 1.9, 0.95, 0.9, Color(1.0, 0.6, 0.3), _repas(i))
					Bruits.jouer(self, "dash", milieu(), 0.7 + 0.05 * i, 1.0)
		"souffle":                            # un rot, en trois vagues larges
			_dir = _dir.slerp(vers, 0.03).normalized() if vers != Vector3.ZERO else _dir
			for i in 3:
				if _passe(0.55 + 0.8 * i):
					Bruits.jouer(self, "rugit", milieu(), 0.5 + 0.08 * i, 5.0)
					for j in range(-1, 2):
						var d := _dir.rotated(Vector3.UP, j * 0.42)
						_bande(global_position + d * _rayon(), d, 24.0, 1.1, 0.6, 0.8, func(_x: Vector3) -> void:
							Vfx.gerbe(get_parent(), global_position + d * 9.0 + Vector3.UP * 2.0, "poussiere", 16, 2.2, Color(0.55, 0.8, 0.25)))
	return Vector3.ZERO


func _roucoule(vers: Vector3, _plat: float) -> Vector3:
	match action:
		"joute":                              # il baisse la girouette et traverse l'arène ; deux fois, puis trois
			var n := 3 if fureur else 2
			for i in n:
				var t0 := 0.15 + 1.25 * i
				if _passe(t0):
					_dir = (joueur.global_position - global_position).slide(Vector3.UP).normalized()
					_glisse = global_position
					var loin := maison + (global_position + _dir * 40.0 - maison).slide(Vector3.UP).limit_length(24.0)
					_but = Danger.au_sol(loin)
					_bande(global_position, _dir, maxf(global_position.distance_to(_but), 10.0) + 4.0, 1.75, 0.72, 1.25, func(_x: Vector3) -> void:
						Bruits.jouer(self, "dash", global_position, 0.6, 7.0)
						Vfx.gerbe(get_parent(), global_position + Vector3.UP, "poussiere", 30, 2.0))
				if _at > t0 + 0.72 and _at < t0 + 1.02:
					global_position = _glisse.lerp(_but, smoothstep(0.72, 1.0, _at - t0))
		"saut":
			return _bondir(0.5, 1.1, 9.0, 4.4, 1.4)
		"glands":                             # il se secoue : trois anneaux de plumes, de plus en plus loin
			for i in 3:
				if _passe(0.5 + 0.55 * i):
					Bruits.jouer(self, "lame", milieu(), 1.3, 3.0)
					var c := Danger.au_sol(joueur.global_position) if i == 1 else global_position
					var m := 7 + i * 2
					for j in m:
						var a := j * TAU / m + i * 0.5
						var q: Vector3 = c + Vector3(cos(a), 0, sin(a)) * float([5.0, 3.4, 9.5][i]) * _z
						_zone(q, 1.35, 0.72, 0.8, func(x: Vector3) -> void: _piques(x, 0.9, Color(0.6, 0.62, 0.72), 3, 2.0))
		"pics":                               # ses cousins : une volée de pigeons, ligne par ligne
			if _passe(0.5):
				Bruits.jouer(self, "rire", milieu(), 1.9, 5.0)
			for i in (7 if fureur else 5):
				if _passe(0.6 + 0.3 * i):
					var d := vers.rotated(Vector3.UP, (0.0 if i % 2 == 0 else PI * 0.5) + randf_range(-0.2, 0.2))
					var p := Danger.au_sol(joueur.global_position) - d * 22.0
					_bande(p, d, 44.0, 0.62, 0.78, 0.8, func(_x: Vector3) -> void: _cousin(p, d))
	return Vector3.ZERO


## Un pigeon passe en trombe, casque au vent
func _cousin(p: Vector3, d: Vector3) -> void:
	var n := _bout([["tour", Color(0.5, 0.52, 0.6), Vector3(0, -0.4, 0), Vector3(0.45, 0.8, 0.35)], ["bloc", Color(0.3, 0.5, 0.3), Vector3(0, 0.5, 0.15), Vector3(0.5, 0.5, 0.5)], ["bloc", Color(0.95, 0.7, 0.2), Vector3(0, 0.85, 0.1), Vector3(0.6, 0.25, 0.6)],
		["bloc", Color(0.95, 0.5, 0.1), Vector3(0, 0.5, 0.55), Vector3(0.16, 0.14, 0.4)], ["bloc", Color(0.75, 0.77, 0.85), Vector3(0, 0.05, 0), Vector3(2.4, 0.12, 0.6)]], 1.3)
	get_parent().add_child(n)
	n.global_position = p + Vector3.UP * 1.2
	n.rotation.y = atan2(d.x, d.z)
	var tw := n.create_tween()
	tw.tween_property(n, "global_position", p + d * 46.0 + Vector3.UP * 1.6, 0.42)
	tw.tween_callback(n.queue_free)
	Bruits.jouer(self, "dash", joueur.global_position, 1.6, 0.0)


func _majeste(vers: Vector3, plat: float) -> Vector3:
	var o := Color(1.0, 0.8, 0.25)
	match action:
		"massue":                             # le lampadaire volé : là où il tombe, la lumière part en croix
			if _passe(0.1):
				_zone(global_position + _dir * minf(plat, 4.2 * _g), 3.0, 0.8, 1.3, func(q: Vector3) -> void:
					_choc_sol(q, 3.0)
					for i in (8 if fureur else 4):
						_bande(q, _dir.rotated(Vector3.UP, i * TAU / (8.0 if fureur else 4.0) + 0.4), 17.0, 0.55, 0.62, 0.8))
		"poings":
			for k in (4 if fureur else 3):
				if _passe(0.1 + k * 0.5):
					_dir = (joueur.global_position - global_position).slide(Vector3.UP).normalized()
					_zone(global_position + _dir * minf(plat, 3.8 * _g), 2.7, 0.68, 1.05, func(q: Vector3) -> void: _choc_sol(q, 2.5))
		"saut":                               # il s'assoit. Sur toi
			return _bondir(0.55, 0.9, 7.0, 5.6, 1.6)
		"glands":                             # les impôts : ils tombent sur tout le monde, et surtout sur toi
			for i in (10 if fureur else 7):
				if _passe(0.4 + 0.2 * i):
					var q := joueur.global_position + (Vector3.ZERO if i % 3 == 0 else Vector3(randf_range(-9, 9), 0, randf_range(-9, 9)))
					_lancer(Danger.au_sol(q), 1.7, 0.85, 0.85, o, _bout([["tour", Color(0.95, 0.7, 0.15), Vector3(0, -0.12, 0), Vector3(0.9, 0.24, 0.9)], ["bloc", Color(0.7, 0.45, 0.1), Vector3(0, 0.16, 0), Vector3(0.3, 0.1, 0.8)]], 1.5))
		"croix":                              # le décret : l'étoile s'ouvre, tourne d'un cran, et recommence
			for s in (4 if fureur else 3):
				if _passe(0.35 + 0.85 * s):
					Bruits.jouer(self, "sonnette", milieu(), 0.6 + 0.1 * s, 4.0)
					for i in 8:
						_bande(global_position, vers.rotated(Vector3.UP, i * TAU / 8.0 + s * TAU / 16.0), 30.0, 0.6, 0.78, 0.95)
	return Vector3.ZERO
