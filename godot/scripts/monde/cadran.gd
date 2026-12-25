class_name Cadran
extends Node3D
## Le deuxième secret. Un vieux cadran solaire dans un coin du village : il lui manque son aiguille et quatre heures. Rien ne le
## signale, ni carte, ni journal, ni habitant ; il ne dit que ce qui est gravé dessus. Les quatre heures sont dans le monde :
## l'aube au plus haut du pays, midi au plus profond de l'eau, le soir au milieu du désert, minuit devant la porte bleue, pour
## celui-là seulement qui a su endormir quelqu'un. Toutes remises, on redresse l'aiguille, et on monte (ArenaSoleil).
## L'autre chemin, le plus simple : battre le Réveil et la Nuit blanche. Minuit passé, l'aiguille se redresse toute seule, et la
## balise de l'histoire se rallume au-dessus du cadran (Trame.cible).

const HEURES := ["aube", "midi", "soir", "minuit"]
const GRAVURES := {
	"aube": "AUBE : elle touche d'abord le plus haut endroit où l'on tienne debout.",
	"midi": "MIDI : droit au-dessus de l'eau la plus profonde.",
	"soir": "SOIR : il tombe dans le sable, et le sable garde tout.",
	"minuit": "MINUIT : seulement pour qui a su endormir quelqu'un. Une porte s'en souvient.",
}
const BORD := 620.0
const OR := Color(1.0, 0.78, 0.3)

var monde: Node
var trouvees := {}
var lieu := Vector3.INF
var _places := {}                        # heure -> position
var _pieces := {}                        # heure -> nœud
var _cases := {}                         # heure -> nœud sur le cadran
var _aiguille: Node3D
var _debout := false                     # l'aiguille est à sa place
var _t := 0.0
var _faille: Node3D
var _chante := 0.0


func preparer(m: Node, d: Dictionary) -> void:
	monde = m
	for x in d.get("heures", []):
		if x in HEURES:
			trouvees[x] = true


func etat() -> Dictionary:
	return {"heures": trouvees.keys()}


func complet() -> bool:
	return trouvees.size() == HEURES.size()


## Peut-on monter ?
func pret() -> bool:
	return complet() or monde.combat.boss_vaincus.has("reveil")


## Il reste quelqu'un à voir ici, et on a mérité de le savoir
func appelle() -> bool:
	if lieu == Vector3.INF or Reseau.actif or not monde.combat.boss_vaincus.has("reveil"):
		return false
	return dechire() if monde.combat.boss_vaincus.has("soleil") else true


## Appelé quand le monde est bâti
func poser() -> void:
	var g: GenMonde = monde.gen
	lieu = _coin(g)
	if lieu == Vector3.INF:
		return
	_batir()
	# le plus haut, le plus profond, le milieu du désert (jamais dans le repaire d'un boss), et toujours là où l'on va à pied
	var pied := _a_pied(g)
	var ver := Vector2(1e6, 0)
	if monde.repaires.lieux.has("ver"):
		var q: Vector3 = monde.repaires.lieux.ver
		ver = Vector2(q.x, q.z)
	var ih := -1
	var fi := -1
	var sable := {}
	for k in pied.size():
		if pied[k] == 0:
			continue
		var y := g.h[k]
		var p := _point(k)
		if maxf(absf(p.x), absf(p.y)) > BORD:       # au-delà, les montagnes du bord
			continue
		if (ih < 0 or y > g.h[ih]) and g.pente(p.x, p.y) < 0.55:
			ih = k
		if fi < 0 or y < g.h[fi]:
			fi = k
		if g.biome[k] == GenMonde.B.DESERT and y > GenMonde.NIVEAU_EAU + 1.0 and p.distance_to(ver) > 60.0:
			sable[Vector2i(k % GenMonde.N, k / GenMonde.N)] = true
	var haut := _point(ih)
	var fond := _point(fi)
	_places.aube = Vector3(haut.x, g.h[ih] + 1.2, haut.y)
	_places.midi = Vector3(fond.x, GenMonde.NIVEAU_EAU - 0.1, fond.y)
	# là où il y a le plus de sable autour, à peu près plat
	var m := Vector2(0, 160)
	var note := -INF
	for c: Vector2i in sable:
		if c.x % 3 or c.y % 3:
			continue
		var p := _point(c.y * GenMonde.N + c.x)
		var k := -80.0 * maxf(g.pente(p.x, p.y) - 0.12, 0.0)
		for j in range(-9, 10, 3):
			for i in range(-9, 10, 3):
				k += float(sable.has(c + Vector2i(i, j)))
		if k > note:
			note = k
			m = p
	_places.soir = Vector3(m.x, g.hauteur(m.x, m.y) + 1.0, m.y)
	var pb: Node3D = monde.porte_bleue
	_places.minuit = pb.global_position + pb.global_basis.z.normalized() * 3.2 + Vector3.UP * 1.2 if pb else lieu + Vector3(2.5, 1.0, 0)


