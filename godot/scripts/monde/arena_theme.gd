class_name ArenaTheme
extends ArenaReve
## L'arène de chaque grand boss du monde (et de Kaitaï-09) : son biome, rêvé. Le milieu du sol ne bouge jamais (ce sont de très
## gros boss) ; le bord, lui, monte, s'écarte, tourne ou disparaît selon le tableau, et le décor autour perd la raison.

## lieu ; phrases de l'entrée ; sol [dessus, roche, liseré] ; bords : ce que fait le bord à chaque tableau ;
## decor [modèle, nombre, échelle mini, maxi, tableau à partir duquel il est là, à l'envers] ; tab : ciel haut, ciel bas, nuit, astre
## (couleur, rayon), anneaux, lumière (couleur, force), ambiance ; mots : ce que l'on lit quand le tableau change
const THEMES := {
	"roi_gobelin": {"lieu": "LE TAS DE BUTIN", "phrases": ["Tout ce qu'on t'a volé depuis l'enfance est ici, quelque part, dessous.", "« QUI. MARCHE. SUR. MON. TAS. »"],
		"sol": [Color(0.46, 0.5, 0.26), Color(0.3, 0.22, 0.15), Color(0.6, 1.0, 0.3)], "bords": ["", "monte", "tourne"], "mots": ["Il tape du pied : le bord se soulève", "Le tas se met à tourner"],
		"decor": [["totem_gobelin", 7, 5.0, 9.0, 0, false], ["maison_b", 9, 2.0, 4.5, 1, true], ["charrette", 14, 3.0, 8.0, 1, true], ["tonneau", 30, 3.0, 9.0, 2, false]],
		"tab": [[Color(0.16, 0.42, 0.62), Color(0.86, 0.9, 0.55), 0.0, Color(1.0, 0.95, 0.6), 0.05, 0.0, Color(1.0, 0.94, 0.76), 1.7, Color(0.5, 0.6, 0.55)],
			[Color(0.3, 0.16, 0.34), Color(0.95, 0.62, 0.22), 0.0, Color(0.7, 1.0, 0.3), 0.14, 0.0, Color(1.0, 0.78, 0.5), 1.6, Color(0.5, 0.5, 0.55)],
			[Color(0.02, 0.07, 0.06), Color(0.24, 0.5, 0.16), 1.0, Color(0.66, 1.0, 0.36), 0.36, 0.3, Color(0.85, 1.0, 0.7), 1.3, Color(0.35, 0.5, 0.42)]]},
	"chene": {"lieu": "SOUS L'ÉCORCE", "phrases": ["Il était là avant la forêt. La forêt, c'est lui qui la rêve.", "Il se souvient de chaque hache."],
		"sol": [Color(0.55, 0.3, 0.12), Color(0.24, 0.15, 0.1), Color(1.0, 0.55, 0.15)], "bords": ["", "archipel", "vague"], "mots": ["Les racines lâchent", "La forêt se retourne"],
		"decor": [["arbre_automne", 16, 3.0, 7.0, 0, false], ["arbre_mort", 12, 5.0, 10.0, 1, false], ["chene_geant", 14, 5.0, 11.0, 2, true]],
		"tab": [[Color(0.2, 0.34, 0.55), Color(1.0, 0.75, 0.42), 0.0, Color(1.0, 0.85, 0.5), 0.05, 0.0, Color(1.0, 0.84, 0.6), 1.7, Color(0.55, 0.5, 0.52)],
			[Color(0.16, 0.08, 0.14), Color(0.8, 0.32, 0.12), 0.1, Color(1.0, 0.5, 0.2), 0.18, 0.0, Color(1.0, 0.66, 0.42), 1.5, Color(0.5, 0.42, 0.48)],
			[Color(0.03, 0.05, 0.04), Color(0.42, 0.24, 0.08), 0.8, Color(1.0, 0.72, 0.3), 0.3, 0.6, Color(1.0, 0.85, 0.65), 1.4, Color(0.46, 0.42, 0.4)]]},
	"hydre": {"lieu": "L'EAU QUI DORT", "phrases": ["L'eau est tiède, ici. Elle respire.", "Compte les têtes. Compte encore."],
		"sol": [Color(0.3, 0.36, 0.2), Color(0.14, 0.17, 0.14), Color(0.6, 1.0, 0.2)], "bords": ["", "vague", "damier"], "mots": ["La vase se soulève", "Le marais passe au-dessus"],
		"decor": [["arbre_sombre", 14, 3.0, 7.0, 0, false], ["champi_geant", 12, 6.0, 13.0, 1, false], ["nenuphar", 26, 9.0, 22.0, 2, true], ["os_geant", 6, 5.0, 8.0, 0, false]],
		"tab": [[Color(0.1, 0.18, 0.2), Color(0.5, 0.6, 0.4), 0.0, Color(0.9, 1.0, 0.7), 0.05, 0.0, Color(0.86, 0.95, 0.75), 1.3, Color(0.42, 0.52, 0.46)],
			[Color(0.06, 0.04, 0.14), Color(0.35, 0.5, 0.12), 0.3, Color(0.7, 1.0, 0.2), 0.16, 0.0, Color(0.8, 1.0, 0.6), 1.3, Color(0.4, 0.46, 0.55)],
			[Color(0.02, 0.16, 0.14), Color(0.05, 0.3, 0.2), 0.5, Color(0.75, 1.0, 0.4), 0.3, 1.0, Color(0.7, 1.0, 0.8), 1.4, Color(0.34, 0.52, 0.48)]]},
	"ver": {"lieu": "LE SABLIER", "phrases": ["Le sable coule. Quelque chose, dessous, l'avale.", "Il n'a pas d'yeux. Il a faim de tes pas."],
		"sol": [Color(0.88, 0.68, 0.4), Color(0.6, 0.4, 0.24), Color(1.0, 0.75, 0.3)], "bords": ["", "tourne", "archipel"], "mots": ["Le sablier se retourne", "Le désert monte au ciel"],
		"decor": [["os_geant", 10, 5.0, 10.0, 0, false], ["rocher_desert", 16, 3.0, 8.0, 0, false], ["cactus", 18, 5.0, 11.0, 1, true], ["pilier_ruine", 14, 5.0, 11.0, 2, false]],
		"tab": [[Color(0.16, 0.42, 0.78), Color(1.0, 0.85, 0.6), 0.0, Color(1.0, 0.95, 0.8), 0.06, 0.0, Color(1.0, 0.92, 0.76), 1.9, Color(0.55, 0.55, 0.62)],
			[Color(0.5, 0.26, 0.12), Color(0.95, 0.62, 0.3), 0.0, Color(1.0, 0.8, 0.5), 0.16, 0.0, Color(1.0, 0.76, 0.5), 1.6, Color(0.6, 0.48, 0.42)],
			[Color(0.03, 0.03, 0.12), Color(0.75, 0.42, 0.26), 1.0, Color(1.0, 0.9, 0.7), 0.34, 0.4, Color(1.0, 0.88, 0.72), 1.5, Color(0.48, 0.42, 0.56)]]},
	"yeti": {"lieu": "LA BOULE À NEIGE", "phrases": ["Il neige à l'intérieur de quelque chose. Quelqu'un la secoue.", "Il n'aime pas qu'on laisse des traces."],
		"sol": [Color(0.86, 0.92, 1.0), Color(0.42, 0.56, 0.74), Color(0.5, 0.9, 1.0)], "bords": ["", "damier", "monte"], "mots": ["La glace se fend", "La boule se renverse"],
		"decor": [["pic_glace", 18, 6.0, 15.0, 0, false], ["sapin_neige", 16, 3.0, 7.0, 0, false], ["rocher_neige", 14, 4.0, 9.0, 1, true], ["sapin_neige", 16, 5.0, 10.0, 2, true]],
		"tab": [[Color(0.2, 0.4, 0.72), Color(0.86, 0.94, 1.0), 0.0, Color(1.0, 1.0, 1.0), 0.05, 0.0, Color(0.95, 0.97, 1.0), 1.5, Color(0.55, 0.64, 0.82)],
			[Color(0.1, 0.13, 0.24), Color(0.52, 0.62, 0.8), 0.2, Color(0.8, 0.95, 1.0), 0.14, 0.0, Color(0.75, 0.85, 1.0), 1.3, Color(0.46, 0.56, 0.78)],
			[Color(0.01, 0.03, 0.1), Color(0.12, 0.5, 0.5), 1.0, Color(0.85, 0.98, 1.0), 0.32, 0.8, Color(0.75, 1.0, 0.98), 1.4, Color(0.36, 0.52, 0.7)]], "neige": true},
	"kitsune": {"recul": 1.45, "tete": Vector3(3, 0, 11), "lieu": "LE BAL DES NEUF FEUX", "phrases": ["Neuf lanternes s'allument. Tu en comptes dix.", "« Lequel de nous deux rêve de l'autre ? »"],
		"sol": [Color(0.4, 0.5, 0.55), Color(0.24, 0.2, 0.36), Color(0.3, 0.95, 0.85)], "bords": ["", "archipel", "tourne"], "mots": ["Les portes s'ouvrent toutes à la fois", "Le bal commence"],
		"decor": [["torii_rouge", 10, 3.0, 6.0, 0, false], ["cerisier", 14, 3.0, 6.0, 0, false], ["lanterne", 34, 5.0, 11.0, 1, false], ["torii_rouge", 14, 5.0, 11.0, 2, true]],
		"tab": [[Color(0.2, 0.2, 0.52), Color(0.98, 0.66, 0.74), 0.0, Color(1.0, 0.9, 0.9), 0.08, 0.0, Color(1.0, 0.86, 0.86), 1.5, Color(0.56, 0.52, 0.76)],
			[Color(0.08, 0.05, 0.26), Color(0.2, 0.62, 0.66), 0.7, Color(0.6, 1.0, 0.95), 0.2, 0.0, Color(0.72, 1.0, 0.96), 1.3, Color(0.42, 0.44, 0.74)],
			[Color(0.14, 0.02, 0.2), Color(0.85, 0.3, 0.62), 1.0, Color(1.0, 0.85, 0.95), 0.38, 0.8, Color(1.0, 0.78, 0.92), 1.5, Color(0.5, 0.4, 0.72)]]},
	"meduse": {"lieu": "LA MER SANS EAU", "phrases": ["Il y avait une mer, ici. Elle est partie sans prévenir.", "Quelque chose est resté, et flotte par habitude."],
		"sol": [Color(0.32, 0.36, 0.56), Color(0.2, 0.17, 0.36), Color(0.55, 1.0, 0.95)], "bords": ["", "vague", "archipel"], "mots": ["La marée remonte", "Le fond se décroche"],
		"decor": [["champi_geant", 14, 4.0, 10.0, 0, false], ["nenuphar", 24, 8.0, 20.0, 1, true], ["cristaux", 18, 6.0, 14.0, 0, false], ["os_geant", 8, 5.0, 10.0, 2, true]],
		"tab": [[Color(0.05, 0.12, 0.32), Color(0.3, 0.62, 0.78), 0.3, Color(0.85, 1.0, 1.0), 0.07, 0.0, Color(0.72, 0.9, 1.0), 1.4, Color(0.4, 0.5, 0.74)],
			[Color(0.06, 0.04, 0.24), Color(0.42, 0.3, 0.75), 0.7, Color(0.8, 0.7, 1.0), 0.18, 0.0, Color(0.82, 0.78, 1.0), 1.3, Color(0.42, 0.4, 0.74)],
			[Color(0.01, 0.02, 0.1), Color(0.1, 0.5, 0.55), 1.0, Color(0.6, 1.0, 0.95), 0.36, 0.8, Color(0.7, 1.0, 0.98), 1.4, Color(0.34, 0.5, 0.68)]]},
	"titan": {"lieu": "LA CARRIÈRE DU CIEL", "phrases": ["On a pris une pierre, puis une autre, puis toute la montagne.", "Elle est venue les rechercher."],
		"sol": [Color(0.42, 0.42, 0.46), Color(0.24, 0.23, 0.28), Color(1.0, 0.84, 0.3)], "bords": ["", "monte", "damier"], "mots": ["La montagne se dresse", "L'orage descend"],
		"decor": [["rocher_grand", 20, 4.0, 10.0, 0, false], ["pilier_ruine", 14, 5.0, 11.0, 0, false], ["rocher", 26, 6.0, 15.0, 1, true], ["arche_ruine", 9, 4.0, 8.0, 2, true]],
		"tab": [[Color(0.26, 0.34, 0.5), Color(0.8, 0.76, 0.68), 0.0, Color(1.0, 0.94, 0.8), 0.05, 0.0, Color(1.0, 0.93, 0.8), 1.6, Color(0.52, 0.55, 0.64)],
			[Color(0.12, 0.13, 0.2), Color(0.5, 0.42, 0.38), 0.1, Color(1.0, 0.8, 0.4), 0.14, 0.0, Color(1.0, 0.84, 0.6), 1.35, Color(0.44, 0.44, 0.55)],
			[Color(0.03, 0.03, 0.08), Color(0.42, 0.32, 0.14), 0.8, Color(1.0, 0.86, 0.4), 0.3, 0.5, Color(1.0, 0.88, 0.6), 1.4, Color(0.42, 0.42, 0.54)]]},
}

