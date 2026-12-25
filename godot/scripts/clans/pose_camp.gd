class_name PoseCamp
extends Node3D
## Construire son camp : le bâtiment choisi se voit devant soi, vert s'il peut se poser là, rouge sinon (et l'écran dit pourquoi).
## Molette (RB) : changer de bâtiment. R (LB) : tourner. Clic (RT) : poser. Clic droit (LT) : enlever celui qu'on vise. E (Y) : finir.
## « planter » : la même chose avec la bannière du clan, pour choisir où va le camp.

static var en_cours: PoseCamp = null

var monde: Node
var clans: Clans
var planter := false
var genre := 0
var angle := 0.0
var refus := ""
var vise := -1                           # bâtiment visé, pour l'enlever
var _p := Vector3.ZERO
var _n: Node3D
var _mat: StandardMaterial3D
var _cadre: MeshInstance3D
var _t := 0.0


static func ouvrir(m: Node, banniere_: bool) -> void:
	if en_cours and is_instance_valid(en_cours):
		en_cours.fermer()
	var x := PoseCamp.new()
	x.monde = m
	x.clans = Reseau.clans
	x.planter = banniere_
	m.add_child(x)
	en_cours = x


static func noms() -> Array:
	return Clans.BATIS.keys()


func _ready() -> void:
	_mat = StandardMaterial3D.new()
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.cull_mode = BaseMaterial3D.CULL_BACK
	_cadre = MeshInstance3D.new()
	var b := BoxMesh.new()
	_cadre.mesh = b
	_cadre.material_override = _mat
	_cadre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_cadre)
	monde.combat.relacher()
	_montrer()


func fermer() -> void:
	if en_cours == self:
		en_cours = null
	queue_free()


func _exit_tree() -> void:
	if en_cours == self:
		en_cours = null


func nom() -> String:
	return noms()[genre]


func _montrer() -> void:
	if _n:
		_n.queue_free()
	if planter:
		_n = Camp.banniere(clans.mien, 9.0, false)
	elif Clans.BATIS[nom()].modele == "_etendard":
		_n = Camp.banniere(clans.mien, 4.2, false)
	elif Arbres.existe(Clans.BATIS[nom()].modele):
		_n = Arbres.seul(Clans.BATIS[nom()].modele)
	else:
		_n = (monde._scene(Clans.BATIS[nom()].modele) as PackedScene).instantiate()
		_n.scale = Vector3.ONE * float(Clans.BATIS[nom()].ech)
	add_child(_n)
	for mi: GeometryInstance3D in _n.find_children("*", "GeometryInstance3D", true, false):
		mi.material_override = _mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_t = 0.0


## Le sol au bout du regard, entre 5 et 26 mètres
func _viser() -> Vector3:
	var cam: Camera3D = get_viewport().get_camera_3d()
	var h: Vector3 = monde.heros.global_position
	var o := cam.global_position
	var d := -cam.global_basis.z
	var p := o
	for i in 60:
		p = o + d * (i + 1.0)
		if p.y < monde.gen.hauteur(p.x, p.z):
			break
	var e := (p - h).slide(Vector3.UP)
	var loin := clampf(e.length(), 5.0, 26.0)
	var dir := e.normalized() if e.length() > 0.5 else (d.slide(Vector3.UP)).normalized()
	var q := h + dir * loin
	return Vector3(q.x, monde.gen.hauteur(q.x, q.z), q.z)


func bati() -> Array:
	var c := clans.camp()
	return [nom(), snappedf(_p.x - c.p[0], 0.25), snappedf(_p.z - c.p[1], 0.25), snappedf(angle, 0.01)]


func _process(dt: float) -> void:
	var m := monde
	if m.en_bas or Arene.dedans or m.envers.occupe or m.libre or not clans.a_un_clan() or m.combat.pv <= 0.0 or (not planter and not clans.plante()):
		fermer()
		return
	visible = not m.ecran_ouvert()
	if not visible:
		return
	_p = _viser()
	if planter:
		_n.position = _p
	else:
		var c := clans.camp()
		var b := bati()
		var q := Vector2(c.p[0] + b[1], c.p[1] + b[2])
		_n.position = Vector3(q.x, m.gen.hauteur(q.x, q.y), q.y)
		_n.rotation.y = angle
	_t -= dt
	if _t <= 0.0:
		_t = 0.12
		if planter:
			refus = clans.refus_camp(Vector2(_p.x, _p.z), clans.mien.nom)
		else:
			refus = clans.refus_bati(clans.camp(), bati())
			_viser_bati()
	_mat.albedo_color = Color(0.35, 1.0, 0.5, 0.5) if refus == "" else Color(1.0, 0.25, 0.2, 0.5)
	_cadre.visible = vise >= 0 and not planter
	m.interface.invite = ""


