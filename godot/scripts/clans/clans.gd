class_name Clans
extends Node
## Les clans et leurs camps. On appartient à un clan partout où l'on va (il suit le héros dans sa sauvegarde) ; les camps, eux,
## appartiennent au monde où ils sont plantés : c'est l'hôte qui les garde, même quand leurs membres ne sont pas là.
## Seul dans son monde, on est l'hôte : tout marche pareil. Un camp se plante presque n'importe où en haut, se construit pièce par
## pièce (PoseCamp), rend la santé à ses membres, éloigne les bêtes, et sert de champ de bataille quand un autre clan l'attaque (Duel).

signal change

const RAYON := 30.0                      # on construit jusque-là autour de la bannière, au niveau 1
const RAYONS := [30.0, 36.0, 42.0, 50.0, 58.0]
const VIDE := {"nom": "", "blason": "etoile", "teinte": 0}
const GLOIRE := [0, 10, 30, 70, 140]     # gloire qu'il faut pour chaque niveau de guilde
const PLACES := [20, 34, 50, 75, 110]    # bâtiments permis à ce niveau (les chemins ne comptent pas)
const TRESOR := 300                      # pièces au premier jour
const TOUR_DE_CAISSE := 60.0             # les ateliers rapportent toutes les tant de secondes
## modèle, échelle, niveau de guilde requis, combien au plus, prix. Les dimensions au sol viennent du modèle, ou de « sol ».
## hab : habitants logés ; bras : habitants qu'il faut pour le faire tourner ; rend : pièces par minute ; joie : bonne humeur.
## trait : se peint en gardant le bouton tenu, sur une grille ; libre : ne compte pas dans les places.
const BATIS := {
	"chemin": {"nom": "Chemin", "modele": "_chemin", "sol": 4.0, "ech": 1.0, "niv": 1, "max": 90, "prix": 2, "trait": 4.0, "libre": true, "aide": "Garde le bouton tenu pour le tracer. Les habitants s'y promènent"},
	"place": {"nom": "Place pavée", "modele": "_place", "sol": 8.0, "ech": 1.0, "niv": 1, "max": 6, "prix": 20, "trait": 4.0, "libre": true, "joie": 1, "aide": "Là où l'on se retrouve"},
	"maison": {"nom": "Maison", "modele": "maison_a", "ech": 0.8, "niv": 1, "max": 12, "prix": 40, "hab": 3, "aide": "Trois habitants"},
	"chaumiere": {"nom": "Chaumière", "modele": "maison_b", "ech": 0.8, "niv": 1, "max": 12, "prix": 40, "hab": 3, "aide": "Trois habitants, un autre toit"},
	"champ": {"nom": "Champ", "modele": "_champ", "sol": 8.0, "ech": 1.0, "niv": 1, "max": 10, "prix": 25, "trait": 4.0, "bras": 1, "rend": 2, "aide": "Un habitant y travaille"},
	"echoppe": {"nom": "Échoppe", "modele": "echoppe_r", "ech": 1.0, "niv": 1, "max": 6, "prix": 50, "bras": 2, "rend": 5, "aide": "Deux habitants la tiennent"},
	"tour": {"nom": "Tour de guet", "modele": "tour", "ech": 0.55, "niv": 1, "max": 6, "prix": 45, "aide": "Elle tire sur ceux qui attaquent le village"},
	"rempart": {"nom": "Rempart", "modele": "rempart", "ech": 0.62, "niv": 1, "max": 40, "prix": 10, "aide": "Un mur de sept mètres"},
	"porte": {"nom": "Porte", "modele": "porte_ville", "ech": 0.42, "niv": 1, "max": 4, "prix": 30, "aide": "On passe dessous"},
	"etendard": {"nom": "Étendard", "modele": "_etendard", "ech": 1.0, "niv": 1, "max": 12, "prix": 8, "joie": 1, "aide": "Aux couleurs de la guilde"},
	"lanterne": {"nom": "Lanterne", "modele": "lanterne", "ech": 1.0, "niv": 1, "max": 14, "prix": 8, "joie": 1, "aide": "Un peu de lumière"},
	"tonneau": {"nom": "Tonneaux", "modele": "tonneau", "ech": 1.2, "niv": 1, "max": 10, "prix": 4, "aide": "De quoi se cacher derrière"},
	"cerisier": {"nom": "Cerisier", "modele": "cerisier", "ech": 1.0, "niv": 1, "max": 14, "prix": 10, "joie": 1, "aide": "Un arbre en fleurs"},
	"arbre": {"nom": "Arbre rond", "modele": "arbre_rond", "ech": 1.0, "niv": 1, "max": 14, "prix": 8, "joie": 1, "aide": "De l'ombre pour l'été"},
	"puits": {"nom": "Puits", "modele": "puits", "ech": 1.0, "niv": 2, "max": 2, "prix": 35, "joie": 3, "aide": "L'eau du village"},
	"taverne": {"nom": "Taverne", "modele": "maison_c", "ech": 0.95, "niv": 2, "max": 1, "prix": 120, "bras": 2, "rend": 6, "joie": 4, "aide": "On y sert le festin : vie et dégâts en plus"},
	"longue": {"nom": "Maison de pierre", "modele": "maison_pierre", "ech": 0.95, "niv": 2, "max": 8, "prix": 90, "hab": 6, "aide": "Six habitants"},
	"etal": {"nom": "Étal bleu", "modele": "echoppe_b", "ech": 1.0, "niv": 2, "max": 4, "prix": 80, "bras": 3, "rend": 8, "aide": "Le marché s'agrandit"},
	"torii": {"nom": "Arche rouge", "modele": "torii_rouge", "ech": 0.9, "niv": 2, "max": 3, "prix": 40, "joie": 2, "aide": "Une entrée qui se voit de loin"},
	"fontaine": {"nom": "Fontaine", "modele": "_fontaine", "sol": 5.0, "ech": 1.0, "niv": 2, "max": 2, "prix": 100, "joie": 6, "aide": "On s'y assied le soir"},
	"cristaux": {"nom": "Cristaux", "modele": "cristaux", "ech": 1.4, "niv": 3, "max": 8, "prix": 60, "joie": 2, "aide": "Ils brillent la nuit"},
	"moulin": {"nom": "Moulin", "modele": "moulin", "ech": 0.7, "niv": 3, "max": 2, "prix": 180, "bras": 3, "rend": 14, "aide": "Ses ailes tournent, ses sacs se vendent"},
	"statue": {"nom": "Statue du héros", "modele": "_statue", "sol": 2.6, "ech": 1.0, "niv": 3, "max": 1, "prix": 200, "joie": 8, "aide": "Toi, en pierre, pour longtemps"},
	"donjon": {"nom": "Donjon", "modele": "donjon", "ech": 0.5, "niv": 4, "max": 1, "prix": 400, "hab": 10, "joie": 5, "aide": "Le cœur de la guilde"},
	"eglise": {"nom": "Beffroi", "modele": "eglise", "ech": 0.6, "niv": 5, "max": 1, "prix": 600, "joie": 12, "aide": "On l'entend dans toute la vallée"},
}
const FESTIN := 120                      # prix du festin
const FESTIN_T := 900.0
const AU_HASARD := ["LES LANTERNES", "LES CORBEAUX", "LES VEILLEURS", "LES RENARDS", "LES ORAGES", "LES SANGLIERS", "LES BRAISES", "LES SOMNAMBULES", "LES LOUPS GRIS", "LES FAUCONS", "LES CENDRES", "LES MARÉES", "LES BÛCHERONS", "LES FANTÔMES", "LES ÉPINES", "LES VAGABONDS"]