var th := {}
var _groupes: Array = [[], [], []]       # décor, par tableau d'apparition : [nœud, vitesse de rotation, hauteur, angle, sorti (0 à 1, négatif : pas encore), échelle, à l'envers]
var _houle := 0.0
var _neige: GPUParticles3D


## Devant un géant plus haut, la caméra recule d'autant
func _recul() -> float:
	return 6.0 + 2.2 * (forme - 1)


func depart() -> Vector3:
	return centre() + Vector3(0, 0.3, 37.0)


func _construire() -> void:
	th = THEMES[id]
	R0 = 11.0
	R1 = 29.0
	R2 = 43.0
	rayon = 74.0
	_matieres(th.sol[0], th.sol[1], th.sol[2], 1.2)
	if th.get("bas", false):
		_dessus.metallic = 0.4
		_dessus.roughness = 0.45
	_couronnes(6, 14)
	for m in sol_.l:                          # un filet lumineux : on voit d'un coup d'œil ce qui bouge et ce qui ne bouge pas
		if m.genre == "moyeu":
			var mi := MeshInstance3D.new()
			mi.mesh = Reveil._tore(R0 - 0.6, R0 - 0.3)
			mi.material_override = _lisere
			m.n.add_child(mi)
	_poser(Reveil._tore(R1 - 0.45, R1 - 0.15), _lisere, Vector3.ZERO)
	var h := RandomNumberGenerator.new()
	h.seed = hash(id)
	for d in th.decor:
		_semer_decor(d, h)
	if th.get("neige", false):
		_neiger()
	tableaux = []
	for i in 3:
		var t: Array = th.tab[i]
		tableaux.append({"ciel": {"haut": t[0], "bas": t[1], "nuit": t[2], "astre": Vector3(-0.4, 0.3 + 0.15 * i, -1.0), "astre_c": t[3], "astre_r": t[4], "anneaux": t[5]},
			"lum": [Vector3(-0.75 - 0.15 * i, 0.6 - 0.3 * i, 0), t[6], t[7], t[8], 0.75, (t[1] as Color).darkened(0.25)],
			"folie": [0.0, 0.3, 0.75][i], "pesanteur": [1.0, 1.0, 0.82][i], "agite": [0.0, 0.3, 0.3][i], "allure": 1.5,
			"fond": {}})
		if i > 0:
			tableaux[i]["alors"] = monde.ecran.message.bind(th.mots[i - 1], (Boss.fiche_de(id).couleur as Color).lightened(0.2))


