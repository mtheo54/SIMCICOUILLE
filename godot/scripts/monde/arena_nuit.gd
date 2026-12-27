class_name ArenaNuit
extends Arene
## Derrière l'image. Monsieur Soleil est couché, on a gagné, le village fait la fête (Illusion)… et tout se déchire : il n'y avait
## qu'une image. Voici où se livre le vrai dernier combat, contre celle qui tenait les fils (BossNuit).
## Six mondes (MondeNuit), chacun dessiné à sa façon ; on passe de l'un à l'autre en déchirant l'écran (Dechirure).

const VITE := 0.5                        # secondes que met l'image à tomber, en plein combat

var mondes := {}
var ici: MondeNuit
var _so_: DirectionalLight3D
var _style: ShaderMaterial
var _rect: ColorRect
var _paup: Array[ColorRect] = []
var _paup_t := 9.0
var _passage := false
var _image: Dechirure
var _marionnette: Acteur                 # Monsieur Soleil, au bout de ses fils
var _fils: Array[MeshInstance3D] = []
var _tenu := 0.0                         # 1 : suspendu ; 0 : on a coupé
var _t := 0.0
var _connus := {}


func centre() -> Vector3:
	return Vector3(-9000, 2600, 0)


func sol(x: float, z: float) -> float:
	return sol_.sol(x, z, heros.global_position.y + 3.0 if heros else INF) if sol_ else centre().y


func depart() -> Vector3:
	return centre() + Vector3(0, 0.3, 15.5)      # sur la couronne du milieu : le bord, lui, s’en va par morceaux


func _recul() -> float:
	return 5.4


func grappin_prete() -> bool:
	return true


func _batir() -> void:
	Alerte.etage = 9.0
	for n in MondeNuit.NOMS:
		var m := MondeNuit.new().batir(n, self)
		mondes[n] = m
		Qualite.appliquer(get_viewport(), m.env, monde._soleil, monde.cam)
	reve = EffetReve.new()
	add_child(reve)
	var cl := CanvasLayer.new()
	cl.layer = 3                           # tout au fond : ni les effets du combat ni l'interface ne sont redessinés
	add_child(cl)
	var bb := BackBufferCopy.new()
	bb.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	cl.add_child(bb)
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style = ShaderMaterial.new()
	_style.shader = load("res://shaders/monde_style.gdshader")
	_rect.material = _style
	cl.add_child(_rect)
	var cl2 := CanvasLayer.new()
	cl2.layer = 4
	add_child(cl2)
	for i in 2:
		var r := ColorRect.new()
		r.color = Color.BLACK
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.visible = false
		cl2.add_child(r)
		_paup.append(r)
	_montrer("fin")


func _eclairer(so: DirectionalLight3D) -> void:
	_so_ = so
	so.directional_shadow_max_distance = 90.0
	if ici:
		_montrer(ici.nom)


## Tout de suite, sans rien déchirer
func _montrer(n: String) -> void:
	for x in mondes:
		if x != n and (mondes[x] as MondeNuit).visible:
			(mondes[x] as MondeNuit).allumer(false)
	ici = mondes[n]
	ici.allumer(true)
	sol_ = ici.sol
	rayon = ici.rayon
	env = ici.env
	monde._we.environment = env
	monde.ecran.changer_ambiance(env)
	heros.pesanteur = ici.pesanteur
	_style.set_shader_parameter("genre", ici.style)
	_style.set_shader_parameter("force", ici.force)
	_rect.visible = ici.style > 0
	if _so_:
		_so_.rotation = ici.lum[0]
		_so_.light_color = ici.lum[1]
		_so_.light_energy = ici.lum[2]
		_so_.shadow_enabled = n != "blanc"
	if is_instance_valid(boss) and boss is BossNuit:
		(boss as BossNuit).encrer(n == "blanc")


## Au milieu du combat : l'image se déchire, on est ailleurs
func aller(n: String) -> void:
	if _passage or _fermee or (ici and ici.nom == n):
		return
	_passage = true
	var d := await Dechirure.figer(monde, 3)
	_passage = false
	if not is_inside_tree() or _fermee:
		if is_instance_valid(d):
			d.queue_free()
		return
	_montrer(n)
	_sous_les_pieds()
	Bruits.jouer(heros, "crisse", heros.global_position, 0.7, 6.0)
	Bruits.jouer(heros, "boum", heros.global_position, 0.5, 4.0)
	monde.ecran.secousse(0.4)
	reve.bascule(0.4)
	if d:
		d.ceder(VITE)
	if not _connus.has(n) and etat == "combat":
		_connus[n] = true
		monde.interface.annoncer(MondeNuit.LIEUX[n], Color(0.9, 0.93, 1.0), "UN AUTRE MONDE")


