class_name Cite
extends Node3D
## La ville du dessous : une vraie ville où l'on va où l'on veut, entièrement en descente vers -Z.
## Un quadrillage de rues : 7 avenues qui plongent, 20 rues à plat qui les croisent (comme une ville bâtie sur une colline),
## 6 × 19 îlots, chacun coupé en deux lots en terrasse, l'un de plain-pied avec la rue du haut, l'autre avec celle du bas.
## On circule sur les trottoirs, les toits, les coursives, dans les parkings et les ruelles. Repère : l'origine est au départ, y = 0.

const RANGS := 19
const PAS := 64.0
const RUE := 16.0                        # largeur d'une rue en travers, trottoirs compris
const ILOT := 48.0
const CHUTES := [10.0, 13.0, 9.0, 15.0, 11.0, 12.0, 9.0, 14.0, 12.0, 10.0, 15.0, 9.0, 12.0, 13.0, 9.0, 14.0, 16.0, 11.0, 13.0]
## avenues : [axe, largeur totale, trottoir]
const AVENUES := [[-200.0, 16.0, 3.4], [-136.0, 16.0, 3.4], [-71.0, 18.0, 3.8], [0.0, 28.0, 4.2], [71.0, 18.0, 3.8], [136.0, 16.0, 3.4], [200.0, 16.0, 3.4]]
const TERRE_PLEIN := 5.0
const BORD := 0.16                       # hauteur d'un trottoir
## quartiers : [premier rang, nom, sous-titre, couleur, lumière des rues, brume, densité, nuages, ambiante]
const QUARTIERS := [
	[0, "CENTRE NÉON", "TOURS, ÉCRANS ET PLUIE", Color(0.25, 0.88, 1.0), Color(0.72, 0.84, 1.0), Color(0.05, 0.07, 0.2), 0.0024, Color(0.2, 0.15, 0.5), Color(0.2, 0.26, 0.6)],
	[4, "VIEUX QUARTIER", "LANTERNES ET TUILES", Color(1.0, 0.45, 0.2), Color(1.0, 0.62, 0.32), Color(0.1, 0.055, 0.12), 0.003, Color(0.34, 0.14, 0.3), Color(0.32, 0.2, 0.42)],
	[7, "JARDINS NOYÉS", "LA MOUSSE A GAGNÉ", Color(0.4, 1.0, 0.65), Color(0.72, 1.0, 0.82), Color(0.03, 0.1, 0.11), 0.004, Color(0.09, 0.24, 0.3), Color(0.12, 0.34, 0.36)],
	[10, "LES ATELIERS", "FORGES ET CONTENEURS", Color(1.0, 0.6, 0.15), Color(1.0, 0.7, 0.36), Color(0.12, 0.065, 0.04), 0.0036, Color(0.42, 0.18, 0.1), Color(0.34, 0.22, 0.24)],
	[13, "LES BAS-FONDS", "TÔLE, BOUE ET NÉONS MORTS", Color(0.85, 0.95, 0.3), Color(0.95, 0.95, 0.52), Color(0.075, 0.08, 0.045), 0.0046, Color(0.26, 0.26, 0.12), Color(0.27, 0.29, 0.24)],
	[16, "QUARTIER GELÉ", "IL NEIGE SOUS LA TERRE", Color(0.75, 0.9, 1.0), Color(0.8, 0.9, 1.0), Color(0.11, 0.15, 0.24), 0.0038, Color(0.24, 0.3, 0.52), Color(0.34, 0.42, 0.7)],
	[19, "LE BELVÉDÈRE", "AU BORD DU VIDE", Color(0.7, 0.4, 1.0), Color(0.75, 0.7, 1.0), Color(0.055, 0.05, 0.19), 0.002, Color(0.24, 0.14, 0.52), Color(0.26, 0.24, 0.64)],
]
const TAILLES := {"brique": [21, 21, 20], "carrele": [21, 21, 23], "beton_a": [21, 21, 17], "beton_b": [21, 21, 30], "enduit_a": [21, 21, 14], "plaque": [21, 21, 20], "barre": [45, 21, 30], "bureaux": [45, 21, 23],
	"residence": [21, 21, 29], "ruine_a": [20.4, 20.4, 18], "ruine_b": [20.4, 20.4, 25], "ruine_c": [20.4, 20.4, 11], "taudis_a": [21, 21, 10], "taudis_b": [21, 21, 10], "taudis_c": [21, 21, 10],
	"pauvre_a": [21, 21, 24], "pauvre_b": [21, 21, 17], "pauvre_c": [21, 21, 30], "barre_p": [45, 21, 26], "crayons": [21, 18, 18], "parking": [45, 21, 14], "halle": [45, 21, 10], "usine": [45, 21, 13], "silo": [21, 21, 12], "maison_a": [11.4, 9.5, 6], "maison_b": [7.6, 7.6, 9], "maison_c": [15.2, 7.6, 3],
	"tour_a": [33, 18, 128], "tour_b": [21, 18, 96], "tour_c": [23, 14, 168], "tour_d": [36, 15, 84], "tour_e": [15, 15, 140], "tour_f": [30, 18, 110]}
const CHANTIER := Vector3(38.0, -115.0 + 0.16, -648.0)   # cour plate du colosse, à cheval sur la 11e rue
const PORTEES := {"observatoire": 1600.0, "lampadaire": 260.0, "feu": 200.0, "poteau": 260.0, "garde": 220.0, "arbre_a": 320.0, "arbre_b": 300.0, "arbre_c": 300.0, "sapin": 300.0, "lierre": 260.0, "conteneur": 320.0, "arbre_mort": 300.0, "epave": 200.0, "cabane_a": 280.0, "cabane_b": 280.0, "cabane_c": 280.0, "egout": 80.0, "avaloir": 60.0, "vapeur": 110.0, "tache_0": 70.0, "tache_1": 70.0, "papiers_0": 70.0, "papiers_1": 70.0, "terrasse": 90.0, "caddie": 90.0, "cable_sol": 60.0, "grille_arbre": 80.0, "velo": 90.0, "cone": 100.0}
## immeubles ouverts à tous les vents : on voit au travers
const PERCES := ["parking", "ruine_a", "ruine_b", "ruine_c", "taudis_a", "taudis_b", "taudis_c"]
## immeubles avec des boutiques au pied : le trottoir devant leur appartient
const BOUTIQUES := ["brique", "carrele", "beton_a", "beton_b", "enduit_a", "barre", "crayons", "residence", "pauvre_a", "pauvre_b", "pauvre_c", "barre_p"]
## saleté de chaque quartier
const SALE := [0.4, 0.55, 0.3, 0.7, 1.0, 0.25, 0.1]
const RANG_LUNE := 14
const LUNE := Vector3(-292.0, -164.0 + 0.16, -904.0)   # jetée de Monsieur Lune, au bout de la 15e rue

const OBJETS := ["banc", "borne_incendie_usee", "fougere_a", "poubelle", "poubelle_rouillee"]   # voir _prop
static var niv := PackedFloat32Array()

var rails: Array = []                    # barres à glisser, dans le repère de la ville
var places: Array = []                   # [centre, rayon, rang] : lieux dégagés (robots, boss)
var lampes: Array[OmniLight3D] = []
var rng := RandomNumberGenerator.new()
var sale := RandomNumberGenerator.new()  # tirages à part pour la crasse : elle ne déplace pas la ville
var _lots := {}                          # rang → nom → [transformations]
var _corps := {}                         # rang → StaticBody3D
var _cables: SurfaceTool


static func niveaux() -> PackedFloat32Array:
	if niv.is_empty():
		niv.append(0.0)
		for c in CHUTES:
			niv.append(niv[niv.size() - 1] - c)
	return niv


static func quartier(z: float) -> int:
	var r := clampi(int(-z / PAS), 0, RANGS)
	var q := 0
	for i in QUARTIERS.size():
		if r >= QUARTIERS[i][0]:
			q = i
	return q


## Altitude de la chaussée d'une avenue à l'abscisse z
static func pente(z: float) -> float:
	niveaux()
	if z >= -RUE:
		return 0.0
	var r := int(-z / PAS)
	if r >= RANGS:
		return niv[RANGS]
	var t := -z - r * PAS - RUE
	if t <= 0.0:
		return niv[r]
	# crête franche en haut (on décolle), pied arrondi en bas
	var u := t / ILOT
	var k := u if u < 0.86 else u - (u - 0.86) * (u - 0.86) * 3.57 * 0.5
	return lerpf(niv[r], niv[r + 1], minf(k / 0.965, 1.0))


## Altitude du sol en un point quelconque : avenue, rue ou lot
static func sol(x: float, z: float) -> float:
	if x < -208.4:
		return LUNE.y                        # l'observatoire de Monsieur Lune
	for a in AVENUES:
		if absf(x - float(a[0])) < float(a[1]) * 0.5:
			return pente(z)
	niveaux()
	if z >= -RUE:
		return 0.0
	var r := int(-z / PAS)
	if r >= RANGS:
		return niv[RANGS]
	var t := -z - r * PAS - RUE
	return niv[r] if t < ILOT * 0.5 else niv[r + 1]


## Le même, trottoirs et terrasses compris (zones d'attaque, débris, gemmes)
static func sol_net(x: float, z: float) -> float:
	if x < -208.4:
		return LUNE.y
	for a in AVENUES:
		var d := absf(x - float(a[0]))
		if d < float(a[1]) * 0.5:
			return pente(z) + (BORD if d > float(a[1]) * 0.5 - float(a[2]) and (z > 0.0 or z < -(RANGS * PAS + RUE) or fposmod(-z, PAS) > RUE) else 0.0)
	if z > 0.0 or z < -(RANGS * PAS + RUE):
		return sol(x, z) + BORD
	var t := fposmod(-z, PAS)
	return sol(x, z) + (0.0 if t > 3.4 and t < RUE - 3.4 else BORD)


# ================================================================ construction

func construire() -> void:
	for e in etapes():
		e.call()


