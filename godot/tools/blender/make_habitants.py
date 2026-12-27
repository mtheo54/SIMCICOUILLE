# Les habitants à qui l'on parle (designs originaux), sur le squelette des héros : ils jouent les mêmes mouvements capturés.
#   blender -b --factory-startup --python make_habitants.py -- <dossier .glb> [<dossier des rendus>]
import os
_ici = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_ici, "make_heros.py"), encoding="utf-8").read().split("VARIANTES = {")[0]
exec(compile(_src, "make_heros.py", "exec"))

HEROS.update({"p_creme": (0.98, 0.93, 0.8), "p_rose": (0.92, 0.45, 0.5), "p_brun": (0.42, 0.26, 0.16), "p_brun_f": (0.27, 0.16, 0.1), "p_gris": (0.62, 0.62, 0.66),
              "p_ardoise": (0.32, 0.36, 0.46), "p_paille": (0.95, 0.8, 0.42), "p_moutarde": (0.86, 0.62, 0.16), "p_marine": (0.14, 0.18, 0.42), "p_mousse": (0.36, 0.5, 0.24),
              "p_foret": (0.16, 0.36, 0.22), "p_rouge": (0.75, 0.16, 0.16), "p_ciel": (0.45, 0.7, 0.9), "p_cuir": (0.55, 0.33, 0.18), "p_noir": (0.1, 0.1, 0.13), "p_prune": (0.45, 0.2, 0.42)})


def sans(noms, os_=None):
    """retire des morceaux du corps de base (cheveux, écharpe…)"""
    for o in list(PARTS):
        if any(o.name == n or o.name.startswith(n + ".") for n in noms):
            PARTS.remove(o)
            ATTACHES.pop(o.name, None)
            bpy.data.objects.remove(o, do_unlink=True)


def col(mat):
    sans(["col"])
    with Os("torse"):
        lp_cone("encolure", (0, 0, 1.25), (0, 0, 1.33), 0.17, mat, n=8, r2=0.14)


def ventre(mat, r=0.23):
    with Os("torse"):
        lp_boule("ventre", (0, -0.05, 1.03), r, mat, sx=1.0, sy=0.95, sz=0.85)


def tablier(mat, y=-0.22, pli=-0.08):
    with Os("torse"):
        lp_bloc("bavette", (0, -0.235, 1.12), (0.24, 0.03, 0.2), mat)
    with Os("hanches"):
        lp_bloc("tablier", (0, y, 0.72), (0.32, 0.03, 0.42), mat, rot=(pli, 0, 0))
        lp_cone("lien", (0, 0, 0.92), (0, 0, 0.95), 0.215, mat, n=8, r2=0.215)


def jupe(mat, bas=0.3, ourlet=None):
    with Os("hanches"):
        lp_cone("jupe", (0, 0, bas), (0, 0, 0.94), 0.33, mat, n=10, r2=0.19)
        if ourlet:
            lp_cone("ourlet", (0, 0, bas), (0, 0, bas + 0.05), 0.335, ourlet, n=10, r2=0.325)


def moustache(mat):
    with Os("tete"):
        for s in (-1, 1):
            lp_cone("moustache", (0, -0.2, 1.425), (s * 0.11, -0.19, 1.4), 0.03, mat, n=5)


def maud():          # la boulangère : ronde, foulard, tablier plein de farine, rouleau à la main
    corps("p_rose", "p_brun", "h_bottes", "h_cheveux")
    sans(["meche", "echarpe", "frange"])
    ventre("p_rose", 0.25)
    col("p_creme")
    jupe("p_prune", 0.34)
    tablier("p_creme", -0.268, -0.235)
    with Os("tete"):
        lp_boule("foulard", (0, 0.045, 1.61), 0.205, "p_rouge", sx=1.05, sy=1.0, sz=0.62, sub=2)
        lp_boule("chignon", (0, 0.21, 1.66), 0.1, "h_cheveux", sub=1)
        lp_bloc("noeud", (0, 0.2, 1.52), (0.16, 0.05, 0.05), "p_rouge")
    with Os("main_d"):
        lp_tube("rouleau", (-0.48, -0.26, 0.79), (-0.48, 0.12, 0.79), 0.045, "p_paille", n=8)
        for y in (-0.33, 0.14):
            lp_tube("poignee", (-0.48, y, 0.79), (-0.48, y + 0.06, 0.79), 0.018, "h_bois", n=5)


