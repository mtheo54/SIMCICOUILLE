# Les gros boss du monde (designs originaux), dans Blender, sans interface :
#   blender -b --factory-startup --python make_boss.py -- <dossier .glb> [<dossier des rendus>]
# Mêmes conventions que make_lowpoly.py (face vers −Y, une pièce par articulation). Les boss « chaîne » (ryū, ver des
# sables, hydre) sont livrés en morceaux posés à l'origine : tête, mâchoire, anneaux, queue… Godot les enfile le long
# d'une trajectoire (scripts/arene/boss_chaine.gd) ; un anneau mesure 1 m de long et regarde vers −Y.

import bpy, bmesh, sys, os, math, random
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from outils_geo import *

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = ARGS[0]
RENDUS = ARGS[1] if len(ARGS) > 1 else ""

from lowpoly_base import *

N, NC = "lp_encre", "lp_encre_c"          # noir total, et noir à peine plus clair pour les reliefs


# ----------------------------------------------------------------------------- ryū noir

def ryu():
    """kokuryū : dragon japonais entièrement noir, crinière, moustaches, bois de cerf ; seuls les yeux et la gueule luisent"""
    with Piece("tete", (0, 0, 0)):
        lp_boule("crane", (0, -0.35, 0.12), 0.72, N, sx=0.95, sy=1.15, sz=0.8, sub=2, bruit=0.03, graine=1)
        # museau long, naseaux relevés, crête
        lp_cone("museau", (0, -0.8, 0.12), (0, -2.05, -0.02), 0.52, N, n=8, r2=0.32)
        lp_boule("nez", (0, -2.05, 0.06), 0.36, N, sx=1.15, sy=0.7, sz=0.75, sub=2)
        for s in (-1, 1):
            lp_boule("naseau", (s * 0.2, -2.18, 0.24), 0.15, NC, sub=1)
            lp_boule("trou", (s * 0.23, -2.3, 0.22), 0.06, "lp_rubis", sub=1)
            lp_bloc("arcade", (s * 0.4, -0.98, 0.52), (0.36, 0.62, 0.17), N, rot=(0.25, s * 0.35, s * -0.25), effile=0.7)
            lp_boule("oeil", (s * 0.44, -1.06, 0.36), 0.15, "lp_rubis", sx=0.6, sy=1.3, sz=0.62, sub=1)
            lp_cone("sourcil", (s * 0.46, -0.78, 0.58), (s * 0.95, -0.1, 1.08), 0.11, NC, n=4)
            # bois : tige, deux andouillers
            lp_cone("bois", (s * 0.34, -0.3, 0.6), (s * 0.62, 0.55, 1.45), 0.13, NC, n=6, r2=0.08)
            lp_cone("bois2", (s * 0.62, 0.55, 1.45), (s * 0.56, 1.35, 1.75), 0.08, NC, n=5)
            lp_cone("andouiller", (s * 0.5, 0.18, 1.08), (s * 0.98, 0.2, 1.68), 0.075, NC, n=5)
            lp_cone("andouiller2", (s * 0.62, 0.6, 1.47), (s * 0.95, 0.9, 2.02), 0.06, NC, n=5)
            lp_cone("oreille", (s * 0.55, -0.15, 0.4), (s * 1.18, 0.35, 0.52), 0.17, N, n=4)
            # moustaches qui ondulent vers l'arrière (relief fixe ; la tête leur donne le mouvement)
            p0 = V((s * 0.32, -2.1, 0.08))
            for k in range(7):
                p1 = p0 + V((s * (0.3 - k * 0.05), 0.12 + k * 0.07, math.sin(k * 1.1) * 0.24))
                lp_cone("moustache", p0, p1, 0.06 - k * 0.007, NC, n=4, r2=0.053 - k * 0.007)
                p0 = p1
            for k in range(6):
                y = -1.98 + k * 0.2
                lp_cone("croc", (s * (0.27 + k * 0.02), y, -0.12), (s * (0.29 + k * 0.02), y - 0.03, -0.12 - (0.38 if k == 0 else 0.17)), 0.06 if k == 0 else 0.045, "lp_os", n=4)
        # crinière : mèches en couronne, rejetées en arrière
        rnd = random.Random(4)
        for k in range(26):
            a = k / 26 * math.tau
            r = 0.58
            x, z = math.cos(a) * r, 0.12 + math.sin(a) * r
            L = rnd.uniform(0.9, 1.55) * (1.15 if math.sin(a) > 0 else 0.8)
            lp_cone("meche", (x, -0.05, z), (x * 1.75, L, z + (z - 0.12) * 0.75 + rnd.uniform(-0.15, 0.15)), 0.2, N if k % 3 else NC, n=4)
        for k in range(4):
            lp_cone("epi", (0, -0.75 + k * 0.32, 0.6), (0, -0.4 + k * 0.4, 1.02 + 0.06 * k), 0.13, NC, n=4)
    with Piece("machoire", (0, -0.55, -0.22)):
        lp_cone("machoire", (0, -0.55, -0.26), (0, -1.88, -0.36), 0.4, N, n=7, r2=0.24)
        lp_bloc("langue", (0, -1.25, -0.13), (0.26, 1.1, 0.06), "lp_rubis")
        for s in (-1, 1):
            for k in range(5):
                lp_cone("croc", (s * 0.23, -1.82 + k * 0.22, -0.18), (s * 0.24, -1.84 + k * 0.22, 0.02 + (0.14 if k == 0 else 0)), 0.045, "lp_os", n=4)
        for k in range(5):
            lp_cone("barbe", ((k - 2) * 0.11, -1.5 + abs(k - 2) * 0.15, -0.5), ((k - 2) * 0.2, -1.0 + abs(k - 2) * 0.1, -1.25 + abs(k - 2) * 0.15), 0.12, NC, n=4)
    with Piece("seg", (0, 0, 0)):
        lp_cone("tube", (0, 0.62, 0), (0, -0.62, 0), 0.6, N, n=10, r2=0.6)
        # écailles en tuiles : trois rangs qui se chevauchent
        for j in range(3):
            for k in range(7):
                a = math.radians(-10 + k * 200 / 6 + (15 if j % 2 else 0))
                y = 0.3 - j * 0.36
                lp_bloc("ecaille", (math.cos(a) * 0.6, y, math.sin(a) * 0.6), (0.09, 0.42, 0.34), NC if (j + k) % 2 else N, rot=(0, -a, 0), effile=0.8)
        lp_bloc("ventre", (0, 0, -0.52), (0.62, 1.05, 0.2), NC, effile=1.1)
        # crête dorsale en flammes
        for k in range(2):
            lp_cone("flamme", (0, 0.1 - k * 0.5, 0.5), (0, 0.75 - k * 0.5, 1.12), 0.2, N, n=4)
    with Piece("queue", (0, 0, 0)):
        lp_cone("bout", (0, -0.6, 0), (0, 1.3, 0.05), 0.6, N, n=8, r2=0.18)
        rnd = random.Random(9)
        for k in range(13):
            a = k / 13 * math.tau
            lp_cone("panache", (math.cos(a) * 0.16, 1.0, math.sin(a) * 0.16), (math.cos(a) * 0.75, 2.6 + rnd.uniform(-0.3, 0.7), math.sin(a) * 0.75), 0.2, N if k % 2 else NC, n=4)
        lp_cone("pointe", (0, 1.2, 0), (0, 3.7, 0.15), 0.24, N, n=5)
    for s, c in ((-1, "g"), (1, "d")):
        with Piece("patte_" + c, (0, 0, 0)):
            lp_boule("epaule", (s * 0.15, 0, -0.1), 0.42, N, sy=1.2, sub=1)
            lp_cone("bras", (s * 0.2, 0, -0.15), (s * 0.85, 0.55, -0.75), 0.3, N, n=7, r2=0.18)
            lp_cone("avant", (s * 0.85, 0.55, -0.75), (s * 0.95, -0.35, -1.35), 0.19, N, n=6, r2=0.13)
            for k in range(3):
                lp_cone("flamme", (s * 0.85, 0.5 - k * 0.12, -0.72 - k * 0.12), (s * 1.0, 1.25 - k * 0.2, -0.55 - k * 0.2), 0.12, NC, n=4)
            for k in range(4):
                a = (k - 1.5) * 0.45
                q = V((s * 0.95 + math.sin(a) * 0.38, -0.35 - math.cos(a) * 0.36, -1.45))
                lp_cone("doigt", (s * 0.95, -0.35, -1.35), q, 0.11, N, n=5, r2=0.075)
                lp_cone("griffe", q, q + V((math.sin(a) * 0.2, -math.cos(a) * 0.26, -0.24)), 0.075, "lp_os" if False else NC, n=4)
    with Piece("perle", (0, 0, 0)):
        lp_boule("perle", (0, 0, 0), 0.34, "lp_rubis", sub=2)


