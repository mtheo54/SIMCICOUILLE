class_name Figurants
extends RefCounted
## Les gens sans histoire du monde du dessus : pêcheurs au bord de l'eau, paysans aux champs, voyageurs sur les routes,
## bavards, balayeurs et enfants en ville. Placés par la graine du monde : chacun trouve les mêmes aux mêmes endroits.

static func installer(hab: Habitants, gen: GenMonde) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = gen.graine + 811
	_pecheurs(hab, gen, r)
	_paysans(hab, gen, r)
	_voyageurs(hab, gen, r)
	_en_ville(hab, gen, r)


static func _un(hab: Habitants, gen: GenMonde, r: RandomNumberGenerator, modele: String, p: Vector2, cap: float, mots: Array, posture := "") -> Habitant:
	var f := {"nom": "", "modele": modele, "couleur": Color.WHITE, "voix": r.randf_range(260.0, 620.0), "petit": r.randf_range(0.93, 1.05) * (0.72 if modele in ["fillette", "pip"] else 1.0), "mots": mots}
	if posture != "":
		f["posture"] = posture
	var h := Habitant.new().preparer("figurant%d" % hab.passants.size(), f, gen)
	hab.add_child(h)
	h.global_position = Vector3(p.x, gen.hauteur(p.x, p.y), p.y)
	h.poste = h.global_position
	h.face = cap
	h.rotation.y = cap
	hab.passants.append(h)
	return h


## Une berge : les pieds au sec, l'eau assez profonde devant. Renvoie [place, cap] ou rien.
static func berge(gen: GenMonde, p: Vector2) -> Array:
	var h := gen.hauteur(p.x, p.y)
	if h < GenMonde.NIVEAU_EAU + 0.2 or h > GenMonde.NIVEAU_EAU + 1.5 or gen.pente(p.x, p.y) > 0.55:
		return []
	var mieux := []
	var fond := GenMonde.NIVEAU_EAU - 0.35
	for k in 12:
		var a := k * TAU / 12.0
		var d := Vector2(sin(a), cos(a))
		var y := maxf(gen.hauteur(p.x + d.x * 5.5, p.y + d.y * 5.5), gen.hauteur(p.x + d.x * 7.0, p.y + d.y * 7.0))
		if y < fond and gen.hauteur(p.x + d.x * 2.5, p.y + d.y * 2.5) < h + 0.25:
			fond = y
			mieux = [p, a]
	return mieux


static func _pecheurs(hab: Habitants, gen: GenMonde, r: RandomNumberGenerator) -> void:
	var pris: Array[Vector2] = []
	for essai in 9000:
		if pris.size() >= 18:
			break
		var p := Vector2.from_angle(r.randf() * TAU) * sqrt(r.randf()) * (360.0 if essai < 5000 else 620.0)
		var b := berge(gen, p)
		if b.is_empty() or pris.any(func(q: Vector2) -> bool: return q.distance_to(p) < 26.0):
			continue
		pris.append(p)
		# souvent seul, parfois à deux, épaule contre épaule ou presque
		var cote := Vector2(cos(b[1]), -sin(b[1]))
		for k in (2 if r.randf() < 0.35 else 1):
			var q := p + cote * 2.1 * k
			if k > 0 and berge(gen, q).is_empty():
				continue
			var h := _un(hab, gen, r, ["pecheur", "pecheuse", "pecheur", "vieil", "pecheuse"][r.randi() % 5], q, b[1], Paroles.PECHEURS, "peche_assis" if r.randf() < 0.45 else "peche")
			h.prendre("canne", GenMonde.NIVEAU_EAU, r.randf_range(4.8, 6.2))
			h.solide()


