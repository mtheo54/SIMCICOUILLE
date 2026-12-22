class_name PosesBiomes
extends RefCounted
## Jeu d'acteur des monstres de biome (suite de PosesMonstres, mêmes conventions) :
##   sanglier      il fouille le sol du groin ; gratte la terre, tête basse, et charge
##   souche        une souche parmi d'autres… puis elle ouvre les yeux ; plante ses bras, les racines sortent sous toi
##   crapaud       son goitre gonfle ; il t'attrape avec la langue
##   cactus        il danse le cha-cha-cha avec ses maracas ; se gonfle et tire ses épines
##   bonhomme      il glisse et patine ; arrache sa tête pour te la lancer
##   tortue        elle avance sans se presser ; rentre dans sa carapace, qui entre en éruption
##   feu follet    il penche son masque et ricane ; disparaît et revient dans ton dos
##   corbeau       il tourne autour de toi ; prend de la hauteur, puis pique


static func _l(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


static func _c(a: float, b: float, c: float, d: float, x: float) -> float:
	return smoothstep(a, b, x) * (1.0 - smoothstep(c, d, x))


static func animer(m: Monstre, p: Pantin, t: float, vit: float, marche: float, calme: float, arme: float, frappe: float, mal: float, cri: float, u: float) -> void:
	match m.espece:
		"sanglier":
			_sanglier(p, t, vit, marche, calme, arme, frappe, mal, cri, u)
		"souche":
			_souche(m, p, t, vit, marche, arme, frappe, mal, cri, u)
		"crapaud":
			_crapaud(m, p, t, calme, arme, frappe, mal, cri, u)
		"cactus":
			_cactus(p, t, marche, calme, arme, frappe, mal, cri, u)
		"bonhomme":
			_bonhomme(p, t, marche, calme, arme, frappe, mal, cri, u)
		"tortue":
			_tortue(p, t, vit, marche, calme, arme, frappe, mal, cri, u)
		"feu_follet":
			_follet(p, t, calme, arme, frappe, mal, cri, u)
		"corbeau":
			_corbeau(m, p, t, calme, arme, frappe, mal, cri, u)


static func _pattes(p: Pantin, av: Vector2, ar: Vector2, y := 0.0) -> void:
	p.poser("patte_ag", Vector3(av.x, 0, 0), Vector3(0, y, 0))
	p.poser("patte_ad", Vector3(av.y, 0, 0), Vector3(0, y, 0))
	p.poser("patte_arg", Vector3(ar.x, 0, 0), Vector3(0, y, 0))
	p.poser("patte_ard", Vector3(ar.y, 0, 0), Vector3(0, y, 0))


static func _sanglier(p: Pantin, t: float, vit: float, marche: float, calme: float, arme: float, frappe: float, mal: float, cri: float, u: float) -> void:
	var g := t * (6.0 + vit * 1.5)
	var gal := _l(6.0, 10.0, vit)
	var a := sin(g)
	var cr := Vector3(cos(g) * 0.16 * gal - arme * 0.2 + frappe * 0.3, 0, a * 0.06 * marche * (1.0 - gal))
	var cd := Vector3(0, absf(a) * (0.05 + 0.12 * gal) * marche, 0)
	# au repos : le groin laboure la terre par petits coups
	var fouille := calme * _l(1.0, 1.5, fmod(t, 6.0)) * (1.0 - _l(4.6, 5.1, fmod(t, 6.0)))
	var tete := Vector3(fouille * (0.5 + sin(t * 9.0) * 0.14) + arme * 0.5 - frappe * 0.9 - mal * 0.4, sin(t * 0.9) * 0.35 * (calme - fouille), 0)
	var td := Vector3(0, -fouille * 0.1, 0)
	var av := Vector2(-a, lerpf(a, -sin(g + 0.5), gal)) * marche
	var ar := Vector2(lerpf(a, -sin(g + PI), gal), lerpf(-a, -sin(g + PI + 0.5), gal)) * marche
	var queue := Vector3(0, sin(t * 11.0) * 0.6, 0)
	if cri >= 0.0:
		# il se cabre et renâcle
		var h := _c(0.0, 0.25, 0.6, 0.85, cri)
		cr = Vector3(-0.55 * h, 0, 0)
		cd.y = 0.16 * h
		tete = Vector3(-0.4 * h, 0, sin(t * 26.0) * 0.18 * h)
		av = Vector2(-1.0 + sin(t * 18.0) * 0.4, -1.0 - sin(t * 18.0) * 0.4) * h
	if u >= 0.0:
		var gratte := _c(0.0, 0.06, 0.28, 0.34, u)
		var file := _c(0.32, 0.38, 0.84, 0.9, u)
		var frein := _c(0.84, 0.9, 0.95, 1.0, u)
		cr = Vector3(0.14 * gratte + cos(g) * 0.14 * file - 0.25 * frein, 0, 0)
		cd = Vector3(0, -0.06 * gratte + absf(a) * 0.14 * file, -0.18 * gratte)
		tete = Vector3(0.45 * gratte + 0.35 * file - 0.8 * frein, 0, sin(t * 30.0) * 0.05 * gratte)
		av = Vector2(maxf(sin(t * 22.0), 0.0) * 1.1 * gratte - a * 1.2 * file - 0.7 * frein, -sin(g + 0.5) * 1.2 * file - 0.7 * frein)
		ar = Vector2(-sin(g + PI), -sin(g + PI + 0.5)) * 1.2 * file
	p.poser("corps", cr, cd, Vector3(1.0, 1.0 - arme * 0.1 + sin(t * 3.0) * 0.02, 1.0 + 0.1 * gal))
	p.poser("tete", tete, td)
	p.poser("queue", queue)
	_pattes(p, av, ar, cd.y * 0.4)


static func _souche(m: Monstre, p: Pantin, t: float, vit: float, marche: float, arme: float, frappe: float, mal: float, cri: float, u: float) -> void:
	p.pivot = 0.0
	# endormie : bras et pieds rentrés, on dirait une souche ordinaire
	var e := m._eveille
	var c := t * (5.0 + vit)
	var pas := sin(c)
	var cr := Vector3(-arme * 0.35 + frappe * 0.5 - mal * 0.2, 0, pas * 0.22 * marche)
	var cd := Vector3(0, -0.2 * (1.0 - e) + absf(pas) * 0.08 * marche, 0)
	var bg := Vector3(-pas * 0.7 * marche - arme * 2.4 + frappe * 1.6, 0, -sin(t * 1.6) * 0.1)
	var bd := Vector3(pas * 0.7 * marche - arme * 2.4 + frappe * 1.6, 0, sin(t * 1.6) * 0.1)
	var tete := Vector3(0, 0, sin(t * 2.0) * 0.05 + mal * sin(t * 40.0) * 0.2)
	var td := Vector3(0, cd.y, 0)
	if cri >= 0.0:
		# elle s'arrache du sol en craquant, le couvercle saute
		var h := _c(0.1, 0.35, 0.75, 1.0, cri)
		var v := sin(t * 45.0) * 0.06 * (1.0 - _l(0.6, 1.0, cri))
		cr = Vector3(-0.25 * h, v * 2.0, v)
		cd.y = 0.25 * h - 0.2 * (1.0 - _l(0.0, 0.35, cri))
		td = Vector3(0, cd.y + 0.35 * h, 0)
		tete = Vector3(0, t * 5.0 * h, 0.15 * h)
		bg = Vector3(-2.6 * h, 0, -0.5 * h)
		bd = Vector3(-2.6 * h, 0, 0.5 * h)
	if u >= 0.0:
		# les bras s'enfoncent dans la terre jusqu'au coude ; elle pousse, tremblante
		var plante := _c(0.08, 0.2, 0.8, 0.95, u)
		var leve := _c(0.0, 0.07, 0.1, 0.2, u)
		cr = Vector3(0.5 * plante - 0.35 * leve, 0, sin(t * 42.0) * 0.05 * plante)
		cd = Vector3(0, -0.12 * plante, 0)
		td = Vector3(0, cd.y + absf(sin(t * 20.0)) * 0.08 * plante, 0)
		bg = Vector3(-2.6 * leve - 0.35 * plante, 0, 0.35 * plante)
		bd = Vector3(-2.6 * leve - 0.35 * plante, 0, -0.35 * plante)
	var cache := Vector3.ONE * lerpf(0.05, 1.0, _l(0.05, 0.4, e))
	p.poser("corps", cr, cd, Vector3(1.0 + arme * 0.1, 1.0 - arme * 0.12 + frappe * 0.12, 1.0 + arme * 0.1))
	p.poser("tete", tete, td)
	p.poser("bras_g", bg, Vector3(0, cd.y, 0), cache)
	p.poser("bras_d", bd, Vector3(0, cd.y, 0), cache)
	p.poser("pied_g", Vector3(pas * 0.9 * marche, 0, 0), Vector3(0, maxf(-pas, 0.0) * 0.12 * marche, 0), cache)
	p.poser("pied_d", Vector3(-pas * 0.9 * marche, 0, 0), Vector3(0, maxf(pas, 0.0) * 0.12 * marche, 0), cache)


static func _crapaud(m: Monstre, p: Pantin, t: float, calme: float, arme: float, frappe: float, mal: float, cri: float, u: float) -> void:
	p.pivot = 0.0
	var s := m._saut
	var tasse := _c(0.02, 0.2, 0.26, 0.34, s) * (1.0 - calme)
	var vole := _c(0.28, 0.4, 0.7, 0.86, s) * (1.0 - calme)
	p.leve.y = sin(clampf((s - 0.3) / 0.55, 0.0, 1.0) * PI) * 1.0 * (1.0 - calme) if u < 0.0 and cri < 0.0 else 0.0
	var respire := 0.5 + 0.5 * sin(t * 2.4)
	var goitre := 1.0 + 0.55 * pow(respire, 3.0) * calme + 0.12 * respire
	var cr := Vector3(-0.3 * vole + arme * 0.2 - frappe * 0.3, 0, 0)
	var cd := Vector3(0, -0.12 * tasse, 0)
	var ce := Vector3(1.0 + 0.14 * tasse - 0.1 * vole + mal * 0.15, 1.0 - 0.25 * tasse + 0.12 * vole - mal * 0.2, 1.0 + 0.16 * vole)
	var tete := Vector3(-0.15 * vole - mal * 0.3 + arme * 0.3, sin(t * 0.8) * 0.25 * calme, 0)
	var av := Vector2.ONE * (0.4 * tasse - 1.1 * vole)
	var ar := Vector2.ONE * (-0.3 * tasse + 1.5 * vole)
	if cri >= 0.0:
		var h := absf(sin(cri * PI * 2.0))
		goitre = 1.0 + 1.1 * h
		tete = Vector3(-0.4 * h, 0, 0)
		ce = Vector3(1.0 + 0.1 * h, 1.0 - 0.1 * h, 1.0)
	if u >= 0.0:
		var vise := _c(0.0, 0.25, 0.33, 0.37, u)
		var tire := _c(0.35, 0.4, 0.75, 0.85, u)
		cr = Vector3(-0.3 * vise + 0.12 * tire, 0, 0)
		cd = Vector3(0, -0.06 * vise, -0.18 * vise + 0.12 * tire)
		tete = Vector3(-0.35 * vise - 0.1 * tire, 0, 0)
		goitre = 1.0 + 1.0 * vise - 0.3 * tire
		av = Vector2.ONE * -0.2 * tire
		ar = Vector2.ZERO
	p.poser("corps", cr, cd, ce)
	p.poser("tete", tete, cd)
	p.poser("echarpe", Vector3.ZERO, cd, Vector3(goitre, goitre, goitre))
	_pattes(p, av, ar, 0.0)


static func _cactus(p: Pantin, t: float, marche: float, calme: float, arme: float, frappe: float, mal: float, cri: float, u: float) -> void:
	p.pivot = 0.0
	# cha-cha-cha : le bassin d'un côté, le chapeau de l'autre, maracas en rythme
	var b := t * 2.2 * PI
	var swing := sin(b)
	var tic := absf(sin(b * 2.0))
	var danse := maxf(calme, marche)
	var cr := Vector3(-arme * 0.4 + frappe * 0.6, swing * 0.25 * danse, swing * 0.2 * danse)
	var cd := Vector3(swing * 0.08 * danse, tic * 0.09 * danse, 0)
	var ce := Vector3(1.0 + (1.0 - tic) * 0.06, 1.0 - (1.0 - tic) * 0.08 * danse - arme * 0.12, 1.0 + (1.0 - tic) * 0.06)
	var tete := Vector3(-mal * 0.4 + arme * 0.2, -swing * 0.3 * danse, -swing * 0.3 * danse)
	var bg := Vector3(sin(b * 2.0) * 0.55 * danse - arme * 1.2 + frappe * 1.4, 0, -0.1 - 0.2 * tic)
	var bd := Vector3(-sin(b * 2.0) * 0.55 * danse - arme * 1.2 + frappe * 1.4, 0, 0.1 + 0.2 * tic)
	if cri >= 0.0:
		# « olé ! » : un tour sur lui-même, le chapeau saute
		p.tour.y = _l(0.05, 0.75, cri) * TAU * 2.0
		var h := _c(0.0, 0.3, 0.7, 1.0, cri)
		cd = Vector3(0, 0.1 * h, 0)
		tete = Vector3(-0.35 * h, 0, 0)
		bg = Vector3(0, 0, -0.9 * h)
		bd = Vector3(0, 0, 0.9 * h)
	if u >= 0.0:
		var enfle := _c(0.05, 0.5, 0.54, 0.58, u) + _c(0.6, 0.74, 0.77, 0.81, u)
		var tire := _c(0.54, 0.57, 0.6, 0.68, u) + _c(0.77, 0.8, 0.84, 0.95, u)
		ce = Vector3(1.0 + 0.55 * enfle - 0.2 * tire, 1.0 - 0.12 * enfle + 0.25 * tire, 1.0 + 0.55 * enfle - 0.2 * tire)
		cr = Vector3(0, 0, sin(t * 48.0) * 0.06 * enfle)
		cd = Vector3.ZERO
		tete = Vector3(-0.2 * tire, 0, sin(t * 40.0) * 0.08 * enfle)
		bg = Vector3(sin(t * 34.0) * 0.4 * enfle, 0, -0.7 * enfle - 0.9 * tire)
		bd = Vector3(-sin(t * 34.0) * 0.4 * enfle, 0, 0.7 * enfle + 0.9 * tire)
	var haut := Vector3(cd.x, cd.y, 0)
	p.poser("corps", cr, cd, ce)
	p.poser("tete", tete, haut)
	p.poser("bras_g", bg, haut)
	p.poser("bras_d", bd, haut)
	p.poser("pied_g", Vector3(swing * 0.5 * marche, 0, 0), Vector3(0, maxf(swing, 0.0) * 0.12 * danse, 0))
	p.poser("pied_d", Vector3(-swing * 0.5 * marche, 0, 0), Vector3(0, maxf(-swing, 0.0) * 0.12 * danse, 0))


static func _bonhomme(p: Pantin, t: float, marche: float, calme: float, arme: float, frappe: float, mal: float, cri: float, u: float) -> void:
	p.pivot = 0.0
	# il patine : le corps ondule, la tête suit en retard
	var s := sin(t * 4.2)
	var cr := Vector3(0.12 * marche - arme * 0.35 + frappe * 0.5, s * 0.3 * marche, s * 0.2 * marche)
	var cd := Vector3(s * 0.1 * marche, 0, 0)
	var ce := Vector3(1.0 + arme * 0.12 + mal * 0.15, 1.0 + sin(t * 2.0) * 0.03 - arme * 0.12 - mal * 0.2, 1.0 + arme * 0.12)
	# au repos, sa tête fait un tour complet
	var tr := _l(3.5, 4.6, fmod(t, 6.0)) * TAU * calme
	var tete := Vector3(-mal * 0.4, tr - s * 0.25 * marche, -s * 0.25 * marche)
	var td := Vector3(0, sin(tr * 0.5) * 0.1, 0)
	var bg := Vector3(0, 0, -s * 0.5 * marche - 0.2 * calme * sin(t * 2.0) - arme * 1.1 + frappe * 0.8)
	var bd := Vector3(0, 0, -s * 0.5 * marche + 0.2 * calme * sin(t * 2.0) + arme * 1.1 - frappe * 0.8)
	if cri >= 0.0:
		var h := _c(0.0, 0.2, 0.75, 1.0, cri)
		td = Vector3(0, absf(sin(cri * PI * 3.0)) * 0.35, 0)            # sa tête sautille sur son cou
		tete = Vector3(-0.2 * h, sin(t * 20.0) * 0.4 * h, 0)
		bg = Vector3(0, 0, -1.0 * h + sin(t * 22.0) * 0.3 * h)
		bd = Vector3(0, 0, 1.0 * h + sin(t * 22.0) * 0.3 * h)
	if u >= 0.0:
		var prend := _c(0.05, 0.2, 0.36, 0.44, u)
		var lance := _c(0.42, 0.46, 0.55, 0.7, u)
		var pousse := _l(0.86, 1.0, u)
		cr = Vector3(-0.35 * prend + 0.6 * lance, 0, 0)
		cd = Vector3.ZERO
		bg = Vector3(-1.0 * prend + 1.0 * lance, 0.7 * prend, -0.75 * prend)
		bd = Vector3(-1.0 * prend + 1.0 * lance, -0.7 * prend, 0.75 * prend)
		td = Vector3(0, 0.3 * prend, -0.3 * prend)
		tete = Vector3(-0.5 * prend, 0, 0)
		if u > 0.45:
			p.poser("tete", Vector3.ZERO, Vector3(0, -0.2 * (1.0 - pousse), 0), Vector3.ONE * maxf(pousse, 0.05))
	p.poser("corps", cr, cd, ce)
	if u < 0.45:
		p.poser("tete", tete, td + cd)
	p.poser("bras_g", bg, cd)
	p.poser("bras_d", bd, cd)


static func _tortue(p: Pantin, t: float, vit: float, marche: float, calme: float, arme: float, frappe: float, mal: float, cri: float, u: float) -> void:
	p.pivot = 0.0
	var a := sin(t * (2.6 + vit))
	var cr := Vector3(-arme * 0.12 + frappe * 0.2, 0, a * 0.09 * marche)
	var cd := Vector3(0, absf(a) * 0.05 * marche, 0)
	var ce := Vector3(1.0, 1.0 + sin(t * 1.6) * 0.03, 1.0)
	# elle broute, mâche, regarde au loin
	var broute := calme * _c(1.0, 1.8, 4.0, 4.8, fmod(t, 7.0))
	var tete := Vector3(0.5 * broute + sin(t * 7.0) * 0.06 * broute - mal * 0.4, sin(t * 0.6) * 0.5 * (calme - broute), 0)
	var td := Vector3(0, -mal * 0.05, -mal * 0.25 - arme * 0.3 + frappe * 0.35)
	var av := Vector2(-a, a) * 0.6 * marche
	var ar := Vector2(a, -a) * 0.6 * marche
	var membres := Vector3.ONE
	if cri >= 0.0:
		var h := _c(0.0, 0.3, 0.7, 1.0, cri)
		cr = Vector3(-0.22 * h, 0, 0)
		tete = Vector3(-0.6 * h, 0, sin(t * 30.0) * 0.06 * h)
		td = Vector3(0, 0.12 * h, 0.12 * h)
	if u >= 0.0:
		var dedans := _c(0.05, 0.16, 0.85, 0.97, u)
		cd = Vector3(0, -0.24 * dedans, 0)
		cr = Vector3(sin(t * 50.0) * 0.03, 0, cos(t * 46.0) * 0.03) * dedans
		var gonfle := dedans * (0.5 + 0.5 * sin(u * TAU * 10.0))
		ce = Vector3(1.0 + 0.08 * gonfle, 1.0 + 0.1 * gonfle, 1.0 + 0.08 * gonfle)
		membres = Vector3.ONE * lerpf(1.0, 0.12, dedans)
		td = Vector3(0, -0.1, -0.45) * dedans
		tete = Vector3.ZERO
	p.poser("corps", cr, cd, ce)
	p.poser("tete", tete, td + cd, membres)
	p.poser("queue", Vector3(0, sin(t * 2.0) * 0.3, 0), cd, membres)
	for n in [["patte_ag", av.x], ["patte_ad", av.y], ["patte_arg", ar.x], ["patte_ard", ar.y]]:
		p.poser(n[0], Vector3(n[1], 0, 0), Vector3.ZERO, membres)


static func _follet(p: Pantin, t: float, calme: float, arme: float, frappe: float, mal: float, cri: float, u: float) -> void:
	p.pivot = 1.0
	# la flamme danse, le masque se penche d'un coup sec d'un côté puis de l'autre
	var f1 := sin(t * 9.0) * 0.12 + sin(t * 23.0) * 0.06
	var penche := signf(sin(t * 0.9)) * 0.35 * calme
	var flotte := sin(t * 2.0) * 0.12
	var cr := Vector3(-arme * 0.4 + frappe * 0.6, 0, sin(t * 1.6) * 0.12)
	var cd := Vector3(0, flotte, -arme * 0.2 + frappe * 0.3)
	var ce := Vector3(1.0 - f1 * 0.5, 1.0 + f1, 1.0 - f1 * 0.5) * (1.0 - mal * 0.2)
	var flamme := Vector3(1.0, 1.0 + f1 * 2.0 + arme * 0.4 - mal * 0.5, 1.0)
	var masque := Vector3(0, 0, penche)
	var md := Vector3(0, flotte, 0)
	var bg := Vector3(sin(t * 3.0) * 0.4, 0, 0)
	var bd := Vector3(cos(t * 3.0) * 0.4, 0, 0)
	if cri >= 0.0:
		# le masque fait un tour complet et la flamme s'embrase
		var h := _c(0.0, 0.3, 0.6, 1.0, cri)
		masque = Vector3(0, 0, _l(0.0, 0.8, cri) * TAU)
		flamme = Vector3(1.0 + 0.3 * h, 1.0 + 0.9 * h, 1.0 + 0.3 * h)
		md = Vector3(0, flotte, 0.15 * h)
	if u >= 0.0:
		var fond := _c(0.05, 0.2, 0.36, 0.44, u)
		var jette := maxf(maxf(_c(0.46, 0.54, 0.56, 0.6, u), _c(0.62, 0.67, 0.69, 0.73, u)), _c(0.75, 0.8, 0.82, 0.9, u))
		ce = Vector3(1.0 - 0.8 * fond, 1.0 + 0.8 * fond, 1.0 - 0.8 * fond)
		flamme = Vector3(1.0 - 0.6 * fond, 1.0 + 0.6 * fond + 0.6 * jette, 1.0 - 0.6 * fond)
		p.tour.y = _l(0.05, 0.2, u) * TAU * 2.0
		cr = Vector3(0.35 * jette, 0, 0)
		bg = Vector3(-1.6 * jette, 0, 0)
		bd = Vector3(-1.6 * jette, 0, 0)
		md = Vector3(0, flotte, 0)
		masque = Vector3(0, 0, sin(t * 14.0) * 0.2 * jette)
	p.poser("corps", cr, cd, ce)
	p.poser("tete", Vector3(-0.25 * sin(t * 5.0) * 0.4, 0, sin(t * 6.0) * 0.12), cd, flamme)
	p.poser("echarpe", masque, md)
	p.poser("bras_g", bg, Vector3(0, sin(t * 2.6) * 0.12, 0))
	p.poser("bras_d", bd, Vector3(0, cos(t * 2.6) * 0.12, 0))


static func _corbeau(m: Monstre, p: Pantin, t: float, calme: float, arme: float, frappe: float, mal: float, cri: float, u: float) -> void:
	p.pivot = 1.0
	var bat := sin(t * (13.0 - 5.0 * calme))
	var plane := _c(0.0, 0.3, 1.3, 1.7, fmod(t, 3.1)) * (1.0 - calme * 0.6)
	var ailes := lerpf(bat * 0.85, 0.15 + sin(t * 3.0) * 0.06, plane)
	var cd := Vector3(0, -bat * 0.06 * (1.0 - plane), 0)
	var cr := Vector3(-arme * 0.4 + frappe * 0.6, 0, clampf(-m.velocity.dot(p.global_basis.x) * 0.06, -0.5, 0.5))
	# la tête tourne par à-coups, comme un vrai corbeau
	var tete := Vector3(-mal * 0.5, floorf(sin(t * 1.9) * 2.0) * 0.4 * (0.4 + 0.6 * calme), floorf(sin(t * 1.1) * 1.5) * 0.25 * calme)
	var queue := Vector3(sin(t * 4.0) * 0.12, 0, 0)
	var pat := Vector3(-0.5, 0, 0)
	if cri >= 0.0:
		var h := absf(sin(cri * PI * 3.0))
		tete = Vector3(-0.7 * h + 0.2, 0, 0)
		ailes = 0.9 + bat * 0.4
		cr = Vector3(-0.5, 0, 0)
	if u >= 0.0:
		var monte := _c(0.0, 0.1, 0.3, 0.38, u)
		var pique := _c(0.33, 0.42, 0.72, 0.84, u)
		cr = Vector3(-0.5 * monte + 0.55 * pique, 0, 0)
		ailes = lerpf(bat * 1.1, -0.2, pique)
		tete = Vector3(0.5 * monte - 0.4 * pique, 0, 0)
		pat = Vector3(-0.5 - 0.9 * _c(0.5, 0.6, 0.75, 0.85, u), 0, 0)      # serres en avant
		p.poser("aile_g", Vector3(0, -0.95 * pique, -ailes), cd)
		p.poser("aile_d", Vector3(0, 0.95 * pique, ailes), cd)
	else:
		p.poser("aile_g", Vector3(0, 0, -ailes), cd)
		p.poser("aile_d", Vector3(0, 0, ailes), cd)
	p.poser("corps", cr, cd)
	p.poser("tete", tete, cd)
	p.poser("queue", queue, cd)
	p.poser("pied_g", pat, cd)
	p.poser("pied_d", pat, cd)