static func _point(k: int) -> Vector2:
	return Vector2(k % GenMonde.N, k / GenMonde.N) * GenMonde.PAS - Vector2.ONE * GenMonde.TAILLE * 0.5


## Tout ce qu'on atteint à pied (ou à la nage) depuis la place, sans jamais monter plus raide que ce que le héros sait gravir
func _a_pied(g: GenMonde) -> PackedByteArray:
	var vu := PackedByteArray()
	vu.resize(g.h.size())
	var n := GenMonde.N
	var depart := g.idx(0.0, 32.0)
	vu[depart] = 1
	var file := PackedInt32Array([depart])
	var t := 0
	while t < file.size():
		var k := file[t]
		t += 1
		var x := k % n
		var z := k / n
		if x < 2 or z < 2 or x > n - 3 or z > n - 3:
			continue
		var y := maxf(g.h[k], GenMonde.NIVEAU_EAU)
		for q: int in [k - 1, k + 1, k - n, k + n]:
			if vu[q] == 0 and g.h[q] - y < GenMonde.PAS * 0.85:
				vu[q] = 1
				file.append(q)
	return vu


## Un coin tranquille dans les murs, loin de la place
func _coin(g: GenMonde) -> Vector3:
	for r in [62.0, 58.0, 66.0, 54.0, 70.0]:
		for k in 24:
			var a: float = 2.1 + k * TAU / 24.0
			var p := Vector2(sin(a), cos(a)) * float(r)
			if monde._libre(p, 3.6) and g.marque[g.idx(p.x, p.y)] < 2 and g.pente(p.x, p.y) < 0.3:
				monde._batis.append([p, 3.4])
				return Vector3(p.x, g.hauteur(p.x, p.y), p.y)
	return Vector3.INF


func _batir() -> void:
	global_position = lieu
	rotation.y = atan2(-lieu.x, -lieu.z)
	var pierre := StandardMaterial3D.new()
	pierre.albedo_color = Color(0.74, 0.7, 0.62)
	pierre.roughness = 0.95
	var grave := StandardMaterial3D.new()
	grave.albedo_color = Color(0.3, 0.28, 0.27)
	grave.roughness = 1.0
	_piece(Reveil._tube(1.7, 0.3, 1.5, 10), pierre, Vector3(0, 0.05, 0))
	_piece(Reveil._tube(0.55, 1.0, 0.42, 8), pierre, Vector3(0, 0.65, 0))
	var table := _piece(Reveil._tube(1.05, 0.18, 1.1, 18), pierre, Vector3(0, 1.2, 0.0))
	table.rotation.x = 0.22
	for i in 7:
		var a := lerpf(-1.3, 1.3, i / 6.0)
		var l := _piece(Reveil._boite(0.03, 0.02, 0.5), grave, Vector3(sin(a) * 0.72, 0.095, -cos(a) * 0.72), table)
		l.rotation.y = -a
	for i in 4:
		var a := lerpf(-1.05, 1.05, i / 3.0)
		_piece(Reveil._tube(0.16, 0.05, -1.0, 12), grave, Vector3(sin(a) * 0.72, 0.09, -cos(a) * 0.72), table)
		var h := _heure_de_pierre(0.42)
		table.add_child(h)
		h.position = Vector3(sin(a) * 0.72, 0.2, -cos(a) * 0.72)
		_cases[HEURES[i]] = h
	_aiguille = BossSoleil._canne()
	table.add_child(_aiguille)
	var s := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = 1.0
	c.height = 1.4
	cs.shape = c
	cs.position.y = 0.7
	s.add_child(cs)
	add_child(s)
	_mettre_a_jour()


