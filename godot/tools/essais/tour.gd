extends "base.gd"
# la caméra fait le tour du héros collé aux maisons : jamais à l'intérieur d'un mur. Compte les angles où elle s'y trouve
func scenario():
	h.fige = false; h.actif = true; Monstre.aveugle = true
	var es = h.get_world_3d().direct_space_state; var mal = 0; var tot = 0; var trav = 0
	for q in [[76, -46], [-24, -83], [11, 75], [0, 53], [-89, -32], [50, -8]]:
		h.global_position = Vector3(q[0], m.gen.hauteur(q[0], q[1]) + 0.2, q[1]); h.velocity = Vector3.ZERO; h.pitch_cam = -0.2; await att(0.4)
		for i in 24:
			h.yaw_cam = i * TAU / 24.0; await att(0.2); tot += 1
			var f = h.cam.get_camera_transform().origin; if h._travers: trav += 1
			# enfermée : on ne l'atteint ni d'en haut ni d'aucun côté
			var bouche = 0
			for d in [Vector3.UP * 40, Vector3(9, 0, 0), Vector3(-9, 0, 0), Vector3(0, 0, 9), Vector3(0, 0, -9)]:
				if not es.intersect_ray(PhysicsRayQueryParameters3D.create(f + d, f, 1, [h.get_rid()])).is_empty(): bouche += 1
			if bouche == 5: mal += 1; print("  dedans : ", q, " angle ", i, " travers ", h._travers, " bras ", snappedf(h.bras_cam.get_hit_length(), 0.01), " écart ", snappedf(h.cam.h_offset, 0.01), " héros ", h.global_position.snapped(Vector3.ONE * 0.1), " caméra ", f.snapped(Vector3.ONE * 0.1))
	print("OK   " if mal == 0 else "FAUX ", "caméra jamais dans un mur : %d fautes sur %d angles, %d vus à travers" % [mal, tot, trav])
