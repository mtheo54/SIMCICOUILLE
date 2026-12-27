# Le palais du ciel : archanges, chérubins, le garde du premier réveil, et les trois prétendants (designs originaux).
#   blender -b --factory-startup --python make_palais.py -- <dossier .glb> [<dossier des rendus>]
# Mêmes conventions que make_boss.py. Des silhouettes trapues et un objet ridicule chacun : on les reconnaît de loin.

import bpy, sys, os, math, random
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from outils_geo import *

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = ARGS[0]
RENDUS = ARGS[1] if len(ARGS) > 1 else ""

from lowpoly_base import *


def aile(nom, p, s, k, mat="lp_blanc", bout="lp_creme", plumes=4):
    """petite aile dodue : une boule, et des plumes en éventail"""
    x, y, z = p
    lp_boule(nom, (x + s * 0.16 * k, y, z), 0.24 * k, mat, sx=1.2, sy=0.5, sub=1)
    for i in range(plumes):
        a = math.radians(48 - i * 34)
        q = (x + s * (0.3 + math.cos(a) * 0.62) * k, y + 0.06 * k, z + math.sin(a) * 0.6 * k)
        lp_cone(nom + "_plume", (x + s * 0.14 * k, y, z), q, 0.13 * k, mat if i % 2 == 0 else bout, n=5, r2=0.09 * k)


def heaume(z, r, h, mat, cimier=None):
    """un seau retourné : une fente en croix, deux yeux dedans"""
    lp_cone("heaume", (0, -0.04, z), (0, -0.04, z + h), r, mat, n=8, r2=r * 0.86)
    lp_cone("bord", (0, -0.04, z - 0.03), (0, -0.04, z + 0.1), r * 1.08, "lp_or", n=8, r2=r * 1.06)
    lp_cone("dessus", (0, -0.04, z + h), (0, -0.04, z + h + 0.12), r * 0.9, "lp_or", n=8, r2=r * 0.5)
    lp_bloc("fente", (0, -0.04 - r * 0.9, z + h * 0.58), (r * 1.25, 0.12, h * 0.17), "lp_noir")
    lp_bloc("croix", (0, -0.05 - r * 0.93, z + h * 0.5), (r * 0.2, 0.12, h * 0.92), "lp_or")
    for s in (-1, 1):
        lp_bloc("oeil", (s * r * 0.36, -0.1 - r * 0.93, z + h * 0.58), (r * 0.24, 0.06, h * 0.12), "lp_oeil")


def aureole(p, r, penche):
    """tenue par un bout de fil de fer, et pas très droite"""
    n = 12
    R = Matrix.Rotation(penche, 4, "Y")
    pts = [(R @ V((math.cos(i / n * math.tau) * r, math.sin(i / n * math.tau) * r, 0))) + V(p) for i in range(n)]
    for i in range(n):
        lp_tube("aureole", pts[i], pts[(i + 1) % n], r * 0.13, "lp_or", n=5)