## La construction en petits morceaux, à appeler dans l'ordre (voir Envers.avancer)
func etapes() -> Array[Callable]:
	var l: Array[Callable] = [_commencer]
	for r in RANGS + 1:
		for i in AVENUES.size():
			l.append(_carrefour.bind(r, i))
			if r < RANGS:
				l.append(_avenue.bind(r, i))
			if i < AVENUES.size() - 1:
				l.append(_traverse.bind(r, i))
				if r < RANGS:
					l.append(_ilot.bind(r, i))
	l.append_array([_depart, _belvedere, _bords, _observatoire, _trier_lots] as Array[Callable])
	for r in RANGS + 1:
		l.append(_poser_lots.bind(r))
	l.append_array([_horizon, _finir_cables] as Array[Callable])
	return l


func _commencer() -> void:
	# les gros modèles se chargent à côté pendant que les rues se construisent
	for nom in OBJETS:
		ResourceLoader.load_threaded_request("res://assets/props/%s.glb" % nom)
	niveaux()
	rng.seed = 5
	sale.seed = 11
	_cables = SurfaceTool.new()
	_cables.begin(Mesh.PRIMITIVE_TRIANGLES)


func _finir_cables() -> void:
	_cables.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = _cables.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.015, 0.015, 0.018)
	m.roughness = 0.6
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _corps_de(r: int) -> StaticBody3D:
	if not _corps.has(r):
		var b := StaticBody3D.new()
		add_child(b)
		_corps[r] = b
	return _corps[r]


func _solide(r: int, f: Shape3D, t: Transform3D) -> void:
	var b := _corps_de(r)
	var o := b.create_shape_owner(b)
	b.shape_owner_add_shape(o, f)
	b.shape_owner_set_transform(o, t)


## Pose un petit modèle (dessiné par paquets, un par rang)
func pose(r: int, nom: String, p: Vector3, rot := 0.0, incl := 0.0, dur := true) -> Transform3D:
	var t := Transform3D(Basis(Vector3.UP, rot) * Basis(Vector3.RIGHT, incl), p)
	if not _lots.has(r):
		_lots[r] = {}
	if not _lots[r].has(nom):
		_lots[r][nom] = []
	_lots[r][nom].append(t)
	if dur and not nom.begins_with("@"):
		var f: Shape3D = Matieres.modele(nom)[1]
		if f:
			_solide(r, f, t)
	return t


func _trier_lots() -> void:
	# pas de table dans un distributeur : on retire les terrasses qui tombent sur un appareil déjà posé
	var pris := []
	for r in _lots:
		for t in _lots[r].get("distributeur", []):
			pris.append(t.origin)
	for r in _lots:
		if _lots[r].has("terrasse"):
			_lots[r]["terrasse"] = _lots[r]["terrasse"].filter(func(t: Transform3D) -> bool: return not pris.any(func(o: Vector3) -> bool: return o.distance_squared_to(t.origin) < 3.6))
			if _lots[r]["terrasse"].is_empty():
				_lots[r].erase("terrasse")


func _poser_lots(r: int) -> void:
	if _lots.has(r):
		for nom in _lots[r]:
			var l: Array = _lots[r][nom]
			var m: Mesh
			var fin: float = PORTEES.get(nom, 150.0)
			if (nom as String).begins_with("@"):
				m = _prop((nom as String).substr(1))
				fin = 110.0
			else:
				m = Matieres.modele(nom)[0]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = m
			mm.use_colors = nom in Circulation.PEINTS
			mm.instance_count = l.size()
			for i in l.size():
				mm.set_instance_transform(i, l[i])
				if mm.use_colors:
					mm.set_instance_color(i, Circulation.LAQUES[rng.randi() % Circulation.LAQUES.size()])
			var n := MultiMeshInstance3D.new()
			n.multimesh = mm
			n.visibility_range_end = fin * 1.35
			n.set_meta("fin", fin * 1.35)
			n.add_to_group("cite_details")
			if nom in ["garde", "muret", "barriere", "barre_skate"]:
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(n)
		_lots.erase(r)


static var _props := {}


## Les objets photo-réalistes déjà dans le projet (bancs, bornes, fougères, rochers moussus)
static func _prop(nom: String) -> Mesh:
	if not _props.has(nom):
		var n: Node = (load("res://assets/props/%s.glb" % nom) as PackedScene).instantiate()
		_props[nom] = (n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		n.free()
	return _props[nom]


func batiment(r: int, nom: String, p: Vector3, rot: float) -> void:
	var a := Matieres.modele(nom)
	var mi := MeshInstance3D.new()
	mi.mesh = a[0]
	mi.transform = Transform3D(Basis(Vector3.UP, rot), p)
	var g := rng.randf_range(0.72, 1.12)
	mi.set_instance_shader_parameter("variante", Vector4(g * rng.randf_range(0.92, 1.08), g, g * rng.randf_range(0.92, 1.1), rng.randf()))
	add_child(mi)
	_solide(r, a[1], mi.transform)
	if TAILLES.has(nom) and nom not in PERCES:
		var t: Array = TAILLES[nom]
		var oc := OccluderInstance3D.new()
		var b := BoxOccluder3D.new()
		b.size = Vector3(t[0] - 1.5, float(t[2]) + 6.0, t[1] - 1.5)
		oc.occluder = b
		oc.position = Vector3(0, float(t[2]) * 0.5 - 3.4, 0)
		mi.add_child(oc)


func lampe(p: Vector3, c: Color, portee := 19.0, force := 48.0) -> void:
	var o := OmniLight3D.new()
	o.position = p
	o.light_color = c
	o.light_energy = force * (1.0 if force > 10.0 else 9.0)
	o.omni_range = portee
	o.omni_attenuation = 1.15
	o.light_specular = 0.12
	o.light_size = 0.2
	o.distance_fade_enabled = true
	o.distance_fade_begin = 130.0
	o.distance_fade_length = 50.0
	o.light_volumetric_fog_energy = 0.3
	add_child(o)
	lampes.append(o)


# ---------------------------------------------------------------- voirie

class Nappe:
	## accumulateur : une surface de chaussée, une de trottoir ; et les triangles de collision
	var s := [SurfaceTool.new(), SurfaceTool.new(), SurfaceTool.new()]
	var f := PackedVector3Array()
	var vide := [true, true, true]

	func _init() -> void:
		for q in s:
			q.begin(Mesh.PRIMITIVE_TRIANGLES)

	## quadrilatère a b c d vu de dessus dans le sens des aiguilles d'une montre
	func quad(k: int, p: Array, uv: Array, uv2 := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], dur := true) -> void:
		vide[k] = false
		for i in [0, 1, 2, 0, 2, 3]:
			s[k].set_uv(uv[i])
			s[k].set_uv2(uv2[i])
			s[k].add_vertex(p[i])
			if dur:
				f.append(p[i])


const MAT_NAPPE := ["rue", "trottoir", "beton_banche"]


