class_name Mines
extends Node3D
## Ce qui se découvre à pied : les entrées des quatre mines (Mine) et les douze armes plantées dans la nature ou en ville (Armes.RELIQUES).
## Tout est placé par la graine du monde ; ce qu'on a déjà pris ne réapparaît pas.

const LISTE := [
	{"id": "mine0", "nom": "La Cuivrée", "biome": GenMonde.B.MONTAGNE, "niveau": 4, "pages": ["Poing de géant", "Aimant géant", "Golem"], "arme": "Le cuivre qui chante",
		"roche": Color(0.36, 0.3, 0.29), "sol": Color(0.47, 0.36, 0.26), "minerai": Color(0.85, 0.45, 0.2), "couleur": Color(0.25, 0.85, 0.7), "lampe": Color(1.0, 0.72, 0.38), "ambiance": Color(0.46, 0.4, 0.42), "brume": Color(0.055, 0.045, 0.05),
		"betes": ["chauve_souris", "taupe", "squelette"], "gardien": "taupe", "nom_gardien": "Le contremaître"},
	{"id": "mine1", "nom": "La Blanche", "biome": GenMonde.B.TOUNDRA, "niveau": 7, "pages": ["Avalanche", "Bulles", "Arrêt du temps"], "arme": "Bulle de savon",
		"roche": Color(0.36, 0.44, 0.56), "sol": Color(0.72, 0.8, 0.9), "minerai": Color(0.8, 0.92, 1.0), "couleur": Color(0.4, 0.8, 1.0), "lampe": Color(1.0, 0.82, 0.55), "ambiance": Color(0.42, 0.5, 0.64), "brume": Color(0.05, 0.075, 0.11),
		"betes": ["araignee", "squelette", "chauve_souris"], "gardien": "araignee", "nom_gardien": "La fileuse blanche"},
	{"id": "mine2", "nom": "La Braise", "biome": GenMonde.B.DESERT, "niveau": 10, "pages": ["Geysers", "Feu d'artifice", "Phénix"], "arme": "Mâchoire du fond",
		"roche": Color(0.3, 0.18, 0.16), "sol": Color(0.34, 0.2, 0.15), "minerai": Color(1.0, 0.6, 0.15), "couleur": Color(1.0, 0.35, 0.08), "lampe": Color(1.0, 0.55, 0.25), "ambiance": Color(0.5, 0.32, 0.28), "brume": Color(0.1, 0.03, 0.015),
		"betes": ["taupe", "scorpion", "chauve_souris"], "gardien": "tortue", "nom_gardien": "Le Rongeur"},
	{"id": "mine3", "nom": "La Violette", "biome": GenMonde.B.ENCHANTEE, "niveau": 13, "pages": ["Meute", "Boule à facettes", "Chute vers le ciel"], "arme": "Pesante",
		"roche": Color(0.3, 0.22, 0.42), "sol": Color(0.36, 0.28, 0.42), "minerai": Color(0.95, 0.55, 1.0), "couleur": Color(0.85, 0.35, 1.0), "lampe": Color(0.75, 0.8, 1.0), "ambiance": Color(0.46, 0.38, 0.62), "brume": Color(0.06, 0.03, 0.1),
		"betes": ["cristallin", "araignee", "feu_follet"], "gardien": "cristallin", "nom_gardien": "Le cœur de cristal"},
]
const BIOMES := {"prairie": GenMonde.B.PRAIRIE, "foret": GenMonde.B.FORET, "marais": GenMonde.B.MARAIS, "desert": GenMonde.B.DESERT, "toundra": GenMonde.B.TOUNDRA, "montagne": GenMonde.B.MONTAGNE, "enchantee": GenMonde.B.ENCHANTEE}

var monde: Node
var lieux := {}                          # mine -> [Vector3, cap]
var plantees := {}                       # arme -> [Vector3, nœud ou null, gardes déjà venus]
var _bas_pret := false
var _t := 0.0


## La mine qui garde cette page
static func ou_page(nom: String) -> String:
	for x in LISTE:
		if x.pages.has(nom):
			return x.id
	return ""


static func fiche_de(id: String) -> Dictionary:
	for x in LISTE:
		if x.id == id:
			return x
	return {}


