class_name Combat
extends Node3D
## Le combat du héros en troisième personne : vie, mana, double classe, six sorts forgés, maîtrise, arme, sauvegarde.
## Mêmes noms que le joueur de l'arène, pour que la Forge et la fiche personnage marchent avec les deux.
##
## Clic gauche : lancer le sort choisi (tenir : charger, dès la maîtrise 3) · clic droit : arme · 1 à 6 : sort.
## Rien ne part tout seul. Plus le sort est haut en rang, plus l'incantation est longue et le geste ample.
## La répartie reste : surcharge, prix du sang, épuisement, surchauffe.

signal change

## arme de chaque tenue : [nom, dégâts, portée, durée d'un coup]
const ARMES := {"aventurier": ["Épée", 24.0, 2.3, 0.42], "magicien": ["Bâton", 17.0, 2.6, 0.48], "athlete": ["Poings", 15.0, 1.9, 0.27],
	"scientifique": ["Mitrailleuses", 7.0, 45.0, 0.1]}
## paliers de maîtrise d'une arme
const PALIERS_ARME := {3: "le 3e coup envoie une onde de choc", 5: "coups 25 % plus rapides", 7: "portée +40 %", 10: "le 3e coup lance l'élément du sort choisi"}

var heros: Heros
var cam: Camera3D
var sorts: Sorts
var magie: Magie
var arene: Node3D                      # effets d'écran et messages (EffetsEcran)
var iso := false                       # attendu par la Forge et la fiche
var duo: Array = ["combattant", "magicien"]
var niveaux_spe: Array = [1, 1]
var xp: Array = [0.0, 0.0]
var pv_max := 100.0
var pv := 100.0
var mana_max := 100.0
var mana := 100.0
var mana_illimitee := false
var invincible := false                 # mode développeur
var choix := 0
var grilles: Array[Dictionary] = []
var recettes: Array[Dictionary] = []
var maitrise := Maitrise.new()
var surcharge := 0.0
var bloque := 0.0
var epuise := 0.0
var incante := 0.0
var incante_total := 0.0
var charge := -1.0
var bouclier_pv := 0.0
var graine := 0
var memoire := {}                      # classe -> [niveau, xp] des classes laissées de côté
var tues := 0
var force_clic := false                # essais automatiques : clic tenu
var vise_force := Vector3.INF          # essais automatiques : point visé
var _bouclier_t := 0.0
var _bouclier_mat: ShaderMaterial
var _en_cours := {}
var _cout_charge := 0.0
var _clic := false
var _clic_d := false
var _dernier := ""
var _dernier_t := 0.0
var _etourdi := 0.0
var _invuln := 0.0
var _sans_coup := 0.0
var _coup_t := 0.0
var _combo := 0
var _combo_t := 0.0
var _pacte := 0.0
var _adrenaline := 0.0
var _boule: MeshInstance3D             # l'astre qui grossit dans la main
var _boule_l: OmniLight3D
var _boule_f: Flammes.Boule            # la même en flammes, pour les sorts de feu
var _lentille := {}
var quetes: Quetes
var missions: Missions
var boss_vaincus := {}                  # boss déjà battus -> nombre de fois (le premier donne le grappin)
var _apercu: MeshInstance3D             # zone touchée, au sol
var _apercu_mat: ShaderMaterial
var _sauve_t := 0.0
const PARADE_NETTE := 0.3               # parer dans les derniers instants : aucun dégât, l'attaquant chancelle, le tir repart
const PARADE_SUITE := 0.5               # après une parade nette, la fenêtre reste ouverte plus longtemps
const PARADE_REPOS := 0.8               # taper la touche sans arrêt réduit cette fenêtre
var parade := false                     # en garde
var parades_nettes := 0
var parade_eclat := 0.0                 # l'affichage fête la parade nette
var _parade_t := 0.0
var _parade_fenetre := PARADE_NETTE
var _parade_repos := 0.0


var talents: Talents
var usure := {}                         # sort -> lassitude : le même grand sort en boucle s'affaiblit
var _varie := ""                       # dernier sort lancé (passif de l'artiste)
var _serie_coups := 0                   # coups d'arme qui ont porté d'affilée (passif de l'athlète)
var _serie_coups_t := 0.0
var tournee: Tournee
var dons := {}                          # techniques données par la tournée de Monsieur Lune : nuit_blanche, courrier, reste, veilleuse
var _gratuit := 0.0                     # après une esquive parfaite : le prochain sort est offert, et plus fort
var _nb_t := 0.0                        # repos entre deux esquives parfaites
var reste_t := 0.0                      # « Je reste là » : temps avant qu'elle puisse resservir
const RESTE_REPOS := 120.0
const VITE := 13.5                      # au-delà (glissade, élan, skate), le courrier de nuit
var envers: Envers
var record_descente := 0.0
var etoiles: Array = []                  # défis réussis dans les mini-jeux
var records_skate := {}                  # circuit → meilleur temps
var eclats_cite: Array = []


