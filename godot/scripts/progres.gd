class_name Progres
extends RefCounted
## Le pourcentage de complétion, calculé depuis une sauvegarde (Partie.lire à l'accueil, Combat.etat_partie en jeu).
## Tout ce que le jeu annonce pèse 100 %. Ce qui est secret n'est jamais annoncé : rien ne s'affiche avant que le joueur
## ne l'ait trouvé de lui-même, et ses points s'ajoutent alors AU-DELÀ de 100 %. On peut donc lire « 100 % » sans rien savoir.

const NIVEAU_MAX := 20                   # niveau du héros qui ouvre tous les rangs (Maitrise.NIVEAU_RANG)
const ECLATS_VILLE := 190                # à ramasser, sur les 254 cachés dans la ville d'en bas (Envers._semer_eclats)
const INCONNU := "? ? ?"


static func _groupe(id: String, nom: String, picto: String, c: Color, poids: float, lignes: Array, aide: String) -> Dictionary:
	var k := 0.0
	var faits := 0
	for l in lignes:
		k += float(l.k)
		faits += int(l.k >= 1.0)
	return {"id": id, "nom": nom, "picto": picto, "couleur": c, "poids": poids, "lignes": lignes, "aide": aide, "k": k / maxf(lignes.size(), 1.0), "faits": faits, "sur": lignes.size()}


## {"pour_cent": entier affiché, "groupes": [...]} ; un groupe : nom, couleur, poids, k (0 à 1), faits, sur, lignes
## une ligne : {"nom", "detail", "k", "logo" (nom de sort, facultatif), "couleur"}
static func calculer(d: Dictionary) -> Dictionary:
	var m := Maitrise.new()
	for nom in d.get("maitrise", {}):
		m.sorts[nom] = {"niv": int(d.maitrise[nom].niv), "xp": float(d.maitrise[nom].xp)}
	for nom in d.get("parchemins", []):
		m.parchemins[nom] = true
	var niv: Array = d.get("niveaux", [1, 1])
	m.niveau_heros = int(niv[0]) + int(niv[1]) - 1
	var boss: Dictionary = d.get("boss", {})
	var g := []
	g.append(_groupe("quetes", "QUÊTES", "quetes", Color(0.95, 0.68, 0.08), 20.0, _quetes(d.get("quetes", {}), m), "Les avis du tableau, sur la place du marché"))
	g.append(_groupe("haut", "BOSS DU DESSUS", "jeu", Color(1.0, 0.16, 0.3), 22.0, _boss(Boss.FICHES, boss, Boss.FICHES.keys()), "Un par région. Ils portent un crâne sur la carte"))
	g.append(_groupe("bas", "BOSS DU DESSOUS", "puce", Color(0.55, 0.32, 1.0), 8.0, _boss(Boss.FICHES_BAS, boss, ["colosse", "dragon"]), "Les deux machines de la ville d'en bas"))
	g.append(_groupe("parchemins", "PARCHEMINS", "fiche", Color(0.92, 0.3, 0.62), 10.0, _parchemins(m), "Dans les sanctuaires, au bout des quêtes"))
	g.append(_groupe("sorts", "SORTS", "forge", Color(1.0, 0.5, 0.1), 14.0, _sorts(m), "Les recettes de la Forge que tu peux lancer"))
	g.append(_groupe("maitrise", "MAÎTRISE", "acces", Color(0.1, 0.72, 0.42), 6.0, _bases(m), "Se servir d'un sort de base le fait monter jusqu'à 10"))
	g.append(_groupe("heros", "HÉROS", "accueil", Color(0.2, 0.5, 1.0), 8.0, _heros(m.niveau_heros, boss), "Le niveau de tes deux classes réunies"))
	g.append(_groupe("ville", "VILLE D'EN BAS", "monde", Color(0.0, 0.68, 0.78), 12.0, _ville(d), "Au bout de l'ascenseur du village"))
	var total := 0.0
	var tout := true
	for x in g:
		total += x.poids * x.k
		tout = tout and x.faits == x.sur
	var p := 100 if tout else mini(int(total + 0.0001), 99)
	var s := _secret(d.get("tournee", {}), boss)
	if not s.is_empty():
		g.append(s)
		p += int(s.poids * s.k + 0.0001)
	return {"pour_cent": p, "groupes": g}


static func _quetes(q: Dictionary, m: Maitrise) -> Array:
	var r := []
	for x in Quetes.LISTE:
		var e: Dictionary = q.get("etat", {}).get(x.id, {})
		var n: int = x.etapes.size()
		var fait := n if m.parchemins.has(x.sort) else mini(int(e.get("etape", 0)), n)
		var detail := "Accomplie" if fait >= n else ("Étape %d sur %d" % [fait + 1, n] if not e.is_empty() else "Pas encore prise")
		r.append({"nom": x.titre, "detail": detail, "k": float(fait) / n, "couleur": Quetes.COULEURS[r.size()]})
	return r


