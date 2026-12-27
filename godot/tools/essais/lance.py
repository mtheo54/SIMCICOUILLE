#!/usr/bin/env python3
"""Lance les essais du jeu (Windows, macOS, Linux). La partie sauvegardée du joueur n'est jamais touchée.

  python tools/essais/lance.py                 tous les contrôles, sans fenêtre
  python tools/essais/lance.py sk1 voies       seulement ceux-là
  python tools/essais/lance.py --image poses PART=boss      captures, dans tools/essais/captures/
Godot 4.8 : dans le PATH sous le nom godot, ou son chemin dans la variable GODOT."""
import os, re, shutil, subprocess, sys, tempfile, time
ICI = os.path.dirname(os.path.abspath(__file__)); JEU = os.path.dirname(os.path.dirname(ICI))
# nom : (scène, variables, contrôles attendus, temps réel)
T = {
    "furry": ("furry", {}, 12, False), "furry_menu": ("furry", {"PART": "menu"}, 3, False),
    "ca": ("ca", {}, 7, False), "ecrans": ("ecrans", {}, 16, False), "cr": ("cr", {}, 15, False), "ct2": ("ct2", {}, 10, False), "sk1": ("sk1", {}, 17, False),
    "cb_colosse": ("cb", {"BOSS": "colosse"}, 11, False), "cb_dragon": ("cb", {"BOSS": "dragon"}, 11, False),
    "q2": ("q2", {}, 29, False), "b2": ("b2", {}, 31, False), "b3": ("b3", {"ESP": "ryu,ver"}, 16, False),
    "lu_secret": ("lu", {"PART": "secret"}, 20, False), "lu_combat": ("lu", {"PART": "combat"}, 33, False),
    "to_a": ("to", {"PART": "a"}, 31, False), "to_b": ("to", {"PART": "b"}, 21, False), "pg": ("pg", {"PART": "calcul"}, 20, False),
    "it_joue": ("it", {"PART": "joue"}, 11, False), "it_accueil": ("it", {"PART": "accueil"}, 12, False), "it_passe": ("it", {"PART": "passe"}, 2, True),
    "rt_vrille": ("rt", {"PART": "vrille"}, 13, False), "rt_jetons": ("rt", {"PART": "jetons"}, 5, False), "rt_tour": ("rt", {"PART": "tour"}, 9, False), "pad": ("pad", {}, 25, False), "petite": ("petite", {}, 6, False), "arrivee_a": ("arrivee", {"QUI": "roi_gobelin,chene,hydre"}, 9, False), "arrivee_b": ("arrivee", {"QUI": "ver,yeti,kitsune"}, 9, False), "arrivee_c": ("arrivee", {"QUI": "colosse,titan,meduse"}, 9, False), "arrivee_d": ("arrivee", {"QUI": "ryu,dragon"}, 6, False), "arrivee_e": ("arrivee", {"QUI": "reveil,soleil"}, 7, False), "arrivee_f": ("arrivee", {"QUI": "nuit"}, 7, False), "entrees": ("entrees", {}, 26, False), "leger": ("leger", {}, 19, False), "voies_libres": ("voies", {}, 3, False), "voies_croise": ("voies", {"PART": "croise"}, 2, False), "coups": ("coups", {}, 8, False), "forge": ("forge", {}, 11, False), "forge_dev": ("forge", {"DEV": "1"}, 11, False), "devacc": ("devacc", {}, 4, False), "dev_haut": ("dev", {"PART": "haut"}, 19, False), "dev_bas": ("dev", {"PART": "bas"}, 7, False), "vm": ("vm", {}, 1, False), "comp": ("comp", {}, 1, False),
    "tour": ("tour", {}, 1, False), "trous": ("trous", {}, 1, False), "suivi_a": ("suivi", {"PART": "a"}, 8, False), "suivi_b": ("suivi", {"PART": "b"}, 10, False),
    "figurants_haut": ("figurants", {"PART": "haut"}, 5, False), "figurants_bas": ("figurants", {"PART": "bas"}, 9, False),
    "parade_regles": ("parade", {"PART": "regles"}, 12, False), "parade_bas": ("parade", {"PART": "bas"}, 12, False),
    **{"parade_%d" % i: ("parade", {"PART": "haut", "SUR": "5", "MOI": str(i)}, 10, False) for i in range(5)},
    "gens_haut": ("gens", {"PARTIE": "haut"}, 19, False), "gens_chaque": ("gens", {"PARTIE": "chaque"}, 15, False), "gens_bas": ("gens", {"PARTIE": "bas"}, 13, False),
    "talents_a": ("talents", {"CLASSES": "magicien,scientifique,ingenieur"}, 3, False), "talents_b": ("talents", {"CLASSES": "batisseur,combattant,pilote"}, 3, False), "talents_c": ("talents", {"CLASSES": "medecin,hors_la_loi,policier"}, 3, False),
    "talents_d": ("talents", {"CLASSES": "entrepreneur,survivaliste,artiste,athlete,samourai,furry"}, 6, False), "talents_regles": ("talents", {"CLASSES": "regles"}, 13, False),
    "armes_regles": ("armes", {"PART": "regles"}, 26, False), "armes_a": ("armes", {"PART": "coups", "CLASSES": "magicien,scientifique,ingenieur,batisseur,combattant"}, 5, False),
    "armes_b": ("armes", {"PART": "coups", "CLASSES": "pilote,medecin,hors_la_loi,policier,entrepreneur"}, 5, False), "armes_c": ("armes", {"PART": "coups", "CLASSES": "survivaliste,artiste,athlete,samourai,furry"}, 5, False),
    "armes_rares": ("armes", {"PART": "rares"}, 12, False), "livre": ("livre", {}, 14, False),
    **{"delires_%d" % i: ("delires", {"PART": str(i)}, (11, 9, 10, 12)[i], False) for i in range(4)},
    **{"mine_%d" % i: ("mines", {"MINE": str(i)}, 23, False) for i in range(4)},
    **{"rues_%s" % p: ("rues", {"PART": p}, n, False) for p, n in (("skate_bas", 1), ("skate_haut", 1), ("cabines", 9))},
    "reveil": ("arenes", {"PART": "reveil"}, 20, False), "soleil": ("arenes", {"PART": "soleil"}, 22, False), "soleil_b": ("arenes", {"PART": "soleil_b"}, 42, False), "cadran": ("arenes", {"PART": "cadran"}, 18, False),
    "eveil": ("arenes", {"PART": "eveil"}, 9, False),
    "theme_a": ("arenes", {"PART": "theme", "BOSS": "roi_gobelin"}, 9, False),
    "theme_b": ("arenes", {"PART": "theme", "BOSS": "chene"}, 9, False),
    "theme_c": ("arenes", {"PART": "theme", "BOSS": "hydre"}, 9, False),
    "theme_d": ("arenes", {"PART": "theme", "BOSS": "ver"}, 9, False),
    "theme_e": ("arenes", {"PART": "theme", "BOSS": "yeti"}, 9, False),
    "theme_f": ("arenes", {"PART": "theme", "BOSS": "kitsune"}, 9, False),
    "theme_g": ("arenes", {"PART": "chantier"}, 9, False),
    "seuil_haut": ("arenes", {"PART": "seuil", "ZONE": "haut"}, 24, False),
    "seuil_bas": ("arenes", {"PART": "seuil", "ZONE": "bas"}, 24, False),
    "ryu_ile": ("arenes", {"PART": "geant", "BOSS": "ryu"}, 12, False), "ryu_dos": ("arenes", {"PART": "geant_b", "BOSS": "ryu"}, 21, False),
    "tetsu_toit": ("arenes", {"PART": "geant", "BOSS": "dragon"}, 12, False), "tetsu_dos": ("arenes", {"PART": "geant_b", "BOSS": "dragon"}, 22, False),
    **{"verrous_%s_%d" % (n, i): ("arenes", {"PART": "verrous", "BOSS": b, "SUR": "8", "MOI": str(i)}, 3, False) for n, b in (("ryu", "ryu"), ("tetsu", "dragon")) for i in range(8)},
    "mort": ("mort", {"PART": "mort"}, 13, False), "parade_mort": ("mort", {"PART": "regles"}, 16, False),
    **{"sols_%s" % b: ("arenes", {"PART": "sols", "BOSS": b, "N": "90" if b in ("ryu", "dragon") else "45"}, 1, False) for b in ("roi_gobelin", "chene", "hydre", "ver", "yeti", "kitsune", "colosse", "reveil", "ryu", "dragon", "nuit")},
    "ryu_marche": ("arenes", {"PART": "marche_dos", "BOSS": "ryu"}, 1, False), "tetsu_marche": ("arenes", {"PART": "marche_dos", "BOSS": "dragon"}, 1, False),
    "ryu_ecaille": ("arenes", {"PART": "ecaille", "BOSS": "ryu"}, 6, False), "tetsu_ecaille": ("arenes", {"PART": "ecaille", "BOSS": "dragon"}, 6, False),
    "ryu_murs": ("arenes", {"PART": "murs", "BOSS": "ryu"}, 1, False), "tetsu_murs": ("arenes", {"PART": "murs", "BOSS": "dragon"}, 1, False), "ryu_plonge": ("arenes", {"PART": "plonge", "BOSS": "ryu"}, 24, False), "tetsu_plonge": ("arenes", {"PART": "plonge", "BOSS": "dragon"}, 24, False),
    "nuit_a": ("arenes", {"PART": "nuit"}, 18, False), "nuit_b": ("arenes", {"PART": "nuit_b"}, 14, False),
    # la vraie Nuit blanche, derrière Monsieur Soleil, puis le jour en bas
    "ult_a": ("arenes", {"PART": "ult_a", "MONDES": "fin,futur"}, 6, False), "ult_d": ("arenes", {"PART": "ult_a", "MONDES": "cretace"}, 5, False), "ult_e": ("arenes", {"PART": "ult_a", "MONDES": "dessin,pixels,blanc"}, 6, False),
    "ult_b": ("arenes", {"PART": "ult_b"}, 23, False), "ult_c": ("arenes", {"PART": "ult_c"}, 10, False), "jour": ("arenes", {"PART": "jour"}, 16, False),
    "avenue": ("arenes", {"PART": "avenue"}, 16, False), "grimpe": ("arenes", {"PART": "grimpe"}, 2, False),
    "ryu_tirs": ("arenes", {"PART": "tirs", "BOSS": "ryu"}, 7, False), "tetsu_tirs": ("arenes", {"PART": "tirs", "BOSS": "dragon"}, 7, False),
    "trame_haut": ("trame", {"PART": "haut"}, 25, False), "trame_bas": ("trame", {"PART": "bas"}, 13, False),
    "clans": ("clans", {}, 37, False), "compagnon": ("compagnon", {}, 7, False),
    # deux jeux ouverts en même temps, en temps réel
    "lice_duel": ("lice", {"PART": "duel", "ROLE": "hote"}, 43, True), "lice_equipes": ("lice", {"PART": "equipes", "ROLE": "hote", "JOUEURS": "4"}, 34, True), "lice_assaut": ("lice", {"PART": "assaut", "ROLE": "hote"}, 27, True),
    "neuf": ("neuf", {"PART": "regles"}, 25, False), "fun_pas": ("fun", {"PART": "pas"}, 18, False), "fun_gestes": ("fun", {"PART": "gestes"}, 17, False), "fun_serie": ("fun", {"PART": "serie", "ARENES": "1"}, 20, False),
    "fun_monde": ("fun", {"PART": "monde"}, 32, False), "fun_boss": ("fun", {"PART": "attaques", "ARENES": "1"}, 12, False), "gal_f": ("galerie", {"PART": "f", "ARENES": "1"}, 20, False),
    "grosh_monde": ("fun", {"PART": "retour"}, 10, False), "grosh_coups": ("fun", {"PART": "attaques", "ARENES": "1", "QUI": "roi_gobelin", "FO": "5"}, 6, False), "grosh_a": ("fun", {"PART": "formes", "ARENES": "1", "QUI": "roi_gobelin", "FO": "2,3"}, 10, False), "grosh_b": ("fun", {"PART": "formes", "ARENES": "1", "QUI": "roi_gobelin", "FO": "4,5"}, 10, False),
    "formes_a": ("fun", {"PART": "formes", "ARENES": "1", "FO": "2,3"}, 10, False), "formes_b": ("fun", {"PART": "formes", "ARENES": "1", "FO": "4,5"}, 10, False), "reliques": ("fun", {"PART": "reliques", "ARENES": "1"}, 9, False),
    "police": ("arenes", {"PART": "police"}, 8, False), "neuve": ("arenes", {"PART": "neuve"}, 6, False),
    "maitre": ("fun", {"PART": "maitre"}, 14, False),
    "cauchemars": ("cauchemars", {}, 16, False),
    "rapide": ("fun", {"PART": "rapide"}, 15, False),
    "olympia": ("fun", {"PART": "olympia"}, 20, False),
    "secrets": ("fun", {"PART": "secrets"}, 25, False),
    "gal_ecran": ("galerie", {"PART": "ecran", "ARENES": "1"}, 34, False), "gal_a": ("galerie", {"PART": "a", "ARENES": "1"}, 40, False), "gal_b": ("galerie", {"PART": "b", "ARENES": "1"}, 40, False),
    "gal_c": ("galerie", {"PART": "c", "ARENES": "1"}, 24, False), "gal_d": ("galerie", {"PART": "d", "ARENES": "1"}, 22, False), "gal_e": ("galerie", {"PART": "e", "ARENES": "1"}, 4, False),
    "salle_a": ("galigne", {"QUI": "reveil", "ROLE": "hote", "ARENES": "1"}, 33, True), "salle_b": ("galigne", {"QUI": "yeti,ryu", "ROLE": "hote", "ARENES": "1"}, 54, True), "salle_c": ("galigne", {"QUI": "soleil", "ROLE": "hote", "ARENES": "1"}, 33, True),
    "salle_d": ("galigne", {"QUI": "nuit", "ROLE": "hote", "ARENES": "1"}, 33, True), "salle_e": ("galigne", {"QUI": "hydre,dragon", "ROLE": "hote", "ARENES": "1"}, 54, True),
    "ligne_combat": ("ligne", {"PART": "combat", "ROLE": "hote", "SORT": "Tempête"}, 42, True), "ligne_monde": ("ligne", {"PART": "monde", "ROLE": "hote"}, 34, True), "ligne_serpents": ("ligne", {"PART": "serpents", "ROLE": "hote"}, 31, True),
    "ligne_course": ("ligne", {"PART": "course", "ROLE": "hote"}, 32, True), "ligne_grille": ("ligne", {"PART": "grille", "ROLE": "hote"}, 29, True),
}

