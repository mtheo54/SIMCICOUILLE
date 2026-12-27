# Héros jouable (designs originaux), low poly dessin animé, AVEC SQUELETTE, dans Blender, sans interface :
#   blender -b --factory-startup --python make_heros.py -- <dossier .glb> [<dossier des rendus>]
#
# Un squelette (armature) de 16 os : hanches, torse, tete, echarpe, bras/avbras/main gauche et droite,
# cuisse/jambe/pied gauche et droite. Chaque morceau du corps est attaché à un seul os (peau « rigide » :
# poids 1), ce qui garde les facettes nettes du style low poly et rend l'animation très simple : on tourne
# les os, dans Blender (actions) comme dans Godot (par code, scripts/monde/heros.gd).
# Repère Blender : Z vers le haut, face vers −Y ; gauche du personnage = +X.
# Une tenue par classe, plus l'aventurier (passants, rivaux). Les armes n'y sont pas : scripts/monde/modele_arme.gd les accroche à la main.

import bpy, bmesh, sys, os, math, random
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from lowpoly_base import *
from lowpoly_base import _fin

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = ARGS[0]
RENDUS = ARGS[1] if len(ARGS) > 1 else ""

HEROS = {"h_peau": (0.98, 0.76, 0.6), "h_cheveux": (0.45, 0.24, 0.12), "h_roux": (0.95, 0.42, 0.12), "h_tunique": (0.3, 0.62, 0.3),
         "h_pantalon": (0.4, 0.3, 0.22), "h_bottes": (0.3, 0.18, 0.1), "h_echarpe": (0.9, 0.2, 0.18), "h_violet": (0.45, 0.25, 0.8),
         "h_violet_f": (0.28, 0.14, 0.55), "h_or": (1.0, 0.78, 0.2), "h_bois": (0.5, 0.32, 0.16), "h_turquoise": (0.15, 0.78, 0.7),
         "h_short": (0.15, 0.2, 0.35), "h_basket": (0.97, 0.97, 0.97), "h_blouse": (0.94, 0.95, 0.97), "h_metal": (0.55, 0.58, 0.62),
         "h_metal_f": (0.25, 0.27, 0.3), "h_verre": (0.4, 0.8, 1.0), "h_ceinture": (0.25, 0.15, 0.08), "h_bleu": (0.2, 0.4, 0.85),
         "h_rouge": (0.72, 0.13, 0.12), "h_marine": (0.1, 0.16, 0.38), "h_marine_f": (0.06, 0.09, 0.2), "h_orange": (0.95, 0.48, 0.1), "h_casque": (1.0, 0.78, 0.08),
         "h_cuir": (0.42, 0.25, 0.13), "h_cuir_f": (0.24, 0.14, 0.08), "h_foret": (0.2, 0.36, 0.18), "h_foret_f": (0.13, 0.23, 0.12), "h_vert": (0.25, 0.75, 0.45),
         "h_noir": (0.07, 0.07, 0.09), "h_gris": (0.3, 0.31, 0.36), "h_rose": (0.95, 0.4, 0.7), "h_paille": (0.86, 0.7, 0.4), "h_encre": (0.09, 0.1, 0.2), "h_carmin": (0.62, 0.06, 0.1)}


def mats_heros():
    mats_lp()
    for k, c in HEROS.items():
        m = bpy.data.materials.new(k)
        m.use_nodes = True
        b = m.node_tree.nodes.get("Principled BSDF")
        b.inputs["Base Color"].default_value = (*c, 1)
        b.inputs["Roughness"].default_value = 0.8
        M[k] = m


# os : nom -> (tête, queue, parent)
OS = {
    "hanches": ((0, 0, 0.82), (0, 0, 0.98), None),
    "torse": ((0, 0, 0.98), (0, 0, 1.28), "hanches"),
    "tete": ((0, 0, 1.3), (0, 0, 1.62), "torse"),
    "echarpe": ((0, 0.1, 1.27), (0, 0.36, 1.12), "torse"),
}
for s, c in ((1, "g"), (-1, "d")):
    OS["bras_" + c] = ((s * 0.19, 0, 1.24), (s * 0.36, 0, 1.02), "torse")
    OS["avbras_" + c] = ((s * 0.36, 0, 1.02), (s * 0.45, -0.02, 0.82), "bras_" + c)
    OS["main_" + c] = ((s * 0.45, -0.02, 0.82), (s * 0.48, -0.03, 0.72), "avbras_" + c)
    OS["cuisse_" + c] = ((s * 0.1, 0, 0.82), (s * 0.11, 0, 0.47), "hanches")
    OS["jambe_" + c] = ((s * 0.11, 0, 0.47), (s * 0.11, 0.01, 0.11), "cuisse_" + c)
    OS["pied_" + c] = ((s * 0.11, 0.01, 0.11), (s * 0.11, -0.14, 0.04), "jambe_" + c)

ATTACHES = {}       # objet -> os


class Os:
    """tout ce qui est créé dans le bloc est attaché (poids 1) à cet os"""
    def __init__(self, nom):
        self.nom = nom

    def __enter__(self):
        self.debut = len(PARTS)

    def __exit__(self, *a):
        for o in PARTS[self.debut:]:
            ATTACHES[o.name] = self.nom


def squelette(supplement=None):
    bpy.ops.object.armature_add(enter_editmode=True, location=(0, 0, 0))
    arm = bpy.context.object
    arm.name = "squelette"
    arm.data.name = "squelette"
    eb = arm.data.edit_bones
    for b in list(eb):
        eb.remove(b)
    os_du_modele = {**OS, **(supplement or {})}
    for nom, (t, q, p) in os_du_modele.items():
        b = eb.new(nom)
        b.head = t
        b.tail = q
        b.roll = 0.0
    for nom, (t, q, p) in os_du_modele.items():
        if p:
            eb[nom].parent = eb[p]
            eb[nom].use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm


def corps(tunique, pantalon, bottes, cheveux):
    with Os("hanches"):
        lp_boule("bassin", (0, 0, 0.86), 0.17, pantalon, sx=1.15, sy=0.85, sz=0.7)
        lp_cone("ceinture", (0, 0, 0.9), (0, 0, 0.96), 0.2, "h_ceinture", n=8, r2=0.2)
        lp_bloc("boucle", (0, -0.19, 0.93), (0.08, 0.03, 0.06), "h_or")
    with Os("torse"):
        lp_cone("torse", (0, 0, 0.94), (0, 0, 1.28), 0.19, tunique, n=8, r2=0.23)
        lp_boule("epaules", (0, 0, 1.22), 0.22, tunique, sx=1.2, sy=0.75, sz=0.45)
        lp_cone("col", (0, 0, 1.25), (0, 0, 1.33), 0.17, "h_echarpe", n=8, r2=0.14)
    with Os("echarpe"):
        lp_bloc("echarpe", (0.02, 0.22, 1.2), (0.12, 0.3, 0.035), "h_echarpe", rot=(0.45, 0, 0.05))
        lp_bloc("frange", (0.03, 0.37, 1.13), (0.12, 0.05, 0.02), "h_or", rot=(0.45, 0, 0.05))
    with Os("tete"):
        lp_boule("tete", (0, -0.01, 1.47), 0.2, "h_peau", sx=1.05, sy=0.95, sz=1.0, sub=2)
        for s in (-1, 1):
            lp_boule("oeil", (s * 0.075, -0.175, 1.5), 0.056, "lp_blanc", sy=0.45, sub=1)
            lp_boule("pupille", (s * 0.072, -0.2, 1.5), 0.033, "lp_noir", sy=0.4, sub=1)
            lp_boule("reflet", (s * 0.062, -0.215, 1.515), 0.011, "lp_blanc", sub=1)
            lp_bloc("sourcil", (s * 0.08, -0.18, 1.57), (0.07, 0.02, 0.018), cheveux, rot=(0, -s * 0.15, 0))
            lp_boule("oreille", (s * 0.205, 0, 1.47), 0.05, "h_peau", sx=0.5, sub=1)
            lp_boule("joue", (s * 0.11, -0.16, 1.43), 0.03, "lp_rose", sy=0.3, sub=1)
        lp_boule("nez", (0, -0.2, 1.46), 0.025, "h_peau", sub=1)
        lp_bloc("bouche", (0, -0.185, 1.395), (0.06, 0.02, 0.015), "lp_noir")
        lp_boule("cheveux", (0, 0.02, 1.58), 0.2, cheveux, sx=1.08, sy=1.02, sz=0.6, sub=1)
        for k in range(6):
            a = k * 0.55 - 1.4
            lp_cone("meche", (math.sin(a) * 0.12, -0.05 + math.cos(a) * 0.08, 1.6), (math.sin(a) * 0.2, -0.1 + math.cos(a) * 0.12, 1.75 - abs(a) * 0.05),
                    0.06, cheveux, n=4)
        lp_boule("frange", (0.03, -0.14, 1.58), 0.09, cheveux, sx=1.4, sy=0.6, sz=0.5, sub=1)
    for s, c in ((1, "g"), (-1, "d")):
        with Os("bras_" + c):
            lp_cone("bras", (s * 0.19, 0, 1.24), (s * 0.36, 0, 1.02), 0.068, tunique, n=6, r2=0.055)
        with Os("avbras_" + c):
            lp_cone("avbras", (s * 0.36, 0, 1.02), (s * 0.45, -0.02, 0.84), 0.052, "h_peau", n=6, r2=0.045)
        with Os("main_" + c):
            lp_boule("main", (s * 0.47, -0.025, 0.79), 0.062, "h_peau", sub=1)
            lp_boule("pouce", (s * 0.44, -0.07, 0.81), 0.025, "h_peau", sub=1)
        with Os("cuisse_" + c):
            lp_cone("cuisse", (s * 0.1, 0, 0.84), (s * 0.11, 0, 0.47), 0.085, pantalon, n=6, r2=0.07)
        with Os("jambe_" + c):
            lp_cone("jambe", (s * 0.11, 0, 0.47), (s * 0.11, 0.01, 0.13), 0.068, pantalon, n=6, r2=0.06)
            lp_cone("tige", (s * 0.11, 0.01, 0.3), (s * 0.11, 0.01, 0.1), 0.075, bottes, n=6, r2=0.07)
        with Os("pied_" + c):
            lp_bloc("pied", (s * 0.11, -0.05, 0.05), (0.13, 0.27, 0.1), bottes, effile=0.85)