static func matiere_rue() -> ShaderMaterial:
	if not Matieres._m.has("rue"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/cite/rue.gdshader")
		for k in [["coul", "bitume", "c"], ["rel", "bitume", "n"], ["orm", "bitume", "orm"], ["pave_c", "pave", "c"], ["pave_n", "pave", "n"], ["pave_o", "pave", "orm"]]:
			m.set_shader_parameter(k[0], Matieres.tex(k[1], k[2]))
		Matieres._m["rue"] = m
	return Matieres._m["rue"]


func _finir(n: Nappe, r: int) -> void:
	var m := ArrayMesh.new()
	for k in 3:
		if n.vide[k]:
			continue
		n.s[k].generate_normals()
		n.s[k].generate_tangents()
		n.s[k].commit(m)
		m.surface_set_material(m.get_surface_count() - 1, matiere_rue() if k == 0 else Matieres.mat(MAT_NAPPE[k]))
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var f := ConcavePolygonShape3D.new()
	f.set_faces(n.f)
	f.backface_collision = true
	_solide(r, f, Transform3D.IDENTITY)


## bande le long de z, de x0 à x1, entre z0 (haut) et z1 ; dy au-dessus de la chaussée ; k : matière ; axe et demi-largeur pour le marquage
func _bande(n: Nappe, k: int, x0: float, x1: float, z0: float, z1: float, dy: float, axe := 0.0, l := 0.0) -> void:
	var m := maxi(1, ceili((z0 - z1) / 2.0))
	for i in m:
		var a := lerpf(z0, z1, float(i) / m)
		var b := lerpf(z0, z1, float(i + 1) / m)
		var ya := pente(a) + dy
		var yb := pente(b) + dy
		var ka := minf(z0 - a, a - z1)
		var kb := minf(z0 - b, b - z1)
		n.quad(k, [Vector3(x0, ya, a), Vector3(x0, yb, b), Vector3(x1, yb, b), Vector3(x1, ya, a)], [Vector2(x0 - axe, -a), Vector2(x0 - axe, -b), Vector2(x1 - axe, -b), Vector2(x1 - axe, -a)],
			[Vector2(l, ka), Vector2(l, kb), Vector2(l, kb), Vector2(l, ka)])


## paroi verticale le long de z, en x ; de dy0 à dy1 par rapport à la chaussée ; sens : +1 regarde +X
func _flanc(n: Nappe, k: int, x: float, z0: float, z1: float, dy0: float, dy1: float, sens: float) -> void:
	var m := maxi(1, ceili((z0 - z1) / 4.0)) if dy1 - dy0 > 1.0 else maxi(1, ceili((z0 - z1) / 2.0))
	for i in m:
		var a := lerpf(z0, z1, float(i) / m)
		var b := lerpf(z0, z1, float(i + 1) / m)
		var p := [Vector3(x, pente(a) + dy0, a), Vector3(x, pente(a) + dy1, a), Vector3(x, pente(b) + dy1, b), Vector3(x, pente(b) + dy0, b)]
		var uv := [Vector2(-a, p[0].y), Vector2(-a, p[1].y), Vector2(-b, p[2].y), Vector2(-b, p[3].y)]
		if sens > 0.0:
			p = [p[0], p[3], p[2], p[1]]
			uv = [uv[0], uv[3], uv[2], uv[1]]
			p = [p[3], p[2], p[1], p[0]]
			uv = [uv[3], uv[2], uv[1], uv[0]]
			p.reverse()
			uv.reverse()
		n.quad(k, p, uv)


func _avenue(r: int, i: int) -> void:
	var a: Array = AVENUES[i]
	var x: float = a[0]
	var w: float = a[1] * 0.5
	var t: float = a[2]
	var z0 := -(r * PAS + RUE)
	var z1 := -((r + 1) * PAS)
	var n := Nappe.new()
	var q := quartier(z0 - 1.0)
	for c in [-1.0, 1.0]:
		var e: float = x + c * w
		var d: float = x + c * (w - t)
		_bande(n, 1, minf(e, d), maxf(e, d), z0, z1, BORD)
		_flanc(n, 1, d, z0, z1, 0.0, BORD, -c)
		_flanc(n, 2, e, z0, z1, -17.0, BORD, c)
	if i == 3:
		var tp := TERRE_PLEIN * 0.5
		var l := (w - t - tp) * 0.5
		for c in [-1.0, 1.0]:
			var axe: float = c * (tp + l)
			_bande(n, 0, axe - l, axe + l, z0, z1, 0.0, axe, l)
			_flanc(n, 1, c * tp, z0, z1, 0.0, BORD + 0.1, c)
			var ha := Vector3(c * (tp - 0.5), pente(z0 - 1.0) + 0.92, z0 - 1.0)
			var hb := Vector3(c * (tp - 0.5), pente(z1 + 7.0) + 0.92, z1 + 7.0)
			_barre(ha, hb)
		_bande(n, 1, -tp, tp, z0, z1, BORD + 0.1)
		for k in 4:
			var z := z0 - 6.0 - k * 11.5
			_plante(r, Vector3(0, pente(z) + BORD, z), q)
	else:
		_bande(n, 0, x - w + t, x + w - t, z0, z1, 0.0, x, w - t)
	_finir(n, r)
	# lampadaires, un sur deux de chaque côté
	for k in 2:
		var c := 1.0 if (k + r + i) % 2 else -1.0
		var z := z0 - 11.0 - k * 24.0
		_lampadaire(r, Vector3(x + c * (w - t + 0.5), pente(z) + BORD, z), c, q)
		if i == 3:
			_lampadaire(r, Vector3(-x - c * (w - t + 0.5), pente(z - 8.0) + BORD, z - 8.0), -c, q)
	# trottoirs : bancs, bornes, distributeurs, câbles
	for k in 5:
		var c := 1.0 if rng.randf() < 0.5 else -1.0
		var z := z0 - rng.randf_range(3.0, 44.0)
		var p := Vector3(x + c * (w - 0.7), pente(z) + BORD, z)
		var rot := -c * PI * 0.5
		match rng.randi() % 6:
			0: pose(r, "distributeur", p + Vector3(0, -0.12, 0), rot)
			1: pose(r, "@poubelle_rouillee", p, rot, 0.0, false)
			2: pose(r, "@borne_incendie_usee", Vector3(x + c * (w - t + 0.6), p.y, z), rot, 0.0, false)
			3: pose(r, "@fougere_a" if q == 2 else "@poubelle", p, rng.randf() * TAU, 0.0, false)
			4: pose(r, "@banc", p, rot, 0.0, false)
	if q == 1 and i != 3:
		for k in 5:
			var z := z0 - 4.0 - k * 10.0
			_guirlande(Vector3(x - w - 1.0, pente(z) + 6.2, z), Vector3(x + w + 1.0, pente(z) + 6.0, z - 1.5), true, r)
	# véhicules garés, posés sur leurs patins le long du trottoir
	if i != 3:
		for k in 2:
			if rng.randf() < 0.55:
				var c := 1.0 if rng.randf() < 0.5 else -1.0
				var z := z0 - 8.0 - k * 22.0 - rng.randf_range(0.0, 10.0)
				var d := (pente(z - 2.0) - pente(z + 2.0)) / 4.0
				if sale.randf() < (0.85 if q == 4 else (0.3 if i == 0 or i == 6 else 0.0)):
					_penche(r, "epave", x + c * (w - t - 1.5), z, 0.0, PI if c > 0.0 else 0.0)
					rng.randf()
					continue
				pose(r, "taxi" if rng.randf() < 0.6 else "sport", Vector3(x + c * (w - t - 1.55), pente(z) + 0.22, z), PI if c > 0.0 else 0.0, atan(d) * (-1.0 if c > 0.0 else 1.0) * -1.0)
	_salir_avenue(r, i, q)
	# élan supplémentaire en haut de certaines pentes
	if (r * 3 + i) % 4 == 1:
		var tz := z0 + 5.5
		var tx: float = x + (0.0 if i != 3 else (7.0 if r % 2 else -7.0))
		pose(r, "tremplin", Vector3(tx, pente(tz), tz), 0.0)


func _barre(a: Vector3, b: Vector3) -> void:
	rails.append([a, b])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Cite.tube(st, a, b, 0.05, 8)
	var n := int(a.distance_to(b) / 5.0)
	for k in n + 1:
		var p := a.lerp(b, float(k) / n)
		Cite.tube(st, p, p + Vector3(0, -0.8, 0), 0.03, 6)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Matieres.mat("alu_lisse") if Matieres._m.has("alu_lisse") else _alu()
	mi.visibility_range_end = 260.0
	add_child(mi)


func _alu() -> Material:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.57, 0.6)
	m.metallic = 0.9
	m.roughness = 0.28
	Matieres._m["alu_lisse"] = m
	return m


static func tube(st: SurfaceTool, a: Vector3, b: Vector3, r: float, n := 6) -> void:
	var d := (b - a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := d.cross(u)
	for k in n:
		var t0 := k * TAU / n
		var t1 := (k + 1) * TAU / n
		var o0 := (u * cos(t0) + w * sin(t0)) * r
		var o1 := (u * cos(t1) + w * sin(t1)) * r
		for p in [a + o0, b + o0, b + o1, a + o0, b + o1, a + o1]:
			st.add_vertex(p)


## câble qui pend entre deux points, avec ou sans lampions
func _guirlande(a: Vector3, b: Vector3, lampions: bool, r := 0) -> void:
	var fl := a.distance_to(b) * 0.055
	var n := 9
	var av := a
	for k in range(1, n + 1):
		var u := float(k) / n
		var p := a.lerp(b, u) - Vector3(0, fl * 4.0 * u * (1.0 - u), 0)
		Cite.tube(_cables, av, p, 0.018, 3)
		av = p
		if lampions and k < n:
			pose(r, "lampion", p - Vector3(0, 0.62, 0), 0.0, 0.0, false)


func _lampadaire(r: int, p: Vector3, c: float, q: int) -> void:
	# la crosse part vers la chaussée (+Z du modèle)
	pose(r, "lampadaire", p, -c * PI * 0.5)
	lampe(p + Vector3(-c * 2.5, 6.9, 0), QUARTIERS[q][4])


func _plante(r: int, p: Vector3, q: int) -> void:
	match q:
		0: pose(r, "muret", p + Vector3(0, 0.15, 0), 0.0, 0.0)
		1: pose(r, "arbre_c", p, rng.randf() * TAU)
		2: pose(r, "arbre_a" if rng.randf() < 0.6 else "arbre_b", p, rng.randf() * TAU)
		3: pose(r, "barriere", p, PI * 0.5)
		4:
			if sale.randf() < 0.55:
				pose(r, "arbre_mort", p, sale.randf() * TAU)
			else:
				_penche(r, ["gravats", "pneus", "sacs_1", "canape"][sale.randi() % 4], 0.0, p.z, BORD + 0.1, sale.randf() * TAU)
		_: pose(r, "sapin", p, rng.randf() * TAU)


func _traverse(r: int, i: int) -> void:
	var a: Array = AVENUES[i]
	var b: Array = AVENUES[i + 1]
	var x0: float = a[0] + a[1] * 0.5
	var x1: float = b[0] - b[1] * 0.5
	var z0 := -r * PAS
	var y := niv[r]
	var t := 3.4
	var n := Nappe.new()
	var q := quartier(z0 - 1.0)
	var m := 8
	for k in m:
		var xa := lerpf(x0, x1, float(k) / m)
		var xb := lerpf(x0, x1, float(k + 1) / m)
		var da := minf(xa - x0, x1 - xa)
		var db := minf(xb - x0, x1 - xb)
		var zc := z0 - RUE * 0.5
		var l := RUE * 0.5 - t
		n.quad(0, [Vector3(xa, y, zc + l), Vector3(xa, y, zc - l), Vector3(xb, y, zc - l), Vector3(xb, y, zc + l)], [Vector2(l, xa), Vector2(-l, xa), Vector2(-l, xb), Vector2(l, xb)],
			[Vector2(l, da), Vector2(l, da), Vector2(l, db), Vector2(l, db)])
	for c in [[z0, z0 - t], [z0 - RUE + t, z0 - RUE]]:
		n.quad(1, [Vector3(x0, y + BORD, c[0]), Vector3(x0, y + BORD, c[1]), Vector3(x1, y + BORD, c[1]), Vector3(x1, y + BORD, c[0])], [Vector2(x0, -c[0]), Vector2(x0, -c[1]), Vector2(x1, -c[1]), Vector2(x1, -c[0])])
	n.quad(1, [Vector3(x0, y + BORD, z0 - t), Vector3(x0, y, z0 - t), Vector3(x1, y, z0 - t), Vector3(x1, y + BORD, z0 - t)], [Vector2(x0, BORD), Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, BORD)])
	n.quad(1, [Vector3(x0, y, z0 - RUE + t), Vector3(x0, y + BORD, z0 - RUE + t), Vector3(x1, y + BORD, z0 - RUE + t), Vector3(x1, y, z0 - RUE + t)], [Vector2(x0, 0), Vector2(x0, BORD), Vector2(x1, BORD), Vector2(x1, 0)])
	_finir(n, r)
	var c := 1.0 if (r + i) % 2 else -1.0
	var zl := z0 - RUE * 0.5 + c * (RUE * 0.5 - t + 0.5)
	pose(r, "lampadaire", Vector3((x0 + x1) * 0.5, y + BORD, zl), PI if c > 0.0 else 0.0)
	lampe(Vector3((x0 + x1) * 0.5, y + 6.9, zl - c * 2.5), QUARTIERS[q][4])
	if r == 10 and i == 3:
		return                                   # la cour du colosse reste dégagée
	_salir_traverse(r, i, q, x0, x1, y)
	# étals, abris, distributeurs, poteaux électriques
	var p := Vector3(rng.randf_range(x0 + 8.0, x1 - 8.0), y + BORD, 0)
	if r > 0:
		if q == 1 or rng.randf() < 0.35:
			p.z = z0 - 1.2
			pose(r, "etal", p + Vector3(0, 0, -0.3), PI)
			lampe(p + Vector3(0, 2.3, -1.4), Color(1.0, 0.55, 0.25), 8.0, 2.0)
			_gargote(r, p + Vector3(0, 0, -0.3))
		elif rng.randf() < 0.5:
			pose(r, "abri", Vector3(p.x, p.y, z0 - 1.6), PI)
	if q != 0 and q != 6:
		var h := 9.6
		var pa := Vector3(x0 + 1.0, y, z0 - RUE + 0.8)
		var pb := Vector3(x1 - 1.0, y, z0 - RUE + 0.8)
		pose(r, "poteau", pa, PI * 0.5)
		pose(r, "poteau", pb, PI * 0.5)
		for k in [-1.0, -0.5, 0.5, 1.0]:
			_guirlande(pa + Vector3(0, h + 0.55, k), pb + Vector3(0, h + 0.55, k), false)
			_guirlande(pa + Vector3(0, h - 0.25, k), pb + Vector3(0, h - 0.3, k * 0.8), false)
	for k in 3:
		var xx := rng.randf_range(x0 + 2.0, x1 - 2.0)
		var hautc := rng.randf() < 0.5
		var pz := z0 - 0.6 if hautc else z0 - RUE + 0.6
		if (hautc and r == 0) or (not hautc and r == RANGS):
			continue
		pose(r, ["distributeur", "@banc", "@poubelle", "distributeur"][rng.randi() % 4], Vector3(xx, y + BORD, pz), PI if hautc else 0.0, 0.0, false)