func _semer_decor(d: Array, h: RandomNumberGenerator) -> void:
	for i in int(d[1]):
		var a := h.randf() * TAU
		var r := h.randf_range(80, 210)
		var n: Node3D
		var ech := h.randf_range(d[2], d[3]) * (0.8 + r / 260.0)
		match String(d[0]):
			"_grue": n = _grue()
			"_poutre": n = _poutre(h)
			_:
				if Arbres.existe(d[0]):
					n = Arbres.seul(d[0])
				else:
					n = (monde._scene(d[0]) as PackedScene).instantiate()
					Toon.appliquer(n, 0.02, false)
		add_child(n)
		n.position = Vector3(sin(a) * r, h.randf_range(-30, 26) if not d[5] else h.randf_range(30, 95), cos(a) * r)
		n.scale = Vector3.ONE * ech
		n.rotation = Vector3(h.randf_range(-0.25, 0.25) + (PI if d[5] else 0.0), h.randf() * TAU, h.randf_range(-0.25, 0.25))
		if not d[5] and not String(d[0]).begins_with("_poutre"):       # posé sur son caillou
			var c := PackedVector2Array()
			for k in 7:
				c.append(Vector2.from_angle(k * TAU / 7.0) * h.randf_range(1.6, 2.4) * minf(ech, 7.0))
			var roc := _poser(Morceaux.roche(c, 2.2 * minf(ech, 7.0), i), _roche, n.position)
			_groupes[int(d[4])].append([roc, 0.0, n.position.y, a, 1.0, Vector3.ONE, false])
		_groupes[int(d[4])].append([n, h.randf_range(-0.12, 0.12) if d[5] else 0.0, n.position.y, a, 1.0, n.scale, d[5]])