def aventurier():
    corps("h_tunique", "h_pantalon", "h_bottes", "h_cheveux")
    with Os("hanches"):
        lp_bloc("bourse", (0.18, -0.08, 0.86), (0.08, 0.06, 0.1), "h_bois")


def magicien():
    corps("h_violet", "h_violet_f", "h_bottes", "lp_blanc")
    with Os("hanches"):
        lp_cone("robe", (0, 0, 0.5), (0, 0, 0.94), 0.27, "h_violet", n=8, r2=0.19)
        lp_cone("ourlet", (0, 0, 0.5), (0, 0, 0.55), 0.275, "h_or", n=8, r2=0.27)
    with Os("tete"):
        lp_cone("bord", (0, 0.01, 1.6), (0, 0.01, 1.63), 0.34, "h_violet_f", n=10, r2=0.33)
        lp_cone("chapeau", (0, 0.01, 1.62), (0.1, 0.16, 2.08), 0.2, "h_violet", n=8)
        lp_cone("ruban", (0, 0.01, 1.63), (0, 0.02, 1.69), 0.195, "h_or", n=8, r2=0.18)
        lp_boule("etoile", (0.07, -0.16, 1.78), 0.035, "lp_jaune", sub=1)
        lp_cone("barbe", (0, -0.15, 1.4), (0, -0.2, 1.18), 0.11, "lp_blanc", n=5)


def athlete():
    corps("h_turquoise", "h_short", "h_basket", "h_roux")
    with Os("tete"):
        lp_cone("bandeau", (0, -0.005, 1.53), (0, -0.005, 1.58), 0.207, "lp_rouge", n=10, r2=0.205)
        lp_bloc("noeud", (0, 0.2, 1.555), (0.05, 0.12, 0.03), "lp_rouge", rot=(0.6, 0, 0))
    with Os("torse"):
        lp_bloc("dossard", (0, -0.215, 1.1), (0.14, 0.02, 0.12), "lp_blanc")
        lp_bloc("numero", (0, -0.225, 1.1), (0.06, 0.015, 0.08), "lp_noir")
    for s, c in ((1, "g"), (-1, "d")):
        with Os("avbras_" + c):
            lp_cone("poignet", (s * 0.435, -0.018, 0.87), (s * 0.445, -0.02, 0.84), 0.055, "lp_rouge", n=6, r2=0.052)
        with Os("pied_" + c):
            lp_bloc("semelle", (s * 0.11, -0.05, 0.015), (0.14, 0.29, 0.03), "lp_rouge")


def scientifique():
    corps("h_blouse", "h_short", "h_bottes", "lp_noir")
    with Os("hanches"):
        for s in (-1, 1):
            lp_bloc("pan", (s * 0.12, 0.03, 0.66), (0.17, 0.3, 0.42), "h_blouse", rot=(0.08, 0, s * 0.08))
    with Os("tete"):
        for s in (-1, 1):
            lp_cone("lunette", (s * 0.075, -0.17, 1.6), (s * 0.075, -0.22, 1.6), 0.05, "h_metal_f", n=8, r2=0.05)
            lp_cone("verre", (s * 0.075, -0.221, 1.6), (s * 0.075, -0.225, 1.6), 0.038, "h_verre", n=8, r2=0.038)
        lp_cone("sangle", (0, 0, 1.585), (0, 0, 1.615), 0.205, "h_metal_f", n=10, r2=0.205)
    with Os("torse"):
        lp_bloc("poche", (0.1, -0.215, 1.12), (0.08, 0.02, 0.07), "h_bleu")
        # réacteur dorsal : deux réservoirs, tuyères, mini-mitrailleuses
        lp_bloc("harnais", (0, 0.2, 1.12), (0.3, 0.08, 0.3), "h_metal_f")
        for s in (-1, 1):
            lp_cone("reservoir", (s * 0.1, 0.28, 0.92), (s * 0.1, 0.28, 1.32), 0.085, "h_metal", n=8, r2=0.085)
            lp_boule("dome", (s * 0.1, 0.28, 1.32), 0.085, "lp_rouge", sz=0.6, sub=1)
            lp_cone("tuyere", (s * 0.1, 0.28, 0.92), (s * 0.1, 0.28, 0.82), 0.05, "h_metal_f", n=8, r2=0.075)
            lp_tube("canon", (s * 0.24, 0.24, 1.05), (s * 0.24, 0.24, 0.72), 0.035, "h_metal_f", n=6)
            lp_cone("bouche", (s * 0.24, 0.24, 0.72), (s * 0.24, 0.24, 0.68), 0.045, "h_metal", n=6, r2=0.045)
            lp_bloc("support", (s * 0.18, 0.24, 1.02), (0.12, 0.05, 0.05), "h_metal_f")


def epaulieres(mat, r=0.12, bord=None):
    for s, c in ((1, "g"), (-1, "d")):
        with Os("bras_" + c):
            lp_boule("epauliere", (s * 0.235, 0, 1.235), r, mat, sx=1.1, sy=1.05, sz=0.75, sub=1)
            if bord:
                lp_cone("bord_ep", (s * 0.25, 0, 1.19), (s * 0.262, 0, 1.17), r * 1.05, bord, n=8, r2=r * 1.05)


def gants(mat):
    for s, c in ((1, "g"), (-1, "d")):
        with Os("avbras_" + c):
            lp_cone("gant", (s * 0.41, -0.01, 0.92), (s * 0.45, -0.02, 0.83), 0.058, mat, n=6, r2=0.062)


def pans(mat, bas=0.52, large=0.17):
    with Os("hanches"):
        for s in (-1, 1):
            lp_bloc("pan", (s * 0.12, 0.05, (0.88 + bas) / 2), (large, 0.26, 0.88 - bas), mat, rot=(0.08, 0, s * 0.08))