## Un boss jamais battu garde son nom pour lui : on ne donne que sa région
static func _boss(fiches: Dictionary, battus: Dictionary, ids: Array) -> Array:
	var r := []
	for id in ids:
		var f: Dictionary = fiches[id]
		var ou: String = GenMonde.NOMS[f.biome] if f.has("biome") else "Ville d'en bas"
		var n := int(battus.get(id, 0))
		r.append({"nom": f.nom if n > 0 else INCONNU, "detail": (String(f.titre) + (", vaincu %d fois" % n if n > 1 else ", vaincu")) if n > 0 else ou, "k": float(n > 0), "couleur": f.couleur, "crane": true})
	return r


static func _parchemins(m: Maitrise) -> Array:
	var r := []
	for i in Runes.PARCHEMINS.size():
		var nom: String = Runes.PARCHEMINS[i]
		var a := m.parchemins.has(nom)
		r.append({"nom": nom if a else INCONNU, "detail": "Trouvé" if a else "Au bout de « %s »" % _titre_de(nom), "k": float(a), "logo": nom if a else "", "couleur": Quetes.COULEURS[i]})
	return r


static func _titre_de(sort: String) -> String:
	for x in Quetes.LISTE:
		if x.sort == sort:
			return x.titre
	return ""


## Les recettes de rang 2 à 8 ; les sorts de départ sont acquis, et ceux de la Lune sont un secret
static func _sorts(m: Maitrise) -> Array:
	var r := []
	for rc in Runes.RECETTES:
		if rc.chemin.size() < 2 or rc.chemin.size() > 8 or rc.chemin.any(func(p): return p[1] == "lune"):
			continue
		var s := Runes.compiler(Runes.grille_de(rc.nom))
		var a := m.debloque(s)
		r.append({"nom": rc.nom, "detail": "Rang %d" % s.niveau, "k": float(a), "logo": rc.nom, "couleur": Maitrise.couleur_rang(s.niveau)})
	r.sort_custom(func(a, b): return a.detail < b.detail)
	return r


static func _bases(m: Maitrise) -> Array:
	var r := []
	for e in Maitrise.BASES:
		if e == "lune":
			continue
		var n := m.niveau(Maitrise.BASES[e])
		r.append({"nom": Maitrise.BASES[e], "detail": "%d / 10" % n, "k": (n - 1) / 9.0, "logo": Maitrise.BASES[e], "couleur": Runes.ELEMENTS[e].couleur})
	return r


static func _heros(n: int, boss: Dictionary) -> Array:
	var c := Color(0.2, 0.5, 1.0)
	return [{"nom": "Niveau du héros", "detail": "%d / %d" % [mini(n, NIVEAU_MAX), NIVEAU_MAX], "k": clampf((n - 1.0) / (NIVEAU_MAX - 1.0), 0.0, 1.0), "couleur": c},
		{"nom": "Grappin", "detail": "Obtenu" if _un_boss(boss) else "Sur le premier boss vaincu", "k": float(_un_boss(boss)), "couleur": c}]


static func _un_boss(boss: Dictionary) -> bool:
	return Boss.FICHES.keys().any(func(id): return boss.has(id)) or boss.has("colosse") or boss.has("dragon")


static func _ville(d: Dictionary) -> Array:
	var c := Color(0.0, 0.68, 0.78)
	var e := mini((d.get("eclats_cite_3", []) as Array).size(), ECLATS_VILLE)
	var t := float(d.get("descente_11", 0.0))
	var s := int(d.get("skate", 0))
	return [{"nom": "Éclats de la ville d'en bas", "detail": "%d / %d" % [e, ECLATS_VILLE], "k": float(e) / ECLATS_VILLE, "couleur": c},
		{"nom": "Finir la grande descente", "detail": Envers.temps(t) if t > 0.0 else "Pas encore", "k": float(t > 0.0), "couleur": c},
		{"nom": "Un combo de skate à 2 500", "detail": "Record : %d" % s, "k": clampf(s / 2500.0, 0.0, 1.0), "couleur": c}]


## Rien, tant que le joueur n'a pas frappé lui-même à la porte bleue. Et le client du dernier service n'a pas de nom.
static func _secret(t: Dictionary, boss: Dictionary) -> Dictionary:
	var fini := boss.has("lune")
	if not (bool(t.get("commence", false)) or int(t.get("n", 0)) > 0 or fini):
		return {}
	var n := 5 if fini else int(t.get("n", 0))
	var r := []
	for i in Tournee.SERVICES.size():
		var a := i < n
		r.append({"nom": Tournee.SERVICES[i].titre if i <= n else INCONNU, "detail": "Fait" if a else ("Nuit %d" % Tournee.SERVICES[i].nuit if i == n else ""), "k": float(a), "couleur": Tournee.BLEU})
	if n >= Tournee.SERVICES.size():
		r.append({"nom": Boss.FICHES_BAS.lune.nom if fini else "Le dernier client", "detail": "Il dort" if fini else "La dernière page du carnet", "k": float(fini), "couleur": Tournee.OR})
	var s := _groupe("secret", "SECRET", "quetes", Tournee.BLEU, 10.0, r, "Personne ne t'a dit de frapper à cette porte")
	s.k = (n + (5 if fini else 0)) / 10.0
	return s