func _carrefour(r: int, i: int) -> void:
	var a: Array = AVENUES[i]
	var x: float = a[0]
	var w: float = a[1] * 0.5
	var t: float = a[2]
	var s := 3.4
	var z0 := -r * PAS
	var z1 := z0 - RUE
	var y := niv[r]
	var n := Nappe.new()
	var non := [Vector2(9, -5), Vector2(9, -5), Vector2(9, -5), Vector2(9, -5)]
	for k in 4:
		var xa := lerpf(x - w, x + w, k / 4.0)
		var xb := lerpf(x - w, x + w, (k + 1) / 4.0)
		n.quad(0, [Vector3(xa, y, z0), Vector3(xa, y, z1), Vector3(xb, y, z1), Vector3(xb, y, z0)], [Vector2(xa - x, -z0), Vector2(xa - x, -z1), Vector2(xb - x, -z1), Vector2(xb - x, -z0)], non)
	for cx in [-1.0, 1.0]:
		for cz in [0, 1]:
			var xe: float = x + cx * w
			var xi: float = x + cx * (w - t)
			var xg := minf(xe, xi)
			var xd := maxf(xe, xi)
			var za := z0 if cz == 0 else z1 + s
			var zb := za - s
			var h := y + BORD
			n.quad(1, [Vector3(xg, h, za), Vector3(xg, h, zb), Vector3(xd, h, zb), Vector3(xd, h, za)], [Vector2(xg, -za), Vector2(xg, -zb), Vector2(xd, -zb), Vector2(xd, -za)])
			var zi := zb if cz == 0 else za
			n.quad(1, [Vector3(xg, y, zi), Vector3(xg, h, zi), Vector3(xd, h, zi), Vector3(xd, y, zi)] if cz else [Vector3(xg, h, zi), Vector3(xg, y, zi), Vector3(xd, y, zi), Vector3(xd, h, zi)], [Vector2(xg, 0), Vector2(xg, BORD), Vector2(xd, BORD), Vector2(xd, 0)])
			n.quad(1, [Vector3(xi, y, za), Vector3(xi, h, za), Vector3(xi, h, zb), Vector3(xi, y, zb)] if cx > 0 else [Vector3(xi, h, za), Vector3(xi, y, za), Vector3(xi, y, zb), Vector3(xi, h, zb)], [Vector2(-za, 0), Vector2(-za, BORD), Vector2(-zb, BORD), Vector2(-zb, 0)])
	_finir(n, r)
	if r > 0 and r < RANGS and i > 0 and i < AVENUES.size() - 1:
		pose(r, "feu", Vector3(x + w - t + 0.6, y + BORD, z0 - 1.6), -PI * 0.5)
		pose(r, "feu", Vector3(x - w + t - 0.6, y + BORD, z1 + 1.6), PI * 0.5)
	places.append([Vector3(x, y, z0 - RUE * 0.5), 6.0, r])


# ---------------------------------------------------------------- îlots

func _dalle(r: int, x0: float, x1: float, z0: float, z1: float, y: float, ep: float) -> void:
	var n := Nappe.new()
	var h := y + BORD
	n.quad(1, [Vector3(x0, h, z0), Vector3(x0, h, z1), Vector3(x1, h, z1), Vector3(x1, h, z0)], [Vector2(x0, -z0), Vector2(x0, -z1), Vector2(x1, -z1), Vector2(x1, -z0)])
	var b := h - ep
	for f in [[Vector3(x0, 0, z0), Vector3(x1, 0, z0)], [Vector3(x1, 0, z0), Vector3(x1, 0, z1)], [Vector3(x1, 0, z1), Vector3(x0, 0, z1)], [Vector3(x0, 0, z1), Vector3(x0, 0, z0)]]:
		var u0: float = f[0].x + f[0].z
		var u1: float = u0 + (f[1] as Vector3).distance_to(f[0])
		n.quad(2, [f[0] + Vector3(0, b, 0), f[0] + Vector3(0, h, 0), f[1] + Vector3(0, h, 0), f[1] + Vector3(0, b, 0)], [Vector2(u0, -b), Vector2(u0, -h), Vector2(u1, -h), Vector2(u1, -b)])
	_finir(n, r)


const LOTS := [
	[["tour_a"], ["tour_c"], ["tour_f"], ["plaque", "carrele"], ["tour_b"], ["halle"], ["tour_d"], ["crayons", "plaque"], ["bureaux"], ["residence", "crayons"], ["tour_e"], ["*skate"], ["parking"], ["carrele", "crayons"]],
	[["*maisons"], ["*maisons"], ["*maisons"], ["enduit_a", "brique"], ["crayons", "enduit_a"], ["*maisons"], ["carrele", "brique"], ["tour_b"], ["*jardin"]],
	[["*jardin"], ["barre"], ["beton_b", "beton_a"], ["*jardin"], ["tour_e"], ["enduit_a", "beton_b"], ["*jardin"], ["residence", "beton_a"], ["bureaux"]],
	[["usine"], ["silo", "beton_a"], ["*depot"], ["usine"], ["parking"], ["brique", "silo"], ["*depot"], ["tour_f"]],
	[["ruine_a", "taudis_a"], ["*camp"], ["pauvre_a", "taudis_b"], ["barre_p"], ["taudis_c", "ruine_b"], ["*casse"], ["pauvre_c", "pauvre_b"], ["taudis_a", "taudis_b"], ["*camp"], ["ruine_c", "pauvre_a"], ["taudis_b", "pauvre_c"]],
	[["barre"], ["beton_b", "residence"], ["*skate"], ["tour_d"], ["bureaux"], ["*jardin"], ["beton_a", "beton_b"], ["tour_c"]],
]


func _ilot(r: int, i: int) -> void:
	var a: Array = AVENUES[i]
	var b: Array = AVENUES[i + 1]
	var x0: float = a[0] + a[1] * 0.5
	var x1: float = b[0] - b[1] * 0.5
	var xc := (x0 + x1) * 0.5
	var z0 := -(r * PAS + RUE)
	var zm := z0 - ILOT * 0.5
	var z1 := z0 - ILOT
	var q := quartier(z0 - 20.0)
	_dalle(r, x0, x1, z0, zm, niv[r], CHUTES[r] + 4.0)
	_dalle(r, x0, x1, zm, z1, niv[r + 1], 3.0)
	for h in 2:
		var y := niv[r + h] + BORD
		var zc := z0 - 12.0 if h == 0 else z1 + 12.0
		var rot := 0.0 if h == 0 else PI
		var av := 1.0 if h == 0 else -1.0      # vers la rue
		if i == 3 and (r == 9 and h == 1 or r == 10 and h == 0):
			_chantier(r, xc, zc, y, av)
			continue
		var choix: Array = LOTS[q]
		var l: Array = choix[(r * 7 + i * 5 + h * 3 + rng.randi() % 3) % choix.size()]
		if (i == 0 or i == 5) and q < 4 and r > 0 and sale.randf() < 0.5:
			# les deux lisières de la ville sont déjà à moitié tombées
			l = LOTS[4][sale.randi() % LOTS[4].size()]
		if r == 0 and h == 0 and (i == 2 or i == 3):
			l = [["tour_a"], ["tour_c"]][i - 2]
		match l[0]:
			"*skate": _skate(r, xc, zc, y, av)
			"*maisons": _maisons(r, x0, x1, zc, y, av)
			"*jardin": _jardin(r, x0, x1, zc, y, q)
			"*depot": _depot(r, xc, zc, y, av)
			"*camp": _camp(r, xc, zc, y, av)
			"*casse": _casse(r, xc, zc, y, av)
			_:
				if l.size() == 1:
					var d: float = TAILLES[l[0]][1]
					batiment(r, l[0], Vector3(xc, y, zc + av * maxf(0.0, (23.0 - (24.0 if (l[0] as String).begins_with("tour") else d)) * 0.5)), rot)
					if l[0] in BOUTIQUES:
						_devanture(r, xc, 42.0, zc + av * 12.0, y, av, q)
				else:
					for k in 2:
						batiment(r, l[k], Vector3(xc + (k * 2 - 1) * 12.4 * av, y, zc + av * 1.2), rot)
						if l[k] in BOUTIQUES:
							_devanture(r, xc + (k * 2 - 1) * 12.4 * av, 19.0, zc + av * 12.0, y, av, q)
					_ruelle(r, xc, zc, y, av, q)
		# lumières colorées des vitrines
		if q != 2 and not (l[0] as String).begins_with("*"):
			for k in 2:
				var c: Color = [Color(0.2, 0.6, 1.0), Color(0.65, 0.25, 1.0), Color(1.0, 0.75, 0.5), Color(1.0, 0.2, 0.45)][rng.randi() % 4] if q == 0 else (Color(1.0, 0.7, 0.42) if q == 1 or q == 3 else ([Color(0.8, 1.0, 0.4), Color(1.0, 0.72, 0.35), Color(0.3, 1.0, 0.75)][rng.randi() % 3] if q == 4 else Color(0.75, 0.88, 1.0)))
				lampe(Vector3(xc + (k * 2 - 1) * 12.0, y + 3.6, zc + av * 13.5), c, 11.0, 2.2)
	_murs(r, x0, x1, z0, zm, q, i)
	# passerelle d'un îlot à l'autre, au-dessus de l'avenue
	if i < AVENUES.size() - 2 and i != 2 and (r + i) % 3 == 0:
		_passerelle(r, x1, x1 + float(b[1]), zm + 1.6, niv[r] + BORD)


