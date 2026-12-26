class_name Rondes
extends Menaces
## Les robots de la ville du dessous : patrouilles aux carrefours, dans les jardins et les dépôts, et deux repaires de boss :
## le colosse dans le chantier des ateliers, le dragon d'acier sur le belvédère. Reprend les gemmes de Menaces.

const RETOUR := 240.0                    # avant qu'une patrouille revienne
const RETOUR_BOSS := 600.0
## par lieu (Plan.LIEUX) : groupes possibles
const GROUPES := [
	[["guetteur", "guetteur"], ["milicien", "guetteur"], ["limier", "limier"], ["boulet", "boulet"]],
	[["limier", "limier", "limier"], ["milicien", "limier"], ["guetteur", "guetteur", "guetteur"], ["boulet", "boulet", "guetteur"], ["echassier"]],
	[["tisseuse"], ["limier", "limier", "guetteur"], ["guetteur", "guetteur"], ["echassier", "boulet"]],
	[["tisseuse", "guetteur"], ["milicien", "milicien"], ["tisseuse", "limier"], ["echassier", "guetteur"], ["boulet", "boulet"]],
	[["limier", "limier", "limier", "limier"], ["tisseuse", "limier"], ["guetteur", "guetteur", "milicien"], ["tisseuse", "tisseuse"], ["boulet", "boulet", "boulet"], ["echassier", "echassier"]],
	[["milicien", "milicien", "guetteur"], ["limier", "limier", "limier"], ["tisseuse", "guetteur", "guetteur"], ["echassier", "milicien"], ["boulet", "boulet", "limier"]],
	[["milicien", "limier", "limier"], ["guetteur", "guetteur", "milicien"]],
	[["tisseuse"], ["limier", "limier", "limier"], ["guetteur", "guetteur"], ["tisseuse", "guetteur"], ["echassier"]],
	[["limier", "limier"], ["guetteur", "guetteur"], ["milicien", "limier"], ["boulet", "boulet"]],
	[["tisseuse", "tisseuse"], ["limier", "limier", "limier", "limier"], ["milicien", "tisseuse"], ["guetteur", "guetteur", "guetteur"], ["echassier", "boulet", "boulet"]],
	[["limier", "limier", "limier"], ["milicien", "milicien"], ["tisseuse", "limier"], ["guetteur", "guetteur", "limier"], ["echassier", "echassier"], ["boulet", "boulet", "boulet"]],
	[["milicien", "milicien", "guetteur"], ["limier", "limier", "limier", "limier"], ["tisseuse", "guetteur"]],
	[["guetteur", "guetteur", "guetteur"], ["tisseuse"], ["limier", "limier"]],
]

var envers: Envers
var repaires := {}                       # boss -> Vector3 (monde)
var boss := {}                           # boss -> Boss
var _vides := {}                         # lieu ou boss -> temps avant le retour
var _tenus := {}                         # lieu -> [robots]


func installer(e: Envers) -> void:
	envers = e
	gen = e.monde.gen
	heros = e.heros
	combat = e.monde.combat
	magie = combat.magie
	repaires = {"colosse": e.to_global(Cite.CHANTIER), "dragon": e.to_global(Cite.BELVEDERE)}


func vider() -> void:
	Reseau.partir()                        # s'il reste quelqu'un ici, il garde ses robots
	for n in get_children():
		n.queue_free()
	_gemmes.clear()
	_tenus.clear()
	boss.clear()
	heros.face_boss = false


func niveau(p: Vector3) -> int:
	return clampi(int(float(Plan.LIEUX[Cite.zone(p.x, p.z)][0]) + Reseau.niveau(1, combat.niveau_heros()) * 0.5), 3, 26)


func apparaitre(esp: String, p: Vector3, niv: int, eveil := 24.0, elite := "") -> Monstre:
	var r := Robot.new()
	r.horde = self
	r.eveil = eveil
	r.magie = magie
	add_child(r)
	r.global_position = p
	r.maison = p
	r.preparer(esp, niv, heros)
	r.vaincu.connect(combat.ennemi_vaincu)
	if elite != "":
		Elite.de(r, elite)
	Reseau.naitre(r)
	return r


func _physics_process(dt: float) -> void:
	if envers == null or not envers.visible or Arene.dedans:
		return
	_maj_gemmes(dt)
	for k in _vides.keys():
		_vides[k] -= dt
		if _vides[k] <= 0.0:
			_vides.erase(k)
	_t -= dt
	if _t > 0.0 or envers.occupe:
		return
	_t = 0.6
	var o := Reseau.un_heros(1, heros).global_position
	_boss()
	if not actif or not Reseau.dirige_zone(1):
		return
	var n := 0
	for i in _tenus.keys():
		var l: Array = (_tenus[i] as Array).filter(func(r): return is_instance_valid(r) and not r.mort)
		if l.is_empty():
			_tenus.erase(i)
			_vides[i] = RETOUR
			continue
		_tenus[i] = l
		for r in l:
			var d := Reseau.proche(r.global_position, 1, heros)
			if d > 175.0 or r.global_position.y < Danger.sol(r.global_position.x, r.global_position.z) - 30.0:
				r.queue_free()
			elif r.global_position.distance_to(o) < 175.0:
				n += 1
	if n >= int(int(Qualite.v("monstres")) * 0.65) or heros.face_boss:
		return
	# le lieu le plus proche qui attend sa patrouille
	var places: Array = envers.cite.places
	var mieux := -1
	var dm := 130.0
	for i in places.size():
		if _tenus.has(i) or _vides.has(i) or (hash(i * 7 + 3) % 100 > 55 and Cite.zone(places[i][0].x, places[i][0].z) < 7):    # dans la nature, chaque clairière a la sienne
			continue
		var p := envers.to_global(places[i][0])
		if get_tree().get_nodes_in_group("gens_du_bas").any(func(x: Node3D) -> bool: return x.global_position.distance_to(p) < 32.0):
			continue                           # quelqu'un vit là : pas de patrouille sous son nez
		var d := p.distance_to(o)
		if d < dm and Reseau.proche(p, 1, heros) > 34.0 and absf(p.y - o.y) < 60.0 and p.distance_to(envers.cab_depart.global_position) > 45.0 and p.distance_to(repaires.colosse) > 45.0 and p.distance_to(repaires.dragon) > 75.0:
			var cam := get_viewport().get_camera_3d()
			if d < 60.0 and cam and cam.is_position_in_frustum(p):
				continue
			dm = d
			mieux = i
	if mieux >= 0:
		_poster(mieux, envers.to_global(places[mieux][0]), float(places[mieux][1]))


