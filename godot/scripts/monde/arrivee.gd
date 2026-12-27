class_name Arrivee
extends Node3D
## L'arrivée du héros dans une arène : chaque classe a la sienne (le Blumenmann sort de son frigo, le conducteur plante son train…).
## Environ trois secondes, qu'on passe d'une touche. Jamais avec les dragons, qui déposent eux-mêmes le héros, ni quand on se relève.
## Repère : l'origine est l'endroit où il doit finir, +Z vers le boss, +X à sa gauche. Le héros est « figé » : on le mène à la main,
## et Heros._animer prend sa pose dans « pose » (mêmes os et mêmes angles que Postures).

const DUREE := {"conducteur": 4.6, "floriste": 4.4, "furry": 3.6, "samourai": 3.6, "magicien": 3.4, "artiste": 3.6, "scientifique": 3.4, "survivaliste": 3.4,
	"medecin": 3.3, "batisseur": 3.5, "entrepreneur": 3.8}
const MENTHE := Color(0.55, 0.83, 0.74)
const IVOIRE := Color(0.96, 0.93, 0.85)
const ACIER := Color(0.62, 0.66, 0.72)
const OR := Color(1.0, 0.8, 0.28)

var arene: Arene
var h: Heros
var t := 0.0
var pose := {}
var cam: Camera3D
var _fait := {}
var _o := {}                             # les accessoires, par nom
var _remue := 0.0
var _galop := 0.0                        # FURRY : sa vitesse à quatre pattes
var _oeil := [Vector3(2.4, 1.5, 6.0), Vector3(1.2, 1.4, 3.7)]      # la caméra, du début à la fin
var _vise := Vector3(0, 1.15, 0)
var _tourne := 0.0                       # le héros par rapport au boss


static func possible(a: Arene) -> bool:
	return is_instance_valid(a.boss) and not (a is ArenaDragon) and not (a is Mine) and not a.id in ["ryu", "dragon", "olympia", "palais"] and not Reseau.actif


static func jouer(a: Arene) -> void:
	var x := Arrivee.new()
	x.arene = a
	x.h = a.heros
	a.add_child(x)
	await x._derouler()


func _derouler() -> void:
	var p := arene.depart()
	var d := (arene.boss.global_position - p).slide(Vector3.UP)
	d = d.normalized() if d.length() > 0.5 else Vector3.FORWARD
	p.y = arene.sol(p.x, p.z) if arene.sol_ == null else p.y - 0.3
	global_transform = Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), p)
	cam = Camera3D.new()
	cam.fov = 48.0
	cam.far = 3000.0
	add_child(cam)
	h.arrivee = self
	h.visible = true
	var e: Envers = arene.monde.envers
	e._passer = false
	e.occupe = true                          # la scène du boss vient de rendre la main : on la reprend
	h.fige = true
	arene.monde.interface.visible = false
	arene.monde.interface.process_mode = Node.PROCESS_MODE_DISABLED
	arene.monde.combat._invuln = maxf(arene.monde.combat._invuln, 8.0)
	var c := h.classe
	var duree: float = DUREE.get(c, 3.0)
	var qui := Callable(self, "_" + c) if has_method("_" + c) else _aventurier
	while t < duree and not (e._passer and t > 0.3):
		var dt := get_process_delta_time()
		t += dt
		_remue = maxf(_remue - dt * 1.6, 0.0)
		pose = Postures.pose("droit", t, 0.3)
		_tourne = 0.0
		qui.call(dt)
		h._cap = global_rotation.y + _tourne
		var u := smoothstep(0.0, 1.0, t / duree)
		cam.position = (_oeil[0] as Vector3).lerp(_oeil[1], u)
		cam.look_at(to_global(_vise), Vector3.UP)
		cam.h_offset = sin(t * 47.0) * 0.09 * _remue
		cam.v_offset = cos(t * 53.0) * 0.09 * _remue
		if t < dt * 1.5:
			cam.make_current()
			h.modele.rotation.y = h._cap
			h.sans_lissage()
		await get_tree().process_frame
		if not is_inside_tree() or not is_instance_valid(h):
			return
	h.arrivee = null
	h.salto.rotation = Vector3.ZERO
	h.modele.scale = Vector3.ONE
	h.visible = true
	if h.bete:
		h.bete.effacer()
		h.bete = null
	arene.monde.interface.process_mode = Node.PROCESS_MODE_INHERIT
	arene.monde.combat._invuln = 0.0
	arene._placer()
	h.cam.make_current()
	for n: Node in _o.values():               # ce qui reste s'enfonce doucement et disparaît
		if n is Node3D and is_instance_valid(n) and (n as Node3D).visible:
			var tw := n.create_tween()
			tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	create_tween().tween_callback(queue_free).set_delay(0.5)


# ---------------------------------------------------------------- outils

## Vrai une seule fois, quand le temps « a » est passé
func _a(a: float) -> bool:
	if t < a or _fait.has(a):
		return false
	_fait[a] = true
	return true


func _place(p: Vector3) -> void:
	h.global_position = to_global(p)


func _part(a: float, b: float) -> float:
	return smoothstep(a, b, t)


func _vers(q: Dictionary, k: float) -> void:
	if k > 0.0:
		pose = Mouvements.meler(pose, q, clampf(k, 0.0, 1.0))


## Un geste de Manies entre a et b
func _geste(nom: String, a: float, b: float) -> void:
	if t > a and t < b:
		_vers(Manies.poser(nom, (t - a) / (b - a), t, pose.duplicate()), minf(_part(a, a + 0.2), 1.0 - _part(b - 0.2, b)))


func _marche(u: float, k: float, ample := 1.0) -> void:
	_vers(Postures.marche(u, t, 0.3, false, ample), k)


## Un genou et un poing au sol
func _a_genou(k: float) -> void:
	var q := pose.duplicate()
	Manies._accroupir(q, 0.42)
	q.cuisse_g = Postures._q(-1.75, 0.15, 0.1)
	q.jambe_g = Postures._q(1.7)
	q.cuisse_d = Postures._q(-0.1, -0.1, -0.1)
	q.jambe_d = Postures._q(1.75)
	q.torse = Postures._q(0.75, 0.2, 0)
	q.tete = Postures._q(0.1)
	Postures._bras(q, "d", -0.9, 0.0, 0.1, -0.15)
	Postures._bras(q, "g", 0.5, 0.0, 0.8, -0.4)
	_vers(q, k)


