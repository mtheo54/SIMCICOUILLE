class_name Olympia
extends Secret
## Chapitre 2. Au-dessus du jour, un parvis de marbre et dix statues. Monsieur Soleil y amène le héros : il est le dixième.
## On défie toujours le suivant : un escalier de pierre se bâtit dans le vide (sauts), et le combattant attend en haut.
## Tomber ramène au dernier drapeau ; perdre, au bord de l'arène d'en haut, sans refaire l'escalier.

const OR := Color(1.0, 0.82, 0.38)
const PARVIS := 24.0
const RA := 23.0                         # l'arène d'en haut
const PHRASES := {
	10: "« Dixième. J'ai mis cent ans à être dixième. Vas-y, ils t'attendent. Fais attention : là-haut, les marches n'aiment pas qu'on s'arrête. »",
	8: "« Tu as battu Vive ! Elle court encore, je crois. Dans l'autre sens. »",
	7: "« Brisemont m'a cassé une chaise, un jour. En s'excusant. »",
	6: "« Mire t'a raté ? Garde ça pour toi. Elle en serait malade. »",
	5: "« Il a fermé tous ses yeux ? Tous ? Alors tu es quelqu'un de bien. »",
	4: "« Filante est tombée, et elle a ri. On ne l'avait jamais entendue rire. »",
	3: "« Enclume va refaire les marches. En mieux. Je préfère te prévenir. »",
	2: "« Marée reviendra. Elle revient toujours. Mais toi, tu es déjà plus haut. »",
	1: "« Il ne reste que lui. Il est là depuis toujours. Moi, je me couche, maintenant. Lui, personne ne lui a jamais montré. »",
	0: "« Tu sais quoi ? Il dort. Il ronfle, même. C'est toi, le premier. Et maintenant, tu fais quoi du reste de la journée ? »",
}

var phase := "parvis"                    # parvis, montee, haut, combat
var rang := 0                            # celui qu'on va chercher
var marches: Array = []                  # {n, genre, p, t, ...}
var _repere := Vector3.ZERO              # là où l'on revient en tombant
var _haut := Vector3.ZERO                # milieu de l'arène d'en haut (dans notre repère)
var _course: Node3D
var _statues := {}
var _soleil: Acteur
var _marbre: StandardMaterial3D
var _dalle: StandardMaterial3D            # le sol, sombre : les annonces rouges doivent se lire d'un coup d'œil
var _dore: StandardMaterial3D
var _bleu: StandardMaterial3D


## Le rang du prochain à battre ; 0 : tous battus
static func suivant(c: Combat) -> int:
	return c.olympia - 1


func centre() -> Vector3:
	return Vector3(-9000, 1500, 4000)


func depart() -> Vector3:
	return centre() + Vector3(0, 0.3, 17)


func sol(x: float, z: float) -> float:
	var c := centre()
	if rang > 0 and Vector2(x - c.x - _haut.x, z - c.z - _haut.z).length() < RA + 1.5:
		return c.y + _haut.y
	return c.y if Vector2(x - c.x, z - c.z).length() < PARVIS + 1.0 else c.y - 300.0


func niveau() -> float:
	return centre().y + (_haut.y if phase in ["haut", "combat"] else 0.0)


func _recul() -> float:
	return 5.0