## Avant la végétation : une clairière pour chaque entrée, une petite place pour chaque arme
func choisir(m: Node) -> void:
	monde = m
	lieux.clear()
	for x in plantees.values():
		if is_instance_valid(x[1]):
			x[1].queue_free()
	plantees.clear()
	_bas_pret = false
	var gen: GenMonde = m.gen
	var rng := RandomNumberGenerator.new()
	rng.seed = gen.graine + 4177
	for f in LISTE:
		var p := _place(gen, rng, f.biome, 190.0, 15.0, 60.0)
		if p != Vector2.INF:
			lieux[f.id] = [Vector3(p.x, gen.hauteur(p.x, p.y), p.y), atan2(-p.x, -p.y)]
			m._batis.append([p, 15.0, true])
	for x in Armes.RELIQUES:
		if BIOMES.has(x.ou) or x.ou == "village":
			var p := _place(gen, rng, BIOMES.get(x.ou, -1), 150.0 if x.ou != "village" else GenMonde.R_VILLE + 26.0, 4.0, 40.0, INF if x.ou != "village" else GenMonde.R_VILLE + 70.0)
			if p != Vector2.INF:
				plantees[x.nom] = [Vector3(p.x, gen.hauteur(p.x, p.y), p.y), null, false]
				m._batis.append([p, 5.0, true])


func _place(gen: GenMonde, rng: RandomNumberGenerator, biome: int, loin: float, r: float, ecart: float, au_plus := INF) -> Vector2:
	var mieux := Vector2.INF
	var note := INF
	for essai in 1600:
		var p := Vector2(rng.randf_range(-630, 630), rng.randf_range(-630, 630))
		if au_plus < INF:
			p = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(loin, au_plus)
		# si ce monde n'a pas ce biome, on finit par se contenter d'un autre
		if p.length() < loin or (biome >= 0 and essai < 1300 and gen.biome_en(p.x, p.y) != biome) or (essai >= 1300 and mieux != Vector2.INF):
			continue
		var h := gen.hauteur(p.x, p.y)
		if h < GenMonde.NIVEAU_EAU + 0.9:
			continue
		if monde._batis.any(func(b: Array) -> bool: return (b[0] as Vector2).distance_to(p) < float(b[1]) + r + 4.0) or monde._lieux.any(func(q: Vector2) -> bool: return q.distance_to(p) < ecart) \
			or lieux.values().any(func(q: Array) -> bool: return Vector2(q[0].x, q[0].z).distance_to(p) < ecart):
			continue
		var e := 0.0
		for k in 8:
			var q := p + Vector2.from_angle(k * TAU / 8.0) * r * 0.6
			e = maxf(e, absf(gen.hauteur(q.x, q.y) - h) + (9.0 if gen.hauteur(q.x, q.y) < GenMonde.NIVEAU_EAU + 0.4 else 0.0))
		if e < note:
			note = e
			mieux = p
	return mieux


## Les entrées, une fois le décor posé
func decorer() -> void:
	for id in lieux:
		_entree(id, lieux[id][0], lieux[id][1])