## Le bâtiment sous le regard : on pourra l'enlever
func _viser_bati() -> void:
	vise = -1
	var c := clans.camp()
	var q := Vector2(_p.x - c.p[0], _p.z - c.p[1])
	for i in (c.batis as Array).size():
		var b: Array = c.batis[i]
		var e := clans.empreinte(b)
		if Geometry2D.is_point_in_polygon(q, Geometry2D.offset_polygon(e, 0.8)[0]):
			vise = i
			var r := clans.taille(b[0])
			(_cadre.mesh as BoxMesh).size = Vector3(r.size.x + 0.6, 3.0, r.size.y + 0.6)
			var o := Vector3(r.get_center().x, 0, r.get_center().y).rotated(Vector3.UP, b[3])
			_cadre.position = Vector3(c.p[0] + b[1], monde.gen.hauteur(c.p[0] + b[1], c.p[1] + b[2]) + 1.2, c.p[1] + b[2]) + o
			_cadre.rotation.y = b[3]
			return


func _input(e: InputEvent) -> void:
	if monde.ecran_ouvert() or Reseau.en_menu or not visible or not monde.heros.actif:
		return
	var pris := true
	if Touches.appui(e, "sort"):
		_poser()
	elif Touches.appui(e, "arme"):
		if vise >= 0 and not planter:
			clans.demander("enlever", [vise])
			Bruits.jouer(monde.heros, "choc", _cadre.global_position, 0.8)
			vise = -1
			_t = 0.0
	elif Touches.appui(e, "sort_suivant") and not planter:
		_changer(1)
	elif Touches.appui(e, "sort_precedent") and not planter:
		_changer(-1)
	elif Touches.appui(e, "parade"):
		angle = fposmod(angle + PI / 12.0 + PI, TAU) - PI
		_t = 0.0
	elif Touches.appui(e, "agir"):
		ThemeOnirique.son(get_tree().root, 480.0)
		fermer()
	elif not (Touches.relache(e, "sort") or Touches.relache(e, "arme") or Touches.relache(e, "parade")):
		pris = false
	if pris:
		get_viewport().set_input_as_handled()


func _changer(d: int) -> void:
	genre = posmod(genre + d, noms().size())
	ThemeOnirique.son(get_tree().root, 620.0)
	_montrer()


func _poser() -> void:
	if refus != "":
		ThemeOnirique.son(get_tree().root, 220.0, 0.14)
		return
	if planter:
		var neuf := not clans.plante()
		clans.demander("planter", [_p.x, _p.z])
		Bruits.jouer(monde.heros, "sonnette", _p, 0.8, 2.0)
		Vfx.gerbe(monde, _p + Vector3.UP, "magie", 50, 1.4, Blason.couleur(clans.mien.teinte))
		monde.interface.annoncer(clans.mien.nom, Blason.couleur(clans.mien.teinte), "LE CAMP EST PLANTÉ" if neuf else "LE CAMP A CHANGÉ DE PLACE")
		planter = false
		_montrer()
		if Reseau.invite():
			fermer()                             # le temps que l'hôte réponde
		return
	var b := bati()
	clans.demander("batir", b)
	Bruits.jouer(monde.heros, "choc", _n.global_position, 1.0)
	Vfx.gerbe(monde, _n.global_position + Vector3.UP * 0.4, "fumee", 14, 1.4)
	_t = 0.0


## Ce que l'écran affiche : [titre, sous-titre, commandes]
func lignes() -> Array:
	var tn := Touches.nom
	if planter:
		return ["OÙ PLANTER LE CAMP ?", refus if refus != "" else "ICI, C'EST POSSIBLE", "%s : PLANTER     %s : ANNULER" % [tn.call("sort"), tn.call("agir")]]
	var c := clans.camp()
	var f: Dictionary = Clans.BATIS[nom()]
	return ["%s   %d/%d" % [String(f.nom).to_upper(), (c.batis as Array).filter(func(x): return x[0] == nom()).size(), f.max], refus if refus != "" else String(f.aide).to_upper(),
		"%s : POSER   %s : TOURNER   %s : AUTRE BÂTIMENT   %s%s : FINIR" % [tn.call("sort"), tn.call("parade"), tn.call("sort_suivant"), "%s : ENLEVER   " % tn.call("arme") if vise >= 0 else "", tn.call("agir")],
		"%d BÂTIMENTS SUR %d" % [(c.batis as Array).size(), Clans.PLACES[clans.niveau() - 1]]]
