class_name Sanctuaire
extends Node3D
## Un sanctuaire oublié : ruines cachées loin de la ville. En montant sur l'autel, l'épreuve commence : trois vagues,
## puis le Gardien. S'éloigner la fait échouer. Vaincu, il laisse un parchemin : un sort de rang Légende ou Dieu.

const RAYON := 24.0

var sort := ""                          # sort du parchemin
var gen: GenMonde
var heros: Heros
var combat: Combat
var menaces: Menaces
var ecran: EffetsEcran
var revele := false                      # sa quête est finie : le sceau est levé
var etat := "dort"                      # dort, epreuve, parchemin, fini
var vague := 0
var gardien: Monstre
var _vivants: Array = []
var _pause := 0.0
var _parchemin: Node3D
var _lum: OmniLight3D
var _t := 0.0
var _dit := 0.0
var _colonne: MeshInstance3D            # lumière visible de loin quand il est révélé


func preparer(monde: Node, nom: String, p: Vector2) -> void:
	sort = nom
	gen = monde.gen
	heros = monde.heros
	combat = monde.combat
	menaces = monde.menaces
	ecran = monde.ecran
	global_position = Vector3(p.x, gen.hauteur(p.x, p.y), p.y)
	monde.poser("autel", global_position + Vector3.DOWN * 0.15, 0.0, 1.0, false)
	# marches solides (un cylindre par marche)
	var corps := StaticBody3D.new()
	add_child(corps)
	for k in 3:
		var cs := CollisionShape3D.new()
		var cy := CylinderShape3D.new()
		cy.radius = 2.95 - k * 0.6
		cy.height = 0.28 * (k + 1)
		cs.shape = cy
		cs.position.y = cy.height * 0.5 - 0.15
		corps.add_child(cs)
	for k in 7:
		var a := k * TAU / 7.0 + 0.3
		var q := p + Vector2(cos(a), sin(a)) * 11.0
		var haut := gen.hauteur(q.x, q.y)
		monde.poser("arche_ruine" if k == 0 else "pilier_ruine", Vector3(q.x, haut - 0.2, q.y), atan2(-cos(a), -sin(a)), 1.0 if k == 0 else 0.8 + 0.1 * (k % 4))
	_lum = OmniLight3D.new()
	_lum.light_color = Maitrise.couleur_rang(int(Runes.compiler(Runes.grille_de(sort)).niveau))
	_lum.omni_range = 14.0
	_lum.light_energy = 2.0
	_lum.position.y = 3.0
	add_child(_lum)
	if combat.maitrise.parchemins.has(sort):
		etat = "fini"
		_lum.light_energy = 0.4


## La quête est accomplie : le sceau se brise, une colonne de lumière monte dans le ciel
func reveler() -> void:
	revele = true
	if _colonne or etat == "fini":
		return
	_colonne = MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 1.6
	cy.bottom_radius = 0.9
	cy.height = 160.0
	cy.radial_segments = 12
	cy.cap_top = false
	cy.cap_bottom = false
	_colonne.mesh = cy
	_colonne.position.y = 80.0
	_colonne.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_colonne.material_override = Quetes.lumiere(_lum.light_color, 0.34)
	add_child(_colonne)


func texte() -> String:
	match etat:
		"epreuve":
			return "Épreuve du sanctuaire     Vague %d sur 3" % vague if vague <= 3 else ""
		"parchemin":
			return "Prends le parchemin"
	return ""


func _process(dt: float) -> void:
	_t += dt
	var dirige := Reseau.dirige_zone(0)
	var h := Reseau.plus_pres(global_position, 0, heros) as Heros
	var d := Vector2(h.global_position.x - global_position.x, h.global_position.z - global_position.z).length()
	match etat:
		"dort":
			if not revele:
				_lum.light_energy = 0.25
				_dit -= dt
				if d < 3.5 and _dit <= 0.0:
					_dit = 8.0
					ecran.message("Un sceau ferme ce lieu. Les avis de la place du marché en parlent.", _lum.light_color)
				return
			_lum.light_energy = 2.0 + sin(_t * 2.0) * 0.8
			if dirige and d < 2.6 and h.au_sol:
				_eveiller()
		"epreuve":
			if not dirige:
				return
			_vivants = _vivants.filter(func(m): return is_instance_valid(m) and not m.mort)
			if d > RAYON * 1.7:
				_echouer()
				return
			if _vivants.is_empty():
				_pause -= dt
				if _pause <= 0.0:
					_vague_suivante()
		"parchemin":
			_parchemin.rotation.y += dt * 1.4
			_parchemin.position.y = 2.75 + sin(_t * 2.0) * 0.15
			if heros.global_position.distance_to(_parchemin.global_position) < 2.6:
				_prendre()


