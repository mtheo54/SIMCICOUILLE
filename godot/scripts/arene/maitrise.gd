class_name Maitrise
extends RefCounted
## Progression des sorts.
##
## RANG d'un sort (1 à 10) : sa complexité, c'est-à-dire le nombre de runes posées dans la Forge.
##   1 Débutant · 2 Apprenti · 3 Initié · 4 Adepte · 5 Expert · 6 Maître · 7 Grand maître · 8 Archimage · 9 Légende · 10 Dieu
##   Le rang fixe la puissance de départ et la répartie (incantation, surcharge, prix du sang, épuisement).
##
## MAÎTRISE d'un sort (niveau 1 à 10) : elle monte en se servant du sort (chaque lancer, chaque dégât infligé).
##   Chaque niveau renforce le sort, de plus en plus fort, et certains paliers débloquent une compétence :
##     niv 3  : charge infinie (maintenir le clic : plus gros, plus rapide, plus puissant, il change de couleur
##              et prend de la masse : il courbe l'espace puis aspire ce qu'il frôle)
##     niv 5  : un exemplaire de plus (projectile, rayon, frappe, orbe…)
##     niv 7  : éclats (l'impact projette des éclats)
##     niv 10 : singularité (l'impact ouvre un petit trou noir)
##   Lancer un sort donne aussi un peu d'expérience aux sorts de base de ses éléments.
##
## DÉBLOCAGE : on commence avec les sorts de base (un élément seul, rang 1). Un sort de rang R demande, pour
##   chacun de ses éléments, le sort de base de cet élément au niveau de maîtrise R − 1 (une fusion demande donc
##   les deux). Exemple : Tornade glacée (rang 5) demande Éclat de givre niv 4 et Rafale niv 4.

const RANGS := ["Débutant", "Apprenti", "Initié", "Adepte", "Expert", "Maître", "Grand maître", "Archimage", "Légende", "Dieu"]
const COULEURS_RANG := [Color(0.75, 0.75, 0.75), Color(0.55, 0.9, 0.55), Color(0.45, 0.8, 1.0), Color(0.4, 0.55, 1.0), Color(0.7, 0.45, 1.0),
	Color(1.0, 0.45, 0.85), Color(1.0, 0.6, 0.25), Color(1.0, 0.35, 0.25), Color(1.0, 0.85, 0.3), Color(1.0, 1.0, 1.0)]

## sort de base de chaque élément (une seule rune : rang 1)
const BASES := {
	"feu": "Boule de feu", "glace": "Éclat de givre", "foudre": "Étincelle", "vent": "Rafale", "terre": "Caillou",
	"lumiere": "Trait de lumière", "vide": "Pulsion du vide", "arcane": "Missile arcanique", "sang": "Saignée", "lune": "Croissant de lune",
}

const PALIERS := {
	3: ["Charge infinie", "Maintenir le clic : le sort grossit, accélère, gagne en puissance, change de couleur et prend de la masse."],
	5: ["Un de plus", "Un projectile, un rayon, une frappe ou un orbe de plus."],
	7: ["Éclats", "L'impact projette des éclats qui blessent autour."],
	10: ["Singularité", "L'impact ouvre un petit trou noir qui aspire tout pendant deux secondes."],
}

## couleurs de la charge, comme une étoile qui chauffe : rouge, orange, jaune, blanc, bleu, violet
const COULEURS_CHARGE := [Color(1.0, 0.3, 0.1), Color(1.0, 0.6, 0.15), Color(1.0, 0.92, 0.4), Color(1.0, 1.0, 1.0), Color(0.45, 0.65, 1.0), Color(0.7, 0.3, 1.0)]

const FICHIER := "user://maitrise.json"

var sorts := {}               # nom -> {"niv": int, "xp": float}
## Règles du monde (l'arène les ignore) : niveau du héros (−1 : sans règle) et parchemins trouvés (nom -> true).
## Rangs 1 à 8 : il faut aussi le niveau NIVEAU_RANG. Rangs 9 et 10 (Légende, Dieu) : seulement par parchemin.
const NIVEAU_RANG := [0, 1, 2, 4, 6, 9, 12, 16, 20]
var niveau_heros := -1
var parchemins := {}
var trouvailles := {}                  # « page:nom » des formules oubliées, « arme:nom » des armes trouvées
var lune := false                      # la rune Lune a été donnée (Tournee) ; l'arène l'ignore
var defaut := 1               # niveau d'un sort dont on ne sait rien (galerie des boss : au plus haut)
var fixe := false             # les niveaux sont choisis à la main : se servir d'un sort ne les change pas (galerie)
var tout_debloque := false    # essai : tout est permis (touche N)


static func nom_rang(r: int) -> String:
	return RANGS[clampi(r, 1, 10) - 1]


static func couleur_rang(r: int) -> Color:
	return COULEURS_RANG[clampi(r, 1, 10) - 1]


static func xp_requise(n: int) -> float:
	return round(40.0 * pow(float(n), 1.6))


func niveau(nom: String) -> int:
	return int(sorts.get(nom, {}).get("niv", defaut))


func xp(nom: String) -> float:
	return float(sorts.get(nom, {}).get("xp", 0.0))


func regler(nom: String, n: int) -> void:
	sorts[nom] = {"niv": clampi(n, 1, 10), "xp": 0.0}