def _soldat(chef):
    M1, M2, C = "lp_blanc", "lp_creme", "lp_rouge" if chef else "lp_bleu"
    with Piece("corps", (0, 0, 0)):
        lp_boule("panse", (0, 0, 1.5), 0.52, M1, sx=1.12, sy=0.92, sz=0.95, sub=2)
        lp_cone("jupe", (0, 0, 0.98), (0, 0, 1.4), 0.62, C, n=9, r2=0.46)
        lp_cone("ceinture", (0, 0, 1.33), (0, 0, 1.45), 0.53, "lp_or", n=9, r2=0.54)
        lp_bloc("plastron", (0, -0.42, 1.68), (0.62, 0.2, 0.44), "lp_or", rot=(0.12, 0, 0), effile=1.15)
        for k in range(5):                                    # un petit soleil sur le torse, rayé d'un trait de peinture
            a = k / 5 * math.tau
            lp_bloc("soleil", (math.cos(a) * 0.13, -0.54, 1.69 + math.sin(a) * 0.13), (0.1, 0.05, 0.1), "lp_orange")
        lp_bloc("rature", (0, -0.58, 1.69), (0.58, 0.05, 0.09), "lp_rouge", rot=(0, 0.6, 0))
        for s in (-1, 1):
            lp_boule("epaule", (s * 0.52, 0, 1.92), 0.25, "lp_or", sz=0.8, sub=1)
            aile("aile", (s * 0.24, 0.42, 1.85), s, 1.25 if chef else 0.85)
        heaume(1.98, 0.5, 0.82, M2)
        lp_tube("fil", (0.28, 0.12, 2.75), (0.18, 0.22, 3.12), 0.03, "lp_gris", n=4)
        aureole((0.05, 0.04, 3.14), 0.42, 0.3)
        if chef:                                              # un balai en guise de plumet
            for k in range(7):
                lp_cone("plumet", (0, 0.02 + k * 0.02, 2.86), (math.sin(k * 0.9 - 2.7) * 0.34, 0.1 + 0.11 * k, 3.55 - 0.05 * k), 0.1, "lp_rouge" if k % 2 else "lp_orange", n=4, r2=0.05)
    for s, n in ((1, "g"), (-1, "d")):
        with Piece("jambe_" + n, (s * 0.24, 0, 1.18)):
            lp_cone("jambe", (s * 0.24, 0, 1.15), (s * 0.27, 0, 0.35), 0.2, M2, n=6, r2=0.17)
            lp_boule("genou", (s * 0.26, -0.1, 0.72), 0.17, "lp_or", sub=1)
            lp_bloc("botte", (s * 0.28, -0.12, 0.17), (0.38, 0.66, 0.34), "lp_or", effile=0.8)
    with Piece("bras_g", (0.48, 0, 1.88)):
        lp_cone("bras", (0.52, 0, 1.88), (0.7, -0.12, 1.25), 0.15, M1, n=6, r2=0.17)
        lp_boule("gant", (0.72, -0.18, 1.12), 0.2, "lp_or", sub=1)
        # son bouclier : une part de vitrail, ébréchée
        lp_cone("bouclier", (0.76, -0.3, 1.2), (0.78, -0.42, 1.2), 0.56, "lp_or", n=6, r2=0.5)
        for k in range(6):
            a = k / 6 * math.tau + 0.5
            if k != 2:
                lp_cone("vitrail", (0.78 + math.cos(a) * 0.24, -0.4, 1.2 + math.sin(a) * 0.24), (0.78 + math.cos(a) * 0.25, -0.47, 1.2 + math.sin(a) * 0.25), 0.17, ("lp_bleu", "lp_rouge", "lp_jaune", "lp_cyan", "lp_violet", "lp_rose")[k], n=5, r2=0.14)
    with Piece("bras_d", (-0.48, 0, 1.88)):
        lp_cone("bras", (-0.52, 0, 1.88), (-0.72, -0.14, 1.25), 0.15, M1, n=6, r2=0.17)
        lp_boule("gant", (-0.74, -0.2, 1.12), 0.2, "lp_or", sub=1)
        if chef:                                              # une cloche d'église au bout d'un manche
            lp_tube("manche", (-0.74, 0.1, 1.0), (-0.74, -1.5, 1.5), 0.07, "lp_brun", n=6)
            lp_cone("cloche", (-0.74, -1.72, 0.95), (-0.74, -1.62, 1.75), 0.52, "lp_or", n=9, r2=0.26)
            lp_cone("levre", (-0.74, -1.73, 0.88), (-0.74, -1.71, 1.02), 0.6, "lp_orange", n=9, r2=0.55)
            lp_boule("battant", (-0.74, -1.75, 0.85), 0.16, "lp_gris", sub=1)
        else:                                                 # la clé d'une porte bien plus grande que lui
            lp_tube("tige", (-0.74, -0.05, 1.02), (-0.74, -1.95, 1.62), 0.085, "lp_or", n=6)
            for k in range(8):
                a, b = k / 8 * math.tau, (k + 1) / 8 * math.tau
                f = lambda t: (-0.74 + math.cos(t) * 0.24, 0.2 + math.sin(t) * 0.23, 0.94 - math.sin(t) * 0.07)
                lp_tube("anneau", f(a), f(b), 0.06, "lp_or", n=5)
            for k, L in enumerate((0.5, 0.34, 0.5)):
                y = -1.3 - k * 0.25
                lp_bloc("panneton", (-0.74, y, 1.41 + k * 0.08 - L * 0.5), (0.12, 0.17, L), "lp_or")


def archange():
    """archange de service : un seau sur la tête, une clé trop grande"""
    _soldat(False)


def archange_chef():
    """le carillonneur : des ailes plus larges, un balai pour plumet, une cloche pour massue"""
    _soldat(True)