func _passerelle(r: int, x0: float, x1: float, z: float, y: float) -> void:
	var st := SurfaceTool.new()
	var n := Nappe.new()
	var l := 1.3
	n.quad(1, [Vector3(x0, y, z + l), Vector3(x0, y, z - l), Vector3(x1, y, z - l), Vector3(x1, y, z + l)], [Vector2(x0, z), Vector2(x0, z + 2 * l), Vector2(x1, z + 2 * l), Vector2(x1, z)])
	n.quad(2, [Vector3(x0, y - 0.4, z - l), Vector3(x0, y - 0.4, z + l), Vector3(x1, y - 0.4, z + l), Vector3(x1, y - 0.4, z - l)], [Vector2(x0, z), Vector2(x0, z + 2 * l), Vector2(x1, z + 2 * l), Vector2(x1, z)])
	for c in [-1.0, 1.0]:
		var zz: float = z + c * l
		var p := [Vector3(x0, y - 0.4, zz), Vector3(x0, y + 0.05, zz), Vector3(x1, y + 0.05, zz), Vector3(x1, y - 0.4, zz)]
		if c < 0:
			p.reverse()
		n.quad(2, p, [Vector2(x0, 0), Vector2(x0, 0.45), Vector2(x1, 0.45), Vector2(x1, 0)])
		var k := x0 + 2.0
		while k < x1:
			pose(r, "garde", Vector3(k, y, zz), 0.0)
			k += 4.0
		rails.append([Vector3(x0, y + 1.06, zz), Vector3(x1, y + 1.06, zz)])
	_finir(n, r)
	lampe(Vector3((x0 + x1) * 0.5, y - 0.9, z), Color(0.5, 0.35, 1.0), 9.0, 1.5)


func _maisons(r: int, x0: float, x1: float, zc: float, y: float, av: float) -> void:
	var x := x0 + 1.0
	var l := ["maison_a", "maison_b", "maison_c", "maison_b", "maison_a"]
	var k := rng.randi() % 5
	while true:
		var nom: String = l[k % 5]
		var w: float = TAILLES[nom][0] + 2.6
		if x + w > x1:
			break
		batiment(r, nom, Vector3(x + w * 0.5, y, zc + av * (11.0 - float(TAILLES[nom][1]) * 0.5 - 2.2)), 0.0 if av > 0.0 else PI)
		lampe(Vector3(x + w * 0.5, y + 2.6, zc + av * 11.2), Color(1.0, 0.5, 0.22), 8.0, 1.7)
		x += w
		k += 1
	# rangée du fond, plus haute
	batiment(r, "enduit_a" if rng.randf() < 0.5 else "crayons", Vector3(x0 + 12.0, y, zc - av * 11.0), 0.0 if av > 0.0 else PI) if false else null
	for q in 3:
		pose(r, "arbre_c", Vector3(x0 + 8.0 + q * 16.0, y - 0.1, zc - av * 7.0), rng.randf() * TAU)


func _jardin(r: int, x0: float, x1: float, zc: float, y: float, q: int) -> void:
	var gel := q == 5
	for k in 9:
		var p := Vector3(rng.randf_range(x0 + 3.0, x1 - 3.0), y - 0.05, zc + rng.randf_range(-9.0, 9.0))
		pose(r, "sapin" if gel else (["arbre_a", "arbre_b", "arbre_c"] if q == 1 else ["arbre_a", "arbre_a", "arbre_b"])[k % 3], p, rng.randf() * TAU)
	for k in 26 if not gel else 6:
		var p := Vector3(rng.randf_range(x0 + 1.0, x1 - 1.0), y - 0.04, zc + rng.randf_range(-11.0, 11.0))
		pose(r, "@" + ["fougere_a", "fougere_b", "fougere_c", "buisson_a", "buisson_b", "buisson_rampant"][rng.randi() % 6], p, rng.randf() * TAU, 0.0, false)
	for k in 4:
		var p := Vector3(rng.randf_range(x0 + 4.0, x1 - 4.0), y - 0.1, zc + rng.randf_range(-9.0, 9.0))
		pose(r, "@roche_mousse_%d" % (1 + rng.randi() % 13), p, rng.randf() * TAU, 0.0, false)
	for k in 2:
		pose(r, "@banc", Vector3(x0 + 15.0 + k * 18.0, y, zc + 6.0), PI * k, 0.0, false)
		lampe(Vector3(x0 + 12.0 + k * 24.0, y + 3.0, zc), QUARTIERS[q][4], 13.0, 2.0)
	places.append([Vector3((x0 + x1) * 0.5, y, zc), 10.0, r])


func _skate(r: int, xc: float, zc: float, y: float, av: float) -> void:
	pose(r, "quart", Vector3(xc - 18.0, y, zc), PI * 0.5)
	pose(r, "quart", Vector3(xc + 18.0, y, zc), -PI * 0.5)
	pose(r, "table", Vector3(xc - 3.0, y, zc + 5.0), PI * 0.5)
	for k in [-1.0, 1.0]:
		var t := pose(r, "barre_skate", Vector3(xc + 5.0 * k, y, zc - 5.0), PI * 0.5)
		rails.append([t * Vector3(0, 0.67, 4.2), t * Vector3(0, 0.67, -4.2)])
	var t := pose(r, "muret", Vector3(xc + 4.0, y + 0.4, zc + 0.5), PI * 0.5)
	for k in [-0.62, 0.62]:
		rails.append([t * Vector3(k, 0.62, 3.0), t * Vector3(k, 0.62, -3.0)])
	for k in 4:
		pose(r, "distributeur", Vector3(xc - 3.0 + k * 1.2, y, zc - av * 11.0), 0.0 if av > 0.0 else PI)
	lampe(Vector3(xc - 10.0, y + 6.0, zc), Color(0.35, 0.65, 1.0), 18.0, 3.0)
	lampe(Vector3(xc + 10.0, y + 6.0, zc), Color(0.6, 0.3, 1.0), 18.0, 3.0)
	places.append([Vector3(xc, y, zc), 10.0, r])


func _depot(r: int, xc: float, zc: float, y: float, _av: float) -> void:
	for k in 13:
		var c := k % 5
		var h := k / 5
		var p := Vector3(xc - 17.0 + c * 8.2 + rng.randf_range(-0.4, 0.4), y + h * 2.62, zc - 7.0 + (k % 2) * 3.2 * (1 if h == 0 else 0))
		pose(r, "conteneur", p, rng.randf_range(-0.05, 0.05))
	for k in 4:
		pose(r, "conteneur", Vector3(xc - 14.0 + k * 9.5, y, zc + 6.5), PI * 0.5 + rng.randf_range(-0.1, 0.1))
	for k in 5:
		pose(r, "barriere", Vector3(xc - 18.0 + k * 9.0, y, zc + 1.0), rng.randf_range(-0.3, 0.3))
	lampe(Vector3(xc - 9.0, y + 7.0, zc), Color(1.0, 0.6, 0.25), 20.0, 3.6)
	lampe(Vector3(xc + 11.0, y + 7.0, zc), Color(1.0, 0.6, 0.25), 20.0, 3.6)
	places.append([Vector3(xc + 12.0, y, zc + 2.0), 7.0, r])


## Chantier de démolition : la moitié de la cour du colosse, bordée de conteneurs et de gravats
func _chantier(r: int, xc: float, zc: float, y: float, av: float) -> void:
	for k in 5:
		for e in (3 if k % 2 == 0 else 2):
			pose(r, "conteneur", Vector3(xc - 19.0 + k * 9.4, y + e * 2.62, zc - av * 10.4), rng.randf_range(-0.04, 0.04))
	for c in [-1.0, 1.0]:
		for k in 3:
			pose(r, "barriere", Vector3(xc + c * 23.0, y, zc + av * (8.0 - k * 7.0)), PI * 0.5 + rng.randf_range(-0.2, 0.2))
		lampe(Vector3(xc + c * 19.0, y + 9.0, zc - av * 6.0), Color(1.0, 0.62, 0.28), 30.0, 5.0)
		pose(r, "lampadaire", Vector3(xc + c * 22.5, y, zc - av * 3.0), 0.0 if c < 0.0 else PI)
	for k in 7:
		pose(r, "@roche_mousse_%d" % (1 + rng.randi() % 13), Vector3(xc + rng.randf_range(-21.0, 21.0), y - 0.15, zc - av * rng.randf_range(5.5, 8.0)), rng.randf() * TAU, 0.0, false)


# ---------------------------------------------------------------- crasse, restaurants, misère