func _piece(m: Mesh, mat: Material, p: Vector3, parent: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = p
	parent.add_child(mi)
	return mi


## Un petit soleil taillé : un disque et huit pointes
static func _heure_de_pierre(e: float) -> Node3D:
	var n := Node3D.new()
	var or_ := StandardMaterial3D.new()
	or_.albedo_color = Color(1.0, 0.72, 0.2)
	or_.roughness = 0.35
	or_.emission_enabled = true
	or_.emission = Color(1.0, 0.6, 0.12)
	or_.emission_energy_multiplier = 1.3
	var d := MeshInstance3D.new()
	d.mesh = Reveil._tube(0.26 * e, 0.09 * e, -1.0, 14)
	d.material_override = or_
	d.rotation.x = PI * 0.5
	n.add_child(d)
	for i in 8:
		var a := i * TAU / 8.0
		var mi := MeshInstance3D.new()
		var p := PrismMesh.new()
		p.size = Vector3(0.13, 0.2, 0.06) * e
		mi.mesh = p
		mi.material_override = or_
		mi.position = Vector3(sin(a), cos(a), 0) * 0.38 * e
		mi.rotation.z = -a
		n.add_child(mi)
	return n


func _mettre_a_jour() -> void:
	for x in _cases:
		(_cases[x] as Node3D).visible = trouvees.has(x)
	if _aiguille == null:
		return
	# cassée, elle est couchée au pied de la table ; redressée, elle fait de l'ombre
	_debout = pret() or monde.combat.boss_vaincus.has("soleil")
	_aiguille.position = Vector3(0, 0.1, 0.35) if _debout else Vector3(1.2, -0.95, 0.5)
	_aiguille.rotation = Vector3.ZERO if _debout else Vector3(1.4, 0.4, 0.3)
	_aiguille.scale = Vector3.ONE * (0.42 if _debout else 0.6)


## Peut-on prendre cette heure-là ?
func _visible(x: String) -> bool:
	return not trouvees.has(x) and (x != "minuit" or monde.combat.boss_vaincus.has("lune"))


func _process(dt: float) -> void:
	if lieu == Vector3.INF or monde == null or monde.heros == null:
		return
	_t += dt
	var ici: bool = not monde.en_bas and Arene.dedans == null
	visible = ici
	_fendre(ici and dechire())
	if _debout != (pret() or monde.combat.boss_vaincus.has("soleil")):
		_mettre_a_jour()
	var h: Vector3 = monde.heros.global_position
	for x in _places:
		var p: Vector3 = _places[x]
		var d := h.distance_to(p)
		var voulu: bool = ici and _visible(x) and d < 180.0
		if voulu and not _pieces.has(x):
			var n := Node3D.new()
			n.top_level = true
			add_child(n)
			n.add_child(_heure_de_pierre(1.5))
			var l := OmniLight3D.new()
			l.light_color = OR
			l.light_energy = 2.5
			l.omni_range = 7.0
			n.add_child(l)
			n.global_position = p
			_pieces[x] = n
		elif not voulu and _pieces.has(x):
			(_pieces[x] as Node3D).queue_free()
			_pieces.erase(x)
		if not _pieces.has(x):
			continue
		var n: Node3D = _pieces[x]
		n.global_position = p + Vector3.UP * sin(_t * 1.8) * 0.12
		n.rotation.y = _t * 1.3
		if d < 40.0 and _t - _chante > 2.2:     # on l'entend avant de la voir
			_chante = _t
			Bruits.jouer(self, "sonnette", p, 2.0, -10.0)
		var e := h - p
		if Vector2(e.x, e.z).length() < 2.0 and absf(e.y) < 3.0 and not monde.heros.fige:
			_prendre(x)


## Une déchirure dans l'air, au-dessus du cadran : du papier blanc autour, et derrière, rien
func _fendre(oui: bool) -> void:
	if not oui:
		if _faille:
			_faille.queue_free()
			_faille = null
		return
	if _faille == null:
		_faille = Node3D.new()
		add_child(_faille)
		_faille.position = Vector3(0, 3.3, 0)
		var h := RandomNumberGenerator.new()
		h.seed = 5
		var g: Array = []
		var d: Array = []
		for i in 13:
			var u := i / 12.0
			var l := sin(u * PI) * 0.62 + 0.02
			var x := sin(u * 9.0) * 0.16
			g.append(Vector2(x - l * h.randf_range(0.6, 1.1), lerpf(-1.9, 1.9, u)))
			d.append(Vector2(x + l * h.randf_range(0.6, 1.1), lerpf(-1.9, 1.9, u)))
		for k in 2:
			var im := ImmediateMesh.new()
			im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for i in 13:
				var b := 0.0 if k else 0.07 + h.randf() * 0.09
				im.surface_add_vertex(Vector3(g[i].x - b, g[i].y, 0.0))
				im.surface_add_vertex(Vector3(d[i].x + b, d[i].y, 0.0))
			im.surface_end()
			for cote in [-1.0, 1.0] if k else [0.0]:
				var mi := MeshInstance3D.new()
				mi.mesh = im
				var m := StandardMaterial3D.new()
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
				m.albedo_color = Color(0.03, 0.0, 0.02) if k else Color(1.6, 1.55, 1.45)
				mi.material_override = m
				mi.position.z = 0.012 * float(cote)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_faille.add_child(mi)
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.35, 0.3)
		o.light_energy = 2.2
		o.omni_range = 7.0
		_faille.add_child(o)
	_faille.scale = Vector3(1.0 + 0.12 * sin(_t * 2.1), 1.0 + 0.02 * sin(_t * 3.3), 1.0)
	var c := get_viewport().get_camera_3d()
	if c:
		var e := c.global_position - _faille.global_position
		_faille.global_rotation = Vector3(0, atan2(e.x, e.z), 0)


