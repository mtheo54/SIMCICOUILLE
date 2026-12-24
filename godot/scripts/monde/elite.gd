class_name Elite
extends Node3D
## Une créature d'élite : plus grosse, plus dangereuse, avec une particularité. Un cercle de couleur tourne sous elle.
## Elle donne quatre fois plus d'expérience. Les coups qu'elle porte restent annoncés et se parent comme les autres.

## nom ajouté, couleur, vie, dégâts, vitesse, rythme, taille
const SORTES := {
	"colosse": ["colosse", Color(1.0, 0.55, 0.15), 3.4, 1.35, 0.85, 0.9, 1.5],
	"vif": ["véloce", Color(0.25, 0.95, 1.0), 1.9, 1.0, 1.5, 1.6, 1.15],
	"fer": ["de fer", Color(0.75, 0.8, 0.9), 1.6, 1.15, 0.95, 1.0, 1.25],
	"vampire": ["vampire", Color(0.95, 0.1, 0.25), 2.1, 1.1, 1.1, 1.1, 1.2],
	"instable": ["instable", Color(1.0, 0.35, 0.05), 1.9, 1.1, 1.05, 1.0, 1.2],
	"orage": ["électrique", Color(1.0, 0.95, 0.3), 2.1, 1.0, 1.0, 1.0, 1.2],
	"chef": ["en chef", Color(1.0, 0.8, 0.2), 2.3, 1.1, 1.0, 1.1, 1.3],
}

var m: Monstre
var sorte := "colosse"
var propre := ""                         # nom à lui (missions)
var couleur := Color.WHITE
var blindage := 0.0                      # « de fer » : à casser avant de toucher sa vie ; une parade nette en arrache la moitié
var blindage_max := 1.0
var _cercle: MeshInstance3D
var _mat: ShaderMaterial
var _plaques: Array[Node3D] = []
var _t := 0.0
var _foudre := 3.0
var _aura := 0.0


## Fait d'une créature une élite ; chiffres = faux : seulement l'apparence (monstre d'un autre joueur, déjà réglé chez lui)
static func de(cible: Monstre, id := "", chiffres := true) -> Elite:
	if cible.elite or cible is Boss or cible.espece == "gardien":
		return cible.elite
	var e := Elite.new()
	e.sorte = id if id != "" else String(SORTES.keys()[randi() % SORTES.size()])
	e.m = cible
	cible.elite = e
	cible.set_meta("elite", e.sorte)
	var s: Array = SORTES[e.sorte]
	e.couleur = s[1]
	if chiffres:
		cible.pv_max = round(cible.pv_max * float(s[2]))
		cible.pv = cible.pv_max
		cible._degats *= float(s[3])
		cible._xp *= 4.0
		cible.scale *= float(s[6])
	cible._vitesse *= float(s[4])
	cible.rythme *= float(s[5])
	if e.sorte == "fer":
		e.blindage_max = cible.pv_max * 0.6
		e.blindage = e.blindage_max
	cible.add_child(e)
	return e


func _ready() -> void:
	_cercle = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	_cercle.mesh = pm
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/runes_cercle.gdshader")
	_mat.set_shader_parameter("couleur", couleur)
	_mat.set_shader_parameter("intensite", 2.4)
	_mat.set_shader_parameter("vitesse", 0.6)
	_cercle.material_override = _mat
	_cercle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cercle.top_level = true
	add_child(_cercle)
	var l := OmniLight3D.new()
	l.light_color = couleur
	l.light_energy = 2.2
	l.omni_range = 4.5
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = 35.0
	l.distance_fade_length = 10.0
	l.position.y = 1.2
	add_child(l)
	var lueur := ShaderMaterial.new()
	lueur.shader = load("res://shaders/elite.gdshader")
	lueur.set_shader_parameter("couleur", couleur)
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		if not is_ancestor_of(mi):
			(mi as MeshInstance3D).material_overlay = lueur
	if sorte == "fer":
		for i in 4:
			var p := Talents._bloc(self, Talents._boite(Vector3(0.42, 0.55, 0.07)), Talents._mat(Color(0.7, 0.74, 0.82), 0.6))
			_plaques.append(p)


func _physics_process(dt: float) -> void:
	_t += dt
	if m == null or m.mort:
		return
	var r := (0.75 + m._rayon()) * m.scale.x
	var o := m.global_position
	var n := Vector3.UP
	if m.monde:
		o.y = m.monde.hauteur(o.x, o.z)
		n = Vector3(m.monde.hauteur(o.x - 0.6, o.z) - m.monde.hauteur(o.x + 0.6, o.z), 1.2, m.monde.hauteur(o.x, o.z - 0.6) - m.monde.hauteur(o.x, o.z + 0.6)).normalized()
	_cercle.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, n)).scaled(Vector3.ONE * r * (1.0 + 0.05 * sin(_t * 4.0))), o + n * (0.14 + (0.0 if m.magie == null else m.magie.sorts.releve)))
	_cercle.visible = m is Robot and (m as Robot).espece != "guetteur" or not m is Robot
	for i in _plaques.size():
		var a := _t * 1.6 + i * TAU / _plaques.size()
		_plaques[i].visible = blindage > blindage_max * float(i) / _plaques.size()
		_plaques[i].position = Vector3(sin(a) * (0.55 + m._rayon()), 0.7 + 0.08 * sin(_t * 3.0 + i), cos(a) * (0.55 + m._rayon()))
		_plaques[i].rotation.y = a
	if not m.alerte or not Reseau.dirige(m):
		return
	match sorte:
		"orage":
			_foudre -= dt
			var j := m.victime()
			if _foudre <= 0.0 and j and j.global_position.distance_to(m.global_position) < 18.0:
				_foudre = randf_range(3.2, 4.5)
				_eclair(j)
		"vampire":
			m.pv = minf(m.pv + m.pv_max * 0.012 * dt, m.pv_max)
		"chef":
			_aura -= dt
			if _aura <= 0.0:
				_aura = 6.0
				_commander()


