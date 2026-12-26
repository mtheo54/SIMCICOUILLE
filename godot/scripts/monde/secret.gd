class_name Secret
extends Arene
## Un niveau secret (demande du créateur, 26/12/2026) : derrière une entrée cachée du monde du dessus (Surprises), un petit jeu d'un tout
## autre genre, sans combat. On n'y meurt pas, on recommence. Réussi, il laisse une relique, plus forte en difficulté plus haute.
## Un nouveau : une ligne dans FICHES, une sous-classe, son cas dans Arene.entrer et son entrée dans Surprises.

const FICHES := {
	"noir": {"nom": "LA MAISON SANS LUMIÈRE", "regle": "Allume les cinq bougies, puis reviens. Elle ne supporte pas la lumière", "couleur": Color(1.0, 0.72, 0.35), "relique": "bougie"},
	"haut": {"nom": "TOMBER LONGTEMPS", "regle": "Saute, et passe dans les anneaux", "couleur": Color(0.6, 0.85, 1.0), "relique": "plume"},
	"regard": {"nom": "UN, DEUX, TROIS", "regle": "Avance quand il compte. Ne bouge plus quand il regarde", "couleur": Color(0.7, 1.0, 0.75), "relique": "paupiere"},
}
const ALLURE := [0.8, 1.0, 1.2, 1.45]    # selon la difficulté

var fini := false
var _t := 0.0


static func fiche_de(nom: String) -> Dictionary:
	return FICHES[nom]


func centre() -> Vector3:
	return Vector3(7000, 1200, -3000 + 1500 * FICHES.keys().find(id))


func allure() -> float:
	return ALLURE[clampi(int(Qualite.o.difficulte), 0, 3)]


func _porte() -> bool:
	return true


## À remplir : bâtir le lieu, le vivre, le remettre à zéro
func _construire() -> void:
	pass


func _jouer(_dt: float, _h: Vector3) -> void:
	pass


func _remettre() -> void:
	pass


## Ce que dit le bas de l'écran
func _dire() -> String:
	return ""


func _batir() -> void:
	name = "Secret"
	rayon = 9999.0
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.glow_enabled = true
	env.glow_intensity = 0.5
	_construire()


func _ambiance(fond: Color, lum: Color, force: float, brume: float) -> void:
	env.background_color = fond
	env.ambient_light_color = lum
	env.ambient_light_energy = force
	env.fog_light_color = fond
	env.fog_density = brume


func _eclairer(so: DirectionalLight3D) -> void:
	so.light_energy = 0.0


func _poser_boss() -> void:
	etat = "attente"


func _presenter() -> void:
	var f := fiche_de(id)
	monde.interface.annoncer(f.nom, f.couleur, String(f.regle).to_upper())


func recommencer() -> void:
	essais += 1
	monde.combat.pv = monde.combat.pv_max
	_remettre()
	_placer()
	monde.ecran.flash_ecran(0.5)


func _physics_process(dt: float) -> void:
	if dedans != self or _fermee:
		return
	_t += dt
	if monde.envers.occupe or heros.fige:
		return
	if not fini:
		_jouer(dt, heros.global_position)
	var t := _dire() if not fini else ""
	if not fini and pres_de_l_entree():
		t = "%s%s : REPARTIR" % [t + "     " if t != "" else "", Touches.nom("agir")]
	monde.interface.invite = t if not monde.ecran_ouvert() else ""


func agir() -> bool:
	if not fini and pres_de_l_entree() and not monde.envers.occupe:
		sortir()
		return true
	return false


func reussir() -> void:
	if fini:
		return
	fini = true
	var f := fiche_de(id)
	var c: Combat = monde.combat
	var neuf := not c.secrets.has(id)
	if neuf:
		c.secrets.append(id)
		c.gagner_xp(80.0 + 60.0 * c.niveau_heros())
	Bruits.jouer(heros, "victoire", heros.global_position, 1.0, 2.0)
	monde.interface.annoncer("NIVEAU SECRET %d SUR %d" % [c.secrets.size(), FICHES.size()], f.couleur, f.nom)
	if Reliques.gagner(c, f.relique, int(Qualite.o.difficulte)):
		monde.ecran.message("RELIQUE : %s. %s" % [Reliques.LISTE[f.relique][0], Reliques.texte(f.relique, int(Qualite.o.difficulte))], Color(1.0, 0.85, 0.4))
	c.sauver()
	await _attendre(3.8)
	if is_inside_tree() and dedans == self:
		sortir()


# ---------------------------------------------------------------- briques