static var _tailles := {}                # modèle -> Rect2 au sol

var mien := VIDE.duplicate()             # notre clan (nom vide : aucun)
var duels := [0, 0]                      # combats entre joueurs : gagnés, perdus
var camps := {}                          # nom -> {nom, blason, teinte, gloire, p: [x, z] ou [], batis: [[genre, x, z, angle]…]} (x, z depuis la bannière)
var graine := -1                         # le monde auquel ils appartiennent
var _noeuds := {}                        # nom -> Camp
var festin := 0.0                        # secondes de festin qu'il nous reste : vie et dégâts en plus
var _caisse := 0.0
var _a_tondre := false
var _t := 0.0


func reseau() -> Node:
	return get_parent()


func monde() -> Node:
	var m = reseau().monde
	return m if m != null and is_instance_valid(m) else null


# ================================================================ sauvegarde

func etat_heros() -> Dictionary:
	return {"nom": mien.nom, "blason": mien.blason, "teinte": mien.teinte, "duels": duels}


func etat_monde() -> Dictionary:
	return {"graine": graine, "camps": camps}


func charger(d: Dictionary) -> void:
	mien = sur(d.get("clan", {}))
	var l: Array = (d.get("clan", {}) as Dictionary).get("duels", [0, 0])
	duels = [int(l[0]), int(l[1])] if l.size() == 2 else [0, 0]
	if not Partie.en_visite:
		var c: Dictionary = d.get("camps", {})
		graine = int(c.get("graine", -1))
		camps = {}
		for k in c.get("camps", {}):
			var x := _camp_sur(c.camps[k])
			if not x.is_empty():
				camps[x.nom] = x


