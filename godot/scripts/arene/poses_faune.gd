class_name PosesFaune
extends RefCounted
## Jeu d'acteur des bêtes des mines et des dernières venues du dessus (suite de PosesBiomes, mêmes conventions) :
##   chauve-souris  elle volette en zigzag ; se gonfle, et pousse trois cris qu'on voit arriver
##   araignée       elle marche par vagues de pattes ; remonte sur son fil et se laisse tomber sur toi
##   taupe          elle renifle, casque de travers ; allume une mèche et te lance ses bâtons
##   abeille        elle bourdonne, vexée ; recule, dard en avant, et part comme une flèche
##   crabe          il marche de côté et pianote des pinces ; lève la grosse, et l'abat
##   méduse         elle nage dans l'air ; se charge jusqu'à trembler, et se décharge tout autour
##   mimique        un coffre fermé… puis il ouvre l'œil ; il bondit, gueule ouverte


static func _l(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


static func _c(a: float, b: float, c: float, d: float, x: float) -> float:
	return smoothstep(a, b, x) * (1.0 - smoothstep(c, d, x))


static func animer(m: Monstre, p: Pantin, t: float, vit: float, marche: float, calme: float, arme: float, frappe: float, mal: float, cri: float, u: float) -> void:
	match m.espece:
		"chauve_souris":
			_chauve_souris(p, t, calme, arme, frappe, mal, cri, u)
		"araignee":
			_araignee(p, t, vit, marche, calme, arme, frappe, mal, cri, u)
		"taupe":
			_taupe(p, t, vit, marche, calme, arme, frappe, mal, cri, u)
		"abeille":
			_abeille(p, t, calme, arme, frappe, mal, cri, u)
		"crabe":
			_crabe(p, t, vit, marche, calme, arme, frappe, mal, cri, u)
		"meduse":
			_meduse(p, t, arme, frappe, mal, cri, u)
		"mimique":
			_mimique(m, p, t, marche, arme, frappe, mal, cri, u)


static func _chauve_souris(p: Pantin, t: float, calme: float, arme: float, frappe: float, mal: float, cri: float, u: float) -> void:
	p.pivot = 1.0
	var bat := sin(t * (17.0 - 6.0 * calme))
	var ailes := bat * 0.95
	var cd := Vector3(sin(t * 5.1) * 0.1, -bat * 0.12, 0)
	var cr := Vector3(0.15 - arme * 0.6 + frappe * 0.8, 0, sin(t * 3.3) * 0.22)
	var tete := Vector3(-mal * 0.6, sin(t * 2.3) * 0.4, sin(t * 7.0) * 0.08)
	var ce := Vector3.ONE
	if cri >= 0.0:
		var g := _c(0.0, 0.2, 0.7, 1.0, cri)
		cr.x = -0.5 * g
		tete = Vector3(-0.4 * g, 0, sin(t * 40.0) * 0.1 * g)
	if u >= 0.0:
		# elle s'arrête net, se remplit d'air… et se vide en trois cris
		var gonfle := _c(0.0, 0.3, 0.36, 0.42, u)
		var crie := maxf(maxf(_c(0.36, 0.4, 0.44, 0.52, u), _c(0.54, 0.58, 0.62, 0.7, u)), _c(0.72, 0.76, 0.8, 0.88, u))
		cr = Vector3(-0.45 * gonfle + 0.35 * crie, 0, 0)
		ce = Vector3.ONE * (1.0 + 0.45 * gonfle - 0.18 * crie)
		tete = Vector3(-0.5 * gonfle + 0.3 * crie, 0, sin(t * 60.0) * 0.12 * crie)
		ailes = lerpf(bat * 0.8, 1.0, maxf(gonfle, crie))
	p.poser("corps", cr, cd, ce)
	p.poser("tete", tete, cd, Vector3.ONE * (1.0 + (ce.x - 1.0) * 0.6))
	p.poser("aile_g", Vector3(0, 0, -ailes), cd)
	p.poser("aile_d", Vector3(0, 0, ailes), cd)


static func _araignee(p: Pantin, t: float, vit: float, marche: float, calme: float, arme: float, frappe: float, mal: float, cri: float, u: float) -> void:
	var c := t * (7.0 + vit * 1.8)
	var cr := Vector3(-arme * 0.35 + frappe * 0.4, 0, sin(c) * 0.05 * marche)
	var cd := Vector3(0, sin(t * 2.0) * 0.03 + absf(sin(c * 2.0)) * 0.04 * marche - arme * 0.1, -arme * 0.2 + frappe * 0.4)
	var tete := Vector3(mal * 0.4, sin(t * 1.3) * 0.3 * calme, 0)
	var leve := 0.0                      # pattes avant dressées
	var replie := 0.0
	if cri >= 0.0:
		leve = _c(0.0, 0.25, 0.75, 1.0, cri)
		cr.x = -0.45 * leve
	if u >= 0.0:
		# tassée, elle file en l'air sur son fil ; tout là-haut elle attend, puis tombe
		var tasse := _c(0.0, 0.08, 0.12, 0.17, u)
		var monte := _l(0.14, 0.32, u) * (1.0 - _l(0.66, 0.74, u))
		cd.y = -0.25 * tasse
		p.leve.y = 11.0 * monte
		replie = monte
		p.tour.y = monte * sin(t * 2.0) * 0.8
		leve = _c(0.74, 0.76, 0.8, 0.95, u) * 0.5
	for k in 4:
		for s in ["g", "d"]:
			var cote := -1.0 if s == "g" else 1.0
			var ph := sin(c + k * PI * 0.5 + (0.0 if s == "g" else PI))
			var haut := maxf(cos(c + k * PI * 0.5 + (0.0 if s == "g" else PI)), 0.0)
			var r := Vector3(0, ph * 0.34 * marche * cote, haut * 0.3 * marche * cote)
			# au repos, une patte tapote de temps en temps
			r.z += cote * 0.25 * calme * _c(0.0, 0.1, 0.12, 0.25, fmod(t + k * 0.37 + (0.5 if s == "g" else 0.0), 3.0))
			if k == 0:
				r.z += cote * (0.9 * leve + 0.6 * arme - 0.3 * frappe)
			r.z += cote * replie * 0.85
			p.poser("patte%d_%s" % [k, s], r, cd)
	p.poser("corps", cr, cd)
	p.poser("tete", tete + cr, cd)


static func _taupe(p: Pantin, t: float, vit: float, marche: float, calme: float, arme: float, frappe: float, mal: float, cri: float, u: float) -> void:
	p.pivot = 0.0
	var c := t * (6.0 + vit)
	var pas := sin(c)
	var cr := Vector3(-arme * 0.3 + frappe * 0.5, 0, pas * 0.14 * marche)
	var cd := Vector3(0, absf(pas) * 0.06 * marche, 0)
	# au repos : le nez se lève et renifle par petits coups
	var nez := calme * _c(0.8, 1.2, 2.6, 3.0, fmod(t, 4.4))
	var tete := Vector3(-0.35 * nez + absf(sin(t * 13.0)) * 0.08 * nez - mal * 0.4, sin(t * 1.4) * 0.45 * calme, pas * 0.08 * marche)
	var bg := Vector3(-pas * 0.6 * marche - arme * 2.0 + frappe * 1.4, 0, 0)
	var bd := Vector3(pas * 0.6 * marche - arme * 2.0 + frappe * 1.4, 0, 0)
	if cri >= 0.0:
		var h := absf(sin(cri * PI * 3.0)) * (1.0 - cri)
		cd.y = 0.3 * h
		bg = Vector3(-2.6, 0, -0.4) * _c(0.0, 0.2, 0.7, 1.0, cri)
		bd = Vector3(-2.6, 0, 0.4) * _c(0.0, 0.2, 0.7, 1.0, cri)
	if u >= 0.0:
		# la mèche s'allume contre le casque, puis deux lancers par-dessus l'épaule
		var allume := _c(0.0, 0.08, 0.26, 0.32, u)
		var l1 := _c(0.28, 0.36, 0.4, 0.48, u)
		var l2 := _c(0.5, 0.58, 0.62, 0.7, u)
		var bouche := _c(0.72, 0.78, 0.92, 1.0, u)      # elle se bouche les oreilles
		tete = Vector3(0.15 * allume + 0.4 * bouche, sin(t * 30.0) * 0.06 * allume, 0)
		cr = Vector3(-0.35 * (l1 + l2) + 0.3 * bouche, 0.35 * (l2 - l1), 0)
		bd = Vector3(-2.3 * allume - 2.9 * l1 - 2.2 * bouche, 0, -0.4 * allume - 0.6 * bouche)
		bg = Vector3(-1.4 * allume - 2.9 * l2 - 2.2 * bouche, 0, 0.6 * bouche)
	p.poser("corps", cr, cd, Vector3(1.0 + arme * 0.08, 1.0 - arme * 0.1 + sin(t * 3.0) * 0.015, 1.0 + arme * 0.08))
	p.poser("tete", tete, cd)
	p.poser("bras_g", bg, cd)
	p.poser("bras_d", bd, cd)
	p.poser("pied_g", Vector3(pas * 0.8 * marche, 0, 0), Vector3(0, maxf(-pas, 0.0) * 0.1 * marche, 0))
	p.poser("pied_d", Vector3(-pas * 0.8 * marche, 0, 0), Vector3(0, maxf(pas, 0.0) * 0.1 * marche, 0))


static func _abeille(p: Pantin, t: float, calme: float, arme: float, frappe: float, mal: float, cri: float, u: float) -> void:
	p.pivot = 1.0
	var vibre := sin(t * 75.0)
	var cd := Vector3(sin(t * 3.1) * 0.1, sin(t * 4.3) * 0.12, 0)
	var cr := Vector3(sin(t * 2.1) * 0.12 - arme * 0.5 + frappe * 0.4, 0, sin(t * 3.7) * 0.15)
	var tete := Vector3(-mal * 0.5, sin(t * 1.7) * 0.5 * calme, 0)
	var queue := Vector3(-0.3 * arme + sin(t * 6.0) * 0.12, 0, 0)
	if cri >= 0.0:
		# un petit huit furieux
		cd += Vector3(sin(cri * TAU * 2.0) * 0.35, sin(cri * TAU) * 0.25, 0)
		cr.z = -cos(cri * TAU * 2.0) * 0.5
	if u >= 0.0:
		var vise := _c(0.0, 0.12, 0.38, 0.44, u)
		var file := _c(0.38, 0.44, 0.74, 0.84, u)
		p.tour.x = -(vise + file) * 1.15          # le dard passe devant
		cd = Vector3(vibre * 0.03 * vise, 0, -0.35 * vise)
		cr = Vector3.ZERO
		queue = Vector3(-0.25 * file, 0, 0)
	p.poser("corps", cr, cd)
	p.poser("tete", tete, cd)
	p.poser("queue", queue, cd)
	p.figer("aile_g", Vector3(0, 0, -0.25 - vibre * 0.75), cd)
	p.figer("aile_d", Vector3(0, 0, 0.25 + vibre * 0.75), cd)


static func _crabe(p: Pantin, t: float, vit: float, marche: float, calme: float, arme: float, frappe: float, mal: float, cri: float, u: float) -> void:
	var c := t * (8.0 + vit * 2.0)
	var cr := Vector3(-arme * 0.25 + frappe * 0.3, 0, sin(c) * 0.07 * marche)
	var cd := Vector3(0, absf(sin(c)) * 0.05 * marche + sin(t * 2.4) * 0.02, 0)
	var tete := Vector3(sin(t * 1.9) * 0.15, sin(t * 1.2) * 0.3, mal * sin(t * 40.0) * 0.3)
	# la petite pince porte à la bouche, la grosse se balance
	var bg := Vector3(-0.25 * maxf(sin(t * 5.0), 0.0) * calme, 0.5 * maxf(sin(t * 5.0), 0.0) * calme, 0)
	var bd := Vector3(sin(t * 1.6) * 0.12 - arme * 1.3 + frappe * 1.2, 0, 0)
	if cri >= 0.0:
		var h := absf(sin(cri * PI * 4.0))
		bg = Vector3(-1.2 * h, 0, 0)
		bd = Vector3(-1.4 * (1.0 - h), 0, 0)
	if u >= 0.0:
		var leve := _c(0.0, 0.2, 0.46, 0.5, u)
		var abat := _c(0.47, 0.51, 0.66, 0.9, u)
		var cr2 := sin(t * 44.0) * 0.04 * leve
		cr = Vector3(-0.35 * leve + 0.3 * abat, cr2, 0.12 * leve)
		cd = Vector3(0, 0.12 * leve - 0.1 * abat, 0)
		bd = Vector3(-2.0 * leve + 0.35 * abat, -0.35 * (leve + abat), 0)
		bg = Vector3(-0.6 * leve, 0, 0)
	p.poser("corps", cr, cd, Vector3(1.0 + mal * 0.08, 1.0 - arme * 0.1, 1.0))
	p.poser("tete", tete + cr, cd)
	p.poser("bras_g", bg + cr, cd)
	p.poser("bras_d", bd + cr, cd)
	for k in 3:
		for s in ["g", "d"]:
			var cote := -1.0 if s == "g" else 1.0
			var ph := c + k * PI * 0.66 + (0.0 if s == "g" else PI)
			p.poser("patte%d_%s" % [k, s], Vector3(0, 0, cote * (sin(ph) * 0.28 + 0.12) * marche), cd + Vector3(0, maxf(cos(ph), 0.0) * 0.1 * marche, 0))


static func _meduse(p: Pantin, t: float, arme: float, frappe: float, mal: float, cri: float, u: float) -> void:
	p.pivot = 1.2
	# un coup de cloche, puis elle se laisse porter
	var b := fmod(t * 0.75, 1.0)
	var serre := _c(0.0, 0.18, 0.24, 0.7, b)
	var ce := Vector3(1.0 - 0.2 * serre, 1.0 + 0.24 * serre, 1.0 - 0.2 * serre) * (1.0 + mal * 0.15)
	var cd := Vector3(0, 0.25 * _c(0.1, 0.4, 0.45, 1.0, b), 0)
	var cr := Vector3(sin(t * 0.9) * 0.12 - arme * 0.3 + frappe * 0.4, t * 0.0, sin(t * 0.7) * 0.12)
	var ecart := 0.15 + 0.35 * (1.0 - serre) + arme * 0.6
	if cri >= 0.0:
		ce *= 1.0 + 0.35 * _c(0.0, 0.3, 0.6, 1.0, cri)
	if u >= 0.0:
		var charge := _l(0.0, 0.5, u) * (1.0 - _l(0.52, 0.58, u))
		var lache := _c(0.52, 0.56, 0.62, 0.95, u)
		ce = Vector3(1.0 - 0.25 * charge + 0.5 * lache, 1.0 + 0.2 * charge - 0.35 * lache, 1.0 - 0.25 * charge + 0.5 * lache)
		cd = Vector3(sin(t * 63.0) * 0.05 * charge, 0.3 * charge - 0.2 * lache, cos(t * 57.0) * 0.05 * charge)
		ecart = lerpf(-0.25, 1.35, lache)
	p.poser("corps", cr, cd, ce)
	for k in 6:
		var a := k * TAU / 6.0 + 0.5
		# (x, y) de Blender devient (x, -z) ici : chaque fil s'écarte vers son côté
		var d := Vector3(cos(a), 0, -sin(a))
		var o := ecart * 0.6 + sin(t * 2.4 + k * 1.1) * 0.16
		p.poser("fil%d" % k, Vector3(-d.z, 0, d.x) * o, cd + d * (ce.x - 1.0) * 0.3)


static func _mimique(m: Monstre, p: Pantin, t: float, marche: float, arme: float, frappe: float, mal: float, cri: float, u: float) -> void:
	p.pivot = 0.0
	var e := m._eveille
	# endormi, c'est un coffre : couvercle fermé, ni langue ni pattes. Un clignement le trahit parfois.
	var baille := 0.1 * _c(0.0, 0.1, 0.35, 0.5, fmod(t, 7.0)) * (1.0 - e)
	var c := t * 11.0
	var gueule := baille + e * (0.45 + sin(t * 5.0) * 0.12) + arme * 0.6 - frappe * 0.7 + mal * 0.3
	var cd := Vector3(0, 0.12 * e + absf(sin(c)) * 0.16 * marche, 0)
	var cr := Vector3(-arme * 0.35 + frappe * 0.4, 0, sin(c) * 0.12 * marche)
	if cri >= 0.0:
		var h := absf(sin(cri * PI * 3.0)) * (1.0 - cri * 0.6)
		gueule = 1.2 * h
		cd.y = 0.12 + 0.35 * h
		cr.z = sin(t * 38.0) * 0.08
	if u >= 0.0:
		var tasse := _c(0.0, 0.1, 0.33, 0.37, u)
		var saut := _c(0.34, 0.42, 0.66, 0.76, u)
		cr = Vector3(-0.4 * tasse + 0.25 * saut, 0, sin(t * 46.0) * 0.05 * tasse)
		cd = Vector3(0, 0.02 + 0.2 * saut, 0)
		gueule = 0.35 * tasse + 1.35 * saut
	var montre := Vector3.ONE * lerpf(0.05, 1.0, _l(0.1, 0.5, e))
	p.poser("corps", cr, cd, Vector3(1.0 + arme * 0.1, 1.0 - arme * 0.12, 1.0 + arme * 0.1))
	p.poser("tete", Vector3(-maxf(gueule, 0.0), 0, 0) + cr, cd)
	p.poser("yeux", cr + Vector3(0, sin(t * 2.0) * 0.4, 0), cd + Vector3(0, 0.12 * e, 0), montre)
	p.poser("langue", cr + Vector3(0.25 + sin(t * 9.0) * 0.18, sin(t * 6.0) * 0.3, 0), cd, montre)
	for n in ["patte_ag", "patte_ad", "patte_arg", "patte_ard"]:
		var s := sin(c + (0.0 if n in ["patte_ag", "patte_ard"] else PI))
		p.poser(n, Vector3(s * 0.7 * marche, 0, 0), Vector3(0, 0.12 * e + maxf(s, 0.0) * 0.1 * marche, 0), montre)
