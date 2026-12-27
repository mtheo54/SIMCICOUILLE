class_name Postures
extends RefCounted
## Nos propres poses et animations de gens ordinaires, écrites à la main : debout bien droits, les bras le long du corps.
## Même convention que Mouvements : os -> rotation dans les axes du personnage (x : gauche, y : haut, z : devant), ajoutée à celle du parent,
## et « bassin » -> décalage. Un seul jeu de poses sert aux villageois low poly (Habitant) et aux gens de la ville du dessous (Citadin).
## Bras : x négatif = vers l'avant ; z négatif (gauche) ou positif (droit) = contre le corps. Genou : x positif = plié.

const NOMS_OS := ["hanches", "torse", "tete", "cuisse_g", "jambe_g", "pied_g", "cuisse_d", "jambe_d", "pied_d", "bras_g", "avbras_g", "main_g", "bras_d", "avbras_d", "main_d"]
const CORPS := 0.56                       # du bras écarté (pose de repos des modèles) au bras le long du corps
const PAS := 1.5                         # longueur de deux pas, en mètres
## les poses qu'on tient debout, sans rien faire de spécial
const CALMES := ["droit", "hanche", "dos", "croises", "telephone", "poches"]


static func _q(x: float, y := 0.0, z := 0.0) -> Quaternion:
	return Quaternion.from_euler(Vector3(x, y, z))


## bras : [avant, tourne, écart], le tout symétrique ; c = +1 à gauche, -1 à droite
static func _bras(p: Dictionary, cote: String, av: float, tourne: float, ecart: float, coude: float, rentre := 0.0, poignet := 0.0) -> void:
	var c := 1.0 if cote == "g" else -1.0
	p["bras_" + cote] = _q(av, tourne * c, (ecart - CORPS) * c)
	p["avbras_" + cote] = _q(coude, rentre * c, 0.1 * c)
	p["main_" + cote] = _q(poignet, 0, 0.06 * c)


## La base : droit, qui respire ; k propre à chacun (0 à 1) pour que deux voisins ne soient jamais pareils
static func _base(t: float, k: float) -> Dictionary:
	var souffle := sin(t * 1.5 + k * 9.0)
	var balance := sin(t * 0.43 + k * 20.0)
	var p := {"bassin": Vector3(balance * 0.008, 0, 0)}
	for o in NOMS_OS:
		p[o] = Quaternion.IDENTITY
	p.hanches = _q(0, 0, balance * 0.01)
	p.torse = _q(-0.03 + souffle * 0.012, 0, -balance * 0.012)
	p.tete = _q(0.02 - souffle * 0.008 + sin(t * 0.31 + k * 5.0) * 0.03, sin(t * 0.27 + k * 13.0) * 0.28 * smoothstep(0.2, 0.7, absf(sin(t * 0.13 + k * 7.0))), 0)
	for c in ["g", "d"]:
		_bras(p, c, 0.03 + souffle * 0.01, 0.0, 0.05, -0.2)
		var s := 1.0 if c == "g" else -1.0
		p["cuisse_" + c] = _q(0, 0.12 * s, 0.03 * s - balance * 0.01)
		p["jambe_" + c] = _q(0.03)
		p["pied_" + c] = _q(-0.03, 0, -0.03 * s)
	return p