# ----------------------------------------------------------------------------- ver des sables

def ver():
    """ver des sables : anneaux cuirassés, gueule ronde en trois couronnes de dents"""
    with Piece("tete", (0, 0, 0)):
        lp_cone("cou", (0, 0.6, 0), (0, -0.7, 0), 0.6, "lp_sable", n=10, r2=0.78)
        lp_cone("levre", (0, -0.6, 0), (0, -0.95, 0), 0.86, "lp_brun", n=10, r2=0.7)
        lp_cone("gorge", (0, -0.9, 0), (0, -0.97, 0), 0.62, "lp_noir", n=10, r2=0.6)
        lp_boule("braise", (0, -0.9, 0), 0.26, "lp_lave", sy=0.4, sub=1)
        for c, (r, n, L) in enumerate(((0.62, 12, 0.42), (0.44, 9, 0.3))):
            for k in range(n):
                a = k / n * math.tau + c * 0.3
                lp_cone("dent", (math.cos(a) * r, -0.93, math.sin(a) * r), (math.cos(a) * r * 0.62, -0.95 - L, math.sin(a) * r * 0.62), 0.085, "lp_os", n=4)
        for k in range(8):
            a = k / 8 * math.tau + 0.2
            lp_cone("piquant", (math.cos(a) * 0.72, -0.2, math.sin(a) * 0.72), (math.cos(a) * 1.15, 0.5, math.sin(a) * 1.15), 0.15, "lp_brun", n=4)
            if k % 2:
                lp_boule("oeil", (math.cos(a) * 0.78, -0.62, math.sin(a) * 0.78), 0.09, "lp_rubis", sub=1)
    with Piece("machoire", (0, -0.75, 0)):
        for k in range(3):
            a = k / 3 * math.tau + math.pi / 2
            lp_cone("mandibule", (math.cos(a) * 0.72, -0.75, math.sin(a) * 0.72), (math.cos(a) * 0.98, -1.35, math.sin(a) * 0.98), 0.2, "lp_brun", n=5, r2=0.14)
            lp_cone("crochet", (math.cos(a) * 0.98, -1.33, math.sin(a) * 0.98), (math.cos(a) * 0.42, -1.95, math.sin(a) * 0.42), 0.14, "lp_noir", n=5)
    with Piece("seg", (0, 0, 0)):
        lp_cone("anneau", (0, 0.58, 0), (0, -0.2, 0), 0.52, "lp_sable", n=10, r2=0.66)
        lp_cone("anneau2", (0, -0.18, 0), (0, -0.58, 0), 0.66, "lp_brun", n=10, r2=0.54)
        for k in range(5):
            a = math.radians(10 + k * 40)
            lp_bloc("plaque", (math.cos(a) * 0.62, 0.1, math.sin(a) * 0.62), (0.16, 0.62, 0.36), "lp_sable", rot=(0, -a, 0), effile=0.75)
        lp_cone("epine", (0, 0.05, 0.6), (0, 0.5, 1.0), 0.16, "lp_brun", n=4)
    with Piece("queue", (0, 0, 0)):
        lp_cone("bout", (0, -0.6, 0), (0, 1.9, 0), 0.58, "lp_sable", n=9)
        for k in range(4):
            a = k / 4 * math.tau
            lp_cone("crochet", (math.cos(a) * 0.3, 0.7, math.sin(a) * 0.3), (math.cos(a) * 0.6, 1.8, math.sin(a) * 0.6), 0.12, "lp_brun", n=4)


