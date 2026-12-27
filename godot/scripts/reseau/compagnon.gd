class_name Compagnon
extends Heros
## Le héros d'un autre joueur : même corps, mêmes animations que le nôtre, mais c'est sa partie qui le mène.
## Vingt fois par seconde il dit où il est et ce qu'il fait ; entre deux, on prolonge son mouvement.
## Ses sorts sont rejoués ici sans blesser personne : ses dégâts, c'est lui qui les compte et les envoie.

var id := 0
var nom := ""
var couleur := Color.WHITE
var niv := 1
var pv := 1.0                             # part de vie, 0 à 1
var ou := 0                               # sa zone
var magie: Magie
var _maniement: Maniement
var _monde: Node
var _ici := Vector3.ZERO
var _vit := Vector3.ZERO
var _age := 0.0
var _recu := false
var _planche_la := false
var familier: Familier
var _lueur: MeshInstance3D
var _halo: OmniLight3D
var _etiquette: Label3D


func installer(i: int, f: Dictionary, m: Node) -> void:
	id = i
	_monde = m
	name = "Compagnon%d" % i
	classe = f.classe
	var muette := Camera3D.new()
	add_child(muette)
	preparer(null, muette)
	actif = false
	collision_layer = 0
	collision_mask = 0
	set_process_unhandled_input(false)
	bras_cam.set_physics_process_internal(false)
	grappin.set_process(false)
	grappin.set_physics_process(false)
	couleur = Reseau.COULEURS[int(f.teinte) % Reseau.PLACES]
	_etiquette = Label3D.new()
	_etiquette.font = ThemeOnirique.gras()
	_etiquette.font_size = 64
	_etiquette.pixel_size = 0.0055
	_etiquette.outline_size = 16
	_etiquette.modulate = couleur
	_etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_etiquette.no_depth_test = true
	_etiquette.position = Vector3(0, 2.45, 0)
	add_child(_etiquette)
	var s := Sorts.new()
	add_child(s)
	s.top_level = true
	s.fantome = true
	magie = Magie.new()
	add_child(magie)
	magie.top_level = true
	var e := Lointain.new()
	e.vrai = m.ecran
	add_child(e)
	s.arene = e
	s.lanceur = self
	magie.sorts = s
	magie.arene = e
	magie.lanceur = self
	_maniement = Maniement.new()
	add_child(_maniement)
	_maniement.preparer(self, s, magie)
	# la lueur du sort qu'il prépare
	_lueur = MeshInstance3D.new()
	var b := SphereMesh.new()
	b.radius = 0.5
	b.height = 1.0
	_lueur.mesh = b
	_lueur.top_level = true
	_lueur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lueur.visible = false
	add_child(_lueur)
	_halo = OmniLight3D.new()
	_halo.omni_range = 7.0
	_lueur.add_child(_halo)
	familier = Familier.new()
	add_child(familier)
	familier.suivre(self)
	visible = false


func fiche(f: Dictionary) -> void:
	nom = f.nom
	niv = f.niveau
	ou = f.zone
	var c := Clans.sur(f.get("clan", {}))
	_etiquette.text = nom if c.nom == "" else "%s\n%s" % [nom, c.nom]
	var t := String(f.get("tenue", "defaut")).validate_filename()
	if classe != f.classe or _skin_nom != t:
		_skin_nom = t
		changer_classe(f.classe)
	var a := Reseau.arme_sure(f.get("arme", []))
	if a.size() == 4:
		armer(a[0], a[1], a[2], a[3])
	if ou != Reseau.ma_zone:
		_recu = false                         # il réapparaîtra d'un coup, là où il sera
	dessous = ou == 1


# ---------------------------------------------------------------- ce qu'il envoie, ce qu'on reçoit

static func emballer(h: Heros, c: Combat) -> Array:
	var f := int(h.au_sol) | int(h.glisse) << 1 | int(h.reacteur) << 2 | int(h.nage) << 3 | int(h.pique) << 4 | int(h.skate.sur) << 5 | int(h._dash_t > 0.0) << 6 | int(h.loup_garou_t > 0.0) << 7
	var d := [h.global_position, Vector3.ZERO if h.fige else h.velocity, h._cap, h._vitesse_plate, f, h._anim, h.grav.y, c.pv / maxf(c.pv_max, 1.0), h._geste_u, h._geste_charge]
	if h.skate.sur:
		var k := h.skate
		d.append([k.cap, k.etat, k.vrille, k._penche, k.vit, k._fig, k._fig_t, k._n, k._plie, k._chute_t, k.switch, k._air_t, k._barre_nom, k._wheelie_t, k._turbo_t])
	return d


