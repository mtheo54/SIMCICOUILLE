class_name Habitants
extends Node3D
## Tous les habitants, en haut et en bas : où ils se tiennent, à qui l'on parle, et ce que la conversation propose
## (nouvelles, missions, quête du tableau, rêve à rendre).

const PORTEE := 2.9

var monde: Node
var missions: Missions
var gens := {}                           # id → Habitant (ceux qui ont un nom)
var passants: Array[Habitant] = []
var proche: Habitant                     # celui à qui l'on peut parler maintenant
var _n := 0
var _bas_pret := false
var foule: Foule                         # les gens ordinaires de la ville du dessous
var _dit := {}                           # id → numéro du dernier salut


func preparer(m: Node) -> void:
	monde = m
	for n in get_children():
		n.queue_free()
	gens.clear()
	passants.clear()
	proche = null
	_n = 0
	_bas_pret = false
	foule = null


## Les postes du village ; il faut que les murs soient connus du moteur physique, donc quelques images après la construction
func _installer() -> void:
	var gen: GenMonde = monde.gen
	var place := Vector2(0, 18)
	var ronde := func(a: float, r: float) -> Vector2: return place + Vector2(sin(a), cos(a)) * r
	var porte: Vector2 = gen.portes[0][0]
	var pe := Vector2(40, 10)
	var postes := {
		"maud": [ronde.call(0.2, 10.4), place], "anselme": [Vector2(-3.4, 5.6), place], "isaure": [ronde.call(3 * TAU / 7 + 0.2, 10.4), place],
		"odilon": [pe + (place - pe).normalized() * 14.5, place], "zelie": [Vector2(15, -22), place], "colin": [Vector2(-20, 20.5), place],
		"pip": [Vector2(-5.0, 23.0), place], "berthe": [porte - porte.normalized() * 9.0 + porte.normalized().orthogonal() * 3.4, Vector2.ZERO],
	}
	if monde.lieux_nuit.has("ysolde"):
		var y: Vector3 = monde.lieux_nuit.ysolde
		var f: float = monde.lieux_nuit.ysolde_face
		postes["ysolde"] = [Vector2(y.x, y.z), Vector2(y.x, y.z) + Vector2(sin(f), cos(f)) * 5.0]
	for id in postes:
		var h := Habitant.new().preparer(id, Paroles.GENS[id], gen)
		add_child(h)
		var p := _place(postes[id][0])
		var v: Vector2 = (postes[id][1] as Vector2) - Vector2(p.x, p.z)
		h.global_position = p
		h.poste = p
		h.face = atan2(v.x, v.y)
		h.rotation.y = h.face
		h.solide()
		gens[id] = h
	# les passants : un par bout de rue
	var rng := RandomNumberGenerator.new()
	rng.seed = gen.graine + 55
	for i in 8:
		var r: Array = gen.rues[i % gen.rues.size()]
		var d: Vector2 = ((r[1] as Vector2) - (r[0] as Vector2)).normalized()
		var n := Vector2(-d.y, d.x) * (1.7 if i % 2 else -1.7)
		var h := Habitant.new().preparer("passant%d" % i, {"nom": "", "modele": "passante" if i % 2 else "passant", "couleur": Color.WHITE, "voix": 300.0 + 60.0 * i, "petit": rng.randf_range(0.92, 1.05)}, gen)
		add_child(h)
		var t0 := rng.randf_range(0.12, 0.4)
		h.trajet = [(r[0] as Vector2).lerp(r[1], t0) + n, (r[0] as Vector2).lerp(r[1], t0 + rng.randf_range(0.3, 0.5)) + n]
		var p: Vector2 = (h.trajet[0] as Vector2).lerp(h.trajet[1], rng.randf())
		h.global_position = Vector3(p.x, gen.hauteur(p.x, p.y), p.y)
		passants.append(h)
	Figurants.installer(self, gen)


## L'endroit libre le plus proche du poste voulu (ni mur, ni étal, ni arbre)
func _place(v: Vector2) -> Vector3:
	for k in 60:
		var q := v + Vector2.from_angle(k * 2.4) * 0.35 * sqrt(float(k))
		var p := Vector3(q.x, monde.gen.hauteur(q.x, q.y), q.y)
		if _vide(p, 0.5):
			return p
	return Vector3(v.x, monde.gen.hauteur(v.x, v.y), v.y)