def autre_ecran():
    """Le créateur joue ou travaille pendant les essais : leurs fenêtres vont sur le deuxième écran (pas le principal), s'il existe."""
    if sys.platform != "win32":
        return []
    import ctypes
    from ctypes import wintypes as w
    l = []
    F = ctypes.WINFUNCTYPE(ctypes.c_int, w.HMONITOR, w.HDC, ctypes.POINTER(w.RECT), w.LPARAM)
    ctypes.windll.user32.EnumDisplayMonitors(None, None, F(lambda m, d, r, p: l.append((r[0].left, r[0].top)) or 1), 0)
    l = [x for x in l if x != (0, 0)]          # l'écran principal est toujours en (0, 0)
    return ["--position", "%d,%d" % (l[0][0] + 60, l[0][1] + 60)] if l else []


def godot():
    g = os.environ.get("GODOT") or shutil.which("godot") or shutil.which("godot4")
    if not g: sys.exit("Godot introuvable : mets son chemin dans la variable GODOT.")
    return g

def lancer(scene, var, options, dossier, limite):
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as d:
        env = {**os.environ, **var, "ONIRIQUE_ESSAI": "1", "XDG_DATA_HOME": d, "APPDATA": d}
        if sys.platform == "darwin": env["HOME"] = d
        c = [godot(), "--path", JEU, *options, "res://tools/essais/%s.tscn" % scene, "--", "--dos=" + dossier]
        try: r = subprocess.run(c, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=limite)
        except subprocess.TimeoutExpired as x: return (x.stdout or b"").decode("utf8", "replace") + "\nTEMPS DÉPASSÉ"
        return r.stdout.decode("utf8", "replace")