## La foudre tombe là où tu es : une seconde pour partir, ou la parer
func _eclair(j: Node3D) -> void:
	var p := j.global_position
	p.y = Danger.sol(p.x, p.z)
	var mere := m.get_parent()
	Danger.zone(mere, p, 2.2, 1.0, m._degats * 0.9, m.joueur, func(q: Vector3):
		Vfx.eclair(mere, q + Vector3.UP * 16.0, q, Color(1.0, 0.95, 0.4), 0.16, 0.25)
		Vfx.flash(mere, q + Vector3.UP, Color(1.0, 0.95, 0.5), 8.0, 10.0, 0.2)
		Vfx.gerbe(mere, q, "etincelles", 26, 0.9), 2.2, couleur).auteur = m


## Le chef rassemble les siens : ils accourent et frappent plus fort un moment
func _commander() -> void:
	var n := 0
	for x in get_tree().get_nodes_in_group("monstres"):
		var a := x as Monstre
		if a and a != m and not a is Boss and not a.mort and a.elite == null and a.global_position.distance_to(m.global_position) < 16.0:
			a.alerte = true
			a.pv = minf(a.pv + a.pv_max * 0.15, a.pv_max)
			Vfx.onde(m.get_parent(), a.global_position + Vector3.UP * 0.3, couleur, 1.6, 0.3)
			n += 1
	if n > 0:
		Vfx.onde(m.get_parent(), m.global_position + Vector3.UP * 0.4, couleur, 9.0, 0.5)
		m._crier()


## Ce qui passe vraiment : le blindage prend les coups d'abord
func recevoir(d: float, impulsion: Vector3) -> float:
	if blindage <= 0.0 or d <= 0.0:
		return d
	blindage -= d * (1.6 if impulsion.length() > 12.0 else 1.0)
	Vfx.gerbe(m.get_parent(), m.milieu(), "etincelles", 8, 0.6)
	if blindage <= 0.0:
		_casser()
	return d * 0.15


func pare() -> void:
	if blindage > 0.0:
		blindage -= blindage_max * 0.5
		if blindage <= 0.0:
			_casser()


func _casser() -> void:
	blindage = 0.0
	m._sonner(1.8)
	Vfx.onde(m.get_parent(), m.milieu(), couleur, 3.0, 0.3)
	Vfx.gerbe(m.get_parent(), m.milieu(), "etincelles", 40, 1.1)
	Bruits.jouer(m, "metal", m.milieu(), 0.6, 8.0)


## Il vient de blesser le héros
func a_blesse() -> void:
	if sorte == "vampire":
		m.pv = minf(m.pv + m.pv_max * 0.12, m.pv_max)
		Vfx.gerbe(m.get_parent(), m.milieu(), "magie", 24, 0.8, couleur)


func mourir() -> void:
	var mere := m.get_parent()
	Vfx.onde(mere, m.global_position + Vector3.UP * 0.4, couleur, 5.0, 0.5)
	Vfx.gerbe(mere, m.milieu(), "magie", 60, 1.4, couleur)
	if sorte == "instable" and Reseau.dirige(m):
		# il laisse une bombe : à fuir, à parer, ou à offrir à ses amis
		var d := m._degats * 1.8
		var p := m.global_position
		p.y = Danger.sol(p.x, p.z)
		var col := couleur
		var force := m.pv_max * 0.35
		Danger.zone(mere, p, 3.8, 1.2, d, m.joueur, func(q: Vector3):
			Vfx.boule(mere, q + Vector3.UP * 0.5, col, 3.0, 0.35)
			Vfx.gerbe(mere, q, "boule", 50, 1.4, col)
			Vfx.flash(mere, q + Vector3.UP, col, 12.0, 14.0, 0.3)
			Bruits.jouer(mere, "impact", q, 0.8, 4.0)
			for x in mere.get_tree().get_nodes_in_group("monstres"):
				var a := x as Monstre
				if a and not a is Boss and not a.mort and a.global_position.distance_to(q) < 4.2:
					a.subir(force, (a.global_position - q).normalized() * 8.0 + Vector3.UP * 4.0), 2.0, col).auteur = mere


static func nom(cible: Monstre) -> String:
	if cible.elite and cible.elite.propre != "":
		return cible.elite.propre
	return "%s %s" % [Monstre.NOMS[cible.espece], SORTES[cible.elite.sorte][0]] if cible.elite else String(Monstre.NOMS[cible.espece])
