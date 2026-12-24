class_name ArenaReveil
extends Arene
## Au pied du Réveil : un cadran de pierre et de laiton posé dans le vide, l'horloge géante juste derrière, des engrenages partout.
## Le cadran est en vingt-cinq morceaux (Morceaux) : entier contre le balancier, il s'abîme à chaque partie de la Nuit blanche.
##   0-1 entier   2 les heures tombent une à une   3 des îles, à toutes les hauteurs   4 les douze heures en orbite   5 le dernier carré

var horloge: Reveil
var _roues: Array = []
var _rouge: OmniLight3D
var num := 0
var _ciel: ShaderMaterial
var _yeux := 0.0
var _paup: Array[ColorRect] = []
var _paup_t := 9.0

const R0 := 8.0
const R1 := 15.8
const R2 := 25.6


func depart() -> Vector3:
	return centre() + Vector3(0, 0.3, 22.0 if num < 2 else 6.6)      # le bord est tombé : on repart du moyeu


func sol(x: float, z: float) -> float:
	return sol_.sol(x, z, heros.global_position.y + 3.0 if heros else INF) if sol_ else centre().y


func _batir() -> void:
	env = Cite.environnement()
	env.ambient_light_color = Color(0.42, 0.26, 0.4)
	env.ambient_light_energy = 0.5
	env.fog_light_color = Color(0.16, 0.035, 0.05)
	env.fog_density = 0.0035
	_ciel = ShaderMaterial.new()
	_ciel.shader = load("res://shaders/cite/ciel_reveil.gdshader")
	env.sky = env.sky.duplicate()
	env.sky.sky_material = _ciel
	horloge = Reveil.new()
	add_child(horloge)
	horloge.position = Vector3(0, 40, -92)
	var laiton := Reveil._metal(Color(0.78, 0.5, 0.2), 0.55, 0.36)
	var noir := Reveil._metal(Color(0.13, 0.13, 0.17), 0.35, 0.42)
	# le cadran gravé : minutes, heures en chiffres romains, deux filets
	var ambre := StandardMaterial3D.new()
	ambre.albedo_color = Color(0.9, 0.6, 0.28)
	ambre.emission_enabled = true
	ambre.emission = Color(1.0, 0.5, 0.18)
	ambre.emission_energy_multiplier = 0.9
	_cadran(noir, laiton, ambre)
	# des roues dentées suspendues tout autour, sur plusieurs plans
	var h := RandomNumberGenerator.new()
	h.seed = 12
	for i in 16:
		var a := lerpf(0.75, TAU - 0.75, i / 15.0)
		var d := h.randf_range(44, 95)
		var r := h.randf_range(5, 14)
		var n := BossReveil._roue_dentee(r)
		add_child(n)
		n.position = Vector3(sin(a) * d, h.randf_range(-34, 42), -cos(a) * d)
		n.rotation = Vector3(h.randf_range(-0.3, 0.3), -a + PI * 0.5 + h.randf_range(-0.6, 0.6), h.randf_range(-0.2, 0.2))
		_roues.append([n.get_child(0), h.randf_range(-0.5, 0.5)])
	# des lampes tout autour, une heure sur deux
	for i in 12:
		var a := (i + 0.5) * TAU / 12.0
		var p := Vector3(sin(a), 0, -cos(a)) * (rayon + 1.1)
		if i % 2 == 0:
			var l := OmniLight3D.new()
			l.position = p * 0.96 + Vector3.UP * 2.4
			l.light_color = Color(1.0, 0.62, 0.32)
			l.light_energy = 2.4
			l.omni_range = 13.0
			add_child(l)
	_rouge = OmniLight3D.new()
	_rouge.position = Vector3(0, 16, -20)
	_rouge.light_color = Color(1.0, 0.3, 0.2)
	_rouge.light_energy = 5.0
	_rouge.omni_range = 60.0
	add_child(_rouge)
	reve = EffetReve.new()
	add_child(reve)
	# deux paupières, sous l'interface
	var cl := CanvasLayer.new()
	cl.layer = 4
	add_child(cl)
	for i in 2:
		var r := ColorRect.new()
		r.color = Color.BLACK
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.visible = false
		cl.add_child(r)
		_paup.append(r)