## Un clan venu d'un fichier ou du réseau
static func sur(v: Variant) -> Dictionary:
	if not v is Dictionary or not v.get("nom") is String:
		return VIDE.duplicate()
	var n := nom_sur(v.nom)
	return {"nom": n, "blason": v.blason if v.get("blason") in Blason.NOMS else "etoile", "teinte": clampi(int(v.get("teinte", 0)), 0, Blason.COULEURS.size() - 1)}


static func nom_sur(t: String) -> String:
	var r := ""
	for c in t.strip_edges().to_upper().left(18):
		if c.unicode_at(0) >= 32:
			r += c
	return r


static func _camp_sur(v: Variant) -> Dictionary:
	var r := sur(v)
	if r.nom == "":
		return {}
	r.gloire = maxi(int(v.get("gloire", 0)), 0)
	r.tresor = clampi(int(v.get("tresor", TRESOR)), 0, 99999)
	var p: Array = v.get("p", [])
	r.p = [float(p[0]), float(p[1])] if p.size() == 2 else []
	r.nuit = clampi(int(v.get("nuit", 0)), 0, 999)          # la plus grande vague tenue
	r.batis = []
	for b in v.get("batis", []):
		if b is Array and b.size() == 4 and BATIS.has(b[0]) and r.batis.size() < 260:
			r.batis.append([String(b[0]), float(b[1]), float(b[2]), float(b[3])])
	return r


# ================================================================ ce qu'on sait

func a_un_clan() -> bool:
	return mien.nom != ""


func camp(nom := "") -> Dictionary:
	return camps.get(mien.nom if nom == "" else nom, {})


func plante(nom := "") -> bool:
	return not camp(nom).get("p", []).is_empty()


static func niveau_de(g: int) -> int:
	var n := 1
	for i in GLOIRE.size():
		if g >= GLOIRE[i]:
			n = i + 1
	return n


func rayon(nom := "") -> float:
	return RAYONS[niveau(nom) - 1]


static func occupees(c: Dictionary) -> int:
	return (c.batis as Array).filter(func(b: Array) -> bool: return not BATIS[b[0]].has("libre")).size()


## Comment va le village : {hab, bras, joie, humeur (0.5 à 1.5), rend (pièces par minute), plein}
static func bilan(c: Dictionary) -> Dictionary:
	var r := {"hab": 0, "bras": 0, "joie": 0, "humeur": 1.0, "rend": 0, "plein": 1.0}
	if c.is_empty():
		return r
	var brut := 0
	for b: Array in c.batis:
		var f: Dictionary = BATIS[b[0]]
		r.hab += int(f.get("hab", 0))
		r.bras += int(f.get("bras", 0))
		r.joie += int(f.get("joie", 0))
		brut += int(f.get("rend", 0))
	if r.bras > 0:
		r.plein = minf(1.0, float(r.hab) / r.bras)
	if r.hab > 0:
		r.humeur = clampf(0.6 + 0.9 * float(r.joie) / (r.hab * 0.8), 0.6, 1.5)
	r.rend = roundi(brut * r.plein * r.humeur)
	return r


func niveau(nom := "") -> int:
	return niveau_de(int(camp(nom).get("gloire", 0)))


func lieu(nom := "") -> Vector3:
	var c := camp(nom)
	var m := monde()
	if c.is_empty() or (c.p as Array).is_empty() or m == null:
		return Vector3.INF
	return Vector3(c.p[0], m.gen.hauteur(c.p[0], c.p[1]), c.p[1])


## Le clan d'un joueur (nous compris)
func de(id: int) -> Dictionary:
	if id == reseau().moi:
		return mien
	return sur(reseau().joueurs[id].get("clan", {})) if reseau().joueurs.has(id) else VIDE


## Les clans qu'on peut rejoindre : ceux des joueurs présents et ceux qui ont un camp ici
func connus() -> Dictionary:
	var l := {}
	for c in camps.values():
		l[c.nom] = sur(c)
	for id in reseau().joueurs:
		var c := de(id)
		if c.nom != "":
			l[c.nom] = c
	if mien.nom != "":
		l[mien.nom] = mien
	return l