# ----------------------------------------------------------------------------- hydre

def hydre():
    """hydre des marais : masse vaseuse, cous souples, têtes à collerette ; quand on la blesse, il en repousse"""
    with Piece("corps", (0, 0, 0)):
        lp_boule("dos", (0, 0.5, 0.6), 2.3, "lp_vert_fonce", sx=1.05, sy=1.25, sz=0.72, sub=2, bruit=0.06, graine=3)
        lp_boule("ventre", (0, 0.2, 0.3), 2.2, "lp_boue", sx=1.05, sy=1.15, sz=0.5, sub=2, bruit=0.05, graine=5)
        rnd = random.Random(2)
        for k in range(16):
            a, e = rnd.uniform(0, math.tau), rnd.uniform(0.5, 1.3)
            lp_boule("pustule", (math.cos(a) * math.cos(e) * 2.3, 0.5 + math.sin(a) * math.cos(e) * 2.7, 0.6 + math.sin(e) * 1.6), rnd.uniform(0.14, 0.28), "lp_acide" if k % 4 == 0 else "lp_boue", sub=1)
        for k in range(6):
            lp_cone("epine", (0, -0.4 + k * 0.6, 2.1 - k * 0.14), (0, 0.1 + k * 0.66, 3.0 - k * 0.25), 0.34, "lp_ecorce_f", n=4)
        for s in (-1, 1):
            for y in (-1.3, 1.7):
                lp_cone("patte", (s * 1.7, y, 0.8), (s * 2.7, y - 0.5, 0.05), 0.62, "lp_vert_fonce", n=7, r2=0.45)
                for k in range(3):
                    lp_cone("griffe", (s * 2.7 + (k - 1) * 0.3, y - 0.8, 0.15), (s * 2.8 + (k - 1) * 0.42, y - 1.4, 0.02), 0.13, "lp_os", n=4)
    with Piece("tete", (0, 0, 0)):
        lp_boule("crane", (0, -0.2, 0.08), 0.62, "lp_vert_fonce", sx=0.95, sy=1.2, sz=0.75, sub=2, bruit=0.03, graine=1)
        lp_cone("museau", (0, -0.6, 0.05), (0, -1.65, -0.05), 0.46, "lp_vert_fonce", n=7, r2=0.26)
        for s in (-1, 1):
            lp_bloc("arcade", (s * 0.34, -0.72, 0.42), (0.3, 0.5, 0.13), "lp_ecorce_f", rot=(0.3, s * 0.3, 0))
            lp_boule("oeil", (s * 0.37, -0.78, 0.3), 0.13, "lp_acide", sz=0.7, sub=1)
            for k in range(5):
                a = math.radians(-20 + k * 32)
                lp_cone("collerette", (s * math.cos(a) * 0.5, 0.05, 0.08 + math.sin(a) * 0.5), (s * math.cos(a) * 1.25, 0.55, 0.08 + math.sin(a) * 1.25), 0.2, "lp_automne", n=4)
            for k in range(4):
                lp_cone("croc", (s * 0.22, -1.55 + k * 0.24, -0.15), (s * 0.23, -1.58 + k * 0.24, -0.48 if k == 0 else -0.32), 0.05, "lp_os", n=4)
            lp_cone("corne", (s * 0.25, -0.15, 0.5), (s * 0.42, 0.55, 0.92), 0.11, "lp_os", n=5)
    with Piece("machoire", (0, -0.35, -0.2)):
        lp_cone("machoire", (0, -0.35, -0.24), (0, -1.5, -0.32), 0.36, "lp_boue", n=7, r2=0.2)
        lp_bloc("langue", (0, -0.95, -0.14), (0.2, 0.9, 0.05), "lp_rose")
        for s in (-1, 1):
            for k in range(3):
                lp_cone("croc", (s * 0.18, -1.42 + k * 0.26, -0.16), (s * 0.19, -1.44 + k * 0.26, 0.04), 0.04, "lp_os", n=4)
    with Piece("seg", (0, 0, 0)):
        lp_cone("tube", (0, 0.62, 0), (0, -0.62, 0), 0.6, "lp_vert_fonce", n=9, r2=0.6)
        lp_bloc("ventre", (0, 0, -0.5), (0.66, 1.1, 0.24), "lp_boue")
        for s in (-1, 1):
            lp_boule("tache", (s * 0.5, 0.1, 0.25), 0.2, "lp_boue", sub=1)
        lp_cone("epine", (0, -0.1, 0.5), (0, 0.45, 1.0), 0.17, "lp_automne", n=4)