## Ajoute de l'expérience ; rend la liste des niveaux atteints (vide si aucun)
func gagner(nom: String, quantite: float) -> Array:
	if fixe:
		return []
	var e: Dictionary = sorts.get(nom, {"niv": 1, "xp": 0.0})
	var atteints := []
	if int(e.niv) >= 10:
		sorts[nom] = e
		return atteints
	e.xp = float(e.xp) + quantite
	while int(e.niv) < 10 and float(e.xp) >= xp_requise(int(e.niv)):
		e.xp = float(e.xp) - xp_requise(int(e.niv))
		e.niv = int(e.niv) + 1
		atteints.append(int(e.niv))
	if int(e.niv) >= 10:
		e.xp = 0.0
	sorts[nom] = e
	return atteints


## Ce qu'il manque pour pouvoir lancer ce sort : liste de [sort de base, niveau demandé, niveau actuel]
func manque(r: Dictionary) -> Array:
	var res := []
	if tout_debloque:
		return res
	var rang: int = r.niveau
	if niveau_heros >= 0:
		if not lune and (r.elements as Array).has("lune"):
			return [["La rune Lune", 0, 0]]
		if parchemins.has(String(r.nom)) and rang >= 9:
			return res
		if rang >= 9:
			return [["Parchemin de rang %s" % nom_rang(rang), 0, 0]]
		if niveau_heros < int(NIVEAU_RANG[rang]):
			res.append(["Héros", NIVEAU_RANG[rang], niveau_heros])
	if rang <= 1 or trouvailles.has("page:" + String(r.nom)):      # une page trouvée dispense de la maîtrise des bases
		return res
	for e in r.elements:
		var base: String = BASES.get(String(e), "")
		if base == "" or base == String(r.nom):
			continue
		var demande := rang - 1
		if niveau(base) < demande:
			res.append([base, demande, niveau(base)])
	return res


func debloque(r: Dictionary) -> bool:
	return manque(r).is_empty()


static func texte_manque(m: Array) -> String:
	var l: Array[String] = []
	for x in m:
		l.append(String(x[0]) if int(x[1]) == 0 else "%s niv %d (%d)" % [x[0], x[1], x[2]])
	return "Requiert : " + ", ".join(l)


## Puissance donnée par la maîtrise : crescendo (×1 au niveau 1, ×1,5 au 4, ×2,2 au 7, ×2,9 au 10)
static func mult_maitrise(n: int) -> float:
	var k := float(n - 1)
	return 1.0 + 0.08 * k + 0.015 * k * k


## Effets de la charge (en secondes) : sans limite, mais chaque seconde rapporte un peu moins que la précédente
static func mult_charge(c: float) -> Dictionary:
	return {
		"puissance": 1.0 + 0.6 * pow(c, 0.75),
		"zone": 1.0 + 0.45 * sqrt(c),
		"vitesse": 1.0 + 0.25 * sqrt(c),
		"masse": 0.35 * sqrt(c),
	}


static func couleur_charge(base: Color, c: float) -> Color:
	if c <= 0.0:
		return base
	var x := c / 1.1
	var i := int(floor(x))
	if i >= COULEURS_CHARGE.size() - 1:
		return COULEURS_CHARGE[COULEURS_CHARGE.size() - 1]
	var a: Color = base if i == 0 else COULEURS_CHARGE[i]
	var b: Color = COULEURS_CHARGE[i + 1]
	return a.lerp(b, x - i)


## Le sort tel qu'il part : rang + maîtrise + charge appliqués (copie, la recette d'origine ne change pas)
func appliquer(r: Dictionary, charge := 0.0) -> Dictionary:
	var n := niveau(String(r.nom))
	var e := r.duplicate(true)
	var k := float(n - 1)
	e.maitrise = n
	e.puissance = float(r.puissance) * mult_maitrise(n)
	e.zone = float(r.zone) * (1.0 + 0.04 * k)
	e.vitesse = float(r.vitesse) * (1.0 + 0.05 * k)
	e.duree = float(r.duree) * (1.0 + 0.05 * k)
	e.charge_ok = n >= 3
	if n >= 5:
		e.nombre = int(r.nombre) + 1
	if n >= 7:
		e.m.eclats = int(r.m.eclats) + 1
	e.singularite = n >= 10
	var cp: Dictionary = (r.contreparties as Dictionary).duplicate()
	cp.incantation *= maxf(1.0 - 0.05 * k, 0.5)
	cp.surcharge *= maxf(1.0 - 0.04 * k, 0.6)
	e.contreparties = cp
	e.charge = charge
	e.masse = 0.0
	if charge > 0.0:
		var mc := mult_charge(charge)
		e.puissance *= mc.puissance
		e.zone *= mc.zone
		e.vitesse *= mc.vitesse
		e.masse = mc.masse
		e.couleur = couleur_charge(r.couleur, charge)
	return e


func sauver() -> void:
	var f := FileAccess.open(FICHIER, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(sorts))


func charger() -> void:
	if not FileAccess.file_exists(FICHIER):
		return
	var f := FileAccess.open(FICHIER, FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		for k in d:
			sorts[k] = {"niv": int(d[k].get("niv", 1)), "xp": float(d[k].get("xp", 0.0))}
