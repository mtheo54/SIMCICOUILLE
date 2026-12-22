# Faune low poly du monde du dessus (designs originaux), dans Blender, sans interface :
#   blender -b --factory-startup --python make_faune.py -- <dossier .glb> [<dossier des rendus>]
#
# Même style que le bestiaire : facettes plates, couleurs franches, silhouettes rondes de dessin animé.
# Chaque animal est exporté en PIÈCES SÉPARÉES dont l'origine est sur l'articulation : corps, tete, queue,
# patte_ag / patte_ad (avant gauche / droite), patte_arg / patte_ard (arrière), aile_g / aile_d (oiseau).
# Godot les anime par code (pantin.gd : ressorts, écrasement-étirement). Face vers −Y (Godot +Z).

import bpy, bmesh, sys, os, math, random
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from lowpoly_base import *
from lowpoly_base import _fin

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = ARGS[0]
RENDUS = ARGS[1] if len(ARGS) > 1 else ""

FAUNE = {"f_fauve": (0.72, 0.45, 0.22), "f_fauve_c": (0.92, 0.78, 0.58), "f_gris": (0.6, 0.56, 0.52), "f_roux": (0.95, 0.45, 0.1),
         "f_brun": (0.32, 0.2, 0.12), "f_brun_c": (0.55, 0.36, 0.2), "f_laine": (0.97, 0.96, 0.92), "f_bois": (0.85, 0.75, 0.55),
         "f_bec": (1.0, 0.65, 0.1), "f_bleu": (0.25, 0.5, 0.95), "f_rose": (0.95, 0.6, 0.6)}


def mats_faune():
    mats_lp()
    for k, c in FAUNE.items():
        m = bpy.data.materials.new(k)
        m.use_nodes = True
        b = m.node_tree.nodes.get("Principled BSDF")
        b.inputs["Base Color"].default_value = (*c, 1)
        b.inputs["Roughness"].default_value = 0.85
        M[k] = m


def yeux(c, ecart, r, dy=-1):
    for s in (-1, 1):
        lp_boule("oeil", (c[0] + s * ecart, c[1], c[2]), r, "lp_blanc", sy=0.6, sub=1)
        lp_boule("pupille", (c[0] + s * ecart, c[1] + dy * r * 0.5, c[2]), r * 0.55, "lp_noir", sy=0.5, sub=1)


def pattes(av, ar, hanche, epaisseur, mat, sabot=None):
    """4 pattes : av/ar = y avant/arrière, hanche = (écart x, hauteur)"""
    ex, hz = hanche
    for nom, y in (("patte_ag", av), ("patte_arg", ar)):
        for s, cote in ((-1, "g"), (1, "d")):
            n = nom[:-1] + cote
            with Piece(n, (s * ex, y, hz)):
                lp_cone("patte", (s * ex, y, hz), (s * ex, y, 0.04), epaisseur, mat, n=5, r2=epaisseur * 0.7)
                if sabot:
                    lp_bloc("sabot", (s * ex, y - 0.01, 0.04), (epaisseur * 1.6, epaisseur * 1.8, 0.08), sabot)


def cerf():
    with Piece("corps", (0, 0, 1.15)):
        lp_boule("corps", (0, 0, 1.15), 0.5, "f_fauve", sx=0.72, sy=1.45, sz=0.72)
        lp_boule("ventre", (0, 0.05, 1.0), 0.38, "f_fauve_c", sx=0.8, sy=1.4, sz=0.6)
        lp_cone("cou", (0, -0.5, 1.3), (0, -0.8, 1.85), 0.17, "f_fauve", n=6, r2=0.12)
    with Piece("tete", (0, -0.8, 1.85)):
        lp_boule("tete", (0, -0.95, 1.98), 0.19, "f_fauve", sy=1.5, sz=0.9)
        lp_boule("museau", (0, -1.2, 1.92), 0.09, "lp_noir", sub=1)
        yeux((0, -1.03, 2.05), 0.12, 0.05)
        for s in (-1, 1):
            lp_cone("oreille", (s * 0.15, -0.9, 2.1), (s * 0.35, -0.88, 2.2), 0.07, "f_fauve_c", n=4)
            lp_tube("bois", (s * 0.08, -0.88, 2.15), (s * 0.3, -0.85, 2.6), 0.03, "f_bois", n=4)
            lp_tube("bois2", (s * 0.3, -0.85, 2.6), (s * 0.5, -0.8, 2.9), 0.025, "f_bois", n=4)
            lp_tube("bois3", (s * 0.22, -0.86, 2.45), (s * 0.15, -1.0, 2.75), 0.022, "f_bois", n=4)
    with Piece("queue", (0, 0.72, 1.3)):
        lp_cone("queue", (0, 0.72, 1.3), (0, 0.85, 1.2), 0.08, "lp_blanc", n=5)
    pattes(-0.45, 0.45, (0.2, 1.0), 0.07, "f_fauve", "lp_noir")


