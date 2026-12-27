class_name EvenementsMonde
extends Node3D
## Événements mondiaux aléatoires dans le monde ouvert (toutes les ~3 min) :
## 1) Pluie de météores dorés (gemmes géantes d'XP à ramasser)
## 2) Train fou BB-26000 Corail qui traverse la plaine en semant du butin
## 3) Escouade dorée (prime : champions à éliminer pour gros bonus d'XP)

const INTERVALLE := 180.0

var monde: Monde
var _timer := 75.0
var _lots: Array = []                    # [Node3D, xp] : coffres/orbes dorés à ramasser
var _idx := 0
var _prime: Array = []                   # les champions de la prime encore debout


func preparer(m: Monde) -> void:
	monde = m
	_timer = 75.0
	for l in _lots:
		if is_instance_valid(l[0]):
			(l[0] as Node).queue_free()
	_lots.clear()


func _physics_process(dt: float) -> void:
	if monde == null or monde.heros == null or not is_instance_valid(monde.heros):
		return
	var hp := monde.heros.global_position
	# Collecte des orbes dorés d'événements
	for i in range(_lots.size() - 1, -1, -1):
		var l: Array = _lots[i]
		if not is_instance_valid(l[0]):          # à regarder avant de le ranger dans une variable typée
			_lots.remove_at(i)
			continue
		var n: Node3D = l[0]
		n.rotation.y += dt * 2.5
		if n.global_position.distance_to(hp + Vector3.UP * 0.9) < 3.2:
			var xp: float = l[1]
			monde.combat.gagner_xp(xp)
			Bruits.jouer(monde.heros, "gemme", n.global_position, 1.15, 3.0)
			Vfx.gerbe(monde, n.global_position, "etincelles", 20, 1.0, Color(1.0, 0.85, 0.25))
			monde.ecran.message("Butin d'événement : +%d XP !" % int(xp), Color(1.0, 0.88, 0.35))
			n.queue_free()
			_lots.remove_at(i)
	if Arene.dedans != null or monde.en_bas or get_tree().paused or (monde.pantheon_rush and monde.pantheon_rush.actif):
		return
	# Ne jamais faire apparaître d'événements ou d'ennemis au milieu de la ville !
	if Vector2(hp.x, hp.z).length() < GenMonde.R_VILLE + 18.0:
		return
	for i in range(_prime.size() - 1, -1, -1):
		var b: Array = _prime[i]                 # chacun laisse sa prime là où il tombe, et seulement s'il tombe
		if not is_instance_valid(b[0]) or (b[0] as Monstre).mort:
			_prime.remove_at(i)
			if b[2]:
				_poser_butin(b[1], part(0.018), Color(1.0, 0.35, 0.45))
			continue
		b[1] = (b[0] as Monstre).global_position
		b[2] = (b[0] as Monstre).pv < (b[0] as Monstre).pv_max * 0.6 or b[2]
	_timer -= dt
	if _timer <= 0.0:
		_timer = INTERVALLE
		_declencher(_idx % 3)
		_idx += 1


## Une part de ce qu'il faut pour le niveau suivant : l'événement vaut autant au début qu'à la fin, sans jamais faire sauter les niveaux
func part(k: float) -> float:
	return maxf(roundf(Specialites.xp_requise(maxi(monde.combat.niveaux_spe[0], monde.combat.niveaux_spe[1])) * k), 5.0)


## Un endroit au sec, à r mètres du héros
func _au_sec(o: Vector3, r0: float, r1: float) -> Vector3:
	for k in 12:
		var a := randf() * TAU
		var r := randf_range(r0, r1)
		var p := Vector3(o.x + cos(a) * r, 0.0, o.z + sin(a) * r)
		p.y = monde.gen.hauteur(p.x, p.z)
		if p.y > GenMonde.NIVEAU_EAU + 0.3:
			return p
	return Vector3.INF