func preparer(h: Heros, camera: Camera3D, s: Sorts, m: Magie, ecran: Node3D) -> void:
	heros = h
	cam = camera
	sorts = s
	magie = m
	arene = ecran
	add_to_group("joueur")             # reçoit credit_degats
	duo = Partie.duo.duplicate()
	if grilles.is_empty():
		for nom in Runes.DEPART:
			grilles.append(Runes.grille_de(nom))
	if not Partie.reprise.is_empty():
		_charger_partie(Partie.reprise)
	recompiler()
	talents = Talents.new()
	add_child(talents)
	talents.preparer(self)
	sorts.amplifie = talents.amplifie
	calculer_stats(true)
	_apercu = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	_apercu.mesh = pm
	_apercu_mat = ShaderMaterial.new()
	_apercu_mat.shader = load("res://shaders/runes_cercle.gdshader")
	_apercu_mat.set_shader_parameter("intensite", 0.5)
	_apercu_mat.set_shader_parameter("vitesse", 0.25)
	_apercu.material_override = _apercu_mat
	_apercu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_apercu.top_level = true
	_apercu.visible = false
	add_child(_apercu)
	_boule = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	_boule.mesh = sm
	_boule.top_level = true
	_boule.visible = false
	_boule.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_boule)
	_boule_f = Flammes.Boule.new()
	_boule_f.top_level = true
	add_child(_boule_f)
	_boule_f.allumer(false)
	_boule_l = OmniLight3D.new()
	_boule_l.omni_range = 7.0
	_boule.add_child(_boule_l)


# ---------------------------------------------------------------- sauvegarde

func sauver() -> void:
	Partie.ecrire(etat_partie())


## Tout ce que garde la sauvegarde (sert aussi au pourcentage de complétion, voir Progres)
func etat_partie() -> Dictionary:
	var g := []
	for grille in grilles:
		var l := []
		for c in grille:
			l.append([c.x, c.y, grille[c]])
		g.append(l)
	return {"duo": duo, "niveaux": niveaux_spe, "xp": xp, "grilles": g, "maitrise": maitrise.sorts, "parchemins": maitrise.parchemins.keys(),
		"memoire": memoire, "graine": graine, "tues": tues, "choix": choix, "quetes": quetes.etat() if quetes else {}, "boss": boss_vaincus, "skate": heros.skate.record if heros and heros.skate else 0, "descente_11": envers.record if envers else record_descente, "eclats_cite_3": envers.pris.keys() if envers else eclats_cite, "tournee": tournee.etat() if tournee else {}, "missions": missions.etat() if missions else {},
		"etoiles": envers.route.etoiles.keys() if envers and envers.route else etoiles, "circuits_2": envers.records_skate if envers and envers.route else records_skate}


func _charger_partie(d: Dictionary) -> void:
	niveaux_spe = [int(d.niveaux[0]), int(d.niveaux[1])]
	xp = [float(d.xp[0]), float(d.xp[1])]
	tues = int(d.get("tues", 0))
	memoire = d.get("memoire", {})
	for i in mini(6, (d.grilles as Array).size()):
		var g := {}
		for c in d.grilles[i]:
			g[Vector2i(int(c[0]), int(c[1]))] = String(c[2])
		grilles[i] = g
	for nom in d.maitrise:
		maitrise.sorts[nom] = {"niv": int(d.maitrise[nom].niv), "xp": float(d.maitrise[nom].xp)}
	for nom in d.parchemins:
		maitrise.parchemins[nom] = true
	choix = clampi(int(d.get("choix", 0)), 0, 5)
	if heros and heros.skate:
		heros.skate.record = int(d.get("skate", 0))
	record_descente = float(d.get("descente_11", 0.0))
	eclats_cite = d.get("eclats_cite_3", [])
	etoiles = d.get("etoiles", [])
	records_skate = d.get("circuits_2", {})
	for id in d.get("boss", {}):
		boss_vaincus[id] = int(d.boss[id])


# ---------------------------------------------------------------- niveaux

## Niveau du héros : il décide des rangs de sorts permis
func niveau_heros() -> int:
	return int(niveaux_spe[0]) + int(niveaux_spe[1]) - 1


## Changer une des deux classes : chaque classe garde son propre niveau, rien ne se perd et rien ne se transfère
func changer_duo(i: int, id: String) -> void:
	if duo[i] == id:
		return
	if duo[1 - i] == id:
		duo.reverse()
		niveaux_spe.reverse()
		xp.reverse()
	else:
		memoire[duo[i]] = [niveaux_spe[i], xp[i]]
		var m: Array = memoire.get(id, [1, 0.0])
		duo[i] = id
		niveaux_spe[i] = int(m[0])
		xp[i] = float(m[1])
	calculer_stats()
	sauver()


func a(spe: String) -> bool:
	return duo.has(spe)


func syn(cle: String) -> bool:
	return Specialites.synergie(duo) == cle


func calculer_stats(plein := false) -> void:
	var ap := pv_max
	var am := mana_max
	pv_max = Specialites.pv_max(duo, niveaux_spe) * (missions.mult_vie() if missions else 1.0)
	mana_max = Specialites.mana_max(duo, niveaux_spe)
	pv = pv_max if plein else clampf(pv + pv_max - ap, 1.0, pv_max)
	mana = mana_max if plein else clampf(mana + mana_max - am, 0.0, mana_max)
	maitrise.niveau_heros = niveau_heros()
	Partie.duo = duo.duplicate()
	if heros:
		var t := Partie.tenue(duo[0])
		if heros.classe != t:
			heros.changer_classe(t)
		heros.mult_vitesse = Specialites.vitesse(duo)
		heros.charges_max = 4 if syn("metier+metier") else Heros.DASH_CHARGES
		heros.recharge_dash = Heros.DASH_RECHARGE * (0.7 if a("pilote") else 1.0)
		heros.mult_saut = Maitrise.mult_maitrise(maitrise.niveau("Double saut")) * (1.4 if syn("metier+savoir") else 1.0)
		heros.mult_ecrasement = 1.5 if syn("corps+corps") else 1.0
	change.emit()