func _poster(i: int, c: Vector3, r: float) -> void:
	var g: Array = GROUPES[Cite.zone(c.x, c.z)]
	var l := []
	var ecart := 1.2 if Cite.zone(c.x, c.z) < 7 else 4.5
	var esp := get_world_3d().direct_space_state
	var chef := _meneur(niveau(c))
	var membres: Array = (g[randi() % g.size()] as Array).duplicate()
	for k in int(Difficulte.d().groupe):
		membres.append(membres[randi() % membres.size()])
	for nom in membres:
		for essai in 6:
			var p := c + Vector3(randf_range(-r, r), 0, randf_range(-r, r)) * 0.7
			var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 6.0, p + Vector3.DOWN * 6.0, 1)
			var t := esp.intersect_ray(q)
			if t.is_empty() or absf(t.position.y - c.y) > ecart:
				continue                       # au-dessus d'un étal, d'un toit… : ailleurs
			l.append(apparaitre(nom, (t.position as Vector3) + Vector3.UP * (3.4 if nom == "guetteur" else 0.15), niveau(p), 24.0, chef))
			chef = ""
			l[-1].set_meta("lieu", i)          # un autre joueur peut prendre la suite
			break
	if l.is_empty():
		_vides[i] = 30.0
	else:
		_tenus[i] = l


# ---------------------------------------------------------------- boss

func present(id: String) -> bool:
	return not _vides.has(id) and not Repaires.pour_de_bon(envers.monde, id)


func _boss() -> void:
	heros.face_boss = boss.values().any(func(x): return is_instance_valid(x) and x.etat == "combat")
	if not Reseau.dirige_zone(1):
		return
	for id in repaires:
		var d := Reseau.proche(repaires[id], 1, heros)
		var b = boss.get(id)
		if b != null and not is_instance_valid(b):
			boss.erase(id)
			b = null
		if b == null and d < 300.0 and actif and present(id):
			appeler(id)
		elif b != null and d > 380.0 and not b.mort:
			b.queue_free()
			boss.erase(id)


## Le dragon d'acier flotte dans le noir, derrière la rambarde du belvédère : on ne voit que sa tête, énorme, tournée vers nous
func _guetter(b: BossGeant) -> void:
	var l := PackedVector3Array()
	for i in int(BossGeant.N * BossGeant.ECART / BossGeant.PAS) + 14:
		var s := i * BossGeant.PAS
		l.append(b.maison + Vector3(sin(s * 0.006) * 40.0, 34.0 - s * 0.3, -118.0 - s * 0.95))
	b._onde = 0.0
	b._onde_but = 0.0
	b.poser_sur(l)
	for x in [-34.0, 34.0]:                # deux lueurs, pour que sa gueule se détache de la nuit
		var o := OmniLight3D.new()
		o.light_color = Color(0.75, 0.55, 1.0)
		o.light_energy = 26.0
		o.omni_range = 95.0
		o.shadow_enabled = false
		b.add_child(o)
		o.top_level = true
		o.global_position = b.maison + Vector3(x, 58.0, -62.0)


func appeler(id: String) -> Boss:
	var seul := Arene.a_la_sienne(id)
	var b: Boss = BossGeant.new() if seul and id == "dragon" else Boss.creer(id)
	b.horde = self
	b.magie = magie
	b.maison = repaires.get(id, FaceCachee.CENTRE)      # Monsieur Lune se bat chez lui
	b.set_meta("sanctuaire", true)
	var f := Boss.fiche_de(id)
	add_child(b)
	b.global_position = b.maison
	b.preparer(id, Galerie.niveau(id, int(f.niveau) + int(combat.boss_vaincus.get(id, 0)) * 3), heros)
	if seul:
		b.porte = Arene.seuil.bind(envers.monde, id, b)
		if b is BossGeant:
			_guetter(b)
	Reseau.naitre(b)
	b.vaincu.connect(combat.ennemi_vaincu)
	b.vaincu.connect(func(_c: Cible) -> void:
		_vides[id] = RETOUR_BOSS
		boss.erase(id)
		envers.monde.repaires.recompenser(id))
	b.reveille.connect(func(x: Boss) -> void:
		envers.monde.interface.annoncer(String(x.fiche.nom).to_upper(), x.fiche.couleur, String(x.fiche.titre).to_upper()))
	b.enrage.connect(func(x: Boss) -> void: envers.monde.ecran.message("%s s'enrage !" % x.fiche.nom, x.fiche.couleur))
	boss[id] = b
	return b