## Pose un objet couché dans la pente d'une avenue
func _penche(r: int, nom: String, x: float, z: float, dy: float, rot: float, dur := true) -> void:
	var d := (pente(z - 1.0) - pente(z + 1.0)) * 0.5
	_poser_t(r, nom, Transform3D(Basis(Vector3.RIGHT, atan(d)) * Basis(Vector3.UP, rot), Vector3(x, pente(z) + dy, z)), dur)


func _feu(r: int, p: Vector3) -> void:
	pose(r, "fut", p, sale.randf() * TAU)
	pose(r, "flamme", p + Vector3(0, 0.78, 0), sale.randf() * TAU, 0.0, false)
	lampe(p + Vector3(0, 1.5, 0), Color(1.0, 0.42, 0.12), 11.0, 2.6)


## Chaussée d'une avenue : plaques d'égout dans l'axe des voies, grilles là où l'eau s'écoule, taches sous les véhicules, papiers au caniveau
func _salir_avenue(r: int, i: int, q: int) -> void:
	var a: Array = AVENUES[i]
	var x: float = a[0]
	var w: float = float(a[1]) * 0.5
	var b: float = w - float(a[2])             # bord du trottoir
	var z0 := -(r * PAS + RUE)
	var k_: float = maxf(SALE[q], 0.75 if (i == 0 or i == 6) and q < 5 else 0.0)
	for k in 2:
		var z := z0 - 9.0 - k * 21.0 - sale.randf_range(0.0, 6.0)
		var xx := x + (1.0 if (k + r) % 2 else -1.0) * (b * 0.46 if i != 3 else 5.6)
		if q == 4 and k == 0 and sale.randf() < 0.3:
			_penche(r, "egout_ouvert", xx, z, 0.0, sale.randf() * TAU)
		else:
			_penche(r, "egout", xx, z, 0.0, sale.randf() * TAU, false)
			if sale.randf() < 0.5:
				pose(r, "vapeur", Vector3(xx, pente(z) + 0.02, z), 0.0, 0.0, false)
	for c in [-1.0, 1.0]:
		for z in [z0 - 5.0, z0 - 25.0, z0 - ILOT + 2.5]:
			_penche(r, "avaloir", x + c * (b - 0.3), z, 0.0, PI * 0.5, false)
		# papiers et taches, au pied des bordures
		for k in 1 + int(k_ * 3.0):
			var z := z0 - sale.randf_range(3.0, 45.0)
			_penche(r, "papiers_%d" % (sale.randi() % 2), x + c * (b - 1.4), z, 0.0, sale.randf() * TAU, false)
		if sale.randf() < k_:
			_penche(r, "papiers_%d" % (sale.randi() % 2), x + c * (w - 1.9), z0 - sale.randf_range(3.0, 45.0), BORD, sale.randf() * TAU, false)
		if sale.randf() < k_:
			_penche(r, "tache_%d" % (sale.randi() % 2), x + c * (w - 1.8), z0 - sale.randf_range(3.0, 45.0), BORD, sale.randf() * TAU, false)
		# contre les murs : armoires, sacs, cartons, vieilleries
		for k in 1 + int(k_ * 2.6):
			var z := z0 - 6.0 - k * 12.0 - sale.randf_range(0.0, 8.0)
			var l: Array = ["armoire", "sacs_0", "cartons", "sacs_1"] if k_ < 0.6 else ["sacs_1", "cartons", "canape", "teles", "caddie", "pneus", "velo", "armoire", "palettes", "sacs_1", "benne"]
			var nom: String = l[sale.randi() % l.size()]
			_penche(r, nom, x + c * (w - (0.35 if nom in ["armoire", "velo"] else 0.75)), z, BORD, -c * PI * 0.5 + (0.0 if nom == "armoire" else sale.randf_range(-0.25, 0.25)) + (PI * 0.5 if nom == "velo" else 0.0))
	if sale.randf() < 0.22 + k_ * 0.2:
		# un trou de chantier recouvert d'une tôle, balisé
		var c := 1.0 if sale.randf() < 0.5 else -1.0
		var z := z0 - sale.randf_range(12.0, 38.0)
		var xx := x + c * (b * 0.55 if i != 3 else 7.4)
		_penche(r, "plaque_acier", xx, z, 0.0, sale.randf_range(-0.1, 0.1), false)
		for k in 4:
			_penche(r, "cone", xx + (k % 2 * 2 - 1) * 1.6, z + (k / 2 * 2 - 1) * 1.3, 0.0, sale.randf() * TAU, false)
	if q == 1 and i == 3 or q == 2 and i == 3:
		for k in 4:
			_penche(r, "grille_arbre", 0.0, z0 - 6.0 - k * 11.5, BORD + 0.1, 0.0, false)


func _salir_traverse(r: int, i: int, q: int, x0: float, x1: float, y: float) -> void:
	var z0 := -r * PAS
	var k_: float = maxf(SALE[q], 0.75 if (i == 0 or i == 5) and q < 5 else 0.0)
	var xe := lerpf(x0, x1, sale.randf_range(0.2, 0.8))
	var ze := z0 - RUE * 0.5 + (2.2 if (r + i) % 2 else -2.2)
	pose(r, "egout", Vector3(xe, y, ze), sale.randf() * TAU, 0.0, false)
	if sale.randf() < 0.45:
		pose(r, "vapeur", Vector3(xe, y + 0.02, ze), 0.0, 0.0, false)
	for c in [z0 - 3.7, z0 - RUE + 3.7]:
		for xx in [x0 + 3.0, x1 - 3.0]:
			pose(r, "avaloir", Vector3(xx, y, c), 0.0, 0.0, false)
	for k in 1 + int(k_ * 4.0):
		var haut := sale.randf() < 0.5
		pose(r, "papiers_%d" % (sale.randi() % 2), Vector3(sale.randf_range(x0 + 2.0, x1 - 2.0), y, z0 - 4.9 if haut else z0 - RUE + 4.9), sale.randf() * TAU, 0.0, false)
		if sale.randf() < 0.6:
			pose(r, "tache_%d" % (sale.randi() % 2), Vector3(sale.randf_range(x0 + 2.0, x1 - 2.0), y + BORD, z0 - 1.8 if sale.randf() < 0.5 else z0 - RUE + 1.8), sale.randf() * TAU, 0.0, false)
	if q == 4:
		for k in 2:
			var xx := lerpf(x0, x1, 0.25 + 0.5 * k) + sale.randf_range(-4.0, 4.0)
			match sale.randi() % 4:
				0: _feu(r, Vector3(xx, y + BORD, z0 - RUE + 2.4))
				1: pose(r, "epave", Vector3(xx, y, z0 - RUE + 4.9), PI * 0.5 + sale.randf_range(-0.2, 0.2))
				2: pose(r, "gravats", Vector3(xx, y + BORD, z0 - RUE + 1.8), sale.randf() * TAU)
				3: pose(r, "cable_sol", Vector3(xx, y + BORD, z0 - RUE + 1.6), PI * 0.5, 0.0, false)


## Étal de rue : tabourets, ardoise, bannières au vent
func _gargote(r: int, p: Vector3) -> void:
	var n := sale.randi() % 8
	pose(r, "chevalet_%d" % n, p + Vector3(-2.6, 0, -1.3), PI * 0.5 + 0.3)
	pose(r, "banniere_%d" % n, p + Vector3(-2.0, 0, -0.5), PI)
	pose(r, "banniere_%d" % ((n + 3) % 8), p + Vector3(2.6, 0, -0.5), PI)
	pose(r, "terrasse", p + Vector3(3.9, 0, -0.4), sale.randf() * TAU, 0.0, false)
	pose(r, "sacs_0", p + Vector3(-3.6, 0, 0.7), sale.randf() * TAU, 0.0, false)


## Trottoir devant un immeuble à boutiques : chevalets et caissons lumineux aux portes, bannières, une terrasse. zf : ligne de façade
func _devanture(r: int, xc: float, large: float, zf: float, y: float, av: float, q: int) -> void:
	var pauvre := q == 4
	var n := int(large / 6.4)
	var base := sale.randi() % 8
	for k in n:
		var x := xc - large * 0.5 + (k + 0.5) * large / n + sale.randf_range(-0.7, 0.7)
		var p := Vector3(x, y, zf + av * 0.75)
		var face := 0.0 if av > 0.0 else PI
		match (k * 3 + base) % (6 if pauvre else 5):
			0, 1:
				pose(r, "chevalet_%d" % ((base + k * 3) % 8), p + Vector3(0, 0, av * 0.25), PI * 0.5 + sale.randf_range(-0.35, 0.35))
			2:
				pose(r, "totem_%d" % ((base + k) % 4), p, PI * 0.5 + sale.randf_range(-0.2, 0.2))
				lampe(p + Vector3(0, 1.2, av * 0.5), [Color(1.0, 0.3, 0.5), Color(0.3, 0.8, 1.0), Color(1.0, 0.75, 0.3)][(base + k) % 3], 6.0, 0.9)
			3:
				for j in 2:
					pose(r, "banniere_%d" % ((base + k) % 8), p + Vector3(j * 1.3, 0, -av * 0.2), face)
			4:
				pose(r, "terrasse", p + Vector3(0, 0, av * 0.35), sale.randf() * TAU, 0.0, false)
				pose(r, "chevalet_%d" % ((base + k * 5) % 8), p + Vector3(1.7, 0, 0.0), PI * 0.5 + 0.2)
			5:
				pose(r, ["sacs_1", "cartons", "canape", "teles"][sale.randi() % 4], p, face)
	if sale.randf() < 0.5:
		pose(r, "velo", Vector3(xc + large * 0.5 - 0.6, y, zf + av * 0.35), PI * 0.5)


