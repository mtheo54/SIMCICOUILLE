class_name PosesMonstres
extends RefCounted
## Le jeu d'acteur des monstres. Chaque espèce se reconnaît de loin, rien qu'à sa façon de bouger :
##   gobelin       il ricane et sautille, gourdin sur l'épaule ; tournoie comme une toupie puis a le tournis
##   champignon    il danse sur place et vrille à chaque bond ; se cache sous son chapeau, qui explose en spores
##   œil volant    il cligne et fait des boucles ; recule, fixe, puis fonce en vrille
##   golem         un simple tas de rochers… qui se déplie ; se roule en boule et charge
##   gelée         elle rampe en accordéon ; s'aplatit en flaque, glisse et retombe de tout son poids
##   loup          il hurle pour appeler la meute, tourne autour de sa proie, bondit
##   scorpion      il pianote et court en crabe par à-coups ; s'enterre et ressort sous tes pieds
##   squelette     il bouge par saccades, perd sa tête ; lance son bras, qui revient ; se recompose une fois
##   épouvantail   il se fige quand tu le regardes ; tourne sur son piquet, faux tendue
##   gardien       il se frappe la poitrine, le sol tremble à chaque pas
## « rac » est le mouvement du corps entier : tour (rotation autour de « pivot ») et leve (déplacement).

const DUREE_CRI := {"gobelin": 0.95, "champignon": 0.7, "oeil_volant": 0.7, "cristallin": 1.1, "slime": 0.6, "loup": 1.25, "scorpion": 0.8,
	"squelette": 1.0, "epouvantail": 0.35, "gardien": 1.5,
	"sanglier": 0.9, "souche": 1.0, "crapaud": 0.8, "cactus": 1.1, "bonhomme": 0.9, "tortue": 0.9, "feu_follet": 0.7, "corbeau": 0.8,
	"chauve_souris": 0.7, "araignee": 0.9, "taupe": 0.9, "abeille": 0.7, "crabe": 0.8, "meduse": 0.7, "mimique": 1.0}


static func animer(m: Monstre, vit: float) -> void:
	var p := m.pantin
	var t := m._t
	p.tour = Vector3.ZERO
	p.leve = Vector3.ZERO
	p.pivot = 0.5
	# anticipation (0 → 1 pendant qu'il arme), frappe (1 → 0 juste après le coup), douleur
	var arme := 1.0 - clampf(m._armer / Monstre.ARME, 0.0, 1.0) if m._armer > 0.0 else 0.0
	var frappe := clampf((m._frappe - 0.75) / 0.25, 0.0, 1.0)
	var mal := clampf(m._coup / 0.35, 0.0, 1.0)
	var marche := clampf(vit / 3.0, 0.0, 1.0)
	var calme := (1.0 - m._eveille) * (1.0 - marche)          # au repos, il fait son petit numéro
	var cri := 1.0 - m._cri / float(DUREE_CRI[m.espece]) if m._cri > 0.0 else -1.0
	var u := m._nt / m._nd if m._en_numero else -1.0
	var tangue := 0.0                                          # tournis (après la toupie ou la boule)
	if m._etourdi > 0.0 and m._tournis:
		tangue = minf(m._etourdi * 2.0, 1.0)
		p.tour = Vector3(sin(t * 7.0) * 0.25, sin(t * 3.5) * 0.5, cos(t * 7.0) * 0.25) * tangue
		p.pivot = 0.0
	match m.espece:
		"gobelin":
			_gobelin(p, t, vit, marche, calme, arme, frappe, mal, cri, u)
		"squelette":
			_squelette(m, p, t, vit, marche, calme, arme, frappe, mal, cri, u)
		"champignon":
			_champignon(m, p, t, calme, arme, frappe, mal, cri, u)
		"oeil_volant":
			_oeil(p, t, marche, calme, arme, frappe, mal, cri, u)
		"slime":
			_slime(m, p, t, marche, arme, frappe, mal, cri, u)
		"loup":
			_loup(p, t, vit, marche, calme, arme, frappe, mal, cri, u)
		"scorpion":
			_scorpion(p, t, vit, marche, calme, arme, frappe, mal, cri, u)
		"epouvantail":
			_epouvantail(m, p, t, marche, arme, frappe, mal, cri, u)
		"cristallin":
			_golem(m, p, t, vit, marche, arme, frappe, mal, cri, u)
		"gardien":
			_gardien(m, p, t, vit, marche, arme, frappe, mal, cri)
		"chauve_souris", "araignee", "taupe", "abeille", "crabe", "meduse", "mimique":
			PosesFaune.animer(m, p, t, vit, marche, calme, arme, frappe, mal, cri, u)
		_:
			PosesBiomes.animer(m, p, t, vit, marche, calme, arme, frappe, mal, cri, u)