func gagner_xp(q: float) -> void:
	if a("entrepreneur"):
		mana = minf(mana + mana_max * 0.04, mana_max)
	q *= (1.25 if a("entrepreneur") else 1.0) * (1.3 if syn("corps+metier") else 1.0)
	for i in 2:
		xp[i] = float(xp[i]) + q * 0.5
		while int(niveaux_spe[i]) < Specialites.NIVEAU_MAX and float(xp[i]) >= Specialites.xp_requise(int(niveaux_spe[i])):
			xp[i] = float(xp[i]) - Specialites.xp_requise(int(niveaux_spe[i]))
			var avant := _rang_max()
			niveaux_spe[i] = int(niveaux_spe[i]) + 1
			calculer_stats()
			Bruits.jouer(heros, "niveau", heros.global_position)
			pv = pv_max
			mana = mana_max
			var s: Dictionary = Specialites.LISTE[duo[i]]
			var t := "%s niveau %d" % [s.nom, niveaux_spe[i]]
			if _rang_max() > avant:
				t += "     Sorts de rang %d (%s) permis" % [_rang_max(), Maitrise.nom_rang(_rang_max())]
			arene.message(t, Color(s.couleur).lightened(0.35))
			Vfx.gerbe(heros.get_parent(), heros.global_position + Vector3.UP, "magie", 70, 1.4, s.couleur)
			magie.cercle_runes(heros.global_position, 2.0, s.couleur, 1.2)
			sauver()
	change.emit()


func _rang_max() -> int:
	var r := 1
	while r < 8 and niveau_heros() >= int(Maitrise.NIVEAU_RANG[r + 1]):
		r += 1
	return r


func recompiler() -> void:
	recettes.clear()
	for g in grilles:
		recettes.append(Runes.compiler(g))
	change.emit()


func recette() -> Dictionary:
	return recettes[choix]


func choisir(i: int) -> void:
	choix = clampi(i, 0, recettes.size() - 1)
	change.emit()


func regler_vue(_i := false) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	sauver()


# ---------------------------------------------------------------- entrées

