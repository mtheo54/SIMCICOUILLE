class_name Quetes
extends Node3D
## Les quêtes du tableau de la place du marché. Chacune a trois étapes ; accomplie, elle brise le sceau d'un
## sanctuaire (qui apparaît alors sur la boussole et la carte) où dort un parchemin de rang Légende ou Dieu.

## étape : [genre, sujet, nombre, texte]
##   tuer (espèce), lancer (élément), trouver (biome : des éclats à ramasser), aller (biome ou « sommet »), gardien
const LISTE := [
	{"id": "eclipse", "sort": "Éclipse éternelle", "titre": "La lune a disparu", "qui": "Maud, la boulangère", "niveau": 1, "xp": 120.0,
		"texte": "Depuis trois nuits, plus de lune au-dessus du four. Les gobelins ricanent dès qu'on en parle : ils savent quelque chose. Ma grand-mère disait qu'elle est tombée en morceaux dans la forêt.",
		"etapes": [["tuer", "gobelin", 5, "Fais parler les gobelins"], ["trouver", GenMonde.B.FORET, 3, "Ramasse les éclats de lune en forêt"], ["tuer", "oeil_volant", 3, "Crève les yeux qui surveillent la nuit"]]},
	{"id": "ouragan", "sort": "Ouragan primordial", "titre": "Le vent ne répond plus", "qui": "Anselme, le meunier", "niveau": 3, "xp": 240.0,
		"texte": "Mon moulin tourne à l'envers ! Mon père montait crier au vent, là-haut, et le vent répondait. Moi je n'ai plus les genoux. Va lui montrer que quelqu'un l'écoute encore.",
		"etapes": [["lancer", "vent", 12, "Lance des sorts de vent"], ["aller", "sommet", 1, "Monte au plus haut sommet"], ["tuer", "loup", 8, "Disperse les meutes qui hurlent plus fort que lui"]]},
	{"id": "singularite", "sort": "Cœur de singularité", "titre": "Les pierres qui dorment", "qui": "Isaure, tailleuse de pierre", "niveau": 5, "xp": 420.0,
		"texte": "J'ai planté mon ciseau dans un rocher, il a saigné, puis il s'est levé. Au cœur de ces golems, tout devient si lourd que la lumière y tombe. Ramène-moi de quoi comprendre.",
		"etapes": [["tuer", "cristallin", 3, "Réveille et brise des golems de cristal"], ["trouver", GenMonde.B.MONTAGNE, 3, "Ramasse les cœurs de pierre en montagne"], ["tuer", "slime", 8, "Vide les gelées qui ont avalé les autres"]]},
	{"id": "jugement", "sort": "Jugement dernier", "titre": "Le procès des morts", "qui": "Père Odilon", "niveau": 7, "xp": 650.0,
		"texte": "Les morts de la toundra se relèvent parce que personne ne les a jugés. Traverse la neige, couche-les pour de bon, et rapporte les pages du registre. Le ciel fera le reste.",
		"etapes": [["aller", GenMonde.B.TOUNDRA, 1, "Traverse jusqu'à la toundra"], ["tuer", "squelette", 10, "Couche les squelettes pour de bon"], ["trouver", GenMonde.B.TOUNDRA, 4, "Retrouve les pages du registre"]]},
	{"id": "fusion", "sort": "Fusion nucléaire", "titre": "Le soleil sous le sable", "qui": "Zélie, l'astronome", "niveau": 10, "xp": 1000.0,
		"texte": "Mes calculs sont formels : il y a un second soleil, et il est enterré dans le désert. Les scorpions s'y chauffent le ventre. Pour le regarder en face, il faudra avoir battu un gardien.",
		"etapes": [["gardien", "", 1, "Vaincs un gardien de sanctuaire"], ["tuer", "scorpion", 8, "Chasse les scorpions des dunes"], ["trouver", GenMonde.B.DESERT, 5, "Déterre les braises du soleil"], ["lancer", "feu", 25, "Lance des sorts de feu"]]},
]
const COULEURS := [Color(0.62, 0.4, 1.0), Color(0.2, 0.75, 0.95), Color(1.0, 0.22, 0.42), Color(1.0, 0.78, 0.15), Color(1.0, 0.45, 0.1)]
## où chercher chaque espèce (biome principal)
const REPAIRE := {"gobelin": GenMonde.B.PRAIRIE, "loup": GenMonde.B.FORET, "champignon": GenMonde.B.ENCHANTEE, "slime": GenMonde.B.MARAIS, "scorpion": GenMonde.B.DESERT,
	"squelette": GenMonde.B.TOUNDRA, "cristallin": GenMonde.B.MONTAGNE, "oeil_volant": GenMonde.B.MARAIS}