def combattant():
    corps("h_rouge", "h_gris", "h_cuir_f", "h_cheveux")
    with Os("torse"):
        lp_cone("plastron", (0, -0.01, 1.0), (0, -0.01, 1.27), 0.2, "h_metal", n=8, r2=0.245)
        lp_bloc("arete", (0, -0.235, 1.14), (0.05, 0.03, 0.22), "h_or")
    epaulieres("h_metal", 0.135, "h_or")
    gants("h_metal_f")
    pans("h_rouge", 0.6)
    with Os("tete"):
        lp_cone("cercle", (0, 0, 1.55), (0, 0, 1.6), 0.212, "h_metal", n=10, r2=0.21)
        lp_bloc("pointe", (0, -0.21, 1.6), (0.05, 0.02, 0.09), "h_or")
    for s, c in ((1, "g"), (-1, "d")):
        with Os("jambe_" + c):
            lp_boule("genou", (s * 0.11, -0.05, 0.45), 0.065, "h_metal", sub=1)


def policier():
    corps("h_marine", "h_marine_f", "h_noir", "lp_noir")
    with Os("tete"):
        lp_cone("casquette", (0, 0.01, 1.6), (0, 0.01, 1.7), 0.205, "h_marine", n=10, r2=0.25)
        lp_cone("bandeau", (0, 0.01, 1.585), (0, 0.01, 1.625), 0.212, "h_noir", n=10, r2=0.212)
        lp_bloc("visiere", (0, -0.23, 1.595), (0.26, 0.13, 0.02), "h_noir", rot=(0.25, 0, 0))
        lp_boule("insigne_t", (0, -0.235, 1.66), 0.035, "h_or", sy=0.4, sub=1)
    with Os("torse"):
        lp_bloc("gilet", (0, -0.015, 1.1), (0.4, 0.37, 0.24), "h_noir", effile=1.05)
        lp_boule("insigne", (0.09, -0.215, 1.14), 0.035, "h_or", sy=0.4, sub=1)
        lp_bloc("radio", (-0.13, -0.21, 1.16), (0.06, 0.04, 0.09), "h_gris")
    epaulieres("h_marine_f", 0.1)
    gants("h_noir")


def medecin():
    corps("lp_blanc", "h_vert", "lp_blanc", "h_cheveux")
    pans("lp_blanc", 0.48)
    with Os("torse"):
        lp_bloc("croix_v", (0.1, -0.215, 1.13), (0.035, 0.02, 0.1), "lp_rouge")
        lp_bloc("croix_h", (0.1, -0.215, 1.13), (0.1, 0.022, 0.035), "lp_rouge")
        lp_bloc("sacoche", (-0.24, 0.06, 0.98), (0.1, 0.2, 0.16), "h_vert")
        lp_tube("steth_g", (0.09, -0.17, 1.28), (0.03, -0.235, 1.06), 0.012, "h_metal_f", n=5)
        lp_tube("steth_d", (-0.09, -0.17, 1.28), (0.03, -0.235, 1.06), 0.012, "h_metal_f", n=5)
        lp_boule("pavillon", (0.03, -0.24, 1.04), 0.028, "h_metal", sub=1)
    with Os("tete"):
        lp_cone("bandeau", (0, 0, 1.56), (0, 0, 1.6), 0.21, "h_vert", n=10, r2=0.208)
        lp_cone("miroir", (0, -0.2, 1.63), (0, -0.23, 1.63), 0.05, "h_metal", n=8, r2=0.05)
    gants("h_vert")


def ingenieur():
    corps("h_orange", "h_marine", "h_cuir_f", "h_roux")
    with Os("torse"):
        lp_bloc("salopette", (0, -0.2, 1.08), (0.24, 0.05, 0.22), "h_marine")
        for s in (-1, 1):
            lp_bloc("bretelle", (s * 0.1, -0.2, 1.22), (0.04, 0.05, 0.12), "h_marine")
            lp_boule("bouton", (s * 0.1, -0.235, 1.17), 0.018, "h_or", sub=1)
        lp_bloc("sac", (0, 0.24, 1.1), (0.3, 0.14, 0.3), "h_cuir")
        lp_cone("engrenage", (0, 0.31, 1.12), (0, 0.33, 1.12), 0.1, "h_metal", n=8, r2=0.1)
        lp_tube("antenne", (0.12, 0.26, 1.24), (0.16, 0.3, 1.62), 0.01, "h_metal_f", n=4)
        lp_boule("antenne_b", (0.16, 0.3, 1.63), 0.026, "lp_rubis", sub=1)
    with Os("tete"):
        for s in (-1, 1):
            lp_cone("lunette", (s * 0.08, -0.165, 1.62), (s * 0.08, -0.215, 1.62), 0.058, "h_cuir_f", n=8, r2=0.058)
            lp_cone("verre", (s * 0.08, -0.216, 1.62), (s * 0.08, -0.22, 1.62), 0.044, "h_casque", n=8, r2=0.044)
        lp_cone("sangle", (0, 0, 1.6), (0, 0, 1.64), 0.205, "h_cuir_f", n=10, r2=0.2)
    gants("h_cuir")
    with Os("hanches"):
        for k, m in ((-0.17, "h_cuir"), (0.17, "h_cuir")):
            lp_bloc("poche_outil", (k, -0.1, 0.87), (0.09, 0.08, 0.13), m)


def batisseur():
    corps("h_paille", "h_cuir", "h_cuir_f", "h_cheveux")
    with Os("torse"):
        lp_cone("gilet", (0, 0, 0.98), (0, 0, 1.26), 0.203, "h_orange", n=8, r2=0.24)
        lp_cone("bande", (0, 0, 1.08), (0, 0, 1.12), 0.222, "h_casque", n=8, r2=0.226)
    with Os("tete"):
        lp_boule("casque", (0, 0.01, 1.61), 0.225, "h_casque", sz=0.72, sub=2)
        lp_cone("rebord", (0, -0.02, 1.58), (0, -0.02, 1.6), 0.26, "h_casque", n=10, r2=0.25)
        lp_bloc("crete", (0, 0.01, 1.77), (0.05, 0.3, 0.03), "h_casque")
        lp_boule("barbe", (0, -0.13, 1.36), 0.12, "h_cheveux", sy=0.7, sz=0.8, sub=1)
    gants("h_cuir_f")
    epaulieres("h_cuir", 0.11)


def pilote():
    corps("h_cuir", "h_paille", "h_cuir_f", "h_cheveux")
    with Os("torse"):
        lp_cone("fourrure", (0, 0, 1.25), (0, 0, 1.33), 0.2, "lp_creme", n=8, r2=0.17)
        lp_bloc("fermeture", (0, -0.215, 1.1), (0.02, 0.02, 0.26), "h_metal")
        lp_bloc("aile_i", (0.1, -0.215, 1.17), (0.12, 0.02, 0.03), "h_or")
        lp_bloc("parachute", (0, 0.24, 1.1), (0.28, 0.16, 0.32), "h_foret")
    with Os("tete"):
        lp_boule("calotte", (0, 0.03, 1.55), 0.222, "h_cuir_f", sz=0.88, sub=2)
        for s in (-1, 1):
            lp_boule("oreillette", (s * 0.2, 0.0, 1.45), 0.07, "h_cuir_f", sx=0.6, sub=1)
            lp_cone("lunette", (s * 0.085, -0.17, 1.64), (s * 0.085, -0.22, 1.63), 0.062, "h_or", n=8, r2=0.06)
            lp_cone("verre", (s * 0.085, -0.221, 1.63), (s * 0.085, -0.225, 1.63), 0.048, "h_verre", n=8, r2=0.048)
    gants("h_cuir_f")