func entree(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		return
	if Touches.appui(e, "sort"):
		_clic = true
		lancer()
	elif Touches.relache(e, "sort"):
		_clic = false
	if Touches.appui(e, "arme"):
		_clic_d = true
		frapper()
	elif Touches.relache(e, "arme"):
		_clic_d = false
	if Touches.appui(e, "talent1"):
		talents.lancer(0)
	elif Touches.appui(e, "talent2"):
		talents.lancer(1)
	if parade and e is InputEventJoypadButton and Touches.appui(e, "sort_suivant"):
		talents.lancer(0)                  # garde tenue : le bouton suivant devient le premier talent
		return
	if Touches.appui(e, "parade"):
		parer()
	elif Touches.relache(e, "parade"):
		parade = false
	if Touches.appui(e, "sort_suivant"):
		choisir((choix + 1) % 6)
	elif Touches.appui(e, "sort_precedent"):
		choisir((choix + 5) % 6)
	for i in 6:
		if Touches.appui(e, "sort%d" % (i + 1)):
			choisir(i)


func relacher() -> void:
	_clic = false
	_clic_d = false
	parade = false


## Ce qui est visé au centre de l'écran (le rayon part après le héros pour ne pas viser derrière lui)
func visee() -> Dictionary:
	if vise_force != Vector3.INF:
		return {"point": vise_force, "collider": sorts._plus_proche(vise_force, 1.5, {})}
	var c := get_viewport().get_visible_rect().size * 0.5
	var o := cam.project_ray_origin(c)
	var d := cam.project_ray_normal(c)
	o += d * maxf((heros.global_position + Vector3.UP * 1.4 - o).dot(d), 0.0)
	var q := PhysicsRayQueryParameters3D.create(o, o + d * 120.0, 1 | 4 | 8 | 16)
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty():
		return {"point": o + d * 60.0, "collider": null}
	return {"point": h.position, "collider": Cible.de(h.collider) if h.collider is AnimatableBody3D and Cible.de(h.collider) else h.collider}


func main() -> Vector3:
	return heros.main()


# ---------------------------------------------------------------- lancer un sort

## Le geste d'un sort : c'est lui qui choisit l'animation du héros
static func geste(r: Dictionary) -> String:
	match String(r.combo):
		"Éclipse", "Tempête", "Colère du ciel", "Fusion nucléaire", "Jugement", "Pluie de météores", "Soleil ardent", "Trou noir", "Singularité":
			return "ciel"
		"Tornade glacée", "Tornade de feu", "Tornade", "Cercle de lames", "Pilier de roche", "Pics de givre", "Tapis de feu":
			return "sol"
		"Faille":
			return "dechire"
	match String(r.forme):
		"rayon":
			return "poussee"
		"nova":
			return "nova"
		"bouclier":
			return "garde"
		"mur", "cercle":
			return "sol"
		"pluie":
			return "ciel"
	return "jet"


func cout_sort(r: Dictionary) -> float:
	var n := maitrise.niveau(String(r.nom))
	return round(Specialites.cout_sort(int(r.niveau), duo, String(r.element)) * (1.0 - 0.03 * (n - 1)) * (0.7 if syn("arcane+arcane") else 1.0))


func duree_incantation(r: Dictionary, e: Dictionary) -> float:
	# les petits sorts partent vite ; à partir du rang 5 le geste prend toute son ampleur
	var rang := int(r.niveau)
	return float(e.contreparties.incantation) * lerpf(0.45, 1.0, clampf((rang - 2) / 6.0, 0.0, 1.0)) * (0.75 if a("ingenieur") else 1.0) * (0.15 if talents and talents.concentre > 0 else 1.0)


func lancer() -> void:
	parade = false
	if incante > 0.0 or charge >= 0.0 or _etourdi > 0.0 or not heros.actif_combat():
		return
	if (grilles[choix] as Dictionary).is_empty():
		arene.message("Emplacement vide : ouvre la Forge (Tab)", Color(1, 0.8, 0.5))
		return
	if bloque > 0.0:
		arene.message("Surchauffe : sorts bloqués", Color(1, 0.35, 0.25))
		return
	var r := recette()
	var manque := maitrise.manque(r)
	if not manque.is_empty():
		arene.message("%s est verrouillé. %s" % [r.nom, Maitrise.texte_manque(manque)], Color(1, 0.6, 0.45))
		return
	var e := maitrise.appliquer(r)
	var cout := cout_sort(r)
	var court := en_courrier()
	if court:
		cout *= 0.7
	if _gratuit > 0.0 or talents.concentre > 0:
		cout = 0.0
	if not mana_illimitee:
		if mana < cout:
			arene.message("Pas assez de mana", Color(0.55, 0.7, 1.0))
			return
		mana -= cout
	_cout_charge = maxf(cout * 0.3, 2.0)
	_en_cours = {"r": r, "c": e.contreparties, "charge_ok": e.charge_ok}
	incante_total = maxf(duree_incantation(r, e) * (0.5 if court else 1.0), 0.12)
	if court:
		Vfx.onde(sorts, heros.global_position + Vector3.UP * 0.9, Color(1.0, 0.85, 0.5), 1.8, 0.25)
	incante = incante_total
	heros.incanter(geste(r), int(r.niveau))
	Reseau.acte("incanter", [geste(r), int(r.niveau), r.couleur, incante_total])
	if int(r.niveau) >= 4:
		Bruits.jouer(heros, "incante", heros.global_position, 1.1 / maxf(incante_total, 0.6))
	_boule.visible = true
	_boule.scale = Vector3.ONE * 0.05
	_boule.material_override = Vfx.mat_lumiere(r.couleur, 1.0)
	_boule_l.light_color = r.couleur
	var feu := String(r.element) == "feu"
	_boule.transparency = 1.0 if feu else 0.0        # reste là pour porter la lumière et la lentille
	if feu:
		_boule_f.scale = Vector3.ONE * 0.05
		_boule_f.teindre(r.couleur)
		_boule_f.global_position = heros.main()
		_boule_f.allumer(true)
	if int(r.niveau) >= 4:
		# le cercle de runes s'ouvre sous les pieds : plus large avec le rang
		magie.cercle_runes(heros.global_position, 1.0 + int(r.niveau) * 0.28, r.couleur, incante_total + 0.3)
	if int(r.niveau) >= 3:
		_lentille = Distorsion.lentille(main(), 0.3 + int(r.niveau) * 0.06, 0.02 + int(r.niveau) * 0.006, incante_total + 0.5, _boule, incante_total)
	change.emit()


func _declencher() -> void:
	var base: Dictionary = _en_cours.r
	var c: Dictionary = _en_cours.c
	var dc := maxf(charge, 0.0)
	charge = -1.0
	incante = 0.0
	var r := maitrise.appliquer(base, dc)
	if a("hors_la_loi") and randf() < 0.25:
		r.puissance = float(r.puissance) * 2.0
		arene.message("Critique !", Color(1, 0.85, 0.3))
	if _pacte > 0.0:
		r.puissance = float(r.puissance) * 1.6
		_pacte = 0.0
	if _gratuit > 0.0:
		_gratuit = 0.0
		r.puissance = float(r.puissance) * 1.5
	r.puissance = float(r.puissance) * talents.consommer() * (1.0 - lassitude(String(base.nom)))
	if a("magicien"):
		# ses petits sorts sont les plus renforcés : ×2 au rang 1, puis de moins en moins, ×1,3 dès le rang 5
		r.puissance = float(r.puissance) * maxf(2.0 - 0.175 * (int(base.niveau) - 1), 1.3)
	if a("scientifique") and (base.elements as Array).size() >= 2:
		r.puissance = float(r.puissance) * 1.15
	if a("artiste") and _varie != "" and _varie != String(base.nom):
		r.puissance = float(r.puissance) * 1.25
	_varie = String(base.nom)
	if a("batisseur") and String(base.forme) in ["mur", "bouclier", "cercle"]:
		r.duree = float(r.duree) * 1.4
	usure[_varie] = float(usure.get(_varie, 0.0)) + 0.16 * int(base.niveau)
	var v := visee()
	heros.regarder(v.point)
	heros.lacher_sort()
	var depart := main()
	var dir: Vector3 = (v.point - depart).normalized()
	Bruits.jouer(heros, "tir", depart, 1.35 - 0.08 * int(base.niveau), 0.5 * int(base.niveau))
	magie.lancer(r, depart + dir * 0.5, v.point, v.collider)
	if randf() < float(Difficulte.d().esquive):
		var proie := magie.viser(depart, v.point, v.collider)
		if proie is Monstre and Reseau.dirige(proie):
			(proie as Monstre).esquiver(dir)
	Reseau.acte("sort", [r, depart + dir * 0.5, v.point])
	_eteindre()
	heros.secouer(0.12 + 0.05 * int(base.niveau))
	_dernier = String(base.nom)
	_dernier_t = 5.0
	if quetes:
		for el in base.elements:
			quetes.compter("lancer", el)
	_xp_sort(_dernier, 10.0 + 2.0 * int(base.niveau) + 4.0 * minf(dc, 6.0), base.elements)
	surcharge += float(c.surcharge) * (0.75 if a("scientifique") else 1.0)
	if c.sang > 0.0:
		pv = maxf(pv - pv_max * c.sang, 1.0)
	if c.epuisement > 0.0:
		epuise = c.epuisement
	if surcharge >= 100.0:
		surcharge = 0.0
		bloque = 3.0
		_etourdi = 0.8
		pv = maxf(pv - 15.0, 1.0)
		Vfx.gerbe(sorts, heros.global_position + Vector3.UP, "magie", 60, 1.4, Color(1, 0.2, 0.1))
		arene.message("SURCHAUFFE", Color(1, 0.3, 0.2))
	change.emit()


## Relancer le même grand sort en boucle le fatigue : jusqu'à −45 %. Il se repose vite, et les petits sorts ne se lassent pas.
func lassitude(nom: String) -> float:
	return minf(maxf(float(usure.get(nom, 0.0)) - 0.9, 0.0) * 0.16, 0.45) if int(Qualite.o.difficulte) > 0 else 0.0


func _eteindre() -> void:
	_boule.visible = false
	_boule_f.allumer(false)
	if not _lentille.is_empty():
		Distorsion.relacher(_lentille, 0.12)
		_lentille = {}


func _interrompre() -> void:
	if incante > 0.0 or charge >= 0.0:
		incante = 0.0
		charge = -1.0
		heros.lacher_sort(true)
		_eteindre()


func _xp_sort(nom: String, q: float, elements: Array = []) -> void:
	q *= 1.25 if a("artiste") else 1.0
	for n in maitrise.gagner(nom, q):
		_annonce(nom, n, Maitrise.PALIERS[n][0] if Maitrise.PALIERS.has(n) else "")
	for el in elements:
		var base: String = Maitrise.BASES.get(String(el), "")
		if base != "" and base != nom:
			for n in maitrise.gagner(base, q * 0.25):
				_annonce(base, n, Maitrise.PALIERS[n][0] if Maitrise.PALIERS.has(n) else "")


func _annonce(nom: String, n: int, palier := "") -> void:
	arene.message("%s : maîtrise %d%s" % [nom, n, "     " + palier if palier != "" else ""], Color(1, 0.85, 0.4))
	magie.cercle_runes(heros.global_position, 1.8, Color(1, 0.85, 0.35), 1.0)
	calculer_stats()
	recompiler()
	sauver()


## Les dégâts infligés juste après un sort ou un coup font progresser ce sort ou cette arme
func credit_degats(d: float) -> void:
	if Reseau.sans_credit:
		return                              # un coup porté par un autre joueur
	if d > 0.0 and arene.hud:
		arene.hud.touche()
	if _dernier_t > 0.0 and _dernier != "" and d > 0.0:
		if _dernier.begins_with("Arme"):
			_xp_arme(d * 0.12)
		else:
			_xp_sort(_dernier, d * 0.15)


func ennemi_vaincu(c: Cible) -> void:
	tues += 1
	if c is Monstre and (c as Monstre).elite:
		arene.message("%s vaincu !" % Elite.nom(c), (c as Monstre).elite.couleur.lightened(0.3))
	if quetes and c is Monstre and not (c as Monstre).petit and Reseau.dirige(c):
		quetes.compter("tuer", (c as Monstre).espece)
	if syn("corps+savoir"):
		soigner(pv_max * 0.08)
		_adrenaline = 4.0


# ---------------------------------------------------------------- arme

func arme() -> Array:
	return ARMES[heros.classe]


func nom_arme() -> String:
	return "Arme : " + String(arme()[0])


func _xp_arme(q: float) -> void:
	for n in maitrise.gagner(nom_arme(), q):
		_annonce(String(arme()[0]), n, String(PALIERS_ARME.get(n, "")))


## L'usage du double saut le fait progresser aussi
func xp_saut() -> void:
	for n in maitrise.gagner("Double saut", 4.0):
		_annonce("Double saut", n, "plus puissant")


func frapper() -> void:
	parade = false
	if _coup_t > 0.0 or _etourdi > 0.0 or incante > 0.0 or charge >= 0.0 or not heros.actif_combat():
		return
	var ar := arme()
	var n := maitrise.niveau(nom_arme())
	var duree: float = float(ar[3]) * (0.75 if n >= 5 else 1.0)
	_coup_t = duree
	_dernier = nom_arme()
	_dernier_t = 3.0
	var deg: float = float(ar[1]) * Maitrise.mult_maitrise(n) * (1.0 + 0.06 * (niveau_heros() - 1)) * (1.5 if syn("corps+corps") else 1.0) * (1.25 if a("combattant") else 1.0)
	if a("athlete"):
		deg *= 1.0 + 0.06 * mini(_serie_coups, 10)
	if a("hors_la_loi") and randf() < 0.25:
		deg *= 2.0
	var v := visee()
	heros.regarder(v.point)
	if heros.classe == "scientifique":
		heros.coup(-1, duree)
		heros.tirer(v.point, deg)
		Reseau.acte("tirer", [v.point])
		return
	_combo = (_combo + 1) % 3 if _combo_t > 0.0 else 0
	_combo_t = duree + 0.55
	heros.coup(_combo, duree)
	Reseau.acte("coup", [_combo, duree, v.point])
	Bruits.jouer(heros, "lame", heros.global_position + Vector3.UP, 0.75 if _combo == 2 else 1.0)
	var fort := _combo == 2
	get_tree().create_timer(duree * 0.4).timeout.connect(_toucher.bind(deg * (1.7 if fort else 1.0), float(ar[2]) * (1.4 if n >= 7 else 1.0), fort, n))


func _toucher(deg: float, portee: float, fort: bool, n: int) -> void:
	var av := heros.avant_monde()
	var o := heros.global_position + heros.grav.y * 0.9
	var touches := 0
	for c in sorts.dans_sphere(o + av * portee * 0.55, portee * 0.75):
		if c is Cible and not (c as Cible).mort:
			var p := (c as Cible).point_proche(o + av * portee * 0.5) if c is Boss else (c as Node3D).global_position + Vector3.UP * 0.6
			sorts.toucher(c, deg, (av + Vector3.UP * 0.3) * (9.0 if fort else 5.0), p)
			magie.etoile(p, Color(1, 0.85, 0.5), 1.5 if fort else 0.9, 0.2)
			touches += 1
			if syn("arcane+corps"):
				var r := maitrise.appliquer(recette())
				magie.impact(p, r, 0.25, true)
				mana = minf(mana + 5.0, mana_max)
	if touches > 0:
		_serie_coups += 1
		_serie_coups_t = 2.2
		Bruits.jouer(heros, "touche", o + av, 0.75 if fort else 1.0)
		arene.hitstop(0.08 if fort else 0.04)
		heros.secouer(0.3 if fort else 0.15)
	if fort and n >= 3:
		var s := sorts.sol(o + av * portee * 0.7)
		Vfx.onde(sorts, s + Vector3.UP * 0.35, Color(1, 0.8, 0.45), 4.0, 0.35)
		sorts.souffle(s, 3.2, 7.0, deg * 0.4, false, 0.4, true)
		if n >= 10:
			magie.impact(s, maitrise.appliquer(recette()), 0.5)


# ---------------------------------------------------------------- vie

## Lève sa garde. Dans les PARADE_NETTE secondes qui suivent, un coup est paré net ; ensuite la garde en arrête les deux tiers.
func parer() -> void:
	if parade or _etourdi > 0.0 or not heros.actif_combat() or not heros.actif or heros.fige or heros.skate.sur:
		return
	_interrompre()
	parade = true
	_parade_t = 0.0
	_parade_fenetre = PARADE_NETTE if _parade_repos <= 0.0 else 0.12
	_parade_repos = PARADE_REPOS
	_faire_face()
	Bruits.jouer(heros, "lame", heros.global_position + Vector3.UP, 1.5, -6.0)


## En garde, il regarde ce qui le menace, sinon là où l'on vise
func _faire_face() -> void:
	var l: Array = arene.pressantes if arene is EffetsEcran else []
	heros.regarder(l[0][0] if not l.is_empty() else heros.global_position - cam.global_basis.z * 5.0)


## Celui qui vient de frapper : l'ennemi le plus proche, au contact
func _agresseur() -> Cible:
	var meilleur: Cible = null
	var d := 5.0
	for n in get_tree().get_nodes_in_group("monstres"):
		var c := n as Cible
		if c and not c.mort:
			var e := c.point_proche(heros.global_position + Vector3.UP * 0.8).distance_to(heros.global_position + Vector3.UP * 0.8)
			if e < d:
				d = e
				meilleur = c
	return meilleur


func _parade_nette() -> void:
	parades_nettes += 1
	if missions:
		missions.compter("parer", "")
	parade_eclat = 1.0
	_invuln = 0.4
	_sans_coup = 0.0
	_parade_repos = 0.0                  # réussie : on peut enchaîner
	_parade_t = 0.0
	_parade_fenetre = PARADE_SUITE       # le reste d'une rafale se pare dans la foulée
	mana = minf(mana + mana_max * 0.12, mana_max)
	surcharge = maxf(surcharge - 10.0, 0.0)
	var de := heros.global_position + heros.avant_monde()
	if is_instance_valid(Danger.tireur):
		de = Danger.tireur.global_position
		Danger.tireur.renvoyer(heros)
	else:
		var c := _agresseur()
		if c:
			de = c.global_position
			if c.has_method("etre_pare") and Reseau.dirige(c):
				c.call("etre_pare")
			if a("policier") and not c is Boss:
				c.affaiblir(1.3, 4.0)
			c.subir((4.0 + 2.0 * niveau_heros()) * (3.0 if a("policier") else 1.0), (c.global_position - heros.global_position).slide(Vector3.UP).normalized() * 5.0)
	heros.regarder(de)
	var av := (de - heros.global_position).slide(Vector3.UP).normalized()
	var p := heros.global_position + Vector3.UP * 1.1 + av * 0.7
	Vfx.onde(sorts, p, Color(1.0, 0.85, 0.45), 2.2, 0.22, av if av.length() > 0.5 else Vector3.UP)
	Vfx.gerbe(sorts, p, "etincelles", 26, 0.9)
	Vfx.flash(sorts, p, Color(1.0, 0.85, 0.5), 4.0, 8.0, 0.15)
	magie.etoile(p, Color(1, 0.92, 0.6), 1.8, 0.18)
	Bruits.jouer(heros, "metal", p, 1.7, 8.0)
	Bruits.jouer(heros, "sonnette", p, 1.9, -6.0)
	arene.hitstop(0.09)
	heros.secouer(0.25)
	change.emit()


func subir(degats: float, impulsion: Vector3, propre := false) -> bool:
	if not propre and (_invuln > 0.0 or heros.intouchable()):
		if degats > 0.0 and heros.intouchable():
			_nuit_blanche()
		if parade and degats > 0.0 and _parade_t <= _parade_fenetre:
			_parade_t = 0.0                  # le reste d'une rafale : la fenêtre se prolonge tant qu'il tient sa garde
			_parade_repos = 0.0
		return false
	if parade and not propre and degats > 0.0:
		if _parade_t <= _parade_fenetre:
			_parade_nette()
			return false
		degats *= 0.3
		var face := heros.global_position + Vector3.UP * 1.1 - impulsion.slide(Vector3.UP).normalized() * 0.7
		Vfx.gerbe(sorts, face, "etincelles", 12, 0.6)
		Bruits.jouer(heros, "metal", face, 0.9, 4.0)
	if not propre and degats > 0.0:
		_invuln = 0.5
		_sans_coup = 0.0
		if a("batisseur"):
			degats *= 0.85
		degats = talents.encaisse(degats)
	if bouclier_pv > 0.0 and not propre:
		var absorbe := minf(bouclier_pv, degats)
		bouclier_pv -= absorbe
		degats -= absorbe
		if _bouclier_mat:
			_bouclier_mat.set_shader_parameter("coup", 1.0)
	if not invincible:
		pv -= degats
	if degats > 0.5 and not propre:
		var ag := _agresseur()
		if ag is Monstre and (ag as Monstre).elite:
			(ag as Monstre).elite.a_blesse()
	if degats > 0.5:
		Bruits.jouer(heros, "blesse", heros.global_position)
		Vfx.nombre(heros.get_parent(), heros.global_position + Vector3.UP * 2.1, degats, Color(1, 0.4, 0.35))
		arene.blessure(clampf(degats / pv_max * 3.0, 0.15, 0.7))
	if not propre and degats >= pv_max * 0.12:
		_interrompre()                  # un gros coup casse l'incantation
	if pv <= 0.0 and dons.has("reste") and reste_t <= 0.0:
		# « Je reste là » : appris au chevet du vieux Baptiste
		reste_t = RESTE_REPOS
		pv = pv_max * 0.3
		_invuln = 3.0
		arene.message("JE RESTE LÀ", Color(0.75, 0.83, 1.0))
		arene.flash_ecran(0.5)
		magie.cercle_runes(heros.global_position, 4.0, Color(0.72, 0.8, 1.0), 2.4)
		magie.maree({"zone": 0.7, "puissance": 1.0 + niveau_heros() * 0.08, "couleur": Color(0.72, 0.8, 1.0)}, 1.0)
		Bruits.jouer(heros, "sonnette", heros.global_position, 0.6)
	if pv <= 0.0:
		_tomber()
	change.emit()
	return true


## Esquive au dernier moment : le temps ralentit, le prochain sort est offert
func _nuit_blanche() -> void:
	if not dons.has("nuit_blanche") or _nb_t > 0.0:
		return
	_nb_t = 3.0
	_gratuit = 4.0
	arene.ralentir(1.1)
	arene.teinte(Color(0.62, 0.72, 1.0), 0.7)
	arene.message("NUIT BLANCHE     Prochain sort offert, ×1,5", Color(0.75, 0.83, 1.0))
	Bruits.jouer(heros, "sonnette", heros.global_position, 1.5, -4.0)
	magie.eclats_visuels(heros.global_position + Vector3.UP, Color(0.75, 0.83, 1.0), 12, 2.5)


## Courrier de nuit : à pleine vitesse, les sorts partent deux fois plus vite et coûtent moins
func en_courrier() -> bool:
	return dons.has("courrier") and Vector2(heros.velocity.x, heros.velocity.z).length() > VITE


func _tomber() -> void:
	_interrompre()
	pv = pv_max
	mana = mana_max
	surcharge = 0.0
	_invuln = 4.7
	heros.tomber()
	arene.message("Tu t'es effondré." if heros.dessous else "Tu t'es effondré. Retour sur la place de la ville.", Color(1, 0.55, 0.45))
	sauver()


func soigner(v: float) -> void:
	v *= 1.5 if a("medecin") else 1.0
	if v <= 0.5 or pv >= pv_max:
		return
	pv = minf(pv + v, pv_max)
	Vfx.nombre(heros.get_parent(), heros.global_position + Vector3.UP * 2.2, v, Color(0.5, 1.0, 0.55))
	change.emit()


func proteger(montant: float, duree: float, mat: ShaderMaterial) -> void:
	bouclier_pv = montant
	_bouclier_t = duree
	_bouclier_mat = mat
	mat.set_shader_parameter("coup", 0.0)


## Une armure sans bulle (talent du bâtisseur) : elle absorbe les coups comme un bouclier
func armure(montant: float, duree: float) -> void:
	bouclier_pv = maxf(bouclier_pv, montant)
	_bouclier_t = maxf(_bouclier_t, duree)


func a_dashe() -> void:
	if syn("arcane+metier"):
		_pacte = 3.0


func facteur_vitesse() -> float:
	var f := 1.25 if _adrenaline > 0.0 else 1.0
	if incante > 0.0 or charge >= 0.0:
		f *= clampf(0.95 - 0.1 * int(_en_cours.r.niveau), 0.12, 0.9)      # un grand sort cloue presque sur place
	if epuise > 0.0:
		f *= 0.65
	if parade:
		f *= 0.35
	return 0.2 * f if _etourdi > 0.0 else f


## Les sorts de zone montrent au sol ce qu'ils vont toucher (seulement ceux qui tombent du ciel ou sortent de terre)
func _montrer_zone() -> void:
	var r := recette()
	var g := geste(r)
	_apercu.visible = Qualite.o.apercu and (g == "ciel" or g == "sol") and heros.actif_combat() and heros.actif and not (grilles[choix] as Dictionary).is_empty() and maitrise.debloque(r)
	if not _apercu.visible:
		return
	var vi := visee()
	var p: Vector3 = vi.point
	var proie := magie.viser(main(), p, vi.collider)      # l'aperçu se pose là où le sort tombera
	if proie and not proie is Boss:
		p = magie.sol_pres(proie.global_position, proie.global_position.y)
	var s := sorts.sol(p) if proie == null else p
	var n := sorts.normale(p)
	_apercu.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, n)).scaled(Vector3.ONE * minf(Runes.rayon_apercu(maitrise.appliquer(r, maxf(charge, 0.0))), 30.0)), s + n * (0.09 + sorts.releve))
	_apercu_mat.set_shader_parameter("couleur", r.couleur)
	_apercu_mat.set_shader_parameter("intensite", 1.1 if incante > 0.0 or charge >= 0.0 else 0.4)


