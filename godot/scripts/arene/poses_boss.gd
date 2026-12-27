class_name PosesBoss
extends RefCounted
## Jeu d'acteur des boss à pattes : lourds, lents à armer, brusques à frapper.


static func _c(a: float, b: float, c: float, d: float, x: float) -> float:
	return smoothstep(a, b, x) * (1.0 - smoothstep(c, d, x))


static func animer(b: Boss, vit: float) -> void:
	var p := b.pantin
	p.tour = Vector3.ZERO
	p.leve = Vector3.ZERO
	p.pivot = 0.0
	p.penche_cible = Vector3.ZERO
	if b.has_method("animer"):              # un corps fait par code se meut lui-même
		b.call("animer", vit)
	elif b.espece == "kitsune":
		_kitsune(b, p, vit)
	else:
		_titan(b, p, vit)


static func _titan(b: Boss, p: Pantin, vit: float) -> void:
	var t := b._t
	var a := b._at
	# grandes enjambées lentes ; la phase s'accumule pour que chaque pied tombe juste
	b._phase += (t - b._t_phase) * (1.6 + vit * 1.3 / b._g)
	b._t_phase = t
	var pas := sin(b._phase)
	var marche := clampf(vit / 2.5, 0.0, 1.0)
	var cote := signf(cos(b._phase))
	if cote != b._cote:
		b._cote = cote
		if marche > 0.5 and b.action == "":
			b.pas_lourd(cote)
	var arbre := 1.0 if b.espece == "chene" else 0.0
	# au repos il se balance d'un pied sur l'autre, voûté, les bras lourds ; en marche tout le poids passe d'une jambe à l'autre
	var repos := 1.0 - marche
	var balance := sin(t * 0.8) * repos
	var cr := Vector3(0.08 * marche + 0.13 * repos * (1.0 - arbre), pas * 0.12 * marche + balance * 0.07, pas * 0.13 * marche + balance * 0.05)
	var cd := Vector3(0, absf(cos(b._phase)) * 0.18 * marche + sin(t * 1.5) * 0.04, 0)
	var tete := Vector3(sin(t * 1.5) * 0.04 - 0.08 * repos, -pas * 0.12 * marche + sin(t * 0.55) * 0.22 * repos, -balance * 0.05)
	var bg := Vector3(pas * 0.5 * marche - (0.2 + balance * 0.08) * repos, 0, 0.1 + sin(t * 1.5) * 0.03)
	var bd := Vector3(-pas * 0.5 * marche - (0.12 - balance * 0.08) * repos, 0, -0.08 - sin(t * 1.5 + 0.6) * 0.03)
	# coudes : toujours un peu pliés, davantage quand le bras revient vers l'avant
	var ag := Vector3(-0.34 - 0.3 * maxf(-pas, 0.0) * marche - sin(t * 1.5) * 0.03, 0, 0)
	var ad := Vector3(-0.42 - 0.3 * maxf(pas, 0.0) * marche - sin(t * 1.5 + 0.6) * 0.03, 0, 0)
	var tenus := false                        # vrai : la pose fixe elle-même ses coudes
	var pg := Vector3(-pas * 0.6 * marche, 0, 0)
	var pd := Vector3(pas * 0.6 * marche, 0, 0)
	var ce := Vector3(1.0, 1.0 + sin(t * 1.5) * 0.015, 1.0)
	var arme := 0.0
	var frappe := 0.0
	if b.etat == "dort":
		# assis, tête basse, il ronfle
		var r := sin(t * 1.1)
		cr = Vector3(0.28 + r * 0.03, 0, 0)
		cd = Vector3(0, -0.75 * (1.0 - arbre * 0.8), 0)
		tete = Vector3(0.5 + r * 0.05, 0, 0.12)
		ce = Vector3(1.0 + r * 0.02, 1.0 + r * 0.03, 1.0 + r * 0.02)
		bg = Vector3(-0.35, 0, 0.12)
		bd = Vector3(-0.25, 0, -0.1)
		ag = Vector3(-0.7, 0, 0.25)
		ad = Vector3(-0.55, 0, -0.2)
		tenus = true
		pg = Vector3(-1.2 * (1.0 - arbre), 0, -0.2)
		pd = Vector3(-1.2 * (1.0 - arbre), 0, 0.2)
	elif b.etat == "agonie":
		var k := smoothstep(0.0, 1.0, b._fin_t)
		p.tour = Vector3(-0.5 * k, 0, sin(t * 30.0) * 0.05)
		tete = Vector3(-0.6 * k, sin(t * 24.0) * 0.2, 0)
		bg = Vector3(-1.9 * k, 0, 0.25 * k)
		bd = Vector3(-0.3 * k, 0, 0.45 * k)
		ag = Vector3(-1.5 * k, 0, 0)
		ad = Vector3(-0.7 * k, 0, 0)
		tenus = true
	elif b._cri > 0.0:
		# rugissement en deux temps : il se ramasse, bras repliés, puis jette le buste en avant. Jamais les bras en croix.
		var u := 1.6 - b._cri
		var sort := 1.0 - smoothstep(1.3, 1.6, u)
		var prend := smoothstep(0.0, 0.28, u) * (1.0 - smoothstep(0.34, 0.5, u))
		var jette := smoothstep(0.36, 0.52, u) * sort
		var tr := sin(t * 38.0) * jette
		tenus = true
		cr = cr * sort + Vector3(-0.22 * prend + 0.34 * jette, 0.16 * prend - 0.12 * jette, tr * 0.02)
		cd = Vector3(0, 0.08 * prend - 0.22 * jette, 0)
		tete = Vector3(0.25 * prend - 0.62 * jette, -0.12 * jette + tr * 0.05, 0.1 * jette)
		ce = Vector3.ONE * (1.0 + 0.06 * prend + 0.04 * jette)
		pg = Vector3(-0.3 * jette, 0, -0.1 * jette)
		pd = Vector3(0.22 * jette, 0, 0.1 * jette)
		match b.espece:
			"roi_gobelin":
				# la massue brandie, l'autre poing serré contre lui
				bd = Vector3(-0.9 * prend - 2.45 * jette, 0, 0.12 * jette)
				ad = Vector3(-0.9 * prend - 0.75 * jette + tr * 0.04, 0, 0)
				bg = Vector3(0.4 * prend - 0.15 * jette, 0, 0.1)
				ag = Vector3(-1.5 * prend - 1.55 * jette, 0, 0)
			"chene":
				# une branche levée, l'autre qui racle le sol
				bg = Vector3(-0.6 * prend - 2.05 * jette, 0, 0.1)
				ag = Vector3(-0.8 * prend - 0.5 * jette + tr * 0.05, 0, 0)
				bd = Vector3(-0.5 * prend - 0.35 * jette, 0, -0.05)
				ad = Vector3(-0.8 * prend - 0.45 * jette, 0, 0)
			_:
				# les griffes ouvertes devant lui, une plus haute que l'autre
				bg = Vector3(0.5 * prend - 0.95 * jette, 0, 0.16 * prend - 0.24 * jette)
				ag = Vector3(-1.5 * prend - 0.75 * jette + tr * 0.05, 0, 0)
				bd = Vector3(0.35 * prend - 0.35 * jette, 0, -0.16 * prend + 0.34 * jette)
				ad = Vector3(-1.4 * prend - 1.2 * jette - tr * 0.05, 0, 0)
	else:
		match b.action:
			"massue":
				arme = _c(0.05, 0.5, 0.8, 0.92, a)
				frappe = _c(0.82, 0.93, 1.35, 1.9, a)
			"poing":
				arme = _c(0.05, 0.6, 0.9, 1.02, a)
				frappe = _c(0.92, 1.03, 1.4, 1.9, a)
			"poings":
				var k := fmod(maxf(a - 0.1, 0.0), 0.5) / 0.5
				var gauche := int(maxf(a - 0.1, 0.0) / 0.5) % 2 == 0
				var e := _c(0.0, 0.5, 0.75, 0.9, k) if a < 1.8 else 0.0
				var f := 1.0 - smoothstep(0.0, 0.45, k) if a > 0.6 and a < 1.8 else 0.0
				bg = Vector3(-2.7 * (e if gauche else 0.0) - 0.9 * (f if not gauche else 0.0), 0, -0.2)
				bd = Vector3(-2.7 * (e if not gauche else 0.0) - 0.9 * (f if gauche else 0.0), 0, 0.2)
				cr = Vector3(0.35 * f - 0.15 * e, (0.3 if gauche else -0.3) * (e - f), 0)
			"saut":
				var plie := _c(0.0, 0.35, 0.5, 0.6, a)
				var vole := _c(0.5, 0.65, 1.25, 1.42, a)
				var ecrase := _c(1.4, 1.46, 1.65, 2.0, a)
				cr = Vector3(0.35 * plie - 0.25 * vole + 0.3 * ecrase, 0, 0)
				cd = Vector3(0, -0.55 * plie - 0.5 * ecrase, 0)
				ce = Vector3(1.0 + 0.12 * (plie + ecrase), 1.0 - 0.16 * (plie + ecrase) + 0.08 * vole, 1.0 + 0.12 * (plie + ecrase))
				bg = Vector3(0.8 * plie - 2.8 * vole - 0.6 * ecrase, 0, -0.5 * ecrase)
				bd = Vector3(0.8 * plie - 2.8 * vole - 0.6 * ecrase, 0, 0.5 * ecrase)
				pg = Vector3(-0.6 * plie - 1.0 * vole - 0.5 * ecrase, 0, 0)
				pd = Vector3(-0.6 * plie - 0.5 * vole - 0.5 * ecrase, 0, 0)
			"joute":
				# la lance baissée, le buste couché dessus ; il traverse, puis se redresse
				var k := fmod(maxf(a - 0.15, 0.0), 1.25)
				var va := a > 0.15 and a < b._ad - 0.1
				var vise := _c(0.0, 0.3, 0.68, 0.76, k) if va else 0.0
				var file := _c(0.7, 0.78, 1.0, 1.2, k) if va else 0.0
				bd = Vector3(-0.75 * vise - 1.05 * file, 0, 0.05)
				ad = Vector3(-0.5 * vise - 0.25 * file, 0, 0)
				bg = Vector3(0.5 * vise + 0.9 * file, 0, -0.35 * file)
				tenus = true
				cr = Vector3(-0.12 * vise + 0.5 * file, 0.25 * vise, 0)
				cd = Vector3(0, -0.15 * vise, 0)
				tete = Vector3(-0.3 * file, 0, sin(t * 22.0) * 0.05 * vise)
				pg = Vector3(-0.5 * vise + 0.8 * file, 0, 0)
				pd = Vector3(0.4 * vise - 0.8 * file, 0, 0)
			"horde", "pics", "racines", "ronces", "pillage", "partage":
				# il lève les bras, puis martèle le sol des deux poings
				var leve := _c(0.0, 0.4, 0.5, 0.62, a)
				var tape := _c(0.5, 0.64, b._ad - 0.7, b._ad - 0.1, a)
				cr = Vector3(-0.25 * leve + 0.5 * tape, 0, sin(t * 30.0) * 0.015 * tape)
				cd = Vector3(0, -0.35 * tape, 0)
				tete = Vector3(-0.4 * leve - 0.3 * tape, 0, 0)
				bg = Vector3(-2.9 * leve - 0.75 * tape, 0, 0.1 * tape)
				bd = Vector3(-2.9 * leve - 0.75 * tape, 0, -0.1 * tape)
				if b.action == "horde":
					tete = Vector3(-0.6 * tape, sin(t * 16.0) * 0.12 * tape, 0)
			"cavalcade":
				# il se dresse, massue pointée devant : « chargez ! », une fois par passage
				var k := fmod(maxf(a - 0.1, 0.0), 1.7)
				var leve := _c(0.0, 0.35, 0.5, 0.7, k) if a < 3.4 else 0.0
				var tend := _c(0.5, 0.7, 1.3, 1.6, k) if a < 3.4 else 0.0
				bd = Vector3(-2.9 * leve - 1.6 * tend, 0, 0.1)
				bg = Vector3(0.4 * leve - 0.2 * tend, 0, -0.2 * tend)
				cr = Vector3(-0.2 * leve + 0.25 * tend, 0.2 * leve - 0.15 * tend, 0)
				tete = Vector3(-0.35 * leve - 0.2 * tend, 0, 0)
			"croix":
				# une massue après l'autre, à chaque croix
				var k := fmod(maxf(a - 0.1, 0.0), 0.85) / 0.85
				var droite := int(maxf(a - 0.1, 0.0) / 0.85) % 2 == 0
				var va := a < b._ad - 0.5
				var e := _c(0.0, 0.55, 0.85, 1.0, k) if va else 0.0
				var f := 1.0 - smoothstep(0.0, 0.4, k) if va and a > 0.9 else 0.0
				bd = Vector3(-2.8 * (e if droite else 0.0) - 0.9 * (f if not droite else 0.0), 0, 0.12)
				bg = Vector3(-2.8 * (e if not droite else 0.0) - 0.9 * (f if droite else 0.0), 0, -0.12)
				cr = Vector3(0.3 * f - 0.15 * e, (0.25 if droite else -0.25) * (e - f), 0)
			"toupie":
				var vise := _c(0.0, 0.4, 0.65, 0.75, a)
				var file := _c(0.65, 0.85, 2.8, 3.1, a)
				p.tour.y = -vise * 1.2 + smoothstep(0.65, 3.0, a) * TAU * 5.0
				p.tour.z = sin(t * 5.0) * 0.1 * file
				bg = Vector3(-1.3 * file, 0, -1.2 * file)
				bd = Vector3(-1.3 * file, 0, 1.2 * file)
				cr = Vector3(0, 0, 0)
			"rocher", "glands":
				var leve := _c(0.0, 0.6, 0.85, 0.98, a) if b.action == "rocher" else _c(0.0, 0.4, 1.9, 2.3, a)
				var lance := _c(0.88, 1.0, 1.25, 1.7, a) if b.action == "rocher" else 0.0
				bg = Vector3(-3.0 * leve - 1.2 * lance, 0, 0.25 * leve)
				bd = Vector3(-3.0 * leve - 1.2 * lance, 0, -0.25 * leve)
				cr = Vector3(-0.3 * leve + 0.5 * lance, 0, sin(t * 26.0) * 0.07 * leve * arbre)
				tete = Vector3(-0.3 * leve, 0, sin(t * 26.0 + 1.0) * 0.12 * leve * arbre)
			"souffle":
				var gonfle := _c(0.0, 0.6, 0.75, 0.9, a)
				var crache := _c(0.75, 0.95, 2.9, 3.2, a)
				cr = Vector3(-0.35 * gonfle + 0.3 * crache, 0, sin(t * 40.0) * 0.015 * crache)
				ce = Vector3(1.0 + 0.12 * gonfle, 1.0 + 0.05 * gonfle, 1.0 + 0.15 * gonfle)
				tete = Vector3(-0.5 * gonfle + 0.15 * crache, sin(t * 3.0) * 0.12 * crache, 0)
				bg = Vector3(0.65 * crache - 0.5 * gonfle, 0, -0.4 * crache)
				bd = Vector3(0.45 * crache - 0.5 * gonfle, 0, 0.4 * crache)
				ag.x -= 0.8 * gonfle + 0.5 * crache
				ad.x -= 0.8 * gonfle + 0.7 * crache
	if arme > 0.0 or frappe > 0.0:
		var boost := 1.24 if b.fureur else 1.0
		cr = Vector3((-0.42 * arme + 0.68 * frappe) * boost, (0.42 * arme - 0.28 * frappe) * boost, 0)
		cd = Vector3(0, 0.14 * arme - 0.34 * frappe, 0)
		# Squash & Stretch façon Megabonk / ULTRAKILL : compressé en chargeant, écrasé large à l'impact !
		ce = Vector3(1.0 + (0.14 * arme + 0.18 * frappe) * boost,
				1.0 + (-0.16 * arme - 0.19 * frappe) * boost,
				1.0 + (0.12 * arme + 0.22 * frappe) * boost)
		bd = Vector3(-3.1 * arme - 0.72 * frappe, 0, 0.18 * arme)
		bg = Vector3(-0.55 * arme + 0.58 * frappe, 0, -0.52 * arme)
		tete = Vector3(-0.12 * arme - 0.26 * frappe, 0, 0)
	if not tenus and b.action != "":
		# bras levé : coude cassé, le poing derrière la tête ; il se détend en frappant
		ag.x -= 1.15 * smoothstep(1.1, 2.6, -bg.x)
		ad.x -= 1.15 * smoothstep(1.1, 2.6, -bd.x)
	p.poser("avant_g", ag)
	p.poser("avant_d", ad)
	p.poser("corps", cr, cd, ce)
	p.poser("tete", tete + cr * 0.4, cd + Vector3(sin(cr.z) * -2.0, 0, sin(cr.x) * 2.1))
	var ep := cd + Vector3(sin(cr.z) * -1.6, 0, sin(cr.x) * 1.7)
	p.poser("bras_g", bg, ep)
	p.poser("bras_d", bd, ep)
	p.poser("echarpe", Vector3(0.12 * marche + sin(t * 2.0) * 0.05 + cr.x * 0.5, 0, sin(t * 1.4) * 0.03), ep)
	var amp_j := 0.78 if b.fureur else 0.62
	if b.etat != "dort" and b._cri <= 0.0 and b.action == "":
		pg = Vector3(-pas * amp_j * marche, 0, 0)
		pd = Vector3(pas * amp_j * marche, 0, 0)
	p.poser("pied_g", pg, Vector3(0, maxf(pas, 0.0) * 0.45 * marche, 0))
	p.poser("pied_d", pd, Vector3(0, maxf(-pas, 0.0) * 0.45 * marche, 0))