# ----------------------------------------------------------------------------- boss à pattes (pantins)

def roi_gobelin():
    """Grosh, roi des gobelins : une montagne de gras, couronne de travers, cape volée, massue à crâne"""
    with Piece("corps", (0, 0, 1.4)):
        lp_boule("panse", (0, -0.15, 2.0), 1.35, "lp_vert", sx=1.1, sy=1.0, sz=0.92, sub=2, bruit=0.025, graine=1)
        lp_boule("torse", (0, 0.05, 3.1), 1.05, "lp_vert", sx=1.2, sy=0.9, sz=0.8, sub=2)
        lp_boule("nombril", (0, -1.48, 1.9), 0.1, "lp_vert_fonce", sub=0)
        lp_cone("ceinture", (0, -0.1, 1.2), (0, -0.1, 1.55), 1.3, "lp_ecorce", n=12, r2=1.36)
        lp_boule("boucle", (0, -1.42, 1.38), 0.3, "lp_or", sy=0.5, sub=1)
        lp_bloc("pagne", (0, -1.22, 0.85), (0.9, 0.1, 0.85), "lp_rouge", rot=(-0.15, 0, 0), effile=1.2)
        for k in range(11):
            a = k / 11 * math.tau
            lp_boule("fourrure", (math.cos(a) * 1.12, 0.05 + math.sin(a) * 0.85, 3.62), 0.34, "lp_creme", sub=1, bruit=0.15, graine=k)
        for k in range(7):
            a = -0.6 + k * 0.2
            lp_cone("croc_collier", (math.sin(a) * 1.1, -1.0 * math.cos(a) - 0.05, 3.25), (math.sin(a) * 1.15, -1.12 * math.cos(a) - 0.1, 2.88), 0.09, "lp_os", n=4)
    with Piece("echarpe", (0, 0.8, 3.6)):
        for k in range(5):
            x = (k - 2) * 0.55
            lp_bloc("cape", (x * 1.15, 1.35, 2.15), (0.6, 0.09, 3.0 - abs(k - 2) * 0.2), "lp_rouge" if k % 2 == 0 else "lp_violet", rot=(0.16, 0, (2 - k) * 0.12))
    with Piece("tete", (0, -0.2, 3.75)):
        lp_boule("crane", (0, -0.35, 4.3), 0.85, "lp_vert", sx=1.1, sy=0.95, sz=0.85, sub=2)
        lp_bloc("machoire", (0, -0.72, 3.88), (1.15, 0.75, 0.42), "lp_vert", effile=1.1)
        for s in (-1, 1):
            lp_cone("oreille", (s * 0.8, -0.2, 4.4), (s * 1.85, 0.15, 4.75), 0.32, "lp_vert", n=5)
            lp_tube("anneau", (s * 1.5, -0.02, 4.32), (s * 1.5, 0.05, 4.62), 0.09, "lp_or", n=6)
            oeil("oeil", (s * 0.33, -1.08, 4.45), 0.17, iris="lp_rouge", fache=0.4, cote=-s)
            lp_cone("defense", (s * 0.38, -1.08, 4.0), (s * 0.45, -1.22, 4.48), 0.11, "lp_os", n=5)
        lp_boule("nez", (0, -1.2, 4.2), 0.24, "lp_vert_fonce", sy=1.3, sub=1)
        lp_bloc("bouche", (0, -1.1, 3.98), (0.7, 0.08, 0.1), "lp_noir")
        # couronne de travers
        lp_cone("couronne", (0.12, -0.25, 4.92), (0.2, -0.22, 5.2), 0.62, "lp_or", n=10, r2=0.7)
        for k in range(8):
            a = k / 8 * math.tau
            lp_cone("pointe", (0.2 + math.cos(a) * 0.62, -0.22 + math.sin(a) * 0.62, 5.15), (0.22 + math.cos(a) * 0.72, -0.2 + math.sin(a) * 0.72, 5.62), 0.17, "lp_or", n=4)
            if k % 2 == 0:
                lp_boule("joyau", (0.16 + math.cos(a) * 0.66, -0.24 + math.sin(a) * 0.66, 5.06), 0.09, "lp_rubis", sub=0)
    for s, n in ((-1, "g"), (1, "d")):
        with Piece("bras_" + n, (s * 1.2, 0, 3.3)):
            lp_boule("epaule", (s * 1.35, 0, 3.25), 0.55, "lp_vert", sub=1)
            lp_cone("bras", (s * 1.4, 0, 3.15), (s * 1.7, 0.0, 2.3), 0.42, "lp_vert", n=7, r2=0.36)
        with Piece("avant_" + n, (s * 1.7, 0, 2.3), "bras_" + n):
            lp_boule("coude", (s * 1.7, 0, 2.3), 0.38, "lp_vert", sub=1)
            lp_cone("avant", (s * 1.7, 0, 2.3), (s * 1.84, -0.2, 1.62), 0.35, "lp_vert", n=7, r2=0.4)
            lp_cone("bracelet", (s * 1.82, -0.18, 1.72), (s * 1.87, -0.26, 1.42), 0.45, "lp_ecorce", n=8, r2=0.43)
            lp_boule("poing", (s * 1.92, -0.36, 1.12), 0.46, "lp_vert_fonce", sub=1)
            if n == "d":
                lp_cone("manche", (1.92, -0.01, 1.02), (1.96, -1.86, 1.47), 0.13, "lp_brun", n=6, r2=0.17)
                lp_boule("massue", (1.97, -2.41, 1.62), 0.72, "lp_os", sx=0.9, sz=1.0, sub=2, bruit=0.03, graine=2)
                for t in (-1, 1):
                    lp_boule("orbite", (1.97 + t * 0.27, -2.91, 1.82), 0.18, "lp_noir", sub=1)
                for k in range(5):
                    a = k * 1.25
                    lp_cone("clou", (1.97 + math.cos(a) * 0.55, -2.31, 1.62 + math.sin(a) * 0.6), (1.97 + math.cos(a) * 1.05, -2.26, 1.62 + math.sin(a) * 1.1), 0.12, "lp_gris", n=4)
        with Piece("pied_" + n, (s * 0.6, 0, 1.2)):
            lp_cone("jambe", (s * 0.6, 0, 1.3), (s * 0.68, 0, 0.3), 0.5, "lp_vert", n=7, r2=0.36)
            lp_bloc("pied", (s * 0.7, -0.28, 0.17), (0.75, 1.15, 0.34), "lp_vert_fonce", effile=0.8)
            for k in range(3):
                lp_cone("ongle", (s * 0.7 + (k - 1) * 0.24, -0.82, 0.18), (s * 0.7 + (k - 1) * 0.26, -1.05, 0.08), 0.09, "lp_os", n=4)


