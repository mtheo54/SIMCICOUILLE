class_name Boss
extends Monstre
## Les gros boss du monde, un par biome. Chacun dort dans son repaire (scripts/monde/repaires.gd), se réveille quand le
## héros approche, enchaîne des attaques annoncées au sol, s'enrage à mi-vie. Ici : le socle commun et les boss à pattes
## (roi gobelin, Vieux Chêne, yéti, kitsune). Le ryū et le ver sont dans boss_chaine.gd, l'hydre dans boss_hydre.gd.

signal reveille(b: Boss)
signal enrage(b: Boss)

const B := GenMonde.B
## geant : échelle du boss (corps, allonge, distances) ; lourd : lenteur de ses gestes
## taille : [rayon, hauteur] du corps avant agrandissement ; niveau conseillé et niveau du boss dans son repaire
const FICHES := {
	"roi_gobelin": {"geant": 4.0, "lourd": 1.4, "nom": "Grosh", "titre": "Roi des gobelins", "biome": B.PRAIRIE, "niveau": 4, "pv": 950.0, "vitesse": 4.4, "degats": 17.0, "taille": [1.5, 5.4], "xp": 320.0,
		"couleur": Color(0.4, 0.85, 0.25), "decor": "totem_gobelin", "attaques": {"massue": 2.0, "saut": 2.1, "horde": 1.8, "toupie": 3.4}},
	"chene": {"geant": 3.8, "lourd": 1.5, "nom": "Vieux Chêne", "titre": "Colère de la forêt", "biome": B.FORET, "niveau": 6, "pv": 1250.0, "vitesse": 2.6, "degats": 19.0, "taille": [1.6, 7.5], "xp": 480.0,
		"couleur": Color(0.95, 0.5, 0.1), "decor": "arbre_mort", "attaques": {"poing": 2.0, "racines": 2.6, "glands": 2.4, "ronces": 2.8}},
	"hydre": {"geant": 3.4, "lourd": 1.4, "nom": "Hydre", "titre": "Celle qui repousse", "biome": B.MARAIS, "niveau": 8, "pv": 1500.0, "vitesse": 1.6, "degats": 18.0, "taille": [2.6, 3.4], "xp": 700.0,
		"couleur": Color(0.6, 0.95, 0.15), "decor": "os_geant", "attaques": {}},
	"ver": {"geant": 3.0, "lourd": 1.4, "nom": "Gueule-des-sables", "titre": "L'appétit du désert", "biome": B.DESERT, "niveau": 10, "pv": 1650.0, "vitesse": 11.0, "degats": 22.0, "taille": [1.6, 3.0], "xp": 950.0,
		"couleur": Color(0.95, 0.7, 0.3), "decor": "os_geant", "attaques": {}},
	"yeti": {"geant": 4.4, "lourd": 1.45, "nom": "Yéti", "titre": "Le blizzard qui marche", "biome": B.TOUNDRA, "niveau": 12, "pv": 1650.0, "vitesse": 4.8, "degats": 23.0, "taille": [1.5, 4.8], "xp": 1200.0,
		"couleur": Color(0.45, 0.85, 1.0), "decor": "pic_glace", "attaques": {"poings": 1.9, "saut": 2.1, "rocher": 2.0, "souffle": 3.4, "pics": 2.2}},
	"kitsune": {"geant": 3.7, "lourd": 1.2, "nom": "Kitsune", "titre": "Les neuf feux", "biome": B.ENCHANTEE, "niveau": 14, "pv": 1500.0, "vitesse": 7.5, "degats": 22.0, "taille": [1.2, 3.6], "xp": 1500.0,
		"couleur": Color(0.3, 0.95, 0.85), "decor": "torii_rouge", "attaques": {"ruee": 2.6, "feux": 3.6, "mirage": 2.2, "pluie": 3.2}},
	"ryu": {"geant": 3.0, "lourd": 1.45, "nom": "Kokuryū", "titre": "Le dragon noir", "biome": B.MONTAGNE, "niveau": 18, "pv": 2400.0, "vitesse": 15.0, "degats": 26.0, "taille": [1.4, 3.0], "xp": 3000.0,
		"couleur": Color(1.0, 0.1, 0.14), "decor": "torii_noir", "attaques": {}},
}
## les deux boss robots de la ville du dessous (scripts/robots) : hors des biomes, Rondes les place
const FICHES_BAS := {
	"colosse": {"geant": 3.2, "lourd": 1.25, "nom": "Kaitaï-09", "titre": "Le démolisseur", "niveau": 13, "pv": 1900.0, "vitesse": 2.7, "degats": 24.0, "taille": [1.25, 5.2], "xp": 1700.0,
		"couleur": Color(1.0, 0.55, 0.12), "attaques": {"poing": 2.6, "foreuse": 3.2, "fournaise": 4.4, "missiles": 3.2, "pietine": 2.0}},
	"dragon": {"geant": 3.2, "lourd": 1.35, "nom": "Tetsuryū", "titre": "Le dragon d'acier", "niveau": 20, "pv": 2700.0, "vitesse": 16.0, "degats": 27.0, "taille": [1.4, 3.0], "xp": 3600.0,
		"couleur": Color(0.5, 0.35, 1.0), "attaques": {}},
	# derrière les deux arches du monde du dessus (Surprises) : l'histoire ne les réclame pas
	"meduse": {"geant": 2.6, "lourd": 1.2, "nom": "La Dérivante", "titre": "La mer lui manque", "niveau": 15, "pv": 1700.0, "vitesse": 5.5, "degats": 23.0, "taille": [1.35, 4.5], "xp": 2000.0,
		"couleur": Color(0.55, 0.45, 1.0), "attaques": {"fouet": 2.9, "bulles": 3.2, "maree": 2.9, "pluie": 3.3}},
	"titan": {"geant": 3.4, "lourd": 1.4, "nom": "Basalte", "titre": "La montagne qui s'est levée", "niveau": 17, "pv": 2300.0, "vitesse": 3.4, "degats": 26.0, "taille": [1.4, 4.6], "xp": 2600.0,
		"couleur": Color(1.0, 0.84, 0.3), "attaques": {"poing": 2.0, "eboulis": 3.2, "failles": 2.6, "orage": 3.6}},
	# le boss secret : chez lui, quand on porte sa lanterne (Tournee, Envers.regarder)
	"lune": {"geant": 3.2, "lourd": 1.0, "nom": "Monsieur Lune", "titre": "Il ne dormait pas", "niveau": 25, "pv": 3000.0, "vitesse": 12.0, "degats": 19.0, "taille": [2.0, 6.0], "xp": 6000.0,
		"couleur": Color(0.82, 0.86, 0.98), "attaques": {}},
	# la fin de l'histoire (Trame), dans une arène à part (ArenaReveil)
	"reveil": {"geant": 1.9, "lourd": 1.0, "nom": "Le Réveil", "titre": "Celui qui sonne depuis cent ans", "niveau": 22, "pv": 6500.0, "vitesse": 8.0, "degats": 25.0, "taille": [1.6, 3.4], "xp": 5000.0,
		"couleur": Color(1.0, 0.42, 0.16), "attaques": {}},
	# le deuxième secret (Cadran), dans son arène (ArenaSoleil)
	"soleil": {"geant": 2.5, "lourd": 1.0, "nom": "Monsieur Soleil", "titre": "Il ne s'est jamais couché", "niveau": 32, "pv": 60000.0, "vitesse": 11.0, "degats": 27.0, "taille": [1.1, 5.0], "xp": 12000.0,
		"couleur": Color(1.0, 0.78, 0.3), "attaques": {}},
	# derrière lui, celle qui le tenait (ArenaNuit) : le vrai dernier combat
	"nuit": {"geant": 1.9, "lourd": 1.0, "nom": "La Nuit blanche", "titre": "Elle n'a jamais montré que des images", "niveau": 36, "pv": 32000.0, "vitesse": 13.0, "degats": 30.0, "taille": [0.4, 1.8], "xp": 20000.0,
		"couleur": Color(0.86, 0.9, 1.0), "attaques": {}},
}
const COUCHE_CAMERA := 1 << 14            # la caméra bute contre le corps des géants au lieu d'y entrer
const VUE := 62.0                        # distance à laquelle il se réveille
const LAISSE := 150.0                    # au-delà il renonce, rentre et récupère
const PARADES_EPUISE := 3                # 3 parades nettes : le boss s'épuise, puis entre brièvement en rage
const DUREE_EPUISE := 2.4
const DUREE_RAGE_PARADE := 2.8
const RAGE_PARADE_MULT := 1.5
const MULT_FAIBLE := 1.45                # dégâts ×1,45 sur une faiblesse élémentaire (style Elden Ring / Pokémon)
const MULT_RESISTE := 0.6                # dégâts ×0,6 sur une résistance élémentaire
const AFFINITES_BOSS := {
	"roi_gobelin": {"faible": ["feu", "lumiere"], "resiste": ["terre", "sang"]},
	"chene": {"faible": ["feu", "vent"], "resiste": ["terre", "glace", "foudre"]},
	"hydre": {"faible": ["feu", "foudre"], "resiste": ["glace", "sang"]},
	"ver": {"faible": ["glace", "vent"], "resiste": ["feu", "terre"]},
	"yeti": {"faible": ["feu", "lumiere"], "resiste": ["glace", "vent"]},
	"kitsune": {"faible": ["glace", "vide"], "resiste": ["feu", "arcane"]},
	"ryu": {"faible": ["lumiere", "glace"], "resiste": ["feu", "vide"]},
	"colosse": {"faible": ["foudre", "vide"], "resiste": ["feu", "terre", "sang"]},
	"dragon": {"faible": ["foudre", "lumiere"], "resiste": ["feu", "terre", "sang"]},
	"meduse": {"faible": ["foudre", "terre"], "resiste": ["glace", "lune"]},
	"titan": {"faible": ["glace", "vent", "vide"], "resiste": ["feu", "terre", "foudre"]},
	"lune": {"faible": ["lumiere", "feu"], "resiste": ["lune", "vide", "glace"]},
	"reveil": {"faible": ["foudre", "vide"], "resiste": ["terre", "sang"]},
	"soleil": {"faible": ["vide", "glace", "lune"], "resiste": ["feu", "lumiere"]},
	"nuit": {"faible": ["lumiere", "feu"], "resiste": ["vide", "lune", "arcane"]},
}