func _eveiller() -> void:
	etat = "epreuve"
	vague = 0
	_pause = 1.2
	ecran.message("Le sanctuaire s'éveille", _lum.light_color)
	ecran.secousse(0.4)
	combat.magie.cercle_runes(global_position + Vector3.UP * 0.7, 6.0, _lum.light_color, 2.0, 0.0)
	Reseau.sanctuaire(self)


## En ligne : ce qui se passe ici, décidé chez un autre joueur. Un parchemin déjà pris le reste.
func reprendre(e: String, v: int) -> void:
	if etat == "fini":
		return
	vague = v
	if e == "epreuve" and etat == "dort":
		_eveiller()
		vague = v
	elif e == "parchemin" and etat != "parchemin":
		_gagner()
	elif e == "dort" and etat == "epreuve":
		_echouer()
	elif e == "fini" and etat == "dort":
		etat = "fini"
		_lum.light_energy = 0.4


func _vague_suivante() -> void:
	vague += 1
	_pause = 1.6
	Reseau.sanctuaire(self)
	if vague > 4:
		return
	var niv := menaces.niveau(global_position) + 1
	if vague == 4:
		gardien = _creer("gardien", 0.0, 7.0, niv)
		ecran.message("Le Gardien se lève", Color(1, 0.5, 0.4))
		ecran.secousse(0.7)
		gardien.vaincu.connect(func(_c): _gagner(), CONNECT_ONE_SHOT)
		return
	var esp: Array = [["squelette", "squelette", "oeil_volant"], ["loup", "loup", "squelette", "oeil_volant"], ["cristallin", "squelette", "squelette", "oeil_volant", "oeil_volant"]][vague - 1]
	for i in esp.size():
		_creer(esp[i], i * TAU / esp.size(), 9.0, niv)


func _creer(esp: String, a: float, r: float, niv: int) -> Monstre:
	var m := menaces.apparaitre(esp, global_position + Vector3(cos(a), 0, sin(a)) * r, niv, 0.0)
	m.set_meta("sanctuaire", true)
	if vague == 3 and a == 0.0 and int(Qualite.o.difficulte) > 0:
		Elite.de(m)                        # la troisième vague a son meneur
	Vfx.gerbe(menaces, m.global_position + Vector3.UP * 0.4, "magie", 26, 0.9, _lum.light_color)
	_vivants.append(m)
	return m


func _echouer() -> void:
	for m in _vivants:
		if is_instance_valid(m):
			m.queue_free()
	_vivants.clear()
	gardien = null
	etat = "dort"
	ecran.message("Tu as quitté l'épreuve", Color(1, 0.7, 0.5))
	Reseau.sanctuaire(self)


func _gagner() -> void:
	etat = "parchemin"
	Reseau.sanctuaire(self)
	gardien = null
	for m in _vivants:
		if is_instance_valid(m) and not m.mort:
			m.subir(9999.0, Vector3.UP)
	_parchemin = (load("res://assets/monde/parchemin.glb") as PackedScene).instantiate()
	add_child(_parchemin)
	Toon.appliquer(_parchemin, 0.012, false)
	_parchemin.position = Vector3(0, 2.75, 0)
	_parchemin.scale = Vector3.ONE * 1.3
	_lum.light_energy = 6.0
	combat.magie.faisceau(global_position, global_position + Vector3.UP * 40.0, 0.5, _lum.light_color, 6.0, 2.0)


func _prendre() -> void:
	etat = "fini"
	if _colonne:
		_colonne.queue_free()
		_colonne = null
	_parchemin.queue_free()
	_lum.light_energy = 0.4
	combat.maitrise.parchemins[sort] = true
	var r := Runes.compiler(Runes.grille_de(sort))
	# il prend la place du sort choisi si l'emplacement est vide, sinon il attend dans la Forge
	for i in 6:
		if (combat.grilles[i] as Dictionary).is_empty():
			combat.grilles[i] = Runes.grille_de(sort)
			break
	combat.recompiler()
	if combat.quetes:
		combat.quetes.parchemin_pris(sort)
	combat.sauver()
	ecran.message("Parchemin : %s (%s). Il t'attend dans la Forge." % [sort, Maitrise.nom_rang(int(r.niveau))], _lum.light_color)
	Vfx.gerbe(menaces, heros.global_position + Vector3.UP, "magie", 90, 1.8, _lum.light_color)
	ecran.flash_ecran(0.35)
