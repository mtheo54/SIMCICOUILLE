class_name Adversaire
extends Cible
## Un joueur d'en face, le temps d'un combat dans la Lice : une cible invisible qui suit son image (Compagnon). Tous les sorts et
## toutes les armes la touchent comme un monstre ; le coup part alors chez son joueur, qui seul décide s'il l'a paré ou esquivé.
## Sans compagnon, c'est la bannière du camp qu'on attaque.

var duel: Duel
var id := 0                              # joueur, ou 0 pour la bannière
var ami: Compagnon
var _bouge := Vector3.ZERO


func preparer(d: Duel, joueur_: int, c: Compagnon, haut := 1.78, large := 0.42) -> void:
	duel = d
	id = joueur_
	ami = c
	ragdoll = Ragdoll.new(null, self)
	collision_layer = COUCHE
	collision_mask = 0
	_forme = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = large
	cap.height = haut
	_forme.shape = cap
	_forme.position.y = haut * 0.5
	add_child(_forme)
	pv_max = 1000.0
	pv = pv_max
	add_to_group("cibles")


func _physics_process(dt: float) -> void:
	_t_chiffre -= dt
	if ami and is_instance_valid(ami):
		global_position = ami.global_position
	mort = not duel.debout(id)
	_forme.disabled = mort
	pv = maxf(duel.part_de(id), 0.001) * pv_max
	if _etourdi > 0.0:                        # sonné par un talent, une technique : c'est à lui de le subir
		duel.frapper(id, 0.0, Vector3.ZERO, _etourdi)
		_etourdi = 0.0
	if _bouge.length() > 1.5:
		duel.frapper(id, 0.0, _bouge, 0.0)
		_bouge = Vector3.ZERO


func subir(degats: float, impulsion: Vector3, point := Vector3.INF) -> void:
	if mort or degats < 0.0:
		return
	var part := duel.frapper(id, degats * clampf(faiblesse(), 1.0, 1.4), impulsion, 0.0)
	if part <= 0.0:
		return
	touche.emit(self, degats)
	_cumul += part * 100.0
	if _t_chiffre <= 0.0 or part > 0.08:       # en centièmes de sa vie
		Vfx.nombre(get_parent(), (point if id == 0 and point != Vector3.INF else global_position + Vector3.UP * 2.1), _cumul)
		_cumul = 0.0
		_t_chiffre = 0.3


func milieu() -> Vector3:
	return global_position + Vector3.UP * (1.0 if id else 3.0)


func point_proche(p: Vector3) -> Vector3:
	return global_position if id else global_position + Vector3.UP * clampf(p.y - global_position.y, 0.0, 6.0)


func au_sol() -> bool:
	return false


func attirer(v: Vector3) -> void:
	_bouge += v


func envoler(t: float, h := 2.6) -> void:
	_bouge += Vector3.UP * minf(t * 3.0 + h, 9.0)


func danser(t: float) -> void:
	_etourdi = maxf(_etourdi, minf(t, 0.8))


func endormir(dose: float) -> void:
	_somnole += dose
	if _somnole >= 1.0:
		_somnole = 0.0
		_etourdi = 1.0


func geler(t: float) -> void:
	_etourdi = maxf(_etourdi, minf(t, 0.8))