def garde_seau():
    """le garde du premier réveil : un tonneau, un seau percé de deux trous, une cuillère en bois"""
    with Piece("corps", (0, 0, 0)):
        lp_cone("tonneau", (0, 0, 0.95), (0, 0, 1.5), 0.5, "lp_brun", n=9, r2=0.62)
        lp_cone("tonneau", (0, 0, 1.5), (0, 0, 2.02), 0.62, "lp_brun", n=9, r2=0.5)
        for z, r in ((1.1, 0.57), (1.5, 0.645), (1.88, 0.56)):
            lp_cone("cerclage", (0, 0, z - 0.05), (0, 0, z + 0.05), r, "lp_gris", n=9, r2=r)
        for s in (-1, 1):
            lp_bloc("bretelle", (s * 0.3, -0.02, 2.1), (0.13, 0.7, 0.3), "lp_ecorce")
        lp_boule("cou", (0, 0, 2.12), 0.24, "lp_peau", sub=1)
        lp_cone("seau", (0, -0.03, 2.14), (0, -0.03, 2.82), 0.52, "lp_gris", n=9, r2=0.4)
        lp_cone("fond", (0, -0.03, 2.1), (0, -0.03, 2.2), 0.56, "lp_bleu", n=9, r2=0.55)
        for s in (-1, 1):
            lp_boule("trou", (s * 0.18, -0.46, 2.52), 0.12, "lp_noir", sy=0.5, sub=1)
            lp_boule("oeil", (s * 0.18, -0.51, 2.52), 0.055, "lp_oeil", sub=0)
        for k in range(7):                                    # l'anse, tombée sur le front
            a, b = math.pi * k / 7, math.pi * (k + 1) / 7
            f = lambda t: (math.cos(t) * 0.53, -0.05 - math.sin(t) * 0.52, 2.3)
            lp_tube("anse", f(a), f(b), 0.035, "lp_noir", n=4)
        lp_cone("plumeau", (0.05, 0.02, 2.8), (0.2, 0.25, 3.3), 0.08, "lp_rouge", n=5, r2=0.16)
    for s, n in ((1, "g"), (-1, "d")):
        with Piece("jambe_" + n, (s * 0.24, 0, 1.18)):
            lp_cone("jambe", (s * 0.24, 0, 1.15), (s * 0.25, 0, 0.35), 0.16, "lp_bleu", n=6, r2=0.14)
            lp_bloc("sabot", (s * 0.26, -0.12, 0.15), (0.34, 0.66, 0.3), "lp_sable", effile=0.75)
    with Piece("bras_g", (0.48, 0, 1.88)):
        lp_cone("bras", (0.55, 0, 1.86), (0.74, -0.12, 1.25), 0.14, "lp_bleu", n=6, r2=0.15)
        lp_boule("main", (0.76, -0.18, 1.12), 0.18, "lp_peau", sub=1)
        lp_cone("couvercle", (0.78, -0.3, 1.2), (0.8, -0.38, 1.2), 0.5, "lp_sable", n=9, r2=0.47)
        lp_boule("bouton", (0.8, -0.44, 1.2), 0.1, "lp_brun", sub=1)
    with Piece("bras_d", (-0.48, 0, 1.88)):
        lp_cone("bras", (-0.55, 0, 1.86), (-0.74, -0.14, 1.25), 0.14, "lp_bleu", n=6, r2=0.15)
        lp_boule("main", (-0.76, -0.2, 1.12), 0.18, "lp_peau", sub=1)
        lp_tube("manche", (-0.76, 0.1, 1.0), (-0.76, -1.35, 1.5), 0.06, "lp_sable", n=6)
        lp_boule("cuillere", (-0.76, -1.6, 1.58), 0.3, "lp_sable", sx=0.75, sy=1.15, sz=0.35, sub=1)


def cherubin():
    """chérubin archer : une boule rose, une couche, un casque de travers"""
    with Piece("corps", (0, 0, 0.8)):
        lp_boule("corps", (0, 0, 0.8), 0.46, "lp_peau", sub=2)
        lp_cone("couche", (0, 0, 0.36), (0, 0, 0.72), 0.3, "lp_blanc", n=8, r2=0.48)
        lp_boule("epingle", (0, -0.45, 0.66), 0.07, "lp_or", sub=1)
        for s in (-1, 1):
            oeil("oeil", (s * 0.17, -0.4, 0.98), 0.1, iris="lp_noir", fache=0.45, cote=-s)
            lp_boule("joue", (s * 0.29, -0.35, 0.82), 0.09, "lp_rose", sub=1)
            lp_boule("pied", (s * 0.2, -0.16, 0.28), 0.14, "lp_peau", sy=1.3, sub=1)
        lp_boule("bouche", (0, -0.45, 0.8), 0.05, "lp_noir", sub=0)
        lp_cone("casque", (0.03, 0.02, 1.06), (0.1, 0.05, 1.42), 0.42, "lp_or", n=8, r2=0.2)
        lp_cone("pointe", (0.1, 0.05, 1.4), (0.14, 0.07, 1.68), 0.08, "lp_rouge", n=5)
    for s, n in ((-1, "g"), (1, "d")):
        with Piece("aile_" + n, (s * 0.3, 0.3, 0.95)):
            aile("aile", (s * 0.3, 0.32, 0.95), s, 0.8)
    with Piece("bras_d", (0.4, -0.15, 0.8)):
        lp_boule("main", (0.36, -0.5, 0.74), 0.12, "lp_peau", sub=1)
        for k in range(6):
            a, b = -1.2 + k * 0.4, -0.8 + k * 0.4
            f = lambda t: (0.36, -0.34 - math.cos(t) * 0.34, 0.74 + math.sin(t) * 0.62)
            lp_tube("arc", f(a), f(b), 0.045, "lp_rouge", n=5)
        lp_tube("corde", (0.36, -0.45, 0.18), (0.36, -0.45, 1.3), 0.012, "lp_creme", n=3)
        lp_tube("fleche", (0.36, -0.1, 0.74), (0.36, -0.95, 0.74), 0.025, "lp_brun", n=4)
        lp_cone("coeur", (0.36, -0.9, 0.74), (0.36, -1.12, 0.74), 0.1, "lp_rubis", n=4)


