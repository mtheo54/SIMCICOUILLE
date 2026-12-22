class_name Horde
extends Node3D
## Vagues de monstres (touche H, facultatif) : des vagues de monstres low poly arrivent de l'extérieur de l'écran et foncent sur
## le joueur ; ils sont de plus en plus nombreux et forts avec le temps. Chaque monstre vaincu lâche une gemme
## d'expérience, aimantée vers le joueur quand il passe près. Les sorts se lancent à la main, comme partout.

const MAX_VIVANTS := 36
const BORD := 29.0

var joueur: Combattant
var arene: Node3D
var actif := false
var temps := 0.0
var vague := 0
var tues := 0
var _prochain := 0.0
var _gemmes: Array[Node3D] = []
static var _gemme_scene: PackedScene


func demarrer() -> void:
	actif = true
	temps = 0.0
	vague = 0
	tues = 0
	_prochain = 0.5
	# on range les mannequins et les ennemis humains : place à la horde
	for c in get_tree().get_nodes_in_group("cibles"):
		if not (c is Monstre):
			(c as Node3D).visible = false
			(c as Node3D).process_mode = Node.PROCESS_MODE_DISABLED
			(c as Cible).remove_from_group("cibles")
	if arene:
		arene.message("Vagues de monstres !   Ctrl : glissade   Espace maintenu : sauts enchaînés", Color(1, 0.75, 0.35))


func arreter() -> void:
	actif = false
	for m in get_tree().get_nodes_in_group("monstres"):
		m.queue_free()


func _physics_process(dt: float) -> void:
	_maj_gemmes(dt)
	if not actif:
		return
	temps += dt
	_prochain -= dt
	if _prochain <= 0.0:
		_vague()
		_prochain = maxf(3.2 - temps * 0.02, 1.2)


func _vague() -> void:
	vague += 1
	var vivants := get_tree().get_nodes_in_group("monstres").size()
	var n := mini(3 + int(temps / 8.0), MAX_VIVANTS - vivants)
	var niv := 1 + int(temps / 30.0)
	# les espèces arrivent au fil du temps ; le golem de cristal est un « mini-chef » qui vient seul
	var especes := ["champignon", "gobelin"]
	if temps > 10.0:
		especes.append("oeil_volant")
	var angle := randf() * TAU
	for i in n:
		var esp: String = especes[randi() % especes.size()]
		# arrivée en paquet, du même côté : on peut les esquiver ou les regrouper pour une explosion
		var a := angle + randf_range(-0.6, 0.6)
		var d: float = randf_range(15.0, 20.0)
		apparaitre(esp, joueur.global_position + Vector3(cos(a) * d, 0, sin(a) * d), niv)
	if vague % 6 == 0:
		apparaitre("cristallin", joueur.global_position + Vector3(cos(angle + PI) * 16.0, 0, sin(angle + PI) * 16.0), niv + 1)


func apparaitre(esp: String, pos: Vector3, niv := 1) -> Monstre:
	pos.x = clampf(pos.x, -BORD, BORD)
	pos.z = clampf(pos.z, -BORD, BORD)
	pos.y = 0.05
	var m := Monstre.new()
	m.horde = self
	add_child(m)
	m.global_position = pos
	m.preparer(esp, niv, joueur)
	m.vaincu.connect(func(_c): tues += 1)
	# petite apparition : il sort du sol en grossissant
	m.pantin.scale = Vector3.ONE * 0.1
	var cible := Vector3.ONE * (1.25 if esp == "cristallin" else 1.0)
	m.create_tween().tween_property(m.pantin, "scale", cible, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Vfx.gerbe(self, pos + Vector3.UP * 0.1, "poussiere", 6, 0.5)
	return m


## Gemme d'expérience : tourne sur elle-même, rebondit, puis file vers le joueur quand il passe à moins de 4 m
func gemme(pos: Vector3, xp: float) -> void:
	if _gemme_scene == null:
		_gemme_scene = load("res://assets/arsenal/lowpoly/gemme.glb")
	var g: Node3D = _gemme_scene.instantiate()
	add_child(g)
	g.global_position = pos + Vector3.UP * 0.4
	g.scale = Vector3.ONE * (1.0 + minf(xp / 20.0, 1.0))
	g.set_meta("xp", xp)
	g.set_meta("v", Vector3(randf_range(-2, 2), 4.0, randf_range(-2, 2)))
	g.set_meta("aimant", false)
	_gemmes.append(g)


func _maj_gemmes(dt: float) -> void:
	for g in _gemmes.duplicate():
		if not is_instance_valid(g):
			_gemmes.erase(g)
			continue
		g.rotation.y += dt * 4.0
		var v: Vector3 = g.get_meta("v")
		var cible := joueur.global_position + Vector3.UP * 0.9
		var d: float = g.global_position.distance_to(cible)
		if d < 4.0:
			g.set_meta("aimant", true)
		if g.get_meta("aimant"):
			v = v.lerp((cible - g.global_position).normalized() * 16.0, 1.0 - exp(-dt * 8.0))
			if d < 0.6:
				joueur.gagner_xp(float(g.get_meta("xp")))
				Vfx.gerbe(self, g.global_position, "magie", 6, 0.3, Color(0.4, 0.9, 1.0))
				_gemmes.erase(g)
				g.queue_free()
				continue
		else:
			v.y -= 14.0 * dt
			if g.global_position.y < 0.25 and v.y < 0.0:
				v = Vector3(v.x * 0.5, -v.y * 0.4, v.z * 0.5)
				g.global_position.y = 0.25
			v.x = move_toward(v.x, 0.0, dt * 3.0)
			v.z = move_toward(v.z, 0.0, dt * 3.0)
		g.set_meta("v", v)
		g.global_position += v * dt