func _prendre(x: String) -> void:
	trouvees[x] = true
	var p: Vector3 = _places[x]
	if _pieces.has(x):
		(_pieces[x] as Node3D).queue_free()
		_pieces.erase(x)
	monde.combat.magie.etoile(p, OR, 2.6, 0.4)
	Vfx.gerbe(monde, p, "etincelles", 40, 1.4, OR)
	Bruits.jouer(monde.heros, "cristal", p, 1.2, 4.0)
	monde.ecran.message("Une heure de pierre. Elle est tiède.  %d / 4" % trouvees.size(), OR)
	_mettre_a_jour()
	monde.combat.sauver()


# ---------------------------------------------------------------- devant le cadran

func pres() -> bool:
	return lieu != Vector3.INF and not monde.en_bas and Arene.dedans == null and monde.heros.global_position.distance_to(lieu) < 3.4


## Monsieur Soleil est couché, mais le jour ne s'est pas levé : il reste quelqu'un, derrière l'image
func dechire() -> bool:
	return monde.combat.boss_vaincus.has("soleil") and not monde.trame.jour and not Illusion.en_cours and not Reseau.actif


func invite() -> String:
	if not pres():
		return ""
	if dechire():
		return "%s : PASSER DERRIÈRE L'IMAGE" % Touches.nom("agir")
	return "%s : TOUCHER L'AIGUILLE" % Touches.nom("agir") if pret() else "%s : LIRE LE CADRAN" % Touches.nom("agir")


func agir() -> bool:
	if not pres() or monde.envers.occupe or monde.heros.fige:
		return false
	if dechire():
		Arene.entrer(monde, "nuit")
	elif pret():
		_monter()
	else:
		_lire()
	return true


func _lire() -> void:
	var l := ["Un cadran solaire sans aiguille. Il manque %s." % ("quatre heures" if trouvees.is_empty() else ("une heure" if trouvees.size() == 3 else "%s heures" % ["", "trois", "deux"][trouvees.size()]))]
	for x in HEURES:
		if not trouvees.has(x):
			l.append(GRAVURES[x])
	await monde.trame.scene("", global_transform, [[Vector3(0.9, 2.5, 1.9), Vector3(0.5, 2.3, 1.5), Vector3(0, 1.15, -0.1)], [Vector3(-0.7, 2.2, 1.0), Vector3(-0.2, 2.2, 0.9), Vector3(0, 1.2, -0.3)]], l)


func _monter() -> void:
	Bruits.jouer(self, "sonnette", lieu, 0.5, 6.0)
	Vfx.flash(monde, lieu + Vector3.UP * 3.0, OR, 20.0, 30.0, 1.2)
	monde.ecran.flash_ecran(0.6)
	Arene.entrer(monde, "soleil")
