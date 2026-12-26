class_name Reliques
extends RefCounted
## Ce que laissent les combats et les niveaux secrets les plus durs. Plus c'est difficile à gagner, plus c'est abusé, et la même
## relique est plus puissante gagnée dans une difficulté plus haute. On n'en porte qu'une. Seul seulement : à plusieurs, elles dorment.

const RANGS := [0.6, 1.0, 1.4, 2.0]      # Paisible, Normale, Corsée, Cauchemar
## nom, phrase (%d : la valeur en pour cent), [vie, dégâts, dégâts reçus en moins, éruption à la parade nette]
const LISTE := {
	"caillou": ["Caillou têtu", "Vie maximum +%d %%", [0.15, 0.0, 0.0, 0.0]],
	"cime": ["Éclat de cime", "Dégâts +%d %%", [0.0, 0.2, 0.0, 0.0]],
	"ecorce": ["Peau de montagne", "Tu encaisses %d %% de moins", [0.0, 0.0, 0.22, 0.0]],
	"volcan": ["Cœur de volcan", "Une parade nette fait jaillir la lave tout autour (force %d %%)", [0.0, 0.0, 0.0, 1.0]],
	"orogene": ["Le petit golem", "Il se bat avec toi : dégâts +%d %%, vie +30 %%, et la lave à chaque parade nette", [0.3, 0.5, 0.0, 1.0]],
	"louche": ["Louche cabossée", "Tu encaisses %d %% de moins", [0.0, 0.0, 0.08, 0.0]],
	"fanion": ["Fanion de la bande", "Dégâts +%d %%", [0.0, 0.12, 0.0, 0.0]],
	"lingot": ["Lingot encore tiède", "Vie maximum +%d %%", [0.24, 0.0, 0.0, 0.0]],
	"carton": ["Couronne en carton", "Dégâts +%d %%, vie +30 %%", [0.3, 0.38, 0.0, 0.0]],
	"laurier": ["Laurier du premier", "Dégâts +%d %%, vie +30 %%, et la lave à chaque parade nette", [0.3, 0.45, 0.0, 0.8]],
	"bougie": ["Bougie qui ne s'éteint pas", "Tu encaisses %d %% de moins, dégâts +10 %%", [0.0, 0.1, 0.15, 0.0]],
	"plume": ["Plume du haut", "Dégâts +%d %% quand tu es en l'air", [0.0, 0.0, 0.0, 0.0]],
	"paupiere": ["Paupière de pierre", "Dégâts +%d %% sur un boss, entre deux de ses attaques", [0.0, 0.0, 0.0, 0.0]],
}
## "" : cette forme n'en laisse pas (Grosh est le tout premier boss : trop facile à gagner)
const DE_FORME := {"roi_gobelin": ["", "louche", "fanion", "lingot", "carton"], "titan": ["caillou", "cime", "ecorce", "volcan", "orogene"]}
const EN_L_AIR := 0.35
const DE_DOS := 0.35


static func rang(c: Combat) -> float:
	return RANGS[clampi(int(c.reliques.get(c.relique, 1)), 0, 3)]


static func _k(c: Combat, i: int) -> float:
	if c == null or c.relique == "" or Reseau.actif or not LISTE.has(c.relique):
		return 0.0
	return float(LISTE[c.relique][2][i]) * rang(c)


static func mult_vie(c: Combat) -> float:
	return 1.0 + _k(c, 0)


static func mult_degats(c: Combat, sur: Cible) -> float:
	var k := 1.0 + _k(c, 1)
	if not Reseau.actif:
		if c.relique == "plume" and not c.heros.au_sol:
			k += EN_L_AIR * rang(c)
		if c.relique == "paupiere" and sur is Boss and (sur as Boss).action == "":
			k += DE_DOS * rang(c)
	return k


static func mult_recus(c: Combat) -> float:
	return maxf(1.0 - _k(c, 2), 0.4)


## Une parade nette : la lave jaillit autour du héros
static func parade(c: Combat) -> void:
	var k := _k(c, 3)
	if k <= 0.0:
		return
	var o := c.heros.global_position
	Vfx.onde(c.heros.get_parent(), o + Vector3.UP * 0.3, Color(1.0, 0.45, 0.1), 16.0, 0.5)
	Vfx.gerbe(c.heros.get_parent(), o + Vector3.UP * 0.5, "etincelles", 50, 2.0, Color(1.0, 0.5, 0.15))
	Bruits.jouer(c.heros, "boum", o, 1.3, -4.0)
	for n in c.get_tree().get_nodes_in_group("monstres"):
		var m := n as Monstre
		if m and not m.mort and m.hostile and m.point_proche(o + Vector3.UP).distance_to(o) < 16.0:
			m.subir((25.0 + 9.0 * c.niveau_heros()) * k, Vector3.ZERO, m.point_proche(o + Vector3.UP))


## Valeur montrée dans la phrase
static func texte(id: String, r: int) -> String:
	var x: Array = LISTE[id]
	var k: float = RANGS[clampi(r, 0, 3)]
	var v := EN_L_AIR if id == "plume" else (DE_DOS if id == "paupiere" else 0.0)
	if v == 0.0:
		v = maxf(x[2][2], x[2][1]) if not id in ["volcan", "caillou", "lingot"] else (x[2][3] if id == "volcan" else x[2][0])
	var bouts := String(x[1]).replace("+30 %%", "+%d %%%%" % int(round(30.0 * k))).replace("+10 %%", "+%d %%%%" % int(round(10.0 * k)))
	return bouts % int(round(v * k * 100.0))


static func a_soi(c: Combat) -> Array:
	return LISTE.keys() if Partie.libre() else LISTE.keys().filter(func(x: String) -> bool: return c.reliques.has(x))


static func porter(c: Combat, id: String) -> void:
	c.relique = id
	c.calculer_stats(false)


## Gagnée (ou regagnée plus fort) : elle est à nous, et on la porte aussitôt si on n'en avait pas. Vrai si c'est du neuf.
static func gagner(c: Combat, id: String, difficulte: int) -> bool:
	var avant := int(c.reliques.get(id, -1))
	if difficulte <= avant:
		return false
	c.reliques[id] = difficulte
	porter(c, id if c.relique == "" else c.relique)
	return true