var fiche := {}
var forme := 1                           # il revient plus gros après chaque défaite (Formes)
var etat := "dort"                       # dort, combat, agonie
var fureur := false
var _parades_subies := 0
var _epuise_t := 0.0
var _rage_parade_t := 0.0
var _elem_msg_ms := 0
var attend := false                     # dans une arène : il dort tant que le héros n'a pas franchi le cercle
var porte := Callable()                 # dans le monde, seul : près de lui, on peut le défier dans son arène (Arene.seuil) au lieu d'un combat sur place
var action := ""
var _at := 0.0                           # temps dans l'action
var _ad := 1.0
var _attente := 1.5                      # avant la prochaine attaque
var _derniere := ""
var _marques := {}                       # événements déjà déclenchés dans l'action
var _but := Vector3.ZERO
var _orbes: Array = []
var _fin_t := 0.0
var _g := 1.0                            # échelle du corps
var _z := 1.0                            # échelle des zones au sol : moins que le corps, pour rester esquivables
var _l := 1.0                            # lenteur
var _phase := 0.0                        # avancée de la marche
var _t_phase := 0.0
var _cote := 0.0


static func fiche_de(esp: String) -> Dictionary:
	if Olympiens.existe(esp):
		return Olympiens.fiche(esp)
	return FICHES[esp] if FICHES.has(esp) else FICHES_BAS[esp]


## Multiplicateur élémentaire du boss : 1,45 si faible, 0,6 si résistant, 1,0 sinon
static func mult_element(esp: String, elem: String) -> float:
	if elem == "" or not AFFINITES_BOSS.has(esp):
		return 1.0
	var a: Dictionary = AFFINITES_BOSS[esp]
	if elem in a.faible:
		return MULT_FAIBLE
	if elem in a.resiste:
		return MULT_RESISTE
	return 1.0


static func creer(esp: String) -> Boss:
	match esp:
		"colosse":
			return BossColosse.new()
		"lune":
			return BossLune.new()
		"reveil":
			return BossReveil.new()
		"soleil":
			return BossSoleil.new()
		"nuit":
			return BossNuit.new()
		"ryu", "ver", "dragon":
			return BossChaine.new()
		"hydre":
			return BossHydre.new()
		"roi_gobelin":
			return BossGobelin.new()
		"titan":
			return BossTitan.new()
		"meduse":
			return BossMeduse.new()
	return Boss.new()


func preparer(esp: String, niv: int, j: Node3D) -> void:
	espece = esp
	fiche = Formes.fiche(esp, forme).duplicate()
	_g = fiche.geant
	_l = fiche.lourd
	_z = minf(1.0 + (_g - 1.0) * 0.4, 2.7)   # au-delà, les zones ne laisseraient plus de place
	fiche.taille = [float(fiche.taille[0]) * _g, float(fiche.taille[1]) * _g]
	joueur = j
	hostile = true
	niveau = niv
	specialite = "batisseur"
	pv_max = round(float(fiche.pv) * (1.0 + 0.25 * (niv - 1)) * float(Difficulte.d().vie) * Rapide.pour(esp))
	pv = pv_max
	_vitesse = float(fiche.vitesse) * sqrt(_g)
	_degats = float(fiche.degats) * Difficulte.degats(niv)
	_xp = float(fiche.xp) * float(Difficulte.d().xp)
	collision_layer = COUCHE | COUCHE_CAMERA
	collision_mask = 1
	floor_max_angle = deg_to_rad(65.0)
	floor_snap_length = _g
	ragdoll = Ragdoll.new(null, self)
	_monter()
	if forme >= 2 and not espece in ["roi_gobelin", "titan"]:
		_habiller_forme()
	_t = randf() * 10.0
	add_to_group("cibles")
	add_to_group("monstres")