## Le sol n'est pas au même endroit partout : on ne tombe pas à cause d'elle
func _sous_les_pieds() -> void:
	var h := heros.global_position
	var y := sol_.sol(h.x, h.z, h.y + 4.0)
	if y < centre().y - 20.0:
		var m := sol_.proche(h)
		if m:
			var c := m.n.global_position
			heros.global_position = Vector3(c.x, maxf(h.y, c.y + 0.6), c.z)
	elif h.y < y:
		heros.global_position.y = y + 0.3


## Un endroit solide, à peu près à cette distance de p
func abri(p: Vector3, loin: float) -> Vector3:
	var mieux := centre()
	var d := INF
	for k in 24:
		var a := k * TAU / 24.0 + randf() * 0.2
		var q := p + Vector3(cos(a), 0, sin(a)) * loin
		if (q - centre()).slide(Vector3.UP).length() > 25.0:
			continue
		q.y = sol_.sol(q.x, q.z, INF)
		var e := randf() + (0.0 if q.y > centre().y - 3.0 else 100.0)
		if e < d:
			d = e
			mieux = q
	return mieux


func paupieres() -> void:
	_paup_t = 0.0


## La bande où est passée la gomme : le dessin, là, n'existe plus
func effacer(p: Vector3, d: Vector3, delai: float) -> void:
	if ici.nom in ["blanc", "cretace"]:
		return
	var reste := sol_.solides().size()
	for m: Morceaux.Morceau in sol_.solides():
		var e := (m.n.global_position - p).slide(Vector3.UP)
		if reste > 8 and e.slide(d).length() < m.r * 0.5 and (m.n.get_meta("base") as Vector3).length() > 1.0:
			sol_.effondrer(m, delai, 4.0)
			reste -= 1


func objet(n: String) -> Node3D:
	return ici._modele(n)


func cacher_rex(t: float) -> void:
	var m: MondeNuit = mondes.cretace
	if m.has_meta("rex"):
		var r := m.get_meta("rex") as Node3D
		r.visible = false
		get_tree().create_timer(t).timeout.connect(func() -> void:
			if is_instance_valid(r):
				r.visible = true)


func _repecher(h: Vector3) -> void:
	chutes += 1
	var m := sol_.proche(h)
	_ramener((m.n.global_position if m else centre()) + Vector3.UP * 1.2)


## Elle est tombée ! Des confettis, une fanfare, un beau dessin. Elle y met du sien.
func fausse_victoire() -> void:
	monde.ecran.hitstop(0.25)
	Bruits.jouer(monde.heros, "victoire", monde.heros.global_position, 1.0, 2.0)
	monde.interface.annoncer("BOSS VAINCU", Color(1.0, 0.8, 0.3), "LA NUIT BLANCHE")
	Bruits.jouer(heros, "niveau", heros.global_position, 1.0, 6.0)
	Illusion.confettis(self, heros, 4.4)
	if ici.nom != "dessin":
		aller("dessin")


func _creer_boss() -> Boss:
	if ici == null or ici.nom != "fin":
		_montrer("fin")
	_connus["fin"] = true
	return BossNuit.new()


## Tombé : on reprend à la partie où l'on était. En Cauchemar, on recommence tout.
func _phase() -> int:
	return maxi((boss as BossNuit).nuit - 1, 0)


func _reprendre(n: int) -> void:
	if n > 0:
		(boss as BossNuit).reprendre_a(n + 1)


func _vivre(dt: float) -> void:
	_t += dt
	_style.set_shader_parameter("t", _t)
	if ici.style == 6:
		var c := get_viewport().get_camera_3d()
		if c:
			var p := heros.global_position + Vector3.UP
			var v := get_viewport().get_visible_rect().size
			_style.set_shader_parameter("heros", c.unproject_position(p) / v if not c.is_position_behind(p) else Vector2(-1, -1))
	_paup_t += dt
	var x := clampf(minf(_paup_t / 0.07, (0.26 - _paup_t) / 0.08), 0.0, 1.0)
	var vp := get_viewport().get_visible_rect().size
	for i in 2:
		_paup[i].visible = x > 0.0
		_paup[i].size = Vector2(vp.x, vp.y * 0.5 * x + 1.0)
		_paup[i].position = Vector2(0, 0 if i == 0 else vp.y - _paup[i].size.y)
	if is_instance_valid(boss) and etat == "combat":
		(mondes.cretace as MondeNuit).meteore(clampf(1.0 - boss.pv / boss.pv_max, 0.0, 1.0))
	_tirer_les_fils(dt)