func _construire() -> void:
	_ambiance(Color(0.32, 0.56, 0.92), Color(0.96, 0.9, 0.8), 0.65, 0.0006)
	env.glow_intensity = 0.42
	_marbre = _mat(Color(0.84, 0.83, 0.86))
	_dalle = _mat(Color(0.34, 0.35, 0.46))
	_marbre.roughness = 0.42
	_dore = _mat(Color(1.0, 0.78, 0.32), 0.5)
	_bleu = _mat(Color(0.48, 0.72, 1.0), 1.0)
	_rond(PARVIS, Vector3.ZERO, self)
	# arches dorées célestes encadrant le parvis (ambiance Paradis)
	for side: float in [-1.0, 1.0]:
		for k in 3:
			var z := 8.0 - k * 10.0
			_bloc(Vector3(1.1, 8.5, 1.1), Vector3(side * 16.5, 4.25, z), _marbre)
			_maille(Reveil._boite(1.6, 0.4, 1.6), _dore, Vector3(side * 16.5, 8.65, z))
	var ciel := MeshInstance3D.new()          # un cadran immense, au loin : midi, toujours midi
	ciel.mesh = Reveil._tore(120.0, 126.0)
	ciel.material_override = _dore
	add_child(ciel)
	ciel.position = Vector3(0, 90, -520)
	ciel.rotation = Vector3(PI * 0.5, 0, 0)
	for k in 12:
		var a := k * TAU / 12.0
		var b := _maille(Reveil._boite(5, 26, 4), _dore, ciel.position + Vector3(sin(a) * 104.0, cos(a) * 104.0, 0))
		b.rotation.z = -a
	var r := RandomNumberGenerator.new()
	r.seed = 12
	var nuage := _mat(Color(0.72, 0.78, 0.92))
	for i in 60:
		var a := r.randf() * TAU
		var d := r.randf_range(70, 330)
		var s := SphereMesh.new()
		s.radius = r.randf_range(9, 26)
		s.height = s.radius * 0.8
		s.radial_segments = 10
		s.rings = 5
		_maille(s, nuage, Vector3(sin(a) * d, r.randf_range(-46, -18), cos(a) * d))
	for k in 10:                              # dix statues, cinq de chaque côté ; le premier au fond
		var g := 10 - k
		var x := -10.5 if k % 2 == 0 else 10.5
		var p := Vector3(x * (1.0 - 0.05 * (k / 2)), 0, 10.0 - (k / 2) * 6.2)
		_bloc(Vector3(2.8, 2.2, 2.8), p + Vector3.UP * 1.1, _marbre)
		_maille(Reveil._boite(3.1, 0.25, 3.1), _dore, p + Vector3.UP * 2.25)
		var a := Acteur.new()
		add_child(a)
		a.position = p + Vector3.UP * 2.35
		if g == 10:
			a.installer("samourai")
			BossSoleil._vetir(a)
			a.scale = Vector3.ONE * 1.5
		else:
			var f := Olympiens.fiche("olympe_%d" % g)
			a.installer(f.tenue if f.tenue != "" else heros.classe)
			a.scale = Vector3.ONE * minf(float(f.geant), 1.9)
			BossOlympien.vetir(a, f, g < monde.combat.olympia)
		a.vivre(0.05, Vector3.ZERO, -signf(x) * PI * 0.5, true)
		_statues[g] = a
	for x: float in [-1.0, 1.0]:              # la porte, au bout de l'allée
		for y in 3:
			_bloc(Vector3(2.2, 4.0, 2.2), Vector3(4.6 * x, 2.0 + 4.0 * y, -PARVIS + 2.0), _marbre)
	_bloc(Vector3(13, 1.8, 3), Vector3(0, 12.8, -PARVIS + 2.0), _marbre)
	_maille(Reveil._boite(13.4, 0.35, 3.3), _dore, Vector3(0, 11.8, -PARVIS + 2.0))
	_soleil = Acteur.new()
	add_child(_soleil)
	_soleil.installer("samourai")
	_soleil.scale = Vector3.ONE * 1.5
	BossSoleil._vetir(_soleil)
	_soleil.position = Vector3(3.4, 0, 9.5)


func _rond(r: float, p: Vector3, parent: Node) -> void:
	var s := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = 3.0
	f.shape = c
	s.add_child(f)
	parent.add_child(s)
	s.position = p + Vector3.DOWN * 1.5
	_maille(Reveil._tube(r, 3.0, r - 3.0, 40), _dalle, Vector3.ZERO, s)
	for k in 3:
		_maille(Reveil._tore(r * (0.35 + 0.31 * k) - 0.35, r * (0.35 + 0.31 * k) - 0.1), _dore, Vector3(0, 1.45, 0), s)


func _eclairer(so: DirectionalLight3D) -> void:
	so.light_energy = 0.95
	so.light_color = Color(1.0, 0.95, 0.85)
	so.rotation = Vector3(-0.95, 0.5, 0)


