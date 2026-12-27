class_name Talents
extends Node3D
## Le talent de chaque classe : un pouvoir à elle seule, en plus des sorts forgés. Le héros a ceux de ses deux classes.
##   T (LB + RB à la manette) : talent de la première classe ; G (LB + Y) : talent de la seconde.
## Il ne coûte pas de mana, il se recharge. Il grandit avec le niveau de la classe :
##   niveau 5 : recharge 25 % plus courte ; niveau 10 : moitié plus fort ; niveau 15 : deux charges.
## Les dégâts suivent le niveau du héros, comme la vie des monstres.

const PALIERS := {5: "recharge 25 % plus courte", 10: "moitié plus fort", 15: "deux charges"}
## nom, ce qu'il fait (une phrase), secondes de recharge
const LISTE := {
	"magicien": ["Concentration", "Une onde repousse les ennemis, puis tes trois prochains sorts sont instantanés, sans mana, et deux fois plus forts.", 18.0],
	"scientifique": ["Bobine", "Pendant 7 s, des arcs électriques sautent de toi vers tout ce qui approche.", 20.0],
	"ingenieur": ["Tourelle", "Pose une tourelle qui tire toute seule sur les ennemis pendant 16 s.", 20.0],
	"batisseur": ["Rempart", "Un mur sort de terre, soulève les ennemis et arrête les tirs ; tu gagnes une armure.", 16.0],
	"combattant": ["Cri de guerre", "Les ennemis proches chancellent ; pendant 8 s tu frappes 35 % plus fort et tu encaisses 30 % de moins.", 20.0],
	"pilote": ["Bombardement", "Un drone largue une ligne de six bombes devant toi.", 18.0],
	"medecin": ["Dôme de soin", "Pendant 8 s, une zone te soigne, te protège à moitié et ralentit les ennemis qui y entrent.", 20.0],
	"hors_la_loi": ["Fumigène", "Tu disparais 5 s : les ennemis te perdent, et ton prochain coup fait le triple.", 18.0],
	"policier": ["Grenade éblouissante", "Sonne tout le monde 3 s dans un grand rayon ; les ennemis touchés prennent 30 % de dégâts en plus.", 18.0],
	"entrepreneur": ["Contrat", "Met à prix les trois ennemis les plus forts : 50 % de dégâts en plus sur eux, et le triple d'expérience.", 18.0],
	"survivaliste": ["Pièges", "Jette trois pièges à mâchoires : le premier qui marche dessus est cloué sur place et saigne.", 15.0],
	"artiste": ["Doublure", "Peint un double de toi : les ennemis l'attaquent pendant 6 s, puis il explose en couleurs.", 18.0],
	"athlete": ["Enchaînement", "Tu bondis d'un ennemi à l'autre, cinq coups de suite, intouchable.", 14.0],
	"samourai": ["Mille entailles", "Le sabre rentre au fourreau, le temps se suspend : tout ce que tu vois à douze mètres est tranché d'un coup.", 18.0],
	"furry": ["Neuf vies", "Griffe les ennemis à 8 m et récupère 3 % de ta vie par cible, jusqu’à 9 %.", 16.0],
	"conducteur": ["Phare plein feu", "Un énorme flash aveuglant de lumière frappe et étourdit tout ce qui est devant toi.", 14.0],
	"floriste": ["Blumenregen", "Fait pleuvoir un déluge de fleurs colorées autour de toi : gros dégâts et ralentissement. « Blumen für alle ! »", 14.0],
}
const SOL_Y := 0.12

var gestes := Gestes.new(self)
var surprises: Surprises                # le grelot du colporteur
var combat: Combat
var heros: Heros
var sorts: Sorts
var magie: Magie
var jauges := {}                         # classe -> [charges, secondes avant la suivante]
var force := 0.0                         # cri de guerre : secondes restantes
var concentre := 0                       # sorts offerts par la concentration
var concentre_t := 0.0
var cache := 0.0                         # fumigène : invisible
var triple := 0.0                        # fumigène : le prochain coup fait le triple
var eclat := {}                          # classe -> 1 à 0, l'affichage fête la recharge
var _voile := false
var _bobine := 0.0
var _bobine_t := 0.0
var _bobine_p := 1.0
var _dome := 0.0
var _dome_t := 0.0
var _dome_p := 1.0
var _dome_c := Vector3.ZERO
var _double := 0.0
var _double_p := 1.0
var leurre: Leurre                       # la doublure : un seul, jamais détruit (des tirs peuvent encore le viser)
var _serie: Array = []
var _serie_t := 0.0
var _serie_n := 0
var _serie_p := 1.0


func preparer(c: Combat) -> void:
	combat = c
	heros = c.heros
	sorts = c.sorts
	magie = c.magie
	leurre = Leurre.new()
	leurre.top_level = true
	add_child(leurre)


func niveau(id: String) -> int:
	var i := combat.duo.find(id)
	return int(combat.niveaux_spe[i]) if i >= 0 else 1


func charges_max(id: String) -> int:
	return 2 if niveau(id) >= 15 else 1


func recharge(id: String) -> float:
	return float(LISTE[id][2]) * (0.75 if niveau(id) >= 5 else 1.0) * (combat.missions.mult_talent() if combat.missions else 1.0) * maxf(1.0 - Serie.k("talent"), 0.3)


## 1 au premier niveau du héros ; suit la vie des monstres
func puissance(id: String) -> float:
	return (1.0 + 0.2 * (combat.niveau_heros() - 1)) * (1.5 if niveau(id) >= 10 else 1.0)


func jauge(id: String) -> Array:
	if not jauges.has(id):
		jauges[id] = [charges_max(id), 0.0]
	return jauges[id]


func pret(id: String) -> bool:
	return int(jauge(id)[0]) > 0


## Le bouton : i = 0 première classe du duo, 1 seconde. Vrai si le talent est parti.
func lancer(i: int) -> bool:
	var id: String = combat.duo[i]
	if not heros.actif_combat() or not heros.actif or heros.fige or heros.skate.sur or combat._etourdi > 0.0:
		return false
	var j := jauge(id)
	if int(j[0]) <= 0:
		combat.arene.message("%s : encore %d s" % [LISTE[id][0], ceili(float(j[1]))], Color(Specialites.LISTE[id].couleur).lightened(0.3))
		return false
	if not call("_" + id, puissance(id)):
		return false
	if int(j[0]) == charges_max(id):
		j[1] = recharge(id)
	j[0] = int(j[0]) - 1
	var col: Color = Specialites.LISTE[id].couleur
	Vfx.onde(sorts, heros.global_position + Vector3.UP * 0.2, col, 3.0, 0.35)
	magie.cercle_runes(heros.global_position, 1.5, col, 0.8)
	heros.secouer(0.2)
	Reseau.acte("talent", [col])
	if combat.quetes:
		combat.quetes.compter("talent", id)
	combat.change.emit()
	return true


func vider() -> void:
	for id in combat.duo:
		jauges[id] = [charges_max(id), 0.0]


# ================================================================ ce que les talents changent aux coups

## Les dégâts du héros passent par ici (sorts, armes, tourelles)
func amplifie(c: Cible, d: float) -> float:
	if d <= 0.0:
		return d
	combat.maitres.nourrir(0.012)
	if combat.missions:
		d *= combat.missions.mult_degats()
	d = gestes.amplifie(c, d) * Serie.mult_degats(combat) * (surprises.mult_degats() if surprises else 1.0) * Reliques.mult_degats(combat, c) * Reseau.clans.mult_degats()
	Serie.a_blesse(combat, d)
	if force > 0.0:
		d *= 1.35
	if triple > 0.0 and d > 2.0:
		d *= 3.0
		triple = 0.0
		cache = 0.0
		combat.arene.message("Coup dans l'ombre ×3", Color(0.8, 0.75, 0.9))
	if combat.a("hors_la_loi") and c is Monstre and not c is Boss and not (c as Monstre).alerte and (c as Monstre).eveil > 0.0:
		d *= 2.0                               # il ne l'a pas vu venir
	if combat.a("pilote") and not heros.au_sol and not heros.nage:
		d *= 1.25
	if combat.a("survivaliste") and combat.pv < combat.pv_max * 0.4:
		d *= 1.4
	if combat.a("conducteur") and Sorts.element_courant == "lumiere":
		d *= 1.25
	if combat.a("floriste"):
		d *= 2.0
	return d