func membres(nom: String) -> Array:
	var l: Array = reseau().joueurs.keys().filter(func(i): return de(i).nom == nom)
	return l if reseau().actif else ([1] if mien.nom == nom else [])


## Aucune bête ne naît près d'un camp
func abrite(p: Vector3) -> bool:
	for c in camps.values():
		if not (c.p as Array).is_empty() and Vector2(p.x - c.p[0], p.z - c.p[1]).length() < RAYONS[niveau_de(c.gloire) - 1] + 12.0:
			return true
	return false


# ================================================================ entrer dans un clan, en sortir

func fonder(nom: String, blason: String, teinte: int) -> bool:
	nom = nom_sur(nom)
	if nom == "":
		return false
	mien = sur(connus().get(nom, {"nom": nom, "blason": blason, "teinte": teinte}))
	_change_de_clan()
	return true


func rejoindre(nom: String) -> void:
	if connus().has(nom):
		mien = sur(connus()[nom])
		_change_de_clan()


func quitter() -> void:
	mien = VIDE.duplicate()
	_change_de_clan()


func _change_de_clan() -> void:
	reseau()._ma_fiche()
	if monde():
		monde().combat.sauver()
	change.emit()


# ================================================================ demander, décider

## Planter, bâtir, enlever : l'hôte vérifie, applique, et le dit à tous
func demander(quoi: String, args: Array) -> void:
	if reseau().invite():
		_demande.rpc_id(1, quoi, args)
	else:
		_decider(reseau().moi, quoi, args)


@rpc("any_peer", "call_remote", "reliable")
func _demande(quoi: String, args: Array) -> void:
	if reseau().hote:
		_decider(multiplayer.get_remote_sender_id(), quoi, args)


func _decider(id: int, quoi: String, a: Array) -> void:
	var c := de(id)
	var m := monde()
	if m == null or (c.nom == "" and quoi != "gloire"):
		return
	var k: Dictionary = camps.get(c.nom, {"nom": c.nom, "blason": c.blason, "teinte": c.teinte, "gloire": 0, "tresor": TRESOR, "nuit": 0, "p": [], "batis": []})
	match quoi:
		"planter":
			if a.size() != 2 or refus_camp(Vector2(a[0], a[1]), c.nom) != "":
				return
			k.p = [float(a[0]), float(a[1])]
			# ce qui ne tient plus au nouvel endroit (dans l'eau, contre un arbre) est rangé
			var avant: Array = k.batis
			k.batis = []
			for b in avant:
				if refus_bati(k, b, true) == "":
					k.batis.append(b)
				else:
					k.tresor += int(BATIS[b[0]].prix)
		"batir":
			if (k.p as Array).is_empty() or a.size() != 4 or not a[0] is String or not BATIS.has(a[0]) or refus_bati(k, a) != "":
				return
			k.tresor -= int(BATIS[a[0]].prix)
			k.batis.append([a[0], snappedf(a[1], 0.05), snappedf(a[2], 0.05), snappedf(a[3], 0.01)])
		"enlever":
			if a.size() != 1 or int(a[0]) < 0 or int(a[0]) >= (k.batis as Array).size():
				return
			k.tresor += int(BATIS[k.batis[int(a[0])][0]].prix)      # on récupère tout : bâtir, c'est aussi changer d'avis
			k.batis.remove_at(int(a[0]))
		"payer":                               # un festin
			if int(k.tresor) < FESTIN or not (k.batis as Array).any(func(b: Array) -> bool: return b[0] == "taverne"):
				return
			k.tresor -= FESTIN
		"nuit":                                # la nuit des cauchemars : l'hôte la dirige, il doit être en haut
			if nuit == null and not (k.p as Array).is_empty() and not m.en_bas and Arene.dedans == null and not Partie.en_visite:
				_ouvrir_nuit(c.nom)
			return
		"jour":
			if nuit and nuit.menee and nuit.nom == c.nom:
				finir_nuit()
			return
		"lever":
			if nuit:
				return
			k.p = []
		"gloire":                              # nom du clan, points : un exploit, un combat gagné
			if a.size() != 2 or not a[0] is String or not connus().has(a[0]):
				return
			var g: Dictionary = camps.get(a[0], {})
			if g.is_empty():
				g = sur(connus()[a[0]])
				g.merge({"gloire": 0, "tresor": TRESOR, "nuit": 0, "p": [], "batis": []})
			var avant := niveau_de(g.gloire)
			g.gloire += clampi(int(a[1]), 0, 10)
			g.tresor = int(g.get("tresor", TRESOR)) + clampi(int(a[1]), 0, 10) * 15
			camps[a[0]] = g
			_diffuser(a[0], avant)
			return
		_:
			return
	camps[c.nom] = k
	_diffuser(c.nom)


