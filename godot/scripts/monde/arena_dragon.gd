class_name ArenaDragon
extends ArenaReve
## Ce que les deux arènes de dragon ont en commun : l'île (ou le toit) où l'on se bat, et son dos qui devient le sol.
## Le déroulement du combat (bouclier, verrous, duel) est dans BossGeant.

var _loin_t := 0.0


func _dragon() -> BossGeant:
	return boss as BossGeant if is_instance_valid(boss) else null


func _porte() -> bool:
	var b := _dragon()
	if b == null:
		return false
	return b.porte_h or b.en_l_air() or (heros.global_position - centre()).slide(Vector3.UP).length() > rayon


func sol(x: float, z: float) -> float:
	var y := super(x, z)
	var b := _dragon()
	if b and heros and (b.porte_h or y < centre().y - 40.0):
		var d := b.hauteur_dos(x, z, heros.global_position.y)
		if d > -INF:
			return d
	return y


func niveau() -> float:
	var b := _dragon()
	return heros.global_position.y - 1.0 if b and b.porte_h else centre().y


func _creer_boss() -> Boss:
	super()
	if Reseau.salle.nombre() > 1:
		return Boss.creer(id)                # à plusieurs, il se bat comme dans le monde : au-dessus de nous, sans qu'on monte dessus
	return BossGeant.new()


func _poser_boss() -> void:
	super()
	var b := _dragon()
	if b == null:
		return
	b.pv_max *= 2.4
	b.pv = b.pv_max
	b.ile = centre()
	b.cote = Vector3.RIGHT
	b.bord = _bord()
	b.poser_le_long(centre() + Vector3(-160, 70, -230), Vector3(1, 0, 0.1).normalized())


func _bord() -> float:
	return R2


func _recul() -> float:
	return 5.0


func _vivre(dt: float) -> void:
	super(dt)
	var b := _dragon()
	if b == null:
		return
	var h := heros.global_position
	# éjecté loin de l'île : on ne tombe pas longtemps
	var perdu := not b.porte_h and not b.en_l_air() and (h - centre()).slide(Vector3.UP).length() > rayon * 0.75
	_loin_t = _loin_t + dt if perdu else 0.0
	if _loin_t > 1.5 or (perdu and h.y < centre().y - 60.0):
		_loin_t = 0.0
		_repecher(h)


## Le grappin est prêté par le combat : sans lui, on n'atteindrait jamais Tetsuryū
func elan() -> float:
	return 4.5 if is_instance_valid(boss) and not boss.mort and not (_dragon() and _dragon().porte_h) else 1.0


func grappin_prete() -> bool:
	return true


func _finir() -> void:
	await _attendre(1.6)
	sortir()