func _presenter() -> void:
	monde.interface.annoncer("L'OLYMPIA", OR, "CHAPITRE 2")
	_parler()


func _parler() -> void:
	var p := int(monde.combat.olympia) - 1
	monde.ecran.message(PHRASES.get(p if p < 9 else 10, ""), OR)


# ---------------------------------------------------------------- l'escalier

## Bâtit la montée vers le combattant g. Plus il est haut, plus elle est longue, étroite et capricieuse.
func monter(g: int) -> void:
	_ranger_course()
	rang = g
	phase = "montee"
	essais = 0
	_course = Node3D.new()
	add_child(_course)
	var r := RandomNumberGenerator.new()
	r.seed = 9100 + g
	var k := (9 - g) / 8.0
	var genres := ["fixe", "fixe", "fond"]
	if g <= 8: genres.append("glisse")
	if g <= 7: genres.append("clignote")
	if g <= 6: genres.append("barre")
	if g <= 5: genres.append_array(["clignote", "glisse"])
	if g <= 3: genres.append_array(["fond", "barre"])
	var p := Vector3(0, 0, -PARVIS)
	var cap := 0.0
	var demi := 0.0
	var avant := ""
	var n := 12 + int(k * 16.0)
	for i in n:
		var halte := i % 6 == 5
		var genre: String = "halte" if halte else genres[r.randi() % genres.size()]
		if genre == avant and genre != "fixe":
			genre = "fixe"
		var t := 6.0 if halte else (8.0 if genre == "barre" else lerpf(4.4, 2.7, k) * r.randf_range(0.9, 1.15))
		var saut := r.randf_range(4.2, 5.4) + 2.4 * k
		if genre in ["glisse", "clignote"] or avant in ["glisse", "clignote"]:
			saut *= 0.72
		cap = clampf(cap + r.randf_range(-0.6, 0.6), -0.9, 0.9)
		p += Vector3(-sin(cap), 0, -cos(cap)) * (demi + saut + t * 0.5) + Vector3.UP * (r.randf_range(0.5, 1.5) + 0.5 * k)
		demi = t * 0.5
		avant = genre
		_marche(genre, p, t, r)
	p += Vector3(-sin(cap), 0, -cos(cap)) * (demi + 5.0 + RA) + Vector3.UP * 0.8
	_haut = p
	_dalle.albedo_color = Color(0.3, 0.31, 0.42).lerp(Color(Olympiens.FICHES["olympe_%d" % g].couleur).darkened(0.55), 0.3)
	_rond(RA, p, _course)
	for i in 14:
		var a := i * TAU / 14.0
		var q := p + Vector3(sin(a), 0, cos(a)) * (RA + 5.0)
		_maille(Reveil._tube(1.1, 13.0, 0.9, 12), _marbre, q + Vector3.UP * 3.0, _course)
		_maille(Reveil._boite(3.0, 0.9, 3.0), _dore, q + Vector3.UP * 9.9, _course)
	_repere = Vector3(0, 0.3, -PARVIS + 4.0)
	_poser_champion()
	Bruits.jouer(heros, "craque", heros.global_position, 0.5, 6.0)
	monde.ecran.secousse(0.8)
	monde.ecran.message("Les marches arrivent. Le vide aussi.", OR)