def chene():
    """le Vieux Chêne : arbre millénaire au visage creusé, barbe de mousse, ramure d'automne, poings de racines"""
    with Piece("corps", (0, 0, 1.6)):
        lp_cone("tronc", (0, 0, 0.9), (0, 0.1, 4.6), 1.35, "lp_ecorce", n=9, r2=1.0)
        for k in range(9):
            a = k / 9 * math.tau
            lp_bloc("ecorce", (math.cos(a) * 1.18, math.sin(a) * 1.18, 2.7), (0.2, 0.42, 3.2), "lp_ecorce_f" if k % 2 else "lp_ecorce", rot=(0, 0, a), effile=0.75)
        for k in range(8):
            a = k / 8 * math.tau + 0.2
            lp_cone("racine", (math.cos(a) * 0.95, math.sin(a) * 0.95, 1.3), (math.cos(a) * 1.75, math.sin(a) * 1.75, 0.75), 0.36, "lp_ecorce", n=5)
    with Piece("tete", (0, 0.1, 4.4)):
        lp_cone("haut", (0, 0.1, 4.4), (0, 0.15, 5.9), 1.12, "lp_ecorce", n=9, r2=0.85)
        for s in (-1, 1):
            lp_bloc("orbite", (s * 0.42, -0.92, 5.2), (0.52, 0.3, 0.4), "lp_ecorce_f", rot=(0, s * -0.3, 0))
            lp_boule("oeil", (s * 0.42, -1.05, 5.18), 0.15, "lp_oeil", sub=1)
            lp_bloc("sourcil", (s * 0.45, -1.1, 5.5), (0.72, 0.28, 0.2), "lp_feuille", rot=(0, s * -0.35, 0))
        lp_cone("nez", (0, -0.9, 5.05), (0.08, -1.7, 4.75), 0.22, "lp_ecorce", n=5, r2=0.12)
        lp_bloc("bouche", (0, -1.0, 4.55), (0.95, 0.3, 0.28), "lp_noir")
        for k in range(9):
            x = (k - 4) * 0.21
            lp_cone("barbe", (x, -1.02, 4.4), (x * 0.8, -1.25, 3.2 + abs(k - 4) * 0.2), 0.19, "lp_feuille" if k % 2 else "lp_vert_fonce", n=4)
        rnd = random.Random(6)
        for (x, y, z, r) in ((0, 0.3, 7.6, 1.7), (-1.6, 0.2, 6.9, 1.25), (1.6, 0.4, 7.0, 1.3), (0.3, 1.5, 6.9, 1.2), (-0.6, -0.6, 7.3, 1.1), (0.9, -0.5, 7.9, 0.95)):
            lp_boule("feuillage", (x, y, z), r, rnd.choice(["lp_automne", "lp_orange", "lp_rouge"]), sz=0.8, sub=2, bruit=0.09, graine=x)
        for s in (-1, 1):
            lp_cone("branche", (s * 0.5, 0.1, 5.7), (s * 1.6, 0.2, 6.9), 0.26, "lp_ecorce", n=5, r2=0.12)
        lp_boule("nid", (1.15, -0.75, 6.35), 0.32, "lp_sable", sz=0.5, sub=1)
        for k in range(3):
            lp_boule("oeuf", (1.05 + k * 0.12, -0.78, 6.5), 0.1, "lp_glace", sz=1.3, sub=1)
    for s, n in ((-1, "g"), (1, "d")):
        with Piece("bras_" + n, (s * 1.1, 0, 3.9)):
            lp_cone("bras", (s * 1.0, 0, 3.9), (s * 2.3, -0.1, 3.1), 0.42, "lp_ecorce", n=6, r2=0.34)
            lp_boule("touffe", (s * 1.7, 0.1, 3.75), 0.5, "lp_automne", sz=0.7, sub=1, bruit=0.1, graine=3)
        with Piece("avant_" + n, (s * 2.3, -0.1, 3.12), "bras_" + n):
            lp_boule("coude", (s * 2.3, -0.1, 3.12), 0.4, "lp_ecorce", sub=1, bruit=0.08, graine=s)
            lp_cone("avant", (s * 2.3, -0.1, 3.15), (s * 2.6, -0.5, 1.5), 0.36, "lp_ecorce", n=6, r2=0.5)
            lp_boule("poing", (s * 2.62, -0.6, 1.2), 0.62, "lp_ecorce_f", sub=1, bruit=0.12, graine=s)
            for k in range(4):
                lp_cone("doigt", (s * (2.35 + k * 0.18), -0.95, 1.1), (s * (2.25 + k * 0.24), -1.35, 0.55), 0.17, "lp_ecorce", n=4)
        with Piece("pied_" + n, (s * 0.65, 0, 1.2)):
            lp_cone("jambe", (s * 0.65, 0, 1.4), (s * 0.85, -0.05, 0.25), 0.55, "lp_ecorce", n=6, r2=0.62)
            for k in range(5):
                a = -math.pi / 2 + (k - 2) * 0.6
                lp_cone("orteil", (s * 0.85, -0.05, 0.3), (s * 0.85 + math.cos(a) * 1.15, math.sin(a) * 1.15, 0.05), 0.28, "lp_ecorce_f", n=4)