var monde: Node
var suivi := -1                          # quête affichée à l'écran
var _etat := {}                          # id → {"etape": n, "compte": n} ; étape = nombre d'étapes : accomplie
var _eclats: Array = []                  # [nœud, position] de l'étape « trouver » en cours
var _pris := {}                          # « id:étape » → numéros déjà ramassés
var _t := 0.0
var _vise := Vector3.INF                 # où mène la boussole
var _t_vise := 0.0
var _sommet := Vector3.ZERO
var _coins := {}                         # biome → points de ce biome


## Matière de lumière : sans ombre, visible même sur un ciel clair, fondue sur les bords et vers le haut
static func lumiere(c: Color, force: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = """shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 c; uniform float f;
void fragment(){ float b = pow(abs(dot(NORMAL, VIEW)), 1.6); ALBEDO = c * (0.85 + 0.15 * sin(UV.y * 60.0 + TIME * 4.0)); ALPHA = min(f * 1.9, 0.85) * b * smoothstep(0.0, 0.75, UV.y * 2.0); }"""
	m.set_shader_parameter("c", Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("f", force)
	return m


var _signale := ""                      # l'invité : dernière arrivée annoncée à l'hôte


func charger(d: Dictionary) -> void:
	_etat = {}
	for q in LISTE:
		if d.get("etat", {}).has(q.id):
			var e: Dictionary = d.etat[q.id]
			_etat[q.id] = {"etape": clampi(int(e.etape), 0, q.etapes.size()), "compte": int(e.compte)}
	suivi = clampi(int(d.get("suivi", -1)), -1, LISTE.size() - 1)
	_pris = {}
	for k in d.get("pris", {}):
		_pris[k] = (d.pris[k] as Array).map(func(x): return int(x))


func etat() -> Dictionary:
	return {"etat": _etat, "suivi": suivi, "pris": _pris}


## Nouveau monde : lieux, éclats et sceaux
func preparer(m: Node) -> void:
	var autre := monde != null
	monde = m
	_coins = {}
	var haut := -INF
	for j in range(-26, 27):
		for i in range(-26, 27):
			var p := Vector2(i, j) * 25.0
			var h: float = monde.gen.hauteur(p.x, p.y)
			if p.length() < 175.0 or h < GenMonde.NIVEAU_EAU + 0.8:
				continue
			if h > haut and p.length() < 620.0 and monde.gen.pente(p.x, p.y) < 0.9:
				haut = h
				_sommet = Vector3(p.x, h, p.y)
			var b: int = monde.gen.biome_en(p.x, p.y)
			if not _coins.has(b):
				_coins[b] = []
			_coins[b].append(p)
	if autre:
		_pris = {}                        # autre monde : les éclats sont ailleurs, l'étape recommence
		for q in LISTE:
			if _etat.has(q.id) and _etat[q.id].etape < q.etapes.size() and q.etapes[_etat[q.id].etape][0] == "trouver":
				_etat[q.id].compte = 0
	for i in LISTE.size():
		if monde.combat.maitrise.parchemins.has(LISTE[i].sort):
			_etat[LISTE[i].id] = {"etape": LISTE[i].etapes.size(), "compte": 0}
		if finie(i):
			monde.sanctuaires[i].reveler()
	_poser_eclats()
	_t_vise = 0.0


# ---------------------------------------------------------------- état

func acceptee(i: int) -> bool:
	return _etat.has(LISTE[i].id)


func finie(i: int) -> bool:
	return acceptee(i) and _etat[LISTE[i].id].etape >= LISTE[i].etapes.size()


## Tout est fini : le parchemin est pris
func achevee(i: int) -> bool:
	return monde.combat.maitrise.parchemins.has(LISTE[i].sort)


func permise(i: int) -> bool:
	return Partie.dev or monde.combat.niveau_heros() >= int(LISTE[i].niveau)


func etape(i: int) -> int:
	return int(_etat[LISTE[i].id].etape) if acceptee(i) else 0


func compte(i: int) -> int:
	return int(_etat[LISTE[i].id].compte) if acceptee(i) else 0


func pres_du_tableau() -> bool:
	return monde != null and monde.tableau != null and monde.heros.global_position.distance_to(monde.tableau.global_position) < 3.6


func accepter(i: int) -> void:
	if acceptee(i) or not permise(i):
		return
	suivi = i
	if Reseau.quete("accepter", [i]):
		return                              # les quêtes sont celles du monde de l'hôte
	accepter_pour(i)
	suivre(i)
	Reseau.quetes_changent()


## La quête commence, pour tous ceux qui sont dans ce monde
func accepter_pour(i: int) -> void:
	if i < 0 or i >= LISTE.size() or acceptee(i):
		return
	_etat[LISTE[i].id] = {"etape": 0, "compte": 0}
	monde.ecran.message("Nouvelle quête : %s" % LISTE[i].titre, COULEURS[i])
	Bruits.jouer(monde.heros, "gemme", monde.heros.global_position, 0.7)
	if suivi < 0:
		suivre(i)


func suivre(i: int) -> void:
	suivi = i
	_t_vise = 0.0
	_poser_eclats()
	monde.combat.sauver()


## Un événement du jeu (monstre vaincu, sort lancé…) fait avancer toutes les quêtes acceptées qui l'attendent
func compter(genre: String, sujet: String) -> void:
	if monde.missions:
		monde.missions.compter(genre, sujet)
	if Reseau.quete("compter", [genre, sujet]):
		return
	for i in LISTE.size():
		if not acceptee(i) or finie(i):
			continue
		var e: Array = LISTE[i].etapes[etape(i)]
		if (e[0] == genre and typeof(e[1]) == TYPE_STRING and e[1] == sujet) or (e[0] == "gardien" and genre == "tuer" and sujet == "gardien"):
			_avancer(i)


func _avancer(i: int) -> void:
	var q: Dictionary = LISTE[i]
	var s: Dictionary = _etat[q.id]
	s.compte += 1
	if s.compte < int(q.etapes[s.etape][2]):
		Reseau.quetes_changent()
		return
	s.etape += 1
	s.compte = 0
	Reseau.quetes_changent()
	_etape_franchie(i)


func _etape_franchie(i: int) -> void:
	var q: Dictionary = LISTE[i]
	var s: Dictionary = _etat[q.id]
	_t_vise = 0.0
	monde.combat.gagner_xp(float(q.xp) / q.etapes.size() * Difficulte.part_xp())
	Bruits.jouer(monde.heros, "niveau", monde.heros.global_position)
	if finie(i):
		monde.sanctuaires[i].reveler()
		monde.ecran.message("%s : un sceau vient de se briser" % q.titre, COULEURS[i])
		monde.ecran.flash_ecran(0.3)
		monde.ecran.secousse(0.4)
		monde.interface.annoncer("SANCTUAIRE RÉVÉLÉ", COULEURS[i])
	else:
		monde.ecran.message(String(q.etapes[s.etape][3]), COULEURS[i])
	if suivi == i or suivi < 0:
		suivi = i
		_poser_eclats()
	monde.combat.sauver()


## L'invité : l'hôte annonce où en sont ses quêtes
func recevoir(d: Dictionary) -> void:
	var avant := _etat.duplicate(true)
	var mien := suivi
	charger({"etat": d.get("etat", {}), "pris": d.get("pris", {}), "suivi": mien})
	for i in LISTE.size():
		var id: String = LISTE[i].id
		if achevee(i):
			_etat[id] = {"etape": LISTE[i].etapes.size(), "compte": 0}
		elif acceptee(i) and not avant.has(id):
			monde.ecran.message("Nouvelle quête : %s" % LISTE[i].titre, COULEURS[i])
			if suivi < 0:
				suivi = i
		if acceptee(i) and avant.has(id) and etape(i) > int(avant[id].etape):
			_etape_franchie(i)
	_t_vise = 0.0
	_poser_eclats()


## Un éclat ramassé par n'importe qui
func ramasser(i: int, cle: String, k: int) -> void:
	if i < 0 or i >= LISTE.size() or not acceptee(i) or finie(i) or _cle(i) != cle:
		return
	if not _pris.has(cle):
		_pris[cle] = []
	if _pris[cle].has(k):
		return
	_pris[cle].append(k)
	_avancer(i)
	if suivi == i:
		_poser_eclats()


## Quelqu'un est arrivé là où la quête l'envoyait
func atteindre(i: int, cle: String) -> void:
	if i >= 0 and i < LISTE.size() and acceptee(i) and not finie(i) and _cle(i) == cle:
		_avancer(i)


func parchemin_pris(sort: String) -> void:
	for i in LISTE.size():
		if LISTE[i].sort == sort:
			_etat[LISTE[i].id] = {"etape": LISTE[i].etapes.size(), "compte": 0}
			if suivi == i:
				suivi = -1
				for k in LISTE.size():
					if acceptee(k) and not achevee(k) and LISTE[k].sort != sort:
						suivi = k
	_t_vise = 0.0
	_poser_eclats()


# ---------------------------------------------------------------- lieux

func _cle(i: int) -> String:
	return "%s:%d" % [LISTE[i].id, etape(i)]


## Les éclats de l'étape « trouver » de la quête suivie : toujours aux mêmes endroits pour un même monde
func _poser_eclats() -> void:
	for e in _eclats:
		if is_instance_valid(e[0]):
			e[0].queue_free()
	_eclats.clear()
	if suivi < 0 or not acceptee(suivi) or finie(suivi):
		return
	var et: Array = LISTE[suivi].etapes[etape(suivi)]
	if et[0] != "trouver":
		return
	var pris: Array = _pris.get(_cle(suivi), [])
	var lieux := _lieux_eclats(suivi, int(et[1]), int(et[2]))
	for k in lieux.size():
		if not pris.has(k):
			_eclats.append([_eclat(lieux[k], COULEURS[suivi]), lieux[k], k])


func _lieux_eclats(i: int, b: int, n: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = monde.gen.graine * 31 + i * 7 + etape(i)
	var coins: Array = _coins.get(b, [])
	if coins.is_empty():                  # ce monde n'a pas ce biome : n'importe où hors de la ville
		for k in _coins:
			coins = coins + _coins[k]
	var lieux := []
	var ecart := 90.0
	for essai in 900:
		if lieux.size() >= n:
			break
		if essai % 100 == 99:
			ecart *= 0.75
		var p: Vector2 = coins[rng.randi() % coins.size()] + Vector2(rng.randf_range(-9, 9), rng.randf_range(-9, 9))
		var h: float = monde.gen.hauteur(p.x, p.y)
		if h < GenMonde.NIVEAU_EAU + 0.8 or monde.gen.pente(p.x, p.y) > 0.8 or not monde._libre(p, 3.0):
			continue
		var q := Vector3(p.x, h + 1.0, p.y)
		if lieux.all(func(l): return l.distance_to(q) > ecart):
			lieux.append(q)
	while lieux.size() < n:
		var c: Vector2 = coins[rng.randi() % coins.size()]
		lieux.append(Vector3(c.x, monde.gen.hauteur(c.x, c.y) + 1.0, c.y))
	return lieux


func _eclat(p: Vector3, c: Color) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.global_position = p
	var g: Node3D = (load("res://assets/arsenal/lowpoly/gemme.glb") as PackedScene).instantiate()
	g.scale = Vector3.ONE * 2.6
	g.name = "gemme"
	n.add_child(g)
	var col := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.5
	cy.bottom_radius = 0.3
	cy.height = 16.0
	cy.radial_segments = 10
	cy.cap_top = false
	cy.cap_bottom = false
	col.mesh = cy
	col.position.y = 7.5
	col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	col.material_override = lumiere(c, 0.45)
	n.add_child(col)
	var l := OmniLight3D.new()
	l.light_color = c
	l.omni_range = 6.0
	l.light_energy = 2.0
	n.add_child(l)
	return n


## Le point vers lequel guide la boussole pour la quête suivie (INF : rien à montrer)
func cible() -> Vector3:
	return _vise


func _viser() -> void:
	_vise = Vector3.INF
	var o: Vector3 = monde.heros.global_position
	if suivi < 0 or not acceptee(suivi):
		# rien en cours : le tableau, si une quête y attend
		for i in LISTE.size():
			if not acceptee(i) and permise(i):
				_vise = monde.tableau.global_position
		return
	if finie(suivi):
		if not achevee(suivi):
			_vise = monde.sanctuaires[suivi].global_position
		return
	var e: Array = LISTE[suivi].etapes[etape(suivi)]
	match e[0]:
		"trouver":
			var d := INF
			for x in _eclats:
				if (x[1] as Vector3).distance_to(o) < d:
					d = (x[1] as Vector3).distance_to(o)
					_vise = x[1]
		"aller":
			_vise = _sommet if typeof(e[1]) == TYPE_STRING else _proche(int(e[1]))
		"tuer":
			if monde.gen.biome_en(o.x, o.z) != REPAIRE[e[1]] or Vector2(o.x, o.z).length() < 150.0:
				_vise = _proche(REPAIRE[e[1]])
		"gardien":
			for i in LISTE.size():
				if finie(i) and not achevee(i):
					_vise = monde.sanctuaires[i].global_position


## Le coin le plus proche d'un biome
func _proche(b: int) -> Vector3:
	var o := Vector2(monde.heros.global_position.x, monde.heros.global_position.z)
	var best := Vector2.INF
	for p in _coins.get(b, []):
		if best == Vector2.INF or (p as Vector2).distance_to(o) < best.distance_to(o):
			best = p
	return Vector3(best.x, monde.gen.hauteur(best.x, best.y), best.y) if best != Vector2.INF else Vector3.INF


func _process(dt: float) -> void:
	if monde == null or monde.heros == null:
		return
	_t += dt
	_t_vise -= dt
	if _t_vise <= 0.0:
		_t_vise = 1.0
		_viser()
	var o: Vector3 = monde.heros.global_position + Vector3.UP * 0.9
	for e in _eclats.duplicate():
		var n: Node3D = e[0]
		var g: Node3D = n.get_node("gemme")
		g.rotation.y = _t * 1.8
		g.position.y = sin(_t * 2.2 + e[2]) * 0.18
		if n.global_position.distance_to(o) < 2.3:
			Vfx.gerbe(self, n.global_position, "magie", 40, 0.8, COULEURS[suivi])
			Bruits.jouer(monde.heros, "gemme", n.global_position, 0.8)
			_eclats.erase(e)
			n.queue_free()
			if not Reseau.quete("ramasser", [suivi, _cle(suivi), e[2]]):
				ramasser(suivi, _cle(suivi), e[2])
			break
	for i in LISTE.size():
		if acceptee(i) and not finie(i):
			var et: Array = LISTE[i].etapes[etape(i)]
			if et[0] == "aller":
				var la: bool = o.distance_to(_sommet) < 9.0 if typeof(et[1]) == TYPE_STRING else (monde.gen.biome_en(o.x, o.z) == int(et[1]) and Vector2(o.x, o.z).length() > 150.0)
				if la or (typeof(et[1]) != TYPE_STRING and not _coins.has(int(et[1]))):
					if not Reseau.invite():
						_avancer(i)
					elif _signale != _cle(i):
						_signale = _cle(i)
						Reseau.quete("atteindre", [i, _signale])