func _poser_butin(pos: Vector3, xp: float, col := Color(1.0, 0.84, 0.22)) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = pos + Vector3.UP * 0.9
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.55
	sm.height = 1.1
	sm.radial_segments = 10
	sm.rings = 5
	mi.mesh = sm
	mi.material_override = Vfx.mat_lumiere(col, 2.8)
	n.add_child(mi)
	var faisc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.14
	cm.bottom_radius = 0.14
	cm.height = 16.0
	faisc.mesh = cm
	faisc.position.y = 8.0
	faisc.material_override = Vfx.mat_lumiere(col, 1.4)
	n.add_child(faisc)
	_lots.append([n, xp])
	# disparaît après 65 s si non ramassé
	var fin := n.create_tween()
	fin.tween_interval(65.0)
	fin.tween_callback(n.queue_free)


func _declencher(type: int) -> void:
	var hp := monde.heros.global_position
	match type:
		0:
			monde.ecran.message("ÉVÉNEMENT : PLUIE DE MÉTÉORES DORÉS ! Ramasse les orbes !", Color(1.0, 0.85, 0.28))
			for k in 8:
				get_tree().create_timer(0.35 * float(k), false).timeout.connect(func() -> void:
					if not is_instance_valid(self) or not is_instance_valid(monde.heros):
						return
					var p := _au_sec(hp, 12.0, 28.0)
					if p == Vector3.INF:
						return
					monde.magie.faisceau(p + Vector3.UP * 32.0, p, 0.45, Color(1.0, 0.85, 0.28), 0.35, 5.0)
					Vfx.onde(monde, p + Vector3.UP * 0.2, Color(1.0, 0.85, 0.28), 4.5, 0.4)
					Bruits.jouer(monde.heros, "boum", p, 1.15, 2.0)
					_poser_butin(p, part(0.012)))
		1:
			monde.ecran.message("ÉVÉNEMENT : UN TRAIN FOU BB-26000 TRAVERSE LA PLAINE — RÉCUPÈRE SON BUTIN !", Color(1.0, 0.56, 0.14))
			var dir := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
			if dir.length() < 0.1:
				dir = Vector3.RIGHT
			var dep := hp + Vector3(-dir.z, 0, dir.x) * 18.0 - dir * 55.0
			var arr := dep + dir * 130.0
			dep.y = monde.gen.hauteur(dep.x, dep.z) + 0.5
			arr.y = monde.gen.hauteur(arr.x, arr.z) + 0.5
			var tr := Node3D.new()
			var tr_m: Node3D = (load("res://assets/monde/bb26000_corail.glb") as PackedScene).instantiate()
			tr_m.rotation.y = PI
			tr.add_child(tr_m)
			add_child(tr)
			tr.global_position = dep
			tr.look_at(arr, Vector3.UP)
			Bruits.jouer(monde.heros, "sonnette", dep, 0.72, 10.0)
			var tw := tr.create_tween()
			tw.tween_property(tr, "global_position", arr, 6.5)
			tw.tween_callback(func() -> void:
				if is_instance_valid(tr):
					tr.queue_free())
			for k in 6:
				get_tree().create_timer(0.8 + 0.8 * float(k), false).timeout.connect(func() -> void:
					if is_instance_valid(tr) and is_instance_valid(self):
						var p := tr.global_position
						p.y = maxf(monde.gen.hauteur(p.x, p.z), GenMonde.NIVEAU_EAU)
						_poser_butin(p, part(0.015), Color(1.0, 0.56, 0.14)))
		2:
			monde.ecran.message("ÉVÉNEMENT : PRIME DORÉE ! Élimine l'escouade de champions !", Color(1.0, 0.35, 0.45))
			for k in 3:
				var p := _au_sec(hp, 16.0, 22.0)
				if p != Vector3.INF:
					_prime.append([monde.menaces.apparaitre("gobelin", p, monde.combat.niveau_heros() + 2, 45.0, "vif"), p, false])