## 0 avant a, 1 après b, en douceur
static func _l(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


## Monte de a à b, redescend de c à d
static func _creneau(a: float, b: float, c: float, d: float, x: float) -> float:
	return _l(a, b, x) * (1.0 - _l(c, d, x))


static func _gobelin(p: Pantin, t: float, vit: float, marche: float, calme: float, arme: float, frappe: float, mal: float, cri: float, u: float) -> void:
	# il sautille d'un pied sur l'autre (deux petits bonds par jambe), la tête en contretemps
	var c := t * (4.0 + vit * 1.1)
	var pas := sin(c)
	var bond := absf(sin(c * 2.0))
	# au repos : il se gratte la tête, puis se plie de rire
	var cycle := fmod(t, 5.0)
	var rit := _creneau(3.0, 3.2, 4.5, 4.8, cycle) * calme
	var gratte := _creneau(0.6, 0.9, 2.2, 2.5, cycle) * calme
	var secoue := sin(t * 26.0)
	var cr := Vector3(0.12 * marche - arme * 0.35 + frappe * 0.55 + rit * (0.35 + secoue * 0.07), 0, pas * 0.34 * marche)
	var cd := Vector3(0, bond * 0.2 * marche - arme * 0.06 + rit * absf(secoue) * 0.05, 0)
	var ce := Vector3(1.0 + (1.0 - bond) * 0.12 * marche + arme * 0.12, 1.0 - (1.0 - bond) * 0.16 * marche - arme * 0.15 + frappe * 0.12 + sin(t * 3.0) * 0.03, 1.0 + arme * 0.1)
	var tete := Vector3(-0.12 - mal * 0.6 + arme * 0.25 - rit * 0.75 + gratte * 0.2, sin(t * 0.9) * 0.4 * calme, -pas * 0.4 * marche + gratte * 0.35)
	var bg := Vector3(-pas * 0.9 * marche + arme * 0.6 - gratte * 2.5 + gratte * sin(t * 22.0) * 0.22 - rit * 0.9, 0, -0.25 - arme * 0.3 + rit * 0.6)
	# gourdin posé sur l'épaule ; levé derrière la tête, puis abattu
	var bd := Vector3(-2.2 * marche + sin(c * 2.0) * 0.12 * marche - arme * (2.8 - 2.2 * marche) + frappe * 1.6, 0, 0.25 + arme * 0.2 - 0.25 * marche)
	if cri >= 0.0:
		# il te montre du doigt, saute de joie et tape trois fois le sol avec son gourdin
		var tape := absf(sin(cri * PI * 3.0))
		cd.y = tape * 0.3
		cr = Vector3(0.45 - tape * 0.6, 0, 0)
		bd = Vector3(-0.3 - tape * 2.4, 0, 0.3)
		bg = Vector3(-1.6, 0.2, 0.1)
		tete = Vector3(-0.5, 0, secoue * 0.12)
	if u >= 0.0:
		var vise := _creneau(0.0, 0.18, 0.22, 0.28, u)
		var file := _creneau(0.22, 0.3, 0.72, 0.8, u)
		p.tour.y = -vise * 1.3 + _l(0.22, 0.8, u) * TAU * 6.0          # six tours sur lui-même
		p.pivot = 0.0
		p.tour.z = sin(t * 9.0) * 0.16 * file
		cr = Vector3(-0.1 * file, 0, 0)
		cd.y = 0.1 * file - vise * 0.1
		ce = Vector3(1.0 - 0.12 * file, 1.0 + 0.2 * file - vise * 0.2, 1.0 - 0.12 * file)
		bd = Vector3(-1.5 * file, -0.6 * vise, 1.35 * file + vise * 0.6)
		bg = Vector3(-1.5 * file, 0, -1.35 * file)
		tete = Vector3(-0.35 * file, 0, 0)
	p.poser("corps", cr, cd, ce)
	p.poser("tete", tete, Vector3(0, cd.y, 0), Vector3.ONE * (1.0 + mal * 0.15))
	p.poser("bras_g", bg, Vector3(0, cd.y, 0))
	p.poser("bras_d", bd, Vector3(0, cd.y, 0), Vector3(1.0, 1.0 + frappe * 0.25, 1.0))
	p.poser("pied_g", Vector3(pas * 1.1 * marche, 0, 0), Vector3(0, maxf(-pas, 0.0) * 0.22 * marche + cd.y * 0.6, 0))
	p.poser("pied_d", Vector3(-pas * 1.1 * marche, 0, 0), Vector3(0, maxf(pas, 0.0) * 0.22 * marche + cd.y * 0.6, 0))


static func _squelette(m: Monstre, p: Pantin, t0: float, vit: float, marche: float, calme: float, arme: float, frappe: float, mal: float, cri: float, u: float) -> void:
	# image par image, comme une vieille marionnette : la pose ne change que 7 fois par seconde, sans adoucir
	var t := floorf(t0 * 7.0) / 7.0
	var tr := floorf(t0 * 14.0)
	var claque := (fmod(tr, 2.0) - 0.5) * 0.05
	if m._tas > 0.0:
		# en tas : les os tremblent, puis se remettent en place un par un
		var r := 1.0 - m._tas / Monstre.DUREE_TAS
		var i := 0
		for x in [["pied_g", Vector3(1.4, 0.4, 0.3), Vector3(-0.35, -0.58, 0.25)], ["pied_d", Vector3(-1.3, -0.6, 0), Vector3(0.4, -0.58, -0.1)], ["corps", Vector3(1.45, 0.3, 0), Vector3(0, -0.6, -0.1)],
			["bras_g", Vector3(1.2, 0.8, -0.6), Vector3(-0.3, -1.08, 0.4)], ["bras_d", Vector3(-1.3, 0.3, 0.9), Vector3(0.45, -1.08, 0.3)], ["tete", Vector3(0.3, 0.7, 0.4), Vector3(0.05, -1.08, 0.5)]]:
			var k := 1.0 - _l(0.5 + i * 0.07, 0.58 + i * 0.07, r)
			var trem := sin(t0 * 60.0 + i * 2.0) * 0.12 * _l(0.25, 0.5, r) * k
			p.poser(x[0], (x[1] as Vector3) * k + Vector3(trem, 0, trem), (x[2] as Vector3) * k)
			i += 1
		return
	var c := t * (4.5 + vit * 1.4)
	var pas := signf(sin(c)) * pow(absf(sin(c)), 0.5)
	# au repos : sa tête se dévisse, tombe dans sa main, et il la remet
	var cy := fmod(t, 6.0)
	var perd := (1.0 if cy > 3.4 and cy < 5.0 else 0.0) * calme
	var cr := Vector3(0.1 * marche - arme * 0.3 + frappe * 0.5, pas * 0.25 * marche, claque)
	var cd := Vector3(0, absf(pas) * 0.06 * marche, 0)
	var tete := Vector3(-mal * 0.7 - 0.1, (1.2 if cy > 2.8 and cy < 3.4 else sin(t * 0.8) * 0.4) * calme, claque * 3.0)
	var td := cd
	var bg := Vector3(-pas * 0.7 * marche + arme * 0.5, 0, -0.15)
	var bd := Vector3(pas * 0.7 * marche - arme * 2.7 + frappe * 1.3, 0, 0.15 + arme * 0.2)
	if perd > 0.0:
		tete = Vector3(0.3, -0.6, 0.5)
		td = Vector3(-0.28, -0.62, 0.42)
		bg = Vector3(-1.1, 0, 0.35)
	if cri >= 0.0:
		# il claque des dents, la tête fait un tour complet
		tete = Vector3(-0.25, floorf(cri * 8.0) / 8.0 * TAU, 0)
		td.y += 0.12 * (1.0 if fmod(tr, 2.0) > 0.5 else 0.0)
		bg = Vector3(-2.6, 0, -0.5)
		bd = Vector3(-2.6, 0, 0.5)
	if u >= 0.0:
		var vise := 1.0 if u < 0.28 else 0.0
		var lance := 1.0 if u >= 0.28 and u < 0.45 else 0.0
		cr = Vector3(-0.25 * vise + 0.45 * lance, -0.8 * vise + 0.7 * lance, 0)
		bd = Vector3(-2.6 * vise - 1.2 * lance, 0, 0.5)
		bg = Vector3(-1.4, 0, -0.1)           # il attend, la main tendue, que son bras revienne
	p.figer("corps", cr, cd)
	p.figer("tete", tete, td)
	p.figer("bras_g", bg, cd)
	p.figer("bras_d", bd, cd)
	p.figer("pied_g", Vector3(pas * 0.75 * marche, 0, 0), Vector3(0, maxf(-pas, 0.0) * 0.1 * marche, 0))
	p.figer("pied_d", Vector3(-pas * 0.75 * marche, 0, 0), Vector3(0, maxf(pas, 0.0) * 0.1 * marche, 0))


static func _champignon(m: Monstre, p: Pantin, t: float, calme: float, arme: float, frappe: float, mal: float, cri: float, u: float) -> void:
	var s := m._saut
	var tasse := clampf(1.0 - absf(s - 0.15) / 0.15, 0.0, 1.0)
	var air := clampf((s - 0.3) / 0.55, 0.0, 1.0)
	var haut := sin(air * PI)
	if calme > 0.6:
		# il danse : hanche à gauche, hanche à droite, le chapeau suit en retard
		tasse = 0.0
		haut = 0.0
		var d := sin(t * 5.0)
		var tp := absf(cos(t * 5.0))
		p.poser("corps", Vector3(0, d * 0.35, d * 0.32), Vector3(d * 0.1, tp * 0.08, 0), Vector3(1.0 + (1.0 - tp) * 0.14, 1.0 - (1.0 - tp) * 0.16, 1.0 + (1.0 - tp) * 0.14))
		p.poser("tete", Vector3(0, d * 0.5, -d * 0.4), Vector3(d * 0.14, tp * 0.1, 0))
		p.poser("pied_g", Vector3(0, 0, 0), Vector3(0, maxf(-d, 0.0) * 0.12, 0))
		p.poser("pied_d", Vector3(0, 0, 0), Vector3(0, maxf(d, 0.0) * 0.12, 0))
		return
	var etire := clampf((s - 0.3) / 0.25, 0.0, 1.0) * (1.0 - clampf((s - 0.55) / 0.1, 0.0, 1.0)) * 0.35
	var cr := Vector3(-arme * 0.3 + frappe * 0.4, 0, 0)
	var cd := Vector3(0, haut * 0.6, 0)
	var ce := Vector3(1.0 + tasse * 0.35 - etire * 0.3 + arme * 0.2, 1.0 - tasse * 0.4 + etire - arme * 0.3 + frappe * 0.3, 1.0 + tasse * 0.35 - etire * 0.3 + arme * 0.2)
	var tete := Vector3(sin(t * 9.0) * 0.1 * haut - mal * 0.5, 0, cos(t * 7.0) * 0.1)
	var te := Vector3(1.0 + tasse * 0.2 + etire * 0.25 + mal * 0.2, 1.0 - tasse * 0.25 - etire * 0.2, 1.0 + tasse * 0.2 + etire * 0.25 + mal * 0.2)
	var td := cd
	if haut > 0.0 and u < 0.0:
		p.tour.y = air * TAU                    # une pirouette à chaque bond
	if cri >= 0.0:
		# surpris : le chapeau saute en l'air et retombe sur ses yeux
		var vol := sin(cri * PI)
		td = Vector3(0, vol * 0.75 - _l(0.85, 1.0, cri) * 0.12, 0)
		tete = Vector3(0, cri * TAU, 0)
		ce = Vector3(0.9, 1.15, 0.9)
	if u >= 0.0:
		# il rentre sous son chapeau, le chapeau gonfle, tremble… et crache ses spores
		var cache := _creneau(0.0, 0.18, 0.5, 0.56, u)
		var gonfle := _l(0.12, 0.48, u) * (1.0 - _l(0.5, 0.54, u))
		var pouf := _creneau(0.5, 0.55, 0.62, 0.85, u)
		ce = Vector3(1.0 + 0.2 * cache - 0.25 * pouf, 1.0 - 0.75 * cache + 0.55 * pouf, 1.0 + 0.2 * cache - 0.25 * pouf)
		td = Vector3(sin(t * 55.0) * 0.03 * gonfle, -0.1 * cache + 0.45 * pouf, 0)
		te = Vector3(1.0 + 0.95 * gonfle + 0.2 * pouf, 1.0 + 0.75 * gonfle - 0.45 * pouf, 1.0 + 0.95 * gonfle + 0.2 * pouf)
		tete = Vector3(0, 0, sin(t * 48.0) * 0.06 * gonfle)
	p.poser("corps", cr, cd, ce)
	p.poser("tete", tete, td, te)
	p.poser("pied_g", Vector3(-haut * 0.7, 0, -haut * 0.3), Vector3(0, haut * 0.5, 0))
	p.poser("pied_d", Vector3(-haut * 0.7, 0, haut * 0.3), Vector3(0, haut * 0.5, 0))


static func _oeil(p: Pantin, t: float, marche: float, calme: float, arme: float, frappe: float, mal: float, cri: float, u: float) -> void:
	p.pivot = 1.0
	# deux grands coups d'ailes, puis il plane ; il cligne en s'écrasant de haut en bas
	var phase := fmod(t * 2.2, 2.0)
	var bat := sin(phase * TAU * 1.5) if phase < 1.35 else 0.35
	var cligne := _creneau(0.0, 0.05, 0.07, 0.13, fmod(t, 2.7))
	var flotte := sin(t * 2.2) * 0.18 - (0.12 if phase > 1.35 else 0.0)
	var cr := Vector3(0.25 * marche - arme * 0.5 + frappe * 0.6, sin(t * 1.1) * 0.9 * calme, sin(t * 2.0) * 0.2)
	var cd := Vector3(0, flotte, -arme * 0.25 + frappe * 0.35)
	var ce := Vector3(1.0 + cligne * 0.15, 1.0 - cligne * 0.75, 1.0) * (1.0 - arme * 0.15 + frappe * 0.3 + mal * 0.25)
	var ailes := bat * 0.95 - arme * 0.6
	var queue := Vector3(sin(t * 5.0) * 0.5, sin(t * 4.0) * 0.6, 0)
	# au repos : un looping de temps en temps
	var boucle := fmod(t, 7.0)
	if calme > 0.6 and boucle > 5.8:
		p.tour.x = -_l(5.8, 7.0, boucle) * TAU
		p.leve.y = sin((boucle - 5.8) / 1.2 * PI) * 0.7
	if cri >= 0.0:
		# il écarquille : énorme, tremblant, ailes tendues
		var g := _creneau(0.0, 0.2, 0.7, 1.0, cri)
		ce = Vector3.ONE * (1.0 + 0.6 * g)
		cr = Vector3(sin(t * 50.0) * 0.05 * g, 0, 0)
		ailes = 1.1 * g
	if u >= 0.0:
		var vise := _creneau(0.0, 0.2, 0.33, 0.38, u)
		var file := _creneau(0.33, 0.4, 0.72, 0.8, u)
		p.tour.z = _l(0.33, 0.8, u) * TAU * 5.0                # vrille
		cr = Vector3(-0.3 * vise + 0.15 * file, 0, 0)
		cd = Vector3(sin(t * 60.0) * 0.03 * vise, 0, -0.5 * vise + 0.2 * file)
		ce = Vector3(1.0 + 0.3 * vise - 0.25 * file, 1.0 + 0.3 * vise - 0.25 * file, 1.0 - 0.3 * vise + 0.6 * file)
		ailes = 1.2 * vise - 1.1 * file                       # ailes hautes, puis repliées
		queue = Vector3(-0.2 * file, 0, 0)
	p.poser("corps", cr, cd, ce)
	p.poser("aile_g", Vector3(0, 0, -ailes), cd)
	p.poser("aile_d", Vector3(0, 0, ailes), cd)
	p.poser("queue", queue, cd)


static func _slime(m: Monstre, p: Pantin, t: float, marche: float, arme: float, frappe: float, mal: float, cri: float, u: float) -> void:
	p.pivot = 0.0
	# elle rampe en accordéon : s'allonge vers l'avant, puis ramène l'arrière
	var s := m._saut
	var long := sin(s * PI) * marche
	var gel := sin(t * 5.0) * 0.05 + sin(t * 23.0) * 0.12 * mal
	var cr := Vector3(-arme * 0.3 + frappe * 0.5, 0, sin(t * 2.5) * 0.07)
	var cd := Vector3(0, 0, long * 0.12)
	var ce := Vector3(1.0 - long * 0.22 + arme * 0.3 - gel, 1.0 - long * 0.28 - arme * 0.35 + frappe * 0.4 + gel, 1.0 + long * 0.75 - (1.0 - long) * 0.15 * marche + arme * 0.3 - gel)
	if cri >= 0.0:
		# elle s'étire en colonne et frissonne
		var g := _creneau(0.0, 0.3, 0.6, 1.0, cri)
		ce = Vector3(1.0 - 0.35 * g + sin(t * 40.0) * 0.06 * g, 1.0 + 0.8 * g, 1.0 - 0.35 * g - sin(t * 40.0) * 0.06 * g)
	if u >= 0.0:
		if m._vol_plane:
			var v := clampf(m.velocity.y * 0.05, -0.35, 0.4)
			ce = Vector3(1.0 - absf(v) * 0.6, 1.0 + absf(v) * 1.4, 1.0 - absf(v) * 0.6)
			p.tour.x = _l(0.52, 0.85, u) * TAU                  # un salto avant de s'écraser
			p.pivot = 0.35
		else:
			var plat := _creneau(0.0, 0.16, 0.44, 0.5, u) + _creneau(0.86, 0.9, 0.93, 1.0, u)
			ce = Vector3(1.0 + 0.7 * plat + sin(t * 18.0) * 0.08 * plat, 1.0 - 0.82 * plat, 1.0 + 0.7 * plat + cos(t * 15.0) * 0.1 * plat)
			cr = Vector3.ZERO
	p.poser("corps", cr, cd, ce)


static func _loup(p: Pantin, t: float, vit: float, marche: float, calme: float, arme: float, frappe: float, mal: float, cri: float, u: float) -> void:
	# il trotte ; au galop, les pattes avant puis les pattes arrière poussent ensemble
	var gal := _l(4.0, 6.5, vit)
	var g := t * (4.5 + vit * 1.25)
	var ag := sin(g)
	var ad := lerpf(-ag, sin(g + 0.5), gal)
	var rg := lerpf(-ag, sin(g + PI * 0.9), gal)
	var rd := lerpf(ag, sin(g + PI * 0.9 + 0.5), gal)
	var assis := calme * _l(3.0, 3.6, fmod(t, 8.0)) * (1.0 - _l(7.2, 7.8, fmod(t, 8.0)))
	var traque := (1.0 - gal) * marche * 0.12                  # il rase le sol quand il tourne autour de toi
	var cr := Vector3(cos(g) * 0.2 * marche * gal - arme * 0.25 + frappe * 0.35 - assis * 0.55, 0, 0)
	var cd := Vector3(0, absf(ag) * 0.1 * marche * gal - traque - arme * 0.08 - assis * 0.06, 0)
	var ce := Vector3(1.0, 1.0 + sin(t * 3.0) * 0.02 - arme * 0.12, 1.0 + ag * 0.1 * gal)
	var tete := Vector3(-0.1 - mal * 0.5 + arme * 0.35 - frappe * 0.5 + traque * 2.5 + assis * 0.15, sin(t * 1.3) * 0.5 * calme, sin(t * 0.7) * 0.25 * calme)
	var td := Vector3(0, assis * 0.16 - traque, frappe * 0.2)
	var queue := Vector3(-0.3 * marche - assis * 0.5, sin(t * 6.0) * (0.2 + 0.4 * calme), 0)
	var av := Vector2(-ag, -ad) * 0.9 * marche
	var ar := Vector2(rg, rd) * 0.9 * marche + Vector2.ONE * assis * -1.0
	var ay := -assis * 0.26
	if cri >= 0.0:
		# il s'assoit, renverse la tête et hurle à la lune
		var h := _creneau(0.0, 0.22, 0.85, 1.0, cri)
		cr = Vector3(-0.6 * h, 0, 0)
		cd = Vector3(0, -0.04 * h, -0.06 * h)
		tete = Vector3(-1.05 * h + sin(t * 30.0) * 0.04 * h, 0, 0)
		td = Vector3(0, 0.24 * h, -0.12 * h)
		queue = Vector3(-0.8 * h, 0, 0)
		ar = Vector2.ONE * -1.0 * h
		av = Vector2.ONE * 0.1 * h
		ay = -0.26 * h
	if u >= 0.0:
		var vise := _creneau(0.0, 0.2, 0.28, 0.33, u)
		var vole := _creneau(0.28, 0.36, 0.66, 0.74, u)
		var frein := _creneau(0.72, 0.78, 0.9, 1.0, u)
		cr = Vector3(0.22 * vise - 0.35 * vole * (1.0 - _l(0.45, 0.62, u) * 2.0) - 0.2 * frein, 0, sin(t * 34.0) * 0.05 * vise)
		cd = Vector3(0, -0.2 * vise - 0.12 * frein, -0.15 * vise)
		ce = Vector3(1.0 - 0.15 * vole, 1.0 - 0.1 * vise, 1.0 + 0.4 * vole - 0.12 * vise)
		tete = Vector3(0.1 * vise - 0.5 * vole, 0, 0)
		td = Vector3(0, -0.2 * vise, 0.25 * vole)
		av = Vector2.ONE * (0.7 * vise - 1.5 * vole - 0.8 * frein)
		ar = Vector2.ONE * (-0.6 * vise + 1.3 * vole - 0.4 * frein)
		ay = -0.12 * vise
		p.tour.y = frein * 0.9
		queue = Vector3(0.3 * vole, sin(t * 28.0) * 0.5 * vise, 0)
	p.poser("corps", cr, cd, ce)
	p.poser("tete", tete, td)
	p.poser("queue", queue, Vector3(0, ay * 0.7, 0))
	p.poser("patte_ag", Vector3(av.x, 0, 0), Vector3(0, cd.y * 0.4, 0))
	p.poser("patte_ad", Vector3(av.y, 0, 0), Vector3(0, cd.y * 0.4, 0))
	p.poser("patte_arg", Vector3(ar.x, 0, 0), Vector3(0, ay, 0))
	p.poser("patte_ard", Vector3(ar.y, 0, 0), Vector3(0, ay, 0))


static func _scorpion(p: Pantin, t: float, vit: float, marche: float, calme: float, arme: float, frappe: float, mal: float, cri: float, u: float) -> void:
	p.pivot = 0.2
	var g := t * (9.0 + vit * 2.5)
	# il pianote d'une pince puis de l'autre, le dard se balance comme un métronome
	var pi_g := maxf(sin(t * 9.0), 0.0) * (0.35 + 0.35 * calme)
	var pi_d := maxf(sin(t * 9.0 + PI * 0.6), 0.0) * (0.35 + 0.35 * calme)
	var cr := Vector3(-arme * 0.15, sin(g) * 0.14 * marche, sin(g * 0.5) * 0.1 * marche)
	var cd := Vector3(0, absf(sin(g)) * 0.05 * marche, 0)
	var bg := Vector3(-pi_g - arme * 0.4, sin(t * 4.0) * 0.18 - arme * 0.5 + frappe * 0.5, 0)
	var bd := Vector3(-pi_d - arme * 0.4, -sin(t * 4.0 + 1.0) * 0.18 + arme * 0.5 - frappe * 0.5, 0)
	var q := Vector3(-arme * 0.55 + frappe * 0.9, sin(t * 2.6) * 0.45 * calme, sin(t * 2.6) * 0.3)
	var qd := Vector3(0, 0, frappe * 0.35)
	if cri >= 0.0:
		# pinces ouvertes en l'air, il fait vibrer son dard
		var h := _creneau(0.0, 0.2, 0.8, 1.0, cri)
		cr = Vector3(-0.4 * h, 0, 0)
		cd = Vector3(0, 0.12 * h, 0)
		bg = Vector3(-1.1 * h, -0.7 * h, 0)
		bd = Vector3(-1.1 * h, 0.7 * h, 0)
		q = Vector3(0.1 * h, sin(t * 60.0) * 0.18 * h, 0)
	if u >= 0.0:
		var sous := _creneau(0.04, 0.24, 0.72, 0.78, u)
		var jaillit := _creneau(0.72, 0.79, 0.84, 0.96, u)
		p.leve.y = -0.95 * sous + 1.15 * jaillit
		p.tour.y = _l(0.0, 0.24, u) * TAU * 2.0                 # il se visse dans le sable
		p.tour.x = -0.7 * jaillit
		p.pivot = 0.2 * (1.0 - jaillit)
		bg = Vector3(-0.8 * jaillit, 0.6 * sous - 0.8 * jaillit, 0)
		bd = Vector3(-0.8 * jaillit, -0.6 * sous + 0.8 * jaillit, 0)
		q = Vector3(-0.3 * sous + 0.9 * _creneau(0.78, 0.82, 0.88, 0.98, u), 0, sin(t * 16.0) * 0.2 * sous)
		qd = Vector3(0, 0.12 * sous, 0)                       # seul le dard dépasse
	p.poser("corps", cr, cd)
	p.poser("tete", Vector3(-mal * 0.4 + cr.x, sin(t * 1.7) * 0.15, 0), cd)
	p.poser("bras_g", bg, cd)
	p.poser("bras_d", bd, cd)
	p.poser("queue", q, qd + cd)


static func _epouvantail(m: Monstre, p: Pantin, t: float, marche: float, arme: float, frappe: float, mal: float, cri: float, u: float) -> void:
	p.pivot = 0.0
	if m._eveille < 0.3 and cri < 0.0:
		# un épouvantail comme les autres… sauf que sa tête te suit
		p.poser("corps", Vector3(0, 0, sin(t * 0.8) * 0.03))
		p.poser("tete", Vector3(0.35, m._vers_tete, 0.12))
		p.poser("bras_g", Vector3.ZERO)
		p.poser("bras_d", Vector3.ZERO)
		return
	if m._regarde and u < 0.0 and cri < 0.0 and arme <= 0.0 and frappe <= 0.0:
		return                                                # figé dans la pose où tu l'as surpris, le regard sur toi
	# il avance par bonds sur son piquet, une pose désarticulée différente à chaque bond
	var n := floorf(t * 5.0)
	var h := absf(sin(t * 5.0 * PI)) * marche
	var a := fmod(n * 0.618, 1.0) * 2.0 - 1.0
	var b := fmod(n * 0.414, 1.0) * 2.0 - 1.0
	var cr := Vector3(0.25 * marche - arme * 0.35 + frappe * 0.6, a * 0.5 * marche, b * 0.45 * marche)
	var cd := Vector3(0, h * 0.45, 0)
	var tete := Vector3(-mal * 0.6 + a * 0.3, -a * 0.5, b * 0.7 * marche)
	var bg := Vector3(-0.8 * absf(b), 0, a * 0.8 * marche)
	var bd := Vector3(-arme * 1.9 + frappe * 1.3 - 0.5 * absf(a) * marche, -frappe * 0.9, b * 0.7 * marche)
	if cri >= 0.0:
		tete = Vector3(-0.1, 0, 0.9)                          # la tête bascule sur le côté, d'un coup sec
	if u >= 0.0:
		var vise := _creneau(0.0, 0.14, 0.2, 0.26, u)
		var file := _creneau(0.2, 0.28, 0.8, 0.9, u)
		p.tour.y = vise * 1.4 - _l(0.2, 0.9, u) * TAU * 7.0
		p.tour.x = 0.3 * file
		cr = Vector3.ZERO
		cd = Vector3(0, 0.25 * file * absf(sin(t * 14.0)), 0)
		tete = Vector3(0, 0, 0.2)
		bg = Vector3(0, 0, -0.2 * file)
		bd = Vector3(-1.5 * file, 0, 0.1 * file)              # la faux à l'horizontale
	p.poser("corps", cr, cd, Vector3(1.0, 1.0 + h * 0.1 - arme * 0.12, 1.0))
	p.poser("tete", tete, cd)
	p.poser("bras_g", bg, cd)
	p.poser("bras_d", bd, cd)


static func _golem(m: Monstre, p: Pantin, t: float, vit: float, marche: float, arme: float, frappe: float, mal: float, cri: float, u: float) -> void:
	var boule := 0.0
	if u >= 0.0:
		boule = _creneau(0.0, 0.2, 0.84, 0.95, u)
		p.pivot = 0.42
		p.tour.x = m._roule
		p.leve.y = -0.12 * boule
	elif cri >= 0.0:
		boule = 1.0 - _l(0.25, 0.75, cri)
		p.tour.z = sin(t * 45.0) * 0.05 * (1.0 - _l(0.2, 0.3, cri))
	else:
		boule = 1.0 - m._eveille                              # au repos : un tas de rochers
	var c := t * (2.2 + vit * 0.9)
	var pas := sin(c)
	var lourd := absf(pas)
	var ouv := 1.0 - boule
	# il marche en se dandinant, un poing au sol après l'autre
	p.poser("corps", Vector3((0.3 * marche - arme * 0.3 + frappe * 0.45 + sin(t * 1.6) * 0.03) * ouv + boule * 0.9, pas * 0.35 * marche * ouv, pas * 0.12 * marche * ouv),
		Vector3(0, (1.0 - lourd) * 0.06 * marche * ouv - arme * 0.1 - boule * 0.16, 0), Vector3(1.0 + arme * 0.12, 1.0 - arme * 0.12 + frappe * 0.1, 1.0 + arme * 0.12))
	p.poser("tete", Vector3((-mal * 0.5 + arme * 0.2 - 0.25 * marche) * ouv + boule * 1.2, -pas * 0.3 * marche * ouv, 0), Vector3(0, -boule * 0.34, boule * 0.22))
	p.poser("pied_g", Vector3(pas * 0.5 * marche * ouv - boule * 1.3, 0, 0), Vector3(0, maxf(-pas, 0.0) * 0.16 * marche * ouv + boule * 0.12, boule * 0.1))
	p.poser("pied_d", Vector3(-pas * 0.5 * marche * ouv - boule * 1.3, 0, 0), Vector3(0, maxf(pas, 0.0) * 0.16 * marche * ouv + boule * 0.12, boule * 0.1))
	var leve := _creneau(0.55, 0.7, 0.85, 1.0, cri) if cri >= 0.0 else 0.0      # déplié, il cogne ses poings l'un contre l'autre
	var cogne := absf(sin(t * 14.0)) * leve
	p.poser("bras_g", Vector3((-pas * 0.9 * marche - arme * 2.6 + frappe * 1.4) * ouv - boule * 0.9 - leve * 1.4, 0, (-0.15 - arme * 0.2) * ouv + boule * 0.5 + cogne * 0.5), Vector3(boule * 0.12, -boule * 0.2, 0))
	p.poser("bras_d", Vector3((pas * 0.9 * marche - arme * 2.6 + frappe * 1.4) * ouv - boule * 0.9 - leve * 1.4, 0, (0.15 + arme * 0.2) * ouv - boule * 0.5 - cogne * 0.5), Vector3(-boule * 0.12, -boule * 0.2, 0))


static func _gardien(m: Monstre, p: Pantin, t: float, vit: float, marche: float, arme: float, frappe: float, mal: float, cri: float) -> void:
	if m._onde_arme > 0.0:
		arme = 1.0
	var c := t * (2.2 + vit * 0.8)
	var pas := sin(c)
	var lourd := absf(pas)
	var cr := Vector3(0.12 - arme * 0.35 + frappe * 0.5, pas * 0.12 * marche, pas * 0.2 * marche)
	var cd := Vector3(0, (1.0 - lourd) * 0.1 * marche - arme * 0.1, 0)
	var bg := Vector3(pas * 0.45 * marche - arme * 2.7 + frappe * 1.5, 0, -0.15 - arme * 0.2)
	var bd := Vector3(-pas * 0.45 * marche - arme * 2.7 + frappe * 1.5, 0, 0.15 + arme * 0.2)
	var tete := Vector3(-mal * 0.3 + arme * 0.2, -pas * 0.15 * marche, 0)
	if cri >= 0.0:
		# à genoux, il se relève puis se martèle la poitrine
		var genou := 1.0 - _l(0.05, 0.4, cri)
		var tamb := _creneau(0.4, 0.5, 0.92, 1.0, cri)
		var bat := sin(t * 20.0)
		cr = Vector3(0.7 * genou - 0.3 * tamb, 0, 0)
		cd = Vector3(0, -0.45 * genou, 0)
		tete = Vector3(0.6 * genou - 0.5 * tamb, 0, 0)
		bg = Vector3(-0.4 * genou - 1.2 * tamb - maxf(bat, 0.0) * 0.5 * tamb, 0, 0.7 * tamb)
		bd = Vector3(-0.4 * genou - 1.2 * tamb - maxf(-bat, 0.0) * 0.5 * tamb, 0, -0.7 * tamb)
	p.poser("corps", cr, cd, Vector3(1.0 + arme * 0.12, 1.0 + sin(t * 1.5) * 0.02 - arme * 0.12 + frappe * 0.1, 1.0 + arme * 0.12))
	p.poser("tete", tete, cd)
	p.poser("bras_g", bg, cd)
	p.poser("bras_d", bd, cd)
	p.poser("pied_g", Vector3(pas * 0.55 * marche, 0, 0), Vector3(0, maxf(-pas, 0.0) * 0.3 * marche, 0))
	p.poser("pied_d", Vector3(-pas * 0.55 * marche, 0, 0), Vector3(0, maxf(pas, 0.0) * 0.3 * marche, 0))
