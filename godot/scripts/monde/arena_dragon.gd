class_name ArenaDragon
extends ArenaReve
## Ce que les deux arènes de dragon ont en commun : l'île (ou le toit) où l'on se bat, le bord où le dragon vient se ranger,
## son dos qui devient le sol, et le dernier tableau, où il n'y a plus d'île du tout.

const QUAI := 10.5                       # anneau où l'on retombe quand il ne reste que son dos

var _loin_t := 0.0


func _dragon() -> BossGeant:
	return boss as BossGeant if is_instance_valid(boss) else null


func _porte() -> bool:
	var b := _dragon()
	if b == null:
		return false
	return b.porte_h or (heros.global_position - centre()).slide(Vector3.UP).length() > rayon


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
	return BossGeant.new()


func _poser_boss() -> void:
	super()
	var b := _dragon()
	b.pv_max *= 2.2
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
	var perdu := not b.porte_h and (h - centre()).slide(Vector3.UP).length() > rayon * 0.75
	_loin_t = _loin_t + dt if perdu else 0.0
	if _loin_t > 1.5 or (perdu and h.y < centre().y - 60.0) or (b.toujours and not b.porte_h and h.y < b.dos(QUAI).y - 45.0 and _chute_finie):
		_loin_t = 0.0
		_repecher(h)

var _chute_finie := false


func _repecher(h: Vector3) -> void:
	var b := _dragon()
	if b and b.toujours and _chute_finie:
		chutes += 1
		_ramener(b.dos(QUAI, 0.0, 1.5))
		b.porte_h = true
		b._u = QUAI
		b._local = b._repere(b._c, QUAI).affine_inverse() * heros.global_position
	elif not (b and b.toujours):
		super(h)


## Dernier tableau : l'île s'en va, il n'y a plus que lui
func _plus_d_ile() -> void:
	var b := _dragon()
	b.toujours = true
	b._semer()
	_chute_finie = false
	b._nouvelle("vol")
	monde.ecran.message("Le sol s'en va !", b.fiche.couleur)
	await _attendre(1.7)
	if not is_inside_tree() or dedans != self or _fermee or not is_instance_valid(b) or b != boss:
		return
	_chute_finie = true
	if not b.porte_h:
		var pv: float = monde.combat.pv
		_repecher(heros.global_position)
		monde.combat.pv = pv
		chutes -= 1
	monde.ecran.message("Tiens bon sur son dos, et finis-en", b.fiche.couleur)


## Quand toutes les écailles du passage sont brisées et qu'il ne se pose plus, d'autres se fendent
func _physics_process(dt: float) -> void:
	super(dt)
	var b := _dragon()
	if b and b.toujours and b.etat == "combat" and not b.ecailles.is_empty() and b.ecailles.all(func(e) -> bool: return not is_instance_valid(e) or e.mort):
		b._semer()


func _finir() -> void:
	reve.bascule(1.0)
	await _attendre(1.6)
	sortir()