## Les dégâts reçus
func encaisse(d: float) -> float:
	if _dome > 0.0 and heros.global_position.distance_to(_dome_c) < 5.8:
		d *= 0.55
	if combat.a("floriste"):
		d *= 0.65
	return d * (0.7 if force > 0.0 else 1.0) * Serie.mult_recus() * Reliques.mult_recus(combat)


func _physics_process(dt: float) -> void:
	if combat == null:
		return
	gestes.avancer(dt)
	for id in combat.duo:
		var j := jauge(id)
		var mx := charges_max(id)
		if int(j[0]) < mx:
			j[1] = float(j[1]) - dt
			if float(j[1]) <= 0.0:
				j[0] = int(j[0]) + 1
				j[1] = recharge(id) if int(j[0]) < mx else 0.0
				eclat[id] = 1.0
				Bruits.jouer(heros, "sonnette", heros.global_position, 2.0, -16.0)
	for id in eclat.keys():
		eclat[id] = maxf(float(eclat[id]) - dt * 1.6, 0.0)
	force = maxf(force - dt, 0.0)
	concentre_t = maxf(concentre_t - dt, 0.0)
	if concentre_t <= 0.0:
		concentre = 0
	triple = maxf(triple - dt, 0.0)
	cache = maxf(cache - dt, 0.0)
	Monstre.fumee = cache > 0.0
	if _voile != (cache > 0.0):
		_voile = cache > 0.0
		_transparence(_voile)
	if _bobine > 0.0:
		_tic_bobine(dt)
	if _dome > 0.0:
		_tic_dome(dt)
	if _double > 0.0:
		_tic_double(dt)
	if not _serie.is_empty():
		_tic_serie(dt)


func _exit_tree() -> void:
	Monstre.fumee = false


func _ennemis(p: Vector3, r: float) -> Array:
	return sorts.dans_sphere(p, r).filter(func(c): return c is Cible and c != heros and not (c as Cible).mort)


func _plat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z).normalized()


## Le sol devant le héros, dans la direction regardée
func _devant(d: float, cote := 0.0) -> Vector3:
	var av := _plat(-combat.cam.global_basis.z)
	return magie.sol_pres(heros.global_position + av * d + av.cross(Vector3.UP) * cote, heros.global_position.y)


# ================================================================ les talents

func _magicien(p: float) -> bool:
	concentre = 3
	concentre_t = 10.0
	# l'onde lui fait la place de lancer : il est le plus fragile une fois encerclé
	var o := heros.global_position
	Vfx.onde(sorts, o + Vector3.UP * 0.5, Color(0.62, 0.42, 1.0), 7.0, 0.4)
	for c in _ennemis(o, 6.5):
		_sonner(c, 1.4)
		sorts.toucher(c, 30.0 * p, _plat((c as Node3D).global_position - o) * 10.0 + Vector3.UP * 3.0)
	magie.eclats_visuels(heros.global_position + Vector3.UP, Color(0.72, 0.5, 1.0), 14, 2.5)
	magie.cercle_runes(heros.global_position, 3.0, Color(0.62, 0.42, 1.0), 2.0)
	Bruits.jouer(heros, "incante", heros.global_position, 1.8)
	return true


## La puissance qu'un sort de la concentration prend en plus
func consommer() -> float:
	if concentre <= 0:
		return 1.0
	concentre -= 1
	return 2.0 * (1.5 if niveau("magicien") >= 10 else 1.0)


func _scientifique(p: float) -> bool:
	_bobine = 7.0
	_bobine_t = 0.0
	_bobine_p = p
	Bruits.jouer(heros, "charge", heros.global_position, 1.4)
	return true


func _tic_bobine(dt: float) -> void:
	_bobine -= dt
	_bobine_t -= dt
	var o := heros.global_position + Vector3.UP * 1.3
	var bleu := Color(0.35, 0.85, 1.0)
	if randf() < dt * 14.0:
		var a := randf() * TAU
		Vfx.eclair(sorts, o, o + Vector3(cos(a) * 1.4, randf_range(-1.0, 0.8), sin(a) * 1.4), bleu, 0.02, 0.12)
	if _bobine_t > 0.0:
		return
	_bobine_t = 0.45
	var l := _ennemis(o, 9.0)
	l.sort_custom(func(a, b): return (a as Node3D).global_position.distance_squared_to(o) < (b as Node3D).global_position.distance_squared_to(o))
	for i in mini(l.size(), 3):
		var c: Cible = l[i]
		var m := c.milieu()
		Vfx.eclair(sorts, o, m, bleu, 0.07, 0.22)
		Vfx.eclair(sorts, o, m, Color(0.92, 0.98, 1.0), 0.025, 0.16)
		sorts.toucher(c, 5.5 * _bobine_p, (m - o).normalized() * 2.0, m)
	if not l.is_empty():
		Vfx.flash(sorts, o, bleu, 3.0, 7.0, 0.15)
		Bruits.jouer(heros, "laser", o, 1.6, -4.0)


func _ingenieur(p: float) -> bool:
	var ou := _devant(1.8, 1.7)
	var t := Tourelle.new()
	t.talents = self
	t.degats = 7.0 * p
	add_child(t)
	t.global_position = ou
	Vfx.gerbe(sorts, ou, "poussiere", 20, 0.6)
	Bruits.jouer(heros, "servo", ou, 1.0)
	return true


func _batisseur(p: float) -> bool:
	var d := _plat(-combat.cam.global_basis.z)
	var r := Rempart.new()
	add_child(r)
	r.monter(self, _devant(3.2), d, p)
	combat.armure(combat.pv_max * (0.3 if niveau("batisseur") < 10 else 0.45), 9.0)
	Bruits.jouer(heros, "choc", heros.global_position, 0.7, 4.0)
	heros.secouer(0.5)
	return true


func _combattant(p: float) -> bool:
	force = 8.0 if niveau("combattant") < 10 else 12.0
	var o := heros.global_position
	var rouge := Color(1.0, 0.3, 0.18)
	for r in 3:
		get_tree().create_timer(r * 0.09).timeout.connect(func(): Vfx.onde(sorts, heros.global_position + Vector3.UP * (0.3 + r * 0.6), rouge, 9.0 - r, 0.45))
	Distorsion.anneau_sol(magie, o, 8.0, 0.5, 0.05)
	for c in _ennemis(o, 9.0):
		_sonner(c, 1.6)
		sorts.toucher(c, 10.0 * p, _plat((c as Node3D).global_position - o) * 6.0 + Vector3.UP * 2.0)
	Bruits.jouer(heros, "rugit", o, 1.7, 2.0)
	combat.arene.hitstop(0.06)
	return true


func _pilote(p: float) -> bool:
	var d := _plat(-combat.cam.global_basis.z)
	var v := combat.visee()
	var but: Vector3 = v.point
	var loin := clampf(Vector2(but.x - heros.global_position.x, but.z - heros.global_position.z).length(), 7.0, 32.0)
	var centre := heros.global_position + d * loin
	var dr := Drone.new()
	dr.talents = self
	dr.degats = 55.0 * p
	dr.depart = centre - d * 7.5
	dr.dir = d
	add_child(dr)
	Bruits.jouer(heros, "servo", heros.global_position, 0.6, 4.0)
	return true


func _medecin(p: float) -> bool:
	_dome = 8.0
	_dome_t = 0.0
	_dome_p = p
	_dome_c = magie.sol_pres(heros.global_position, heros.global_position.y)
	var vert := Color(0.45, 1.0, 0.55)
	magie.cercle_runes(_dome_c, 5.5, vert, 8.0)
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	m.mesh = s
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/bouclier.gdshader")
	mat.set_shader_parameter("couleur", vert)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.global_position = _dome_c
	m.scale = Vector3.ONE * 0.2
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3.ONE * 5.5, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(7.3)
	tw.tween_property(m, "scale", Vector3.ONE * 0.05, 0.3)
	tw.tween_callback(m.queue_free)
	Bruits.jouer(heros, "sonnette", _dome_c, 1.2)
	return true