## Le corps : ici un pantin et une capsule
func _monter() -> void:
	var r: float = fiche.taille[0]
	var h: float = fiche.taille[1]
	_forme = CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = r
	c.height = maxf(h, r * 2.0)
	_forme.shape = c
	_forme.position.y = c.height * 0.5
	add_child(_forme)
	_modeler()


func _modeler() -> void:
	pantin = Pantin.new()
	add_child(pantin)
	pantin.charger(espece, true, "res://assets/arsenal/lowpoly/boss", 0.075 / (_g * 0.6))
	pantin.scale = Vector3.ONE * _g


## Habillage visuel évolutif des formes II -> V pour tous les autres boss (teinte + armure/pics + couronne + anneaux + ailes)
func _habiller_forme() -> void:
	var c: Color = fiche.couleur
	var teinte_k := clampf(0.22 + 0.14 * float(forme - 2), 0.22, 0.65)
	var em_k := 0.15 * float(forme - 1)
	# 1. Teinte évolutive des matériaux du modèle vers la couleur de la forme
	for mi in find_children("*", "MeshInstance3D", true, false):
		var m_inst := mi as MeshInstance3D
		if m_inst.mesh == null:
			continue
		for s in m_inst.mesh.get_surface_count():
			var src := m_inst.get_active_material(s)
			if src is StandardMaterial3D:
				var m := (src as StandardMaterial3D).duplicate() as StandardMaterial3D
				m.albedo_color = m.albedo_color.lerp(c, teinte_k)
				if forme >= 3:
					m.emission_enabled = true
					m.emission = c
					m.emission_energy_multiplier = maxf(m.emission_energy_multiplier, em_k)
				m_inst.set_surface_override_material(s, m)
	# 2. Ornements 3D cumulatifs (façon Grosh) ancrés sur le corps du boss
	var ancre: Node3D = pantin if pantin != null else self
	var h_corps := float(fiche.taille[1]) / maxf(_g, 1.0)
	var r_corps := float(fiche.taille[0]) / maxf(_g, 1.0)
	var m_armure := StandardMaterial3D.new()
	m_armure.albedo_color = c.darkened(0.35) if forme < 4 else Color(0.95, 0.78, 0.28).lerp(c, 0.35)
	m_armure.metallic = 0.65
	m_armure.roughness = 0.28
	var m_lum := Vfx.mat_lumiere(c, 2.2 + 0.5 * float(forme - 2))
	var orn := Node3D.new()
	ancre.add_child(orn)
	# Forme II+ : épaulettes / plaques d'armure + pointes latérales
	for sx: float in [-1.0, 1.0]:
		var ep := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(r_corps * 0.55, r_corps * 0.38, r_corps * 0.65)
		ep.mesh = bm
		ep.material_override = m_armure
		ep.position = Vector3(sx * r_corps * 0.92, h_corps * 0.66, 0.0)
		ep.rotation = Vector3(0, 0, sx * -0.35)
		orn.add_child(ep)
		var pic := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.02
		cm.bottom_radius = r_corps * 0.16
		cm.height = r_corps * 0.75
		cm.radial_segments = 6
		pic.mesh = cm
		pic.material_override = m_lum
		pic.position = Vector3(sx * r_corps * 1.08, h_corps * 0.80, 0.0)
		pic.rotation = Vector3(0, 0, sx * -0.65)
		orn.add_child(pic)
	# Forme III+ : couronne de cornes lumineuses + anneau orbital
	if forme >= 3:
		for k in 5:
			var a := (float(k) - 2.0) * 0.48
			var corne := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.02
			cm.bottom_radius = r_corps * 0.11
			cm.height = r_corps * (0.55 + 0.15 * float(forme - 2))
			cm.radial_segments = 6
			corne.mesh = cm
			corne.material_override = m_lum
			corne.position = Vector3(sin(a) * r_corps * 0.45, h_corps * 0.96, cos(a) * r_corps * 0.35)
			corne.rotation = Vector3(cos(a) * 0.25, 0, -sin(a) * 0.35)
			orn.add_child(corne)
		var anneau := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r_corps * 1.15
		tm.outer_radius = r_corps * 1.28
		anneau.mesh = tm
		anneau.material_override = m_lum
		anneau.position = Vector3(0, h_corps * 0.62, 0)
		anneau.rotation = Vector3(0.28, 0, 0.18)
		orn.add_child(anneau)
	# Forme IV+ : 4 orbes élémentaires en couronne autour du boss
	if forme >= 4:
		for k in 4:
			var a := float(k) * TAU / 4.0
			var orbe := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = r_corps * 0.18
			sm.height = r_corps * 0.36
			sm.radial_segments = 8
			sm.rings = 4
			orbe.mesh = sm
			orbe.material_override = m_lum
			orbe.position = Vector3(cos(a) * r_corps * 1.35, h_corps * 0.72, sin(a) * r_corps * 1.35)
			orn.add_child(orbe)
	# Forme V (ultime) : grandes ailes d'énergie dans le dos + double halo royal
	if forme >= 5:
		for sx: float in [-1.0, 1.0]:
			for k in 3:
				var aile := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(r_corps * (1.5 - 0.25 * float(k)), r_corps * 0.16, r_corps * 0.08)
				aile.mesh = bm
				aile.material_override = m_lum
				aile.position = Vector3(sx * r_corps * (1.25 - 0.12 * float(k)), h_corps * (0.86 - 0.18 * float(k)), -r_corps * 0.55)
				aile.rotation = Vector3(0.15, sx * 0.35, sx * (0.42 - 0.22 * float(k)))
				orn.add_child(aile)
		var halo := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r_corps * 0.72
		tm.outer_radius = r_corps * 0.84
		halo.mesh = tm
		halo.material_override = Vfx.mat_lumiere(Color(1.0, 0.88, 0.35), 3.8)
		halo.position = Vector3(0, h_corps * 1.12, 0)
		orn.add_child(halo)


## Ce que montre sa barre : [part de la barre en cours, nombre de barres, barres restantes]
func barres() -> Array:
	return [pv / pv_max, 1, 1]


# ---------------------------------------------------------------- coups reçus

func milieu() -> Vector3:
	return global_position + Vector3.UP * float(fiche.taille[1]) * 0.5


## La surface du corps, au plus près de p
func point_proche(p: Vector3) -> Vector3:
	var r: float = fiche.taille[0]
	var h: float = fiche.taille[1]
	var a := global_position + Vector3.UP * clampf(p.y - global_position.y, r, maxf(h - r, r))
	return a + (p - a).limit_length(r)


