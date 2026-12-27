class_name Manies
extends RefCounted
## Ce que chacun fait de ses mains quand il ne fait « rien » : un geste à lui, de temps en temps, par-dessus sa posture (Postures).
## Maud pétrit, Isaure frappe la pierre, Zélie cherche une étoile, Pip saute sur place, Gérard se croit suivi… Les passants piochent
## dans les gestes de tout le monde. Quand le héros arrive, chacun le salue à sa façon.
## u va de 0 à 1 pendant le geste ; le fondu d'entrée et de sortie est fait par Habitant.

## modèle -> [ses gestes], son salut
const DE := {
	"maud": [["petrit", "tablier", "gouter"], "coucou"],
	"anselme": [["front", "dos_craque", "epaule"], "chapeau"],
	"isaure": [["taille", "taille", "souffle_mains"], "poing"],
	"odilon": [["registre", "registre", "barbe"], "incline"],
	"zelie": [["etoile", "longue_vue", "calcule"], "coucou"],
	"berthe": [["guette", "guette", "garde_a_vous"], "garde_a_vous"],
	"pip": [["saute", "avion", "saute"], "grand_coucou"],
	"colin": [["trottine", "lacet", "montre"], "coucou"],
	"ysolde": [["cueille", "sent"], "incline"],
	"vieil": [["dos_craque", "barbe", "bougonne"], "chapeau"],
	"fillette": [["saute", "tourne", "avion"], "grand_coucou"],
	"marchande": [["crie", "compte", "tablier"], "coucou"],
	"paysan": [["front", "epaule", "dos_craque"], "chapeau"],
	"paysanne": [["front", "tablier", "rit"], "coucou"],
	"passant": [["montre", "tete", "baille", "pied"], "chapeau"],
	"passante": [["rit", "tete", "compte", "pied"], "coucou"],
	"pecheur": [["front"], "coucou"], "pecheuse": [["front"], "coucou"],
	"employe_fkc": [["crie", "seau", "danse", "essuie", "crie"], "grand_coucou"],
	"gerard": [["derriere", "col", "accuse", "derriere"], "accuse"],
}
const ORDINAIRES := ["tete", "baille", "montre", "pied", "rit", "dos_craque", "telephone_agace", "epaule"]
const DUREES := {"petrit": 4.5, "taille": 4.0, "registre": 5.0, "guette": 5.0, "longue_vue": 4.0, "trottine": 3.2, "danse": 5.0, "saute": 2.4, "crie": 3.0, "seau": 3.0,
	"derriere": 3.6, "cueille": 3.6, "essuie": 3.5, "lacet": 3.4, "avion": 3.6, "tourne": 2.0, "etoile": 4.0, "calcule": 3.5, "compte": 3.2,
	"coucou": 1.9, "grand_coucou": 2.3, "chapeau": 1.7, "incline": 1.9, "poing": 1.6, "garde_a_vous": 2.2, "accuse": 2.4}


static func des(modele: String, bas := false) -> Array:
	return [ORDINAIRES, "coucou"] if bas or not DE.has(modele) else DE[modele]


static func duree(nom: String) -> float:
	return DUREES.get(nom, 2.8)


static func _pic(u: float, a: float, b: float) -> float:
	return smoothstep(a, a + 0.12, u) * (1.0 - smoothstep(b - 0.12, b, u))


static func _tete(p: Dictionary, x: float, y := 0.0, z := 0.0) -> void:
	p.tete = Postures._q(x, y, z)


static func _torse(p: Dictionary, x: float, y := 0.0, z := 0.0) -> void:
	p.torse = Postures._q(x, y, z)


## Plie les deux genoux de h mètres (0 à 0,4)
static func _accroupir(p: Dictionary, h: float) -> void:
	var a := acos(clampf(1.0 - h / 0.72, -1.0, 1.0))
	p.bassin = Vector3((p.bassin as Vector3).x, -h, 0)
	for c in ["g", "d"]:
		var s := 1.0 if c == "g" else -1.0
		p["cuisse_" + c] = Postures._q(-a, 0.12 * s, 0.05 * s)
		p["jambe_" + c] = Postures._q(a * 2.0)
		p["pied_" + c] = Postures._q(-a)