def lapin():
    with Piece("corps", (0, 0, 0.2)):
        lp_boule("corps", (0, 0.03, 0.2), 0.17, "f_gris", sx=0.9, sy=1.25, sz=0.95)
        lp_boule("ventre", (0, -0.05, 0.16), 0.11, "lp_blanc", sub=1)
    with Piece("tete", (0, -0.15, 0.3)):
        lp_boule("tete", (0, -0.2, 0.36), 0.12, "f_gris", sy=1.1)
        yeux((0, -0.29, 0.4), 0.07, 0.035)
        lp_boule("nez", (0, -0.33, 0.34), 0.025, "f_rose", sub=1)
        for s in (-1, 1):
            lp_cone("oreille", (s * 0.05, -0.18, 0.44), (s * 0.09, -0.12, 0.72), 0.045, "f_gris", n=4, r2=0.03)
            lp_cone("oreille_in", (s * 0.05, -0.19, 0.46), (s * 0.09, -0.135, 0.68), 0.025, "f_rose", n=4)
    with Piece("queue", (0, 0.2, 0.22)):
        lp_boule("pompon", (0, 0.22, 0.22), 0.06, "lp_blanc", sub=1)
    for s, cote in ((-1, "g"), (1, "d")):
        with Piece("patte_a" + cote, (s * 0.07, -0.1, 0.12)):
            lp_cone("patte", (s * 0.07, -0.1, 0.12), (s * 0.07, -0.12, 0.02), 0.03, "f_gris", n=4)
        with Piece("patte_ar" + cote, (s * 0.1, 0.1, 0.12)):
            lp_bloc("patte", (s * 0.1, 0.06, 0.04), (0.07, 0.2, 0.08), "f_gris")


def renard():
    with Piece("corps", (0, 0, 0.42)):
        lp_boule("corps", (0, 0, 0.42), 0.2, "f_roux", sx=0.85, sy=1.75, sz=0.85)
        lp_boule("poitrail", (0, -0.25, 0.38), 0.13, "lp_blanc", sub=1)
    with Piece("tete", (0, -0.32, 0.5)):
        lp_boule("tete", (0, -0.4, 0.56), 0.14, "f_roux", sy=1.0)
        lp_cone("museau", (0, -0.48, 0.54), (0, -0.68, 0.52), 0.08, "lp_blanc", n=5)
        lp_boule("truffe", (0, -0.69, 0.52), 0.025, "lp_noir", sub=1)
        yeux((0, -0.52, 0.6), 0.065, 0.03)
        for s in (-1, 1):
            lp_cone("oreille", (s * 0.08, -0.38, 0.66), (s * 0.12, -0.36, 0.84), 0.06, "f_roux", n=4)
    with Piece("queue", (0, 0.32, 0.45)):
        lp_boule("queue", (0, 0.55, 0.42), 0.13, "f_roux", sy=2.0, sz=0.9)
        lp_boule("bout", (0, 0.8, 0.4), 0.08, "lp_blanc", sy=1.2)
    pattes(-0.2, 0.2, (0.09, 0.34), 0.035, "lp_noir")


def sanglier():
    with Piece("corps", (0, 0, 0.55)):
        lp_boule("corps", (0, 0.05, 0.55), 0.42, "f_brun", sx=0.8, sy=1.4, sz=0.85, sub=1, bruit=0.08)
        for k in range(5):
            lp_cone("criniere", (0, -0.35 + k * 0.17, 0.85), (0, -0.33 + k * 0.17, 1.02), 0.07, "lp_noir", n=4)
    with Piece("tete", (0, -0.45, 0.6)):
        lp_boule("tete", (0, -0.62, 0.55), 0.26, "f_brun", sy=1.3, sz=0.9)
        lp_cone("groin", (0, -0.85, 0.48), (0, -0.98, 0.46), 0.11, "f_rose", n=6, r2=0.1)
        yeux((0, -0.78, 0.66), 0.1, 0.035)
        for s in (-1, 1):
            lp_cone("defense", (s * 0.1, -0.86, 0.45), (s * 0.16, -0.95, 0.6), 0.03, "lp_blanc", n=4)
            lp_cone("oreille", (s * 0.15, -0.55, 0.75), (s * 0.24, -0.5, 0.9), 0.06, "f_brun", n=4)
    with Piece("queue", (0, 0.62, 0.62)):
        lp_tube("queue", (0, 0.62, 0.62), (0, 0.72, 0.45), 0.02, "lp_noir", n=4)
    pattes(-0.32, 0.38, (0.17, 0.4), 0.07, "f_brun", "lp_noir")