## Un monticule de roche, un cadre de bois, deux lanternes et des rails qui s'enfoncent dans le noir
func _entree(id: String, c: Vector3, cap: float) -> void:
	var f := fiche_de(id)
	var n := Node3D.new()
	monde._decor.add_child(n)
	n.position = c
	n.rotation.y = cap
	var bois := Delires.matiere(Color(0.4, 0.25, 0.14))
	var fer := Delires.matiere(Color(0.3, 0.29, 0.31))
	var nuit := StandardMaterial3D.new()
	nuit.albedo_color = Color(0.015, 0.012, 0.02)
	nuit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var b := func(t: Vector3, mat: Material, p: Vector3, rot := Vector3.ZERO) -> void:
		var bm := BoxMesh.new()
		bm.size = t
		Delires.piece(n, bm, mat, p, rot)
	# la butte : de gros rochers autour d'un trou noir (l'entrée regarde +Z)
	var roc := Delires.matiere({"mine0": Color(0.5, 0.45, 0.43), "mine1": Color(0.74, 0.8, 0.88), "mine2": Color(0.62, 0.34, 0.22), "mine3": Color(0.46, 0.38, 0.58)}[id])
	var corps := StaticBody3D.new()
	corps.collision_layer = 1
	n.add_child(corps)
	var tir := RandomNumberGenerator.new()
	tir.seed = hash([id, monde.gen.graine])
	# [x, y, z, rayon, aplatissement]
	for x in [[-4.1, 0.9, -0.9, 2.1, 1.25], [4.2, 0.8, -1.0, 2.2, 1.2], [-3.0, 3.4, -1.7, 1.9, 1.0], [3.1, 3.3, -1.8, 1.8, 1.0], [0.0, 5.3, -1.9, 2.4, 0.72], [-2.4, 2.2, -4.4, 3.2, 1.0], [2.5, 2.0, -4.6, 3.3, 1.0],
			[0.0, 1.8, -7.0, 3.4, 0.9], [-5.7, 0.2, 0.9, 1.2, 0.9], [5.9, 0.2, 0.6, 1.0, 0.9], [-4.4, 0.1, 2.3, 0.7, 0.8]]:
		var m := _bloc(tir, x[3], x[4])
		Delires.piece(n, m, roc, Vector3(x[0], x[1], x[2]))
		var fo := CollisionShape3D.new()
		var pts := ConvexPolygonShape3D.new()
		pts.points = m.get_faces()
		fo.shape = pts
		fo.position = Vector3(x[0], x[1], x[2])
		corps.add_child(fo)
	b.call(Vector3(3.5, 3.7, 0.2), nuit, Vector3(0, 1.75, -1.5))
	for s in [-1.0, 1.0]:
		b.call(Vector3(0.42, 4.2, 0.42), bois, Vector3(s * 1.95, 1.9, 0.2), Vector3(0, 0, s * 0.06))
		b.call(Vector3(0.36, 3.9, 0.36), bois, Vector3(s * 1.85, 1.8, -1.0), Vector3(0, 0, s * 0.05))
		b.call(Vector3(0.1, 0.12, 6.4), fer, Vector3(s * 0.62, 0.14, 1.7))
	b.call(Vector3(5.0, 0.46, 0.5), bois, Vector3(0, 4.0, 0.2), Vector3(0, 0, 0.03))
	b.call(Vector3(4.4, 0.4, 0.4), bois, Vector3(0, 3.7, -1.0))
	b.call(Vector3(2.9, 0.75, 0.14), bois, Vector3(0, 4.75, 0.45), Vector3(-0.1, 0, -0.05))
	for k in 9:
		b.call(Vector3(1.8, 0.1, 0.26), bois, Vector3(0, 0.05, -1.2 + k * 0.72))
	var luit := StandardMaterial3D.new()
	luit.albedo_color = f.couleur
	luit.emission_enabled = true
	luit.emission = f.couleur
	luit.emission_energy_multiplier = 1.8
	for s in [-1.0, 1.0]:
		var cr := CylinderMesh.new()
		cr.top_radius = 0.0
		cr.bottom_radius = 0.28
		cr.height = 1.5
		cr.radial_segments = 6
		for k in 3:
			Delires.piece(n, cr, luit, Vector3(s * (2.9 + 0.3 * k), 0.5, 1.0 + 0.4 * k), Vector3(0.35 * (k - 1), k, -s * 0.4)).scale = Vector3.ONE * (1.0 - 0.2 * k)
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.7, 0.35)
		o.light_energy = 2.2
		o.omni_range = 8.0
		o.shadow_enabled = false
		o.distance_fade_enabled = true
		o.distance_fade_begin = 60.0
		n.add_child(o)
		o.position = Vector3(s * 1.5, 3.2, 1.0)
		var la := SphereMesh.new()
		la.radius = 0.17
		la.height = 0.4
		la.radial_segments = 6
		la.rings = 3
		var ml := StandardMaterial3D.new()
		ml.albedo_color = Color(1.0, 0.8, 0.45)
		ml.emission_enabled = true
		ml.emission = Color(1.0, 0.7, 0.3)
		ml.emission_energy_multiplier = 2.5
		Delires.piece(n, la, ml, Vector3(s * 1.5, 3.35, 0.65))
	Leger.rassembler(n)


## Un gros caillou à facettes
func _bloc(tir: RandomNumberGenerator, r: float, plat: float) -> ArrayMesh:
	var sp := SphereMesh.new()
	sp.radius = r
	sp.height = r * 2.0
	sp.radial_segments = 8
	sp.rings = 4
	var faces := sp.get_faces()
	var ecart := {}
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in range(0, faces.size(), 3):
		var t: Array[Vector3] = []
		for k in 3:
			var cle := (faces[f + k] * 50.0).round()
			if not ecart.has(cle):
				ecart[cle] = tir.randf_range(0.78, 1.16)
			t.append(faces[f + k] * float(ecart[cle]) * Vector3(1, plat, 1))
		var nor := (t[2] - t[0]).cross(t[1] - t[0])
		if nor.length() < 0.0001:
			continue
		for k in 3:
			st.set_normal(nor.normalized())
			st.add_vertex(t[k])
	return st.commit()