func _vide(p: Vector3, r: float) -> bool:
	var s := SphereShape3D.new()
	s.radius = r
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = s
	q.collision_mask = 1
	q.transform.origin = p + Vector3.UP * (r + 0.55)
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Ceux du dessous : près de la cabine ou dans les dégagements de leur quartier, dos au mur si possible
func _installer_bas() -> void:
	var e: Envers = monde.envers
	var pris: Array[Vector3] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 4177
	for id in Paroles.GENS:
		var f: Dictionary = Paroles.GENS[id]
		if not f.has("zone"):
			continue
		var p := _place_bas(e, int(f.zone), pris, rng, id == "mira")
		if p == Vector3.INF:
			push_warning("pas de place en bas pour " + id)
			continue
		pris.append(p)
		var h := Habitant.new().preparer(id, f, monde.gen, true)
		add_child(h)
		h.global_position = p
		h.poste = p
		h.face = _vers_le_vide(p)
		h.rotation.y = h.face
		h.reve_rendu = f.has("reve") and missions.reves.has(f.reve)
		h.solide()
		gens[id] = h
	foule = Foule.new()
	foule.hab = self
	add_child(foule)
	foule.peupler(int(Qualite.v("foule")))


func _place_bas(e: Envers, zone: int, pris: Array[Vector3], rng: RandomNumberGenerator, cabine: bool) -> Vector3:
	var centres: Array = []
	for p in e.cite.places:
		if Cite.zone(p[0].x, p[0].z) == zone:
			centres.append(p)
	centres.sort_custom(func(a, b): return (a[0] as Vector3).distance_to(Envers.PORTE) < (b[0] as Vector3).distance_to(Envers.PORTE))
	for essai in 700:
		var c := Envers.PORTE
		var r := 13.0
		if not cabine:
			if centres.is_empty():
				return Vector3.INF
			# d'abord les dégagements les plus proches de l'arrivée
			var k := rng.randi_range(0, mini(centres.size() - 1, 2 + essai / 40))
			c = centres[k][0]
			r = float(centres[k][1]) + 5.0
		var q := c + Vector3(rng.randf_range(-r, r), 0, rng.randf_range(-r, r))
		var g := e.to_global(q)
		var ray := PhysicsRayQueryParameters3D.create(g + Vector3.UP * 5.0, g + Vector3.DOWN * 5.0, 1)
		var t := get_world_3d().direct_space_state.intersect_ray(ray)
		if t.is_empty() or (t.normal as Vector3).y < 0.96 or absf(t.position.y - Danger.sol(g.x, g.z)) > 0.35 or not _vide(t.position, 0.75):
			continue
		if pris.any(func(x): return x.distance_to(t.position) < 24.0) or (cabine and (t.position as Vector3).distance_to(e.to_global(Envers.PORTE)) < 5.0):
			continue
		# jamais au milieu de la chaussée : quelque chose derrière lui à moins de 5 m
		var mur := false
		for a in 8:
			var d := Vector3(sin(a * TAU / 8), 0, cos(a * TAU / 8))
			mur = mur or not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(t.position + Vector3.UP, t.position + Vector3.UP + d * (5.0 if essai < 400 else 14.0), 1)).is_empty()
		if mur:
			return t.position
	return Vector3.INF


## La direction la plus dégagée : il tourne le dos au mur
func _vers_le_vide(p: Vector3) -> float:
	var v := Vector3.ZERO
	for a in 16:
		var d := Vector3(sin(a * TAU / 16), 0, cos(a * TAU / 16))
		var t := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP, p + Vector3.UP + d * 12.0, 1))
		v += d * (12.0 if t.is_empty() else p.distance_to(t.position))
	return atan2(v.x, v.z)


func _physics_process(_dt: float) -> void:
	_n += 1
	if _n == 6:
		_installer()
	if not _bas_pret and monde.en_bas and monde.envers.construit and not monde.envers.occupe and Arene.dedans == null and _n > 6:
		_bas_pret = true
		_installer_bas()