func _marche(genre: String, p: Vector3, t: float, r: RandomNumberGenerator) -> void:
	var b := AnimatableBody3D.new()
	b.sync_to_physics = false
	b.set_meta("relief", true)
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(t, 0.8, t)
	f.shape = s
	f.position.y = -0.4
	b.add_child(f)
	_course.add_child(b)
	b.position = p
	var mat: Material = {"halte": _dore, "clignote": _bleu, "fond": _mat(Color(0.86, 0.62, 0.5)), "glisse": _mat(Color(0.6, 0.85, 0.7))}.get(genre, _marbre)
	_maille(Reveil._boite(t, 0.8, t), _marbre if genre == "halte" else mat, Vector3(0, -0.4, 0), b)
	if genre != "clignote":
		_maille(Reveil._boite(t * 0.7, 1.2, t * 0.7), _marbre, Vector3(0, -1.3, 0), b)
	var m := {"n": b, "f": f, "genre": genre, "p": p, "t": t, "h": r.randf() * TAU, "etat": 0.0, "axe": Vector3(1, 0, 0)}
	match genre:
		"halte":
			_maille(Reveil._tube(0.07, 3.4, 0.07, 6), _dore, Vector3(t * 0.38, 1.7, t * 0.38), b)
			m["drapeau"] = _maille(Reveil._boite(1.2, 0.7, 0.05), _bleu, Vector3(t * 0.38 - 0.6, 3.0, t * 0.38), b)
		"barre":
			var bras := Node3D.new()
			b.add_child(bras)
			_maille(Reveil._boite(t * 0.94, 0.3, 0.3), _mat(Color(1.0, 0.35, 0.3), 1.2), Vector3(0, 0.55, 0), bras)
			_maille(Reveil._tube(0.35, 1.0, 0.35, 10), _dore, Vector3(0, 0.5, 0), b)
			m["bras"] = bras
			m["repit"] = 0.0
	marches.append(m)


func _ranger_course() -> void:
	marches.clear()
	if is_instance_valid(boss):
		boss.queue_free()
	boss = null
	if is_instance_valid(_course):
		_course.queue_free()
	_course = null
	rang = 0


func _sur(m: Dictionary, h: Vector3) -> bool:
	var l: Vector3 = (m.n as Node3D).to_local(h)
	return heros.au_sol and absf(l.x) < float(m.t) * 0.5 + 0.4 and absf(l.z) < float(m.t) * 0.5 + 0.4 and l.y > -0.3 and l.y < 0.6


func _bouger(dt: float, h: Vector3) -> void:
	var al := allure()
	for m in marches:
		var n: AnimatableBody3D = m.n
		match String(m.genre):
			"glisse":
				var neuf := (m.p as Vector3) + (m.axe as Vector3) * sin(_t * 0.9 * al + float(m.h)) * 3.2
				var delta := neuf - n.position
				n.position = neuf
				if _sur(m, h):
					heros.global_position += delta
					heros.pivot_cam.global_position += delta
			"fond":                          # elle tremble, tombe, puis revient
				if m.etat == 0.0 and _sur(m, h):
					m.etat = 0.001
				elif m.etat > 0.0:
					m.etat += dt * al
					var e: float = m.etat
					n.position = (m.p as Vector3) + (Vector3(sin(e * 50.0) * 0.06, 0, 0) if e < 0.9 else Vector3.DOWN * pow(e - 0.9, 2.0) * 14.0)
					if e > 3.2:
						m.etat = 0.0
						n.position = m.p
			"clignote":                      # pleine, puis pâle (attention), puis plus rien
				var u := fposmod(_t * al + float(m.h), 4.4)
				(m.f as CollisionShape3D).disabled = u > 3.0
				n.visible = u < 2.3 or (u < 3.0 and fmod(u, 0.2) < 0.12)
			"halte":
				if _repere.distance_to((m.p as Vector3) + Vector3.UP * 0.3) > 0.5 and phase == "montee" and _sur(m, h) and (m.p as Vector3).z < _repere.z:
					_repere = (m.p as Vector3) + Vector3.UP * 0.3
					(m.drapeau as MeshInstance3D).material_override = _dore
					Bruits.jouer(heros, "gemme", h, 0.9, 4.0)
					Vfx.onde(self, h, OR, 6.0, 0.4)
			"barre":
				var bras: Node3D = m.bras
				bras.rotation.y += dt * 1.5 * al * (1.0 if float(m.h) > PI else -1.0)
				m.repit = maxf(float(m.repit) - dt, 0.0)
				var l := bras.to_local(h)
				if m.repit <= 0.0 and absf(l.z) < 0.55 and absf(l.x) < float(m.t) * 0.47 and l.y > -0.4 and l.y < 0.65:
					m.repit = 0.8
					heros.velocity += (h - n.global_position).slide(Vector3.UP).normalized() * 12.0 + Vector3.UP * 5.0
					Bruits.jouer(heros, "choc", h, 1.1, 3.0)
					monde.ecran.secousse(0.5)