# ---------------------------------------------------------------- l'entrée

## Rien ne s'éteint : c'est l'image du monde où l'on était qui reste à l'écran pendant que tout se bâtit derrière
func _couvrir() -> void:
	if Partie.galerie or monde.envers.voile.k > 0.01 and monde.envers.voile.k < 1.99:
		await super()
		return
	_image = await Dechirure.figer(monde, 5, true)


func _decouvrir() -> void:
	for n in MondeNuit.NOMS:                  # chacun passe une fois à l'écran, sous l'image : rien ne saccadera ensuite
		_montrer(n)
		await get_tree().process_frame
	_montrer("fin")
	if _image == null:
		super()


func _presenter() -> void:
	var b := boss as BossNuit
	b._cap = 0.0
	b._dir = Vector3(0, 0, 1)
	b.corps.visible = false
	var im := _image
	_image = null
	var photo := [im]                         # elle s'efface toute seule une fois déchirée
	var vu: bool = monde.trame.vus.has("nuit")
	if not vu:
		_pendre_soleil()
	await Entree.jouer(monde, "nuit", "DERRIÈRE", global_transform, [
		[Vector3(9, 5.0, 33), Vector3(3, 11.0, 47), Vector3(0, 15, -30), _ceder.bind(im)],
		[Vector3(5.5, 2.6, 6.5), Vector3(4.2, 3.4, 5.0), Vector3(0, 5.0, -2.0)],
		[Vector3(-2.2, 5.6, 4.6), Vector3(-1.6, 5.8, 3.4), Vector3(0, 6.3, -2.0)],
		[Vector3(7, 1.6, 9.5), Vector3(6, 1.4, 8.5), Vector3(0, 2.6, -2.0), _couper, 0.4],
		[Vector3(2.4, 1.2, 2.6), Vector3(1.7, 1.5, 1.4), Vector3(0, 1.9, -9.0), func() -> void:
			if is_instance_valid(_marionnette):      # il dort un peu plus loin : elle, on la voit
				_marionnette.position = Vector3(-5.5, 0, -6.0)
			if is_instance_valid(b):
				b.global_position = centre() + Vector3(0, 0, -9.0)
				b._y_su = false
				b.reparaitre(centre() + Vector3(0, 0, -9.0))
				b._dir = Vector3(0, 0, 1)
				b._cap = 0.0],
		[Vector3(-1.1, 2.4, -4.2), Vector3(-0.8, 2.6, -5.0), Vector3(0, 2.75, -9.0)],
		[Vector3(0, 2.0, 4.5), Vector3(0, 6.5, 13.0), Vector3(0, 4.0, -9.0), func() -> void:
			if is_instance_valid(photo[0]):
				_ceder(photo[0])
			if is_instance_valid(b):
				if b._absent or not b.corps.visible:
					b.corps.visible = true
				b.corps.art("titan", 1.8, "lame")
			reve.bascule(0.7)
			monde.ecran.secousse(1.0)
			Bruits.jouer(heros, "hurle", centre(), 0.35, 9.0), 1.4]],
		["Il n'y avait pas de fête. Il n'y avait pas de village. Il n'y avait qu'une image, et tu étais devant.",
		"Monsieur Soleil n'a jamais refusé de dormir. Quelqu'un le tenait debout.",
		"« Excusez-moi… Je vous avais bien dit que ce n'était pas moi. »",
		"« Dormez, maintenant. Je n'ai plus besoin de vous. »",
		"« Et toi. Tu crois encore que tu as gardé les yeux ouverts ? »",
		"« Depuis le premier jour, tu ne vois que ce que je te montre. »"])
	if is_instance_valid(b):
		b.corps.visible = true
		b._absent = false


func _ceder(im: Dechirure) -> void:
	if is_instance_valid(im):
		im.ceder(1.5)
		monde.ecran.secousse(1.0)
		Bruits.jouer(heros, "crisse", heros.global_position, 0.45, 9.0)
		Bruits.jouer(heros, "boum", heros.global_position, 0.35, 9.0)