func _grue() -> Node3D:
	var n := Node3D.new()
	var jaune := Reveil._metal(Color(0.85, 0.5, 0.1), 0.3, 0.5)
	for x in [[Vector3(2.4, 60, 2.4), Vector3(0, 0, 0)], [Vector3(46, 2.0, 2.0), Vector3(15, 30, 0)], [Vector3(5, 4, 4), Vector3(-7, 29, 0)], [Vector3(0.3, 26, 0.3), Vector3(30, 17, 0)], [Vector3(4, 4, 4), Vector3(30, 3, 0)]]:
		var mi := MeshInstance3D.new()
		mi.mesh = Reveil._boite(x[0].x, x[0].y, x[0].z)
		mi.material_override = jaune
		mi.position = x[1]
		n.add_child(mi)
	return n


func _poutre(h: RandomNumberGenerator) -> Node3D:
	var n := MeshInstance3D.new()
	n.mesh = Reveil._boite(h.randf_range(0.8, 3.0), h.randf_range(0.6, 2.0), h.randf_range(8, 22))
	n.material_override = _roche if h.randf() < 0.7 else _lisere
	return n


func _neiger() -> void:
	_neige = GPUParticles3D.new()
	_neige.amount = 900
	_neige.lifetime = 5.0
	_neige.preprocess = 5.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(50, 3, 50)
	pm.direction = Vector3(0.4, -1, 0.1)
	pm.spread = 14.0
	pm.initial_velocity_min = 5.0
	pm.initial_velocity_max = 8.0
	pm.gravity = Vector3.ZERO
	pm.turbulence_enabled = true
	pm.turbulence_influence_max = 0.08
	_neige.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.14
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = Vfx.tex_doux()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = m
	_neige.draw_pass_1 = q
	_neige.position.y = 24.0
	_neige.visibility_aabb = AABB(Vector3(-70, -50, -70), Vector3(140, 70, 140))
	add_child(_neige)


