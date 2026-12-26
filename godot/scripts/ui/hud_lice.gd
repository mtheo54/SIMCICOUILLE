class_name HudLice
extends RefCounted
## L'affichage des combats entre joueurs (score, temps, qui est encore debout, vie des adversaires) et de la construction du camp.

const NOIR := Decoupe.NOIR
const BLANC := Decoupe.BLANC


static func dessiner(ci: Control, vp: Vector2, monde: Node, ech: float, pas: int) -> void:
	var d: Duel = Reseau.duel
	if not d.dans_la_lice() or not Arene.dedans is Lice or not d.cfg.has("equipes"):
		return
	_adversaires(ci, vp, d, ech)
	var c := [d.couleur_equipe(0), d.couleur_equipe(1)]
	var milieu := Vector2(vp.x * 0.5, 64)
	# le temps, entre les deux scores
	var temps := "" if d.etat != "combat" else "%d:%02d" % [int(maxf(d.t, 0.0)) / 60, int(maxf(d.t, 0.0)) % 60]
	if d.cfg.mode == "assaut":
		var w := 420.0
		ci.draw_colored_polygon(Decoupe.biais(milieu + Vector2(-w * 0.5 - 4, 14), w + 8, 24, 6), NOIR)
		ci.draw_colored_polygon(Decoupe.biais(milieu + Vector2(-w * 0.5, 18), maxf(w * d.drapeau, 1.0), 16, 5), c[1])
		Decoupe.etiquette(ci, milieu + Vector2(0, 2), "BANNIÈRE : %s     %s" % [d.nom_equipe(1), temps], 28, NOIR, BLANC, 0.5, 402, 0, c[1])
	else:
		Decoupe.etiquette(ci, milieu, "%d  :  %d" % [d.scores[0], d.scores[1]], 50, NOIR, BLANC, 0.5, 401, pas, c[0])
		if temps != "":
			Decoupe.etiquette(ci, milieu + Vector2(0, 38), temps, 24, BLANC, NOIR, 0.5, 403, 0)
	# les deux équipes, de part et d'autre
	for e in 2:
		var s := -1.0 if e == 0 else 1.0
		var x := milieu.x + s * (250.0 if d.cfg.mode == "assaut" else 120.0)
		Decoupe.etiquette(ci, Vector2(x, 54), d.nom_equipe(e), 25, NOIR, c[e], 1.0 if e == 0 else 0.0, 404 + e, 0, NOIR)
		var y := 78.0
		if d.cfg.mode == "duel":
			_vie(ci, Vector2(x - (190.0 if e == 0 else 0.0), y - 8), 190.0, d.part_de(d.cfg.equipes[e][0]) if not d.cfg.equipes[e].is_empty() else 0.0, c[e])
			continue
		for id in d.cfg.equipes[e]:
			var la: bool = bool(d.vies.get(id, false)) or d.etat != "combat"
			var n := d._nom(id).to_upper().left(14)
			Decoupe.etiquette(ci, Vector2(x, y + 10), n, 18, BLANC if la else Color(0.5, 0.5, 0.55), NOIR, 1.0 if e == 0 else 0.0, 410 + int(id % 7), 0)
			_vie(ci, Vector2(x - (130.0 if e == 0 else 0.0), y + 15), 130.0, d.part_de(id), c[e], 7.0)
			y += 34.0
	# grands mots
	var centre := Vector2(vp.x * 0.5, vp.y * 0.36)
	match d.etat:
		"entree":
			Decoupe.etiquette(ci, centre, "ON ATTEND LES AUTRES", 44, NOIR, BLANC, 0.5, 420, pas, c[0])
		"decompte":
			var f := fposmod(d.t, 1.0)
			ci.draw_set_transform(centre, -0.05, Vector2.ONE * (1.0 + pow(f, 3.0) * 0.7))
			Decoupe.etiquette(ci, Vector2.ZERO, str(clampi(ceili(d.t), 1, 3)), 150, NOIR, BLANC, 0.5, 421, pas, c[maxi(d.nous(), 0)])
			ci.draw_set_transform(Vector2.ZERO)
			Decoupe.etiquette(ci, centre + Vector2(0, 66), d.titre() if d.manche == 1 else "MANCHE %d" % d.manche, 32, BLANC, NOIR, 0.5, 422, 0)
			if d.cfg.mode == "assaut":
				Decoupe.etiquette(ci, centre + Vector2(0, 112), "ABATS LEUR BANNIÈRE" if d.nous() == 0 else "DÉFENDS TA BANNIÈRE", 34, NOIR, c[maxi(d.nous(), 0)], 0.5, 423, 0)
		"combat":
			if d.t > (Duel.ASSAUT if d.cfg.mode == "assaut" else Duel.MANCHE) - 0.9:
				Decoupe.etiquette(ci, centre, "COMBAT !", 110, NOIR, BLANC, 0.5, 424, pas, c[maxi(d.nous(), 0)])
			elif not bool(d.vies.get(Reseau.moi, true)):
				Decoupe.etiquette(ci, Vector2(vp.x * 0.5, vp.y * 0.7), "À TERRE : RETOUR DANS %d S" % ceili(maxf(d._revient, 0.0)) if d.cfg.mode == "assaut" else "À TERRE : TU REGARDES LA FIN DE LA MANCHE", 30, NOIR, BLANC, 0.5, 425, 0)
		"entre", "fin":
			var g := d.gagnant
			var mot := "ÉGALITÉ" if g < 0 else ("GAGNÉ" if g == d.nous() else "PERDU")
			if d.etat == "fin" and g >= 0:
				mot = "VICTOIRE" if g == d.nous() else "DÉFAITE"
			ci.draw_set_transform(centre, -0.05)
			Decoupe.etiquette(ci, Vector2.ZERO, mot, 130 if d.etat == "fin" else 90, NOIR, BLANC, 0.5, 426, pas, c[maxi(g, 0)])
			ci.draw_set_transform(Vector2.ZERO)
			var sous := "%d À %d" % [d.scores[0], d.scores[1]] if d.cfg.mode != "assaut" else ("LA BANNIÈRE EST TOMBÉE" if g == 0 else "LA BANNIÈRE A TENU")
			Decoupe.etiquette(ci, centre + Vector2(0, 62), sous, 36, BLANC, NOIR, 0.5, 427, 0)