## La pose du geste « nom », à la part u de sa durée ; p est la pose de repos du moment, qu'on modifie
static func poser(nom: String, u: float, t: float, p: Dictionary) -> Dictionary:
	var s := u * duree(nom)                   # secondes écoulées
	match nom:
		"petrit":                              # les deux poings dans la pâte, l'un après l'autre
			var a := sin(s * 5.0)
			Postures._bras(p, "g", -0.75 - 0.22 * a, -0.1, 0.06, -0.75 + 0.3 * a, -0.25)
			Postures._bras(p, "d", -0.75 + 0.22 * a, -0.1, 0.06, -0.75 - 0.3 * a, -0.25)
			_torse(p, 0.24 + 0.05 * absf(a), 0.09 * a)
			_tete(p, 0.24)
		"tablier":                             # elle s'essuie les mains, de haut en bas
			var a := sin(s * 7.0)
			for c in ["g", "d"]:
				Postures._bras(p, c, -0.35 + 0.12 * a, -0.1, 0.02, -1.0 + 0.25 * a, -0.55)
			_tete(p, 0.3)
		"gouter":                              # un doigt dans la crème
			var k := _pic(u, 0.2, 0.75)
			Postures._bras(p, "d", lerpf(-0.6, -0.95, k), 0.0, 0.08, lerpf(-0.6, -2.25, k), -0.45)
			_tete(p, lerpf(0.3, -0.12, k), 0, 0.12 * k)
		"front":                               # il s'éponge le front
			var k := _pic(u, 0.05, 0.95)
			Postures._bras(p, "d", -1.25 * k, 0.0, 0.05 + 0.35 * k, -0.2 - 1.95 * k, -0.7 + 0.35 * sin(s * 5.0) * k)
			_tete(p, -0.08)
			_torse(p, -0.06)
		"dos_craque":                          # les mains aux reins, il se cambre
			var k := _pic(u, 0.1, 0.9)
			for c in ["g", "d"]:
				Postures._bras(p, c, 0.35 * k, -0.35, 0.05 + 0.4 * k, -0.2 - 1.2 * k, -0.95 * k)
			_torse(p, -0.32 * k, 0, 0.05 * sin(s * 3.0) * k)
			_tete(p, -0.35 * k)
		"epaule":                              # il fait rouler une épaule
			var a := s * 4.5
			Postures._bras(p, "g", 0.35 * sin(a), 0, 0.15 + 0.12 * cos(a), -0.35)
			Postures._bras(p, "d", -0.55, -0.1, 0.02, -1.95, -1.0)
			_torse(p, -0.02, 0, 0.05 * sin(a))
			_tete(p, 0.05, 0.25, 0.14)
		"taille":                              # le burin à gauche, la massette à droite
			var c := fmod(s * 1.7, 1.0)
			var leve := smoothstep(0.0, 0.55, c) * (1.0 - smoothstep(0.62, 0.74, c))
			Postures._bras(p, "g", -0.85, -0.2, 0.02, -0.9, -0.55)
			Postures._bras(p, "d", -0.75 - 0.75 * leve, -0.1, 0.08 + 0.15 * leve, -0.95 - 0.75 * leve, -0.35)
			_torse(p, 0.2 - 0.07 * leve, -0.12 * leve)
			_tete(p, 0.24)
		"souffle_mains":
			for c in ["g", "d"]:
				Postures._bras(p, c, -0.75, 0.0, 0.0, -2.1, -0.62 + 0.1 * sin(s * 12.0))
			_tete(p, 0.2)
		"poing":                               # le poing sur le cœur
			Postures._bras(p, "d", -0.5, -0.1, 0.05, -1.95, -0.95)
			_tete(p, 0.16 * _pic(u, 0.25, 0.8))
		"registre":                            # un gros livre ouvert sur l'avant-bras ; il suit la ligne du doigt, puis tourne la page
			var x := fmod(s, 2.5) / 2.5
			var page := smoothstep(0.78, 0.9, x) * (1.0 - smoothstep(0.92, 1.0, x))
			Postures._bras(p, "g", -0.62, -0.1, 0.02, -1.25, -0.6)
			Postures._bras(p, "d", -0.72, 0.0, 0.05 + 0.25 * page, -1.2, -0.85 + 0.6 * x - 0.9 * page)
			_tete(p, 0.4, 0.16 - 0.26 * x)
		"barbe":
			Postures._bras(p, "d", -0.62, 0.0, 0.05, -2.0 + 0.12 * sin(s * 4.0), -0.5)
			_tete(p, 0.08, 0.1, 0.08)
		"etoile":                              # elle montre quelque chose, là-haut
			var k := _pic(u, 0.05, 0.95)
			Postures._bras(p, "d", -2.35 * k, 0.0, 0.1, -0.12, 0.0)
			Postures._bras(p, "g", -0.1, -0.35, 0.38, -1.3, -0.9)
			_tete(p, -0.55 * k, -0.1 + 0.18 * sin(s * 1.3))
			_torse(p, -0.14 * k)
		"longue_vue":
			Postures._bras(p, "d", -1.2, 0.0, 0.05, -2.0, -0.35)
			Postures._bras(p, "g", -1.5, -0.1, 0.02, -0.85, -0.55)
			_tete(p, -0.32, 0.35 * sin(s * 0.9))
			_torse(p, -0.1, 0.25 * sin(s * 0.9))
		"calcule":                             # sur ses doigts
			Postures._bras(p, "g", -0.7, 0.0, 0.05, -1.65, -0.35)
			Postures._bras(p, "d", -0.72, 0.0, 0.02, -1.6, -0.72 + 0.12 * absf(sin(s * 4.0)))
			_tete(p, 0.2 + 0.05 * sin(s * 4.0), 0.12)
		"guette":                              # la main en visière, d'un côté puis de l'autre
			Postures._bras(p, "g", -1.35, 0.0, 0.3, -2.0, -0.62)
			_tete(p, -0.04, 0.75 * sin(s * 1.25))
			_torse(p, 0.0, 0.3 * sin(s * 1.25))
		"garde_a_vous":
			var k := _pic(u, 0.05, 0.95)
			Postures._bras(p, "g", -1.2 * k, 0.0, 0.4 * k, -0.2 - 2.0 * k, -0.55 * k)
			_torse(p, -0.09)
			_tete(p, -0.05)
			for c in ["g", "d"]:
				p["cuisse_" + c] = Postures._q(0)
				p["jambe_" + c] = Postures._q(0)
		"saute":                               # à pieds joints, les bras en l'air
			var c := fmod(s / 0.6, 1.0)
			var air := sin(c * PI)
			_accroupir(p, 0.1 * (1.0 - air))
			p.bassin += Vector3(0, 0.26 * maxf(air - 0.25, 0.0), 0)
			for x in ["g", "d"]:
				Postures._bras(p, x, -0.3, 0.0, 0.5 + 1.7 * air, -0.4)
			_tete(p, -0.15)
		"avion":                               # les bras en ailes
			var a := sin(s * 2.4)
			for x in ["g", "d"]:
				Postures._bras(p, x, 0.0, 0.0, 1.5 + (0.3 * a if x == "g" else -0.3 * a), -0.05)
			_torse(p, 0.22, 0, 0.26 * a)
			_accroupir(p, 0.05)
			_tete(p, -0.1, 0, -0.1 * a)
		"tourne":
			p.hanches = Postures._q(0, u * TAU, 0)
			for x in ["g", "d"]:
				Postures._bras(p, x, 0.0, 0.0, 0.95 * _pic(u, 0.0, 1.0), -0.15)
		"trottine":                            # il ne tient pas en place
			var f := s * 9.0
			for x in [["g", sin(f)], ["d", -sin(f)]]:
				var l := maxf(x[1], 0.0)
				p["cuisse_" + x[0]] = Postures._q(-0.95 * l)
				p["jambe_" + x[0]] = Postures._q(1.45 * l)
				Postures._bras(p, x[0], 0.45 * float(x[1]), 0.0, 0.08, -1.5)
			p.bassin = Vector3(0, 0.035 * absf(cos(f)), 0)
			_torse(p, 0.08, 0.1 * sin(f))
		"lacet":                               # un genou à terre
			var k := _pic(u, 0.0, 1.0)
			p.bassin = Vector3(0, -0.4 * k, 0)
			p.cuisse_g = Postures._q(-1.55 * k, 0.1, 0)
			p.jambe_g = Postures._q(1.5 * k)
			p.cuisse_d = Postures._q(0.12 * k)
			p.jambe_d = Postures._q(1.65 * k)
			p.pied_d = Postures._q(0.5 * k)
			_torse(p, 0.62 * k)
			_tete(p, 0.3 * k)
			for x in ["g", "d"]:
				Postures._bras(p, x, -1.0 * k + 0.05 * sin(s * 9.0), 0, 0.02, -0.55, -0.4)
		"montre":
			Postures._bras(p, "g", -0.72, -0.1, 0.05, -1.6, -0.85)
			_tete(p, 0.36, 0.2)
			p.pied_d = Postures._q(-0.28 * maxf(sin(s * 9.0), 0.0))
		"cueille":                             # accroupie, elle cueille, puis respire le bouquet
			var k := smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.5, 0.7, u))
			_accroupir(p, 0.36 * k)
			_torse(p, 0.55 * k)
			Postures._bras(p, "d", lerpf(-0.95, -0.95, k), 0.0, 0.05, lerpf(-2.05, -0.25 - 0.2 * sin(s * 6.0), k), -0.45)
			_tete(p, lerpf(0.22, 0.15, k))
		"sent":
			Postures._bras(p, "d", -0.9, 0.0, 0.02, -2.1, -0.5)
			_tete(p, 0.22 - 0.2 * sin(u * PI), 0, 0.1)
			_torse(p, -0.1 * sin(u * PI))
		"bougonne":
			_tete(p, 0.1, 0.32 * sin(s * 6.0) * _pic(u, 0.05, 0.7))
			Postures._bras(p, "d", -0.55 - 0.15 * sin(s * 8.0), 0.0, 0.35, -1.3, 0.1)
		"crie":                                # les mains en porte-voix, puis « par ici ! »
			var k := smoothstep(0.55, 0.68, u)
			for x in ["g", "d"]:
				Postures._bras(p, x, -1.15, 0.0, 0.12, -2.0, -0.55)
			_torse(p, -0.12)
			_tete(p, -0.16, 0.4 * sin(s * 1.8))
			if k > 0.0:
				var v := sin(s * 9.0)
				var d := p.duplicate()
				Postures._bras(d, "d", -1.0, 0.0, 0.55, -1.3 - 0.5 * v, -0.2)
				Postures._bras(d, "g", -0.1, -0.35, 0.38, -1.3, -0.9)
				p = Mouvements.meler(p, d, k)
		"compte":                              # des pièces, d'une main dans l'autre
			Postures._bras(p, "g", -0.55, 0.0, 0.05, -1.3, -0.45)
			Postures._bras(p, "d", -0.6, 0.0, 0.05, -1.35 - 0.2 * absf(sin(s * 5.0)), -0.5)
			_tete(p, 0.38)
		"rit":
			var a := absf(sin(s * 9.0)) * _pic(u, 0.05, 0.9)
			Postures._bras(p, "d", -0.7, 0.0, 0.04, -2.1, -0.55)
			_torse(p, -0.1 + 0.09 * a)
			_tete(p, -0.18 + 0.08 * a, 0, 0.08)
			p.bassin += Vector3(0, -0.012 * a, 0)
		"tete":                                # il se gratte la tête
			Postures._bras(p, "d", -1.55, 0.0, 0.55, -2.15 + 0.14 * sin(s * 13.0), -0.3)
			_tete(p, 0.12, 0.12, -0.16)
		"baille":
			var k := _pic(u, 0.08, 0.92)
			Postures._bras(p, "d", -0.85 * k, 0.0, 0.05, -0.2 - 1.95 * k, -0.5 * k)
			Postures._bras(p, "g", -0.4 * k, 0.0, 0.1 + 1.9 * k, -0.4 - 0.5 * k)
			_torse(p, -0.18 * k)
			_tete(p, -0.32 * k)
		"pied":                                # il s'impatiente
			Postures._bras(p, "g", -0.34, -0.1, 0.1, -1.16, -1.35)
			Postures._bras(p, "d", -0.44, -0.1, 0.1, -1.18, -1.3)
			p.cuisse_d = Postures._q(-0.12, -0.2, -0.04)
			p.pied_d = Postures._q(-0.42 * maxf(sin(s * 10.0), 0.0))
			_tete(p, -0.05, 0.5 * sin(s * 1.1))
		"telephone_agace":
			Postures._bras(p, "d", -0.95, 0.0, 0.12, -2.05, -0.12)
			Postures._bras(p, "g", -0.4 - 0.2 * sin(s * 5.0), 0.0, 0.3, -1.1 - 0.3 * sin(s * 3.7), 0.1)
			_tete(p, 0.05 * sin(s * 5.0), 0.25 * sin(s * 1.6), 0.14)
		"essuie":                              # le comptoir
			var a := s * 4.0
			Postures._bras(p, "d", -0.85 + 0.14 * sin(a), -0.1, 0.12 + 0.2 * cos(a), -0.5, -0.2)
			Postures._bras(p, "g", -0.1, -0.35, 0.38, -1.3, -0.9)
			_torse(p, 0.22, 0.12 * cos(a))
			_tete(p, 0.26)
		"seau":                                # il brandit le seau comme un trophée
			var k := _pic(u, 0.1, 0.92)
			for x in ["g", "d"]:
				Postures._bras(p, x, -0.6 - 1.95 * k, 0.0, 0.02, -1.0 + 0.6 * k, -0.35)
			_tete(p, -0.35 * k)
			p.bassin += Vector3(0.03 * sin(s * 7.0), 0, 0)
			p.hanches = Postures._q(0, 0, 0.07 * sin(s * 7.0))
		"danse":                               # la danse du poulet : les coudes battent, puis il se déhanche
			var b := sin(s * 9.0)
			var k := smoothstep(0.48, 0.56, u)
			for x in ["g", "d"]:
				Postures._bras(p, x, -0.15, 0.0, lerpf(0.75 + 0.45 * b, 0.35, k), -2.1 + 0.6 * k, lerpf(-0.2, -0.9 + 0.5 * b * (1.0 if x == "g" else -1.0), k))
			_accroupir(p, 0.09 + 0.06 * absf(b))
			p.hanches = Postures._q(0, 0.3 * sin(s * 4.5) * k, 0.12 * b)
			_tete(p, 0.18 * b, 0, 0)
		"derriere":                            # Gérard : on le suit, il en est sûr
			var k := sin(u * TAU)
			_torse(p, 0.24, 0.65 * k)
			_tete(p, 0.0, 0.95 * k)
			_accroupir(p, 0.09)
			Postures._bras(p, "g", -0.5, 0.0, 0.05, -1.9, -0.7)
			Postures._bras(p, "d", -0.45, 0.0, 0.05, -1.8, -0.75)
		"col":                                 # il remonte son col et rentre la tête
			for x in ["g", "d"]:
				Postures._bras(p, x, -0.85, 0.0, 0.18, -2.15, -0.42)
			_tete(p, 0.32, 0.5 * sin(s * 3.0))
			_torse(p, 0.16)
		"accuse":                              # « c'est VOUS »
			var v := 0.09 * sin(s * 16.0)
			Postures._bras(p, "d", -1.5 + v, 0.0, 0.05, -0.1)
			Postures._bras(p, "g", -0.1, -0.35, 0.38, -1.3, -0.9)
			_torse(p, 0.2, 0.25)
			_tete(p, -0.05, -0.12 + v)
			p.cuisse_g = Postures._q(-0.4, 0.1, 0)
			p.jambe_g = Postures._q(0.4)
			p.cuisse_d = Postures._q(0.25)
		"coucou":
			Postures._bras(p, "d", -0.45, 0.0, 1.9, -0.6)
			p.avbras_d = Postures._q(-0.35, 0, 0.42 * sin(s * 10.0) - 0.45)
			_tete(p, -0.04, 0, -0.1)
		"grand_coucou":                        # les deux bras, sur la pointe des pieds
			var a := sin(s * 9.0)
			for x in ["g", "d"]:
				Postures._bras(p, x, -0.2, 0.0, 2.3 + 0.35 * (a if x == "g" else -a), -0.2)
			p.bassin += Vector3(0, 0.03 * absf(a), 0)
			_tete(p, -0.14)
		"chapeau":                             # deux doigts au bord du chapeau
			var k := _pic(u, 0.05, 0.95)
			Postures._bras(p, "d", -1.3 * k, 0.0, 0.05 + 0.4 * k, -0.2 - 2.0 * k, -0.35 * k)
			_tete(p, 0.24 * _pic(u, 0.25, 0.8))
			_torse(p, 0.08 * _pic(u, 0.25, 0.8))
		"incline":
			var k := _pic(u, 0.05, 0.9)
			_torse(p, 0.45 * k)
			_tete(p, 0.25 * k)
			Postures._bras(p, "d", -0.45 * k, 0.0, 0.05, -0.2 - 1.75 * k, -0.95 * k)
	return p
