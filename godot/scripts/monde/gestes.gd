class_name Gestes
extends RefCounted
## Le geste de chaque classe : une façon de se battre à elle, récompensée tout de suite. Le héros a ceux de ses deux classes.
## Tout passe par les dégâts qu'il inflige (Talents.amplifie). Un geste réussi se voit et s'entend ; son nom s'affiche les premières fois.

## nom, ce qu'il faut faire
const LISTE := {
	"magicien": ["Dernière goutte", "Sous un quart de mana, tes coups et tes sorts font 40 % de plus."],
	"scientifique": ["Résonance", "Touche six fois de suite la même cible : la sixième fait le triple."],
	"ingenieur": ["Machine lancée", "Après une technique, tes trois coups suivants font 60 % de plus."],
	"batisseur": ["Fondations", "Les deux pieds plantés au sol, sans bouger, tu frappes 50 % plus fort."],
	"combattant": ["Riposte", "Après une parade nette, tes coups font 60 % de plus pendant 3 s."],
	"pilote": ["Piqué", "Frappe en pleine chute : 80 % de plus."],
	"medecin": ["Transfusion", "Toutes les six touches, tu récupères 3 % de ta vie."],
	"hors_la_loi": ["Dégaine", "Ton premier coup juste après un dash fait le double."],
	"policier": ["Flagrant délit", "Frappe un ennemi pendant qu'il prépare son attaque : 80 % de plus."],
	"entrepreneur": ["Intérêts", "Plus tu te bats sans être blessé, plus tu frappes fort, jusqu'à 50 % de plus."],
	"survivaliste": ["Longue distance", "À plus de dix-huit mètres, tes coups font 50 % de plus."],
	"artiste": ["Éclaboussure", "Toutes les trois touches, le coup éclabousse les voisins."],
	"athlete": ["Pleine course", "Frappe en courant à toute vitesse : 40 % de plus."],
	"samourai": ["Lame au fourreau", "Attends deux secondes sans frapper : le coup suivant fait plus du double."],
	"furry": ["Neuvième griffe", "Chaque neuvième touche fait le quadruple."],
	"conducteur": ["Coup de sifflet", "Toutes les cinq touches, un éclair de phare inflige +80 % de dégâts de lumière."],
	"floriste": ["Edelweiss", "Toutes les trois touches, un bouquet de fleurs éclate : +60 % et « Wunderschön ! »"],
}

var t: Talents
var temps := 0.0
var part := {}                           # classe -> 0 à 1 : où en est le geste (affichage)
var _touches := {}                       # classe -> compte
var _meme: Cible
var _nettes := -1
var _riposte := 0.0
var _dash := 9.0
var _technique := 0
var _immobile := 0.0
var _sans_frapper := 0.0
var _rente := 0.0
var _pv := 0.0
var _dedans := false                     # une éclaboussure n'en fait pas une autre
var _fete := {}                          # classe -> quand
var _vus := {}


func _init(talents: Talents) -> void:
	t = talents


func technique() -> void:
	_technique = 3


func avancer(dt: float) -> void:
	var c := t.combat
	var h := t.heros
	temps += dt
	if _nettes >= 0 and c.parades_nettes > _nettes:
		_riposte = 3.0
	_nettes = c.parades_nettes
	_riposte = maxf(_riposte - dt, 0.0)
	_dash = 0.0 if h.intouchable() else _dash + dt
	_immobile = _immobile + dt if h.au_sol and Vector2(h.velocity.x, h.velocity.z).length() < 0.8 else 0.0
	_sans_frapper += dt
	if c.pv < _pv - 0.5:
		_rente = 0.0
	_pv = c.pv
	if _sans_frapper < 3.0:
		_rente = minf(_rente + dt * 0.04, 0.5)
	else:
		_rente = maxf(_rente - dt * 0.1, 0.0)


## Le nombre de touches de cette classe vient d'atteindre n ?
func _compte(id: String, n: int) -> bool:
	_touches[id] = int(_touches.get(id, 0)) + 1
	if int(_touches[id]) >= n:
		_touches[id] = 0
		return true
	return false


func amplifie(c: Cible, d: float) -> float:
	if d <= 2.0 or _dedans or c == t.heros:
		return d
	for id: String in t.combat.duo:
		var k := _mult(id, c, d)
		if k > 0.0:
			_feter(id, c)
			d *= k
	_sans_frapper = 0.0
	return d