def main():
    a = sys.argv[1:]; dos = os.path.join(ICI, "captures"); os.makedirs(dos, exist_ok=True)
    open(os.path.join(dos, ".gdignore"), "a").close()
    if a[:1] == ["--image"]:
        var = dict(x.split("=", 1) for x in a[2:])
        print(lancer(a[1], var, ["--resolution", var.pop("TAILLE", "1280x720"), *([] if "REEL" in var else ["--fixed-fps", "30"])] + os.environ.get("OPTIONS", "").split() + autre_ecran(), dos, 900)); return
    rate = 0
    for n in a or T:
        for k in ([n] if n in T else [x for x in T if x.split("_")[0] == n]):
            s, var, voulu, reel = T[k]; t = time.time()
            o = lancer(s, var, ["--headless"] + ([] if reel else ["--fixed-fps", "60"]), dos, 300)
            ok = len(re.findall(r"^(?:TEST )?OK", o, re.M)); bon = ok == voulu and "SCRIPT ERROR" not in o; rate += not bon
            print("%-11s %s %2d/%-2d %3d s" % (k, "bon " if bon else "RATÉ", ok, voulu, time.time() - t), flush=True)
            if not bon: print("\n".join([l for l in o.splitlines() if re.search(r"RAT|KO|FAUX|ERROR|DÉPASSÉ", l)][:12]))
    sys.exit(1 if rate else 0)

main()