## Monsieur Soleil, les bras en l'air, au bout de six fils blancs qui montent jusqu'à l'œil
func _pendre_soleil() -> void:
	_marionnette = Acteur.new()
	add_child(_marionnette)
	_marionnette.installer("samourai")
	_marionnette.scale = Vector3.ONE * 2.5
	BossSoleil._vetir(_marionnette)
	_marionnette.position = Vector3(0, 2.0, -2.0)
	_tenu = 1.0
	var m := Vfx.mat_lumiere(Color(1.0, 1.0, 1.0), 0.9)
	for i in 6:
		var f := MeshInstance3D.new()
		f.mesh = Reveil._tube(0.018, 1.0, -1.0, 5)
		f.material_override = m
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(f)
		_fils.append(f)


func _tirer_les_fils(dt: float) -> void:
	if not is_instance_valid(_marionnette):
		return
	var a := _marionnette
	if _tenu > 0.5:
		a.position.y = 2.0 + sin(_t * 0.9) * 0.14
		a.vivre(dt, Vector3.ZERO, sin(_t * 0.4) * 0.12, false)
	else:
		a.position.y = maxf(a.position.y - dt * 9.0, 0.0)
		a._anim_t = minf(a._anim_t, 0.9)
		a.vivre(dt, Vector3.ZERO, 0.0, true)
	for i in _fils.size():
		var bas := a.global_position + Vector3([-1.7, 1.7, -0.9, 0.9, -0.5, 0.5][i], [3.4, 3.4, 5.0, 5.0, 2.0, 2.0][i], 0)
		var haut := centre() + Vector3((i - 2.5) * 1.5, 62.0, -70.0)
		if _tenu <= 0.5:
			bas = bas.lerp(haut, clampf(1.0 - _tenu * 2.0, 0.0, 1.0))
		var e := haut - bas
		if e.length() < 1.0:
			_fils[i].visible = false
			continue
		_fils[i].global_transform = Transform3D(Basis(Quaternion(Vector3.UP, e.normalized())).scaled_local(Vector3(1, e.length(), 1)), (bas + haut) * 0.5)


func _couper() -> void:
	_tenu = 0.5
	create_tween().tween_property(self, "_tenu", 0.0, 0.5)
	if is_instance_valid(_marionnette):
		_marionnette._tapis_t = 9.0
		_marionnette._anim_en("tapis")
	Bruits.jouer(heros, "lame", centre(), 1.3, 7.0)
	get_tree().create_timer(0.5).timeout.connect(func() -> void:
		if is_instance_valid(self) and is_inside_tree():
			monde.ecran.secousse(0.6)
			Bruits.jouer(heros, "choc", centre(), 0.6, 6.0))


func _physics_process(dt: float) -> void:
	super(dt)
	if etat == "combat" and is_instance_valid(_marionnette):      # la terre l'a pris : il dort pour de bon
		_marionnette.queue_free()
		for f in _fils:
			f.queue_free()
		_fils.clear()


# ---------------------------------------------------------------- la fin

## Elle ferme les yeux. Et le jour se lève, en bas.
func _finir() -> void:
	_montrer("blanc")
	var elle := Acteur.new()
	add_child(elle)
	elle.installer(heros.classe)
	elle.scale = Vector3.ONE * 1.25
	for t in elle._tenues:
		if t:
			(t as Node3D).visible = false
	elle.teindre({"*": Color(0.86, 0.9, 1.0, 0.86), "noir": Color(1.0, 0.1, 0.05, 0.3), "blanc": Color(0.05, 0.05, 0.1)}, 0.014)
	elle.position = Vector3(0, 0, -30)
	elle.vivre(0.1, Vector3.ZERO, 0.0, true)
	var vit := func() -> void:
		if is_instance_valid(elle):
			elle.vivre(get_process_delta_time(), Vector3.ZERO, 0.0, true)
	get_tree().process_frame.connect(vit)
	await monde.trame.scene("PLUS RIEN", global_transform, [
		[Vector3(5, 2.2, -20), Vector3(3.6, 2.0, -23), Vector3(0, 1.3, -30)],
		[Vector3(-1.6, 2.1, -26.6), Vector3(-1.1, 2.1, -27.4), Vector3(0, 1.95, -30)],
		[Vector3(0.9, 2.3, -26.8), Vector3(0.5, 2.2, -27.8), Vector3(0, 1.95, -30)],
		[Vector3(0, 2.4, -22), Vector3(0, 9.0, -8), Vector3(0, 1.0, -36), paupieres]],
		["« … C'était la dernière. Je n'ai plus d'images. »",
		"« Quand on ferme les yeux… il y a quelqu'un, pour regarder à notre place ? »",
		"« Alors ça va. »",
		"Elle a fermé les yeux. C'était la première fois."])
	get_tree().process_frame.disconnect(vit)
	if is_inside_tree():
		await Matin.lever(monde, self)