func _diffuser(nom: String, avant := 0) -> void:
	graine = monde().gen.graine
	if reseau().actif:
		for id in reseau().joueurs:
			if id != 1:
				_recevoir.rpc_id(id, camps[nom], avant)
	_appliquer(nom, avant)


@rpc("authority", "call_remote", "reliable")
func _recevoir(c: Dictionary, avant: int) -> void:
	var x := _camp_sur(c)
	if x.is_empty():
		return
	camps[x.nom] = x
	_appliquer(x.nom, avant)


func _appliquer(nom: String, avant := 0) -> void:
	_voir(nom)
	var n := niveau(nom)
	if avant > 0 and nom == mien.nom:
		var m := monde()
		if n > avant:
			m.interface.annoncer("GUILDE NIVEAU %d" % n, Blason.couleur(mien.teinte), "%d BÂTIMENTS, PLUS DE TERRAIN, DE NOUVEAUX PLANS" % PLACES[n - 1])
		else:
			m.ecran.message("La gloire de la guilde grandit : %d" % camps[nom].gloire, Blason.couleur(mien.teinte).lightened(0.25))
	if not reseau().invite() and monde():
		monde().combat.sauver()
	change.emit()


## Un exploit d'un membre (un boss, une mine, un combat entre joueurs) : le clan y gagne de la gloire
func exploit(n: int) -> void:
	if a_un_clan():
		demander("gloire", [mien.nom, n])


## Tout ce que l'hôte sait, pour un joueur qui arrive
func recevoir_tout(l: Array) -> void:
	camps = {}
	for c in l:
		var x := _camp_sur(c)
		if not x.is_empty():
			camps[x.nom] = x


# ================================================================ où peut-on bâtir ?

## Pourquoi la bannière ne peut pas être plantée là, ou ""
func refus_camp(p: Vector2, nom: String) -> String:
	var m := monde()
	var r := _refus_sol(p, 0.45)
	if r != "":
		return r
	if p.length() < GenMonde.R_VILLE + 40.0:
		return "TROP PRÈS DE LA VILLE"
	if absf(p.x) > 640.0 or absf(p.y) > 640.0:
		return "AU BORD DU MONDE"
	for b in m._batis:
		if p.distance_to(b[0]) < 12.0 + float(b[1]):
			return "TROP PRÈS D'UN AUTRE LIEU"
	for id in m.repaires.lieux:
		var l: Vector3 = m.repaires.lieux[id]
		if p.distance_to(Vector2(l.x, l.z)) < 70.0:
			return "TROP PRÈS DU REPAIRE D'UN BOSS"
	for c in camps.values():
		if c.nom != nom and not (c.p as Array).is_empty() and p.distance_to(Vector2(c.p[0], c.p[1])) < RAYONS[niveau_de(c.gloire) - 1] + rayon(nom) + 10.0:
			return "TROP PRÈS DU VILLAGE DES AUTRES"
	return ""


func _refus_sol(p: Vector2, pente: float) -> String:
	var m := monde()
	if m.gen.hauteur(p.x, p.y) < GenMonde.NIVEAU_EAU + 0.5:
		return "DANS L'EAU"
	if m.gen.pente(p.x, p.y) > pente:
		return "TROP EN PENTE"
	return ""


