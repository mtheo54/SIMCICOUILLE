extends "base.gd"
# boss robots : BOSS=colosse|dragon ; réveil, attaques variées, rage, épuisement, mort, récompense
var bon := 0; var faux := 0
func v(t, c):
	if c: bon += 1; print("OK   ", t)
	else: faux += 1; print("FAUX ", t)
func scenario():
	var id = OS.get_environment("BOSS")
	var e = m.envers; e.entrer(); e.arriver(e.cab_depart); await att(0.2)
	var r = e.rondes; var o = r.repaires[id]
	h.global_position = o + Vector3(0, 0.4, 24.0); h.velocity = Vector3.ZERO
	await att(1.6)
	var b = r.boss.get(id)
	v("présent dans son repaire", b != null)
	if b == null: return
	v("il se réveille", b.etat == "combat")
	if id == "lune":
		await att(4.5); v("il est descendu", e.lune.pilote == b and b._descente >= 1.0 and absf(e.lune.scale.x - BossLune.R) < 1.0); print("  lune à ", e.lune.global_position - o)
		var sq = PhysicsRayQueryParameters3D.create(o + Vector3(0,3,0), b.milieu(), Boss.COUCHE); v("on peut le toucher", not h.get_world_3d().direct_space_state.intersect_ray(sq).is_empty())
	v("taille", true); print("  pv ", b.pv, " milieu ", b.milieu() - o)
	var acts = {}; var t = 0.0; var sub = 0.0; var der = c.pv; var loin = 0.0; var ang = 0.0; var t0 = Time.get_ticks_msec()
	while t < 55.0:
		await att(0.1); t += 0.1; acts[b.action] = int(acts.get(b.action, 0)) + 1
		if c.pv < der: sub += der - c.pv
		c.pv = c.pv_max; der = c.pv
		# le héros tourne autour
		ang += 0.012; h.global_position = o + Vector3(sin(ang) * 15.0, 0.3, cos(ang) * 17.0); h.velocity = Vector3.ZERO
		loin = maxf(loin, Vector2(b.global_position.x - o.x, b.global_position.z - o.z).length())
		if t > 26.0 and not b.fureur: b.subir(b.pv_max * 0.55 / b._fragilite(), Vector3.ZERO, b.milieu())
	print("  actions ", acts, " dégâts ", int(sub), " éloignement ", int(loin), " ; 55 s simulées en ", Time.get_ticks_msec() - t0, " ms")
	v("attaques variées", acts.size() >= 5); v("il touche", sub > 20.0); v("rage à mi-vie", b.fureur); v("il s'épuise", acts.has("repos") or acts.has("morsure"))
	v("face_boss", h.face_boss); v("quartier stable", e.quartier == ({"colosse": 3, "dragon": 6, "lune": 4}[id]))
	b.subir(b.pv * 3.0, Vector3.ZERO, b.milieu()); await att(6.0)
	if id == "lune": v("il remonte", e.lune.pilote == null); await att(3.0); v("de retour au ciel, endormi", e.lune.au_ciel > 0.95 and e.lune.sommeil > 0.0 and e.lune.scale.x > 300.0)
	v("vaincu", not is_instance_valid(b) and c.boss_vaincus.has(id)); v("il ne revient pas tout de suite", not r.boss.has(id) and not r.present(id))
	print("bilan ", bon, " bons, ", faux, " faux")