func _tic_dome(dt: float) -> void:
	_dome -= dt
	_dome_t -= dt
	if _dome_t > 0.0:
		return
	_dome_t = 0.5
	if heros.global_position.distance_to(_dome_c) < 5.8:
		combat.soigner(combat.pv_max * (0.028 if niveau("medecin") < 10 else 0.04))
	for c in _ennemis(_dome_c + Vector3.UP, 5.5):
		(c as Cible).affaiblir(1.25, 1.0)
		if not c is Boss:
			(c as Cible)._gel = maxf((c as Cible)._gel, 0.14)      # il patauge
		sorts.toucher(c, 4.0 * _dome_p, Vector3.ZERO)
	Vfx.gerbe(sorts, _dome_c + Vector3.UP * 0.5, "magie", 14, 2.6, Color(0.5, 1.0, 0.6))


func _hors_la_loi(p: float) -> bool:
	cache = 5.0
	triple = 8.0
	var o := heros.global_position
	for i in 5:
		Vfx.gerbe(sorts, o + Vector3(sin(i * 1.26), 0.2, cos(i * 1.26)) * 1.1, "poussiere", 12, 0.8)
	Vfx.gerbe(sorts, o, "fumee", 14, 0.7)
	for c in _ennemis(o, 6.0):
		_sonner(c, 0.8)
	Bruits.jouer(heros, "spores", o, 0.7, 6.0)
	return true


## Le héros en fumée : à peine visible
func _transparence(oui: bool) -> void:
	if heros.corps == null:
		return
	var ombre: StandardMaterial3D = null
	if oui:
		ombre = StandardMaterial3D.new()
		ombre.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ombre.albedo_color = Color(0.32, 0.28, 0.42, 0.3)
		ombre.rim_enabled = true
		ombre.rim = 1.0
	for mi in heros.corps.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = ombre


func _policier(p: float) -> bool:
	var but := heros.global_position + _plat(-combat.cam.global_basis.z) * 5.0
	var v := combat.visee()
	if (v.point as Vector3).distance_to(heros.global_position) < 18.0:
		but = v.point
	but = magie.sol_pres(but, heros.global_position.y)
	var g := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.07
	cy.bottom_radius = 0.07
	cy.height = 0.22
	g.mesh = cy
	g.material_override = _mat(Color(0.25, 0.4, 0.9), 0.6)
	add_child(g)
	var o := heros.main()
	var tw := g.create_tween()
	tw.tween_method(func(u: float):
		g.global_position = o.lerp(but, u) + Vector3.UP * sin(u * PI) * 2.2
		g.rotation = Vector3(u * 14.0, 0, u * 6.0), 0.0, 1.0, 0.4)
	tw.tween_callback(func():
		g.queue_free()
		_eblouir(but + Vector3.UP * 0.4, p))
	Bruits.jouer(heros, "lame", o, 0.7)
	return true


func _eblouir(ou: Vector3, p: float) -> void:
	Vfx.flash(sorts, ou + Vector3.UP, Color(0.92, 0.96, 1.0), 26.0, 24.0, 0.7)
	Vfx.boule(sorts, ou, Color(0.9, 0.95, 1.0), 2.2, 0.25)
	Vfx.onde(sorts, ou, Color(0.6, 0.75, 1.0), 8.0, 0.4)
	Distorsion.choc(magie, ou, 7.0, 0.7)
	combat.arene.flash_ecran(0.18)
	Bruits.jouer(heros, "tonnerre", ou, 1.9, 2.0)
	for c in _ennemis(ou, 8.0):
		_sonner(c, 3.0 if niveau("policier") < 10 else 4.0)
		(c as Cible).affaiblir(1.3, 6.0)
		sorts.toucher(c, 12.0 * p, _plat((c as Node3D).global_position - ou) * 3.0)


func _entrepreneur(p: float) -> bool:
	var l := _ennemis(heros.global_position, 26.0)
	l = l.filter(func(c): return c is Monstre)
	if l.is_empty():
		combat.arene.message("Personne à mettre à prix ici", Color(1.0, 0.85, 0.3))
		return false
	l.sort_custom(func(a, b): return (a as Cible).pv > (b as Cible).pv)
	var or_ := Color(1.0, 0.85, 0.3)
	for i in mini(l.size(), 3 if niveau("entrepreneur") < 10 else 5):
		var c: Monstre = l[i]
		c.affaiblir(1.5, 14.0)
		if not c.prime:
			c.prime = true
			c._xp *= 3.0
		var pr := Prime.new()
		add_child(pr)
		pr.suivre(c)
		# la première pièce est lourde
		var o := heros.main()
		magie.faisceau(o, c.milieu(), 0.03, or_, 0.25, 3.0)
		sorts.toucher(c, 22.0 * p, Vector3.UP * 3.0)
		Vfx.gerbe(sorts, c.milieu(), "etincelles", 30, 0.9, or_)
	Bruits.jouer(heros, "gemme", heros.global_position, 0.7, 4.0)
	return true


func _survivaliste(p: float) -> bool:
	var d := _plat(-combat.cam.global_basis.z)
	for i in 3:
		var a := (i - 1) * 0.55
		var pt := Piege.new()
		pt.talents = self
		pt.degats = 10.0 * p
		add_child(pt)
		pt.jeter(heros.main(), magie.sol_pres(heros.global_position + d.rotated(Vector3.UP, a) * (4.2 if i == 1 else 3.6), heros.global_position.y))
	Bruits.jouer(heros, "metal", heros.global_position, 0.7)
	return true


func _artiste(p: float) -> bool:
	if _double > 0.0:
		_finir_double()
	_double = 6.0
	_double_p = p
	leurre.peindre(heros)
	leurre.global_position = _devant(1.6, 1.0) + Vector3.UP * 0.86
	Vfx.gerbe(sorts, heros.global_position + Vector3.UP, "magie", 50, 1.2, Color(1.0, 0.45, 0.8))
	Bruits.jouer(heros, "bloup", heros.global_position, 1.0, 4.0)
	_attirer_vers_double()
	return true


func _attirer_vers_double() -> void:
	for n in get_tree().get_nodes_in_group("monstres"):
		var m := n as Monstre
		if m and not m is Boss and not m.mort and m.joueur == heros and m.global_position.distance_to(leurre.global_position) < 18.0:
			m.joueur = leurre
			m.alerte = true


func _tic_double(dt: float) -> void:
	_double -= dt
	if int(_double * 2.0) != int((_double + dt) * 2.0):
		_attirer_vers_double()
	leurre.vivre(dt)
	if _double <= 0.0:
		_finir_double()


func _finir_double() -> void:
	_double = 0.0
	var o := leurre.global_position
	leurre.visible = false
	for n in get_tree().get_nodes_in_group("monstres"):
		if (n as Monstre).joueur == leurre:
			(n as Monstre).joueur = heros
	for i in 5:
		var c := Color.from_hsv(i / 5.0, 0.65, 1.0)
		Vfx.gerbe(sorts, o + Vector3.UP, "magie", 26, 1.8, c)
		Vfx.onde(sorts, o + Vector3.UP * (0.2 + i * 0.35), c, 5.5 - i * 0.6, 0.4 + i * 0.05)
	Vfx.flash(sorts, o + Vector3.UP, Color(1.0, 0.6, 0.9), 12.0, 14.0, 0.4)
	Distorsion.choc(magie, o, 5.0, 0.6)
	sorts.souffle(o + Vector3.UP * 0.5, 6.0, 10.0, (30.0 + minf(leurre.recus, 60.0)) * _double_p, true, 0.5, true)
	Bruits.jouer(heros, "impact", o, 1.2, 4.0)