func subir(degats: float, _impulsion: Vector3, point := Vector3.INF) -> void:
	if mort or degats <= 0.0:
		return
	if Reseau.coup(self, degats, _impulsion, point):
		return
	if etat == "dort":
		if attend:
			return
		if porte.is_valid():
			porte.call()                     # le frapper dans son sommeil ne l'éveille pas : il faut le défier (Arene.seuil)
			return
		_reveil()
	degats *= _fragilite() * force * faiblesse()
	# Écart de niveau : un boss bien au-dessus du niveau du joueur (ex. niv 40+ face à un niv 15) résiste bien mieux
	if joueur and joueur is Heros and (joueur as Heros).combat:
		var ecart := niveau - (joueur as Heros).combat.niveau_heros()
		if ecart >= 8:
			degats *= clampf(1.0 - 0.028 * float(ecart - 7), 0.30, 1.0)
	var elem := Sorts.element_courant
	var k_el := mult_element(espece, elem)
	if k_el != 1.0:
		degats *= k_el
		var maintenant := Time.get_ticks_msec()
		if maintenant - _elem_msg_ms > 2200:
			_elem_msg_ms = maintenant
			var nom_el := String(Runes.ELEMENTS[elem].nom) if Runes.ELEMENTS.has(elem) else elem
			if k_el > 1.0:
				Vfx.gerbe(get_parent(), point if point != Vector3.INF else milieu(), "etincelles", 26, 1.4, Color(1.0, 0.9, 0.35))
				if magie and magie.arene:
					magie.arene.message("FAIBLESSE (%s) ! ×1,45" % nom_el, Color(1.0, 0.9, 0.32))
			elif magie and magie.arene:
				magie.arene.message("RÉSISTE (%s) ×0,6" % nom_el, Color(0.68, 0.72, 0.8))
	if degats <= 0.0:
		return
	pv -= degats
	touche.emit(self, degats)
	get_tree().call_group("joueur", "credit_degats", minf(degats, maxf(pv + degats, 0.0)))
	_cumul += degats
	if _t_chiffre <= 0.0 or degats >= 60.0:
		var ou := milieu()
		if point != Vector3.INF:
			ou = point_proche(point)
		Vfx.nombre(get_parent(), ou + Vector3.UP * 0.8, _cumul)
		_cumul = 0.0
		_t_chiffre = 0.3
	_clignoter()
	if pv <= 0.0:
		succomber()
	elif not fureur and pv < pv_max * 0.5:
		enrager()


func succomber() -> void:
	mort = true
	etat = "agonie"
	_fin_t = 0.0
	action = ""
	_lacher_orbes()
	vaincu.emit(self)
	_cri_boss(0.8)


func enrager() -> void:
	if fureur:
		return
	Reseau.retenir(self, "enrager")         # les autres doivent le savoir avant l'attaque qui suit
	fureur = true
	_attente = 1.6
	_cri = 1.4
	action = ""
	_lacher_orbes()
	enrage.emit(self)
	_cri_boss(1.25)
	Vfx.onde(get_parent(), global_position + Vector3.UP * 0.5, fiche.couleur, 16.0 * _z, 0.6)


func clignoter() -> void:
	_clignoter()


func _fragilite() -> float:
	return 1.45 if _epuise_t > 0.0 else 1.0


func _mult_vitesse_parade() -> float:
	return RAGE_PARADE_MULT if _rage_parade_t > 0.0 else 1.0


func _mult_degats_parade() -> float:
	return RAGE_PARADE_MULT if _rage_parade_t > 0.0 else 1.0


## Une attaque du boss a été parée net : au bout de 3 parades, il s'épuise puis entre brièvement en rage (×1,5 vitesse et dégâts)
func etre_pare() -> void:
	if mort or etat != "combat" or _epuise_t > 0.0:
		return
	_parades_subies += 1
	_coup = 0.2
	if _parades_subies >= PARADES_EPUISE:
		_parades_subies = 0
		_epuiser_parade()


func _epuiser_parade() -> void:
	_epuise_t = DUREE_EPUISE
	_rage_parade_t = 0.0
	action = ""
	_lacher_orbes()
	_attente = 0.4
	Vfx.onde(get_parent(), milieu(), Color(1.0, 0.85, 0.45), 7.0 * _z, 0.35)
	Vfx.gerbe(get_parent(), milieu(), "etincelles", 45, 1.8 * _z)
	Bruits.jouer(self, "metal", milieu(), 0.6, 8.0)
	if magie and magie.arene:
		magie.arene.hitstop(0.12)
		magie.arene.message("%s ÉPUISÉ !" % String(fiche.get("nom", "Boss")).to_upper(), Color(1.0, 0.85, 0.35))


func _activer_rage_parade() -> void:
	_rage_parade_t = DUREE_RAGE_PARADE
	Vfx.onde(get_parent(), milieu(), Color(1.0, 0.28, 0.14), 10.0 * _z, 0.45)
	_cri_boss(1.15)
	if magie and magie.arene:
		magie.arene.message("%s EN RAGE !" % String(fiche.get("nom", "Boss")).to_upper(), Color(1.0, 0.38, 0.2))


func _clignoter() -> void:
	pantin.flash(0.06)
	_coup = 0.2


func projeter(_i: Vector3) -> void:
	pass


func attirer(v: Vector3) -> void:
	_poussee += v * 0.08


## Un boss ne s'endort pas : il somnole un instant
func endormir(dose: float) -> void:
	geler(dose * 1.6)


func geler(t: float) -> void:
	_gel = maxf(_gel, t * 0.18)


## Trop lourd pour s'envoler, trop fier pour danser : il perd juste un instant
func envoler(t: float, _h := 2.6) -> void:
	geler(t)


func danser(t: float) -> void:
	geler(t)


func _rayon() -> float:
	return fiche.taille[0]


# ---------------------------------------------------------------- vie du boss

func _reveil() -> void:
	etat = "combat"
	alerte = true
	_attente = 2.0
	_cri = 1.6
	reveille.emit(self)
	_cri_boss(1.0)


func _cri_boss(h: float) -> void:
	if not is_inside_tree():
		return
	Bruits.jouer(self, "rugit", milieu(), 0.72 * h * float({"roi_gobelin": 1.5, "chene": 0.8, "yeti": 1.2, "kitsune": 2.2, "ryu": 0.75, "ver": 0.65, "hydre": 1.1, "dragon": 0.62, "lune": 0.6}.get(espece, 0.8)))
	_trembler(1.0, joueur.global_position if joueur else global_position)


func _trembler(k: float, p := Vector3.INF) -> void:
	if magie and magie.arene:
		magie.arene.secousse(k, p if p != Vector3.INF else global_position)


func _dormir() -> void:
	etat = "dort"
	alerte = false
	fureur = false
	action = ""
	pv = pv_max
	_lacher_orbes()
	global_position = maison


## Vrai une seule fois dans l'action, dès que t est atteint
func _passe(t: float) -> bool:
	if _at < t or _marques.has(t):
		return false
	_marques[t] = true
	return true