## Ruelle entre deux immeubles : c'est là que finissent les poubelles
func _ruelle(r: int, xc: float, zc: float, y: float, av: float, q: int) -> void:
	var k_: float = SALE[q]
	pose(r, "benne", Vector3(xc - 1.15, y, zc + av * 6.0), PI * 0.5)
	pose(r, "sacs_%d" % (1 if k_ > 0.35 else 0), Vector3(xc + 1.1, y, zc + av * 8.6), PI * 0.5 * av)
	pose(r, ["palettes", "cartons"][sale.randi() % 2], Vector3(xc + 1.1, y, zc - av * 2.0), PI * 0.5)
	pose(r, "tache_%d" % (sale.randi() % 2), Vector3(xc, y, zc + av * 4.0), 0.4, 0.0, false)
	pose(r, "papiers_0", Vector3(xc, y, zc), 1.0, 0.0, false)
	if k_ > 0.5:
		pose(r, ["pneus", "teles", "caddie", "canape"][sale.randi() % 4], Vector3(xc - 1.0, y, zc - av * 5.0), PI * 0.5)
		if sale.randf() < k_ * 0.6:
			_feu(r, Vector3(xc + 0.6, y, zc + av * 2.0))
			return
	lampe(Vector3(xc, y + 3.4, zc + av * 3.0), Color(0.9, 1.0, 0.7) if k_ > 0.5 else Color(0.6, 0.75, 1.0), 9.0, 0.8)


## Murs de soutènement : tags, affiches, coulures. Le long des avenues, et dans la venelle entre les deux terrasses
func _murs(r: int, x0: float, x1: float, z0: float, zm: float, q: int, i: int) -> void:
	var k_: float = maxf(SALE[q], 0.75 if (i == 0 or i == 5) and q < 5 else 0.0)
	var h := niv[r] - niv[r + 1]
	for c in [[x0 - 0.015, -PI * 0.5], [x1 + 0.015, PI * 0.5]]:
		for k in 2:
			var z := zm + 2.3 + k * 4.2
			var bas := pente(z - 1.7) + BORD
			if niv[r] + BORD - pente(z) < 3.9 or sale.randf() > 0.3 + k_ * 0.6:
				continue
			var nom: String = "tag_%d" % (sale.randi() % 8) if sale.randf() < 0.68 else "affiches_%d" % (sale.randi() % 2)
			pose(r, nom, Vector3(c[0], bas + (0.45 if nom.begins_with("tag") else 1.0), z), c[1], 0.0, false)
		if h > 9.0:
			pose(r, "coulure_%d" % (sale.randi() % 2), Vector3(c[0], niv[r] + BORD - 5.0, zm + 1.7), c[1], 0.0, false)
	for k in 1 + int(k_ * 4.0):
		var x := sale.randf_range(x0 + 3.0, x1 - 3.0)
		if sale.randf() < 0.6:
			pose(r, "tag_%d" % (sale.randi() % 8), Vector3(x, niv[r + 1] + BORD + 0.4, zm - 0.015), PI, 0.0, false)
		else:
			pose(r, "coulure_%d" % (sale.randi() % 2), Vector3(x, niv[r] + BORD - 5.0, zm - 0.015), PI, 0.0, false)


## Campement : cabanes tournées vers un feu, épaves, canapé crevé, arbres morts ; de la boue partout
func _camp(r: int, xc: float, zc: float, y: float, av: float) -> void:
	var feu := Vector3(xc, y, zc + av * 2.0)
	_feu(r, feu)
	_feu(r, Vector3(xc + 16.5, y, zc + av * 8.0))
	for k in 6:
		var p := Vector3(xc - 19.5 + k * 7.8, y, zc - av * (7.4 + sale.randf_range(-0.8, 1.2)))
		pose(r, "cabane_%s" % ["a", "b", "c"][(k + r) % 3], p, (0.0 if av > 0.0 else PI) + sale.randf_range(-0.22, 0.22))
	for c in [-1.0, 1.0]:
		pose(r, "cabane_%s" % ["b", "c"][int(c > 0.0)], Vector3(xc + c * 20.0, y, zc + av * 1.5), -c * PI * 0.5)
	pose(r, "canape", feu + Vector3(-2.6, 0, 0.4), PI * 0.5)
	pose(r, "canape", feu + Vector3(1.0, 0, -av * 2.8), 0.0 if av > 0.0 else PI)
	pose(r, "terrasse", feu + Vector3(2.8, 0, 0.8), 0.5, 0.0, false)
	pose(r, "epave", Vector3(xc - 11.0, y, zc + av * 7.0), 0.8 * av)
	pose(r, "epave", Vector3(xc + 9.5, y, zc + av * 6.5), 2.2)
	pose(r, "arbre_mort", Vector3(xc - 15.5, y - 0.1, zc + av * 8.8), 1.0)
	pose(r, "arbre_mort", Vector3(xc + 13.0, y - 0.1, zc - av * 2.0), 2.4)
	for n in ["pneus", "teles", "sacs_1", "gravats", "caddie", "palettes", "cartons", "sacs_1"]:
		pose(r, n, Vector3(xc + sale.randf_range(-17.0, 17.0), y, zc + av * sale.randf_range(7.4, 10.5)), sale.randf() * TAU)
	for k in 6:
		pose(r, "tache_%d" % (k % 2), Vector3(xc + sale.randf_range(-18.0, 18.0), y, zc + sale.randf_range(-3.0, 9.0) * av), sale.randf() * TAU, 0.0, false)
	for k in 3:
		_guirlande(Vector3(xc - 16.0 + k * 12.0, y + 3.4, zc - av * 6.0), Vector3(xc - 12.0 + k * 11.0, y + 4.4, zc + av * 8.6), k == 1, r)
	places.append([Vector3(xc + 5.0, y, zc + av * 1.0), 6.0, r])


## Casse : épaves empilées, pneus, conteneurs habités
func _casse(r: int, xc: float, zc: float, y: float, av: float) -> void:
	for k in 5:
		for e in 1 + (k * 7 + r) % 3:
			var p := Vector3(xc - 18.0 + k * 5.2 + sale.randf_range(-0.3, 0.3), y + e * 1.32, zc - av * 7.5)
			pose(r, "epave", p, sale.randf_range(-0.12, 0.12) + PI * (e % 2))
	for k in 2:
		pose(r, "conteneur", Vector3(xc + 14.5, y + k * 2.62, zc - av * 7.0), PI * 0.5 + 0.12 * k)
	pose(r, "cabane_b", Vector3(xc + 14.5, y + 5.3, zc - av * 7.0), 0.0 if av > 0.0 else PI)
	pose(r, "epave", Vector3(xc + 6.0, y, zc + av * 4.0), 1.1)
	for k in 4:
		pose(r, "pneus", Vector3(xc - 19.0 + k * 1.9, y, zc + av * (2.0 + (k % 2) * 1.4)), k * 1.7)
	for n in ["palettes", "gravats", "teles", "gravats", "caddie", "benne"]:
		pose(r, n, Vector3(xc + sale.randf_range(-18.0, 18.0), y, zc + av * sale.randf_range(6.5, 10.0)), sale.randf() * TAU)
	for k in 5:
		pose(r, "tache_0", Vector3(xc + sale.randf_range(-18.0, 18.0), y, zc + sale.randf_range(-6.0, 9.0)), sale.randf() * TAU, 0.0, false)
	_feu(r, Vector3(xc - 2.0, y, zc + av * 1.0))
	lampe(Vector3(xc + 9.0, y + 6.5, zc - av * 3.0), Color(0.85, 1.0, 0.5), 20.0, 3.0)
	places.append([Vector3(xc + 1.0, y, zc), 5.0, r])


# ---------------------------------------------------------------- extrémités

## Esplanade de l'ascenseur, au-dessus de la première rue : dos à la falaise de tours
func _depart() -> void:
	_dalle(0, -62.0, 62.0, 46.0, 0.0, 0.0, 14.0)
	batiment(0, "gare", Vector3(0, BORD, 30.0), PI)
	for x in [-1.0, 1.0]:
		pose(0, "arbre_b", Vector3(x * 9.0, 0, 26.0), x)
		pose(0, "@banc", Vector3(x * 7.0, BORD, 20.0), 0.0, 0.0, false)
		pose(0, "distributeur", Vector3(x * 5.0, BORD, 33.0), PI)
		pose(0, "distributeur", Vector3(x * 6.3, BORD, 33.0), PI)
		_lampadaire(0, Vector3(x * 10.0, BORD, 12.0), x, 0)
		lampe(Vector3(x * 26.0, 6.0, 18.0), Color(0.5, 0.35, 1.0) if x > 0.0 else Color(0.25, 0.6, 1.0), 20.0, 3.0)
		batiment(0, "crayons" if x < 0 else "plaque", Vector3(x * 48.0, BORD, 33.0), PI)
		pose(0, "quart", Vector3(x * 26.0, BORD, 36.0), PI)
	batiment(0, "bureaux", Vector3(0, BORD, 58.0), PI)
	_dalle(0, -62.0, 62.0, 70.0, 46.0, 0.0, 14.0)
	batiment(0, "tour_d", Vector3(-44.0, BORD, 60.0), PI)
	batiment(0, "tour_e", Vector3(42.0, BORD, 60.0), PI)
	places.append([Vector3(-22, 0, 14), 9.0, 0])


## Tout en bas : la grande place au bord du vide, où attend le dragon
func _belvedere() -> void:
	var y := niv[RANGS]
	var z0 := -(RANGS * PAS + RUE)
	_dalle(RANGS, -104.0, 104.0, z0, z0 - 110.0, y, 24.0)
	var h := y + BORD
	var x := -102.0
	while x <= 102.0:
		pose(RANGS, "garde", Vector3(x, h, z0 - 109.6), 0.0)
		x += 4.0
	var z := z0 - 2.0
	while z > z0 - 110.0:
		for c in [-1.0, 1.0]:
			pose(RANGS, "garde", Vector3(c * 103.6, h, z), PI * 0.5)
		z -= 4.0
	rails.append([Vector3(-103, h + 1.06, z0 - 109.6), Vector3(103, h + 1.06, z0 - 109.6)])
	for c in [-1.0, 1.0]:
		rails.append([Vector3(c * 103.6, h + 1.06, z0 - 1.0), Vector3(c * 103.6, h + 1.06, z0 - 109.0)])
		batiment(RANGS, "tour_f" if c < 0 else "tour_a", Vector3(c * 44.0, h, z0 - 14.0), 0.0)      # entre deux avenues
		for k in 4:
			var p := Vector3(c * (30.0 + k * 22.0), h, z0 - 100.0)
			_lampadaire(RANGS, p, 1.0 if c > 0 else -1.0, 6)
			_lampadaire(RANGS, Vector3(c * 58.0, h, z0 - 10.0 - k * 24.0), c, 6)
		pose(RANGS, "quart", Vector3(c * 92.0, h, z0 - 60.0), -c * PI * 0.5)
		pose(RANGS, "etal", Vector3(c * 24.0, h, z0 - 5.0), 0.0)
		lampe(Vector3(c * 24.0, h + 2.4, z0 - 6.5), Color(1.0, 0.55, 0.25), 9.0, 2.2)
	batiment(RANGS, "gare", Vector3(-9.0, h, z0 - 8.0), PI)
	batiment(RANGS, "gare", Vector3(9.0, h, z0 - 8.0), PI)
	places.append([Vector3(0, y, z0 - 62.0), 40.0, RANGS])