def bombance():
    """Bombance : un angelot de six tonnes. Il a mangé les réserves du ciel, et il en a encore sur le menton"""
    P, F = "lp_peau", "lp_rose"
    with Piece("corps", (0, 0, 1.4)):
        lp_boule("panse", (0, -0.2, 2.0), 1.5, P, sx=1.12, sy=1.02, sz=0.95, sub=2, bruit=0.012, graine=3)
        lp_boule("torse", (0, 0.05, 3.2), 1.05, P, sx=1.2, sy=0.9, sz=0.75, sub=2)
        lp_boule("nombril", (0, -1.72, 1.95), 0.13, F, sub=1)
        lp_cone("couche", (0, -0.08, 0.7), (0, -0.12, 1.5), 1.05, "lp_blanc", n=10, r2=1.52)
        lp_boule("epingle", (0, -1.56, 1.32), 0.24, "lp_or", sy=0.5, sub=1)
        # une armure prévue pour quelqu'un d'autre : deux plaques qui ne se rejoignent plus, et la ficelle qui les retient
        for s in (-1, 1):
            lp_bloc("plaque", (s * 0.82, -0.88, 2.95), (0.72, 0.24, 1.0), "lp_or", rot=(-0.12, 0, s * 0.62), effile=0.85)
            lp_boule("rivet", (s * 0.62, -1.16, 3.2), 0.09, "lp_rouge", sub=0)
            lp_boule("rivet", (s * 0.66, -1.2, 2.7), 0.09, "lp_rouge", sub=0)
        for z in (2.72, 3.2):
            lp_tube("ficelle", (-0.6, -1.2, z), (0.6, -1.2, z + 0.03), 0.05, "lp_brun", n=4)
        # un bavoir, avec son menu de la semaine
        lp_bloc("bavoir", (0, -1.02, 3.42), (0.95, 0.12, 0.7), "lp_creme", rot=(0.3, 0, 0), effile=0.8)
        lp_boule("tache", (0.16, -1.12, 3.36), 0.16, "lp_rouge", sy=0.3, sub=1)
        lp_boule("tache", (-0.2, -1.1, 3.55), 0.1, "lp_automne", sy=0.3, sub=1)
        # l'auréole : elle ne passe plus que là, en bouée
        n = 16
        for i in range(n):
            a, b = i / n * math.tau, (i + 1) / n * math.tau
            f = lambda t: (math.cos(t) * 1.72, -0.18 + math.sin(t) * 1.58, 2.25 + math.cos(t + 0.6) * 0.22)
            lp_tube("aureole", f(a), f(b), 0.15, "lp_jaune", n=6)
    with Piece("echarpe", (0, 0.8, 3.4)):                     # deux ailes de poulet pour tout ça
        for s in (-1, 1):
            aile("aile", (s * 0.35, 1.0, 3.35), s, 1.35)
    with Piece("tete", (0, -0.2, 3.75)):
        lp_boule("crane", (0, -0.35, 4.35), 0.86, P, sx=1.05, sy=0.95, sz=0.95, sub=2)
        lp_boule("menton", (0, -0.62, 3.82), 0.62, P, sx=1.3, sy=0.9, sz=0.5, sub=1)
        for s in (-1, 1):
            lp_boule("joue", (s * 0.52, -0.92, 4.1), 0.32, F, sub=1)
            oeil("oeil", (s * 0.3, -1.12, 4.52), 0.17, iris="lp_bleu", fache=0.5, cote=-s)
            lp_boule("oreille", (s * 0.9, -0.3, 4.35), 0.2, P, sx=0.6, sub=1)
        lp_boule("nez", (0, -1.22, 4.3), 0.13, F, sub=1)
        lp_bloc("bouche", (0, -1.14, 4.0), (0.62, 0.14, 0.2), "lp_noir")
        for s in (-1, 1):
            lp_bloc("dent", (s * 0.13, -1.22, 4.05), (0.14, 0.06, 0.1), "lp_os")
        lp_boule("miette", (0.42, -1.12, 3.86), 0.08, "lp_automne", sub=0)
        for k in range(9):                                    # trois boucles blondes, et ce qu'il en reste
            a = -0.2 + k * 0.42
            lp_boule("boucle", (math.cos(a) * 0.72, -0.1 + math.sin(a) * 0.55, 4.98 + 0.1 * (k % 2)), 0.25, "lp_jaune", sub=1)
        # une casserole sur la tête : son casque
        lp_cone("casserole", (-0.1, -0.35, 5.12), (-0.18, -0.32, 5.55), 0.62, "lp_gris", n=9, r2=0.6)
        lp_tube("queue", (-0.7, -0.4, 5.38), (-1.65, -0.55, 5.55), 0.09, "lp_noir", n=6)
    for s, n in ((-1, "g"), (1, "d")):
        with Piece("bras_" + n, (s * 1.2, 0, 3.3)):
            lp_boule("epaule", (s * 1.35, 0, 3.25), 0.55, "lp_or", sz=0.85, sub=1)
            lp_boule("bras", (s * 1.58, 0, 2.72), 0.48, P, sz=1.25, sub=1)
        with Piece("avant_" + n, (s * 1.7, 0, 2.3), "bras_" + n):
            lp_boule("avant", (s * 1.76, -0.1, 1.98), 0.46, P, sz=1.15, sub=1)
            lp_cone("bourrelet", (s * 1.8, -0.16, 1.62), (s * 1.82, -0.2, 1.5), 0.42, F, n=8, r2=0.4)
            lp_boule("poing", (s * 1.9, -0.34, 1.16), 0.42, P, sub=1)
            if n == "d":                                      # un pilon plus gros que lui, à moitié fini
                lp_tube("os", (1.92, 0.25, 0.95), (1.95, -1.5, 1.38), 0.15, "lp_os", n=6)
                for t in (-1, 1):
                    lp_boule("bout", (1.92 + t * 0.15, 0.36, 0.92), 0.2, "lp_os", sub=1)
                lp_boule("viande", (1.97, -2.25, 1.56), 0.86, "lp_automne", sx=0.9, sy=1.15, sz=0.95, sub=2, bruit=0.04, graine=5)
                lp_boule("croute", (2.1, -2.35, 1.98), 0.55, "lp_brun", sub=1, bruit=0.1, graine=6)
                lp_boule("morsure", (1.5, -2.72, 1.75), 0.4, "lp_creme", sub=1, bruit=0.08, graine=2)
            else:                                             # et une cuisse d'avance
                lp_tube("fourchette", (-1.95, 0.1, 1.0), (-1.95, -1.2, 1.35), 0.07, "lp_gris", n=5)
                lp_bloc("tete_f", (-1.95, -1.32, 1.38), (0.5, 0.2, 0.09), "lp_gris", rot=(-0.26, 0, 0))
                for k in range(3):
                    lp_cone("dent_f", (-1.95 + (k - 1) * 0.2, -1.4, 1.4), (-1.95 + (k - 1) * 0.2, -1.95, 1.56), 0.05, "lp_gris", n=4)
        with Piece("pied_" + n, (s * 0.6, 0, 1.2)):
            lp_boule("cuisse", (s * 0.68, 0, 0.95), 0.58, P, sz=0.95, sub=1)
            lp_cone("cheville", (s * 0.7, 0, 0.55), (s * 0.7, -0.02, 0.25), 0.4, F, n=8, r2=0.36)
            lp_bloc("pied", (s * 0.72, -0.25, 0.17), (0.72, 1.05, 0.34), P, effile=0.8)
            for k in range(4):
                lp_boule("orteil", (s * 0.72 + (k - 1.5) * 0.19, -0.8, 0.15), 0.12, F, sub=0)