func _mat(c: Color, brille := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	if brille > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = brille
	return m


func _maille(m: Mesh, mat: Material, p: Vector3, parent: Node = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	parent.add_child(mi)
	mi.position = p
	return mi


## Un bloc plein : on le voit et on s'y cogne
func _bloc(t: Vector3, p: Vector3, mat: Material) -> StaticBody3D:
	var s := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = t
	f.shape = b
	s.add_child(f)
	s.set_meta("relief", true)               # la caméra ne passe pas au travers, même si le mur est mince
	add_child(s)
	s.position = p
	var m := BoxMesh.new()
	m.size = t
	_maille(m, mat, Vector3.ZERO, s)
	return s


func _lampe(p: Vector3, c: Color, force: float, portee: float, parent: Node = self) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = force
	l.omni_range = portee
	parent.add_child(l)
	l.position = p
	return l


# ---------------------------------------------------------------- les entrées, dans le monde

## Elles n'ont ni balise, ni repère sur la carte : on les remarque, ou pas
static func entree(nom: String) -> Node3D:
	var n := Node3D.new()
	var poser := func(m: Mesh, c: Color, p: Vector3, rot := Vector3.ZERO, brille := 0.0) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		var mt := StandardMaterial3D.new()
		mt.albedo_color = c
		mt.roughness = 0.9
		if brille > 0.0:
			mt.emission_enabled = true
			mt.emission = c
			mt.emission_energy_multiplier = brille
		mi.mesh = m
		mi.material_override = mt
		mi.position = p
		mi.rotation = rot
		n.add_child(mi)
		return mi
	match nom:
		"noir":                              # une porte de maison, toute seule, sans maison
			var bois := Color(0.3, 0.17, 0.12)
			poser.call(Reveil._boite(0.22, 2.7, 0.3), bois.darkened(0.4), Vector3(-0.8, 1.35, 0))
			poser.call(Reveil._boite(0.22, 2.7, 0.3), bois.darkened(0.4), Vector3(0.8, 1.35, 0))
			poser.call(Reveil._boite(1.9, 0.24, 0.34), bois.darkened(0.4), Vector3(0, 2.8, 0))
			poser.call(Reveil._boite(1.4, 2.6, 0.12), bois, Vector3(0, 1.3, 0))
			for k in 4:
				poser.call(Reveil._boite(0.5, 0.95, 0.16), bois.lightened(0.08), Vector3(-0.32 + 0.64 * (k % 2), 0.7 + 1.2 * (k / 2), 0))
			poser.call(Reveil._boite(0.1, 0.1, 0.3), Color(0.9, 0.7, 0.3), Vector3(0.55, 1.25, 0))
			poser.call(Reveil._boite(1.3, 0.03, 0.2), Color(1.0, 0.75, 0.4), Vector3(0, 0.03, 0), Vector3.ZERO, 2.0)
		"haut":                              # un puits où l'on voit le ciel au fond
			for k in 12:
				var a := k * TAU / 12.0
				poser.call(Reveil._boite(0.85, 0.9, 0.5), Color(0.55, 0.54, 0.58).darkened(0.12 * (k % 2)), Vector3(sin(a) * 1.5, 0.4, cos(a) * 1.5), Vector3(0, a, 0))
			poser.call(Reveil._tube(1.3, 0.06, 1.3, 20), Color(0.5, 0.8, 1.0), Vector3(0, 0.35, 0), Vector3.ZERO, 1.2)
			for x: float in [-1.0, 1.0]:
				poser.call(Reveil._boite(0.18, 2.6, 0.18), Color(0.36, 0.24, 0.15), Vector3(1.55 * x, 1.3, 0))
			poser.call(Reveil._boite(3.6, 0.2, 0.2), Color(0.36, 0.24, 0.15), Vector3(0, 2.6, 0))
		"regard":                            # un visage de pierre à moitié enterré, les yeux fermés
			visage(n, 1.5)
			n.set_meta("visage", true)
	return n


## Le grand visage du « un, deux, trois ». Renvoie ses deux paupières (échelle y : 1 fermées, 0 ouvertes).
static func visage(n: Node3D, k: float) -> Array:
	var pierre := StandardMaterial3D.new()
	pierre.albedo_color = Color(0.5, 0.55, 0.52)
	pierre.roughness = 0.95
	var fonce := pierre.duplicate() as StandardMaterial3D
	fonce.albedo_color = Color(0.36, 0.41, 0.38)
	var oeil := StandardMaterial3D.new()
	oeil.albedo_color = Color(0.7, 1.0, 0.75)
	oeil.emission_enabled = true
	oeil.emission = oeil.albedo_color
	oeil.emission_energy_multiplier = 2.5
	var poser := func(t: Vector3, p: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = Reveil._boite(t.x * k, t.y * k, t.z * k)
		mi.material_override = m
		mi.position = p * k
		mi.rotation = rot
		n.add_child(mi)
		return mi
	poser.call(Vector3(2.6, 2.6, 1.0), Vector3(0, 1.0, -0.5), pierre)
	poser.call(Vector3(2.1, 0.7, 0.9), Vector3(0, 2.55, -0.55), pierre)
	poser.call(Vector3(2.3, 0.28, 0.4), Vector3(0, 2.0, 0.1), fonce)
	poser.call(Vector3(0.42, 0.95, 0.5), Vector3(0, 1.3, 0.2), pierre, Vector3(-0.15, 0, 0))
	poser.call(Vector3(1.1, 0.16, 0.2), Vector3(0, 0.5, 0.06), fonce)
	poser.call(Vector3(1.5, 0.3, 0.3), Vector3(0, 0.1, 0.02), fonce)
	var l := []
	for x: float in [-1.0, 1.0]:
		poser.call(Vector3(0.3, 1.0, 0.7), Vector3(1.42 * x, 1.4, -0.4), fonce)
		poser.call(Vector3(0.62, 0.36, 0.1), Vector3(0.62 * x, 1.62, 0.02), oeil)
		l.append(poser.call(Vector3(0.68, 0.42, 0.16), Vector3(0.62 * x, 1.62, 0.05), pierre))
	return l