## Pourquoi ce bâtiment ne peut pas aller là (x et z comptés depuis la bannière), ou ""
func refus_bati(c: Dictionary, b: Array, deja_paye := false) -> String:
	var f: Dictionary = BATIS[b[0]]
	var n := niveau_de(c.gloire)
	if int(f.niv) > n:
		return "GUILDE NIVEAU %d REQUIS" % f.niv
	if not f.has("libre") and occupees(c) >= PLACES[n - 1]:
		return "LE VILLAGE EST PLEIN (%d)" % PLACES[n - 1]
	if not deja_paye and int(c.get("tresor", TRESOR)) < int(f.prix):
		return "IL FAUT %d PIÈCES" % f.prix
	if (c.batis as Array).filter(func(x): return x[0] == b[0]).size() >= int(f.max):
		return "PAS PLUS DE %d" % f.max
	var o := Vector2(b[1], b[2])
	if o.length() > RAYONS[n - 1]:
		return "TROP LOIN DE LA BANNIÈRE"
	var e := empreinte(b)
	if _touche(e, _carre(Vector2.ZERO, 1.6)):
		return "SUR LA BANNIÈRE"
	for x in c.batis:
		if _touche(e, empreinte(x)):
			return "UN AUTRE BÂTIMENT GÊNE"
	var p := o + Vector2(c.p[0], c.p[1])
	var sol := _refus_sol(p, 0.6)
	if sol != "":
		return sol
	for v in e:
		if monde().gen.hauteur(p.x - o.x + v.x, p.y - o.y + v.y) < GenMonde.NIVEAU_EAU + 0.2:
			return "DANS L'EAU"
	var q := PackedVector2Array()
	for v in e:
		q.append(v + Vector2(c.p[0], c.p[1]))
	for t in monde()._troncs:
		var y := Vector2(t[0], t[1])
		if y.distance_squared_to(p) < 260.0 and float(t[2]) < 1.0 and Geometry2D.is_point_in_polygon(y, q):
			return "UN ARBRE GÊNE"
	return ""


static func _carre(c: Vector2, r: float) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2(-r, -r), c + Vector2(r, -r), c + Vector2(r, r), c + Vector2(-r, r)])