func _physics_process(dt: float) -> void:
	_t += dt / _l
	_t_chiffre -= dt
	_coup = maxf(_coup - dt, 0.0)
	if etat == "agonie":
		_agonie(dt / _l)
		return
	if joueur == null:
		return
	var e := joueur.global_position - global_position
	var plat := Vector2(e.x, e.z).length()
	if etat == "dort":
		_sommeil(dt)
		var de_chez_lui := joueur.global_position - maison
		if not attend and not aveugle and Vector2(de_chez_lui.x, de_chez_lui.z).length() < VUE and absf(de_chez_lui.y) < 30.0 and Reseau.dirige(self):
			if porte.is_valid():
				porte.call()
			elif not Reseau.actif:             # à plusieurs, c'est le premier coup qui le réveille
				_reveil()
		return
	if (aveugle or joueur.global_position.distance_to(maison) > LAISSE) and Reseau.dirige(self):
		_dormir()
		return
	_cri = maxf(_cri - dt / _l, 0.0)
	if _rage_parade_t > 0.0:
		_rage_parade_t = maxf(_rage_parade_t - dt, 0.0)
	if _epuise_t > 0.0:
		_epuise_t -= dt
		_physique(dt, Vector3.ZERO)
		if pantin:
			pantin.tic(dt)
			PosesBoss.animer(self, 0.0)
		if _epuise_t <= 0.0:
			_activer_rage_parade()
		return
	if _gel > 0.0:
		_gel -= dt
		dt *= 0.3                           # le gel ne fait que le ralentir
	_vivre(dt, e, plat)


func _sommeil(dt: float) -> void:
	_physique(dt, Vector3.ZERO)
	pantin.tic(dt)
	PosesBoss.animer(self, 0.0)


func _choisir(l: Array) -> String:
	var c := l.filter(func(x): return x != _derniere)
	return c[randi() % c.size()] if not c.is_empty() else l[0]


func _commencer(a: String, d := 0.0) -> void:
	if not self is BossChaine and Reseau.retenir(self, "_commencer", [a, d]):
		return
	action = a
	_derniere = a
	_at = 0.0
	_ad = d if d > 0.0 else float(fiche.attaques.get(a, 2.0))
	_marques.clear()
	_a_touche = false
	_but = joueur.global_position
	_dir = Vector3(_but.x - global_position.x, 0, _but.z - global_position.z).normalized()


func _vivre(dt: float, e: Vector3, plat: float) -> void:
	var vers := Vector3(e.x, 0, e.z).normalized() if plat > 0.05 else Vector3.ZERO
	var v := Vector3.ZERO
	var mv := _mult_vitesse_parade() * (1.0 + 0.12 * float(forme - 1))
	var allure := dt / _l * (1.2 if fureur else 1.0) * mv
	if _cri > 0.0:
		_dir = vers
	elif action != "":
		_at += allure
		if action in ["onde_croix", "assaut_triple", "pluie_etoilee", "cataclysme"]:
			v = _attaque_forme(vers, plat)
		else:
			v = call("_" + espece, vers, plat)
		if _at >= _ad:
			action = ""
			_attente = randf_range(0.5, 1.1) * (0.6 if fureur else 1.0) / (mv * (1.0 + 0.18 * float(forme - 1)))
	else:
		_attente -= dt * mv
		_dir = vers
		v = vers * _vitesse * (1.25 if fureur else 1.0) * mv if plat > _rayon() + 7.0 else Vector3.ZERO
		if espece == "kitsune" and plat < 26.0:
			v = (vers.cross(Vector3.UP) * (1.0 if fmod(_t, 9.0) < 4.5 else -1.0) + vers * clampf((plat - 17.0) * 0.2, -1.0, 1.0)).normalized() * _vitesse * mv
		if _attente <= 0.0:
			var l: Array = fiche.attaques.keys()
			if plat > _rayon() + 9.0:
				l = l.filter(func(x): return not x in ["massue", "poing", "poings", "souffle"])
			_commencer(_choisir(l))
	# il ne quitte pas son repaire et ne va pas dans l'eau
	var pas := global_position + v.normalized() * (_rayon() + 2.0)
	if monde and v != Vector3.ZERO and (monde.hauteur(pas.x, pas.z) < GenMonde.NIVEAU_EAU + 0.2 or Vector2(pas.x - maison.x, pas.z - maison.z).length() > 34.0):
		v = Vector3.ZERO
	_physique(dt, v)
	if _dir != Vector3.ZERO:
		pantin.rotation.y = lerp_angle(pantin.rotation.y, atan2(_dir.x, _dir.z), 1.0 - exp(-dt * 6.0 / _l))
	pantin.tic(dt)
	PosesBoss.animer(self, Vector2(velocity.x, velocity.z).length())


## Sur une pente, un corps aussi large repose sur son bord : on redescend le modèle jusqu'au sol, sous son centre
func _asseoir(n: Node3D, dt: float, garde := 0.0) -> void:
	var y := 0.0
	if not _vol_plane:
		y = clampf(Danger.sol(global_position.x, global_position.z) + garde - global_position.y, -1.2 * _g, 0.0)
	n.position.y = lerpf(n.position.y, y, 1.0 - exp(-dt * 8.0))


func _physique(dt: float, v: Vector3) -> void:
	if pantin:
		_asseoir(pantin, dt)
	_poussee = _poussee.move_toward(Vector3.ZERO, 12.0 * dt)
	velocity.x = v.x + _poussee.x
	velocity.z = v.z + _poussee.z
	if _vol_plane:
		return
	velocity.y = -1.0 if is_on_floor() else velocity.y - 24.0 * dt
	move_and_slide()


func _agonie(dt: float) -> void:
	_fin_t += dt
	PosesBoss.animer(self, 0.0)
	if fmod(_fin_t, 0.3) < dt:
		var q := milieu() + Vector3(randf_range(-1.5, 1.5), randf_range(-2, 2), randf_range(-1.5, 1.5)) * _g
		Vfx.boule(get_parent(), q, fiche.couleur, 1.4 * _g, 0.35)
		Bruits.jouer(self, "impact", q, randf_range(0.8, 1.3))
	if _fin_t > 2.2:
		_exploser()


func _exploser() -> void:
	set_physics_process(false)
	pantin.eclater(get_parent(), Vector3.UP * 4.0)
	_butin()
	queue_free()