def anselme():       # le meunier : vieux, barbe blanche, chapeau de paille, sac de farine sur l'épaule
    corps("p_ciel", "p_brun_f", "h_bottes", "lp_blanc")
    sans(["meche", "echarpe", "frange"])
    ventre("p_ciel", 0.2)
    col("p_ciel")
    with Os("tete"):
        lp_cone("bord", (0, 0.01, 1.6), (0, 0.01, 1.63), 0.36, "p_paille", n=12, r2=0.34)
        lp_cone("calotte", (0, 0.01, 1.62), (0, 0.02, 1.78), 0.19, "p_paille", n=10, r2=0.15)
        lp_cone("ruban", (0, 0.01, 1.63), (0, 0.01, 1.67), 0.195, "p_rouge", n=10, r2=0.19)
        lp_cone("barbe", (0, -0.13, 1.42), (0, -0.18, 1.16), 0.14, "lp_blanc", n=6)
    moustache("lp_blanc")
    with Os("torse"):
        lp_boule("sac", (0.24, 0.16, 1.38), 0.2, "p_creme", sx=0.85, sy=1.5, sz=0.8, sub=2)
        lp_cone("col_sac", (0.24, -0.1, 1.36), (0.24, -0.2, 1.37), 0.06, "p_paille", n=6, r2=0.09)
        for s in (-1, 1):
            lp_bloc("bretelle", (s * 0.1, -0.21, 1.1), (0.04, 0.03, 0.32), "p_cuir")


def isaure():        # la tailleuse de pierre : bras forts, bandeau, tablier de cuir, gros maillet
    corps("p_ardoise", "p_brun", "h_bottes", "h_roux")
    sans(["echarpe", "frange"])
    tablier("p_cuir")
    col("p_ardoise")
    with Os("tete"):
        lp_cone("bandeau", (0, 0, 1.55), (0, 0, 1.61), 0.21, "p_rouge", n=10, r2=0.208)
        lp_boule("tresse", (0.0, 0.2, 1.42), 0.07, "h_roux", sz=2.2, sub=1)
        lp_boule("suie", (0.12, -0.17, 1.41), 0.03, "p_gris", sy=0.3, sub=1)
    for s, c in ((1, "g"), (-1, "d")):
        with Os("bras_" + c):
            lp_boule("biceps", (s * 0.27, 0, 1.14), 0.085, "p_ardoise", sub=1)
        with Os("avbras_" + c):
            lp_cone("gant", (s * 0.41, -0.01, 0.92), (s * 0.45, -0.02, 0.84), 0.06, "p_cuir", n=6, r2=0.065)
    with Os("main_d"):
        lp_tube("manche", (-0.48, -0.03, 0.55), (-0.48, -0.03, 1.02), 0.022, "h_bois", n=5)
        lp_bloc("tete_maillet", (-0.48, -0.03, 1.06), (0.14, 0.3, 0.15), "p_gris")