static func _touche(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	for p in Geometry2D.intersect_polygons(a, b):
		if p.size() >= 3 and absf(_aire(p)) > 0.35:      # deux murs peuvent se toucher du bout
			return true
	return false


static func _aire(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size():
		s += p[i].cross(p[(i + 1) % p.size()])
	return s * 0.5


## Le rectangle qu'occupe un bâtiment, tourné, depuis la bannière
func empreinte(b: Array) -> PackedVector2Array:
	var r := taille(b[0])
	var l := PackedVector2Array()
	for c in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		var v := Vector3(c.x, 0, c.y).rotated(Vector3.UP, b[3])
		l.append(Vector2(b[1] + v.x, b[2] + v.z))
	return l


func taille(genre: String) -> Rect2:
	if _tailles.has(genre):
		return _tailles[genre]
	var f: Dictionary = BATIS[genre]
	var r := Rect2(-0.6, -0.6, 1.2, 1.2)                       # étendard, arbre : juste le pied
	if f.has("sol"):
		r = Rect2(-f.sol * 0.5, -f.sol * 0.5, f.sol, f.sol).grow(-0.05)
	elif f.modele != "_etendard" and not Arbres.existe(f.modele):
		var n: Node3D = (monde()._scene(f.modele) as PackedScene).instantiate()
		var premier := true
		var b := AABB()
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if String(mi.name).begins_with("pales") or String(mi.get_parent().name).begins_with("pales"):
				continue
			var t := Transform3D.IDENTITY
			var x: Node = mi
			while x and x != n.get_parent():
				t = (x as Node3D).transform * t
				x = x.get_parent()
			b = t * mi.get_aabb() if premier else b.merge(t * mi.get_aabb())
			premier = false
		n.free()
		r = Rect2(b.position.x, b.position.z, b.size.x, b.size.z)
		r = Rect2(r.position * float(f.ech), r.size * float(f.ech)).grow(-0.12)
	_tailles[genre] = r
	return r


# ================================================================ dans le monde

## Le monde vient d'être construit
func monde_pret() -> void:
	nuit = null
	for n in _noeuds.values():
		if is_instance_valid(n):
			n.queue_free()
	_noeuds.clear()
	var g: int = monde().gen.graine
	if not reseau().invite():
		if graine != g:
			camps = {}                           # un autre monde : ses camps restent là-bas
		graine = g
	for nom in camps:
		_voir(nom)
	change.emit()


func _voir(nom: String) -> void:
	var m := monde()
	if m == null:
		return
	var n = _noeuds.get(nom)
	if n == null or not is_instance_valid(n):
		n = Camp.new()
		m._decor.add_child(n)
		_noeuds[nom] = n
	(n as Camp).montrer(m, camps[nom], self)
	_a_tondre = true


## Rien ne pousse sous les chemins, les champs et les maisons
func _tondre() -> void:
	var d := {}
	for c in camps.values():
		if (c.p as Array).is_empty():
			continue
		for b: Array in c.batis:
			var r := taille(b[0])
			if r.size.x < 1.5:
				continue
			var l := Geometry2D.offset_polygon(empreinte(b), 0.35)
			if l.is_empty():
				continue
			var q: PackedVector2Array = l[0]
			var t := ceili(r.size.length() * 0.5) + ceili(r.get_center().length()) + 1
			for i in range(-t, t + 1):
				for j in range(-t, t + 1):
					var v := Vector2i(floori(c.p[0] + b[1]) + i, floori(c.p[1] + b[2]) + j)
					if Geometry2D.is_point_in_polygon(Vector2(v.x + 0.5 - c.p[0], v.y + 0.5 - c.p[1]), q):
						d[v] = true
	monde().herbe.tondre(d)


## Le camp où se tient le héros : [nom, distance à la bannière], ou []
func ici(portee := 0.0) -> Array:
	var m := monde()
	if m == null or m.en_bas:
		return []
	var h: Vector3 = m.heros.global_position
	for c in camps.values():
		if not (c.p as Array).is_empty():
			var d := Vector2(h.x - c.p[0], h.z - c.p[1]).length()
			if d < (portee if portee > 0.0 else RAYONS[niveau_de(c.gloire) - 1]):
				return [c.nom, d]
	return []


func invite() -> String:
	var l := ici(4.5)
	if l.is_empty():
		return ""
	return "%s : %s" % [Touches.nom("agir"), "LA GUILDE ET SON VILLAGE" if l[0] == mien.nom else "LE VILLAGE : %s" % l[0]]


func agir() -> bool:
	if ici(4.5).is_empty():
		return false
	monde().combat.relacher()
	monde().ecran_clan.ouvrir()
	return true


## Où reprendre après une chute en haut : son camp, s'il est plus près que la ville
func refuge(p: Vector3) -> Vector3:
	if not a_un_clan() or not plante():
		return Vector3.INF
	var l := lieu()
	return l + Vector3(0, 0.8, 3.0) if l.distance_to(p) < Vector2(p.x, p.z).length() else Vector3.INF


## Revenir au camp d'un coup, si rien ne nous poursuit ; rend ce qui l'empêche, ou ""
func rentrer() -> String:
	var m := monde()
	if not plante():
		return "Ta guilde n'a pas encore de village ici."
	if Arene.dedans or m.envers.occupe or m.en_bas:
		return "On ne rejoint son village que depuis le monde du dessus."
	for n in get_tree().get_nodes_in_group("monstres"):
		if n is Monstre and n.alerte and not n.mort and n.global_position.distance_to(m.heros.global_position) < 40.0:
			return "Pas maintenant : quelque chose te poursuit."
	_aller()
	return ""


func _aller() -> void:
	var m := monde()
	var h: Heros = m.heros
	m.envers.occupe = true
	h.fige = true
	if h.skate.sur:
		h.skate.descendre()
	await m.envers.voile.aller(1.0, 0.4)
	h.global_position = lieu() + Vector3(0, 0.8, 4.0)
	h.velocity = Vector3.ZERO
	h.yaw_cam = 0.0
	h.sans_lissage()
	h.pivot_cam.global_position = h.global_position + Vector3.UP * 1.55
	h.fige = false
	m.envers.occupe = false
	m.envers.voile.aller(2.0, 0.4)


# ================================================================ la nuit des cauchemars

var nuit: Cauchemars = null

## Lancer la nuit ; rend ce qui l'empêche, ou ""
func veiller() -> String:
	var m := monde()
	if nuit:
		return "La nuit est déjà tombée."
	if ici().is_empty() or ici()[0] != mien.nom:
		return "La nuit se lance depuis le village."
	if Arene.dedans or m.envers.occupe:
		return "Pas maintenant."
	demander("nuit", [])
	return "" if nuit or reseau().invite() else "L'hôte doit être dans le monde du dessus."


func _ouvrir_nuit(nom: String) -> void:
	nuit = Cauchemars.new()
	monde()._decor.add_child(nuit)
	nuit.commencer(self, nom)
	dire_nuit()


func dire_nuit() -> void:
	if reseau().actif and is_instance_valid(nuit) and nuit.menee:
		for id in reseau().joueurs:
			if id != 1:
				_nuit_etat.rpc_id(id, nuit.nom, nuit.vague, nuit.coeur, nuit.coeur_max, nuit.restent)


@rpc("authority", "call_remote", "reliable")
func _nuit_etat(nom: String, vague: int, coeur: float, maxi_: float, restent: int) -> void:
	if monde() == null or not plante(nom):
		return
	if nuit == null:
		nuit = Cauchemars.new()
		monde()._decor.add_child(nuit)
		nuit.clans = self
		nuit.nom = nom
		nuit.actif = true
		nuit.ambiance(true)
	nuit.vague = vague
	nuit.coeur = coeur
	nuit.coeur_max = maxf(maxi_, 1.0)
	nuit.restent = restent


## La nuit s'arrête (bannière tombée, plus personne, ou jour sonné) : la caisse gagne selon la vague tenue
func finir_nuit() -> void:
	if nuit == null or not nuit.menee:
		return
	var tenue := maxi(nuit.vague - 1, 0)
	var nom := nuit.nom
	var perdu := nuit.coeur <= 0.0
	nuit.ranger()
	nuit = null
	var k: Dictionary = camps.get(nom, {})
	if k.is_empty() or monde() == null:
		return
	var neuf := tenue > Cauchemars.record(k)
	k.nuit = maxi(tenue, Cauchemars.record(k))
	k.tresor = int(k.get("tresor", TRESOR)) + Cauchemars.butin(tenue)
	var avant := niveau_de(k.gloire)
	k.gloire += mini(tenue / 3, 10)
	_diffuser(nom, avant)
	_bilan_nuit(tenue, neuf, perdu)
	if reseau().actif:
		for id in reseau().joueurs:
			if id != 1:
				_nuit_finie.rpc_id(id, tenue, neuf, perdu)


@rpc("authority", "call_remote", "reliable")
func _nuit_finie(tenue: int, neuf: bool, perdu: bool) -> void:
	if nuit:
		nuit.ranger()
		nuit = null
	if monde():
		_bilan_nuit(tenue, neuf, perdu)


func _bilan_nuit(tenue: int, neuf: bool, perdu: bool) -> void:
	monde().interface.annoncer("LA BANNIÈRE EST TOMBÉE" if perdu else "LE JOUR SE LÈVE", Cauchemars.COULEUR if perdu else Color(1.0, 0.82, 0.35),
		"%d VAGUE%s TENUE%s   ·   +%d PIÈCES%s" % [tenue, "S" if tenue > 1 else "", "S" if tenue > 1 else "", Cauchemars.butin(tenue), "   ·   RECORD" if neuf else ""])


## Le festin de la taverne : un quart d'heure de vie et de dégâts en plus. Rend ce qui l'empêche, ou ""
func festoyer() -> String:
	var c := camp()
	if c.is_empty() or not (c.batis as Array).any(func(b: Array) -> bool: return b[0] == "taverne"):
		return "Il faut une taverne."
	if ici().is_empty() or ici()[0] != mien.nom:
		return "Le festin se prend au village."
	if int(c.tresor) < FESTIN:
		return "Il faut %d pièces dans la caisse." % FESTIN
	demander("payer", [])
	festin = FESTIN_T
	monde().combat.calculer_stats()
	Bruits.jouer(monde().heros, "victoire", monde().heros.global_position, 1.2, -4.0)
	return ""


func mult_vie() -> float:
	return 1.12 if festin > 0.0 else 1.0


func mult_degats() -> float:
	return 1.1 if festin > 0.0 and not reseau().duel.dans_la_lice() else 1.0


## Les ateliers remplissent la caisse de ceux qui sont là
func _encaisser() -> void:
	for nom in camps:
		var c: Dictionary = camps[nom]
		if (c.p as Array).is_empty() or membres(nom).is_empty():
			continue
		var g := int(bilan(c).rend)
		if g <= 0:
			continue
		c.tresor = mini(int(c.get("tresor", TRESOR)) + g, 2000 * niveau(nom))
		if reseau().actif:
			for id in reseau().joueurs:
				if id != 1:
					_recevoir.rpc_id(id, c, 0)
	change.emit()


func _process(dt: float) -> void:
	if monde() != null and not reseau().invite() and not get_tree().paused:
		_caisse += dt
		if _caisse >= TOUR_DE_CAISSE:
			_caisse = 0.0
			_encaisser()
	if festin > 0.0:
		festin -= dt
		if festin <= 0.0 and monde() and monde().combat:
			monde().combat.calculer_stats()
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.5
	dire_nuit()
	var m := monde()
	if _a_tondre and m and m.herbe and m.herbe.gen:
		_a_tondre = false
		_tondre()
	if m == null or m.combat == null or mien.nom == "" or Arene.dedans:
		return
	var l := ici(14.0)                         # près de sa bannière, on reprend des forces
	if not l.is_empty() and l[0] == mien.nom and m.combat.pv < m.combat.pv_max:
		m.combat.pv = minf(m.combat.pv + m.combat.pv_max * 0.03, m.combat.pv_max)