## Celui qui conduisait un géant saute à terre, salue et s'en va (dernières formes)
func _descendre(n: Node3D, ech: float, pied: float) -> void:
	n.reparent(get_parent())
	n.scale = Vector3.ONE * ech
	var o := Danger.au_sol(n.global_position)
	var tw := n.create_tween()
	tw.tween_property(n, "global_position", o + Vector3.UP * pied, 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	for k in 8:
		var q := o + Vector3(0, pied, 1.1 * (k + 1))
		tw.tween_property(n, "global_position", q + Vector3.UP * 0.9, 0.16)
		tw.tween_property(n, "global_position", q, 0.16)


func _butin() -> void:
	var p := milieu()
	Vfx.boule(get_parent(), p, fiche.couleur, 7.0 * _z, 0.7)
	Vfx.gerbe(get_parent(), p, "etincelles", 90, 2.5 * _z, fiche.couleur)
	Vfx.onde(get_parent(), global_position + Vector3.UP * 0.4, fiche.couleur, 18.0 * _z, 0.9)
	Bruits.jouer(get_parent(), "boum", p)
	_trembler(1.0)
	if horde and horde.has_method("gemme"):
		for k in 12:
			var a := k * TAU / 12.0
			horde.gemme(Danger.au_sol(global_position + Vector3(cos(a), 0, sin(a)) * 2.0) + Vector3.UP, _xp / 12.0)


# ---------------------------------------------------------------- briques d'attaque

func _zone(p: Vector3, r: float, delai: float, k: float, fin := Callable(), haut := 1.5) -> void:
	var plancher := maxf(0.55 - 0.055 * float(forme - 1), 0.32)
	var k_niv := 1.0
	if joueur and joueur is Heros and (joueur as Heros).combat:
		var ecart := niveau - (joueur as Heros).combat.niveau_heros()
		if ecart >= 8:
			k_niv = 1.0 + minf(0.03 * float(ecart - 7), 0.65)
	Danger.zone(get_parent(), p, r * _z, maxf(delai * _l / ((1.15 if fureur else 1.0) * _mult_vitesse_parade() * (1.0 + 0.12 * float(forme - 1))), plancher), _degats * k * _mult_degats_parade() * k_niv, joueur, fin, haut)


## Attaques inédites débloquées par les formes avancées (II -> V) de tous les boss
func _attaque_forme(vers: Vector3, plat: float) -> Vector3:
	var c: Color = fiche.couleur
	match action:
		"onde_croix":
			# Croix d'ondes sismiques qui tourne d'un huitième de tour entre 2 salves
			for salve in 2:
				if _passe(0.35 + 0.95 * float(salve)):
					var ang0 := float(salve) * PI * 0.25
					_choc_sol(global_position, 3.6)
					for b in 4:
						var a := ang0 + float(b) * PI * 0.5
						var d := Vector3(cos(a), 0, sin(a))
						for s in range(1, 5):
							var q := Danger.au_sol(global_position + d * (float(s) * 5.2 * _z))
							_zone(q, 2.3, 0.72, 1.05, func(): _piques(q, 2.0, c, 5, 2.4, 0.5))
			return vers * _vitesse * 0.35
		"assaut_triple":
			# Trois ruées / chocs enchaînés directement sur le joueur
			for k in 3:
				var t0 := 0.18 + 0.68 * float(k)
				if _passe(t0):
					_but = joueur.global_position if joueur else global_position + vers * 8.0
					_dir = (_but - global_position).slide(Vector3.UP).normalized()
					var q := Danger.au_sol(_but)
					_zone(q, 3.1, 0.56, 1.15, func(): _choc_sol(q, 3.4))
					Bruits.jouer(self, "dash", milieu(), 0.75 + 0.1 * float(k), 5.0)
				if _at >= t0 and _at < t0 + 0.42:
					return _dir * _vitesse * 2.4
			return Vector3.ZERO
		"pluie_etoilee":
			# Barrage dense de zones ciblées autour du joueur + anneau extérieur
			for k in 6:
				if _passe(0.2 + 0.32 * float(k)):
					var base := joueur.global_position if joueur else global_position
					var off := Vector3(randf_range(-8.0, 8.0), 0, randf_range(-8.0, 8.0)) if k % 2 == 1 else Vector3.ZERO
					var q := Danger.au_sol(base + off)
					_zone(q, 2.6, 0.68, 1.1, func(): _choc_sol(q, 2.8))
			if _passe(1.75):
				for b in 8:
					var a := float(b) * TAU / 8.0
					var q := Danger.au_sol(global_position + Vector3(cos(a), 0, sin(a)) * (11.0 * _z))
					_zone(q, 2.8, 0.75, 1.25, func(): _piques(q, 2.2, c, 6, 3.0, 0.6))
			return vers * _vitesse * 0.45
		"cataclysme":
			# Forme V : double anneau alterné (intérieur -> extérieur -> intérieur) + onde finale
			if _passe(0.35):
				_cri_boss(1.2)
				for b in 8:
					var a := float(b) * TAU / 8.0
					var q := Danger.au_sol(global_position + Vector3(cos(a), 0, sin(a)) * (6.5 * _z))
					_zone(q, 3.1, 0.78, 1.25, func(): _choc_sol(q, 3.2))
			if _passe(1.25):
				for b in 10:
					var a := float(b) * TAU / 10.0
					var q := Danger.au_sol(global_position + Vector3(cos(a), 0, sin(a)) * (14.5 * _z))
					_zone(q, 3.3, 0.72, 1.35, func(): _piques(q, 2.6, c, 7, 3.4, 0.65))
			if _passe(2.15):
				var q := Danger.au_sol(joueur.global_position if joueur else global_position)
				_zone(q, 4.4, 0.65, 1.5, func(): _choc_sol(q, 5.2))
			return vers * _vitesse * (0.6 if plat > 10.0 else 0.2)
	return Vector3.ZERO


func _piques(p: Vector3, r: float, c: Color, n: int, haut: float, duree := 0.7) -> void:
	Danger.piques(get_parent(), p, r * _z, c, n, haut * _z, duree)


## Un coup balayé : à cette taille il ratisse aussi en hauteur
func _heurter(k: float, rayon: float, force := 5.0, _centre := Vector3.INF) -> bool:
	var j := victime()
	if _a_touche or j == null:
		return false
	var e := j.global_position - global_position
	if absf(e.y) > 1.2 * _g or Vector2(e.x, e.z).length() > rayon:
		return false
	_a_touche = true
	e.y = 0.0
	j.subir(_degats * k * _mult_degats_parade(), e.normalized() * force + Vector3.UP * force * 0.5)
	return true


## Un pied se pose : le sol tremble et la poussière vole, d'autant plus fort qu'on est près
func pas_lourd(cote: float) -> void:
	var p := Danger.au_sol(global_position + Vector3(_dir.z, 0, -_dir.x) * cote * _rayon() * 0.6)
	Vfx.gerbe(get_parent(), p + Vector3.UP * 0.4, "poussiere", 16, _g * 0.55)
	Bruits.jouer(self, "choc", p, 0.45, 3.0)
	_trembler(0.4, p)


## Onde de choc au sol : poussière, tremblement, bruit (r : rayon avant agrandissement)
func _choc_sol(p: Vector3, r: float) -> void:
	r *= _z
	Vfx.onde(get_parent(), p + Vector3.UP * 0.3, fiche.couleur, r * 1.3, 0.4)
	Vfx.gerbe(get_parent(), p + Vector3.UP * 0.3, "poussiere", 40, r * 0.45)
	Bruits.jouer(self, "choc", p, 0.5, 6.0)
	_trembler(0.75, p)


## Il saute sur le héros : t0 = départ, duree = temps de vol. Renvoie la vitesse au sol.
func _bondir(t0: float, duree: float, haut: float, rayon: float, k: float) -> Vector3:
	if _passe(t0):
		_but = Danger.au_sol(joueur.global_position)
		_bras = null
		_vol_plane = true
		_dir = Vector3(_but.x - global_position.x, 0, _but.z - global_position.z).normalized()
		_glisse = global_position
		_zone(_but, rayon, duree * (0.95 if fureur else 1.0) * 0.97, k, func(q: Vector3): _choc_sol(q, rayon))
		Bruits.jouer(self, "dash", global_position, 0.5, 4.0)
	if _vol_plane:
		var u := clampf((_at - t0) / duree, 0.0, 1.0)
		var p := _glisse.lerp(_but, u)
		p.y = lerpf(_glisse.y, _but.y, u) + sin(u * PI) * haut * _g
		global_position = p
		if u >= 1.0:
			_vol_plane = false
			velocity = Vector3.ZERO
			pantin.impact(-0.6)
	return Vector3.ZERO


func _lacher_orbes() -> void:
	_vol_plane = false
	for o in _orbes:
		if is_instance_valid(o):
			o.queue_free()
	_orbes.clear()


# ---------------------------------------------------------------- roi des gobelins

func _roi_gobelin(vers: Vector3, plat: float) -> Vector3:
	match action:
		"massue":
			if _passe(0.1):
				_zone(global_position + _dir * minf(plat, 4.2 * _g), 3.3, 0.85, 1.3, func(q: Vector3): _choc_sol(q, 3.0))
				if fureur:
					get_tree().create_timer(0.5).timeout.connect(func():
						if is_instance_valid(self) and not mort:
							_zone(joueur.global_position, 3.0, 0.8, 1.2, func(q: Vector3): _choc_sol(q, 3.0)))
		"saut":
			return _bondir(0.55, 0.95, 7.0, 5.0, 1.5)
		"horde":
			if _passe(0.7):
				Bruits.jouer(self, "rire", global_position, 0.6, 4.0)
				if Arene.dedans:                 # chez lui, il n'appelle personne : il jette son butin
					for i in (9 if fureur else 6):
						var p0 := milieu() + Vector3.UP * 0.5 * float(fiche.taille[1])
						var q0 := Danger.au_sol(joueur.global_position + (Vector3(randf_range(-9, 9), 0, randf_range(-9, 9)) if i else Vector3.ZERO))
						_zone(q0, 2.0, 1.1 + i * 0.1, 1.0, func(q: Vector3): _choc_sol(q, 1.8))
						Danger.tir(get_parent(), p0, Danger.cloche(p0, q0, (1.1 + i * 0.1) * _l), 0.0, null, Color(1.0, 0.8, 0.25), {"gravite": 18.0, "taille": 0.7, "vie": (1.15 + i * 0.1) * _l})
					return Vector3.ZERO
				var deja := 0
				for m in get_tree().get_nodes_in_group("monstres"):
					if m.has_meta("sbire") and not m.mort:
						deja += 1
				for i in clampi((5 if fureur else 3), 0, 6 - deja) if Reseau.dirige(self) else 0:
					var a := i * TAU / 5.0
					var g: Monstre = horde.apparaitre("gobelin", global_position + Vector3(cos(a), 0, sin(a)) * (_rayon() + 4.5), maxi(niveau - 2, 1), 0.0) if horde and horde.has_method("apparaitre") else null
					if g:
						g.set_meta("sanctuaire", true)
						g.set_meta("sbire", true)
						Vfx.gerbe(get_parent(), g.global_position, "poussiere", 14, 0.8)
		"toupie":
			if _at > 0.7 and _at < 2.9:
				if fmod(_at, 0.55) < 0.05:
					_a_touche = false
				_heurter(0.9, 3.2 * _g, 14.0)
				if fmod(_at, 0.3) < 0.02:
					Bruits.jouer(self, "lame", global_position, 0.45, 5.0)
				_dir = vers
				return vers * _vitesse * 1.25 if plat > 1.0 else Vector3.ZERO
	return Vector3.ZERO


# ---------------------------------------------------------------- Vieux Chêne

func _chene(_vers: Vector3, plat: float) -> Vector3:
	var brun := Color(0.3, 0.19, 0.1)
	match action:
		"poing":
			if _passe(0.1):
				_zone(global_position + _dir * minf(plat, 4.8 * _g), 3.4, 0.95, 1.4, func(q: Vector3): _choc_sol(q, 3.2))
		"racines":
			# trois lignes de racines courent vers le héros
			if _passe(0.6):
				Bruits.jouer(self, "craque", global_position, 0.5, 6.0)
				for l in ([-0.5, 0.0, 0.5] if not fureur else [-0.9, -0.45, 0.0, 0.45, 0.9]):
					for k in 7:
						var d := _dir.rotated(Vector3.UP, l)
						var p := global_position + d * (_rayon() + 1.5 + k * 2.9 * _z)
						_zone(p, 1.6, 0.6 + k * 0.13, 1.1, func(q: Vector3): _piques(q, 1.4, brun, 6, 2.2))
		"glands":
			for k in (6 if not fureur else 10):
				if _passe(0.5 + k * 0.15):
					var p0 := global_position + Vector3(randf_range(-2, 2), 7.0, randf_range(-2, 2)) * _g
					var but := Danger.au_sol(joueur.global_position + (Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)) * _z if k % 3 else Vector3.ZERO))
					_zone(but, 1.8, 1.3, 0.9, func(q: Vector3): _choc_sol(q, 1.5))
					Danger.tir(get_parent(), p0, Danger.cloche(p0, but, (1.13 if fureur else 1.3) * _l), 0.0, null, Color(0.95, 0.55, 0.15), {"gravite": 18.0, "taille": 0.36 * _g, "vie": 1.35 * _l})
		"ronces":
			# une cage de ronces se referme : il faut sortir par la brèche
			if _passe(0.5):
				var c := joueur.global_position
				var breche := randf() * TAU
				for k in 9:
					var a := breche + (k + 1) * TAU / 10.5
					_zone(c + Vector3(cos(a), 0, sin(a)) * 5.0 * _z, 1.7, 0.75, 0.9, func(q: Vector3): _piques(q, 1.5, brun, 7, 2.8, 1.4 * _l))
				_zone(c, 4.4, 1.9, 1.5, func(q: Vector3):
					_piques(q, 4.0, brun, 26, 3.0)
					_choc_sol(q, 4.0))
	return Vector3.ZERO


