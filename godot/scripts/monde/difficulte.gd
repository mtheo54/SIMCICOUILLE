class_name Difficulte
extends RefCounted
## Les quatre difficultés (paramètres, « Jeu »). « Normale » est l'équilibre visé ; « Paisible » est l'ancien jeu.
## vie, vie de plus par niveau, dégâts, rythme des attaques, chance d'une élite, groupes, expérience, parade (secondes où elle marche)

const NOMS := ["Paisible", "Normale", "Corsée", "Cauchemar"]
const TABLE := [
	{"vie": 1.0, "pente": 0.25, "degats": 1.0, "rythme": 1.0, "elite": 0.0, "groupe": 0, "xp": 0.7, "esquive": 0.0, "parade": 0.62},
	{"vie": 1.5, "pente": 0.46, "degats": 1.25, "rythme": 1.2, "elite": 0.2, "groupe": 0, "xp": 1.4, "esquive": 0.2, "parade": 0.5},
	{"vie": 2.0, "pente": 0.56, "degats": 1.6, "rythme": 1.4, "elite": 0.32, "groupe": 1, "xp": 1.9, "esquive": 0.35, "parade": 0.42},
	{"vie": 2.7, "pente": 0.68, "degats": 2.2, "rythme": 1.7, "elite": 0.48, "groupe": 2, "xp": 2.6, "esquive": 0.5, "parade": 0.34},
]


## L'expérience par rapport à la difficulté « Normale »
static func part_xp() -> float:
	return float(d().xp) / float(TABLE[1].xp)


static func texte() -> String:
	return "%s, EXPÉRIENCE ×%s" % [String(NOMS[clampi(int(Qualite.o.difficulte), 0, 3)]).to_upper(), String.num(part_xp(), 1).replace(".", ",")]


## Les alertes passent au doré quand la parade marche
static func regler_alertes() -> void:
	Alerte.SIGNAL = Combat.fenetre_parade() - 0.05


## À tout moment, même en plein combat : ce qui vit déjà s'adapte et garde la même part de vie. Un ennemi déjà entamé ne rapporte
## jamais plus que la plus facile des difficultés choisies contre lui.
static func changer(n: int, arbre: SceneTree) -> void:
	var a := d()
	var va := {}
	var betes: Array = arbre.get_nodes_in_group("monstres").filter(func(m: Node) -> bool: return m is Monstre and not (m as Monstre).mort)
	for m: Monstre in betes:
		va[m] = [1.0 if m is Boss else vie(m.niveau), degats(m.niveau)]
	Qualite.o.difficulte = clampi(n, 0, 3)
	regler_alertes()
	var b := d()
	for m: Monstre in betes:
		if not m.hostile:
			continue
		var gain := float(b.xp) / float(a.xp)
		if m.pv >= m.pv_max * 0.999 or gain < 1.0:
			m._xp *= gain
		if Reseau.actif:
			continue                          # à plusieurs, la vie d'un monstre est déjà partagée : seuls les suivants changent
		var kv := float(b.vie) / float(a.vie) if m is Boss else vie(m.niveau) / float(va[m][0])
		m.pv_max = maxf(round(m.pv_max * kv), 1.0)
		m.pv = minf(m.pv * kv, m.pv_max)
		m._degats *= degats(m.niveau) / float(va[m][1])
		m.rythme *= float(b.rythme) / float(a.rythme) if not m is Boss else 1.0
		if m is BossGeant:
			for e in (m as BossGeant).ecailles:
				if is_instance_valid(e):
					e.pv_max *= kv
					e.pv *= kv
			if is_instance_valid((m as BossGeant).museau):
				(m as BossGeant).museau.pv_max = m.pv_max


static func d() -> Dictionary:
	return TABLE[clampi(int(Qualite.o.difficulte), 0, 3)]


static func vie(niv: int) -> float:
	return float(d().vie) * (1.0 + float(d().pente) * (niv - 1))


static func degats(niv: int) -> float:
	return float(d().degats) * (1.0 + (0.1 if d() == TABLE[0] else 0.12) * (niv - 1))


static func xp(niv: int) -> float:
	return float(d().xp) * (1.0 + 0.2 * (niv - 1))