def survivaliste():
    corps("h_foret", "h_cuir", "h_cuir_f", "h_roux")
    with Os("tete"):
        lp_boule("capuche", (0, 0.05, 1.52), 0.235, "h_foret_f", sy=0.95, sz=1.05, sub=2)
        lp_cone("pointe", (0, 0.16, 1.66), (0, 0.34, 1.6), 0.13, "h_foret_f", n=6)
        lp_boule("visage", (0, -0.075, 1.47), 0.17, "h_peau", sx=1.05, sub=2)
        lp_bloc("peinture_g", (0.1, -0.225, 1.44), (0.06, 0.015, 0.02), "h_foret_f")
        lp_bloc("peinture_d", (-0.1, -0.225, 1.44), (0.06, 0.015, 0.02), "h_foret_f")
        for s in (-1, 1):
            lp_boule("oeil", (s * 0.075, -0.205, 1.5), 0.05, "lp_blanc", sy=0.45, sub=1)
            lp_boule("pupille", (s * 0.072, -0.228, 1.5), 0.03, "lp_noir", sy=0.4, sub=1)
    with Os("torse"):
        lp_cone("carquois", (-0.1, 0.22, 0.98), (0.1, 0.27, 1.32), 0.075, "h_cuir", n=6, r2=0.085)
        for k in range(4):
            lp_tube("fleche", (0.07 + k * 0.025, 0.26, 1.3), (0.12 + k * 0.03, 0.28 + (k % 2) * 0.03, 1.47), 0.009, "h_bois", n=4)
            lp_bloc("plume", (0.12 + k * 0.03, 0.28 + (k % 2) * 0.03, 1.46), (0.03, 0.03, 0.06), "lp_blanc")
        lp_bloc("baudrier", (0, -0.2, 1.12), (0.4, 0.03, 0.045), "h_cuir_f", rot=(0, 0.7, 0))
    gants("h_cuir")
    pans("h_foret", 0.6)


def artiste():
    corps("lp_blanc", "h_encre", "h_cuir", "h_rose")
    pans("lp_blanc", 0.6)
    with Os("tete"):
        lp_boule("beret", (0.05, 0.02, 1.68), 0.23, "h_carmin", sz=0.38, sub=2)
        lp_cone("queue", (0.05, 0.02, 1.74), (0.06, 0.02, 1.81), 0.02, "h_carmin", n=5)
    with Os("torse"):
        for x, z, m in ((0.08, 1.18, "h_rose"), (-0.09, 1.1, "h_bleu"), (0.03, 1.04, "lp_jaune"), (-0.03, 1.2, "h_vert"), (0.13, 1.07, "h_orange")):
            lp_boule("tache", (x, -0.205, z), 0.035, m, sy=0.4, sub=1)
        lp_bloc("palette", (0.0, 0.24, 1.12), (0.28, 0.03, 0.22), "h_bois", rot=(0.1, 0.3, 0))
        for k, m in enumerate(("h_rose", "h_bleu", "lp_jaune", "h_vert")):
            lp_boule("couleur", (-0.08 + k * 0.055, 0.262, 1.17 - k * 0.03), 0.026, m, sy=0.6, sub=1)


def hors_la_loi():
    corps("h_cuir_f", "h_noir", "h_noir", "lp_noir")
    pans("h_cuir_f", 0.4, 0.19)
    with Os("tete"):
        lp_cone("bord", (0, 0.01, 1.6), (0, 0.01, 1.625), 0.36, "h_noir", n=12, r2=0.34)
        lp_cone("chapeau", (0, 0.01, 1.62), (0, 0.02, 1.83), 0.2, "h_noir", n=8, r2=0.16)
        lp_cone("ruban", (0, 0.01, 1.625), (0, 0.01, 1.67), 0.207, "h_carmin", n=8, r2=0.2)
        lp_boule("bandana", (0, -0.07, 1.39), 0.16, "h_carmin", sx=1.08, sz=0.55, sub=1)
    with Os("torse"):
        lp_bloc("cartouches", (0, -0.205, 1.12), (0.42, 0.03, 0.05), "h_cuir", rot=(0, -0.7, 0))
        for k in range(5):
            lp_tube("cartouche", (-0.13 + k * 0.06, -0.225, 1.0 + k * 0.055), (-0.13 + k * 0.06, -0.225, 1.04 + k * 0.055), 0.012, "h_or", n=5)
    with Os("hanches"):
        for s in (-1, 1):
            lp_bloc("etui", (s * 0.2, -0.02, 0.78), (0.07, 0.11, 0.2), "h_cuir", rot=(0, s * 0.1, 0))
    gants("h_noir")


def entrepreneur():
    corps("h_encre", "h_encre", "h_noir", "h_cheveux")
    pans("h_encre", 0.62)
    with Os("torse"):
        lp_bloc("chemise", (0, -0.2, 1.17), (0.13, 0.04, 0.2), "lp_blanc", effile=1.2)
        lp_bloc("cravate", (0, -0.226, 1.13), (0.05, 0.02, 0.24), "h_or", effile=0.6)
        lp_bloc("pochette", (0.13, -0.205, 1.17), (0.06, 0.02, 0.05), "h_or")
        lp_tube("chaine", (-0.1, -0.215, 1.04), (0.02, -0.225, 1.0), 0.01, "h_or", n=4)
    with Os("tete"):
        lp_cone("bord", (0, 0.01, 1.62), (0, 0.01, 1.64), 0.27, "h_encre", n=12, r2=0.27)
        lp_cone("haut_de_forme", (0, 0.01, 1.63), (0, 0.02, 1.93), 0.18, "h_encre", n=10, r2=0.2)
        lp_cone("ruban", (0, 0.01, 1.64), (0, 0.01, 1.69), 0.188, "h_or", n=10, r2=0.188)
        lp_cone("monocle", (-0.075, -0.205, 1.5), (-0.075, -0.222, 1.5), 0.068, "h_or", n=10, r2=0.068)
        lp_boule("moustache", (0, -0.21, 1.42), 0.05, "h_cheveux", sx=1.7, sy=0.5, sz=0.45, sub=1)


def samourai():
    corps("h_carmin", "h_encre", "h_noir", "lp_noir")
    with Os("hanches"):
        lp_cone("hakama", (0, 0, 0.52), (0, 0, 0.92), 0.28, "h_encre", n=8, r2=0.18)
        lp_cone("obi", (0, 0, 0.9), (0, 0, 0.99), 0.205, "h_or", n=8, r2=0.205)
        for k in range(5):
            a = (k - 2) * 0.62
            lp_bloc("kusazuri", (math.sin(a) * 0.24, -math.cos(a) * 0.22, 0.78), (0.13, 0.035, 0.18), "h_carmin", rot=(0.18, 0, a))
        # le fourreau, à gauche
        lp_tube("fourreau", (0.23, -0.22, 0.98), (0.27, 0.5, 0.78), 0.026, "h_noir", n=6)
        lp_tube("fourreau_b", (0.23, -0.24, 0.985), (0.232, -0.19, 0.972), 0.032, "h_or", n=6)
    with Os("torse"):
        lp_cone("do", (0, -0.005, 0.99), (0, -0.005, 1.26), 0.203, "h_noir", n=8, r2=0.245)
        for z in (1.05, 1.13, 1.21):
            lp_cone("lame_do", (0, -0.005, z), (0, -0.005, z + 0.02), 0.218 + (z - 1.05) * 0.18, "h_carmin", n=8, r2=0.222 + (z - 1.05) * 0.18)
    for s, c in ((1, "g"), (-1, "d")):
        with Os("bras_" + c):
            for k in range(3):
                lp_bloc("sode", (s * (0.27 + k * 0.03), 0, 1.24 - k * 0.055), (0.05, 0.2, 0.065), "h_carmin" if k % 2 == 0 else "h_or", rot=(0, s * 0.55, 0))
    gants("h_noir")
    with Os("tete"):
        # le grand chapeau de paille, et le chignon dessous
        lp_cone("kasa", (0, 0.01, 1.58), (0, 0.01, 1.82), 0.42, "h_paille", n=12, r2=0.03)
        lp_cone("kasa_b", (0, 0.01, 1.565), (0, 0.01, 1.585), 0.425, "h_cuir", n=12, r2=0.42)
        lp_boule("chignon", (0, 0.15, 1.53), 0.07, "lp_noir", sub=1)
        for s in (-1, 1):
            lp_tube("lien", (s * 0.19, -0.03, 1.57), (s * 0.05, -0.12, 1.3), 0.012, "h_carmin", n=4)


def furry():
    from chat_furry import creer
    return creer(Os)