def odilon():        # le père Odilon : robe de bure, crâne dégarni, corde à la taille, gros registre
    corps("p_brun", "p_brun_f", "p_cuir", "p_gris")
    sans(["meche", "echarpe", "frange", "cheveux"])
    jupe("p_brun", 0.14, "p_brun_f")
    ventre("p_brun", 0.2)
    col("p_brun_f")
    with Os("hanches"):
        lp_cone("corde", (0, 0, 0.91), (0, 0, 0.95), 0.235, "p_paille", n=8, r2=0.235)
        lp_tube("bout", (0.1, -0.23, 0.92), (0.12, -0.27, 0.55), 0.018, "p_paille", n=5)
    with Os("torse"):
        lp_cone("capuche", (0, 0.1, 1.24), (0, 0.17, 1.4), 0.2, "p_brun_f", n=8, r2=0.16)
    with Os("tete"):
        lp_cone("couronne", (0, 0.02, 1.47), (0, 0.02, 1.57), 0.215, "p_gris", n=12, r2=0.2)
        for s in (-1, 1):
            lp_cone("lunette", (s * 0.075, -0.225, 1.5), (s * 0.075, -0.232, 1.5), 0.062, "h_or", n=10, r2=0.062)
            lp_cone("verre", (s * 0.075, -0.231, 1.5), (s * 0.075, -0.236, 1.5), 0.05, "lp_blanc", n=10, r2=0.05)
            lp_boule("pupille2", (s * 0.072, -0.237, 1.5), 0.026, "lp_noir", sy=0.3, sub=1)
    with Os("main_g"):
        lp_bloc("registre", (0.48, -0.06, 0.8), (0.09, 0.22, 0.28), "p_rouge")
        lp_bloc("pages", (0.48, -0.075, 0.8), (0.07, 0.215, 0.26), "p_creme")


def zelie():         # l'astronome : cape de nuit semée d'étoiles, cheveux en bataille, longue-vue
    corps("p_marine", "p_noir", "h_bottes", "p_prune")
    sans(["echarpe"])
    jupe("p_marine", 0.28, "h_or")
    col("h_or")
    with Os("torse"):
        lp_cone("cape", (0, 0.1, 0.5), (0, 0.06, 1.3), 0.36, "p_noir", n=8, r2=0.17)
        lp_boule("broche", (0, -0.2, 1.26), 0.04, "h_or", sub=1)
    with Os("tete"):
        for k in range(9):
            a = k * 0.7
            lp_cone("epi", (math.sin(a) * 0.12, 0.05 + math.cos(a) * 0.1, 1.58), (math.sin(a) * 0.33, 0.06 + math.cos(a) * 0.26, 1.68 + 0.06 * (k % 3)), 0.075, "p_prune", n=4)
        lp_boule("etoile", (0.17, -0.09, 1.66), 0.045, "lp_jaune", sub=1)
        for s in (-1, 1):
            lp_cone("lunette", (s * 0.08, -0.22, 1.5), (s * 0.08, -0.228, 1.5), 0.072, "h_or", n=6, r2=0.072)
            lp_cone("verre", (s * 0.08, -0.227, 1.5), (s * 0.08, -0.232, 1.5), 0.058, "h_verre", n=6, r2=0.058)
            lp_boule("pupille2", (s * 0.076, -0.234, 1.5), 0.028, "lp_noir", sy=0.3, sub=1)
    with Os("main_d"):
        lp_cone("longue_vue", (-0.48, 0.1, 0.8), (-0.48, -0.2, 0.8), 0.035, "h_or", n=8, r2=0.05)
        lp_cone("longue_vue2", (-0.48, -0.2, 0.8), (-0.48, -0.42, 0.8), 0.052, "p_marine", n=8, r2=0.065)