def roucoule():
    """Sire Roucoule : un pigeon en armure. Personne n'a encore osé lui dire"""
    G, B2 = "lp_gris", "lp_bleu_nuit"
    with Piece("corps", (0, 0, 1.4)):
        lp_boule("panse", (0, -0.15, 2.1), 1.3, G, sx=1.05, sy=1.15, sz=1.0, sub=2)
        lp_boule("jabot", (0, -0.62, 2.75), 0.98, "lp_vert_fonce", sx=1.05, sy=0.9, sz=0.85, sub=2)
        lp_boule("jabot2", (0, -0.52, 3.2), 0.78, "lp_violet", sx=1.05, sy=0.9, sz=0.7, sub=2)
        lp_cone("cotte", (0, -0.05, 0.95), (0, -0.1, 1.7), 1.12, "lp_gris", n=10, r2=1.36)
        for k in range(10):
            a = k / 10 * math.tau
            lp_bloc("tassette", (math.cos(a) * 1.2, -0.06 + math.sin(a) * 1.25, 1.12), (0.5, 0.14, 0.75), "lp_or" if k % 2 else "lp_bleu", rot=(0, 0, a + math.pi / 2), effile=0.8)
        lp_cone("ceinture", (0, -0.1, 1.55), (0, -0.1, 1.8), 1.42, "lp_ecorce", n=10, r2=1.42)
        lp_boule("boucle", (0, -1.6, 1.68), 0.27, "lp_or", sy=0.5, sub=1)
        # sa plus belle médaille : une croûte de pain
        lp_boule("medaille", (0.5, -1.42, 2.72), 0.27, "lp_sable", sy=0.4, sz=0.8, sub=1)
        lp_bloc("ruban", (0.47, -1.36, 3.08), (0.2, 0.08, 0.45), "lp_rouge", rot=(0.25, 0, 0))
        for k in range(5):
            x = (k - 2) * 0.34
            lp_bloc("queue", (x * 1.3, 1.7, 1.75 - abs(k - 2) * 0.05), (0.4, 1.5, 0.13), B2 if k % 2 else G, rot=(0.35, 0, -x * 0.5))
    with Piece("echarpe", (0, 0.8, 3.6)):
        for k in range(3):
            lp_bloc("cape", ((k - 1) * 0.7, 1.2, 2.55), (0.72, 0.09, 2.1), "lp_bleu" if k % 2 else "lp_rouge", rot=(0.3, 0, (1 - k) * 0.14))
    with Piece("tete", (0, -0.25, 3.7)):
        lp_cone("cou", (0, -0.3, 3.5), (0, -0.42, 4.15), 0.62, "lp_violet", n=9, r2=0.55)
        lp_boule("crane", (0, -0.5, 4.5), 0.66, G, sub=2)
        lp_cone("bec", (0, -1.0, 4.42), (0, -1.75, 4.2), 0.24, "lp_noir", n=6, r2=0.05)
        lp_boule("cire", (0, -1.08, 4.58), 0.2, "lp_blanc", sx=1.2, sub=1)
        for s in (-1, 1):                                     # deux yeux qui ne regardent pas au même endroit
            lp_boule("oeil", (s * 0.5, -0.86, 4.66 + s * 0.05), 0.24, "lp_orange", sx=0.6, sub=1)
            lp_boule("pupille", (s * 0.62, -0.96 + s * 0.06, 4.68 + s * 0.05), 0.11, "lp_noir", sub=1)
        # le heaume, visière relevée, trop petit
        lp_cone("heaume", (0, -0.4, 4.85), (0, -0.32, 5.42), 0.66, "lp_or", n=9, r2=0.42)
        lp_bloc("visiere", (0, -1.0, 5.22), (1.0, 0.2, 0.42), "lp_or", rot=(-0.9, 0, 0), effile=0.7)
        for k in range(3):
            lp_bloc("jour", (0, -1.0 - k * 0.09, 5.32 - k * 0.02), (0.6, 0.05, 0.05), "lp_noir")
        for k in range(6):
            lp_cone("plumet", (0, -0.3 + k * 0.07, 5.38), (0, 0.1 + k * 0.28, 6.3 - k * 0.2), 0.15, "lp_rouge" if k % 2 else "lp_blanc", n=4, r2=0.06)
    for s, n in ((-1, "g"), (1, "d")):
        with Piece("bras_" + n, (s * 1.1, 0, 3.2)):
            lp_boule("spalliere", (s * 1.25, -0.05, 3.15), 0.52, "lp_or", sz=0.8, sub=1)
            lp_boule("aile", (s * 1.5, 0.05, 2.7), 0.45, G, sz=1.3, sub=1)
        with Piece("avant_" + n, (s * 1.6, 0, 2.3), "bras_" + n):
            lp_cone("aile2", (s * 1.6, 0.05, 2.35), (s * 1.8, -0.2, 1.5), 0.4, G, n=7, r2=0.34)
            for k in range(4):                                # les rémiges, à l'arrière du bras
                lp_bloc("remige", (s * 1.72, 0.45 + 0.1 * k, 2.15 - k * 0.32), (0.12, 0.95, 0.3), B2 if k % 2 else "lp_blanc", rot=(-0.55, 0, 0))
            for k in range(3):
                lp_boule("doigt", (s * (1.72 + 0.14 * k), -0.45, 1.3), 0.19, G, sz=1.2, sub=1)
            if n == "d":                                      # sa lance : la girouette d'une église, coq compris
                lp_tube("hampe", (1.86, 0.9, 0.95), (1.9, -2.6, 1.75), 0.09, "lp_noir", n=6)
                lp_cone("pointe", (1.9, -2.55, 1.74), (1.92, -3.5, 1.96), 0.24, "lp_or", n=5)
                for t, c in ((-1, "lp_or"), (1, "lp_or")):
                    lp_tube("bras_v", (1.89, -2.05, 1.62), (1.89 + t * 0.65, -2.05, 1.62), 0.05, "lp_noir", n=4)
                    lp_boule("lettre", (1.89 + t * 0.72, -2.05, 1.62), 0.13, c, sub=0)
                lp_boule("coq", (1.89, -1.45, 1.85), 0.3, "lp_or", sx=0.35, sy=1.2, sub=1)
                lp_cone("coq_q", (1.89, -1.15, 1.92), (1.89, -0.8, 2.35), 0.2, "lp_or", n=4)
                lp_boule("coq_t", (1.89, -1.78, 2.1), 0.15, "lp_rouge", sx=0.5, sub=1)
            else:                                             # l'écu : une plaque d'égout du paradis
                lp_cone("ecu", (-1.95, -0.5, 1.75), (-2.0, -0.68, 1.75), 0.85, "lp_or", n=8, r2=0.78)
                lp_cone("ecu2", (-2.0, -0.66, 1.75), (-2.01, -0.74, 1.75), 0.6, "lp_bleu", n=8, r2=0.55)
                lp_boule("umbo", (-2.02, -0.76, 1.75), 0.2, "lp_rouge", sy=0.6, sub=1)
        with Piece("pied_" + n, (s * 0.55, 0, 1.15)):
            lp_boule("cuisse", (s * 0.58, 0, 1.02), 0.45, G, sub=1)
            lp_cone("patte", (s * 0.6, 0, 0.9), (s * 0.64, 0, 0.15), 0.17, "lp_orange", n=6, r2=0.14)
            for k in range(3):
                a = (k - 1) * 0.5
                lp_cone("orteil", (s * 0.64, 0, 0.14), (s * 0.64 + math.sin(a) * 0.8, -math.cos(a) * 0.85, 0.08), 0.15, "lp_orange", n=5, r2=0.07)
            lp_cone("ergot", (s * 0.64, 0, 0.14), (s * 0.64, 0.5, 0.08), 0.12, "lp_orange", n=5, r2=0.05)