static func _vie(ci: Control, p: Vector2, l: float, k: float, c: Color, h := 13.0) -> void:
	ci.draw_colored_polygon(Decoupe.biais(p - Vector2(3, 3), l + 6, h + 6, 4), NOIR)
	if k > 0.0:
		ci.draw_colored_polygon(Decoupe.biais(p, maxf(l * k, 2.0), h, 3), c)


static func _adversaires(ci: Control, vp: Vector2, d: Duel, ech: float) -> void:
	var cam := ci.get_viewport().get_camera_3d()
	if cam == null or d.etat != "combat":
		return
	var l := Arene.dedans as Lice
	for id in l.rivaux:
		var r = l.rivaux[id]
		if not is_instance_valid(r) or r.mort:
			continue
		var t: Vector3 = r.global_position + Vector3.UP * (2.75 if id else 10.0)
		if cam.is_position_behind(t):
			continue
		var p := cam.unproject_position(t) / ech
		if Rect2(Vector2.ZERO, vp).grow(80.0).has_point(p):
			_vie(ci, p + Vector2(-46, -4), 92.0, d.part_de(id), d.couleur_equipe(1 - maxi(d.nous(), 0)), 9.0)


## Construction du camp : ce qu'on pose, si c'est possible, et les commandes
static func pose(ci: Control, vp: Vector2, pas: int) -> void:
	var x := PoseCamp.en_cours
	if x == null or not is_instance_valid(x) or not x.visible:
		return
	var l := x.lignes()
	var ok := x.refus == ""
	var p := Vector2(vp.x * 0.5, vp.y * (0.66 if not x.ciel else 0.84))
	Decoupe.etiquette(ci, p, l[0], 42, NOIR, BLANC, 0.5, 430, pas, Blason.couleur(Reseau.clans.mien.teinte))
	Decoupe.etiquette(ci, p + Vector2(0, 38), l[1], 25, NOIR, Color(0.55, 1.0, 0.65) if ok else Color(1.0, 0.5, 0.42), 0.5, 431, 0)
	Decoupe.etiquette(ci, p + Vector2(0, 74), l[2], 21, BLANC, NOIR, 0.5, 432, 0)
	if l.size() > 3:
		Decoupe.etiquette(ci, Vector2(vp.x * 0.5, 150 if not x.ciel else 60), l[3], 26, NOIR, BLANC, 0.5, 433, 0)
	if l.size() > 4:
		Decoupe.etiquette(ci, p + Vector2(-430, 0), "< " + l[4][0], 24, BLANC, NOIR, 0.5, 434, 0)
		Decoupe.etiquette(ci, p + Vector2(430, 0), l[4][1] + " >", 24, BLANC, NOIR, 0.5, 435, 0)