def berthe():        # la capitaine de la garde : casque, cuirasse, tabard, lance
    corps("p_rouge", "p_ardoise", "h_metal_f", "h_cheveux")
    sans(["meche", "frange", "echarpe"])
    with Os("tete"):
        lp_boule("casque", (0, 0.02, 1.57), 0.225, "h_metal", sx=1.03, sy=1.03, sz=0.72, sub=2)
        lp_cone("bord", (0, 0.01, 1.545), (0, 0.01, 1.57), 0.29, "h_metal", n=12, r2=0.25)
        lp_cone("plumet", (0, 0.05, 1.7), (0, 0.22, 1.98), 0.05, "p_rouge", n=5, r2=0.02)
    with Os("torse"):
        lp_cone("cuirasse", (0, 0, 0.98), (0, 0, 1.24), 0.215, "h_metal", n=8, r2=0.25)
        lp_bloc("blason", (0, -0.245, 1.12), (0.14, 0.03, 0.16), "h_or")
    with Os("hanches"):
        lp_bloc("tabard", (0, -0.21, 0.72), (0.24, 0.03, 0.4), "p_rouge")
        lp_bloc("tabard2", (0, 0.2, 0.72), (0.24, 0.03, 0.4), "p_rouge")
    for s, c in ((1, "g"), (-1, "d")):
        with Os("bras_" + c):
            lp_boule("spaliere", (s * 0.22, 0, 1.24), 0.11, "h_metal", sz=0.8, sub=1)
    with Os("main_d"):
        lp_tube("hampe", (-0.48, -0.03, 0.1), (-0.48, -0.03, 2.0), 0.022, "h_bois", n=5)
        lp_cone("fer", (-0.48, -0.03, 1.98), (-0.48, -0.03, 2.28), 0.065, "h_metal", n=4)


def pip():           # le gamin : casquette trop grande, culottes courtes, lance-pierre dans la poche
    corps("p_moutarde", "p_marine", "p_cuir", "h_roux")
    sans(["echarpe"])
    with Os("tete"):
        lp_boule("casquette", (0, 0.03, 1.6), 0.225, "p_mousse", sx=1.06, sy=1.06, sz=0.55, sub=2)
        lp_bloc("visiere", (0, -0.23, 1.585), (0.24, 0.16, 0.025), "p_mousse", rot=(0.12, 0, 0))
        for s in (-1, 1):
            for k in range(3):
                lp_boule("tache", (s * (0.1 + k * 0.02), -0.187 + k * 0.012, 1.44 + (k % 2) * 0.02), 0.009, "h_roux", sub=1)
    with Os("hanches"):
        lp_bloc("poche", (0.19, 0.02, 0.82), (0.05, 0.12, 0.13), "p_marine")
        lp_tube("fronde", (0.21, 0.02, 0.86), (0.21, 0.02, 0.98), 0.014, "h_bois", n=4)


def colin():         # le coursier : écharpe au vent, besace, chapeau à plume
    corps("p_foret", "p_brun", "h_bottes", "p_paille")
    sans(["frange"])
    with Os("tete"):
        lp_cone("bord", (0, 0.01, 1.61), (0, 0.01, 1.64), 0.28, "p_foret", n=10, r2=0.27)
        lp_cone("calotte", (0, 0.01, 1.63), (0, 0.05, 1.79), 0.185, "p_foret", n=8, r2=0.1)
        lp_cone("plume", (0.15, 0.05, 1.66), (0.26, 0.28, 1.94), 0.03, "p_rouge", n=4, r2=0.01)
    with Os("torse"):
        lp_bloc("sangle", (0, -0.22, 1.12), (0.06, 0.03, 0.42), "p_cuir", rot=(0, 0.75, 0))
    with Os("hanches"):
        lp_bloc("besace", (0.24, 0.04, 0.78), (0.12, 0.26, 0.24), "p_cuir")
        lp_bloc("rabat", (0.305, 0.04, 0.84), (0.02, 0.26, 0.13), "p_brun")
        lp_bloc("lettre", (0.24, 0.02, 0.93), (0.02, 0.16, 0.1), "p_creme", rot=(0.2, 0, 0))