func seuil(id: String) -> Vector3:
	var x: Array = lieux[id]
	return (x[0] as Vector3) + Vector3(sin(x[1]), 0, cos(x[1])) * 1.6


# ---------------------------------------------------------------- les armes plantées

func prise(nom: String) -> bool:
	return monde.combat.maitrise.trouvailles.has("arme:" + nom)


func _planter(nom: String) -> void:
	var x: Dictionary = Armes.RELIQUES[Armes.RELIQUES.find_custom(func(y: Dictionary) -> bool: return y.nom == nom)]
	var col: Color = Armes.COEURS[x.coeur].couleur
	var n := Node3D.new()
	add_child(n)
	n.global_position = plantees[nom][0]
	plantees[nom][1] = n
	var roc := Delires.matiere(Color(0.45, 0.44, 0.5) if not (x.ou as String).begins_with("ville") else Color(0.16, 0.17, 0.22))
	for k in 6:
		var a := k * TAU / 6.0 + 0.3
		var s := SphereMesh.new()
		s.radius = 0.75
		s.height = 1.2
		s.radial_segments = 6
		s.rings = 3
		Delires.piece(n, s, roc, Vector3(cos(a) * 0.6, 0.05, sin(a) * 0.6), Vector3(a, a * 2.0, 0)).scale = Vector3.ONE * (0.75 + 0.2 * (k % 3))
	var paire := ModeleArme.faire("samourai" if nom != "Enclume du ciel" else "batisseur", 2, x.coeur, false)
	var arme: Node3D = paire[0] if paire[0] else paire[1]
	if paire[0] and paire[1]:
		(paire[1] as Node3D).free()
	n.add_child(arme)
	arme.scale = Vector3.ONE * 1.7
	arme.rotation = Vector3(PI * 0.5 - 0.12, 0.4, 0)
	arme.position = Vector3(0, 2.5, 0)
	var t := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	q.center_offset = Vector3(0, 0.5, 0)
	t.mesh = q
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/balise.gdshader")
	sm.set_shader_parameter("teinte", col)
	sm.set_shader_parameter("hauteur", 11.0)
	sm.set_shader_parameter("force", 0.7)
	t.material_override = sm
	t.custom_aabb = AABB(Vector3(-4, 0, -4), Vector3(8, 12, 8))
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(t)
	var o := OmniLight3D.new()
	o.light_color = col
	o.light_energy = 3.0
	o.omni_range = 9.0
	o.shadow_enabled = false
	n.add_child(o)
	o.position = Vector3(0, 2.0, 0)
	n.set_meta("arme", arme)


## Ceux de la ville du dessous : une place par quartier, une fois la ville bâtie
func _choisir_en_bas() -> void:
	_bas_pret = true
	var e: Envers = monde.envers
	var rng := RandomNumberGenerator.new()
	rng.seed = monde.gen.graine + 77
	var places: Array = e.cite.places.duplicate()
	var pris: Array[Vector3] = []
	for x in Armes.RELIQUES:
		if not (x.ou as String).begins_with("ville"):
			continue
		for essai in 80:
			var p := e.to_global(_sur_trottoir(places[rng.randi() % places.size()][0]))
			if p.distance_to(e.cab_depart.global_position) > 160.0 and pris.all(func(q: Vector3) -> bool: return q.distance_to(p) > 220.0) and p.distance_to(e.rondes.repaires.colosse) > 80.0 and p.distance_to(e.rondes.repaires.dragon) > 100.0:
				pris.append(p)
				plantees[x.nom] = [p, null, false]
				break


## Jamais au milieu d'une rue (les voitures s'y arrêteraient) : sur le trottoir de l'avenue la plus proche, loin des carrefours
static func _sur_trottoir(p: Vector3) -> Vector3:
	var v := Plan.ville(p.x, p.z)
	if v < 0:
		return p
	var l := Plan.local(v, p.x, p.z)
	var av: Array = Plan.VILLES[v][3]
	var a: Array = av[0]
	for x: Array in av:
		if absf(float(x[0]) - l.x) < absf(float(a[0]) - l.x):
			a = x
	var k := clampf(floorf(-l.y / Plan.RANG), 0.0, Plan.rangs(v) - 1.0)
	return Plan.en(v, float(a[0]) + (1.0 if l.x >= float(a[0]) else -1.0) * (float(a[1]) * 0.5 - float(a[2]) * 0.5), -(k + 0.5) * Plan.RANG, Plan.BORD)