func _process(dt: float) -> void:
	if _n < 7 or monde.heros == null:
		return
	var h: Heros = monde.heros
	proche = null
	var mieux := PORTEE
	var dedans: bool = monde.en_bas
	if foule:
		foule.vivre(dt)
	for x: Habitant in gens.values() + passants:
		if x.bas != dedans or (foule and x.fiche.has("citadin") and not foule.la(x)):
			x.visible = false
			continue
		var d := x.global_position.distance_to(h.global_position)
		x.vivre(dt, h, d)
		if d >= PORTEE or not h.au_sol or h.skate.sur or x.bulle_t > 0.0:
			continue
		if x.fiche.nom != "":                 # quelqu'un qui a des choses à dire passe avant un simple passant
			d -= PORTEE
		if d < mieux:
			mieux = d
			proche = x


func invite() -> String:
	if proche == null or monde.dialogue.visible:
		return ""
	return "%s : PARLER%s" % [Touches.nom("agir"), " À " + String(proche.fiche.nom).to_upper() if proche.fiche.nom != "" else ""]


func agir() -> bool:
	if proche == null or monde.dialogue.visible:
		return false
	monde.combat.relacher()
	if proche.fiche.nom == "":
		var mots: Array = proche.fiche.get("mots", Paroles.PASSANTS)
		proche.dire(mots[randi() % mots.size()])
		ThemeOnirique.son(monde.interface, float(proche.fiche.voix), 0.12)
		return true
	parler(proche)
	return true


# ---------------------------------------------------------------- la conversation

## Ce qui flotte au-dessus de sa tête : « F » le fil d'or mène à lui, « ! » a quelque chose à demander, « ? » attend un résultat, « ♥ » un rêve à rendre
func signe(id: String) -> String:
	if not Paroles.GENS.has(id):             # quelqu'un de passage (Surprises)
		return "!"
	if monde.trame.attend(id):
		return "F"
	if missions.a_rendre() == id or missions.attend_livraison(id):
		return "?"
	var f: Dictionary = Paroles.GENS[id]
	if f.has("reve") and not missions.reves.has(f.reve) and monde.combat.boss_vaincus.has(f.reve):
		return "R"
	if f.has("quete") and not monde.quetes.acceptee(f.quete) and monde.quetes.permise(f.quete):
		return "!"
	var m = missions.proposee(id) if missions.en_cours() == null else null
	return "!" if m != null and missions.permise(m) else ""


var _matin := {}


func parler(h: Habitant) -> void:
	var id := h.id
	var f: Dictionary = h.fiche
	var d: Dialogue = monde.dialogue
	d.ouvrir(h)
	if f.has("action"):                      # quelqu'un de passage (Surprises)
		(f.action as Callable).call()
		return
	if monde.trame.attend(id):
		d.dire(monde.trame.dits(), func():
			d.fermer()
			monde.trame.entendu(id))
		return
	if missions.attend_livraison(id):
		d.dire([missions.livrer_a(id)] if missions.active.genre == "tournee" else [], func(): _apres_livraison(h))
		return
	if missions.a_rendre() == id:
		var m: Dictionary = missions.active
		var bilan := missions.finir()
		d.dire(m.merci, func(): _menu(h, false), bilan)
		return
	if monde.trame.jour and Paroles.MATIN.has(id) and not _matin.has(id):      # son premier jour
		_matin[id] = true
		d.dire([Paroles.MATIN[id]], func(): _menu(h))
		return
	if f.has("reve"):
		_reveur(h)
		return
	var i := int(_dit.get(id, -1)) + 1
	_dit[id] = i
	d.dire([f.bonjour[i % f.bonjour.size()]], func(): _menu(h))


func _apres_livraison(h: Habitant) -> void:
	if missions.active != null and missions.active.genre == "livrer":
		var m: Dictionary = missions.active
		var bilan := missions.finir()
		monde.dialogue.dire(m.merci, func(): _menu(h, false), bilan)
	else:
		_menu(h, false)