def ysolde():        # l'herboriste : capuche verte, panier plein, cheveux blancs
    corps("p_mousse", "p_brun", "h_bottes", "lp_blanc")
    sans(["echarpe", "meche"])
    jupe("p_foret", 0.22, "p_mousse")
    col("p_foret")
    with Os("torse"):
        lp_cone("cape", (0, 0.07, 0.62), (0, 0.03, 1.31), 0.32, "p_foret", n=8, r2=0.18)
    with Os("tete"):
        lp_boule("capuche", (0, 0.07, 1.53), 0.25, "p_foret", sx=1.02, sy=0.95, sz=1.05, sub=2)
        lp_cone("pointe", (0, 0.16, 1.7), (0, 0.38, 1.66), 0.13, "p_foret", n=6)
        for s in (-1, 1):
            lp_boule("natte", (s * 0.17, -0.12, 1.33), 0.05, "lp_blanc", sz=2.4, sub=1)
        lp_boule("fleur", (0.17, -0.13, 1.63), 0.045, "p_rose", sub=1)
    with Os("main_g"):
        lp_cone("panier", (0.49, -0.04, 0.5), (0.49, -0.04, 0.66), 0.12, "p_paille", n=8, r2=0.16)
        lp_tube("anse", (0.49, -0.18, 0.64), (0.49, -0.04, 0.8), 0.014, "h_bois", n=4)
        lp_tube("anse2", (0.49, 0.1, 0.64), (0.49, -0.04, 0.8), 0.014, "h_bois", n=4)
        for k, c in enumerate(("p_rose", "p_mousse", "lp_jaune", "p_prune")):
            lp_boule("herbe", (0.49 + 0.07 * math.sin(k * 1.6), -0.04 + 0.07 * math.cos(k * 1.6), 0.68), 0.05, c, sub=1)


def passante():      # une villageoise sans histoire
    corps("p_moutarde", "p_brun", "h_bottes", "p_brun_f")
    sans(["echarpe", "meche"])
    jupe("p_prune", 0.26)
    col("p_creme")
    with Os("tete"):
        lp_boule("chignon", (0, 0.14, 1.7), 0.1, "p_brun_f", sub=1)


def passant():       # un villageois sans histoire
    corps("p_creme", "p_ardoise", "p_cuir", "h_cheveux")
    sans(["echarpe"])
    col("p_brun")
    moustache("h_cheveux")
    with Os("torse"):
        lp_bloc("gilet_g", (0.12, -0.2, 1.1), (0.12, 0.06, 0.3), "p_brun")
        lp_bloc("gilet_d", (-0.12, -0.2, 1.1), (0.12, 0.06, 0.3), "p_brun")


def chapeau(bord, ruban=None, large=0.33):
    with Os("tete"):
        lp_cone("bord", (0, 0.01, 1.6), (0, 0.01, 1.63), large, bord, n=12, r2=large - 0.02)
        lp_cone("calotte", (0, 0.01, 1.62), (0, 0.02, 1.77), 0.19, bord, n=10, r2=0.15)
        if ruban:
            lp_cone("ruban", (0, 0.01, 1.63), (0, 0.01, 1.67), 0.195, ruban, n=10, r2=0.19)


def cuissardes():    # bottes de pêche, jusqu'à mi-cuisse
    for s, c in ((1, "g"), (-1, "d")):
        with Os("cuisse_" + c):
            lp_cone("revers", (s * 0.105, 0, 0.6), (s * 0.108, 0, 0.5), 0.1, "p_mousse", n=6, r2=0.085)
        with Os("jambe_" + c):
            lp_cone("botte", (s * 0.11, 0, 0.47), (s * 0.11, 0.01, 0.1), 0.082, "p_mousse", n=6, r2=0.078)