# ---------------------------------------------------------------- le combat

func _poser_champion() -> void:
	if is_instance_valid(boss):
		boss.queue_free()
	for n in get_tree().get_nodes_in_group("menace"):
		(n as Node).queue_free()
	var nom := "olympe_%d" % rang
	var b := BossOlympien.new()
	boss = b
	b.magie = monde.combat.magie
	b.set_meta("sanctuaire", true)
	b.maison = centre() + _haut
	b.attend = true
	b.rayon_arene = RA
	add_child(b)
	b.global_position = centre() + _haut + Vector3(0, 0, -6)
	b.preparer(nom, int(Olympiens.FICHES[nom].niveau), heros)
	b.vaincu.connect(monde.combat.ennemi_vaincu)
	b.vaincu.connect(func(_c: Cible) -> void: _gagne())
	b.enrage.connect(func(x: Boss) -> void: monde.ecran.message("%s ne joue plus." % x.fiche.nom, x.fiche.couleur))
	etat = "attente"


func _gagne() -> void:
	etat = "gagne"
	phase = "gagne"
	heros.face_boss = false
	var c: Combat = monde.combat
	var f := Olympiens.fiche("olympe_%d" % rang)
	c.olympia = mini(c.olympia, rang)
	monde.envers.agrandir()
	c.gagner_xp(float(f.xp) * float(Difficulte.d().xp))
	c.pv = c.pv_max
	c.mana = c.mana_max
	if rang == 1:
		Reliques.gagner(c, "laurier", int(Qualite.o.difficulte))
	elif rang == 5:
		monde.interface.message("PALIER OLYMPIA (5e) : +1 500 XP bonus !", OR)
		c.gagner_xp(1500.0)
	elif rang == 3:
		monde.interface.message("PALIER OLYMPIA (3e) : +3 000 XP bonus !", OR)
		c.gagner_xp(3000.0)
	c.sauver()
	Bruits.jouer(heros, "victoire", heros.global_position, 1.0, 2.0)
	Note.montrer(monde, "olympe_%d" % rang, essais)
	monde.ecran.message(f.apres, f.couleur)
	await _attendre(5.0)
	if not is_inside_tree() or dedans != self or _fermee:
		return
	var g := rang
	monde.envers.occupe = true
	heros.fige = true
	await _couvrir()
	_ranger_course()
	phase = "parvis"
	etat = "attente"
	BossOlympien.vetir(_statues[g], Olympiens.fiche("olympe_%d" % g), true)
	_placer()
	_decouvrir()
	heros.fige = false
	monde.envers.occupe = false
	if g == 1:
		monde.interface.annoncer("TU ES LE PREMIER", OR, "FIN DU CHAPITRE 2")
	else:
		monde.interface.annoncer("%dE DE L'OLYMPIA" % g, OR, "ENCORE %d AU-DESSUS DE TOI" % (g - 1))
	_parler()


## La vie est tombée à zéro
func recommencer() -> void:
	if etat == "gagne":
		return
	monde.combat.pv = monde.combat.pv_max
	monde.combat.mana = monde.combat.mana_max
	monde.ecran.flash_ecran(0.5)
	if phase in ["haut", "combat"]:
		essais += 1
		_poser_champion()
		phase = "haut"
		_mettre_en(_haut + _bord())
	else:
		_mettre_en(_repere if phase == "montee" else depart() - centre())


func _bord() -> Vector3:
	return Vector3(0, 0.3, RA - 4.0)


func _mettre_en(p: Vector3) -> void:
	heros.global_position = centre() + p
	heros.velocity = Vector3.ZERO
	heros.arreter_tout()
	heros.sans_lissage()
	heros.pivot_cam.global_position = heros.global_position + Vector3.UP * 1.55