func _menu(h: Habitant, neuf := true) -> void:
	var id := h.id
	var f: Dictionary = h.fiche
	var d: Dialogue = monde.dialogue
	var l := []
	var m = missions.proposee(id)
	var ec = missions.en_cours()
	if ec != null and ec.qui == id:
		l.append(["Où j'en suis ?", func(): d.dire([ec.rappel, missions.bilan_texte()], _menu.bind(h, false))])
		l.append(["J'abandonne", func():
			missions.abandonner()
			d.dire(["Bon. Ça arrive. La porte reste ouverte."], _menu.bind(h, false))])
	elif m != null and (ec == null or neuf):
		var ferme: bool = not missions.permise(m)
		l.append(["Mission : %s%s" % [m.titre, "  (niveau %d)" % m.niveau if ferme else ""], func():
			if ferme:
				d.dire(["J'ai bien quelque chose… mais pas encore. Reviens quand tu seras niveau %d." % m.niveau], _menu.bind(h, false))
			elif ec != null:
				d.dire(["Tu as déjà « %s » sur les bras. Une chose à la fois." % ec.titre], _menu.bind(h, false))
			else:
				_proposer(h, m), true])
	if f.has("quete"):
		var i: int = f.quete
		var q: Quetes = monde.quetes
		var t: String = Quetes.LISTE[i].titre
		if not q.acceptee(i):
			l.append(["« %s »%s" % [t, "" if q.permise(i) else "  (niveau %d)" % Quetes.LISTE[i].niveau], func():
				if not q.permise(i):
					d.dire(["C'est mon histoire du tableau. Elle peut attendre que tu sois niveau %d." % Quetes.LISTE[i].niveau], _menu.bind(h, false))
				else:
					d.dire([Quetes.LISTE[i].texte], func(): d.choisir([["J'y vais", func():
						q.accepter(i)
						d.dire(["Merci. Un vrai sanctuaire s'ouvrira au bout, à ce qu'on raconte."], _menu.bind(h, false)), true], ["Pas maintenant", _menu.bind(h, false)]])), true])
		elif not q.finie(i):
			l.append(["À propos de « %s »" % t, func(): d.dire(["%s. C'est là que tu en es, non ?" % Quetes.LISTE[i].etapes[q.etape(i)][3]], _menu.bind(h, false))])
	for c in f.get("causer", []):
		l.append([c[0], func(): d.dire(c[1], _menu.bind(h, false))])
	l.append(["Au revoir", d.fermer])
	d.choisir(l)


func _proposer(h: Habitant, m: Dictionary) -> void:
	var d: Dialogue = monde.dialogue
	d.dire(m.dit, func(): d.choisir([["J'accepte", func():
		missions.accepter(m)
		d.fermer(), true], ["Pas maintenant", _menu.bind(h, false)]], missions.resume(m)))


## Ceux d'en bas dont un gros boss porte le rêve
func _reveur(h: Habitant) -> void:
	var f: Dictionary = h.fiche
	var d: Dialogue = monde.dialogue
	var r: Dictionary = Paroles.REVES[f.reve]
	var boss: String = Boss.FICHES.get(f.reve, Boss.fiche_de(f.reve)).nom
	if missions.reves.has(f.reve):
		var i := int(_dit.get(h.id, -1)) + 1
		_dit[h.id] = i
		d.dire([r.apres[i % r.apres.size()]], d.fermer)
	elif monde.combat.boss_vaincus.has(f.reve):
		d.dire([f.bonjour[0]], func(): d.choisir([["Lui rendre son rêve : « %s »" % r.titre, func():
			var bilan := missions.rendre_reve(f.reve, h)
			d.dire(r.rendre, d.fermer, bilan), true], ["Pas maintenant", d.fermer]]))
	else:
		d.dire([f.bonjour[randi() % f.bonjour.size()]] + r.avant, func(): d.choisir([["Où est ce rêve, maintenant ?", func():
			d.dire([("Il a pris un nom, il paraît. %s. Et il est devenu très grand." % boss) + ("" if f.reve in ["colosse", "dragon"] else " C'est là-haut, chez toi.")], d.fermer)], ["Au revoir", d.fermer]]))