def yeti():
    """yéti des glaces : fourrure blanche en mèches, visage bleu, cornes de bouquetin, poings de glace"""
    def fourrure(c, r, n, L, graine, sx=1.0, sy=1.0, sz=1.0):
        rnd = random.Random(graine)
        for k in range(n):
            z = 1 - 2 * (k + 0.5) / n
            a = k * 2.4
            q = math.sqrt(1 - z * z)
            d = V((math.cos(a) * q * sx, math.sin(a) * q * sy, z * sz))
            if d.y < -0.75 and abs(d.z) < 0.4:
                continue
            p = V(c) + d * r * 0.86
            lp_cone("meche", p, p + d * L * 0.6 + V((0, 0, -L * rnd.uniform(0.5, 0.9))), 0.3, "lp_blanc" if k % 4 else "lp_glace", n=4)
    with Piece("corps", (0, 0, 1.5)):
        lp_boule("torse", (0, 0, 2.7), 1.35, "lp_blanc", sx=1.12, sy=0.88, sz=1.05, sub=2, bruit=0.03, graine=1)
        lp_boule("bassin", (0, 0.05, 1.6), 0.95, "lp_blanc", sx=1.1, sub=1)
        lp_boule("poitrine", (0, -0.75, 2.85), 0.8, "lp_glace", sx=1.15, sy=0.62, sz=0.85, sub=1)
        fourrure((0, 0, 2.7), 1.4, 46, 0.75, 3, 1.1, 0.9, 1.0)
        for k in range(5):
            lp_cone("glace", ((k - 2) * 0.42, 0.85, 3.5 - abs(k - 2) * 0.15), ((k - 2) * 0.62, 1.4, 4.4 - abs(k - 2) * 0.35), 0.24, "lp_magie", n=5)
    with Piece("tete", (0, -0.45, 3.6)):
        lp_boule("crane", (0, -0.75, 3.95), 0.72, "lp_blanc", sz=0.95, sub=2)
        lp_boule("visage", (0, -1.12, 3.86), 0.55, "lp_bleu", sx=1.05, sy=0.65, sz=0.95, sub=1)
        lp_bloc("bouche", (0, -1.45, 3.58), (0.6, 0.12, 0.2), "lp_noir")
        for s in (-1, 1):
            lp_boule("oeil", (s * 0.22, -1.44, 4.02), 0.11, "lp_magie", sub=1)
            lp_bloc("sourcil", (s * 0.26, -1.42, 4.22), (0.48, 0.24, 0.17), "lp_blanc", rot=(0, s * -0.38, 0))
            lp_cone("croc", (s * 0.2, -1.5, 3.48), (s * 0.22, -1.56, 3.84), 0.08, "lp_os", n=4)
            p0 = V((s * 0.45, -0.7, 4.4))
            for k in range(5):
                p1 = p0 + V((s * (0.36 - k * 0.05), 0.1 + k * 0.13, 0.34 - k * 0.19))
                lp_cone("corne", p0, p1, 0.24 - k * 0.04, "lp_ecorce_f" if k % 2 else "lp_gris", n=6, r2=0.2 - k * 0.04)
                p0 = p1
        lp_boule("nez", (0, -1.52, 3.86), 0.12, "lp_noir", sx=1.3, sub=0)
        for k in range(7):
            lp_cone("barbe", ((k - 3) * 0.15, -1.2, 3.42), ((k - 3) * 0.17, -1.3, 2.9 + abs(k - 3) * 0.12), 0.13, "lp_blanc", n=4)
    for s, n in ((-1, "g"), (1, "d")):
        with Piece("bras_" + n, (s * 1.25, 0, 3.3)):
            lp_boule("epaule", (s * 1.4, 0, 3.25), 0.62, "lp_blanc", sub=1, bruit=0.08, graine=s)
            lp_cone("bras", (s * 1.45, 0, 3.1), (s * 1.78, 0.02, 2.15), 0.48, "lp_blanc", n=7, r2=0.44)
            fourrure((s * 1.62, 0, 2.65), 0.48, 9, 0.5, 7 + s)
        with Piece("avant_" + n, (s * 1.78, 0.02, 2.15), "bras_" + n):
            # de longs avant-bras de gorille, les griffes à hauteur de genou
            lp_boule("coude", (s * 1.78, 0.02, 2.15), 0.44, "lp_blanc", sub=1, bruit=0.06, graine=s)
            lp_cone("avant", (s * 1.78, 0.02, 2.15), (s * 1.92, -0.2, 1.15), 0.42, "lp_blanc", n=7, r2=0.56)
            fourrure((s * 1.87, -0.1, 1.55), 0.52, 14, 0.6, 17 + s)
            lp_boule("main", (s * 1.96, -0.34, 0.86), 0.5, "lp_bleu", sub=1)
            for k in range(4):
                lp_cone("griffe", (s * (1.69 + k * 0.18), -0.62, 0.74), (s * (1.66 + k * 0.2), -0.95, 0.3), 0.12, "lp_magie", n=4)
        with Piece("pied_" + n, (s * 0.6, 0, 1.3)):
            lp_cone("jambe", (s * 0.6, 0, 1.4), (s * 0.7, -0.05, 0.35), 0.58, "lp_blanc", n=7, r2=0.46)
            fourrure((s * 0.65, 0, 0.9), 0.5, 10, 0.45, 11 + s)
            lp_bloc("pied", (s * 0.72, -0.35, 0.18), (0.72, 1.25, 0.36), "lp_bleu", effile=0.8)