def conducteur():
    corps("h_marine", "h_marine_f", "h_noir", "h_cheveux")
    with Os("torse"):
        # veste d'uniforme bleu marine à revers + cravate orange SNCF + gilet haute visibilité
        lp_bloc("plastron", (0, -0.185, 1.17), (0.11, 0.04, 0.2), "lp_blanc")
        lp_bloc("cravate", (0, -0.205, 1.14), (0.04, 0.025, 0.2), "h_orange")
        # gilet de sécurité orange ouvert sur la veste avec bandes réfléchissantes
        for s in (-1, 1):
            lp_bloc("gilet", (s * 0.125, -0.11, 1.11), (0.12, 0.16, 0.28), "h_orange")
            lp_bloc("bande_g", (s * 0.128, -0.185, 1.03), (0.125, 0.025, 0.03), "lp_blanc")
            lp_bloc("bande_g2", (s * 0.128, -0.185, 1.13), (0.125, 0.025, 0.03), "lp_blanc")
            lp_bloc("epaulette", (s * 0.19, 0, 1.29), (0.09, 0.06, 0.025), "h_or")
        lp_bloc("gilet_dos", (0, 0.135, 1.11), (0.34, 0.07, 0.28), "h_orange")
        lp_bloc("bande_dos", (0, 0.17, 1.05), (0.35, 0.02, 0.035), "lp_blanc")
        # sifflet de chef de bord au cou
        lp_tube("cordon", (0.04, -0.14, 1.28), (0.0, -0.215, 1.16), 0.008, "h_or", n=4)
        lp_tube("cordon2", (-0.04, -0.14, 1.28), (0.0, -0.215, 1.16), 0.008, "h_or", n=4)
        lp_tube("sifflet", (0.0, -0.22, 1.15), (0.035, -0.225, 1.14), 0.018, "h_metal", n=6)
    with Os("hanches"):
        # sacoche de contrôleur en cuir sur le côté
        lp_bloc("sacoche", (0.22, -0.02, 0.84), (0.09, 0.17, 0.16), "h_cuir")
        lp_bloc("rabat", (0.225, -0.02, 0.89), (0.095, 0.175, 0.05), "h_cuir_f")
        lp_bloc("fermoir", (0.27, -0.02, 0.85), (0.02, 0.035, 0.035), "h_or")
    with Os("echarpe"):
        # ruban / écharpe orange ferroviaire
        lp_bloc("echarpe_c", (0.02, 0.22, 1.2), (0.125, 0.31, 0.038), "h_orange", rot=(0.45, 0, 0.05))
    gants("h_noir")
    with Os("tete"):
        # casquette de conducteur SNCF : calotte marine, galon or, visière noire brillante, macaron doré
        lp_cone("casquette_base", (0, 0.01, 1.59), (0, 0.01, 1.67), 0.215, "h_marine", n=10, r2=0.235)
        lp_cone("casquette_haut", (0, 0.02, 1.66), (0, 0.03, 1.72), 0.245, "h_marine", n=10, r2=0.19)
        lp_cone("galon", (0, 0.01, 1.595), (0, 0.01, 1.625), 0.22, "h_or", n=10, r2=0.222)
        lp_bloc("visiere", (0, -0.21, 1.59), (0.27, 0.17, 0.024), "h_noir", rot=(0.18, 0, 0), effile=0.75)
        lp_boule("macaron", (0, -0.225, 1.655), 0.032, "h_or", sy=0.4, sub=1)
        lp_boule("moustache_c", (0, -0.205, 1.425), 0.042, "h_cheveux", sx=1.5, sy=0.45, sz=0.4, sub=1)


def floriste():
    # Grand gabarit rond et cute, sweat polaire noir à capuche + cagoule noire brodée de petites fleurs rose pastel en 3D — 100% DA Onirique
    corps("h_noir", "h_noir", "h_noir", "h_cheveux")
    for o in list(PARTS):
        if any(o.name.startswith(p) for p in ("cheveux", "meche", "oreille", "sourcil", "nez", "bouche", "oeil", "pupille", "reflet", "joue", "echarpe", "frange", "col")):
            PARTS.remove(o)
            ATTACHES.pop(o.name, None)
            bpy.data.objects.remove(o, do_unlink=True)
    with Os("hanches"):
        lp_boule("ventre_bas", (0, -0.03, 0.88), 0.245, "h_noir", sx=1.20, sy=1.14, sz=0.80, sub=2)
    with Os("torse"):
        lp_boule("gros_ventre", (0, -0.04, 1.07), 0.295, "h_noir", sx=1.22, sy=1.12, sz=0.92, sub=2)
        lp_boule("epaules_f", (0, 0, 1.24), 0.255, "h_noir", sx=1.24, sy=0.94, sz=0.52, sub=1)
        # col intérieur gris doux du sweat polaire, bien ajusté au cou (aucune collerette plate !)
        lp_cone("col_doux", (0, -0.01, 1.25), (0, -0.01, 1.34), 0.205, "h_gris", n=10, r2=0.185)
        # petite fleur rose pastel brodée sur la poitrine + zip discret qui suit la courbe du ventre
        for z0, y0, z1, y1 in ((0.96, -0.33, 1.06, -0.365), (1.06, -0.365, 1.16, -0.355), (1.16, -0.355, 1.26, -0.29)):
            lp_tube("zip_seg", (0.0, y0, z0), (0.0, y1, z1), 0.012, "h_metal", n=4)
        lp_boule("fleur_coeur", (0.145, -0.335, 1.16), 0.016, "h_or", sub=1)
        for k in range(5):
            a = k * math.tau / 5.0
            lp_boule("petale_c", (0.145 + math.cos(a) * 0.025, -0.332, 1.16 + math.sin(a) * 0.025), 0.016, "lp_rose", sub=1)
    with Os("echarpe"):
        # capuche retombée / pli du sweat dans le dos (discret et cohérent)
        lp_boule("pli_dos", (0.0, 0.21, 1.25), 0.14, "h_noir", sx=1.25, sy=0.65, sz=0.65, sub=1)
    with Os("tete"):
        # Cagoule noire tricotée (balaclava) couvrant toute la tête
        lp_boule("cagoule", (0, 0.0, 1.49), 0.222, "h_noir", sx=1.04, sy=1.02, sz=1.06, sub=2)
        lp_cone("cagoule_cou", (0, 0, 1.27), (0, 0, 1.41), 0.20, "h_noir", n=10, r2=0.20)
        # Capuche du sweat portée par-dessus : arche lisse en tubes + fond noir (vrai bord de capuche propre, zéro bosses !)
        lp_boule("capuche_ar", (0, 0.085, 1.525), 0.244, "h_noir", sx=1.06, sy=0.92, sz=1.06, sub=2)
        pts_cap = []
        for k in range(13):
            ang = math.radians(-116 + k * (232.0 / 12.0))
            pts_cap.append((math.sin(ang) * 0.236, -0.048 + abs(math.sin(ang)) * 0.032, 1.505 + math.cos(ang) * 0.242))
        for k in range(len(pts_cap) - 1):
            lp_tube("cap_arche", pts_cap[k], pts_cap[k + 1], 0.056, "h_noir", n=8)
        for p_fin in (pts_cap[0], pts_cap[-1]):
            lp_boule("cap_coin", p_fin, 0.054, "h_gris", sub=1)
        # Ouverture horizontale de la cagoule sur les yeux + grands yeux mignons style Onirique
        lp_boule("ouverture", (0, -0.204, 1.50), 0.106, "h_peau", sx=1.34, sy=0.33, sz=0.45, sub=2)
        for s in (-1, 1):
            lp_boule("oeil_f", (s * 0.064, -0.233, 1.502), 0.041, "lp_blanc", sy=0.44, sub=1)
            lp_boule("pupille_f", (s * 0.062, -0.248, 1.502), 0.025, "lp_noir", sy=0.40, sub=1)
            lp_boule("reflet_f", (s * 0.053, -0.258, 1.513), 0.009, "lp_blanc", sub=1)
        # Petites fleurs rose pastel brodées en 3D sur la cagoule noire (5 pétales + point jaune en relief, zéro clipping !)
        cx, cy, cz = 0.0, 0.0, 1.49
        rx, ry, rz = 0.222 * 1.04, 0.222 * 1.02, 0.222 * 1.06
        motifs = [
            # Front (au-dessus des yeux)
            (-18, 36), (12, 42), (38, 30),
            # Côté droit en cascade comme sur la photo
            (48, 12), (54, -6), (44, -24), (30, -40),
            # Dessous des yeux (nez / menton)
            (-4, -24), (-32, -26),
            # Côté gauche
            (-48, 12), (-52, -8),
        ]
        for az_d, el_d in motifs:
            az = math.radians(az_d)
            el = math.radians(el_d)
            nx = math.sin(az) * math.cos(el)
            ny = -math.cos(az) * math.cos(el)
            nz = math.sin(el)
            px = cx + nx * rx
            py = cy + ny * ry
            pz = cz + nz * rz
            n_vec = V((nx, ny, nz)).normalized()
            up_ref = V((0, 0, 1)) if abs(nz) < 0.92 else V((0, 1, 0))
            u_vec = up_ref.cross(n_vec).normalized()
            v_vec = n_vec.cross(u_vec).normalized()
            base = V((px, py, pz)) + n_vec * 0.012
            for k in range(5):
                a = k * math.tau / 5.0
                pet = base + (u_vec * math.cos(a) + v_vec * math.sin(a)) * 0.016
                lp_boule("fl_pet", tuple(pet), 0.013, "lp_rose", sub=1)
            lp_boule("fl_dot", tuple(base + n_vec * 0.011), 0.009, "h_or", sub=1)
    for s, c in ((1, "g"), (-1, "d")):
        with Os("bras_" + c):
            lp_boule("bras_gros", (s * 0.30, 0, 1.13), 0.115, "h_noir", sx=0.95, sy=0.95, sz=1.35, sub=1)
        with Os("cuisse_" + c):
            lp_boule("cuisse_gros", (s * 0.13, 0, 0.65), 0.125, "h_noir", sx=1.05, sy=1.05, sz=1.55, sub=1)
    gants("h_noir")