func _process(dt: float) -> void:
	_montrer_zone()
	bloque = maxf(bloque - dt, 0.0)
	epuise = maxf(epuise - dt, 0.0)
	_etourdi = maxf(_etourdi - dt, 0.0)
	_invuln = maxf(_invuln - dt, 0.0)
	_coup_t = maxf(_coup_t - dt, 0.0)
	_combo_t = maxf(_combo_t - dt, 0.0)
	_dernier_t = maxf(_dernier_t - dt, 0.0)
	_pacte = maxf(_pacte - dt, 0.0)
	_adrenaline = maxf(_adrenaline - dt, 0.0)
	_serie_coups_t -= dt
	if _serie_coups_t <= 0.0:
		_serie_coups = 0
	for nom in usure.keys():
		usure[nom] = minf(float(usure[nom]), 3.8) - dt * 0.28
		if float(usure[nom]) <= 0.0:
			usure.erase(nom)
	_gratuit = maxf(_gratuit - dt, 0.0)
	_nb_t = maxf(_nb_t - dt, 0.0)
	_parade_t += dt
	_parade_repos = maxf(_parade_repos - dt, 0.0)
	parade_eclat = maxf(parade_eclat - dt * 1.4, 0.0)
	if parade:
		if not heros.actif_combat() or not heros.actif or heros.fige or heros.skate.sur or _etourdi > 0.0 or heros.intouchable():
			parade = false
		else:
			_faire_face()
	reste_t = maxf(reste_t - dt, 0.0)
	_sans_coup += dt
	surcharge = maxf(surcharge - dt * 7.0, 0.0)
	mana = minf(mana + Specialites.regen_mana(mana_max) * (1.4 if syn("arcane+savoir") else 1.0) * (missions.mult_mana() if missions else 1.0) * dt, mana_max)
	if _sans_coup > 6.0:
		pv = minf(pv + pv_max * dt * (0.05 if a("survivaliste") else 0.015), pv_max)
	if a("medecin"):
		pv = minf(pv + pv_max * 0.01 * dt, pv_max)
	if _bouclier_t > 0.0:
		_bouclier_t -= dt
		if _bouclier_t <= 0.0:
			bouclier_pv = 0.0
	# les mitrailleuses tirent tant que le clic droit est tenu (le reste demande un clic par coup)
	if _clic_d and heros.classe == "scientifique":
		frapper()
	_sauve_t += dt
	if _sauve_t > 45.0:
		_sauve_t = 0.0
		sauver()
	if incante > 0.0:
		incante -= dt
		_astre(1.0 - maxf(incante, 0.0) / incante_total, 0.0)
		if incante <= 0.0:
			if _en_cours.charge_ok and (_clic or force_clic):
				charge = 0.0
			else:
				_declencher()
	elif charge >= 0.0:
		if (_clic or force_clic) and _etourdi <= 0.0:
			var pas := dt * (1.4 if syn("savoir+savoir") else 1.0)
			if mana_illimitee or mana > _cout_charge * dt:
				if not mana_illimitee:
					mana -= _cout_charge * dt
				charge += pas
			_astre(1.0, charge)
		else:
			_declencher()


