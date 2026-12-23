extends "base.gd"
# ville du dessous : entrée, sol, sortie de l'ascenseur, marche, descente en skate, chute, autobus, retour
var bon := 0; var faux := 0
func v(t, c):
	if c: bon += 1; print("OK   ", t)
	else: faux += 1; print("FAUX ", t)
func sol_reel(x, z, dy = 40.0):
	var y = Envers.FOND + Cite.sol(x, z)
	var q = PhysicsRayQueryParameters3D.create(Vector3(x, y + dy, z), Vector3(x, y - 30, z), 1); q.exclude = [h.get_rid()]
	return h.get_world_3d().direct_space_state.intersect_ray(q)
func pousser(act, t):
	Input.action_press(act); await att(t); Input.action_release(act)
func scenario():
	m.repaires.process_mode = 4
	var e = m.envers; e.entrer(); e.arriver(e.cab_depart)
	await att(0.6)
	v("arrivé debout dans la cabine", h.au_sol and absf(h.global_position.y - Envers.FOND - 0.3) < 0.6)
	# sol de toute la carte conforme à Cite.sol, un point tous les 9 m dans les quartiers et sur les terres
	var ou = 0; var n = 0; var par = {}
	for x in range(-940, 960, 9):
		for z in range(-1420, 200, 9):
			var ok = false; n += 1
			for d in [Vector2(0.217, 0.131), Vector2(-0.31, 0.17), Vector2(0.11, -0.29)]:      # jamais pile sur une arête
				var y = Envers.FOND + Cite.sol(x + d.x, z + d.y)
				var q = PhysicsRayQueryParameters3D.create(Vector3(x + d.x, y + 1.6, z + d.y), Vector3(x + d.x, y - 3, z + d.y), 1); q.hit_from_inside = true
				if not h.get_world_3d().direct_space_state.intersect_ray(q).is_empty(): ok = true; break
			if not ok:
				ou += 1; var k = Cite.zone(x, z); par[k] = par.get(k, 0) + 1
				if ou < 12: print("  trou ", x, " ", z, " zone ", k)
	print("  ", ou, " trous sur ", n, " points ", par)
	v("aucun trou dans le sol", ou == 0)
	# sortie à pied
	var z0 = h.global_position.z
	h.yaw_cam = 0.0
	touche(KEY_W, true); await att(4.0); touche(KEY_W, false)
	print("  z ", z0, " -> ", h.global_position.z, " y ", h.global_position.y - Envers.FOND)
	v("on sort de l'ascenseur à pied", h.global_position.z < z0 - 8.0)
	# skate du haut en bas, tout droit dans l'avenue centrale
	h.global_position = Vector3(8.0, Envers.FOND + 0.4, -4); h.velocity = Vector3(0,0,-8); h._cap = PI; h.yaw_cam = 0.0; e._remettre()
	await att(0.2); h.skate.monter(); h.skate.cap = PI; h.skate.vit = 14.0
	var t = 0.0; var vm = 0.0; var air = 0.0; var chutes = 0; var der = ""
	while h.global_position.z > -Plan.fond(0) + 4.0 and t < 60.0:
		await att(0.1); t += 0.1; vm = maxf(vm, h.velocity.length())
		if h.skate.sur and h.skate.etat == "air": air += 0.1
		if h.skate.etat == "chute" and der != "chute": chutes += 1; print("  chute à z ", h.global_position.z)
		der = h.skate.etat if h.skate.sur else "pied"
		var dx = 8.0 - h.global_position.x
		if h.skate.sur: h.skate.cap = PI + clampf(dx * -0.06, -0.3, 0.3)
		elif t > 1.0: h.skate.monter(); h.skate.cap = PI; h.skate.vit = 12.0
	print("  descente ", snappedf(t, 0.1), " s, max ", int(vm * 3.6), " km/h, en l'air ", snappedf(air, 0.1), " s, chutes ", chutes, " z ", h.global_position.z, " chrono ", e.record)
	await att(1.0)
	v("avenue centrale descendue en skate", h.global_position.z < -Plan.fond(0) + 8.0)
	if h.skate.sur: h.skate.descendre()
	# chute dans le vide
	h.velocity = Vector3.ZERO; h.global_position = Vector3(-260, Envers.FOND - 420, -500); await att(4.0)
	v("relevé après une chute", Cite.zone(h.global_position.x, h.global_position.z) >= 0 and h.global_position.y > Envers.FOND - 280)
	# autobus : on se pose dessus et il nous emmène
	var b = e.circulation.bus[2][0]
	h.global_position = b.global_position + Vector3(0, 3.6, 0); h.velocity = Vector3.ZERO; await att(0.6)
	var p0 = h.global_position; await att(2.0)
	print("  emporté ", h.global_position - p0, " écart au bus ", h.global_position - b.global_position)
	v("l'autobus nous emporte", h.global_position.distance_to(p0) > 10.0 and h.global_position.y > b.global_position.y + 2.5)
	for i in 5:
		var pl = e.cite.places[i * 9 % e.cite.places.size()]; var r = sol_reel(pl[0].x, pl[0].z)
		if r.is_empty(): print("  lieu sans sol ", pl)
	e._remettre(); e.remonter(e.cab_village); await att(6.0)
	v("retour au village", not m.en_bas and not e.visible and h.global_position.y > -200)
	print("bilan ", bon, " bons, ", faux, " faux")
func touche(k, b):
	var e = InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = b; Input.parse_input_event(e)