static func _kitsune(b: Boss, p: Pantin, vit: float) -> void:
	var t := b._t
	var a := b._at
	b._phase += (t - b._t_phase) * (3.2 + vit * 1.1 / b._g)
	b._t_phase = t
	var g := b._phase
	var marche := clampf(vit / 4.0, 0.0, 1.0)
	var pas := sin(g)
	var cr := Vector3(cos(g) * 0.06 * marche, 0, 0)
	var cd := Vector3(0, absf(pas) * 0.14 * marche + sin(t * 1.4) * 0.04, 0)
	var tete := Vector3(sin(t * 1.2) * 0.05, sin(t * 0.7) * 0.2 * (1.0 - marche), sin(t * 0.9) * 0.1)
	var av := Vector2(-pas, pas) * 0.6 * marche
	var ar := Vector2(pas, -pas) * 0.6 * marche
	var ouvre := 0.0
	if b.etat == "dort":
		# couchée en rond, queues rabattues
		cd = Vector3(0, -0.95, 0)
		cr = Vector3(0, 0, sin(t * 1.0) * 0.02)
		tete = Vector3(0.45, 0.5, 0.1)
		av = Vector2.ONE * -1.4
		ar = Vector2.ONE * 1.4
		ouvre = 0.7
	elif b.etat == "agonie":
		var k := smoothstep(0.0, 1.2, b._fin_t)
		cd = Vector3(0, -0.9 * k, 0)
		p.tour.z = 0.8 * k
		tete = Vector3(-0.7 * k, sin(t * 26.0) * 0.15, 0)
	elif b._cri > 0.0:
		var k := smoothstep(0.0, 0.3, 1.6 - b._cri) * smoothstep(0.0, 0.3, b._cri)
		cr = Vector3(-0.22 * k, 0, 0)
		tete = Vector3(-0.75 * k, 0, sin(t * 30.0) * 0.05 * k)
		ouvre = -0.35 * k
	else:
		match b.action:
			"ruee":
				var k := fmod(maxf(a - 0.1, 0.0), 0.62) / 0.62
				var tasse := _c(0.0, 0.2, 0.5, 0.58, k)
				var file := _c(0.55, 0.6, 0.92, 1.0, k)
				cr = Vector3(0.18 * tasse - 0.05 * file, 0, 0)
				cd = Vector3(0, -0.45 * tasse - 0.2 * file, 0)
				tete = Vector3(0.2 * tasse - 0.1 * file, 0, 0)
				av = Vector2.ONE * (0.5 * tasse - 1.2 * file)
				ar = Vector2.ONE * (-0.5 * tasse + 1.2 * file)
				ouvre = 0.75 * file
			"feux", "pluie":
				var k := _c(0.0, 0.5, b._ad - 0.6, b._ad, a)
				cr = Vector3(-0.3 * k, 0, 0)
				cd = Vector3(0, 0.1 * k, 0)
				tete = Vector3(-0.35 * k, sin(t * 2.0) * 0.15, 0)
				av = Vector2(-0.9 * k, -0.35 * k)
				ouvre = -0.4 * k + sin(t * 9.0) * 0.08 * k
			"mirage":
				var k := _c(0.0, 0.3, 0.35, 0.5, a)
				cd = Vector3(0, -0.3 * k, 0)
				p.tour.y = smoothstep(0.0, 0.35, a) * TAU
				ouvre = -0.4 * k
	var ce_k := Vector3.ONE
	if b.action == "ruee":
		var k_r := fmod(maxf(a - 0.1, 0.0), 0.62) / 0.62
		var t_r := _c(0.0, 0.18, 0.48, 0.56, k_r)
		var f_r := _c(0.54, 0.59, 0.92, 1.0, k_r)
		ce_k = Vector3(1.0 + 0.16 * t_r - 0.22 * f_r, 1.0 - 0.20 * t_r - 0.06 * f_r, 1.0 + 0.10 * t_r + 0.34 * f_r)
	elif b.action == "mirage":
		var k_m := _c(0.0, 0.22, 0.36, 0.52, a)
		ce_k = Vector3(1.0 + 0.14 * k_m, 1.0 - 0.16 * k_m, 1.0 + 0.14 * k_m)
	p.poser("corps", cr, cd, ce_k)
	p.poser("tete", tete, cd + Vector3(0, -sin(cr.x) * 1.4, 0))
	# les trois éventails de queues ondulent l'un après l'autre
	var qd := cd + Vector3(0, sin(cr.x) * 1.5, 0)
	p.poser("aile_g", Vector3(ouvre * -1.2 + sin(t * 1.8) * 0.1, sin(t * 1.5) * 0.12, 0), qd)
	p.poser("queue", Vector3(ouvre * -1.2 + sin(t * 1.8 - 0.8) * 0.1, sin(t * 1.5 - 0.8) * 0.12, 0), qd)
	p.poser("aile_d", Vector3(ouvre * -1.2 + sin(t * 1.8 - 1.6) * 0.1, sin(t * 1.5 - 1.6) * 0.12, 0), qd)
	var y := cd.y * 0.75
	p.poser("patte_ag", Vector3(av.x, 0, 0), Vector3(0, y, 0))
	p.poser("patte_ad", Vector3(av.y, 0, 0), Vector3(0, y, 0))
	p.poser("patte_arg", Vector3(ar.x, 0, 0), Vector3(0, y, 0))
	p.poser("patte_ard", Vector3(ar.y, 0, 0), Vector3(0, y, 0))