func recevoir(d: Array) -> void:
	if d.size() < 10:
		return
	_ici = d[0]
	_vit = d[1]
	velocity = d[1]
	_cap = d[2]
	_vitesse_plate = d[3]
	var f: int = d[4]
	var sol := f & 1 != 0
	if sol and not au_sol and velocity.y < 1.0:
		_atterri = 0.6
	au_sol = sol
	glisse = f & 2 != 0
	if reacteur != (f & 4 != 0):
		reacteur = not reacteur
		for x in _flammes:
			x.emitting = reacteur
	nage = f & 8 != 0
	pique = f & 16 != 0
	_dash_t = 0.1 if f & 64 else 0.0
	if d[5] != _anim and d[5] != "salto":
		_anim_en(d[5])
	if (d[6] as Vector3).angle_to(grav.y) > 0.002:
		gravite_nette(d[6])
	pv = d[7]
	if _geste != "" and not _geste_lache:
		geste_progres(d[8], d[9])
	if (f & 128 != 0) != (loup_garou_t > 0.0):      # la bête de FURRY : elle dure autant que chez lui
		if f & 128:
			activer_loup_garou(1.0)
		else:
			_fin_loup_garou()
	skate.sur = f & 32 != 0
	if skate.sur:
		skate._equiper_vehicule(classe)       # sa planche à lui, pas la planche ordinaire
	if d.size() > 10 and (d[10] as Array).size() == 15:
		var k: Array = d[10]
		skate.cap = k[0]
		skate.etat = k[1]
		skate.vrille = k[2]
		skate._penche = k[3]
		skate.vit = k[4]
		skate._fig = k[5]
		skate._fig_t = k[6]
		skate._n = k[7]
		skate._plie = k[8]
		skate._chute_t = k[9]
		skate.switch = k[10]
		skate._air_t = k[11]
		skate._barre_nom = k[12]
		skate._wheelie_t = k[13]
		skate._turbo_t = k[14]
	elif not skate.sur:
		skate.visible = false
	if not _recu or global_position.distance_to(_ici) > 12.0:
		_recu = true
		global_position = _ici
		sans_lissage()
	_age = 0.0


func _physics_process(dt: float) -> void:
	visible = _recu and ou == Reseau.ma_zone and ou >= 0
	_lueur.visible = visible and _geste != "" and not _geste_lache
	if not visible:
		return
	var cam := get_viewport().get_camera_3d()
	_etiquette.visible = cam != null and cam.global_position.distance_to(_etiquette.global_position) > 3.5      # sinon elle barre l'écran
	_age += dt
	_t += dt
	_anim_t += dt
	_regard_t = maxf(_regard_t - dt, 0.0)
	var v := grav * _vit if _age < 0.4 else Vector3.ZERO
	global_position += v * dt
	global_position += (_ici + v * minf(_age, 0.4) - global_position) * (1.0 - exp(-dt * 12.0))
	if skate.sur:
		skate._t += dt
		skate._fig_t += dt
	else:
		modele.position = Vector3(0, 0.07, 0)
		if _planche_la:
			modele.basis = Basis(Vector3.UP, _cap)
	_planche_la = skate.sur
	_atterri = move_toward(_atterri, 0.0, dt * 2.5)
	_animer(dt, Vector3.ZERO)
	if _lueur.visible:
		var t := (0.1 + 0.035 * _geste_rang) * _geste_u * (1.0 + 0.55 * sqrt(_geste_charge))
		_lueur.global_position = main() + Vector3.UP * t * 0.5
		_lueur.scale = Vector3.ONE * maxf(t, 0.02)
		_halo.light_energy = _geste_u * (1.0 + _geste_rang * 0.35)


# ---------------------------------------------------------------- ses gestes

func acte_incanter(g: String, rang: int, c: Color, duree: float) -> void:
	incanter(g, rang)
	_lueur.material_override = Vfx.mat_lumiere(c, 1.0)
	_halo.light_color = c
	if rang >= 4:
		Bruits.jouer(self, "incante", global_position, 1.1 / maxf(duree, 0.6))
		magie.cercle_runes(global_position, 1.0 + rang * 0.28, c, duree + 0.3)


