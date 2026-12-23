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
	# sol des avenues conforme à Cite.sol
	var pire = 0.0; var ou = 0
	for a in Cite.AVENUES:
		for k in range(4, 1228, 7):
			var x = a[0] + (0.0 if a[0] != 0.0 else 7.0)
			var y = Envers.FOND + Cite.pente(-k)
			var q = PhysicsRayQueryParameters3D.create(Vector3(x, y + 1.2, -k), Vector3(x, y - 3, -k), 1)
			var r = h.get_world_3d().direct_space_state.intersect_ray(q)
			var d = 9.0 if r.is_empty() else absf(r.position.y - y)
			if d > 1.6: ou += 1; if ou < 6: print("  trou ", x, " ", -k, " ", d)
	v("aucun trou dans les avenues", ou == 0)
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
	while h.global_position.z > -1228 and t < 95.0:
		await att(0.1); t += 0.1; vm = maxf(vm, h.velocity.length())
		if h.skate.sur and h.skate.etat == "air": air += 0.1
		if h.skate.etat == "chute" and der != "chute": chutes += 1; print("  chute à z ", h.global_position.z)
		der = h.skate.etat if h.skate.sur else "pied"
		var dx = 8.0 - h.global_position.x
		if h.skate.sur: h.skate.cap = PI + clampf(dx * -0.06, -0.3, 0.3)
		elif t > 1.0: h.skate.monter(); h.skate.cap = PI; h.skate.vit = 12.0
	print("  descente ", snappedf(t, 0.1), " s, max ", int(vm * 3.6), " km/h, en l'air ", snappedf(air, 0.1), " s, chutes ", chutes, " z ", h.global_position.z, " chrono ", e.record)
	await att(1.0)
	v("descente jusqu'au belvédère", h.global_position.z < -1222)
	v("chrono terminé", e.phase == "fini" and e.record > 5.0)
	if h.skate.sur: h.skate.descendre()
	# chute dans le vide
	h.velocity = Vector3.ZERO; h.global_position = Vector3(-260, Envers.FOND - 60, -500); await att(4.0)
	v("relevé après une chute", absf(h.global_position.x) < 208 and h.global_position.y > Envers.FOND - 280)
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