static func pose(nom: String, t: float, k := 0.3) -> Dictionary:
	var p := _base(t, k)
	var souffle := sin(t * 1.5 + k * 9.0)
	match nom:
		"droit":
			pass
		"hanche":
			# le poids sur une jambe, l'autre genou souple
			var c := "g" if k < 0.5 else "d"
			var s := 1.0 if c == "g" else -1.0
			p.bassin = Vector3(s * -0.035, -0.008, 0)
			p.hanches = _q(0, 0, -0.06 * s)
			p.torse = _q(-0.02 + souffle * 0.012, 0, 0.075 * s)
			p["cuisse_" + c] = _q(-0.2, 0.25 * s, 0.1 * s)
			p["jambe_" + c] = _q(0.32)
			p["pied_" + c] = _q(-0.12)
			_bras(p, c, -0.02, -0.35, 0.42, -1.35, -0.95)       # la main sur la hanche
		"dos":
			for c in ["g", "d"]:
				_bras(p, c, 0.42, 0.25, 0.12, -0.55, -1.25)
			p.torse = _q(-0.07 + souffle * 0.012)
		"croises":
			_bras(p, "g", -0.34, -0.1, 0.1, -1.16, -1.35)
			_bras(p, "d", -0.44, -0.1, 0.1, -1.18, -1.3)
			p.torse = _q(-0.05 + souffle * 0.014)
		"poches":
			for c in ["g", "d"]:
				_bras(p, c, 0.12, -0.1, 0.16, -0.62, -0.42, 0.25)
			p.torse = _q(0.01 + souffle * 0.012)
			p.tete = _q(0.06, (p.tete as Quaternion).get_euler().y, 0)
		"telephone":
			_bras(p, "d", -0.42, -0.1, 0.1, -1.55, -0.45, -0.15)
			_bras(p, "g", 0.06, 0.0, 0.06, -0.3)
			p.tete = _q(0.38 + 0.03 * sin(t * 0.7), -0.12, 0)
			p.main_d = _q(-0.15 + 0.04 * sin(t * 6.0) * smoothstep(0.0, 0.5, sin(t * 0.9)), 0, 0)
		"parle":
			var a := sin(t * 2.7 + k * 6.0)
			var b := sin(t * 1.9 + k * 3.0)
			_bras(p, "d", -0.4 - 0.18 * a, 0.0, 0.18 + 0.1 * b, -1.15 - 0.25 * a, -0.25, -0.2 * b)
			_bras(p, "g", -0.18 - 0.14 * b, 0.0, 0.14, -0.8 - 0.3 * b, -0.35)
			p.tete = _q(0.03 + 0.05 * sin(t * 3.1), 0.08 * b, 0.05 * a)
			p.torse = _q(-0.02, 0.06 * b, 0)
		"ecoute":
			p.tete = _q(0.04 + 0.07 * maxf(sin(t * 2.2), 0.0) * smoothstep(0.3, 0.8, sin(t * 0.6 + k)), 0.05, 0.1)
			_bras(p, "g", -0.36, -0.1, 0.1, -1.18, -1.3)
			_bras(p, "d", -0.55, 0.0, 0.05, -2.05, -0.35)       # une main au menton
		"salue":
			var v := smoothstep(0.0, 0.3, t) 
			_bras(p, "d", -0.3 * v, 0.0, lerpf(0.05, 2.45, v), -0.35, 0.0)
			p.avbras_d = _q(-0.25, 0, (0.35 * sin(t * 8.0) - 0.25) * v)
		"peche":
			# la canne tenue à deux mains, le regard sur le bouchon ; de temps en temps il ferre
			var f := fmod(t + k * 11.0, 11.0)
			var ferre := smoothstep(8.2, 8.4, f) * (1.0 - smoothstep(8.6, 9.6, f))
			_bras(p, "d", -0.55 - 0.45 * ferre, -0.1, 0.02, -1.05 - 0.35 * ferre, -0.3)
			_bras(p, "g", -0.8 - 0.35 * ferre, -0.35, 0.02, -0.85 - 0.3 * ferre, -0.5)
			p.torse = _q(0.05 - 0.2 * ferre + souffle * 0.01, 0, 0)
			p.tete = _q(0.22 - 0.1 * ferre, 0.03 * sin(t * 0.5), 0)
		"peche_assis":
			var f := fmod(t + k * 13.0, 13.0)
			var ferre := smoothstep(9.2, 9.4, f) * (1.0 - smoothstep(9.6, 10.6, f))
			_assis(p, t, k)
			_bras(p, "d", -0.5 - 0.4 * ferre, -0.1, 0.02, -0.85 - 0.35 * ferre, -0.35)
			_bras(p, "g", -0.65 - 0.35 * ferre, -0.35, 0.02, -0.75 - 0.3 * ferre, -0.5)
			p.torse = _q(0.1 - 0.22 * ferre + souffle * 0.01)
			p.tete = _q(0.16, 0.04 * sin(t * 0.4), 0)
		"assis":
			_assis(p, t, k)
			for c in ["g", "d"]:
				_bras(p, c, -0.42, 0.0, 0.1, -0.72, -0.3)
			p.torse = _q(0.08 + souffle * 0.012)
		"balaie":
			var a := sin(t * 2.3)
			p.torse = _q(0.2, 0.28 * a, 0)
			p.tete = _q(0.25, -0.2 * a, 0)
			_bras(p, "d", -0.65 - 0.1 * a, -0.1, 0.05, -1.0, -0.45)
			_bras(p, "g", -0.75 + 0.12 * a, -0.2, 0.05, -0.45, -0.4)
			p.bassin += Vector3(0.03 * a, -0.01, 0)
		"bine":
			# il lève la houe, puis l'abat
			var c := fmod(t * 0.62 + k, 1.0)
			var leve := smoothstep(0.0, 0.5, c) * (1.0 - smoothstep(0.58, 0.7, c))
			p.torse = _q(0.42 - 0.42 * leve, 0, 0)
			p.tete = _q(0.12, 0, 0)
			_bras(p, "d", -0.75 - 1.15 * leve, -0.15, 0.02, -0.55 - 0.45 * leve, -0.4)
			_bras(p, "g", -0.95 - 1.1 * leve, -0.3, 0.02, -0.35 - 0.45 * leve, -0.45)
			p.cuisse_g = _q(-0.22, 0.1, 0.03)
			p.jambe_g = _q(0.2)
			p.cuisse_d = _q(0.18, -0.1, -0.03)
			p.jambe_d = _q(0.1)
			p.bassin = Vector3(0, -0.03 - 0.02 * (1.0 - leve), 0)
		"porte":
			for c in ["g", "d"]:
				_bras(p, c, -0.55, -0.12, 0.06, -0.95, -0.12)
			p.torse = _q(-0.09)
		"mefiant":                            # Gérard : voûté, les mains dans la doudoune, l'œil partout
			for c in ["g", "d"]:
				_bras(p, c, -0.12, -0.1, 0.1, -1.05, -0.8, 0.2)
			p.torse = _q(0.2 + souffle * 0.02)
			p.tete = _q(-0.02, 0.55 * sin(t * 0.9) * smoothstep(-0.2, 0.5, sin(t * 0.37)), 0)
		"seau_en_main":                       # l'employé du FKC : le seau contre le ventre, il se dandine
			var a := sin(t * 2.6)
			for c in ["g", "d"]:
				_bras(p, c, -0.42, 0.0, 0.06, -1.15, -0.45)
			p.bassin = Vector3(0.025 * a, -0.008 * absf(a), 0)
			p.hanches = _q(0, 0, 0.045 * a)
			p.torse = _q(-0.04 + souffle * 0.012, 0, -0.06 * a)
			p.tete = _q(0.0, 0.1 * sin(t * 0.8), 0.05 * a)
		"skate_tire":                         # Gérard en skate, l'arme à la hanche
			var a := sin(t * 3.1)
			p.bassin = Vector3(0, -0.16 + 0.02 * a, 0)
			p.hanches = _q(0.05, 0.35, 0.05 * a)
			p.torse = _q(0.2, -0.3, 0.05 * a)
			p.tete = _q(-0.12, -0.05, 0)
			p.cuisse_g = _q(-0.75, 0.1, 0.22)
			p.jambe_g = _q(1.15)
			p.pied_g = _q(-0.4)
			p.cuisse_d = _q(-0.55, -0.1, -0.24)
			p.jambe_d = _q(1.1)
			p.pied_d = _q(-0.5)
			_bras(p, "d", -0.25, -0.1, 0.08, -1.25, -0.35)
			_bras(p, "g", -0.75, -0.2, 0.02, -0.75, -0.75)
		"adosse":
			p.bassin = Vector3(0, -0.03, -0.05)
			p.hanches = _q(-0.13)
			p.torse = _q(0.02 + souffle * 0.012)
			p.tete = _q(0.14, 0.2 * sin(t * 0.3 + k * 8.0), 0)
			_bras(p, "g", -0.34, -0.1, 0.1, -1.16, -1.35)
			_bras(p, "d", -0.44, -0.1, 0.1, -1.18, -1.3)
			p.cuisse_d = _q(-0.75, -0.05, -0.02)
			p.jambe_d = _q(1.35)
			p.pied_d = _q(-0.4)
	return p