# ---- tenues pour rire (accueil, « Tenue ») : des costumes complets, sur le même squelette

def sans(*debuts):
    """retire du corps de base les morceaux dont le nom commence ainsi"""
    for o in list(PARTS):
        if o.name.startswith(debuts):
            PARTS.remove(o)
            ATTACHES.pop(o.name, None)
            bpy.data.objects.remove(o, do_unlink=True)


def cotes():
    return ((1, "g"), (-1, "d"))


def pilon(c, d, r=0.055):
    """un pilon de poulet, l'os vers d"""
    c, d = V(c), V(d).normalized()
    lp_boule("pilon", c, r, "h_cuir", sx=1.0, sy=1.0, sz=1.15, sub=1, bruit=0.12, graine=c.x)
    lp_tube("os_p", c, c + d * r * 2.0, r * 0.28, "lp_blanc", n=5)
    lp_boule("os_b", c + d * r * 2.1, r * 0.42, "lp_blanc", sub=1)


def skin_fkc():
    corps("h_rouge", "h_noir", "h_basket", "h_cheveux")
    with Os("torse"):
        lp_cone("tablier", (0, -0.035, 0.95), (0, -0.03, 1.2), 0.2, "lp_blanc", n=8, r2=0.215)
        for s in (-1, 1):
            lp_bloc("bretelle", (s * 0.1, -0.2, 1.25), (0.035, 0.03, 0.12), "lp_blanc", rot=(-0.35, 0, 0))
        lp_cone("badge", (0.1, -0.245, 1.14), (0.1, -0.262, 1.14), 0.035, "h_or", n=8, r2=0.035)
        pilon((-0.02, -0.25, 1.07), (0.5, 0, 0.6), 0.04)
    with Os("hanches"):
        lp_cone("bas_tablier", (0, -0.03, 0.6), (0, -0.03, 0.93), 0.225, "lp_blanc", n=8, r2=0.19)
        lp_cone("lisere_t", (0, -0.03, 0.6), (0, -0.03, 0.635), 0.23, "h_rouge", n=8, r2=0.228)
    with Os("tete"):       # le seau, posé sur la tête, à rayures, plein de pilons
        lp_cone("seau", (0, 0.02, 1.6), (0, 0.03, 1.87), 0.205, "lp_blanc", n=16, r2=0.265)
        for k in range(8):
            a = k * math.tau / 8
            q = lambda z, r: (math.cos(a) * r, 0.025 + math.sin(a) * r, z)
            lp_cone("rayure", q(1.605, 0.192), q(1.865, 0.25), 0.03, "h_rouge", n=4, r2=0.038)
        lp_cone("rebord", (0, 0.03, 1.86), (0, 0.03, 1.895), 0.278, "lp_blanc", n=16, r2=0.278)
        for k, (x, y, z) in enumerate(((-0.13, -0.05, 1.93), (0.12, -0.08, 1.94), (0.02, 0.12, 1.95), (0.0, 0.0, 2.0), (-0.1, 0.14, 1.92), (0.16, 0.1, 1.92))):
            pilon((x, y, z), (x * 2, y * 2 - 0.05, 0.35), 0.075)


def skin_mcdon():         # le chef Burger : son couvre-chef est un hamburger
    corps("h_casque", "h_marine", "h_basket", "h_roux")
    sans("cheveux", "meche")
    with Os("torse"):
        lp_cone("tablier", (0, -0.035, 0.95), (0, -0.03, 1.2), 0.2, "h_vert", n=8, r2=0.215)
        for s in (-1, 1):
            lp_bloc("bretelle", (s * 0.1, -0.2, 1.25), (0.035, 0.03, 0.12), "h_vert", rot=(-0.35, 0, 0))
        lp_bloc("noeud_g", (0.05, -0.2, 1.31), (0.08, 0.04, 0.06), "h_rouge", rot=(0, 0.3, 0))
        lp_bloc("noeud_d", (-0.05, -0.2, 1.31), (0.08, 0.04, 0.06), "h_rouge", rot=(0, -0.3, 0))
    with Os("hanches"):
        lp_cone("bas_tablier", (0, -0.03, 0.62), (0, -0.03, 0.93), 0.225, "h_vert", n=8, r2=0.19)
        lp_bloc("cornet", (0.23, -0.05, 0.84), (0.09, 0.13, 0.15), "h_rouge", effile=1.15)
        for k in range(7):
            lp_bloc("frite", (0.205 + (k % 2) * 0.045, -0.1 + k * 0.017, 0.94 + (k * 5 % 3) * 0.02), (0.02, 0.02, 0.13), "lp_jaune", rot=(0.12 * (k % 3 - 1), 0.1 * (k % 2), 0))
    with Os("tete"):
        lp_cone("pain_bas", (0, 0.02, 1.58), (0, 0.02, 1.66), 0.245, "h_cuir", n=14, r2=0.27)
        for k in range(12):
            a = k * math.tau / 12
            lp_boule("salade", (math.cos(a) * 0.255, 0.02 + math.sin(a) * 0.255, 1.665 + (k % 2) * 0.018), 0.07, "h_vert", sz=0.35, sub=1, bruit=0.15, graine=k)
        lp_cone("steak", (0, 0.02, 1.68), (0, 0.02, 1.745), 0.275, "h_cuir_f", n=14, r2=0.272)
        lp_bloc("fromage", (0, 0.02, 1.752), (0.42, 0.42, 0.016), "h_casque", rot=(0, 0, 0.78))
        lp_cone("tomate", (0, 0.02, 1.755), (0, 0.02, 1.785), 0.25, "h_rouge", n=14, r2=0.25)
        lp_boule("pain_haut", (0, 0.02, 1.785), 0.275, "h_cuir", sz=0.72, sub=2)
        for k in range(16):
            a, e = k * 2.4, 0.5 + 0.95 * ((k * 7 % 16) / 16)
            lp_boule("sesame", (math.cos(a) * math.cos(e) * 0.275, 0.02 + math.sin(a) * math.cos(e) * 0.275, 1.785 + math.sin(e) * 0.198), 0.016, "lp_blanc", sub=1)


