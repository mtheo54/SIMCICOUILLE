class_name SecretRegard
extends Secret
## Un, deux, trois : une longue allée, et au bout un visage de pierre qui compte les yeux fermés. Au bout de son compte, il regarde : qui
## bouge à découvert repart de la dernière ligne. Derrière un pilier, il ne voit pas.

const LONG := 118.0
const LIGNES := 24.0                     # une ligne de reprise tous les…
const GRACE := 0.4                       # le temps de s'arrêter

var ouvert := 0.0                        # 0 : yeux fermés, 1 : ouverts
var _regarde := false
var _reste := 2.5
var _duree := 3.0
var _compte := 0
var _depuis := 0.0
var _fige := Vector3.ZERO
var _ligne := 0
var _paupieres: Array = []
var _tete: Node3D
var _lueur: OmniLight3D


func depart() -> Vector3:
	return centre() + Vector3(0, 0.3, 0)


func _construire() -> void:
	_ambiance(Color(0.09, 0.14, 0.15), Color(0.62, 0.78, 0.76), 0.55, 0.006)
	var r := RandomNumberGenerator.new()
	r.seed = monde.gen.graine + 79
	var dalle := _mat(Color(0.4, 0.45, 0.43))
	var pierre := _mat(Color(0.5, 0.54, 0.52))
	_bloc(Vector3(24, 1, LONG + 24), Vector3(0, -0.5, -LONG * 0.5), dalle)
	for x: float in [-1.0, 1.0]:
		_bloc(Vector3(1.5, 11, LONG + 24), Vector3(12.0 * x, 5.0, -LONG * 0.5), pierre)
	_bloc(Vector3(24, 11, 1.5), Vector3(0, 5, 11.0), pierre)
	for i in int(LONG / LIGNES) + 1:
		_maille(Reveil._boite(22, 0.04, 0.35), _mat(Color(0.7, 1.0, 0.75), 0.9), Vector3(0, 0.03, -i * LIGNES))
		_lampe(Vector3(9 if i % 2 else -9, 5, -i * LIGNES), Color(0.7, 1.0, 0.8), 2.2, 20.0)
	for i in 9:                               # de quoi se cacher, jamais assez
		var z := -14.0 - i * 11.0 + r.randf_range(-2.0, 2.0)
		_bloc(Vector3(2.4, r.randf_range(3.4, 6.0), 2.0), Vector3(r.randf_range(-7.5, 7.5), 1.9, z), pierre)
	_tete = Node3D.new()
	add_child(_tete)
	_tete.position = Vector3(0, 0, -LONG - 4.0)
	_paupieres = visage(_tete, 5.2)
	_lueur = _lampe(Vector3(0, 9, 9), Color(0.7, 1.0, 0.75), 0.0, 60.0, _tete)
	_bloc(Vector3(24, 16, 2), Vector3(0, 7, -LONG - 8.0), pierre)
	_remettre()


func _remettre() -> void:
	_ligne = 0
	_fermer_les_yeux()


func _fermer_les_yeux() -> void:
	_regarde = false
	_duree = randf_range(2.4, 4.4) / allure()
	_reste = _duree
	_compte = 0


func _cache(h: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(_tete.global_position + Vector3(0, 8.4, 3.0), h + Vector3.UP * 1.0, 1)
	q.exclude = [heros.get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _pres_du_nez(h: Vector3) -> bool:
	return (h - centre()).z < -LONG + 6.0


func _jouer(dt: float, h: Vector3) -> void:
	ouvert = move_toward(ouvert, 1.0 if _regarde else 0.0, dt * 6.0)
	for p: Node3D in _paupieres:
		p.scale.y = maxf(1.0 - ouvert, 0.04)
	_lueur.light_energy = 5.0 * ouvert
	var z := -(h - centre()).z
	_ligne = maxi(_ligne, int(maxf(z, 0.0) / LIGNES))
	_reste -= dt
	if not _regarde:
		if _compte < 3 and _reste < _duree * (1.0 - (_compte + 0.4) / 3.2):
			_compte += 1
			Bruits.jouer(heros, "sonnette", h, 0.55 + 0.15 * _compte, 2.0)
		if _reste <= 0.0:
			_regarde = true
			_reste = randf_range(1.8, 2.8) * lerpf(1.0, allure(), 0.5)
			_depuis = 0.0
			Bruits.jouer(heros, "choc", h, 0.5, 5.0)
		return
	_depuis += dt
	if _depuis < GRACE / lerpf(1.0, allure(), 0.5):
		_fige = h
	elif h.distance_to(_fige) > 0.3 and z > 1.5 and not _pres_du_nez(h):
		if _cache(h):
			_fige = h
		else:
			_vu(h)
			return
	if _reste <= 0.0:
		_fermer_les_yeux()


func _vu(h: Vector3) -> void:
	essais += 1
	monde.magie.faisceau(_tete.global_position + Vector3(0, 8.4, 2.0), h + Vector3.UP, 0.8, Color(0.7, 1.0, 0.75), 0.4, 4.0)
	Bruits.jouer(heros, "tonnerre", h, 1.3, 2.0)
	monde.ecran.flash_ecran(0.6)
	monde.ecran.message("Il t'a vu bouger.", Color(0.7, 1.0, 0.75))
	heros.global_position = centre() + Vector3(0, 0.3, -_ligne * LIGNES)
	heros.velocity = Vector3.ZERO
	heros.sans_lissage()
	_fermer_les_yeux()


func _dire() -> String:
	if _pres_du_nez(heros.global_position):
		return "%s : LUI FERMER LES YEUX" % Touches.nom("agir")
	return "NE BOUGE PLUS" if _regarde else ["AVANCE", "UN…", "UN… DEUX…", "UN… DEUX… TROIS…"][_compte]


func agir() -> bool:
	if not fini and _pres_du_nez(heros.global_position) and not monde.envers.occupe:
		_regarde = false
		for p: Node3D in _paupieres:
			p.scale.y = 1.0
		reussir()
		return true
	return super()