func _furry(p: float) -> bool:
	var o := heros.global_position + heros.grav.y * 0.9
	var proches := _ennemis(o, 8.0)
	var col: Color = Specialites.LISTE.furry.couleur
	if proches.is_empty():
		combat.arene.message("Personne à portée", col)
		return false
	var v := combat.visee()
	heros.regarder(v.point)
	heros.art("vague", 0.56, "poings")
	combat._coup_t = maxf(combat._coup_t, 0.42)
	Bruits.jouer(heros, "lame", o, 1.35, 3.0)
	magie.etoile(o + heros.avant_monde() * 1.1, col, 2.2, 0.35)
	var cote := combat.cam.global_basis.x
	var entaille_d := cote * 0.45 + heros.grav.y * 1.1
	var entaille_g := -cote * 0.45 + heros.grav.y * 1.1
	for cible in proches:
		var c := cible as Cible
		var point := c.point_proche(o) if c is Boss else c.milieu()
		for i in range(-1, 2):
			var centre := point + cote * i * 0.24
			magie.faisceau(centre - entaille_d, centre + entaille_d, 0.05, col if i == 0 else Color(1.0, 0.72, 0.35), 0.3, 4.0)
		sorts.toucher(c, 44.0 * p, (point - o).normalized() * 4.0, point)
	# 1er coup de griffe (diagonale droite) : 3 lames d'air ultra puissantes
	var f_griffe := combat.arme().duplicate()
	f_griffe.couleur = Color(1.0, 0.45, 0.25)
	var d_base: Vector3 = ((v.point as Vector3) - o).slide(Vector3.UP).normalized()
	if d_base == Vector3.ZERO:
		d_base = heros.avant_monde()
	for ang: float in [-0.24, 0.0, 0.24]:
		var cible_p: Vector3 = o + d_base.rotated(Vector3.UP, ang) * 20.0
		combat.maniement._lancer_croissant(f_griffe, 48.0 * p, cible_p, 0.95, 26.0, 1.85)
	# 2e coup de griffe (diagonale gauche) 0,18 s plus tard : 3 lames d'air ultra puissantes
	get_tree().create_timer(0.18, false, true).timeout.connect(func() -> void:
		if not is_instance_valid(heros) or combat.pv <= 0.0:
			return
		var o2 := heros.global_position + heros.grav.y * 0.9
		Bruits.jouer(heros, "lame", o2, 1.5, 4.0)
		var f2 := combat.arme().duplicate()
		f2.couleur = col
		for ang: float in [-0.24, 0.0, 0.24]:
			var cible_p2: Vector3 = o2 + d_base.rotated(Vector3.UP, ang) * 20.0
			combat.maniement._lancer_croissant(f2, 48.0 * p, cible_p2, -0.95, 26.0, 1.85)
		for cible2 in _ennemis(o2, 8.5):
			var c2 := cible2 as Cible
			var pt2 := c2.point_proche(o2) if c2 is Boss else c2.milieu()
			for i in range(-1, 2):
				var ctr := pt2 + cote * i * 0.24
				magie.faisceau(ctr - entaille_g, ctr + entaille_g, 0.05, Color.WHITE if i == 0 else col, 0.28, 4.0))
	combat.soigner(combat.pv_max * 0.03 * mini(proches.size(), 3))
	return true


func _conducteur(p: float) -> bool:
	var o := heros.global_position + heros.grav.y * 1.25
	var v := combat.visee()
	heros.regarder(v.point)
	var d: Vector3 = ((v.point as Vector3) - o).slide(Vector3.UP).normalized()
	if d == Vector3.ZERO:
		d = heros.avant_monde()
	var col := Color(1.0, 0.95, 0.72)
	heros.art("tir", 0.48, "tir")
	combat._coup_t = maxf(combat._coup_t, 0.35)
	# énorme flash aveuglant de lumière devant le conducteur
	Vfx.flash(sorts, o + d * 1.8, col, 22.0, 28.0, 0.45)
	Vfx.onde(sorts, o + d * 2.0, col, 14.0, 0.4, d)
	magie.etoile(o + d * 2.2, col, 4.2, 0.4)
	magie.faisceau(o + d * 0.6, o + d * 22.0, 1.8, col, 0.32, 6.0)
	Bruits.jouer(heros, "tonnerre", o, 1.5, 4.0)
	Bruits.jouer(heros, "sirene", o, 1.35, -4.0)
	combat.arene.flash_ecran(0.45)
	heros.secouer(0.35)
	var avant_el := Sorts.element_courant
	Sorts.element_courant = "lumiere"
	for cible in _ennemis(o + d * 9.0, 14.0):
		var c := cible as Cible
		var pt := c.point_proche(o) if c is Boss else c.milieu()
		if (pt - o).normalized().dot(d) < 0.15 and pt.distance_to(o) > 4.5:
			continue
		sorts.toucher(c, 78.0 * p, d * 7.0 + Vector3.UP * 2.0, pt)
		c.geler(2.2)
		Vfx.gerbe(sorts, pt, "etincelles", 16, 1.1, col)
	Sorts.element_courant = avant_el
	return true


func _floriste(p: float) -> bool:
	var o := heros.global_position + heros.grav.y * 1.1
	var v := combat.visee()
	heros.regarder(v.point)
	var d: Vector3 = ((v.point as Vector3) - o).slide(Vector3.UP).normalized()
	if d == Vector3.ZERO:
		d = heros.avant_monde()
	heros.art("seisme", 0.52, "masse")
	combat._coup_t = maxf(combat._coup_t, 0.35)
	combat.arene.message("« Blumen für alle ! »", Color(1.0, 0.65, 0.82))
	Bruits.jouer(heros, "incante", o, 1.25, 2.0)
	var centre := magie.sol_pres(heros.global_position + d * 1.8, heros.global_position.y)
	Vfx.onde(sorts, centre + Vector3.UP * 0.18, Color(1.0, 0.58, 0.78), 8.2, 0.48)
	# Un vrai champ de fleurs 3D pousse du sol : soigne le Blumenmann et blesse/ralentit les ennemis + pluie de fleurs dans les airs !
	var champ := ChampFleurs.new()
	champ.talents = self
	champ.rayon = 7.8
	champ.duree = 6.5
	champ.degats = 24.0 * p
	champ.soin_pct = 0.038
	champ.nb_touffes = 10
	champ.nb_air = 12
	sorts.add_child(champ)
	champ.global_position = centre
	for cible in _ennemis(centre, 8.2):
		var c := cible as Cible
		var pt := c.point_proche(o) if c is Boss else c.milieu()
		sorts.toucher(c, 58.0 * p, (pt - centre).slide(Vector3.UP).normalized() * 6.0 + Vector3.UP * 2.8, pt)
		c.geler(1.5)
		Vfx.gerbe(sorts, pt, "magie", 14, 0.85, Color(1.0, 0.58, 0.78))
	return true


## Le temps se fige, il a déjà rengainé : les entailles s'ouvrent toutes ensemble, dans une pluie de pétales
func _samourai(p: float) -> bool:
	var o := heros.global_position
	var l := _ennemis(o, 12.0)
	if l.is_empty() and Arene.porte_loin() > 1.0 and Arene.geant() != null:      # un géant dans le ciel : l'entaille va jusqu'à lui
		l = [Arene.geant()]
	if l.is_empty():
		combat.arene.message("Personne à portée", Color(1.0, 0.45, 0.55))
		return false
	heros.art("croissant", 0.95, "lame")
	combat._invuln = maxf(combat._invuln, 1.1)
	combat._coup_t = 0.8
	combat.arene.ralentir(0.6)
	combat.arene.teinte(Color(1.0, 0.5, 0.6), 0.6)
	Bruits.jouer(heros, "sonnette", o, 0.7)
	var col := Color(1.0, 0.35, 0.5)
	for i in 14:
		_petale(o + Vector3(randf_range(-6, 6), randf_range(2.0, 5.0), randf_range(-6, 6)))
	get_tree().create_timer(0.42).timeout.connect(func() -> void:
		combat.arene.flash_ecran(0.45)
		combat.arene.hitstop(0.08)
		heros.secouer(0.6)
		Bruits.jouer(heros, "lame", o, 0.5, 10.0)
		Bruits.jouer(heros, "metal", o, 1.6, 6.0)
		for x in l:
			if not is_instance_valid(x) or (x as Cible).mort:
				continue
			var c := x as Cible
			var m := c.point_proche(o + Vector3.UP) if c is Boss else c.milieu()
			for k in 3:
				var d := Vector3(randf_range(-1, 1), randf_range(-0.7, 0.7), randf_range(-1, 1)).normalized() * randf_range(1.6, 3.2)
				magie.faisceau(m - d, m + d, 0.05, col if k > 0 else Color.WHITE, 0.35, 4.0)
			sorts.toucher(c, 58.0 * p, (m - o).normalized() * 4.0 + Vector3.UP * 3.0, m)
			for k in 3:
				_petale(m + Vector3.UP * 0.5))
	return true


func _petale(pos: Vector3) -> void:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.13, 0.09)
	m.mesh = q
	var ma := _mat(Color(1.0, 0.72, 0.8))
	ma.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = ma
	m.top_level = true
	add_child(m)
	m.global_position = pos
	m.rotation = Vector3(randf(), randf(), randf()) * TAU
	var t := m.create_tween().set_parallel()
	t.tween_property(m, "global_position", pos + Vector3(randf_range(-2, 2), -3.2, randf_range(-2, 2)), 2.2)
	t.tween_property(m, "rotation", m.rotation + Vector3(5, 7, 3), 2.2)
	t.tween_property(m, "scale", Vector3.ONE * 0.1, 0.4).set_delay(1.8)
	t.chain().tween_callback(m.queue_free)