static func _paysans(hab: Habitants, gen: GenMonde, r: RandomNumberGenerator) -> void:
	var n := 0
	var pris: Array[Vector2] = []
	for essai in 4000:
		if n >= 9:
			break
		var p := Vector2.from_angle(r.randf() * TAU) * r.randf_range(GenMonde.R_VILLE, 330.0)
		if gen.marque[gen.idx(p.x, p.y)] != 4 or gen.pente(p.x, p.y) > 0.3 or pris.any(func(q: Vector2) -> bool: return q.distance_to(p) < 14.0):
			continue
		pris.append(p)
		n += 1
		var h := _un(hab, gen, r, ["paysan", "paysanne", "paysan", "anselme"][r.randi() % 3], p, r.randf() * TAU, Paroles.PAYSANS, "bine" if n % 3 else "hanche")
		if n % 3:
			h.prendre("houe")


static func _voyageurs(hab: Habitants, gen: GenMonde, r: RandomNumberGenerator) -> void:
	for ligne: Array in gen.routes:
		if ligne.size() < 10:
			continue
		for k in 2:
			var a := r.randi_range(1, maxi(ligne.size() - 9, 1))
			var pts := []
			for i in range(a, mini(a + r.randi_range(8, 16), ligne.size() - 1)):
				var d := ((ligne[i + 1] as Vector2) - (ligne[i] as Vector2)).normalized()
				pts.append((ligne[i] as Vector2) + Vector2(-d.y, d.x) * (1.2 if k else -1.2))
			if pts.size() < 2:
				continue
			var h := _un(hab, gen, r, ["colin", "marchande", "passant", "paysanne", "vieil", "paysan"][r.randi() % 6], pts[0], 0.0, Paroles.VOYAGEURS)
			h.trajet = pts
			h.vitesse = r.randf_range(1.0, 1.35)
			if h.fiche.modele in ["passant", "paysan", "paysanne"] and r.randf() < 0.6:
				h.charge = true
				h.prendre("caisse")


static func _en_ville(hab: Habitants, gen: GenMonde, r: RandomNumberGenerator) -> void:
	# des bavards, deux par deux, autour de la place et dans les rues
	var coins: Array = [Vector2(7.5, 25.0), Vector2(-11.0, 14.0)]
	for i in mini(gen.rues.size(), 5):
		var a: Vector2 = gen.rues[i][0]
		var b: Vector2 = gen.rues[i][1]
		coins.append(a.lerp(b, r.randf_range(0.45, 0.8)) + ((b - a).normalized().orthogonal() * (1.4 if i % 2 else -1.4)))
	for i in coins.size():
		var a := r.randf() * TAU
		var d := Vector2(sin(a), cos(a)) * 0.62
		var m: Vector3 = hab._place(coins[i])
		var c := Vector2(m.x, m.z)
		if c.distance_to(coins[i]) > 4.0 or hab.gens.values().any(func(x: Habitant) -> bool: return x.global_position.distance_to(m) < 4.0):
			continue
		for k in 2:
			var h := _un(hab, gen, r, ["marchande", "vieil", "paysan", "passante", "passant", "paysanne"][(i * 2 + k + r.randi() % 2) % 6], c + d * (1.0 if k else -1.0), a + (PI if k else 0.0), Paroles.PASSANTS, "parle" if k else "ecoute")
			h.duo = k + 1
			h.solide()
	# deux balayeurs
	for i in 2:
		var q: Vector3 = hab._place(Vector2(18.0, 9.0) if i else Vector2(-17.0, 27.0))
		var h := _un(hab, gen, r, "vieil" if i else "marchande", Vector2(q.x, q.z), r.randf() * TAU, Paroles.PASSANTS, "balaie")
		h.prendre("balai")
		h.solide()
	# les enfants se courent après autour de la place
	var rond := []
	for k in 14:
		var q := Vector2(0, 18) + Vector2.from_angle(k * TAU / 13.0) * 7.6
		if hab._vide(Vector3(q.x, gen.hauteur(q.x, q.y), q.y), 0.35):
			rond.append(q)
	if rond.size() > 6:
		for k in 3:
			var t := rond.slice(k * 2) + rond.slice(0, k * 2)
			var h := _un(hab, gen, r, ["fillette", "pip", "fillette"][k], t[0], 0.0, ["Attrape-moi !", "C'est toi le loup !", "On joue aux robots. Je sais pas ce que c'est, un robot.", "Pip triche !"])
			h.trajet = t
			h.vitesse = 2.7 - 0.15 * k