## Ce que le geste multiplie ; 0 : pas de geste
func _mult(id: String, c: Cible, d: float) -> float:
	var b := t.combat
	var h := t.heros
	var plus := 1.0 + (Serie.k("geste") if Serie.en_cours() else 0.0)
	match id:
		"magicien":
			return 1.0 + 0.4 * plus if b.mana < b.mana_max * 0.25 and not b.mana_illimitee else 0.0
		"scientifique":
			if c != _meme:
				_meme = c
				_touches[id] = 0
			return 1.0 + 2.0 * plus if _compte(id, 6) else 0.0
		"ingenieur":
			if _technique <= 0:
				return 0.0
			_technique -= 1
			return 1.0 + 0.6 * plus
		"batisseur":
			return 1.0 + 0.5 * plus if _immobile > 0.8 else 0.0
		"combattant":
			return 1.0 + 0.6 * plus if _riposte > 0.0 else 0.0
		"pilote":
			return 1.0 + 0.8 * plus if not h.au_sol and not h.nage and h.velocity.y < -3.0 else 0.0
		"medecin":
			if _compte(id, 6):
				b.soigner(b.pv_max * 0.03 * plus)
				return 1.0
		"hors_la_loi":
			if _dash < 1.2:
				_dash = 9.0
				return 1.0 + 1.0 * plus
		"policier":
			var arme: bool = (c is Boss and (c as Boss).action != "" and (c as Boss).etat == "combat") or (c is Monstre and not c is Boss and ((c as Monstre)._armer > 0.0 or (c as Monstre)._en_numero))
			return 1.0 + (0.3 if c is Boss else 0.8) * plus if arme else 0.0
		"entrepreneur":
			return 1.0 + _rente * plus if _rente > 0.05 else 0.0
		"survivaliste":
			return 1.0 + 0.5 * plus if c.point_proche(h.global_position).distance_to(h.global_position) > 18.0 else 0.0
		"artiste":
			if _compte(id, 3):
				_dedans = true
				for v in t._ennemis(c.milieu(), 5.0):
					if v != c:
						t.sorts.toucher(v, d * 0.5 * plus, Vector3.UP * 2.0)
				_dedans = false
				return 1.0 + 0.1 * plus
		"athlete":
			return 1.0 + 0.4 * plus if Vector2(h.velocity.x, h.velocity.z).length() > Combat.VITE * 0.8 else 0.0
		"samourai":
			return 1.0 + 1.2 * plus if _sans_frapper > 2.0 else 0.0
		"furry":
			return 1.0 + 3.0 * plus if _compte(id, 9) else 0.0
		"conducteur":
			if _compte(id, 5):
				var p := c.point_proche(h.global_position + Vector3.UP)
				Vfx.flash(t.sorts, p, Color(1.0, 0.94, 0.72), 6.0, 10.0, 0.22)
				return 1.0 + 0.8 * plus
		"floriste":
			if _compte(id, 3):
				var p := c.point_proche(h.global_position + Vector3.UP)
				Vfx.gerbe(t.sorts, p, "magie", 18, 0.9, Color(1.0, 0.48, 0.72))
				Vfx.gerbe(t.sorts, p, "etincelles", 12, 0.7, Color(1.0, 0.86, 0.3))
				return 1.0 + 0.6 * plus
	return 0.0


## Un geste réussi : un éclat à la couleur de la classe, pas plus de deux fois par seconde ; son nom, les trois premières fois
func _feter(id: String, c: Cible) -> void:
	if temps - float(_fete.get(id, -9.0)) < 0.5:
		return
	_fete[id] = temps
	var col: Color = Specialites.LISTE[id].couleur
	var p := c.point_proche(t.heros.global_position + Vector3.UP)
	Vfx.gerbe(t.sorts, p + Vector3.UP * 0.6, "etincelles", 14, 0.8, col)
	Bruits.jouer(t.heros, "coup_fort", p, 1.25, -7.0)
	if int(_vus.get(id, 0)) < 3:
		_vus[id] = int(_vus.get(id, 0)) + 1
		t.combat.arene.message("%s !" % LISTE[id][0], col.lightened(0.35))