## Le milieu tient toujours ; seul le bord obéit au rêve
func _forme(m: Morceaux.Morceau, t: float, i: int) -> Array:
	var b: Vector3 = m.n.get_meta("base")
	var k := m.i
	if m.genre != "bord":
		return [b, 0.0, true]
	match String(th.bords[i]):
		"monte":                               # un escalier en rond : on y monte pour frapper à hauteur de tête
			return [b * 1.02 + Vector3.UP * (float(k % 7) * 1.15 + sin(t * 0.5 + k) * 0.3), 0.0, true]
		"archipel":
			return [b * 1.17 + Vector3.UP * (sin(t * 0.55 + k * 2.1) * 1.5 + 0.8), sin(t * 0.3 + k) * 0.1, k % 4 != 0]
		"vague":
			return [b * 1.03 + Vector3.UP * sin(t * 0.9 - float(m.n.get_meta("angle")) * 2.0) * 2.0, 0.0, true]
		"damier":
			var tour := int(t / 6.0) % 2
			return [b * 1.02, 0.0, k % 2 == tour or fposmod(t, 6.0) < 1.6]
		"tourne":
			var w := t * 0.11
			return [b.rotated(Vector3.UP, -w) * 1.05 + Vector3.UP * (0.9 if k % 2 else -0.3), -w, k % 5 != 0]
	return [b, 0.0, true]