## Depuis l'écran du défi : la difficulté est choisie, la porte s'ouvre
func defier(difficulte: int) -> void:
	if _difficulte < 0:
		_difficulte = int(Qualite.o.difficulte)
	Qualite.o.difficulte = clampi(difficulte, 0, 3)
	Difficulte.regler_alertes()
	Note.debut(monde.combat)
	monter(suivant(monde.combat))


func _physics_process(dt: float) -> void:
	if dedans != self or _fermee:
		return
	if not is_instance_valid(boss):
		boss = null
	_t += dt
	if _soleil:
		var v := heros.global_position - _soleil.global_position
		_soleil.vivre(dt, Vector3.ZERO, atan2(v.x, v.z), true)
	var h := heros.global_position
	_bouger(dt, h)
	heros.face_boss = boss != null and phase == "combat"
	heros.recul_boss = _recul()
	if monde.envers.occupe or heros.fige:
		return
	var l := h - centre()
	match phase:
		"parvis":
			if l.y < -14.0:
				_placer()
		"montee":
			if l.y < minf(_repere.y, l.y + 1.0) - 16.0 or l.y < _plancher(l):
				monde.ecran.flash_ecran(0.3)
				_mettre_en(_repere)
			elif (l - _haut).slide(Vector3.UP).length() < RA - 1.5 and absf(l.y - _haut.y) < 1.5:
				phase = "haut"
				monde.interface.annoncer(String(boss.fiche.nom).to_upper(), boss.fiche.couleur, String(boss.fiche.titre).to_upper())
				monde.ecran.message(boss.fiche.avant, boss.fiche.couleur)
		"haut", "combat":
			if l.y < _haut.y - 9.0:
				var d := (l - _haut).slide(Vector3.UP).normalized() * (RA - 4.0)
				if phase == "combat":
					_ramener(centre() + _haut + d + Vector3.UP * 0.4)
				else:
					_mettre_en(_haut + d + Vector3.UP * 0.4)
	var t := ""
	match phase:
		"parvis":
			if _a_la_porte(l):
				t = "%s : DÉFIER LE %s" % [Touches.nom("agir"), "PREMIER" if suivant(monde.combat) == 1 else "%dE" % suivant(monde.combat)]
			elif pres_de_l_entree():
				t = "%s : REDESCENDRE EN VILLE" % Touches.nom("agir")
			elif heros.global_position.distance_to(_soleil.global_position) < 3.6:
				t = "%s : PARLER À MONSIEUR SOLEIL" % Touches.nom("agir")
		"montee":
			if l.distance_to(_repere) < 4.0:
				t = "%s : ABANDONNER LA MONTÉE" % Touches.nom("agir")
		"haut":
			t = "%s : COMMENCER LE COMBAT" % Touches.nom("agir")
	monde.interface.invite = t if not monde.ecran_ouvert() else ""


## Sous la marche la plus proche, et bien en dessous : on tombe
func _plancher(l: Vector3) -> float:
	var y := l.y
	var d := INF
	for m in marches:
		var e := (l - (m.p as Vector3)).slide(Vector3.UP).length()
		if e < d:
			d = e
			y = (m.p as Vector3).y
	return y - 12.0


func _a_la_porte(l: Vector3) -> bool:
	return suivant(monde.combat) > 0 and Vector2(l.x, l.z + PARVIS - 3.0).length() < 5.0


func agir() -> bool:
	if monde.envers.occupe or heros.fige or monde.ecran_ouvert():
		return false
	var l := heros.global_position - centre()
	match phase:
		"parvis":
			if _a_la_porte(l):
				monde.defi.ouvrir("olympe_%d" % suivant(monde.combat))
				return true
			if pres_de_l_entree():
				sortir()
				return true
			if heros.global_position.distance_to(_soleil.global_position) < 3.6:
				_parler()
				return true
		"montee":
			if l.distance_to(_repere) < 4.0:
				_ranger_course()
				phase = "parvis"
				_placer()
				return true
		"haut":
			phase = "combat"
			etat = "combat"
			boss.attend = false
			boss._reveil()
			return true
	return false


func ranger() -> void:
	rang = 0
	super()