func acte_talent(c: Color) -> void:
	Vfx.onde(magie, global_position + Vector3.UP * 0.2, c, 3.0, 0.35)
	magie.cercle_runes(global_position, 1.5, c, 0.8)


func acte_maitre(id_: String, point: Vector3) -> void:
	if not visible or not Maitres.LISTE.has(id_):
		return
	regarder(point)
	art("m_" + id_, float(Maitres.LISTE[id_][2]), "lame")
	var c_: Color = Specialites.LISTE[id_].couleur
	magie.cercle_runes(global_position, 2.4, c_, 1.6)
	magie.faisceau(point + Vector3.UP * 14.0, point, 0.4, c_, 0.6)


func acte_rate() -> void:
	lacher_sort(true)


func acte_sort(r: Dictionary, depart: Vector3, point: Vector3) -> void:
	if not visible or not r.has("forme") or not r.has("m"):
		return
	regarder(point)
	lacher_sort()
	Bruits.jouer(self, "tir", depart, 1.35 - 0.08 * int(r.niveau), 0.5 * int(r.niveau))
	magie.lancer(r, depart, point, null)


func acte_coup(i: int, duree: float, point: Vector3) -> void:
	regarder(point)
	coup(clampi(i, -1, 2), duree)
	Bruits.jouer(self, "lame", global_position + Vector3.UP, 0.75 if i == 2 else 1.0)


func acte_tirer(point: Vector3) -> void:
	regarder(point)
	coup(-1, 0.3)
	if visible and arme_genre == "tir":
		_maniement._balle(_fiche_vide(), 0.0, point, 0.011)
	else:
		magie.faisceau(bout_arme(), point, 0.04, arme_couleur, 0.15)


## Une fiche d'arme sans aucun effet sur les autres : elle ne sert qu'à montrer
func _fiche_vide() -> Dictionary:
	var f := Armes.compiler(arme_cle[0], {Armes.CENTRE: arme_cle[2]})
	f.forme = arme_cle[1]
	f.legende = arme_cle[3]
	return f


func acte_art(a: Array, point: Vector3) -> void:
	if not visible or a.size() != 7 or not Armes.FAMILLES.has(a[0]) or not Armes.COEURS.has(a[2]) or not Armes.ARTS.has(a[4]):
		return
	armer(a[0], clampi(a[1], 0, 4), a[2], a[3])
	var f := _fiche_vide()
	f.art = a[4]
	f.zone = clampf(a[5], 0.5, 4.0)
	f.nombre = clampi(a[6], 0, 6)
	_maniement.technique(f, 0.0, point)


func acte_salto(duree: float, tours: float) -> void:
	_salto_t = 0.0
	_salto_duree = clampf(duree, 0.1, 2.0)
	_salto_tours = tours
	_anim_en("salto")


# ---------------------------------------------------------------- ici, rien ne le touche : c'est chez lui que ça se passe

func _unhandled_input(_e: InputEvent) -> void:
	pass


func subir(_degats: float, _impulsion: Vector3, _propre := false) -> void:
	pass


func attirer(_v: Vector3) -> void:
	pass


func soigner(_v: float) -> void:
	pass


func cinematique(_a: float, _d: float) -> void:
	pass


func secouer(_f: float) -> void:
	pass


func reapparaitre() -> void:
	pass


func _bruit(nom_son: String, hauteur := 1.0, volume := 0.0) -> void:
	if _monde and visible:
		Bruits.jouer(self, nom_son, global_position, hauteur, volume - 4.0)


## Les effets d'écran de ses sorts : on sent trembler le sol, le reste (éclairs blancs, arrêts sur image, nuit) reste chez lui
class Lointain extends Node3D:
	var vrai: EffetsEcran
	var hud = null

	func secousse(a: float, pos := Vector3.INF) -> void:
		if is_instance_valid(vrai) and pos != Vector3.INF:
			vrai.secousse(a * 0.6, pos)

	func impact(_a = null, _b = null, _c = null) -> void: pass
	func hitstop(_a = null) -> void: pass
	func flash_ecran(_a = null) -> void: pass
	func assombrir(_a = null, _b = null, _c = null) -> void: pass
	func teinte(_a = null, _b = null) -> void: pass
	func message(_a = null, _b = null) -> void: pass
	func ralentir(_a = null) -> void: pass
	func bombe_explosee(_a = null, _b = null, _c = null, _d = null) -> void: pass