func _chute(k: float) -> void:
	var q := pose.duplicate()
	for c in ["g", "d"]:
		Postures._bras(q, c, -0.4, 0.0, 1.9, -0.5)
	q.cuisse_g = Postures._q(-0.9)
	q.jambe_g = Postures._q(1.2)
	q.cuisse_d = Postures._q(0.1)
	q.jambe_d = Postures._q(0.7)
	_vers(q, k)


func _bruit(n: String, haut := 1.0, vol := 2.0) -> void:
	Bruits.jouer(h, n, h.global_position, haut, vol)


func _choc(p: Vector3, r: float, c: Color, force := 1.0) -> void:
	_remue = force
	Vfx.onde(self, to_global(p) + Vector3.UP * 0.15, c, r, 0.5)
	Vfx.gerbe(self, to_global(p) + Vector3.UP * 0.3, "poussiere", int(4.0 + r * 2.4), clampf(r * 0.16, 0.6, 1.5))
	_bruit("boum", 1.0, 5.0)


func _modele(nom: String, chemin: String, taille := 1.0) -> Node3D:
	var n: Node3D = (load(chemin) as PackedScene).instantiate()
	Toon.appliquer(n, 0.012, false)
	n.scale = Vector3.ONE * taille
	add_child(n)
	_o[nom] = n
	return n