## Le moyeu, douze parts, douze heures
func _cadran(noir: Material, laiton: Material, ambre: Material) -> void:
	sol_ = Morceaux.new()
	add_child(sol_)
	var romains := ["XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
	for i in 25:
		var genre: String = "moyeu" if i == 0 else ("milieu" if i < 13 else "heure")
		var am := 0.0 if i == 0 else ((i - 1) % 12) * TAU / 12.0
		var p: Array
		match genre:
			"moyeu": p = Morceaux.part(0.0, R0, 0.0, TAU)
			"milieu": p = Morceaux.part(R0, R1, am - TAU / 24.0, am + TAU / 24.0, 0.05)
			_: p = Morceaux.part(R1, R2, am - TAU / 24.0, am + TAU / 24.0, 0.05)
		var poly: PackedVector2Array = p[0]
		var o := Vector3(p[1].x, 0, p[1].y)
		var l := [[Morceaux.roche(poly, 9.0 if i == 0 else 3.4, i + 40), noir]]
		if genre == "moyeu":
			for r in [2.4, R0 - 0.35]:
				l.append([Reveil._tore(r, r + 0.12), laiton, Transform3D.IDENTITY])
		elif genre == "milieu":
			l.append([Reveil._boite(0.14, 0.04, R1 - R0 - 1.4), laiton, Transform3D(Basis(Vector3.UP, -am), Vector3.UP * 0.01)])
		else:
			var d := Vector3(sin(am), 0, -cos(am))
			var t := TextMesh.new()
			t.font = ThemeOnirique.gras()
			t.text = romains[i - 13]
			t.font_size = 64
			t.pixel_size = 0.036
			t.depth = 0.04
			l.append([t, ambre, Transform3D(Basis(Vector3.UP, -am) * Basis(Vector3.RIGHT, -PI * 0.5), d * (19.0 - o.length()) + Vector3.UP * 0.02)])
			for k in 5:
				var a := am + (k - 2) * TAU / 60.0
				var g := k == 2
				l.append([Reveil._boite(0.34 if g else 0.12, 0.04, 2.0 if g else 0.8), ambre if g else laiton, Transform3D(Basis(Vector3.UP, -a), Vector3(sin(a), 0, -cos(a)) * 22.6 - o + Vector3.UP * 0.01)])
				l.append([Reveil._boite(2.66, 0.3, 0.7), laiton, Transform3D(Basis(Vector3.UP, -a), Vector3(sin(a), 0, -cos(a)) * (R2 - 0.45) - o)])
		var m := sol_.ajouter(genre, l, poly)
		m.pos = o
		m.n.set_meta("angle", am)
		m.n.set_meta("base", o)
	sol_.forme = _forme.bind(0)
	sol_.poser()


# ---------------------------------------------------------------- le cadran s'abîme

func _forme(m: Morceaux.Morceau, t: float, n: int) -> Array:
	var b: Vector3 = m.n.get_meta("base")
	var an: float = m.n.get_meta("angle")
	var k := roundi(an / TAU * 12.0)
	if m.genre == "moyeu" or n < 2:
		return [b, 0.0, true]
	match n:
		2:                                   # quatre heures manquent toujours, et le trou tourne
			var trou := posmod(k - int(t / 2.6), 12) < 4 and t > 2.0
			return [b, 0.0, m.genre == "milieu" or not trou]
		3:                                   # une part sur deux, chacune à sa hauteur, qui dérive
			var dehors := m.genre == "heure"
			var a := t * (-0.045 if dehors else 0.06)
			var p := (b * (1.09 if dehors else 1.06)).rotated(Vector3.UP, a)
			p.y = (2.4 * sin(t * 0.4 + k * 1.3) + 1.2) if dehors else 0.9 * sin(t * 0.5 + k * 2.1)
			return [p, a, k % 2 == int(dehors)]
		4:                                   # les heures tournent autour du moyeu ; trois manquent
			var a := t * 0.09
			var p := (b * 0.86).rotated(Vector3.UP, a) if m.genre == "heure" else b
			p.y = 0.7 * sin(t * 0.6 + k * TAU / 4.0) if m.genre == "heure" else 0.0
			return [p, a if m.genre == "heure" else 0.0, m.genre == "heure" and posmod(k + int(t / 4.0), 4) != 0]
	return [b, 0.0, m.genre == "milieu"]


func tableau(n: int) -> void:
	var avant := num
	num = n
	rayon = 24.0 if n < 2 else 60.0         # le bord n'arrête plus : on peut tomber
	Alerte.etage = 0.0 if n < 2 else 9.0
	sol_.changer(_forme.bind(n), 2.4)
	sol_.agite = [0.0, 0.0, 0.3, 0.3, 0.5, 0.8][n]
	reve.fond = [{}, {}, {"couleurs": 0.12}, {"couleurs": 0.2, "onde": 0.12}, {"couleurs": 0.3, "delave": 0.3}, {"delave": 0.7}][n]
	if is_instance_valid(boss):
		(boss as BossReveil).rayon_arene = [24.0, 24.0, 25.0, 28.0, 24.0, 15.4][n]
	if n > 1 and n != avant:
		reve.bascule(0.8)
		reve.coup({"miroir": 1.0}, 0.9)
		monde.ecran.secousse(0.8)
		Bruits.jouer(heros, "boum", centre(), 0.45, 6.0)


## Ce que l'aiguille a touché se détache ; il reste toujours de quoi tenir debout
func fendre(p: Vector3, d: Vector3) -> void:
	if num < 2 or num > 4:
		return
	var reste := sol_.solides().size()
	for m: Morceaux.Morceau in sol_.solides():
		var e := (m.n.global_position - p).slide(Vector3.UP)
		if m.genre != "moyeu" and reste > 7 and e.slide(d).length() < m.r * 0.45:
			sol_.effondrer(m, 1.0, 5.0)
			reste -= 1


## Un endroit solide, à peu près à cette distance de p
func abri(p: Vector3, loin: float) -> Vector3:
	var mieux := centre()
	var d := INF
	for m: Morceaux.Morceau in sol_.solides():
		if m.chute > 1.0:
			continue
		var q := m.n.global_position
		if m.genre == "moyeu":
			q += Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
		var e := absf((q - p).slide(Vector3.UP).length() - loin) + randf() * 2.0
		if e < d:
			d = e
			mieux = q
	return mieux


## Les yeux se ferment, et se rouvrent
func paupieres() -> void:
	_paup_t = 0.0


func grappin_prete() -> bool:
	return num >= 2


func _repecher(h: Vector3) -> void:
	chutes += 1
	var m := sol_.proche(h)
	_ramener((m.n.global_position if m else centre()) + Vector3.UP * 1.2)


func recommencer() -> void:
	var n := (boss as BossReveil).nuit if is_instance_valid(boss) and etat == "combat" else 0
	super()
	if etat != "gagne" and n > 0 and int(Qualite.o.difficulte) < 3 and is_instance_valid(boss):
		(boss as BossReveil).reprendre_a(n)
		_placer()


func _poser(m: Mesh, mat: Material, p: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = p
	add_child(mi)
	return mi


func _eclairer(so: DirectionalLight3D) -> void:
	so.rotation = Vector3(-0.9, 0.5, 0)
	so.light_color = Color(0.72, 0.78, 1.0)
	so.light_energy = 0.9
	so.directional_shadow_max_distance = 90.0


func _creer_boss() -> Boss:
	horloge.vie = 1.0
	horloge.marteau = 0.0
	tableau(0)
	return BossReveil.new()


func _vivre(dt: float) -> void:
	for r in _roues:
		(r[0] as Node3D).rotation.x += float(r[1]) * dt * horloge.vie
	if horloge.vie > 0.5:
		horloge.heure += dt / 60.0
	var blanc: bool = is_instance_valid(boss) and (boss as BossReveil).phase != 1
	_rouge.light_color = _rouge.light_color.lerp(Color(0.7, 0.8, 1.0) if blanc else Color(1.0, 0.3, 0.2), minf(dt * 2.0, 1.0))
	env.fog_light_color = env.fog_light_color.lerp(Color(0.05, 0.07, 0.13) if blanc else Color(0.16, 0.035, 0.05), minf(dt * 1.5, 1.0))


	_ciel.set_shader_parameter("blanc", clampf(num / 2.0, 0.0, 1.0))
	_yeux = move_toward(_yeux, 1.0 if num >= 3 else 0.0, dt * 0.35)
	_ciel.set_shader_parameter("yeux", _yeux)
	_paup_t += dt
	var x := clampf(minf(_paup_t / 0.07, (0.26 - _paup_t) / 0.08), 0.0, 1.0)
	var vp := get_viewport().get_visible_rect().size
	for i in 2:
		_paup[i].visible = x > 0.0
		_paup[i].size = Vector2(vp.x, vp.y * 0.5 * x + 1.0)
		_paup[i].position = Vector2(0, 0 if i == 0 else vp.y - _paup[i].size.y)


func _recul() -> float:
	return 2.2 if is_instance_valid(boss) and (boss as BossReveil).phase == 2 and num < 2 else (4.0 if num >= 2 else 6.0)


func _presenter() -> void:
	await monde.trame.scene("MINUIT MOINS UNE", global_transform, [
		[Vector3(0, 3.0, 34), Vector3(0, 2.4, 27), Vector3(0, 26, -80)],
		[Vector3(-13, 2.0, 13), Vector3(-10, 1.6, 11), Vector3(0, 4.5, 0)],
		[Vector3(7, 5.0, 24), Vector3(4, 3.4, 23), Vector3(0, 5, -20)]],
		["Il sonne depuis cent ans. Personne ne l'a jamais éteint.", "Son balancier pend au milieu du cadran. Il te regarde.", "Quand il s'arrête, l'œil grand ouvert : frappe."])


func _finir() -> void:
	await monde.trame.denouement()
	sortir()