## La jetée et la plate-forme d'où l'on regarde Monsieur Lune dans les yeux
func _observatoire() -> void:
	pose(RANG_LUNE, "observatoire", LUNE)
	for k in 6:
		var a := (k + 0.5) * TAU / 6.0
		lampe(LUNE + Vector3(cos(a) * 29.0, 1.6, sin(a) * 29.0), Color(1.0, 0.86, 0.62), 15.0, 26.0)
	var pts := []
	for k in 25:
		var a := 0.24 + (TAU - 0.48) * k / 24.0
		pts.append(LUNE + Vector3(cos(a) * 33.5, 1.12, sin(a) * 33.5))
	for k in 24:
		rails.append([pts[k], pts[k + 1]])
	for c in [-1.0, 1.0]:
		rails.append([LUNE + Vector3(33.0, 1.12, c * 6.75), LUNE + Vector3(84.0, 1.12, c * 6.75)])


## Bords de la ville : parapets, et le vide derrière
func _bords() -> void:
	for c in [-1.0, 1.0]:
		var x: float = c * 207.6
		for r in RANGS + 1:
			var z0 := -r * PAS
			var y := niv[r]
			if (r != RANG_LUNE or c > 0.0) and not [r, c] in RouteSkate.OUVERTURES:            # l'entrée de l'observatoire et les accès aux circuits de skate restent ouverts
				for k in 4:
					pose(r, "garde", Vector3(x, y + BORD, z0 - 2.0 - k * 4.0), PI * 0.5)
				rails.append([Vector3(x, y + BORD + 1.06, z0), Vector3(x, y + BORD + 1.06, z0 - RUE)])
			if r < RANGS:
				var z := z0 - RUE
				for k in 12:
					var za := z - k * 4.0
					var ya := pente(za) + BORD
					var yb := pente(za - 4.0) + BORD
					# rotation autour de Y puis bascule dans la pente
					var d := Vector3(0, yb - ya, -4.0).normalized()
					var b := Basis(d, Vector3.UP - d * d.y, d.cross((Vector3.UP - d * d.y).normalized())).orthonormalized()
					_poser_t(r, "garde", Transform3D(b, Vector3(x, (ya + yb) * 0.5, za - 2.0)))
				rails.append([Vector3(x, pente(z - 1.0) + BORD + 1.06, z - 1.0), Vector3(x, pente(z - 41.0) + BORD + 1.06, z - 41.0)])
	# mur du haut, de part et d'autre de l'esplanade, et du bas, de part et d'autre du belvédère
	for c in [-1.0, 1.0]:
		var xx := 64.0
		while xx < 208.0:
			pose(0, "garde", Vector3(c * xx, BORD, -0.2), 0.0)
			if xx > 105.0:
				pose(RANGS, "garde", Vector3(c * xx, niv[RANGS] + BORD, -(RANGS * PAS + RUE) + 0.2), 0.0)
			xx += 4.0


func _poser_t(r: int, nom: String, t: Transform3D, dur := true) -> void:
	if not _lots.has(r):
		_lots[r] = {}
	if not _lots[r].has(nom):
		_lots[r][nom] = []
	_lots[r][nom].append(t)
	var f: Shape3D = Matieres.modele(nom)[1]
	if dur and f:
		_solide(r, f, t)


## Les autres villes au loin, plantées dans la brume du vide
var fond: Array[AABB] = []               # emprise des tours du fond


func _horizon() -> void:
	var tailles := [Vector3(34, 330, 30), Vector3(26, 420, 26), Vector3(48, 270, 24), Vector3(22, 360, 40), Vector3(40, 520, 34), Vector3(30, 300, 30)]
	var pistes := []
	for id in RouteSkate.CIRCUITS:
		pistes.append(RouteSkate.tracer(id))
	for k in 6:
		var m := _bloc(tailles[k], "fac_" + ["a", "b", "c", "d", "e", "f"][k], k)
		var ts := []
		for j in 46:
			var a := rng.randf() * TAU
			var p := Vector3.ZERO
			for essai in 20:
				p = Vector3(rng.randf_range(-1100, 1100), 0, rng.randf_range(-2300, 700))
				if absf(p.x) > (285.0 if absf(p.z - LUNE.z) > 190.0 or p.x > 0.0 else 520.0) or p.z > 135.0 or p.z < -1470.0:
					break
			if absf(p.x) <= (285.0 if absf(p.z - LUNE.z) > 190.0 or p.x > 0.0 else 520.0) and p.z <= 135.0 and p.z >= -1470.0:
				continue
			# les voies volantes vont jusque-là : les tours se rangent entre elles, comme de vrais îlots
			if absf(p.x) < 800.0 and p.z < 40.0 and p.z > -1340.0:
				p.z = -(roundf((-p.z - 40.0) / PAS) * PAS + 40.0)
			elif absf(p.x) < 225.0:
				p.x = signf(p.x) * [35.5, 103.5, 168.0][clampi(int(absf(p.x) / 69.5), 0, 2)]
			var base := clampf(p.z * 0.18, -230.0, 0.0)
			p.y = base - (tailles[k] as Vector3).y * rng.randf_range(0.35, 0.8)
			# les circuits de skate passent là
			if pistes.any(func(q: Piste) -> bool: return q.gene(p, 38.0)):
				continue
			# rien entre la lunette de l'observatoire et la lune
			if p.z < LUNE.z and absf(p.x - LUNE.x - 15.0 - (LUNE.z + 20.0 - p.z) * Lune.DIR.x / -Lune.DIR.z) < 95.0:
				continue
			ts.append(Transform3D(Basis(Vector3.UP, roundf(a / (PI * 0.5)) * PI * 0.5), p))
			var g: Vector3 = ts[-1].basis * (tailles[k] as Vector3)
			g = g.abs()
			fond.append(AABB(p - Vector3(g.x * 0.5, 0, g.z * 0.5), g))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m
		mm.instance_count = ts.size()
		for j in ts.size():
			mm.set_instance_transform(j, ts[j])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)


func _bloc(t: Vector3, fac: String, k: int) -> ArrayMesh:
	var m := ArrayMesh.new()
	var a := SurfaceTool.new()
	var b := SurfaceTool.new()
	a.begin(Mesh.PRIMITIVE_TRIANGLES)
	b.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y := 0.0
	var ech := 1.0
	for e in 3:
		var h: float = t.y * [0.62, 0.25, 0.13][e]
		var x := t.x * 0.5 * ech
		var z := t.z * 0.5 * ech
		var c := [Vector3(-x, 0, z), Vector3(x, 0, z), Vector3(x, 0, -z), Vector3(-x, 0, -z)]
		var u := 0.0
		for i in 4:
			var p: Vector3 = c[i]
			var q: Vector3 = c[(i + 1) % 4]
			var l := p.distance_to(q)
			var pts := [p + Vector3(0, y, 0), p + Vector3(0, y + h, 0), q + Vector3(0, y + h, 0), q + Vector3(0, y, 0)]
			var uv := [Vector2(u, -y), Vector2(u, -y - h), Vector2(u + l, -y - h), Vector2(u + l, -y)]
			for j in [0, 1, 2, 0, 2, 3]:
				a.set_uv(uv[j])
				a.add_vertex(pts[j])
			# liseré lumineux au sommet de chaque gradin
			var o := (q - p).cross(Vector3.UP).normalized() * -0.4
			var lis := [p + o + Vector3(0, y + h - 1.2, 0), p + o + Vector3(0, y + h, 0), q + o + Vector3(0, y + h, 0), q + o + Vector3(0, y + h - 1.2, 0)]
			for j in [0, 1, 2, 0, 2, 3]:
				b.add_vertex(lis[j])
			u += l
		for j in [0, 3, 2, 0, 2, 1]:
			a.set_uv(Vector2(c[j].x, c[j].z) * 0.02)
			a.add_vertex(c[j] + Vector3(0, y + h, 0))
		y += h
		ech *= 0.76
	a.generate_normals()
	a.generate_tangents()
	b.generate_normals()
	a.commit(m)
	b.commit(m)
	m.surface_set_material(0, Matieres.mat(fac))
	m.surface_set_material(1, Matieres.mat("neon_c" if k % 2 else "neon_v"))
	return m


# ================================================================ lumière

static func environnement() -> Environment:
	var e := Environment.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/cite/ciel.gdshader")
	var nt := NoiseTexture2D.new()
	nt.width = 512
	nt.height = 512
	nt.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.012
	fn.fractal_octaves = 5
	nt.noise = fn
	sm.set_shader_parameter("grain", nt)
	var ciel := Sky.new()
	ciel.sky_material = sm
	ciel.radiance_size = Sky.RADIANCE_SIZE_128
	ciel.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	e.background_mode = Environment.BG_SKY
	e.sky = ciel
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.2, 0.26, 0.6)
	e.ambient_light_energy = 0.7
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.5
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	e.fog_light_color = Color(0.05, 0.07, 0.2)
	e.fog_density = 0.004
	e.fog_sky_affect = 0.0
	e.glow_enabled = true
	e.glow_intensity = 0.5
	e.glow_strength = 0.95
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.1
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT if false else Environment.GLOW_BLEND_MODE_SCREEN
	return e