# ---------------------------------------------------------------- yéti

func _yeti(_vers: Vector3, plat: float) -> Vector3:
	var glace := Color(0.65, 0.9, 1.0)
	match action:
		"poings":
			for k in (3 if fureur else 2):
				if _passe(0.1 + k * 0.5):
					_dir = Vector3(joueur.global_position.x - global_position.x, 0, joueur.global_position.z - global_position.z).normalized()
					_zone(global_position + _dir * minf(plat, 3.8 * _g), 2.9, 0.7, 1.1, func(q: Vector3): _choc_sol(q, 2.6))
		"saut":
			return _bondir(0.5, 0.9, 8.0, 5.4, 1.5)
		"rocher":
			if _passe(0.95):
				var p0 := global_position + (Vector3.UP * 5.6 + _dir) * _g
				var but := Danger.au_sol(joueur.global_position)
				_zone(but, 3.2, 1.0, 1.4, func(q: Vector3):
					_choc_sol(q, 3.0)
					Vfx.gerbe(get_parent(), q, "glace", 60, 1.6 * _z, glace)
					for i in (8 if fureur else 5):
						var a := i * TAU / (8.0 if fureur else 5.0)
						Danger.tir(get_parent(), q + Vector3.UP * 0.9, Vector3(cos(a), 0, sin(a)) * 14.0, _degats * 0.5, joueur, glace, {"vie": 1.4, "taille": 0.4, "rayon": 1.0}))
				var bloc := MeshInstance3D.new()
				var s := SphereMesh.new()
				s.radius = 0.85 * _g
				s.height = 1.7 * _g
				s.radial_segments = 6
				s.rings = 3
				bloc.mesh = s
				var m := StandardMaterial3D.new()
				m.albedo_color = glace
				m.roughness = 0.2
				bloc.material_override = m
				Danger.tir(get_parent(), p0, Danger.cloche(p0, but, _l / (1.15 if fureur else 1.0)), 0.0, null, glace, {"gravite": 18.0, "taille": 0.9, "vie": 1.1 * _l, "modele": bloc, "tourne": 4.0})
		"souffle":
			# cône de blizzard qui suit le héros avec retard
			if _at > 0.8 and _at < 3.0:
				var but := joueur.global_position - global_position
				but.y = 0.0
				_dir = _dir.slerp(but.normalized(), 0.02).normalized()
				var bouche := global_position + (Vector3.UP * 3.6 + _dir * 1.4) * _g
				if fmod(_at, 0.1) < 0.034:
					for i in 2:
						var d := (_dir.rotated(Vector3.UP, randf_range(-0.28, 0.28)) * maxf(plat - 1.4 * _g, 3.0) + Vector3.DOWN * (3.6 * _g - 0.8 - joueur.global_position.y + global_position.y)).normalized()
						Danger.tir(get_parent(), bouche, d * 34.0, _degats * 0.17, joueur, glace, {"vie": 1.0, "taille": 0.75, "rayon": 1.2, "force": 2.0, "trainee": false})
				if _passe(0.8) or _passe(1.7):
					Bruits.jouer(self, "souffle_feu", bouche, 1.7)
		"pics":
			# des pics de glace en cercles qui s'éloignent
			if _passe(0.6):
				_choc_sol(global_position, 3.0)
				for c in 3:
					var n := 6 + c * 5
					for i in n:
						var a := i * TAU / n + c * 0.4
						_zone(global_position + Vector3(cos(a), 0, sin(a)) * (4.0 + c * 3.8) * _z, 1.45, 0.5 + c * 0.4, 1.0, func(q: Vector3): _piques(q, 1.1, glace, 5, 2.6))
	return Vector3.ZERO