static func _mat(c: Color, lueur := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if lueur > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = lueur
	return m


static func _pave(parent: Node3D, p: Vector3, s: Vector3, c: Color, lueur := 0.0) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = s
	b.material = _mat(c, lueur)
	var mi := MeshInstance3D.new()
	mi.mesh = b
	mi.position = p
	parent.add_child(mi)
	return mi


func _groupe(nom: String) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	_o[nom] = n
	return n


# ---------------------------------------------------------------- les classes

## Il tombe de haut, roule et se relève en rajustant sa manche
func _aventurier(_dt: float) -> void:
	var u := clampf(t / 0.55, 0.0, 1.0)
	_place(Vector3(0, 9.0 * (1.0 - u * u), 0))
	_chute(1.0 - _part(0.5, 0.6))
	if _a(0.55):
		_choc(Vector3.ZERO, 4.0, Color.WHITE, 0.5)
	_a_genou(_part(0.5, 0.6) * (1.0 - _part(0.9, 1.4)))
	_geste("epaule", 1.6, 2.8)


## Un cercle de runes s'allume ; il monte au travers en tournant, puis salue du chapeau
func _magicien(_dt: float) -> void:
	var c: Color = Specialites.LISTE.magicien.couleur
	if _a(0.0):
		arene.monde.magie.cercle_runes(to_global(Vector3(0, 0.05, 0)), 3.0, c, 2.6)
		_bruit("incante", 1.0, 3.0)
	var k := _part(0.45, 1.6)
	_place(Vector3(0, lerpf(-2.6, 0.55, k) * (1.0 - _part(1.8, 2.2)) if t < 2.2 else 0.0, 0))
	h.visible = t > 0.45
	_tourne = (1.0 - k) * -TAU * 1.5
	for x in ["g", "d"]:
		var q := pose.duplicate()
		Postures._bras(q, "g", -0.2, 0.0, 1.5, -0.3)
		Postures._bras(q, "d", -0.2, 0.0, 1.5, -0.3)
		q.tete = Postures._q(-0.3)
		_vers(q, (0.7 if x == "g" else 1.0) * (1.0 - _part(1.7, 2.1)))
	for i in 5:
		if _a(0.5 + i * 0.22):
			Vfx.gerbe(self, h.global_position + Vector3.UP * 1.2, "magie", 22, 1.0, c)
	if _a(2.15):
		Vfx.onde(self, to_global(Vector3(0, 0.15, 0)), c, 5.0, 0.5)
		_bruit("cristal", 0.8, 2.0)
	_geste("chapeau", 2.2, 3.3)


## Il s'écrase comme une météorite, se relève lentement et fait craquer ses poings
func _combattant(_dt: float) -> void:
	var c: Color = Specialites.LISTE.combattant.couleur
	var u := clampf(t / 0.6, 0.0, 1.0)
	_place(Vector3(0, 24.0 * (1.0 - u * u), -7.0 * (1.0 - u)))
	if u < 1.0 and fmod(t, 0.05) < 0.02:
		Vfx.gerbe(self, h.global_position + Vector3.UP, "feu", 10, 0.8)
	if _a(0.6):
		_choc(Vector3.ZERO, 9.0, c, 1.6)
		Vfx.gerbe(self, to_global(Vector3.UP * 0.3), "etincelles", 50, 1.8, Color(1.0, 0.6, 0.2))
		var g := _groupe("eclats")
		for i in 11:                          # la dalle s'ouvre en étoile
			var a := i * TAU / 11.0
			var mi := _pave(g, Vector3(cos(a), 0.06, sin(a)) * (1.25 + 0.4 * (i % 3)), Vector3(0.75, 0.32, 0.5), Color(0.42, 0.38, 0.4))
			mi.rotation = Vector3(0, -a, 0.55)
		Toon.appliquer(g, 0.012, false)
	_chute(1.0 - _part(0.5, 0.6))
	_a_genou(_part(0.55, 0.62) * (1.0 - _part(1.2, 1.9)))
	var q := pose.duplicate()                 # le poing dans la paume
	Postures._bras(q, "g", -0.75, 0.0, 0.1, -1.6, -0.85)
	Postures._bras(q, "d", -0.75, 0.0, 0.25 - 0.2 * _part(2.25, 2.35), -1.6, -0.6 - 0.35 * _part(2.25, 2.35))
	q.tete = Postures._q(0.1)
	_vers(q, _part(1.8, 2.15))
	if _a(2.33):
		_bruit("impact", 0.8, 3.0)
		Vfx.gerbe(self, h.global_position + Vector3.UP * 1.25 + global_basis.z * 0.4, "etincelles", 16, 0.6, c)


## Un trait de lame fend l'air ; il en sort au pas, dans une pluie de pétales, et rengaine
func _samourai(_dt: float) -> void:
	var c := Color(1.0, 0.3, 0.42)
	if _a(0.0):
		var f := _groupe("fente")
		_pave(f, Vector3.ZERO, Vector3(1.0, 1.0, 0.02), Color(1.0, 0.92, 0.95), 5.0)
		_pave(f, Vector3(0, 0, -0.03), Vector3(1.7, 1.03, 0.02), c, 4.0)
		f.position = Vector3(0, 1.5, -1.5)
		f.rotation.z = -0.35
		_bruit("lame", 0.8, 5.0)
	var f: Node3D = _o.fente
	f.scale = Vector3(maxf(0.04 + 0.95 * _part(0.35, 0.65) - _part(1.7, 1.95), 0.01), maxf(3.4 * _part(0.0, 0.12), 0.01), 1.0)
	f.visible = t < 1.95
	h.visible = t > 0.6
	var k := clampf((t - 0.6) / 1.5, 0.0, 1.0)
	_place(Vector3(0, 0, lerpf(-1.5, 0.0, k)))
	_marche(k * 1.5, _part(0.55, 0.7) * (1.0 - _part(1.95, 2.2)), 0.8)
	for i in 14:
		if _a(0.5 + i * 0.17):
			arene.monde.combat.talents._petale(to_global(Vector3(randf_range(-2.5, 2.5), randf_range(1.5, 3.2), randf_range(-1.5, 2.0))))
	var q := pose.duplicate()                 # la main au fourreau
	Postures._bras(q, "g", 0.05, -0.2, 0.25, -1.1, -0.5)
	Postures._bras(q, "d", -0.45, 0.0, 0.05, -1.2, -0.95)
	q.tete = Postures._q(0.28 * (1.0 - _part(2.6, 2.9)))
	_vers(q, _part(1.9, 2.3))
	if _a(2.6):
		_bruit("metal", 1.5, 3.0)
		Vfx.flash(self, h.global_position + Vector3.UP, c, 3.0, 5.0, 0.25)


## Un anneau de téléportation descend, crépite, et le recompose de la tête aux pieds
func _scientifique(_dt: float) -> void:
	var c: Color = Specialites.LISTE.scientifique.couleur
	if _a(0.0):
		for i in 3:
			var n := _groupe("anneau%d" % i)
			var m := TorusMesh.new()
			m.inner_radius = 1.0
			m.outer_radius = 1.12
			m.rings = 32
			m.ring_segments = 8
			m.material = _mat(ACIER if i != 1 else c, 0.0 if i != 1 else 4.0)
			var mi := MeshInstance3D.new()
			mi.mesh = m
			n.add_child(mi)
			if i != 1:
				Toon.appliquer(n, 0.012, false)
		_bruit("charge", 1.0, 3.0)
	var k := _part(0.1, 0.5)
	var bat := _part(0.7, 1.7)
	(_o.anneau0 as Node3D).position.y = lerpf(5.0, 0.1, k)
	(_o.anneau2 as Node3D).position.y = lerpf(7.0, 2.5, k) + 4.0 * _part(2.0, 2.4)
	(_o.anneau1 as Node3D).position.y = lerpf(6.0, 2.4, k) if t < 0.7 else lerpf(2.4, 0.15, bat)
	for i in 3:
		(_o["anneau%d" % i] as Node3D).scale = Vector3.ONE * maxf(1.0 - _part(2.1, 2.5), 0.01)
	h.visible = t > 0.75
	h.modele.scale = Vector3(1.0, 1.0, 1.0) * lerpf(0.15, 1.0, _part(0.75, 1.55)) + Vector3(0, 0.12 * sin(t * 40.0) * (1.0 - bat), 0)
	_place(Vector3(0, 0.9 * (1.0 - _part(0.9, 1.7)), 0))
	for i in 12:
		if _a(0.55 + i * 0.1):
			var a := randf() * TAU
			Vfx.eclair(self, to_global(Vector3(cos(a), 2.4 / 1.0, sin(a))), to_global(Vector3(cos(a + 2.0) * 0.9, 0.2, sin(a + 2.0) * 0.9)), c)
	if _a(1.72):
		Vfx.flash(self, h.global_position + Vector3.UP, c, 6.0, 8.0, 0.3)
		Vfx.gerbe(self, h.global_position + Vector3.UP * 0.4, "poussiere", 20, 1.0)
		_bruit("laser", 0.6, 2.0)
	_geste("calcule", 2.0, 3.3)


## Une bombe fumigène, une silhouette, et il est là, une pièce qui tourne au bout des doigts
func _hors_la_loi(_dt: float) -> void:
	if _a(0.15):
		_bruit("boum", 1.7, 2.0)
	for i in 5:
		if _a(0.15 + i * 0.12):
			Vfx.gerbe(self, to_global(Vector3(randf_range(-0.6, 0.6), 0.5, randf_range(-0.4, 0.4))), "poussiere", 14, 1.3)
	h.visible = t > 0.6
	_place(Vector3(0, 0, -0.4 * (1.0 - _part(0.7, 1.3))))
	_vers(Postures.pose("croises", t, 0.3), 1.0 - _part(1.3, 1.6))
	var q := pose.duplicate()
	Postures._bras(q, "d", -0.75, 0.0, 0.15, -1.45, -0.1)
	Postures._bras(q, "g", 0.12, -0.1, 0.16, -0.62, -0.42)
	q.tete = Postures._q(-0.12 * _part(1.75, 1.95) + 0.25 * _part(2.1, 2.4), 0.1)
	_vers(q, _part(1.35, 1.65))
	if _a(1.7):
		var n := _groupe("piece")
		var m := CylinderMesh.new()
		m.top_radius = 0.1
		m.bottom_radius = 0.1
		m.height = 0.02
		m.material = _mat(OR, 0.6)
		var mi := MeshInstance3D.new()
		mi.mesh = m
		n.add_child(mi)
		_bruit("gemme", 1.3, 3.0)
	if _o.has("piece"):
		var u := clampf((t - 1.7) / 0.75, 0.0, 1.0)
		(_o.piece as Node3D).position = Vector3(-0.32, 1.35 + 4.4 * u * (1.0 - u), 0.55)
		(_o.piece as Node3D).rotation.x = t * 26.0
		(_o.piece as Node3D).visible = u < 1.0
	if _a(2.45):
		_bruit("gemme", 0.9, 2.0)


## Il arrive en bête, au galop, bondit, dérape sur ses griffes, hurle, et redevient lui-même
func _furry(_dt: float) -> void:
	_oeil = [Vector3(3.4, 1.3, 6.4), Vector3(1.4, 1.4, 4.0)]
	if _a(0.0):
		h.bete = Bete.new().preparer(h)
		h.bete.t = Bete.MUE * 1.01
		h.bete._tombe = true
		_bruit("grogne", 0.7, 5.0)
	var u := clampf(t / 1.05, 0.0, 1.0)
	var glisse := _part(0.95, 1.5)
	_place(Vector3(lerpf(-7.5, -0.7, u) + 0.7 * glisse, 2.2 * maxf(sin(clampf((t - 0.45) / 0.6, 0.0, 1.0) * PI), 0.0), 0))
	_tourne = lerpf(PI * 0.5, 0.0, _part(1.0, 1.35))
	h.au_sol = t < 0.45 or t > 1.05
	_galop = 11.0 * (1.0 - _part(1.0, 1.15))
	if _a(1.05):
		_choc(Vector3(-0.7, 0, 0), 5.0, Specialites.LISTE.furry.couleur, 1.0)
		_bruit("crisse", 0.7, 3.0)
	if _a(1.55):
		_bruit("hurle", 0.72, 7.0)
		_remue = 0.7
	if _a(2.35) and h.bete:
		h.bete.ranger()
		Vfx.gerbe(self, h.global_position + Vector3.UP, "poussiere", 18, 1.0)
	_geste("epaule", 2.9, 3.6)


## Le BB-26000 tombe du ciel en diagonale et se plante dans l'arène ; la porte claque, il en descend et donne un coup de casquette
func _conducteur(_dt: float) -> void:
	_oeil = [Vector3(5.6, 1.6, 9.5), Vector3(1.6, 1.4, 4.4)]
	_vise = Vector3(0, lerpf(3.4, 1.15, _part(1.6, 2.6)), 0) + Vector3(-1.4 * (1.0 - _part(1.6, 2.6)), 0, 0)
	if _a(0.0):
		var n := _groupe("train")
		var m: Node3D = (load("res://assets/monde/bb26000_corail.glb") as PackedScene).instantiate()
		n.add_child(m)
		m.position.z = -5.8                       # le nez de la locomotive à l'origine
		n.rotation = Vector3(0.56, 0.5, 0.1)
		_bruit("sirene", 2.2, 6.0)
	var tr: Node3D = _o.train
	var but := Vector3(-3.4, 0.1, -1.6)
	var u := clampf(t / 0.95, 0.0, 1.0)
	var av := tr.basis.z.normalized()
	tr.position = but - av * 75.0 * (1.0 - u) + av * 1.6 * _part(0.95, 1.25)
	tr.rotation.z = 0.1 + 0.03 * sin(t * 30.0) * maxf(1.6 - t, 0.0)
	if _a(0.95):
		_choc(but, 13.0, Color(1.0, 0.6, 0.2), 2.4)
		_bruit("crisse", 0.55, 6.0)
		for i in 3:
			Vfx.gerbe(self, to_global(but + Vector3(randf_range(-1.5, 1.5), 0.4, randf_range(-0.5, 1.5))), "etincelles", 45, 2.0, Color(1.0, 0.75, 0.3))
		var g := _groupe("gravats")
		for i in 13:
			var a := i * TAU / 13.0
			var s := 0.5 + 0.35 * (i * 7 % 4) / 3.0
			var mi := _pave(g, but + Vector3(cos(a) * 2.3, 0.1, sin(a) * 2.0 + 0.8), Vector3(1.1, 0.7, 0.8) * s, Color(0.4, 0.37, 0.4))
			mi.rotation = Vector3(0.4 * sin(a * 3.0), -a, 0.6)
		Toon.appliquer(g, 0.012, false)
	for i in 4:
		if _a(1.2 + i * 0.35):
			Vfx.gerbe(self, to_global(but + Vector3(0.5, 1.0, 0.6)), "poussiere", 16, 1.5)
	# il saute de la cabine
	h.visible = t > 1.75
	var s := clampf((t - 1.75) / 0.6, 0.0, 1.0)
	_place(Vector3(-1.9, 2.4, -1.4).lerp(Vector3(-0.9, 0, -0.5), s) + Vector3.UP * 3.2 * s * (1.0 - s))
	if t > 2.35:
		var k := clampf((t - 2.65) / 0.8, 0.0, 1.0)
		_place(Vector3(-0.9, 0, -0.5).lerp(Vector3.ZERO, k))
		_marche(k * 1.2, _part(2.65, 2.75) * (1.0 - _part(3.35, 3.5)))
	_tourne = 0.7 * (1.0 - _part(2.6, 3.4))
	if _a(1.7):
		_bruit("porte", 0.8, 5.0)
	if _a(2.35):
		_bruit("choc", 1.1, 3.0)
		Vfx.gerbe(self, h.global_position, "poussiere", 12, 0.7)
	_chute(_part(1.75, 1.8) * (1.0 - _part(2.25, 2.35)))
	_a_genou(0.6 * _part(2.3, 2.38) * (1.0 - _part(2.45, 2.7)))
	_geste("chapeau", 3.45, 4.5)


## Le frigo tombe debout ; la porte s'ouvre dans un nuage de givre, il en sort, tend le bras sans se retourner et la claque
func _floriste(_dt: float) -> void:
	_oeil = [Vector3(2.7, 1.5, 6.4), Vector3(1.5, 1.45, 4.2)]
	if _a(0.0):
		_o.frigo = _frigo()
		add_child(_o.frigo)
	var fr: Node3D = _o.frigo
	var u := clampf(t / 0.5, 0.0, 1.0)
	var rebond := absf(sin(clampf((t - 0.5) / 0.3, 0.0, 1.0) * PI)) * 0.16
	fr.position = Vector3(0, 14.0 * (1.0 - u * u) + rebond, -1.55)
	fr.rotation.z = 0.05 * sin((t - 0.5) * 22.0) * maxf(1.0 - (t - 0.5) * 1.8, 0.0) if t > 0.5 else 0.12 * (1.0 - u)
	if _a(0.5):
		_choc(Vector3(0, 0, -1.55), 6.0, Color(1.0, 0.6, 0.8), 1.4)
		_bruit("metal", 0.5, 5.0)
	var porte: Node3D = fr.get_meta("porte")
	var ouvre := _part(1.05, 1.5) * 1.95                   # il pousse : elle s'ouvre d'un coup, dépasse et revient
	ouvre += 0.12 * sin((t - 1.5) * 9.0) * exp(-(t - 1.5) * 3.0) if t > 1.5 else 0.0
	var ferme := smoothstep(3.0, 3.26, t)
	porte.rotation.y = -ouvre * (1.0 - ferme)
	(fr.get_meta("lampe") as OmniLight3D).light_energy = 3.0 * _part(1.05, 1.3) * (1.0 - ferme)
	if _a(1.05):
		_bruit("porte", 0.7, 5.0)
	for i in 6:
		if _a(1.15 + i * 0.16):
			Vfx.gerbe(self, to_global(Vector3(randf_range(-0.4, 0.4), 0.3 + 0.2 * i, -1.0)), "poussiere", 12, 0.8)
	if _a(1.3):
		Vfx.gerbe(self, to_global(Vector3(0, 1.4, -1.1)), "magie", 26, 1.1, Color(1.0, 0.65, 0.85))
	if _a(3.26):
		_bruit("porte", 1.0, 7.0)
		_bruit("choc", 0.8, 3.0)
		_remue = 0.5
	h.visible = t > 0.9
	var k := clampf((t - 1.6) / 1.15, 0.0, 1.0)
	_place(Vector3(0, 0.16 * (1.0 - _part(1.75, 2.0)), lerpf(-1.5, -0.45, k)))
	var tasse := pose.duplicate()                          # à l'étroit, les bras croisés
	Manies._accroupir(tasse, 0.1)
	Postures._bras(tasse, "g", -0.5, -0.1, 0.0, -1.7, -1.1)
	Postures._bras(tasse, "d", -0.5, -0.1, 0.0, -1.7, -1.1)
	tasse.tete = Postures._q(0.35)
	_vers(tasse, 1.0 - _part(1.3, 1.6))
	_marche(k * 1.4, _part(1.6, 1.75) * (1.0 - _part(2.6, 2.8)), 0.9)
	var claque := pose.duplicate()                         # le bras droit part en arrière, il ne regarde même pas
	Postures._bras(claque, "d", 0.95, -0.3, 0.75, -0.12)
	claque.torse = Postures._q(0.05, -0.45, 0)
	claque.tete = Postures._q(0.0, 0.42, 0)
	_vers(claque, _part(2.75, 3.0) * (1.0 - _part(3.3, 3.55)))
	if t > 3.45:
		var a := clampf((t - 3.45) / 0.5, 0.0, 1.0)
		_place(Vector3(0, 0, lerpf(-0.45, 0.0, a)))
		_marche(a * 0.75, 1.0 - _part(3.8, 3.95), 0.6)
	_geste("tablier", 3.75, 4.4)


## Un vrai frigo debout : caisse creuse, clayettes garnies de fleurs, lampe, et une porte sur ses gonds
func _frigo() -> Node3D:
	var n := Node3D.new()
	var l := 1.5
	var ht := 2.6
	var pr := 1.15
	for c: Array in [[Vector3(-l * 0.5 + 0.06, ht * 0.5, 0), Vector3(0.12, ht, pr)], [Vector3(l * 0.5 - 0.06, ht * 0.5, 0), Vector3(0.12, ht, pr)],
			[Vector3(0, ht - 0.06, 0), Vector3(l, 0.12, pr)], [Vector3(0, 0.08, 0), Vector3(l, 0.16, pr)]]:
		_pave(n, c[0], c[1], MENTHE)
	_pave(n, Vector3(0, ht * 0.5, -pr * 0.5 + 0.06), Vector3(l - 0.1, ht - 0.1, 0.12), Color(0.86, 0.94, 0.97))
	_pave(n, Vector3(0, ht + 0.05, 0), Vector3(l * 0.86, 0.12, pr * 0.8), MENTHE.darkened(0.12))
	for y in [0.75, 2.2]:                                   # deux clayettes, contre le fond : il tient devant
		_pave(n, Vector3(0, y, -pr * 0.5 + 0.22), Vector3(l - 0.26, 0.04, 0.22), Color(0.8, 0.9, 0.95))
		for i in 4:
			var x := -0.45 + i * 0.3
			_pave(n, Vector3(x, y + 0.1, -pr * 0.5 + 0.22), Vector3(0.12, 0.16, 0.12), [Color(0.95, 0.5, 0.7), OR, Color(0.6, 0.75, 1.0), Color(0.95, 0.5, 0.7)][i])
			_pave(n, Vector3(x, y + 0.24, -pr * 0.5 + 0.22), Vector3(0.17, 0.12, 0.15), [OR, Color(1, 0.98, 0.95), Color(1.0, 0.62, 0.8), Color(1, 0.98, 0.95)][i])
	for x in [-0.55, 0.55]:
		_pave(n, Vector3(x, 0.0, 0.3), Vector3(0.16, 0.1, 0.16), ACIER)
	var p := Node3D.new()                                   # la porte tourne sur son bord droit
	p.position = Vector3(-l * 0.5, 0, pr * 0.5)
	n.add_child(p)
	_pave(p, Vector3(l * 0.5, ht * 0.5 + 0.03, 0.07), Vector3(l, ht - 0.14, 0.14), IVOIRE)
	_pave(p, Vector3(l * 0.5, ht * 0.5 + 0.03, -0.005), Vector3(l - 0.2, ht - 0.34, 0.03), Color(0.82, 0.9, 0.94))
	_pave(p, Vector3(l * 0.5, 1.95, 0.15), Vector3(l, 0.05, 0.03), ACIER)
	_pave(p, Vector3(l - 0.16, 1.35, 0.24), Vector3(0.07, 0.75, 0.07), ACIER.lightened(0.25))
	for y in [1.05, 1.65]:
		_pave(p, Vector3(l - 0.16, y, 0.18), Vector3(0.07, 0.07, 0.12), ACIER)
	for f: Array in [[Vector3(0.42, 0.75, 0.15), 0.2], [Vector3(0.9, 1.0, 0.15), 0.14], [Vector3(0.38, 2.2, 0.15), 0.15]]:
		for i in 5:                                         # des fleurs collées dessus
			var a := i * TAU / 5.0
			_pave(p, (f[0] as Vector3) + Vector3(cos(a), sin(a), 0) * float(f[1]) * 0.7, Vector3(f[1] * 0.75, f[1] * 0.75, 0.03), Color(0.98, 0.55, 0.75)).rotation.z = a
		_pave(p, (f[0] as Vector3) + Vector3(0, 0, 0.015), Vector3(f[1] * 0.6, f[1] * 0.6, 0.04), OR).rotation.z = 0.78
	Toon.appliquer(n, 0.014, false)
	var lampe := OmniLight3D.new()
	lampe.light_color = Color(0.8, 0.95, 1.0)
	lampe.omni_range = 4.0
	lampe.light_energy = 0.0
	lampe.position = Vector3(0, 2.3, 0.1)
	n.add_child(lampe)
	n.set_meta("porte", p)
	n.set_meta("lampe", lampe)
	return n


## À vespa, pleine vitesse, un dérapage, et il descend en resserrant un boulon imaginaire
func _ingenieur(_dt: float) -> void:
	_engin("res://assets/monde/vehicule_vespa.glb", 1.15, 0.36, true)
	_geste("taille", 2.0, 2.95)


## Debout sur son gyropode, gyrophares bleus et rouges, il saute à terre au garde-à-vous
func _policier(_dt: float) -> void:
	if _a(0.0):
		_bruit("sirene", 1.7, 3.0)
	for i in 14:
		if _a(0.05 + i * 0.16):
			Vfx.flash(self, h.global_position + Vector3.UP * 1.6, Color(0.2, 0.4, 1.0) if i % 2 else Color(1.0, 0.15, 0.15), 6.0, 9.0, 0.18)
	_engin("res://assets/monde/vehicule_gyropode.glb", 1.15, 0.24, false)
	_geste("garde_a_vous", 1.9, 3.0)


## En jet, en rase-mottes ; il lâche la planche, fait un salto et atterrit
func _pilote(_dt: float) -> void:
	if _a(0.0):
		_modele("engin", "res://assets/monde/vehicule_jet.glb", 1.3)
		_bruit("depart", 0.7, 4.0)
	var en: Node3D = _o.engin
	var u := t / 0.9
	en.position = Vector3(-16.0 + 16.0 * u, 3.0 + 9.0 * pow(1.0 - minf(u, 1.0), 2.0) + maxf(u - 1.0, 0.0) * 7.0, -0.6)
	en.rotation = Vector3(-0.3 * maxf(u - 1.0, 0.0), PI * 0.5, 0.35)
	en.visible = u < 3.0
	if fmod(t, 0.07) < 0.02 and u < 2.0:
		Vfx.gerbe(self, en.global_position, "poussiere", 6, 0.6)
	var s := clampf((t - 0.9) / 0.75, 0.0, 1.0)
	if s <= 0.0:
		_place(en.position + Vector3.UP * 0.3)
	else:
		_place(Vector3(0, 3.3 * (1.0 - s) + 6.0 * s * (1.0 - s), -0.6 * (1.0 - s)))
	h.salto.rotation.x = -TAU * smoothstep(0.0, 0.9, s)
	_tourne = PI * 0.5 * (1.0 - _part(0.9, 1.3))
	_vers(Postures.pose("skate_tire", t, 0.3), 1.0 - _part(0.85, 0.95))
	_chute(_part(0.95, 1.1) * (1.0 - _part(1.55, 1.65)))
	if _a(1.65):
		_choc(Vector3.ZERO, 4.0, Specialites.LISTE.pilote.couleur, 0.6)
	_a_genou(_part(1.6, 1.68) * (1.0 - _part(1.85, 2.2)))
	_geste("guette", 2.15, 3.0)


## Couché sur son brancard lancé à toute allure ; il freine d'un pied et se relève, prêt à soigner
func _medecin(_dt: float) -> void:
	if _a(0.0):
		_modele("engin", "res://assets/monde/vehicule_brancard.glb", 1.35)
		_bruit("roule", 1.6, 5.0)
	var en: Node3D = _o.engin
	var u := 1.0 - pow(1.0 - clampf(t / 1.1, 0.0, 1.0), 2.0)
	en.position = Vector3(lerpf(-8.0, -0.1, u), 0, -0.1) + Vector3(2.6, 0, -0.9) * _part(1.5, 2.3)
	en.rotation.y = PI * 0.5 + 0.8 * _part(0.7, 1.1)
	var leve := _part(1.15, 1.6)
	_place(Vector3(en.position.x if t < 1.15 else lerpf(-0.1, 0.0, leve), 0.62 * (1.0 - leve), -0.1 * (1.0 - leve)))
	_tourne = PI * 0.5 * (1.0 - _part(0.8, 1.5))
	var q := pose.duplicate()                               # assis, un bras tendu vers l'avant
	Postures._assis(q, t, 0.3)
	q.bassin = Vector3(0, -0.72, 0)
	q.jambe_g = Postures._q(0.15)
	q.jambe_d = Postures._q(0.35)
	Postures._bras(q, "d", -1.5, 0.0, 0.1, -0.1)
	_vers(q, 1.0 - leve)
	if _a(0.8):
		_bruit("crisse", 1.2, 2.0)
	if _a(1.6):
		Vfx.onde(self, to_global(Vector3.UP * 0.15), Specialites.LISTE.medecin.couleur, 4.5, 0.6)
		Vfx.gerbe(self, h.global_position + Vector3.UP, "magie", 24, 1.0, Specialites.LISTE.medecin.couleur)
		_bruit("gemme", 0.9, 3.0)
	_geste("montre", 1.9, 3.2)


## Une grue le descend, debout sur sa poutre ; il saute, la poutre remonte
func _batisseur(_dt: float) -> void:
	if _a(0.0):
		var n := _groupe("poutre")
		_pave(n, Vector3(0, -0.16, 0), Vector3(3.4, 0.08, 0.5), Color(0.86, 0.36, 0.16))
		_pave(n, Vector3(0, -0.3, 0), Vector3(3.4, 0.22, 0.1), Color(0.75, 0.3, 0.14))
		_pave(n, Vector3(0, -0.44, 0), Vector3(3.4, 0.08, 0.5), Color(0.86, 0.36, 0.16))
		for x in [-1.3, 1.3]:
			_pave(n, Vector3(x, 12.0, 0), Vector3(0.05, 24.0, 0.05), Color(0.2, 0.2, 0.24))
		Toon.appliquer(n, 0.012, false)
		_bruit("servo", 0.5, 4.0)
	var p: Node3D = _o.poutre
	var y := lerpf(11.0, 1.7, _part(0.0, 1.35)) + 14.0 * pow(maxf(t - 1.9, 0.0), 2.0)
	p.position = Vector3(0, y, -0.9)
	p.rotation.z = 0.05 * sin(t * 2.6)
	p.visible = y < 40.0
	var s := clampf((t - 1.45) / 0.45, 0.0, 1.0)
	_place(Vector3(0, y, -0.9) if s <= 0.0 else Vector3(0, 1.7 * (1.0 - s) + 2.4 * s * (1.0 - s), -0.9 * (1.0 - s)))
	var q := pose.duplicate()
	Postures._bras(q, "d", 0.0, 0.0, 2.45, -0.2)            # il se tient au câble
	Postures._bras(q, "g", -0.1, -0.35, 0.38, -1.3, -0.9)
	_vers(q, 1.0 - _part(1.35, 1.5))
	_chute(0.8 * _part(1.45, 1.55) * (1.0 - _part(1.8, 1.9)))
	if _a(1.9):
		_choc(Vector3.ZERO, 5.0, Specialites.LISTE.batisseur.couleur, 1.1)
	_a_genou(_part(1.85, 1.93) * (1.0 - _part(2.1, 2.45)))
	_geste("front", 2.4, 3.5)


## Un buisson qui avance tout seul… il en jaillit, couvert de feuilles
func _survivaliste(_dt: float) -> void:
	if _a(0.0):
		_modele("buisson", "res://assets/monde/buisson.glb", 1.5)
	var b: Node3D = _o.buisson
	var pas := floorf(t / 0.3) * 0.3 + 0.3 * smoothstep(0.5, 1.0, fmod(t, 0.3) / 0.3)
	b.position = Vector3(lerpf(-2.2, 0.0, minf(pas / 1.2, 1.0)), 0.1 * absf(sin(t / 0.3 * PI)) * float(t < 1.2), 0)
	b.rotation.z = 0.08 * sin(t * 21.0) * float(t < 1.75)
	for i in 4:
		if _a(0.15 + i * 0.3):
			_bruit("pas", 0.7, 3.0)
	h.visible = t > 1.55
	b.visible = t < 1.8
	b.scale = Vector3.ONE * 1.5 * maxf(1.0 + 0.5 * _part(1.55, 1.7) - 1.4 * _part(1.65, 1.8), 0.01)
	if _a(1.6):
		_bruit("spores", 1.2, 5.0)
		_remue = 0.5
		for i in 3:
			Vfx.gerbe(self, to_global(Vector3(0, 0.6 + 0.4 * i, 0)), "magie", 22, 1.3, Color(0.35, 0.65, 0.25))
	var s := clampf((t - 1.55) / 0.55, 0.0, 1.0)
	_place(Vector3(0, 5.0 * s * (1.0 - s), 0))
	_chute(_part(1.55, 1.6) * (1.0 - _part(2.0, 2.1)))
	_a_genou(0.8 * _part(2.05, 2.13) * (1.0 - _part(2.3, 2.6)))
	_geste("guette", 2.5, 3.4)


## Trois coups de pinceau, une porte peinte dans l'air : il l'ouvre et entre
func _artiste(_dt: float) -> void:
	var c: Color = Specialites.LISTE.artiste.couleur
	if _a(0.0):
		var g := _groupe("tableau")
		g.position = Vector3(0, 0, -1.3)
		var teintes := [c, Color(1.0, 0.8, 0.25), Color(0.35, 0.8, 1.0)]
		for i in 4:
			var mi := _pave(g, [Vector3(-0.85, 1.2, 0), Vector3(0, 2.45, 0), Vector3(0.85, 1.2, 0), Vector3(0, 0.05, 0)][i], [Vector3(0.2, 2.5, 0.1), Vector3(1.95, 0.2, 0.1), Vector3(0.2, 2.5, 0.1), Vector3(1.95, 0.14, 0.1)][i], teintes[i % 3], 1.2)
			mi.name = "t%d" % i
		var toile := _pave(g, Vector3(0, 1.25, -0.05), Vector3(1.55, 2.35, 0.03), Color(0.98, 0.95, 0.9), 0.4)
		toile.name = "toile"
	var ta: Node3D = _o.tableau
	for i in 4:
		var k := _part(0.05 + i * 0.22, 0.27 + i * 0.22)
		ta.get_node("t%d" % i).scale = Vector3(1, maxf(k, 0.01), 1) if i % 2 == 0 else Vector3(maxf(k, 0.01), 1, 1)
		if _a(0.06 + i * 0.22):
			_bruit("dash", 1.3 + 0.12 * i, 0.0)
			Vfx.gerbe(self, ta.to_global([Vector3(-0.85, 1.2, 0), Vector3(0, 2.45, 0), Vector3(0.85, 1.2, 0), Vector3(0, 0.1, 0)][i]), "magie", 16, 0.9, [c, Color(1.0, 0.8, 0.25), Color(0.35, 0.8, 1.0)][i % 3])
	var toile: Node3D = ta.get_node("toile")
	toile.scale = Vector3(maxf(_part(0.85, 1.05) - 0.98 * _part(1.3, 1.6), 0.01), 1, 1)
	h.visible = t > 1.35
	var k := clampf((t - 1.5) / 1.0, 0.0, 1.0)
	_place(Vector3(0, 0, lerpf(-1.7, 0.0, k)))
	_marche(k * 1.7, _part(1.4, 1.55) * (1.0 - _part(2.35, 2.55)), 0.9)
	if _a(1.3):
		_bruit("cristal", 1.1, 2.0)
	_geste("incline", 2.45, 3.55)


## Un sprint, un salto en longueur, la réception parfaite, les bras levés
func _athlete(_dt: float) -> void:
	var u := clampf(t / 0.75, 0.0, 1.0)
	var s := clampf((t - 0.75) / 0.7, 0.0, 1.0)
	_place(Vector3(lerpf(-11.0, -4.0, u) + 4.0 * s, 9.0 * s * (1.0 - s), 0))
	_tourne = PI * 0.5 * (1.0 - _part(1.35, 1.6))
	h.salto.rotation.x = TAU * smoothstep(0.05, 0.95, s)
	_vers(h._mouv.pose("Sprint", t * 1.3) if h._mouv else pose, 1.0 - _part(0.72, 0.8))
	_chute(_part(0.75, 0.85) * (1.0 - _part(1.4, 1.48)))
	for i in 4:
		if _a(0.1 + i * 0.17):
			_bruit("pas", 1.1, 4.0)
	if _a(1.45):
		_choc(Vector3.ZERO, 4.0, Specialites.LISTE.athlete.couleur, 0.5)
	_a_genou(0.55 * _part(1.42, 1.5) * (1.0 - _part(1.6, 1.85)))
	_geste("grand_coucou", 1.8, 2.95)


## Le tapis rouge se déroule, il arrive en comptant ses billets sous une pluie d'or
func _entrepreneur(_dt: float) -> void:
	if _a(0.0):
		var g := _groupe("tapis")
		g.position = Vector3(-5.0, 0.03, 0)
		var tp := _pave(g, Vector3(2.9, 0, 0), Vector3(5.8, 0.03, 1.5), Color(0.75, 0.08, 0.14))
		tp.name = "rouge"
		for z in [-0.7, 0.7]:
			_pave(tp, Vector3(0, 0.02, z), Vector3(5.8, 0.02, 0.07), OR)
		_bruit("depart", 0.9, 2.0)
	(_o.tapis as Node3D).scale.x = maxf(_part(0.0, 0.7), 0.01)
	var k := clampf((t - 0.45) / 2.0, 0.0, 1.0)
	_place(Vector3(lerpf(-4.7, 0.0, k), 0.05, 0))
	h.visible = t > 0.3
	_tourne = PI * 0.5 * (1.0 - _part(2.2, 2.6))
	_marche(k * 4.7, _part(0.4, 0.5) * (1.0 - _part(2.35, 2.55)), 1.0)
	var q := Manies.poser("compte", 0.5, t, pose.duplicate())
	for o: String in ["bras_g", "avbras_g", "bras_d", "avbras_d"]:
		pose[o] = q[o] if t < 2.4 else pose[o]
	for i in 11:
		if _a(0.7 + i * 0.2):
			Vfx.gerbe(self, h.global_position + Vector3.UP * 2.6, "etincelles", 8, 0.7, OR)
			if i % 3 == 0:
				_bruit("gemme", 1.0 + 0.1 * i, -2.0)
	_geste("montre", 2.6, 3.7)


## Arriver sur un engin, par le côté : il freine en dérapant, saute à terre, et l'engin finit sa course plus loin
func _engin(chemin: String, taille: float, haut: float, assis: bool) -> void:
	if not _o.has("engin"):
		_modele("engin", chemin, taille)
		_bruit("roule", 1.8, 5.0)
	var en: Node3D = _o.engin
	var u := 1.0 - pow(1.0 - clampf(t / 1.15, 0.0, 1.0), 1.8)
	en.position = Vector3(lerpf(-12.0, -0.4, u), 0, -0.5) + Vector3(2.8, 0, -1.2) * _part(1.35, 2.2)
	en.rotation = Vector3(0, PI * 0.5 + 0.9 * _part(0.7, 1.15), -0.3 * sin(PI * clampf((t - 0.7) / 0.6, 0.0, 1.0)))
	if _a(0.72):
		_bruit("crisse", 0.95, 4.0)
	if t > 0.7 and t < 1.15 and fmod(t, 0.06) < 0.02:
		Vfx.gerbe(self, en.global_position, "poussiere", 8, 0.8)
	var s := clampf((t - 1.25) / 0.4, 0.0, 1.0)
	_place((en.position + Vector3.UP * haut) if s <= 0.0 else Vector3(-0.4, haut, -0.5).lerp(Vector3.ZERO, s) + Vector3.UP * 2.0 * s * (1.0 - s))
	_tourne = (en.rotation.y if s <= 0.0 else lerpf(PI * 0.5 + 0.9, 0.0, s))
	var q := pose.duplicate()
	if assis:
		Postures._assis(q, t, 0.3)
		q.bassin = Vector3(0, -0.28, 0)
		Postures._bras(q, "g", -1.15, 0.0, 0.25, -0.35)
		Postures._bras(q, "d", -1.15, 0.0, 0.25, -0.35)
	else:
		Postures._bras(q, "g", -0.7, 0.0, 0.2, -0.75)
		Postures._bras(q, "d", -0.7, 0.0, 0.2, -0.75)
	_vers(q, 1.0 - _part(1.2, 1.35))
	_chute(0.7 * _part(1.28, 1.35) * (1.0 - _part(1.58, 1.66)))
	if _a(1.65):
		_bruit("choc", 1.2, 2.0)
		Vfx.gerbe(self, h.global_position, "poussiere", 12, 0.7)
	_a_genou(0.45 * _part(1.6, 1.68) * (1.0 - _part(1.75, 1.95)))


## Le héros prend la pose voulue (appelé par Heros._animer)
func poser(dt: float) -> void:
	if h.bete:                               # la bête a ses propres poses
		h._bassin_cible = h.bete.poser(_galop, dt)
		if t > 1.5 and h.bete.fin < 0.0:     # dressée sur l'avant, elle hurle
			var k := _part(1.5, 1.75)
			h._p("hanches", Vector3(1.32 - 0.35 * k, 0, 0))
			h._p("tete", Vector3(-1.3 - 0.45 * k, 0, 0.08 * sin(t * 40.0) * k))
			h._p("bras_g", Vector3(-1.09, 0, -0.42))
			h._p("bras_d", Vector3(-1.09, 0, 0.42))
		return
	for os: String in pose:
		if os == "bassin":
			h._bassin_cible = (pose.bassin as Vector3).y - 0.0001
		else:
			h._p(os, (pose[os] as Quaternion).get_euler())