def muscles(peau):
    """un torse énorme, nu"""
    with Os("torse"):
        lp_cone("dorsaux", (0, 0.01, 0.95), (0, 0.02, 1.27), 0.19, peau, n=10, r2=0.31)
        for s in (-1, 1):
            lp_boule("pec", (s * 0.115, -0.17, 1.2), 0.135, peau, sx=1.05, sy=0.6, sz=0.8, sub=2)
            lp_boule("trapeze", (s * 0.12, 0.01, 1.33), 0.09, peau, sx=1.3, sy=0.9, sz=0.7, sub=1)
            for k in range(3):
                lp_boule("abdo", (s * 0.055, -0.185 - k * 0.006, 0.985 + k * 0.062), 0.05, peau, sy=0.5, sz=0.62, sub=1)
    for s, c in cotes():
        with Os("bras_" + c):
            lp_boule("deltoide", (s * 0.27, 0, 1.25), 0.135, peau, sub=2)
            lp_boule("biceps", (s * 0.325, -0.02, 1.1), 0.1, peau, sx=0.95, sy=1.05, sz=1.25, sub=2)
        with Os("avbras_" + c):
            lp_boule("avant", (s * 0.4, -0.01, 0.94), 0.082, peau, sz=1.45, sub=1)
        with Os("cuisse_" + c):
            lp_boule("quadri", (s * 0.12, -0.02, 0.67), 0.115, "h_noir", sz=1.45, sub=1)


def skin_gigachad():      # le champion de la salle : ceinture d'or, mâchoire carrée
    corps("h_peau", "h_noir", "h_basket", "h_noir")
    sans("echarpe", "frange", "col", "meche", "joue")
    muscles("h_peau")
    with Os("tete"):
        lp_bloc("machoire", (0, -0.075, 1.365), (0.27, 0.22, 0.12), "h_peau", effile=1.18)
        lp_bloc("menton", (0, -0.19, 1.335), (0.12, 0.05, 0.075), "h_peau")
        lp_bloc("barbe", (0, -0.06, 1.345), (0.285, 0.2, 0.05), "h_cheveux")
        lp_bloc("coupe", (0, 0.02, 1.68), (0.34, 0.32, 0.12), "h_noir", effile=0.86)
        for s in (-1, 1):
            lp_bloc("arcade", (s * 0.08, -0.2, 1.56), (0.115, 0.035, 0.035), "h_noir", rot=(0, s * 0.25, 0))
    with Os("hanches"):
        lp_cone("titre", (0, 0, 0.88), (0, 0, 0.99), 0.215, "h_cuir_f", n=10, r2=0.215)
        lp_cone("plaque", (0, -0.2, 0.935), (0, -0.245, 0.935), 0.095, "h_or", n=8, r2=0.08)
        for s in (-1, 1):
            lp_cone("plaque_p", (s * 0.14, -0.15, 0.935), (s * 0.165, -0.185, 0.935), 0.05, "h_or", n=6, r2=0.042)


def skin_gigachat():      # le même, en chat
    corps("h_paille", "h_noir", "h_paille", "h_paille")
    sans("echarpe", "frange", "col", "meche", "joue", "cheveux", "oreille", "nez", "bouche", "sourcil", "oeil", "pupille", "reflet", "main", "pouce", "tete", "avbras")
    muscles("h_paille")
    with Os("torse"):
        lp_cone("chaine", (0, -0.03, 1.3), (0, -0.05, 1.325), 0.2, "h_or", n=12, r2=0.2)
        lp_cone("medaille", (0, -0.27, 1.2), (0, -0.29, 1.2), 0.045, "h_or", n=8, r2=0.045)
    with Os("tete"):
        lp_boule("crane", (0, 0, 1.52), 0.235, "h_paille", sx=1.12, sy=0.95, sz=0.92, sub=2)
        for s in (-1, 1):
            lp_cone("oreille_c", (s * 0.155, 0.0, 1.64), (s * 0.215, 0.01, 1.87), 0.095, "h_paille", n=4)
            lp_cone("oreille_i", (s * 0.155, -0.035, 1.65), (s * 0.208, -0.025, 1.81), 0.058, "lp_rose", n=4)
            lp_boule("museau", (s * 0.05, -0.215, 1.44), 0.065, "lp_blanc", sy=0.7, sz=0.8, sub=1)
            for k in range(3):
                lp_tube("vibrisse", (s * 0.09, -0.235, 1.45 + k * 0.018), (s * 0.27, -0.24, 1.42 + k * 0.045), 0.006, "lp_blanc", n=3)
            lp_bloc("verre", (s * 0.09, -0.225, 1.545), (0.145, 0.035, 0.085), "h_noir", effile=1.12)
            lp_bloc("eclat", (s * 0.075, -0.245, 1.56), (0.022, 0.006, 0.06), "h_verre", rot=(0, 0.5, 0))
            lp_bloc("branche", (s * 0.2, -0.1, 1.57), (0.02, 0.24, 0.022), "h_noir")
            for k in range(2):
                lp_bloc("tigre", (s * 0.235, 0.02 + k * 0.07, 1.55), (0.03, 0.03, 0.12), "h_orange")
        lp_bloc("pont", (0, -0.232, 1.565), (0.06, 0.03, 0.022), "h_noir")
        lp_boule("truffe", (0, -0.27, 1.475), 0.026, "lp_rose", sub=1)
        for k in (-1, 0, 1):
            lp_bloc("raie", (k * 0.07, -0.13, 1.7), (0.028, 0.14, 0.035), "h_orange", rot=(0.5, 0, 0))
    for s, c in cotes():
        with Os("avbras_" + c):
            lp_cone("avbras_c", (s * 0.36, 0, 1.02), (s * 0.45, -0.02, 0.84), 0.07, "h_paille", n=6, r2=0.055)
        with Os("main_" + c):
            lp_boule("patte", (s * 0.47, -0.025, 0.79), 0.085, "lp_blanc", sub=1)
    with Os("echarpe"):
        for k in range(6):
            lp_boule("queue_c", (0, 0.2 + k * 0.06, 0.95 + k * k * 0.018), 0.062 - k * 0.003, "h_orange" if k % 2 else "h_paille", sub=1)


def skin_banane():        # la peau s'ouvre sur les épaules, la tête sort du fruit
    corps("lp_blanc", "h_casque", "h_basket", "h_cheveux")
    sans("echarpe", "frange", "col", "ceinture", "boucle", "meche", "cheveux", "epaules")
    pts = [(0, -0.02, 0.5, 0.13), (0, 0.0, 0.62, 0.235), (0, 0.02, 0.85, 0.29), (0, 0.015, 1.1, 0.285), (0, 0.0, 1.28, 0.25)]
    with Os("hanches"):
        for a, b in zip(pts[:2], pts[1:3]):
            lp_cone("peau_b", a[:3], b[:3], a[3], "h_casque", n=6, r2=b[3])
        lp_cone("bout", (0, -0.03, 0.44), (0, -0.02, 0.51), 0.05, "h_cuir_f", n=6, r2=0.13)
    with Os("torse"):
        for a, b in zip(pts[2:4], pts[3:5]):
            lp_cone("peau_b", a[:3], b[:3], a[3], "h_casque", n=6, r2=b[3])
        for k in range(5):                       # les pans de peau, rabattus
            a = -math.pi / 2 + (k + 0.5) * math.tau / 5
            u = V((math.cos(a), math.sin(a), 0))
            o = V((0, 0, 1.27))
            lp_cone("pan_p", o + u * 0.2, o + u * 0.4 + V((0, 0, 0.02)), 0.12, "h_casque", n=4, r2=0.095)
            lp_cone("pan_q", o + u * 0.39 + V((0, 0, 0.03)), o + u * 0.52 + V((0, 0, -0.2)), 0.095, "h_casque", n=4, r2=0.02)
            lp_cone("pan_i", o + u * 0.18 + V((0, 0, 0.045)), o + u * 0.41 + V((0, 0, 0.075)), 0.09, "lp_blanc", n=4, r2=0.07)
    with Os("tete"):
        lp_boule("chair", (0, 0.05, 1.52), 0.23, "h_paille", sx=1.0, sy=0.9, sz=1.05, sub=2)
        lp_cone("chair_h", (0, 0.05, 1.64), (0.02, 0.0, 2.02), 0.2, "h_paille", n=8, r2=0.075)
        lp_cone("tige_b", (0.02, 0.0, 2.0), (0.04, -0.05, 2.14), 0.07, "h_cuir_f", n=6, r2=0.045)