def ours():
    with Piece("corps", (0, 0, 0.95)):
        lp_boule("corps", (0, 0.05, 0.95), 0.68, "f_brun_c", sx=0.85, sy=1.35, sz=0.85, sub=1, bruit=0.06)
        lp_boule("bosse", (0, -0.3, 1.35), 0.4, "f_brun_c", sub=1)
    with Piece("tete", (0, -0.7, 1.2)):
        lp_boule("tete", (0, -0.9, 1.25), 0.33, "f_brun_c", sy=1.0)
        lp_boule("museau", (0, -1.17, 1.17), 0.15, "f_fauve_c", sy=1.1)
        lp_boule("truffe", (0, -1.3, 1.2), 0.05, "lp_noir", sub=1)
        yeux((0, -1.12, 1.35), 0.14, 0.045)
        for s in (-1, 1):
            lp_boule("oreille", (s * 0.24, -0.82, 1.52), 0.1, "f_brun_c", sy=0.6, sub=1)
    with Piece("queue", (0, 0.85, 1.0)):
        lp_boule("queue", (0, 0.9, 1.0), 0.09, "f_brun_c", sub=1)
    pattes(-0.45, 0.5, (0.3, 0.75), 0.16, "f_brun_c", "f_brun")


def mouton():
    with Piece("corps", (0, 0, 0.6)):
        for k in range(9):
            a = k * 0.7
            lp_boule("laine", (math.cos(a) * 0.22, -0.3 + k * 0.075, 0.62 + math.sin(a * 1.7) * 0.12), 0.26, "f_laine", sub=1, bruit=0.1, graine=k)
    with Piece("tete", (0, -0.45, 0.72)):
        lp_boule("tete", (0, -0.62, 0.7), 0.16, "lp_noir", sy=1.3)
        lp_boule("toupet", (0, -0.55, 0.85), 0.12, "f_laine", sub=1)
        yeux((0, -0.74, 0.76), 0.08, 0.04)
        for s in (-1, 1):
            lp_bloc("oreille", (s * 0.18, -0.58, 0.74), (0.14, 0.06, 0.06), "lp_noir", rot=(0, s * 0.4, 0))
    with Piece("queue", (0, 0.42, 0.65)):
        lp_boule("queue", (0, 0.46, 0.62), 0.08, "f_laine", sub=1)
    pattes(-0.25, 0.28, (0.14, 0.42), 0.045, "lp_noir")


def _oiseau(mat):
    with Piece("corps", (0, 0, 0.0)):
        lp_boule("corps", (0, 0, 0), 0.1, mat, sy=1.5, sz=0.85)
        lp_boule("ventre", (0, -0.03, -0.03), 0.07, "lp_blanc", sub=1)
    with Piece("tete", (0, -0.12, 0.05)):
        lp_boule("tete", (0, -0.16, 0.08), 0.065, mat)
        lp_cone("bec", (0, -0.2, 0.07), (0, -0.28, 0.06), 0.025, "f_bec", n=4)
        yeux((0, -0.2, 0.1), 0.035, 0.016)
    with Piece("queue", (0, 0.14, 0.0)):
        lp_bloc("queue", (0, 0.2, 0.0), (0.08, 0.14, 0.015), mat)
    for s, cote in ((-1, "g"), (1, "d")):
        with Piece("aile_" + cote, (s * 0.06, 0.0, 0.03)):
            lp_bloc("aile", (s * 0.17, 0.02, 0.03), (0.24, 0.12, 0.015), mat, rot=(0, 0, 0))
            lp_bloc("bout", (s * 0.31, 0.05, 0.03), (0.08, 0.08, 0.012), "lp_noir")


def oiseau():
    _oiseau("f_bleu")


def oiseau_r():
    _oiseau("lp_rouge")


ANIMAUX = [cerf, lapin, renard, sanglier, ours, mouton, oiseau, oiseau_r]

os.makedirs(OUT, exist_ok=True)
for fn in ANIMAUX:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_faune()
    PARTS.clear()
    PIECES.clear()
    fn()
    objs = list(PIECES.values())
    exporter(objs, os.path.join(OUT, fn.__name__ + ".glb"))
    print("FAUNE", fn.__name__, len(objs), "pièces", sum(len(o.data.polygons) for o in objs), "faces")
    if RENDUS:
        os.makedirs(RENDUS, exist_ok=True)
        mn, mx = boite_englobante(objs)
        studio(taille=(500, 500), echantillons=16)
        centre = (mn + mx) * 0.5
        camera(centre, max((mx - mn).length, 0.3) * 1.7, (mx - mn).z * 0.3, angle_deg=-35.0, focale=50)
        rendre(os.path.join(RENDUS, "faune_" + fn.__name__ + ".png"))