func _athlete(p: float) -> bool:
	var l := _ennemis(heros.global_position + _plat(-combat.cam.global_basis.z) * 4.0, 13.0)
	if l.is_empty():
		combat.arene.message("Personne à portée", Color(0.3, 1.0, 0.85))
		return false
	_serie = l
	_serie_n = 5 if niveau("athlete") < 10 else 8
	_serie_t = 0.0
	_serie_p = p
	return true


func _tic_serie(dt: float) -> void:
	combat._invuln = maxf(combat._invuln, 0.25)
	_serie_t -= dt
	if _serie_t > 0.0:
		return
	_serie = _serie.filter(func(c): return is_instance_valid(c) and not (c as Cible).mort)
	if _serie.is_empty() or _serie_n <= 0 or not heros.actif_combat():
		_serie = []
		heros.velocity = Vector3.UP * 2.0
		return
	_serie_n -= 1
	_serie_t = 0.13
	var c: Cible = _serie.pop_front()
	_serie.append(c)                         # s'il n'y en a qu'un, il prend tout
	var de := heros.global_position
	var vise := c.point_proche(de + Vector3.UP * 0.9)
	var e := _plat(vise - de)
	if e == Vector3.ZERO:
		e = heros.avant_monde()
	var a := vise - e * 1.2
	a.y = maxf(magie.sol_pres(a, vise.y).y + 0.86, minf(vise.y, de.y + 6.0))
	# pas à travers un mur
	var q := PhysicsRayQueryParameters3D.create(de + Vector3.UP * 0.3, a + Vector3.UP * 0.3, 1)
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty():
		heros.global_position = a
	heros.velocity = Vector3.ZERO
	heros.regarder(vise)
	heros.coup(_serie_n % 3, 0.14)
	magie.faisceau(de + Vector3.UP * 0.2, heros.global_position + Vector3.UP * 0.2, 0.12, Color(0.3, 1.0, 0.85), 0.2, 2.0)
	magie.etoile(vise, Color(0.6, 1.0, 0.9), 1.4, 0.2)
	sorts.toucher(c, 27.0 * _serie_p, e * 4.0 + Vector3.UP * 1.5, vise)
	combat.arene.hitstop(0.03)
	heros.secouer(0.2)
	Bruits.jouer(heros, "touche", vise, 1.0 + (5 - _serie_n) * 0.08, 2.0)


## Étourdit : un boss, à peine
func _sonner(c: Cible, t: float) -> void:
	if c is Boss:
		return
	if c is Monstre and (c as Monstre).has_method("_sonner"):
		(c as Monstre)._sonner(t)
	c._etourdi = maxf(c._etourdi, t)