def pecheur():       # au bord de l'eau : chapeau mou piqué de mouches, gilet à poches, cuissardes
    corps("p_ardoise", "p_brun_f", "p_mousse", "p_gris")
    sans(["meche", "echarpe", "frange"])
    col("p_ardoise")
    cuissardes()
    chapeau("p_mousse", "p_brun_f", 0.3)
    with Os("tete"):
        lp_cone("barbe", (0, -0.13, 1.42), (0, -0.17, 1.24), 0.13, "p_gris", n=6)
        for k, m in enumerate(("p_rouge", "lp_jaune", "p_ciel")):
            lp_cone("mouche", (-0.12 + k * 0.1, -0.17, 1.66), (-0.13 + k * 0.1, -0.21, 1.72), 0.018, m, n=3)
    with Os("torse"):
        for s in (-1, 1):
            lp_bloc("gilet", (s * 0.125, -0.195, 1.1), (0.13, 0.07, 0.32), "p_paille")
            lp_bloc("poche", (s * 0.13, -0.235, 1.02), (0.09, 0.03, 0.09), "p_moutarde")
            lp_bloc("poche_h", (s * 0.13, -0.235, 1.17), (0.08, 0.03, 0.07), "p_moutarde")


def pecheuse():      # foulard noué, grosse vareuse, cuissardes
    corps("p_ciel", "p_marine", "p_mousse", "h_roux")
    sans(["meche", "echarpe", "frange"])
    col("p_marine")
    cuissardes()
    with Os("torse"):
        lp_cone("vareuse", (0, 0, 0.9), (0, 0, 1.2), 0.245, "p_ciel", n=8, r2=0.235)
        for k in range(3):
            lp_cone("raie", (0, 0, 0.96 + k * 0.09), (0, 0, 0.985 + k * 0.09), 0.247, "p_creme", n=8, r2=0.245)
    with Os("tete"):
        lp_boule("foulard", (0, 0.03, 1.58), 0.215, "p_rouge", sx=1.07, sy=1.05, sz=0.62, sub=1)
        lp_cone("noeud", (0, 0.2, 1.48), (0, 0.32, 1.36), 0.06, "p_rouge", n=4)
        lp_boule("tresse", (0.14, 0.12, 1.33), 0.055, "h_roux", sz=2.4, sub=1)


def paysan():        # salopette, chapeau de paille, foulard au cou
    corps("p_creme", "p_marine", "p_cuir", "p_brun_f")
    sans(["echarpe", "frange"])
    col("p_rouge")
    chapeau("p_paille", "p_brun", 0.36)
    moustache("p_brun_f")
    with Os("torse"):
        lp_bloc("bavette", (0, -0.21, 1.06), (0.26, 0.06, 0.24), "p_marine")
        for s in (-1, 1):
            lp_bloc("bretelle", (s * 0.11, -0.19, 1.22), (0.05, 0.06, 0.14), "p_marine")


def paysanne():      # jupe retroussée, chapeau de paille, tablier vert
    corps("p_rose", "p_brun", "h_bottes", "p_paille")
    sans(["echarpe", "meche"])
    jupe("p_mousse", 0.4, "p_foret")
    tablier("p_creme", -0.255, -0.2)
    col("p_creme")
    chapeau("p_paille", "p_rose", 0.37)
    with Os("tete"):
        for s in (-1, 1):
            lp_boule("natte", (s * 0.17, 0.03, 1.32), 0.05, "p_paille", sz=2.2, sub=1)


def marchande():     # châle, robe prune, panier au bras
    corps("p_prune", "p_brun", "p_cuir", "p_noir")
    sans(["echarpe", "meche"])
    jupe("p_prune", 0.24, "p_moutarde")
    col("p_moutarde")
    with Os("torse"):
        lp_cone("chale", (0, 0, 1.08), (0, 0, 1.29), 0.29, "p_moutarde", n=8, r2=0.15)
    with Os("tete"):
        lp_boule("chignon", (0, 0.17, 1.62), 0.1, "p_noir", sub=1)
        for s in (-1, 1):
            lp_boule("boucle", (s * 0.21, -0.02, 1.4), 0.022, "h_or", sub=1)


