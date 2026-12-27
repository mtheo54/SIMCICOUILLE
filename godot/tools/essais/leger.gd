extends "base.gd"
# Ce qui a été allégé sans changer l'image : l'interface en morceaux, les objets soudés, les habitants dans le dos
var bons := 0; var faux := 0
func v(n: String, x: bool): print("OK   " if x else "FAUX ", n); bons += int(x); faux += int(not x)
func scenario():
	var i: HudMonde = m.interface; var co := {}; for x in i._copies: co[x.morceau] = x
	h.actif = false; await att(1.0)
	v("cinq morceaux d'interface", co.size() == 5 and co.values().all(func(x): return x.is_visible_in_tree()))
	var s0 := {}; for k in co: s0[k] = i._signature(k)
	var change := func(k: String) -> bool: var n := i._signature(k); var r: bool = n != s0[k]; s0[k] = n; return r
	v("rien ne bouge : la boussole ne se redessine pas", not change.call("boussole"))
	h.yaw_cam += 0.02; v("la caméra tourne : la boussole suit", change.call("boussole")); h.yaw_cam -= 0.02
	change.call("etat"); c.pv = c.pv_max * 0.5; v("un coup reçu : la vie suit", change.call("etat")); c.mana = 3.0; v("le mana suit", change.call("etat"))
	h.dash_charges = 0; v("les élans suivent", change.call("etat")); c.xp[0] += 5.0; v("l'expérience suit", change.call("etat")); c.surcharge = 50.0; v("la surcharge suit", change.call("etat")); c.surcharge = 0.0
	change.call("sorts"); c.reposer(String(c.recettes[2].nom), 5.0); v("la recharge d'un sort suit", change.call("sorts")); c.repos[String(c.recettes[2].nom)][0] = 4.9; v("et descend", change.call("sorts"))
	c.choisir(3); v("le sort choisi suit", change.call("sorts")); c.parade = true; v("PARER s'allume", change.call("sorts")); c.parade = false
	c.maitres.fougue = 0.4; v("la fougue suit", change.call("sorts")); c.mana = 0.0; change.call("sorts"); c.mana = c.mana_max; v("un sort redevient payable", change.call("sorts"))
	change.call("radar"); h.global_position.x += 3.0; v("le radar suit le héros", change.call("radar"))
	change.call("titres"); m.quetes.suivi = -1 if m.quetes.suivi >= 0 else 0; var q := i._signature("titres"); v("la quête suivie suit", q != s0.titres)
	var n: Node3D = m.poser("pilier_ruine", Vector3(900, 50, 900)); var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	v("un pilier : une seule pièce, son contour à part et sans ombre", mi.mesh.get_surface_count() == 1 and mi.get_child_count() == 1 and mi.get_child(0).cast_shadow == 0)
	v("et on s'y cogne toujours", not n.find_children("*", "CollisionShape3D", true, false).is_empty())
	Qualite.niveau = 0; m.appliquer_qualite(); var b0: float = mi.get_child(0).visibility_range_end; Qualite.niveau = 3; m.appliquer_qualite(); v("la portée du contour suit la qualité", mi.get_child(0).visibility_range_end > b0)
	n.queue_free(); print("== %d bons, %d faux" % [bons, faux]); print("bilan %d bons, %d faux" % [bons, faux])