def skin_cone():          # un cône de chantier et sa tenue réfléchissante
    corps("h_orange", "h_marine", "h_noir", "h_cheveux")
    sans("echarpe", "frange", "col", "meche", "cheveux")
    with Os("torse"):
        lp_cone("bande", (0, 0, 1.07), (0, 0, 1.12), 0.222, "lp_blanc", n=8, r2=0.226)
        for s in (-1, 1):
            lp_bloc("bretelle", (s * 0.12, -0.02, 1.19), (0.05, 0.42, 0.2), "lp_jaune")
        lp_bloc("fermeture", (0, -0.225, 1.13), (0.02, 0.02, 0.28), "h_metal_f")
    with Os("tete"):
        lp_bloc("socle", (0, 0.01, 1.615), (0.56, 0.56, 0.045), "h_orange")
        for x in (-1, 1):
            for y in (-1, 1):
                lp_bloc("coin", (x * 0.235, 0.01 + y * 0.235, 1.6), (0.09, 0.09, 0.05), "h_noir")
        z = [1.635, 1.75, 1.85, 1.95, 2.03, 2.16]
        r = [0.215, 0.175, 0.14, 0.105, 0.077, 0.036]
        for k in range(5):
            lp_cone("tronc", (0, 0.01, z[k]), (0, 0.01, z[k + 1]), r[k], "lp_blanc" if k in (1, 3) else "h_orange", n=14, r2=r[k + 1])
        lp_boule("fanal", (0, 0.01, 2.18), 0.05, "lp_jaune", sub=1)
    for s, c in cotes():
        with Os("jambe_" + c):
            lp_cone("bande_j", (s * 0.11, 0, 0.36), (s * 0.11, 0, 0.4), 0.075, "lp_jaune", n=6, r2=0.075)
    gants("lp_jaune")


def skin_sus():           # le cosmonaute : grand casque rond, réservoir, tuyaux
    corps("h_basket", "h_basket", "h_gris", "h_cheveux")
    sans("echarpe", "frange", "col", "meche", "ceinture", "boucle")
    with Os("torse"):
        lp_cone("scaphandre", (0, 0, 0.95), (0, 0, 1.27), 0.235, "h_basket", n=10, r2=0.265)
        lp_cone("joint", (0, 0, 1.27), (0, 0, 1.315), 0.235, "h_orange", n=14, r2=0.235)
        lp_bloc("pupitre", (0, -0.26, 1.1), (0.2, 0.07, 0.14), "h_metal")
        for k, c in enumerate(("h_rouge", "lp_jaune", "h_vert")):
            lp_boule("voyant", (-0.06 + k * 0.06, -0.3, 1.13), 0.02, c, sub=1)
        lp_bloc("ecran", (0, -0.297, 1.075), (0.14, 0.012, 0.045), "h_marine")
        lp_bloc("sac", (0, 0.29, 1.11), (0.34, 0.17, 0.42), "h_metal", effile=0.88)
        for s in (-1, 1):
            lp_tube("bouteille", (s * 0.1, 0.4, 0.93), (s * 0.1, 0.4, 1.24), 0.065, "h_orange", n=8)
            lp_tube("tuyau", (s * 0.1, 0.36, 1.27), (s * 0.24, 0.05, 1.25), 0.02, "h_metal_f", n=6)
            lp_tube("tuyau", (s * 0.24, 0.05, 1.25), (s * 0.12, -0.26, 1.14), 0.02, "h_metal_f", n=6)
    with Os("hanches"):
        lp_cone("bague", (0, 0, 0.89), (0, 0, 0.95), 0.235, "h_orange", n=10, r2=0.235)
    with Os("tete"):
        # le casque s'ouvre devant : une coque, un cadre rond, et la visière relevée sur le front
        lp_boule("coque", (0, 0.075, 1.53), 0.285, "h_basket", sx=1.03, sy=0.92, sz=1.02, sub=2)
        n = 16
        for k in range(n):
            a, b = k * math.tau / n, (k + 1) * math.tau / n
            f = lambda t: (math.sin(t) * 0.262, -0.085, 1.505 + math.cos(t) * 0.245)
            lp_tube("cadre", f(a), f(b), 0.034, "h_orange", n=6)
        for k in range(4):
            a, b = -0.62 + k * 0.31, -0.62 + (k + 1) * 0.31
            g = lambda t: (math.sin(t) * 0.3, -math.cos(t) * 0.2 - 0.01, 1.775)
            lp_cone("visiere_v", g(a), g(b), 0.05, "h_or", n=4, r2=0.05)
        for s in (-1, 1):
            lp_cone("ecouteur", (s * 0.27, 0.06, 1.52), (s * 0.325, 0.06, 1.52), 0.075, "h_metal_f", n=8, r2=0.06)
        lp_tube("antenne", (0.3, 0.07, 1.57), (0.33, 0.09, 1.86), 0.01, "h_metal_f", n=4)
        lp_boule("antenne_b", (0.33, 0.09, 1.88), 0.028, "h_rouge", sub=1)
    for s, c in cotes():
        with Os("bras_" + c):
            lp_boule("manche", (s * 0.27, 0, 1.15), 0.105, "h_basket", sx=1.0, sy=1.0, sz=1.3, sub=1)
        with Os("avbras_" + c):
            lp_cone("manche_b", (s * 0.36, 0, 1.03), (s * 0.45, -0.02, 0.86), 0.082, "h_basket", n=8, r2=0.07)
            lp_cone("poignet", (s * 0.442, -0.018, 0.87), (s * 0.455, -0.02, 0.84), 0.08, "h_orange", n=8, r2=0.08)
        with Os("cuisse_" + c):
            lp_boule("jambe_s", (s * 0.12, 0, 0.66), 0.12, "h_basket", sz=1.5, sub=1)
        with Os("jambe_" + c):
            lp_cone("bague_j", (s * 0.11, 0, 0.44), (s * 0.11, 0, 0.48), 0.095, "h_orange", n=8, r2=0.095)
            lp_boule("mollet", (s * 0.11, 0.01, 0.3), 0.1, "h_basket", sz=1.35, sub=1)


VARIANTES = {"heros_" + f.__name__: f for f in (aventurier, magicien, athlete, scientifique, combattant, policier, medecin, ingenieur, batisseur, pilote,
             survivaliste, artiste, hors_la_loi, entrepreneur, samourai, furry, conducteur, floriste,
             skin_fkc, skin_mcdon, skin_gigachad, skin_gigachat, skin_banane, skin_cone, skin_sus)}
SEUL = os.environ.get("SEUL", "")
if SEUL:
    VARIANTES = {k: f for k, f in VARIANTES.items() if k[6:] in SEUL.split(",")}

os.makedirs(OUT, exist_ok=True)
for nom, fn in VARIANTES.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_heros()
    PARTS.clear()
    ATTACHES.clear()
    extra = fn()
    morceaux = list(PARTS)
    # chaque morceau : un groupe de sommets au nom de son os, poids 1
    for o in morceaux:
        if o.vertex_groups:  # queue souple, déjà pondérée
            continue
        vg = o.vertex_groups.new(name=ATTACHES[o.name])
        vg.add([v.index for v in o.data.vertices], 1.0, "REPLACE")
    arm = squelette(extra)
    if fn == furry and os.environ.get("FURRY_SOURCES"):
        from chat_furry import sources
        morceaux = sources(arm, morceaux, os.environ["FURRY_SOURCES"])
    bpy.ops.object.select_all(action="DESELECT")
    for o in morceaux:
        o.select_set(True)
    bpy.context.view_layer.objects.active = morceaux[0]
    bpy.ops.object.join()
    corps_obj = bpy.context.active_object
    corps_obj.name = "corps"
    corps_obj.parent = arm
    md = corps_obj.modifiers.new("squelette", "ARMATURE")
    md.object = arm
    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    corps_obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, nom + ".glb"), export_format="GLB", use_selection=True, export_apply=True,
                              export_yup=True, export_materials="EXPORT", export_animations=False, export_skins=True)
    print("HEROS", nom, len(corps_obj.data.polygons), "faces,", len(arm.data.bones), "os")
    if RENDUS:
        os.makedirs(RENDUS, exist_ok=True)
        studio(taille=(500, 700), echantillons=24)
        camera(V((0, 0, 1.0)), 3.6, 0.35, angle_deg=-25.0, focale=50)
        rendre(os.path.join(RENDUS, nom + ".png"))