func _en_bas(nom: String) -> bool:
	return Armes.RELIQUES.any(func(x: Dictionary) -> bool: return x.nom == nom and (x.ou as String).begins_with("ville"))


func _process(dt: float) -> void:
	for x in plantees.values():
		if is_instance_valid(x[1]):
			(x[1].get_meta("arme") as Node3D).rotation.y += dt * 0.5
	_t -= dt
	if _t > 0.0 or monde == null or monde.heros == null or monde.combat == null or monde.libre:
		return
	_t = 0.4
	if monde.en_bas and not _bas_pret and monde.envers.construit and monde.envers.cite and monde.envers.rondes:
		_choisir_en_bas()
	var h: Vector3 = monde.heros.global_position
	for nom in plantees:
		var x: Array = plantees[nom]
		var ici: bool = _en_bas(nom) == monde.en_bas and Arene.dedans == null and not prise(nom)
		var d := h.distance_to(x[0])
		if ici and d < 170.0 and not is_instance_valid(x[1]):
			_planter(nom)
		elif is_instance_valid(x[1]) and (not ici or d > 200.0):
			x[1].queue_free()
			x[1] = null
		if ici and d < 60.0 and not x[2]:
			x[2] = true
			_garder(x[0])


## Une petite troupe et son chef veillent sur l'arme
func _garder(p: Vector3) -> void:
	if monde.en_bas:
		var r: Rondes = monde.envers.rondes
		if r.actif and Reseau.dirige_zone(1):
			for k in 3:
				var q := p + Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 3.0) * 4.0
				q.y = Danger.sol(q.x, q.z) + 0.15
				r.apparaitre(["milicien", "limier", "tisseuse"][k], q, r.niveau(p), 24.0, "chef" if k == 0 else "")
		return
	var m: Menaces = monde.menaces
	if not m.actif or not Reseau.dirige_zone(0):
		return
	var t: Array = Menaces.TABLE[m.gen.biome_en(p.x, p.z)]
	var esp: String = t[randi() % t.size()][0]
	for k in 3:
		var q := p + Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 3.0) * 4.5
		if m.gen.hauteur(q.x, q.z) > GenMonde.NIVEAU_EAU + 0.3:
			m._file.append([esp, q, m.niveau(p) + 1, 20.0, "chef" if k == 0 else ""])


# ---------------------------------------------------------------- agir

func _arme_ici() -> String:
	for nom in plantees:
		if is_instance_valid(plantees[nom][1]) and (plantees[nom][0] as Vector3).distance_to(monde.heros.global_position) < 3.4 and not prise(nom):
			return nom
	return ""


func _mine_ici() -> String:
	if not monde.en_bas:
		for id in lieux:
			if seuil(id).distance_to(monde.heros.global_position) < 3.6:
				return id
	return ""


func invite() -> String:
	if monde.combat.pv <= 0.0 or Arene.dedans:
		return ""
	if _arme_ici() != "":
		return "%s : ARRACHER L'ARME DU ROCHER" % Touches.nom("agir")
	var id := _mine_ici()
	if id != "":
		var f := fiche_de(id)
		return "%s : DESCENDRE DANS « %s »   (NIVEAU %d)" % [Touches.nom("agir"), String(f.nom).to_upper(), f.niveau]
	return ""


func agir() -> bool:
	if Arene.dedans or monde.envers.occupe or monde.heros.fige:
		return false
	var nom := _arme_ici()
	if nom != "":
		var x: Array = plantees[nom]
		x[1].queue_free()
		x[1] = null
		monde.ecran.secousse(0.4)
		monde.combat.trouver("arme:" + nom)
		return true
	var id := _mine_ici()
	if id != "":
		descendre(id)
		return true
	return false


func descendre(id: String) -> Mine:
	var a := Mine.new()
	a.id = id
	a.fiche = fiche_de(id)
	a.numero = LISTE.find(a.fiche)
	a.monde = monde
	a.heros = monde.heros
	a._ouvrir()
	return a