def vieil():         # voûté de rien du tout, gilet gris, béret, canne dans l'autre main
    corps("p_gris", "p_ardoise", "p_cuir", "lp_blanc")
    sans(["echarpe", "meche", "frange"])
    col("p_ardoise")
    ventre("p_gris", 0.2)
    moustache("lp_blanc")
    with Os("tete"):
        lp_boule("beret", (0.03, 0.02, 1.62), 0.23, "p_noir", sz=0.32, sub=1)
        lp_cone("tige", (0.03, 0.02, 1.68), (0.03, 0.02, 1.73), 0.015, "p_noir", n=4)


def fillette():      # deux couettes, robe jaune
    corps("lp_jaune", "p_creme", "p_rouge", "h_cheveux")
    sans(["echarpe", "meche"])
    jupe("lp_jaune", 0.42, "p_creme")
    col("p_creme")
    with Os("tete"):
        for s in (-1, 1):
            lp_boule("couette", (s * 0.25, 0.04, 1.5), 0.085, "h_cheveux", sz=1.5, sub=1)
            lp_boule("ruban", (s * 0.2, 0.03, 1.57), 0.035, "p_rouge", sub=1)


def gerard():        # doudoune noire matelassée, un peu dégarni, barbe grise courte propre — même style que les habitants
    corps("p_noir", "p_ardoise", "p_noir", "p_gris")
    sans(["echarpe", "meche", "frange", "cheveux"])
    col("p_noir")
    ventre("p_noir", 0.22)
    moustache("p_gris")
    with Os("torse"):
        for z, r in ((0.98, 0.22), (1.09, 0.235), (1.20, 0.22)):
            lp_boule("doudoune", (0, -0.01, z), r, "p_noir", sx=1.10, sy=0.86, sz=0.40, sub=1)
        lp_bloc("zip_g", (0, -0.215, 1.09), (0.02, 0.02, 0.28), "h_metal")
    with Os("tete"):
        lp_boule("cheveux_cotes", (0, 0.06, 1.53), 0.19, "p_gris", sx=1.06, sy=0.78, sz=0.52, sub=1)
        lp_boule("barbe_g", (0, -0.145, 1.35), 0.105, "p_gris", sx=1.15, sy=0.65, sz=0.75, sub=1)


def employe_fkc():   # uniforme rouge FKC, tablier fin crème, nœud papillon, casquette rouge à visière
    corps("p_rouge", "p_noir", "p_noir", "h_cheveux")
    sans(["echarpe", "meche"])
    col("p_creme")
    with Os("hanches"):
        lp_bloc("tablier_bas", (0, -0.195, 0.72), (0.30, 0.024, 0.40), "p_creme", rot=(-0.06, 0, 0))
        lp_cone("lien_fkc", (0, 0, 0.92), (0, 0, 0.95), 0.205, "p_creme", n=8, r2=0.205)
    with Os("torse"):
        lp_bloc("noeud_fkc", (0, -0.21, 1.25), (0.085, 0.025, 0.04), "p_noir")
        lp_bloc("badge_fkc", (0.10, -0.215, 1.15), (0.06, 0.02, 0.032), "h_or")
    with Os("tete"):
        lp_cone("casq_fkc", (0, 0.01, 1.58), (0, 0.01, 1.69), 0.215, "p_rouge", n=10, r2=0.185)
        lp_bloc("vis_fkc", (0, -0.20, 1.59), (0.26, 0.16, 0.022), "p_creme", rot=(0.16, 0, 0), effile=0.76)


VARIANTES = {f.__name__: f for f in (maud, anselme, isaure, odilon, zelie, berthe, pip, colin, ysolde, passante, passant, pecheur, pecheuse, paysan, paysanne, marchande, vieil, fillette, gerard, employe_fkc)}
SEUL_H = os.environ.get("SEUL", "")
if SEUL_H:
    VARIANTES = {k: f for k, f in VARIANTES.items() if k in SEUL_H.split(",")}
exec(compile("os.makedirs(OUT, exist_ok=True)" + open(os.path.join(_ici, "make_heros.py"), encoding="utf-8").read().split("os.makedirs(OUT, exist_ok=True)")[1], "make_heros.py", "exec"))