def kitsune():
    """renarde à neuf queues : pelage de nuit, masque blanc et rouge, neuf flammes au bout des queues"""
    P, F = "lp_violet", "lp_bleu_nuit"
    with Piece("corps", (0, 0, 1.7)):
        lp_boule("poitrail", (0, -0.7, 1.95), 0.82, P, sx=0.78, sy=1.15, sz=1.0, sub=2, bruit=0.03, graine=1)
        lp_boule("ventre", (0, 0.2, 1.85), 0.62, P, sx=0.75, sy=1.5, sz=0.85, sub=2)
        lp_boule("croupe", (0, 1.0, 1.85), 0.7, P, sx=0.78, sy=1.1, sub=2, bruit=0.03, graine=2)
        for k in range(9):
            a = math.radians(-110 + k * 27.5)
            lp_cone("jabot", (math.sin(a) * 0.45, -1.2, 1.95 - math.cos(a) * 0.4), (math.sin(a) * 0.75, -1.3, 1.6 - math.cos(a) * 0.75), 0.2, "lp_blanc", n=4)
        for s in (-1, 1):
            for k in range(3):
                lp_bloc("marque", (s * (0.6 - k * 0.04), -0.5 + k * 0.55, 2.1), (0.06, 0.4, 0.09), "lp_follet", rot=(0, 0, 0))
        lp_cone("collier", (0, -1.25, 2.35), (0, -1.42, 2.52), 0.5, "lp_rouge", n=9, r2=0.46)
        lp_boule("grelot", (0, -1.72, 2.1), 0.17, "lp_or", sub=1)
    with Piece("tete", (0, -1.4, 2.6)):
        lp_boule("crane", (0, -1.75, 2.95), 0.58, P, sx=1.05, sy=1.0, sz=0.88, sub=2)
        lp_cone("museau", (0, -2.05, 2.85), (0, -2.95, 2.66), 0.34, P, n=6, r2=0.1)
        lp_bloc("masque", (0, -2.18, 3.08), (0.78, 0.42, 0.34), "lp_blanc", rot=(0.55, 0, 0), effile=0.75)
        lp_boule("truffe", (0, -2.97, 2.68), 0.1, "lp_noir", sub=1)
        for s in (-1, 1):
            lp_cone("oreille", (s * 0.32, -1.6, 3.3), (s * 0.58, -1.45, 4.25), 0.25, P, n=4)
            lp_cone("interieur", (s * 0.34, -1.68, 3.35), (s * 0.55, -1.54, 4.0), 0.15, "lp_rouge", n=4)
            lp_bloc("oeil", (s * 0.3, -2.3, 3.05), (0.3, 0.1, 0.09), "lp_rubis", rot=(0.2, s * -0.4, s * 0.35))
            lp_bloc("trait", (s * 0.2, -2.3, 3.24), (0.09, 0.12, 0.2), "lp_rouge", rot=(0.5, s * 0.3, 0))
            for k in range(3):
                lp_cone("joue", (s * 0.48, -1.85 + k * 0.14, 2.75), (s * 0.95, -1.6 + k * 0.2, 2.55 - k * 0.06), 0.14, "lp_blanc", n=4)
    # neuf queues en éventail : trois pièces pour qu'elles ondulent en décalé
    for nom, ks in (("aile_g", (0, 1, 2)), ("queue", (3, 4, 5)), ("aile_d", (6, 7, 8))):
        with Piece(nom, (0, 1.5, 2.0)):
            for k in ks:
                a = math.radians(-76 + k * 19)
                d = V((math.sin(a), 0.62, math.cos(a) * 0.95 + 0.2)).normalized()
                p0, r = V((0, 1.5, 2.0)), 0.16
                for j in range(5):
                    p1 = p0 + d * 0.72 + V((0, 0.12 * j, 0.05 * j))
                    r1 = (0.26, 0.36, 0.38, 0.3, 0.1)[j]
                    lp_cone("queue", p0, p1, r, P if j < 3 else "lp_blanc", n=6, r2=r1)
                    p0, r = p1, r1
                lp_boule("feu", p0 + d * 0.15, 0.22, "lp_follet", sz=1.4, sub=1)
    for nom, y in (("patte_a", -0.95), ("patte_ar", 1.05)):
        for s, c in ((-1, "g"), (1, "d")):
            with Piece(nom + c, (s * 0.42, y, 1.6)):
                lp_cone("cuisse", (s * 0.42, y, 1.75), (s * 0.46, y + 0.12, 0.85), 0.32, P, n=6, r2=0.17)
                lp_cone("jambe", (s * 0.46, y + 0.12, 0.9), (s * 0.46, y - 0.02, 0.12), 0.17, F, n=6, r2=0.13)
                lp_bloc("pied", (s * 0.46, y - 0.14, 0.09), (0.3, 0.46, 0.18), F, effile=0.8)
                lp_boule("feu", (s * 0.46, y + 0.2, 0.42), 0.13, "lp_follet", sz=1.6, sub=0)


BOSS = [ryu, ver, hydre, roi_gobelin, chene, yeti, kitsune]
produire(BOSS, OUT, RENDUS)