## L'astre dans la main : il grossit avec l'incantation, puis avec la charge il change de couleur et prend de la masse
func _astre(u: float, c: float) -> void:
	var rang := int(_en_cours.r.niveau)
	var t := (0.1 + 0.035 * rang) * u * (1.0 + 0.55 * sqrt(c)) * (1.0 + sin(Time.get_ticks_msec() * 0.03) * 0.06)
	if _boule_f.visible:
		# la boule de feu enfle bien plus que les autres, et se tient au-dessus de la main
		t = minf(t * (1.0 + 0.4 * sqrt(c)), 1.3)
		_boule_f.global_position = heros.main() + Vector3.UP * t * 0.9
		_boule_f.scale = Vector3.ONE * maxf(t, 0.02)
	_boule.global_position = heros.main() + Vector3.UP * t * (0.9 if _boule_f.visible else 0.5)
	_boule.scale = Vector3.ONE * maxf(t, 0.02)
	_boule_l.light_energy = u * (1.0 + rang * 0.35 + c * 0.6)
	heros.geste_progres(u, c)
	if c > 0.0:
		var col := Maitrise.couleur_charge(_en_cours.r.couleur, c)
		_boule.material_override = Vfx.mat_lumiere(col, 1.0)
		_boule_l.light_color = col
		if _boule_f.visible:
			_boule_f.teindre(col)
		if not _lentille.is_empty():
			_lentille.force = 0.03 + 0.05 * float(Maitrise.mult_charge(c).masse)
			_lentille.duree = float(_lentille.t) + 1.0
	if rang >= 5:
		heros.secouer((0.05 + 0.02 * rang) * u)
		if randf() < 0.12 * rang * u * get_process_delta_time() * 60.0 * 0.3:
			var ang := randf() * TAU
			var p := heros.global_position + Vector3(cos(ang), 0, sin(ang)) * randf_range(0.8, 2.4)
			Vfx.eclair(sorts, p, heros.main(), _en_cours.r.couleur, 0.015 + 0.003 * rang, 0.15)