func tableau(i: int) -> void:
	var avant := num
	super(i)
	for g in 3:
		for x in _groupes[g]:
			# le nouveau décor sort de la brume l'un après l'autre, en faisant le tour de l'arène
			x[4] = 1.0 if g != i or i == 0 or i == avant else -float(x[3]) / TAU * 2.6
			(x[0] as Node3D).visible = g <= i and x[4] >= 1.0


func _poser_boss() -> void:
	super()
	if is_instance_valid(boss):
		boss.pv_max = round(boss.pv_max * 1.35)
		boss.pv = boss.pv_max


func _vivre(dt: float) -> void:
	super(dt)
	var t := Time.get_ticks_msec() * 0.001
	_houle = move_toward(_houle, 0.0 if num < 2 else 1.0, dt * 0.12)
	for g in num + 1:
		for x in _groupes[g]:
			var n := x[0] as Node3D
			n.position.y = float(x[2]) + sin(t * 0.4 + float(x[3]) * 7.0) * 2.5 + sin(t * 0.17 + float(x[3])) * 12.0 * _houle
			if x[4] < 1.0:
				x[4] = minf(float(x[4]) + dt / 4.0, 1.0)
				var e := smoothstep(0.0, 1.0, float(x[4]))
				n.visible = x[4] > 0.0
				n.scale = (x[5] as Vector3) * maxf(e, 0.01)
				n.position.y += (1.0 - e) * (45.0 if x[6] else -45.0)
			if x[1] != 0.0:
				n.rotate_y(float(x[1]) * dt)
	# il ne quitte pas le milieu, qui seul le porte
	if is_instance_valid(boss) and not boss is BossChaine and boss.etat == "combat":
		var e := (boss.global_position - centre()).slide(Vector3.UP)
		var max_ := R1 - 4.0
		if e.length() > max_:
			var p := centre() + e.normalized() * max_
			boss.global_position = Vector3(p.x, boss.global_position.y, p.z)
		if boss.global_position.y < centre().y - 8.0 and not boss is BossHydre:
			boss.global_position.y = centre().y + 0.5


func _presenter() -> void:
	var h: float = clampf(float(boss.fiche.taille[1]), 9.0, 24.0 if forme == 1 else 34.0)
	var b := boss
	var vu := Vector3(0, h * 0.5, 0)
	var rec: float = th.get("recul", 1.0)      # les corps longs se regardent de plus loin, et du côté de la tête
	var te: Vector3 = th.get("tete", Vector3.ZERO)
	await Entree.jouer(monde, id, th.lieu, global_transform, [
		[Vector3(48, 30, 70), Vector3(34, 22, 58), Vector3(0, h * 0.3, 0)],
		[te + Vector3(-h * 1.1, 1.6 * rec, h * 1.5) * rec, te + Vector3(-h * 0.7, 2.2 * rec, h * 1.35) * rec, vu * (0.55 if rec > 1.0 else 1.0) + te],
		[te + Vector3(h * 0.35, h * 0.35, h * 2.1) * rec, te + Vector3(h * 0.2, h * 0.4, h * 1.75) * rec, vu * (0.55 if rec > 1.0 else 1.0) + te, func() -> void:
			if is_instance_valid(b):
				if b is BossChaine:             # il sort la tête
					b._piste.clear()
					for k in 90:
						b._piste.append(centre() + Vector3.UP * (h * 0.95 - k * 0.35 * b._g) + Vector3(0, 0, smoothstep(0.0, 1.0, h * 0.6 - k * 0.35 * b._g) * 2.0))
					b.global_position = b._piste[0]
					b._cap = Vector3(0, 0.2, 1).normalized()
					b._gueule = 1.0
					b.set_meta("sorti", true)
				b._cri_boss(1.0), 1.2]],
		th.phrases)
	if is_instance_valid(b) and b.has_meta("sorti"):
		b._replier()


## Vaincu : comme dans le monde, il laisse son expérience, et son repaire reste vide un moment
func _gagne() -> void:
	super()