static func _assis(p: Dictionary, t: float, k: float) -> void:
	p.bassin = Vector3(0, -0.4, 0)
	for c in ["g", "d"]:
		var s := 1.0 if c == "g" else -1.0
		p["cuisse_" + c] = _q(-1.45, 0.16 * s, 0)
		p["jambe_" + c] = _q(1.4 + 0.05 * sin(t * 1.2 + k * 4.0 + s))
		p["pied_" + c] = _q(0.05)


## La marche : u = distance parcourue (m), vif = 0 à l'arrêt, 1 au pas. Droite, souple, les bras à l'opposé des jambes.
static func marche(u: float, t: float, k := 0.3, charge := false, ample := 1.0) -> Dictionary:
	var p := _base(t, k)
	var f := u / PAS * TAU
	var s := sin(f)
	var c := cos(f)
	p.bassin = Vector3(-c * 0.014, -0.022 + 0.02 * absf(c), 0)
	p.hanches = _q(0.02, -s * 0.09, c * 0.03)
	p.torse = _q(0.025, s * 0.17, -c * 0.035)
	p.tete = _q(0.0, -s * 0.07, 0)
	for x in [["g", s, c], ["d", -s, -c]]:
		var co: String = x[0]
		var cs := 1.0 if co == "g" else -1.0
		var avance: float = x[1]
		var va: float = x[2]                 # > 0 : la jambe passe devant, genou plié
		var cuisse := (-0.42 * avance - 0.06) * ample
		var genou := 0.1 + 0.95 * pow(maxf(va * 0.85 - avance * 0.35, 0.0), 1.4) + 0.12 * maxf(avance, 0.0) * maxf(-va, 0.0)
		genou = lerpf(0.05, genou, ample)
		p["cuisse_" + co] = _q(cuisse, 0.05 * cs, 0.0)
		p["jambe_" + co] = _q(genou)
		p["pied_" + co] = _q(-(cuisse + genou) * 0.55 + 0.32 * maxf(-avance, 0.0) - 0.1)
		if charge:
			_bras(p, co, -0.55, -0.12, 0.06, -0.95, -0.12)
		else:
			_bras(p, co, 0.36 * avance + 0.02, 0.0, 0.06, -0.28 - 0.22 * maxf(-avance, 0.0), -0.12)
	return p