static func _mat(c: Color, metal := 0.0, lueur := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = 0.45 if metal > 0.0 else 0.85
	if lueur > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = lueur
	return m


static func _bloc(parent: Node3D, mesh: Mesh, m: Material, p := Vector3.ZERO, r := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = p
	mi.rotation = r
	parent.add_child(mi)
	return mi


static func _boite(t: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = t
	return b


static func _tube(bas: float, haut: float, h: float, n := 8) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = bas
	c.top_radius = haut
	c.height = h
	c.radial_segments = n
	c.rings = 1
	return c


# ================================================================ ce qu'ils posent dans le monde

## Trois pieds, un socle, une tête qui suit sa cible et deux canons
class Tourelle extends Node3D:
	var talents: Talents
	var degats := 7.0
	var vie := 16.0
	var _tete: Node3D
	var _t := 0.6
	var _cote := 1.0
	var _recul := 0.0
	var _cible: Cible

	func _ready() -> void:
		var gris := Talents._mat(Color(0.32, 0.33, 0.38), 0.5)
		var orange := Talents._mat(Color(1.0, 0.55, 0.12))
		for i in 3:
			var a := i * TAU / 3.0
			Talents._bloc(self, Talents._tube(0.05, 0.07, 0.75, 5), gris, Vector3(sin(a) * 0.26, 0.3, cos(a) * 0.26), Vector3(-cos(a) * 0.55, 0, sin(a) * 0.55))
		Talents._bloc(self, Talents._tube(0.16, 0.2, 0.16), orange, Vector3(0, 0.62, 0))
		_tete = Node3D.new()
		_tete.position.y = 0.85
		add_child(_tete)
		Talents._bloc(_tete, Talents._boite(Vector3(0.42, 0.3, 0.46)), orange)
		Talents._bloc(_tete, Talents._boite(Vector3(0.46, 0.08, 0.3)), gris, Vector3(0, 0.17, -0.02))
		for s in [-1.0, 1.0]:
			Talents._bloc(_tete, Talents._tube(0.045, 0.045, 0.5, 6), gris, Vector3(s * 0.12, 0.0, 0.42), Vector3(PI * 0.5, 0, 0))
		Talents._bloc(_tete, Talents._boite(Vector3(0.16, 0.07, 0.03)), Talents._mat(Color(0.4, 0.95, 1.0), 0.0, 2.5), Vector3(0, 0.06, 0.24))
		scale = Vector3.ONE * 0.05
		create_tween().tween_property(self, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func _physics_process(dt: float) -> void:
		vie -= dt
		_t -= dt
		_recul = move_toward(_recul, 0.0, dt * 1.2)
		if vie <= 0.0:
			set_physics_process(false)
			Vfx.gerbe(talents.sorts, global_position + Vector3.UP * 0.7, "etincelles", 24, 0.7)
			Vfx.gerbe(talents.sorts, global_position + Vector3.UP * 0.7, "fumee", 10, 0.5)
			var tw := create_tween()
			tw.tween_property(self, "scale", Vector3(1.2, 0.05, 1.2), 0.2)
			tw.tween_callback(queue_free)
			return
		var o := _tete.global_position
		if not is_instance_valid(_cible) or _cible.mort or _cible.point_proche(o).distance_to(o) > 24.0 * Arene.porte_loin() * (2.0 if Arene.porte_loin() > 1.0 else 1.0):
			_cible = null
			var d := 22.0 * Arene.porte_loin() * (2.0 if Arene.porte_loin() > 1.0 else 1.0)      # un géant file à cent mètres de là
			for n in get_tree().get_nodes_in_group("monstres"):
				var c := n as Cible
				if c == null or c.mort or c.is_queued_for_deletion():
					continue
				if c is Boss and (c as Boss).etat != "combat":
					continue
				var e := c.point_proche(o).distance_to(o)
				if e < d and _voit(c):
					d = e
					_cible = c
		if _cible == null:
			_tete.rotation.y += dt * 0.8
			_tete.rotation.x = lerpf(_tete.rotation.x, 0.0, dt * 4.0)
			return
		var v := _cible.point_proche(o) if _cible is Boss else _cible.milieu()
		var u := v - o
		_tete.rotation.y = lerp_angle(_tete.rotation.y, atan2(u.x, u.z), 1.0 - exp(-dt * 12.0))
		_tete.rotation.x = lerpf(_tete.rotation.x, -atan2(u.y, Vector2(u.x, u.z).length()), 1.0 - exp(-dt * 12.0))
		if _t <= 0.0:
			_t = 0.32
			_cote = -_cote
			_recul = 0.1
			var b := _tete.global_transform * Vector3(_cote * 0.12, 0, 0.7)
			talents.magie.faisceau(b, v, 0.025, Color(1.0, 0.75, 0.3), 0.09, 4.0)
			Vfx.gerbe(talents.sorts, b, "etincelles", 4, 0.3)
			Vfx.gerbe(talents.sorts, v, "etincelles", 6, 0.4)
			talents.sorts.toucher(_cible, degats, u.normalized() * 1.5, v)
			Bruits.jouer(self, "laser", b, 0.8, -8.0)

	func _voit(c: Cible) -> bool:
		var o := _tete.global_position + Vector3.UP * 0.1
		return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, c.milieu(), 1)).is_empty()


## Un pan de mur de grosses pierres : il bloque les monstres et arrête leurs tirs
class Rempart extends Node3D:
	const L := 7.0
	const H := 2.4

	func monter(t: Talents, ou: Vector3, d: Vector3, p: float) -> void:
		global_transform = Transform3D(Basis.looking_at(d, Vector3.UP), ou)
		var pierre := Talents._mat(Color(0.86, 0.74, 0.58), 0.0, 0.12)
		var pierre2 := Talents._mat(Color(0.7, 0.6, 0.5), 0.0, 0.12)
		var corps := AnimatableBody3D.new()
		corps.sync_to_physics = false
		corps.collision_layer = 1
		corps.collision_mask = 0
		var f := CollisionShape3D.new()
		f.shape = BoxShape3D.new()
		(f.shape as BoxShape3D).size = Vector3(L, H + 1.0, 0.9)
		f.position.y = H * 0.5 - 0.5
		corps.add_child(f)
		add_child(corps)
		var x := -L * 0.5
		var i := 0
		while x < L * 0.5 - 0.2:
			var w := minf(1.0 + 0.4 * Decoupe.hasard(i * 7 + 1), L * 0.5 - x)
			var h := H + 0.35 * Decoupe.hasard(i * 5 + 3)
			for k in 2:
				var h2 := h * 0.5
				Talents._bloc(corps, Talents._boite(Vector3(w - 0.05, h2 - 0.04 + (1.0 if k == 0 else 0.0), 0.8 + 0.12 * Decoupe.hasard(i + k * 9))), pierre if (i + k) % 2 == 0 else pierre2,
					Vector3(x + w * 0.5, h2 * (k + 0.5) - (0.5 if k == 0 else 0.0), 0.05 * Decoupe.hasard(i * 3 + k)), Vector3(0, 0, 0.03 * Decoupe.hasard(i * 11 + k)))
			x += w
			i += 1
		corps.position.y = -H - 0.3
		var tw := corps.create_tween()
		tw.tween_property(corps, "position:y", 0.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(9.0)
		tw.tween_property(corps, "position:y", -H - 0.4, 0.9).set_ease(Tween.EASE_IN)
		tw.tween_callback(queue_free)
		add_to_group("remparts")
		for k in 4:
			var q := global_transform * Vector3((k - 1.5) * L * 0.25, 0.3, 0)
			Vfx.gerbe(t.sorts, q, "poussiere", 16, 0.9)
		var vus := {}
		for k in 5:
			for c in t._ennemis(global_transform * Vector3((k - 2) * L * 0.22, 0.8, 0), 1.7):
				if not vus.has(c):
					vus[c] = true
					t.sorts.toucher(c, 16.0 * p, d * 5.0 + Vector3.UP * 7.0)
					t._sonner(c, 1.2)

	## Un tir qui va de a à b est-il arrêté ?
	func arrete(a: Vector3, b: Vector3) -> bool:
		var inv := global_transform.affine_inverse()
		var p := inv * a
		var q := inv * b
		if signf(p.z) == signf(q.z) and absf(q.z) > 0.6:
			return false
		var u := clampf(p.z / (p.z - q.z), 0.0, 1.0) if absf(p.z - q.z) > 0.001 else 0.0
		var m := p.lerp(q, u)
		return absf(m.x) < L * 0.5 + 0.2 and m.y > -0.5 and m.y < H + 0.2 and absf(m.z) < 0.8


## Le drone passe en rase-mottes et lâche six bombes en ligne
class Drone extends Node3D:
	var talents: Talents
	var degats := 20.0
	var depart := Vector3.ZERO
	var dir := Vector3.FORWARD
	var _t := 0.0
	var _n := 0
	var _helices: Array[Node3D] = []

	func _ready() -> void:
		var blanc := Talents._mat(Color(0.85, 0.9, 0.95))
		var bleu := Talents._mat(Color(0.25, 0.6, 0.9))
		Talents._bloc(self, Talents._boite(Vector3(0.7, 0.28, 1.0)), blanc)
		Talents._bloc(self, Talents._boite(Vector3(0.5, 0.14, 0.4)), bleu, Vector3(0, 0.18, 0.2))
		for x in [-1.0, 1.0]:
			for z in [-1.0, 1.0]:
				Talents._bloc(self, Talents._boite(Vector3(0.5, 0.06, 0.1)), bleu, Vector3(x * 0.55, 0.05, z * 0.4))
				var h := Talents._bloc(self, Talents._boite(Vector3(0.75, 0.02, 0.07)), Talents._mat(Color(0.15, 0.16, 0.2)), Vector3(x * 0.8, 0.14, z * 0.4))
				_helices.append(h)
		_placer()
		look_at(global_position + dir, Vector3.UP, true)

	func _placer() -> void:
		var p := depart + dir * (_t - 0.45) * 21.0
		global_position = Vector3(p.x, talents.heros.global_position.y + 8.5 + 3.0 * (_t - 0.7) * (_t - 0.7), p.z)

	func _physics_process(dt: float) -> void:
		_t += dt
		_placer()
		for h in _helices:
			h.rotation.y += dt * 40.0
		if _n < 6 and _t >= 0.45 + _n * 0.12:
			var ou := talents.magie.sol_pres(depart + dir * (_n * 2.6), talents.heros.global_position.y)
			_n += 1
			_bombe(global_position, ou)
		if _t > 2.4:
			queue_free()

	func _bombe(a: Vector3, b: Vector3) -> void:
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.16
		s.height = 0.42
		s.radial_segments = 8
		s.rings = 4
		m.mesh = s
		m.material_override = Talents._mat(Color(0.12, 0.13, 0.17), 0.3)
		talents.add_child(m)
		var d := degats
		var t := talents
		var tw := m.create_tween()
		tw.tween_method(func(u: float): m.global_position = a.lerp(b, u * u), 0.0, 1.0, 0.32)
		tw.tween_callback(func():
			m.queue_free()
			Vfx.boule(t.sorts, b, Color(1.0, 0.6, 0.2), 1.6, 0.3)
			Vfx.gerbe(t.sorts, b, "boule", 24, 0.9, Color(1.0, 0.55, 0.2))
			Vfx.gerbe(t.sorts, b, "fumee", 8, 0.8)
			Vfx.flash(t.sorts, b + Vector3.UP, Color(1.0, 0.6, 0.25), 6.0, 10.0, 0.25)
			Vfx.onde(t.sorts, b + Vector3.UP * 0.15, Color(1.0, 0.75, 0.4), 3.6, 0.3)
			t.sorts.souffle(b + Vector3.UP * 0.3, 3.4, 9.0, d, false, 0.6, true)
			Bruits.jouer(t.heros, "impact", b, 1.1, 2.0))


## Deux mâchoires de fer : elles se referment sur le premier qui passe
class Piege extends Node3D:
	var talents: Talents
	var degats := 10.0
	var _arme := false
	var _vie := 30.0
	var _m: Array[Node3D] = []
	var _proie: Cible
	var _saigne := 0.0
	var _t := 0.0

	func _ready() -> void:
		var fer := Talents._mat(Color(0.42, 0.4, 0.4), 0.5)
		Talents._bloc(self, Talents._tube(0.16, 0.12, 0.06), Talents._mat(Color(0.5, 0.28, 0.14)), Vector3(0, 0.05, 0))
		for s in [-1.0, 1.0]:
			var n := Node3D.new()
			add_child(n)
			_m.append(n)
			var tore := TorusMesh.new()
			tore.inner_radius = 0.42
			tore.outer_radius = 0.5
			tore.rings = 12
			tore.ring_segments = 4
			for k in 7:
				var a := (k + 0.5) / 7.0 * PI
				Talents._bloc(n, Talents._tube(0.05, 0.0, 0.2, 4), fer, Vector3(cos(a) * 0.46, 0.1, sin(a) * 0.46 * s))
				Talents._bloc(n, Talents._boite(Vector3(0.24, 0.06, 0.07)), fer, Vector3(cos(a) * 0.46, 0.02, sin(a) * 0.46 * s), Vector3(0, (PI * 0.5 - a) * -s, 0))

	func jeter(a: Vector3, b: Vector3) -> void:
		var tw := create_tween()
		tw.tween_method(func(u: float):
			global_position = a.lerp(b, u) + Vector3.UP * sin(u * PI) * 1.4
			rotation.y = u * 9.0, 0.0, 1.0, 0.35)
		tw.tween_callback(func(): _arme = true)

	func _physics_process(dt: float) -> void:
		_t -= dt
		_vie -= dt
		if _proie != null:
			_saigne -= dt
			if not is_instance_valid(_proie) or _proie.mort or _saigne <= 0.0:
				queue_free()
				return
			if not _proie is Boss:
				_proie._etourdi = maxf(_proie._etourdi, 0.2)
				_proie._gel = maxf(_proie._gel, 0.15)
			if _t <= 0.0:
				_t = 0.5
				talents.sorts.toucher(_proie, degats * 0.7, Vector3.ZERO)
				Vfx.gerbe(talents.sorts, _proie.milieu(), "magie", 8, 0.4, Color(0.9, 0.12, 0.1))
			return
		if _vie <= 0.0:
			queue_free()
			return
		if not _arme or _t > 0.0:
			return
		_t = 0.08
		for c in talents._ennemis(global_position + Vector3.UP * 0.4, 1.1):
			_proie = c
			break
		if _proie:
			_saigne = 3.6
			for i in 2:
				create_tween().tween_property(_m[i], "rotation:x", (1.25 if i == 0 else -1.25), 0.07)
			talents.sorts.toucher(_proie, degats * 2.6, Vector3.UP * 2.0)
			Bruits.jouer(self, "metal", global_position, 0.8, 6.0)
			Vfx.gerbe(talents.sorts, global_position + Vector3.UP * 0.4, "etincelles", 22, 0.7)
			talents.magie.etoile(global_position + Vector3.UP * 0.6, Color(1, 0.9, 0.7), 1.3, 0.2)


## La pièce d'or qui tourne au-dessus d'un ennemi mis à prix
class Prime extends Node3D:
	var _c: Cible
	var _t := 14.0

	func suivre(c: Cible) -> void:
		_c = c
		top_level = true
		var or_ := Talents._mat(Color(1.0, 0.78, 0.2), 0.4, 0.6)
		var p := Node3D.new()
		p.rotation.x = PI * 0.5
		add_child(p)
		Talents._bloc(p, Talents._tube(0.26, 0.26, 0.06, 12), or_)
		Talents._bloc(p, Talents._tube(0.18, 0.18, 0.08, 12), Talents._mat(Color(1.0, 0.92, 0.5), 0.3, 0.8))

	func _process(dt: float) -> void:
		_t -= dt
		if not is_instance_valid(_c) or _c.mort or _t <= 0.0:
			queue_free()
			return
		global_position = _c.milieu() + Vector3.UP * (1.5 + sin(_t * 3.0) * 0.08)
		rotation.y = _t * 3.0


## La doublure : une statue de peinture à l'image du héros. Les ennemis la prennent pour lui.
class Leurre extends Node3D:
	var recus := 0.0
	var velocity := Vector3.ZERO
	var _corps: Node3D
	var _mat: StandardMaterial3D
	var _t := 0.0

	func peindre(h: Heros) -> void:
		if _corps:
			_corps.queue_free()
		_corps = (load("res://assets/heros/heros_%s.glb" % h.classe) as PackedScene).instantiate()
		add_child(_corps)
		_corps.position.y = -0.85
		rotation.y = atan2(h.avant_monde().x, h.avant_monde().z)
		_mat = Talents._mat(Color(1.0, 0.45, 0.8), 0.0, 0.5)
		for mi in _corps.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = _mat
		recus = 0.0
		visible = true
		_t = 0.0

	func vivre(dt: float) -> void:
		_t += dt
		var c := Color.from_hsv(fposmod(_t * 0.35 + 0.9, 1.0), 0.6, 1.0)
		_mat.albedo_color = c
		_mat.emission = c
		scale = Vector3.ONE * (1.0 + sin(_t * 9.0) * 0.03)

	func subir(degats: float, _impulsion: Vector3, _propre := false) -> void:
		recus += degats
		_t += 0.3
		Vfx.gerbe(get_parent(), global_position + Vector3.UP * 0.4, "magie", 16, 0.8, _mat.albedo_color if _mat else Color.WHITE)


# ================================================================ dessin (HUD, fiche, accueil)

## Champ de vraies fleurs 3D (fleur_touffe.glb + fleurs volantes fleur_magique.glb) :
## pousse du terrain, soigne le Blumenmann quand il est dedans, et blesse/ralentit les ennemis.
class ChampFleurs extends Node3D:
	var talents: Talents
	var rayon := 7.5
	var duree := 6.5
	var degats := 22.0
	var soin_pct := 0.035
	var nb_touffes := 10
	var nb_air := 12
	var _t := 0.0
	var _tic := 0.55
	var _fini := false
	var _touffes: Array[Node3D] = []
	var _volantes: Array = []   # [node, rayon, angle, vit_ang, phase, y_base, vit_chute]

	func _ready() -> void:
		top_level = true
		var sc_t: PackedScene = load("res://assets/monde/fleur_touffe.glb") as PackedScene
		var sc_f: PackedScene = load("res://assets/monde/fleur_magique.glb") as PackedScene
		# Cercle discret lumineux au sol
		var sol := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = rayon
		cm.bottom_radius = rayon
		cm.height = 0.06
		cm.radial_segments = 24
		sol.mesh = cm
		var mat_s := StandardMaterial3D.new()
		mat_s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat_s.albedo_color = Color(0.98, 0.62, 0.80, 0.18)
		mat_s.emission_enabled = true
		mat_s.emission = Color(0.98, 0.62, 0.80)
		mat_s.emission_energy_multiplier = 0.45
		sol.material_override = mat_s
		sol.position.y = 0.05
		sol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sol)
		# Vraies touffes de fleurs 3D qui poussent du terrain !
		for k in nb_touffes:
			var a := TAU * float(k) / float(nb_touffes) + randf_range(-0.22, 0.22)
			var dist := randf_range(rayon * 0.24, rayon * 0.88)
			var p_monde := global_position + Vector3(cos(a) * dist, 0.0, sin(a) * dist)
			if talents and talents.magie:
				p_monde = talents.magie.sol_pres(p_monde, global_position.y)
			var fl: Node3D = sc_t.instantiate()
			Toon.appliquer(fl, 0.01, false)
			add_child(fl)
			fl.global_position = p_monde
			fl.rotation.y = randf_range(0.0, TAU)
			var ech := randf_range(0.95, 1.55)
			fl.scale = Vector3.ONE * 0.02
			var tw := fl.create_tween()
			tw.tween_interval(0.05 * float(k))
			tw.tween_property(fl, "scale", Vector3.ONE * ech, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_touffes.append(fl)
		# Vraies fleurs 3D qui tournoient et tombent dans les airs !
		for k in nb_air:
			var fv: Node3D = sc_f.instantiate()
			Toon.appliquer(fv, 0.008, false)
			add_child(fv)
			var r_v := randf_range(1.2, rayon * 0.92)
			var a_v := TAU * float(k) / float(nb_air)
			var ech_v := randf_range(0.85, 1.5)
			fv.scale = Vector3.ONE * ech_v
			fv.position = Vector3(cos(a_v) * r_v, randf_range(2.2, 6.5), sin(a_v) * r_v)
			_volantes.append([fv, r_v, a_v, randf_range(0.9, 1.8) * (1.0 if k % 2 == 0 else -1.0), randf_range(0.0, TAU), randf_range(3.5, 7.0), randf_range(0.9, 1.6)])

	func _physics_process(dt: float) -> void:
		_t += dt
		# Mouvement gracieux des fleurs volantes
		for ent in _volantes:
			var fv: Node3D = ent[0] as Node3D
			if not is_instance_valid(fv):
				continue
			ent[2] = float(ent[2]) + float(ent[3]) * dt
			var r_v := float(ent[1])
			var a_v := float(ent[2])
			var y_v := fv.position.y - float(ent[6]) * dt
			if y_v < 0.35:
				y_v = float(ent[5])
			fv.position = Vector3(cos(a_v) * r_v, y_v, sin(a_v) * r_v)
			fv.rotation.y += dt * 2.8
			fv.rotation.x = sin(_t * 3.0 + float(ent[4])) * 0.45
			fv.rotation.z = cos(_t * 2.4 + float(ent[4])) * 0.35
		# Doux balancement des fleurs au sol
		for i in _touffes.size():
			var fl := _touffes[i]
			if is_instance_valid(fl):
				fl.rotation.z = sin(_t * 2.2 + float(i) * 0.8) * 0.08
		# Soin du Blumenmann + dégâts périodiques aux ennemis
		_tic -= dt
		if _tic <= 0.0 and not _fini and talents != null and is_instance_valid(talents.heros):
			_tic = 0.62
			var hp := talents.heros.global_position
			if Vector2(hp.x - global_position.x, hp.z - global_position.z).length() <= rayon:
				talents.combat.soigner(talents.combat.pv_max * soin_pct)
				Vfx.gerbe(talents.sorts, hp + Vector3.UP * 1.1, "magie", 8, 0.6, Color(0.55, 0.96, 0.68))
			for cible in talents._ennemis(global_position, rayon):
				var c := cible as Cible
				var pt := c.point_proche(global_position + Vector3.UP) if c is Boss else c.milieu()
				talents.sorts.toucher(c, degats, Vector3.UP * 1.6, pt)
				c.geler(0.85)
				Vfx.gerbe(talents.sorts, pt, "magie", 8, 0.6, Color(1.0, 0.62, 0.82))
		if _t >= duree and not _fini:
			_fini = true
			for fl in _touffes:
				if is_instance_valid(fl):
					fl.create_tween().tween_property(fl, "scale", Vector3.ONE * 0.01, 0.35)
			for ent in _volantes:
				var fv: Node3D = ent[0] as Node3D
				if is_instance_valid(fv):
					fv.create_tween().tween_property(fv, "scale", Vector3.ONE * 0.01, 0.3)
			get_tree().create_timer(0.4).timeout.connect(queue_free)

## Le petit signe de chaque talent, tracé au trait
static func icone(ci: CanvasItem, id: String, c: Vector2, r: float, col: Color) -> void:
	var e := maxf(r * 0.17, 2.0)
	var P := func(l: Array) -> PackedVector2Array:
		var o := PackedVector2Array()
		for i in range(0, l.size(), 2):
			o.append(c + Vector2(l[i], l[i + 1]) * r)
		return o
	match id:
		"magicien":
			for k in 3:
				var a := -PI * 0.5 + k * TAU / 3.0
				ci.draw_circle(c + Vector2.from_angle(a) * r * 0.62, r * 0.2, col)
			ci.draw_arc(c, r * 0.62, 0, TAU, 28, col, e * 0.6, true)
			ci.draw_circle(c, r * 0.26, col)
		"scientifique":
			ci.draw_colored_polygon(P.call([0.2, -0.95, -0.55, 0.15, -0.08, 0.15, -0.25, 0.95, 0.55, -0.2, 0.05, -0.2]), col)
		"ingenieur":
			ci.draw_colored_polygon(P.call([-0.45, -0.55, 0.35, -0.55, 0.35, -0.05, -0.45, -0.05]), col)
			ci.draw_line(c + Vector2(0.3, -0.38) * r, c + Vector2(0.95, -0.38) * r, col, e)
			for x in [-0.6, 0.0, 0.6]:
				ci.draw_line(c, c + Vector2(x, 0.9) * r, col, e)
		"batisseur":
			for y in 3:
				for x in 3:
					var x0 := -0.95 + x * 0.66 + (0.3 if y % 2 else 0.0)
					var l := 0.58 if x0 + 0.58 < 0.97 else 0.95 - x0
					if l > 0.1:
						ci.draw_rect(Rect2(c + Vector2(x0, -0.7 + y * 0.5) * r, Vector2(l, 0.42) * r), col)
		"combattant":
			ci.draw_colored_polygon(P.call([-0.9, -0.25, -0.35, -0.25, 0.25, -0.75, 0.25, 0.75, -0.35, 0.25, -0.9, 0.25]), col)
			for k in 2:
				ci.draw_arc(c + Vector2(0.2, 0) * r, r * (0.42 + k * 0.32), -0.7, 0.7, 10, col, e, true)
		"pilote":
			ci.draw_colored_polygon(P.call([-0.95, -0.65, 0.95, -0.65, 0.35, -0.3, -0.35, -0.3]), col)
			for k in 3:
				ci.draw_colored_polygon(P.call([-0.6 + k * 0.6 - 0.13, 0.05 + k * 0.15, -0.6 + k * 0.6 + 0.13, 0.05 + k * 0.15, -0.6 + k * 0.6, 0.6 + k * 0.15]), col)
		"medecin":
			ci.draw_rect(Rect2(c + Vector2(-0.24, -0.8) * r, Vector2(0.48, 1.6) * r), col)
			ci.draw_rect(Rect2(c + Vector2(-0.8, -0.24) * r, Vector2(1.6, 0.48) * r), col)
		"hors_la_loi":
			ci.draw_colored_polygon(P.call([-0.95, -0.3, -0.35, -0.45, 0.0, -0.3, 0.35, -0.45, 0.95, -0.3, 0.7, 0.3, 0.25, 0.35, 0.0, 0.12, -0.25, 0.35, -0.7, 0.3]), col)
			for s in [-1.0, 1.0]:
				ci.draw_circle(c + Vector2(s * 0.45, -0.03) * r, r * 0.15, Decoupe.NOIR)
		"policier":
			for k in 8:
				var d := Vector2.from_angle(k * TAU / 8.0)
				ci.draw_line(c + d * r * 0.5, c + d * r * (0.95 if k % 2 == 0 else 0.78), col, e)
			ci.draw_circle(c, r * 0.34, col)
		"entrepreneur":
			ci.draw_arc(c, r * 0.75, 0, TAU, 28, col, e, true)
			ci.draw_line(c + Vector2(0, -0.5) * r, c + Vector2(0, 0.5) * r, col, e)
			ci.draw_line(c + Vector2(-0.28, -0.24) * r, c + Vector2(0.28, -0.24) * r, col, e)
			ci.draw_line(c + Vector2(-0.28, 0.2) * r, c + Vector2(0.28, 0.2) * r, col, e)
		"survivaliste":
			ci.draw_arc(c + Vector2(0, 0.25) * r, r * 0.8, PI, TAU, 18, col, e, true)
			for k in 5:
				var x := -0.64 + k * 0.32
				ci.draw_colored_polygon(P.call([x - 0.14, 0.3, x + 0.14, 0.3, x, -0.1]), col)
			ci.draw_line(c + Vector2(-0.9, 0.45) * r, c + Vector2(0.9, 0.45) * r, col, e)
		"artiste":
			for k in 2:
				var q := c + Vector2(-0.35 + k * 0.7, 0) * r
				var k2 := Color(col, 1.0 if k == 0 else 0.55)
				ci.draw_circle(q + Vector2(0, -0.5) * r, r * 0.26, k2)
				ci.draw_colored_polygon(PackedVector2Array([q + Vector2(-0.34, 0.85) * r, q + Vector2(-0.22, -0.15) * r, q + Vector2(0.22, -0.15) * r, q + Vector2(0.34, 0.85) * r]), k2)
		"athlete":
			ci.draw_polyline(P.call([-0.9, 0.6, -0.35, -0.5, 0.1, 0.45, 0.55, -0.6]), col, e, true)
			ci.draw_colored_polygon(P.call([0.3, -0.6, 0.85, -0.95, 0.85, -0.3]), col)
		"samourai":
			ci.draw_colored_polygon(P.call([-0.95, 0.8, -0.8, 0.55, 0.2, -0.15, 0.95, -0.95, 0.55, 0.0, -0.45, 0.72]), col)
			ci.draw_line(c + Vector2(-0.75, 0.1) * r, c + Vector2(-0.2, 0.75) * r, col, e)
			ci.draw_circle(c + Vector2(0.55, 0.6) * r, r * 0.17, col)
		"furry":
			ci.draw_circle(c + Vector2(0, 0.32) * r, r * 0.47, col)
			for i in 4:
				var x := (i - 1.5) * 0.47
				ci.draw_circle(c + Vector2(x, -0.72 + x * x) * r, r * 0.21, col)
		"conducteur":
			ci.draw_circle(c, r * 0.35, col)
			for i in 8:
				var a := i * TAU / 8.0
				ci.draw_line(c + Vector2(cos(a), sin(a)) * r * 0.45, c + Vector2(cos(a), sin(a)) * r * 0.9, col, e)
		"floriste":
			for i in 5:
				var a := -PI * 0.5 + i * TAU / 5.0
				ci.draw_circle(c + Vector2(cos(a), sin(a)) * r * 0.48, r * 0.3, col)
			ci.draw_circle(c, r * 0.25, Color(1.0, 0.85, 0.25))