def majeste():
    """Sa Majesté Moi : un tout petit roi, cinq couronnes, et le trône qui marche et se bat à sa place"""
    with Piece("corps", (0, 0, 1.4)):
        lp_bloc("assise", (0, -0.1, 1.85), (2.7, 2.1, 1.0), "lp_or", effile=0.94)
        lp_bloc("frise", (0, -1.17, 1.85), (2.3, 0.12, 0.42), "lp_violet")
        for k in range(5):
            lp_boule("joyau", ((k - 2) * 0.46, -1.25, 1.85), 0.13, "lp_rubis" if k % 2 == 0 else "lp_magie", sub=0)
        lp_boule("coussin", (0, -0.25, 2.45), 1.0, "lp_rouge", sx=1.08, sy=0.9, sz=0.32, sub=2)
        lp_bloc("dossier", (0, 0.75, 3.75), (2.4, 0.5, 3.2), "lp_or", rot=(0.08, 0, 0), effile=0.86)
        lp_bloc("velours", (0, 0.46, 3.65), (1.75, 0.16, 2.5), "lp_rouge", rot=(0.08, 0, 0), effile=0.88)
        for i in range(3):
            for j in range(4):
                lp_boule("clou", ((i - 1) * 0.5, 0.36, 2.8 + j * 0.55), 0.07, "lp_or", sub=0)
        # le soleil du dossier, volé, et retourné : il fait la tête
        for k in range(12):
            a = k / 12 * math.tau
            lp_cone("rayon", (math.cos(a) * 0.62, 0.8, 5.75 + math.sin(a) * 0.62), (math.cos(a) * (1.35 if k % 2 else 1.05), 0.82, 5.75 + math.sin(a) * (1.35 if k % 2 else 1.05)), 0.2, "lp_jaune" if k % 2 else "lp_orange", n=4)
        lp_boule("soleil", (0, 0.72, 5.75), 0.72, "lp_jaune", sy=0.5, sub=2)
        for s in (-1, 1):
            lp_bloc("oeil_s", (s * 0.25, 0.36, 5.86), (0.2, 0.1, 0.08), "lp_noir", rot=(0, s * -0.35, 0))
            lp_bloc("moue", (s * 0.12, 0.36, 5.52), (0.24, 0.1, 0.07), "lp_noir", rot=(0, s * 0.45, 0))
            lp_boule("pommeau", (s * 1.1, 0.82, 5.35), 0.28, "lp_or", sub=1)
            lp_bloc("accoudoir", (s * 1.18, -0.3, 2.85), (0.42, 1.7, 0.34), "lp_or")
            lp_boule("griffon", (s * 1.18, -1.2, 2.95), 0.32, "lp_or", sub=1)
            lp_boule("oeil_g", (s * 1.18, -1.48, 3.0), 0.09, "lp_rubis", sub=0)
        # étiquette du prix, jamais enlevée
        lp_bloc("etiquette", (0.95, -1.24, 2.35), (0.34, 0.05, 0.5), "lp_creme", rot=(0, 0.3, 0))
        lp_bloc("prix", (0.95, -1.28, 2.35), (0.2, 0.04, 0.06), "lp_rouge", rot=(0, 0.3, 0))
    with Piece("echarpe", (0, 1.0, 4.0)):
        for k in range(5):
            x = (k - 2) * 0.52
            lp_bloc("traine", (x, 1.5, 2.35), (0.56, 0.1, 3.0 - abs(k - 2) * 0.2), "lp_violet" if k % 2 else "lp_rouge", rot=(0.18, 0, (2 - k) * 0.08))
        for k in range(7):
            lp_boule("hermine", ((k - 3) * 0.4, 1.78, 0.98 + abs(k - 3) * 0.08), 0.26, "lp_creme", sub=1, bruit=0.12, graine=k)
    with Piece("tete", (0, -0.2, 2.6)):
        # le roi : haut comme trois pommes
        lp_cone("robe", (0, -0.25, 2.55), (0, -0.2, 3.3), 0.52, "lp_violet", n=8, r2=0.32)
        lp_cone("col", (0, -0.2, 3.2), (0, -0.2, 3.38), 0.46, "lp_creme", n=9, r2=0.4)
        lp_boule("face", (0, -0.28, 3.66), 0.38, "lp_peau", sub=2)
        lp_boule("nez", (0, -0.68, 3.62), 0.16, "lp_rose", sub=1)
        for s in (-1, 1):
            oeil("oeil", (s * 0.15, -0.6, 3.76), 0.09, iris="lp_noir", fache=0.6, cote=-s)
            lp_cone("moustache", (s * 0.03, -0.62, 3.5), (s * 0.48, -0.6, 3.62), 0.08, "lp_blanc", n=4)
            lp_tube("bras", (s * 0.32, -0.25, 3.12), (s * 0.62, -0.62, 2.95), 0.1, "lp_violet", n=5)
            lp_boule("main", (s * 0.64, -0.66, 2.94), 0.11, "lp_peau", sub=1)
            lp_bloc("soulier", (s * 0.18, -0.85, 2.62), (0.2, 0.4, 0.18), "lp_noir")
        for k in range(5):                                    # cinq couronnes, l'une sur l'autre
            z, x = 3.95 + k * 0.36, 0.05 * math.sin(k * 1.9) * (k + 1)
            r = 0.4 - k * 0.025
            c = ("lp_or", "lp_gris", "lp_orange", "lp_jaune", "lp_or")[k]
            lp_cone("couronne", (x, -0.26, z), (x + 0.02, -0.26, z + 0.17), r, c, n=8, r2=r * 1.05)
            for j in range(6):
                a = j / 6 * math.tau + k
                lp_cone("pointe", (x + math.cos(a) * r * 0.9, -0.26 + math.sin(a) * r * 0.9, z + 0.14), (x + math.cos(a) * r * 1.08, -0.26 + math.sin(a) * r * 1.08, z + 0.38), 0.09, c, n=4)
    for s, n in ((-1, "g"), (1, "d")):
        with Piece("bras_" + n, (s * 1.45, 0.1, 3.2)):
            lp_boule("epaule", (s * 1.6, 0.1, 3.2), 0.5, "lp_violet", sub=1)
            lp_cone("bras", (s * 1.65, 0.1, 3.1), (s * 1.95, 0, 2.3), 0.3, "lp_or", n=7, r2=0.27)
        with Piece("avant_" + n, (s * 1.95, 0, 2.3), "bras_" + n):
            lp_boule("coude", (s * 1.95, 0, 2.3), 0.36, "lp_violet", sub=1)
            lp_cone("avant", (s * 1.95, 0, 2.25), (s * 2.05, -0.22, 1.5), 0.3, "lp_or", n=7, r2=0.46)
            lp_boule("poing", (s * 2.08, -0.4, 1.12), 0.52, "lp_or", sub=1)
            for k in range(3):
                lp_boule("bague", (s * (1.86 + k * 0.2), -0.84, 1.22), 0.12, ("lp_rubis", "lp_magie", "lp_cristal")[k], sub=0)
            if n == "d":                                      # le sceptre : un lampadaire, le sien, à Monsieur Soleil
                lp_tube("hampe", (2.08, 0.5, 0.95), (2.12, -2.2, 1.6), 0.13, "lp_noir", n=6)
                for y in (-0.9, -1.9):
                    lp_cone("bague_h", (2.1, y + 0.09, 1.28 - (y + 0.9) * 0.24), (2.1, y - 0.09, 1.32 - (y + 0.9) * 0.24), 0.2, "lp_or", n=7, r2=0.2)
                lp_cone("lanterne", (2.12, -2.2, 1.6), (2.14, -2.95, 1.78), 0.32, "lp_jaune", n=6, r2=0.5)
                lp_cone("toit", (2.14, -2.95, 1.78), (2.15, -3.35, 1.88), 0.6, "lp_noir", n=6, r2=0.1)
        with Piece("pied_" + n, (s * 0.85, 0, 1.4)):
            lp_cone("patte", (s * 0.85, 0, 1.45), (s * 0.95, -0.02, 0.35), 0.42, "lp_or", n=7, r2=0.3)
            lp_boule("genou", (s * 0.9, -0.22, 0.95), 0.27, "lp_violet", sub=1)
            lp_boule("pied", (s * 0.97, -0.25, 0.26), 0.45, "lp_or", sy=1.25, sz=0.6, sub=1)
            for k in range(3):
                lp_cone("griffe", (s * 0.97 + (k - 1) * 0.24, -0.72, 0.22), (s * 0.97 + (k - 1) * 0.27, -1.02, 0.06), 0.11, "lp_os", n=4)


produire([archange, archange_chef, garde_seau, cherubin, bombance, roucoule, majeste], OUT, RENDUS)