# ---------------------------------------------------------------- kitsune

func _kitsune(vers: Vector3, _plat: float) -> Vector3:
	var feu: Color = fiche.couleur
	match action:
		"ruee":
			# trois traits de lumière d'affilée
			for k in (4 if fureur else 3):
				var t0 := 0.45 + k * 0.62
				if _passe(t0 - 0.35):
					_dir = Vector3(joueur.global_position.x - global_position.x, 0, joueur.global_position.z - global_position.z).normalized()
					_a_touche = false
					for i in 5:
						_zone(global_position + _dir * (_rayon() + i * 6.0), 1.8, 0.35, 0.0)
					Bruits.jouer(self, "dash", global_position, 1.5, 3.0)
				if _at > t0 and _at < t0 + 0.26:
					_heurter(1.2, _rayon() + 1.6, 12.0)
					Vfx.gerbe(get_parent(), global_position + Vector3.UP * 1.4, "magie", 8, 0.8 * _g, feu)
					return _dir * 95.0
			if fureur:
				_ad = 3.1
		"feux":
			# neuf feux tournent autour d'elle puis fusent l'un après l'autre
			if _passe(0.1):
				_lacher_orbes()
				for i in 9:
					var o := Danger.tir(get_parent(), global_position, Vector3.ZERO, _degats * 0.7, joueur, feu, {"vie": 9.0 * _l, "taille": 0.26 * _g, "rayon": 1.1, "trainee": false})
					o.set_physics_process(false)
					_orbes.append(o)
			for i in _orbes.size():
				var o = _orbes[i]
				if not is_instance_valid(o) or o.is_physics_processing():
					continue
				var a := i * TAU / 9.0 + _t * 2.2
				o.global_position = global_position + Vector3(cos(a) * 3.0, 3.0 + sin(a * 2.0) * 0.5, sin(a) * 3.0) * _g * Vector3(smoothstep(0.0, 0.7, _at), 1, smoothstep(0.0, 0.7, _at))
				if _at > 1.0 + i * (0.16 if fureur else 0.24):
					o.v = (joueur.global_position + Vector3.UP - o.global_position).normalized() * 24.0
					o.guide = 0.9
					o.vie = 2.4
					o.trainee = true
					o.set_physics_process(true)
					Bruits.jouer(self, "tir", o.global_position, 1.5)
		"mirage":
			if _passe(0.35):
				Vfx.gerbe(get_parent(), milieu(), "magie", 70, 1.8 * _g, feu)
				pantin.visible = false
				Bruits.jouer(self, "murmure", global_position, 0.8, 5.0)
			if _passe(0.8):
				var p := Danger.au_sol(joueur.global_position + vers.rotated(Vector3.UP, randf_range(-1.0, 1.0)) * (_rayon() + 6.5))
				if p.y > GenMonde.NIVEAU_EAU + 0.2 or monde == null:
					global_position = p + Vector3.UP * 0.2
				pantin.visible = true
				pantin.impact(0.5)
				Vfx.gerbe(get_parent(), milieu(), "magie", 70, 1.8 * _g, feu)
				_zone(global_position, 6.5, 0.8, 1.4, func(q: Vector3):
					Vfx.onde(get_parent(), q + Vector3.UP * 0.5, feu, 8.0 * _z, 0.5)
					for i in 14:
						var a := i * TAU / 14.0
						Vfx.gerbe(get_parent(), q + Vector3(cos(a), 0.3, sin(a)) * 5.0 * _z, "magie", 6, 1.0 * _z, feu)
					Bruits.jouer(self, "impact", q, 1.3))
				_dir = -vers
		"pluie":
			for k in (9 if not fureur else 14):
				if _passe(0.5 + k * (0.22 if not fureur else 0.15)):
					var but := joueur.global_position + (Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)) * _z if k % 2 else Vector3.ZERO)
					_zone(but, 1.9, 0.85, 0.9, func(q: Vector3):
						if magie:
							magie.faisceau(q + Vector3.UP * 40.0, q, 0.9 * _z, feu, 0.3, 3.0)
						Vfx.gerbe(get_parent(), q, "magie", 20, 1.0, feu)
						Bruits.jouer(self, "impact", q, 1.6), 30.0)
	return Vector3.ZERO
